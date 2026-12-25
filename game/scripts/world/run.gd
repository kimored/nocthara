class_name Run extends Node3D
## Una spedizione (o un piano della Discesa): stato, stanze, ondate, boss, bottino, checkpoint.
signal ended(win: bool)
signal room_changed(r: Dictionary)
static var cur: Run
var cfg: Dictionary
var theme: String
var diff: Dictionary
var mods: Array
var ml := 1
var layout: Layout
var player: Player
var cam: IsoCam
var world: WorldEnv
var hz: Hazards
var ui: Node
var float_: FloatText
var enemies: Array[Enemy] = []
var breaks: Array[Breakable] = []
var usables: Array[Usable] = []
var lights: Array[OmniLight3D] = []
var gates := {}
var seal := -1  ## stanza sigillata dai cancelli: finché è chiusa il ninja resta dentro
var _in := Vector3.ZERO
var stat := {"t": 0.0, "kills": 0, "elites": 0, "gold": 0, "xp": 0, "chests": 0, "loot": [], "mats": {}, "dmg": 0.0}
var room := 0
var state := {}  ## id stanza -> {seen, spawned, cleared, waves}
var boss: Boss = null
var over := false
var tokens := {}
var token_cd := 0.0
var queue := []
var near: Usable
var los_t := 0.0
var wave := {}
var start_lv := 1
var objective := "obj_explore"
var swarm: Swarm
var cells := {}  ## griglia spaziale dei nemici, aggiornata a ogni passo fisico
var kill_t := 0.0
var kill_n := 0
const CELL := 4.0

func setup(c: Dictionary) -> void:
	cur = self
	cfg = c
	theme = c.dungeon
	diff = DB.bal.diff[int(c.diff)]
	mods = c.mods
	var base: int = int(DB.dungeons[theme].lv) + int(diff.lv) + int(c.get("floor", 0))
	ml = clampi(int(Profile.d.lv), base, base + 8)
	start_lv = int(Profile.d.lv)
	if c.has("stat"):
		stat.merge(c.stat, true)

func build() -> void:
	layout = Layout.new()
	var has_boss: bool = not cfg.get("endless", false) or int(cfg.floor) % 5 == 0
	layout.generate(int(cfg.get("rooms", DB.dungeons[theme].rooms)), int(cfg.seed), has_boss)
	world = WorldEnv.make(theme)
	add_child(world)
	hz = Hazards.new()
	add_child(hz)
	swarm = Swarm.new()
	add_child(swarm)
	Builder.new().build(self)
	for c in layout.cors:
		for rid in [c.a, c.b]:
			if layout.rooms[rid].kind in ["ambush", "boss", "event"]:
				var r: Rect2i = c.rect
				var R: Rect2i = layout.rooms[rid].r
				var p := Vector3((r.end.x if R.position.x >= r.end.x else r.position.x) * 2, 0, r.position.y * 2 + 2) if c.hz else Vector3(r.position.x * 2 + 2, 0, (r.end.y if R.position.y >= r.end.y else r.position.y) * 2)
				var off := Vector3(-.5 if R.position.x >= r.end.x else .5, 0, 0) if c.hz else Vector3(0, 0, -.5 if R.position.y >= r.end.y else .5)
				var g := Gate.make(p + off, c.hz)
				add_child(g)
				if not gates.has(rid):
					gates[rid] = []
				gates[rid].append(g)
	for r in layout.rooms:
		state[r.id] = {"seen": false, "spawned": false, "cleared": r.kind in ["start", "shrine", "treasure", "secret"]}
	player = Player.new()
	add_child(player)
	player.global_position = layout.rooms[0].c
	cam = IsoCam.new()
	cam.target = player
	add_child(cam)
	cam.snap()
	float_ = FloatText.new()
	add_child(float_)
	player.died.connect(_on_death)
	player.damaged.connect(func(_a, n): stat.dmg += n)
	if cfg.has("cleared"):
		_restore()
	elif cfg.has("hp"):
		player.hp = player.max_hp * cfg.hp
	player.reset_physics_interpolation()
	if cfg.has("orda"):
		add_child(Orda.new(self))
	_enter(layout.room_at(player.global_position))

## Precarica modelli e shader così che il primo combattimento non scatti
func assets() -> Array:
	var o := []
	var D: Dictionary = DB.dungeons[theme]
	var k: Array = D.pool.keys()
	k.append_array(["assassin", "assassin_lite", D.boss])
	if theme == "cata" or true:
		k.append("skeleton")
	for c in k:
		o.append("res://assets/chars/%s.glb" % c)
	return o

func _exit_tree() -> void:
	if cur == self:
		cur = null
		Drop.live.clear()
		Projectile.pool.clear()
		Shade.pool.clear()
		VFX.clear()

# ---------------------------------------------------------------- ciclo
func _physics_process(dt: float) -> void:
	if over:
		return
	stat.t += dt
	token_cd -= dt
	kill_t -= dt
	_grid()
	var r := layout.room_at(player.global_position)
	if seal >= 0:
		if r == seal:
			_in = player.global_position
		elif not player.dead:
			stat["fuori"] = stat.get("fuori", 0) + 1
			player.global_position = _in
			player.reset_physics_interpolation()
			r = seal
	if r >= 0 and r < 1000 and r != room:
		_enter(r)
	if queue.size():
		var q: Dictionary = queue.pop_front()
		_spawn_now(q)
	for t in tokens.keys():
		if not is_instance_valid(t) or t.dead or t.state != Enemy.S.ATTACK:
			tokens.erase(t)
	near = null
	var bd := 99.0
	for u in usables:
		if not u.used:
			var d := u.global_position.distance_to(player.global_position)
			if d < u.reach and d < bd:
				bd = d
				near = u
	if wave.size():
		_wave_tick(dt)
	los_t -= dt
	if los_t <= 0:
		los_t = .5
		_preload_rooms()
		_shadows()
func _process(dt: float) -> void:
	if player:
		world.follow(player.global_position, dt)
	var t := Time.get_ticks_msec() * .001
	for l in lights:
		if l.visible:
			var ph: float = l.get_meta("ph")
			l.light_energy = l.get_meta("e") * (.88 + .10 * sin(t * 9.0 + ph) + .07 * sin(t * 23.0 + ph * 2.0))

func _grid() -> void:
	cells.clear()
	if enemies.size() < 16:
		return
	for e in enemies:
		var k := Vector2i(floori(e.global_position.x / CELL), floori(e.global_position.z / CELL))
		if cells.has(k):
			cells[k].append(e)
		else:
			cells[k] = [e]
## Nemici nelle celle vicine a p: elenco sovrabbondante, chi chiama verifica la distanza
func near_enemies(p: Vector3, r: float) -> Array[Enemy]:
	if cells.is_empty() or r > 14:
		return enemies.duplicate()
	var o: Array[Enemy] = []
	r += 1.6
	for x in range(floori((p.x - r) / CELL), floori((p.x + r) / CELL) + 1):
		for z in range(floori((p.z - r) / CELL), floori((p.z + r) / CELL) + 1):
			var c = cells.get(Vector2i(x, z))
			if c:
				for e in c:
					if is_instance_valid(e):
						o.append(e)
	return o

func _shadows() -> void:
	# nelle folle solo i nemici più vicini proiettano ombre
	if enemies.size() > 24:
		var E := enemies.duplicate()
		E.sort_custom(func(a, b): return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
		for i in E.size():
			for m in E[i].rig.meshes:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i < 18 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# solo le fiaccole più vicine proiettano ombre
	var mx: int = [0, 1, 3, 5][int(Settings.v.shadows)]
	if Settings.mobile:
		mx = mini(mx, 1)
	var L := lights.filter(func(l): return l.global_position.distance_to(player.global_position) < 15); L.sort_custom(func(a, b): return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
	for l in lights:
		var on := L.find(l)
		l.shadow_enabled = on >= 0 and on < mx
		l.visible = l.global_position.distance_to(player.global_position) < 32

func _preload_rooms() -> void:
	for r in layout.rooms:
		var s: Dictionary = state[r.id]
		if not s.spawned and r.kind in ["combat", "elite", "exit", "treasure"] and not s.cleared or (r.kind == "treasure" and not s.spawned):
			var R: Rect2i = r.r
			var q := player.global_position
			var dx := maxf(maxf(R.position.x * 2 - q.x, q.x - R.end.x * 2), 0)
			var dz := maxf(maxf(R.position.y * 2 - q.z, q.z - R.end.y * 2), 0)
			if maxf(dx, dz) < 16:
				s.spawned = true
				_populate(r)

func _count(r: Dictionary) -> int:
	return clampi(int(roundf(r.r.size.x * r.r.size.y * 4 / 34.0 * DB.bal.crowd * (1.4 if "horde" in mods else 1.0) * (1 + .12 * int(cfg.diff)))), 4, int(DB.bal.crowd_max))
func _pick() -> String:
	var P: Dictionary = DB.dungeons[theme].pool
	var t := 0.0
	for k in P:
		t += P[k]
	var x := randf() * t
	for k in P:
		x -= P[k]
		if x <= 0:
			return k
	return P.keys()[0]
func _populate(r: Dictionary) -> void:
	var n := _count(r)
	if r.id == 1 and ml <= 2 and cfg.get("floor", 0) == 0:
		n = 3
	if r.kind == "treasure":
		if randf() < .5:
			queue.append({"k": (DB.dungeons[theme].elite as Array).pick_random(), "r": r.id, "e": (DB.bal.elite as Dictionary).keys().pick_random()})
			return
	if r.kind in ["elite", "exit"]:
		n = maxi(n / 2, 3)
		queue.append({"k": (DB.dungeons[theme].elite as Array).pick_random(), "r": r.id, "e": (DB.bal.elite as Dictionary).keys().pick_random()})
	elif randf() < .10 + .06 * int(cfg.diff):
		queue.append({"k": (DB.dungeons[theme].elite as Array).pick_random(), "r": r.id, "e": (DB.bal.elite as Dictionary).keys().pick_random()})
		n -= 2
	for i in n:
		queue.append({"k": _pick(), "r": r.id})

func _spawn_now(q: Dictionary) -> void:
	var r: Dictionary = layout.rooms[q.r]
	var p: Vector3 = q.p if q.has("p") else layout.rand_spot(r)
	for t in 6:
		if p.distance_to(player.global_position) < 6 and not q.has("p"):
			p = layout.rand_spot(r)
	var e := spawn(q.k, p, q.get("e", ""), q.get("s", false))
	e.room = q.r
func spawn(k: String, p: Vector3, el := "", summoned := false) -> Enemy:
	var e := Enemy.new()
	e.setup(k, ml, el)
	e.position = Vector3(p.x, 0, p.z)
	e.summoned = summoned
	add_child(e)
	enemies.append(e)
	e.died.connect(_on_kill)
	e.room = layout.room_at(p)
	if summoned:
		e.rise()
	return e

func _enter(r: int) -> void:
	if r < 0 or r >= 1000:
		return
	room = r
	var R: Dictionary = layout.rooms[r]
	var s: Dictionary = state[r]
	if not s.seen:
		s.seen = true
		if R.kind == "shrine" and not "shrine" in Profile.d.seen:
			Profile.d.seen.append("shrine")
	room_changed.emit(R)
	if R.kind == "ambush" and not s.cleared and not s.spawned:
		s.spawned = true
		get_tree().create_timer(.7).timeout.connect(func(): if not over: _start_waves(r, 2, "obj_ambush"))
	elif R.kind == "boss" and not s.spawned:
		s.spawned = true
		_boss_intro(R)

# ---- ondate a cancelli chiusi
func _start_waves(r: int, n: int, obj: String) -> void:
	for g in gates.get(r, []):
		g.set_shut(true)
	wave = {"r": r, "n": n, "t": .6, "ritual": obj == "obj_ritual"}
	set_obj(obj)
	Audio.combat(true)
	if layout.room_at(player.global_position) != r:
		player.global_position = layout.free_spot(layout.rooms[r].c + (player.global_position - layout.rooms[r].c).limit_length(4), layout.rooms[r].c)
	_in = player.global_position
	seal = r
func start_ritual(r: int) -> void:
	_start_waves(r, 3, "obj_ritual")
func _wave_tick(dt: float) -> void:
	wave.t -= dt
	if wave.t > 0 or queue.size():
		return
	var alive := 0
	for e in enemies:
		if not e.dead:
			if e.room == wave.r or e.summoned:
				alive += 1
	if alive > (1 if wave.n > 0 else 0):
		return
	if wave.n > 0:
		wave.n -= 1
		wave.t = 1.2
		var R: Dictionary = layout.rooms[wave.r]
		for i in clampi(_count(R) - 1, 6, 14):
			queue.append({"k": _pick(), "r": wave.r, "s": true})
		if wave.n == 0:
			queue.append({"k": (DB.dungeons[theme].elite as Array).pick_random(), "r": wave.r, "s": true, "e": (DB.bal.elite as Dictionary).keys().pick_random()})
	else:
		var r: int = wave.r
		var rit: bool = wave.ritual
		wave = {}
		seal = -1
		for g in gates.get(r, []):
			g.set_shut(false)
		state[r].cleared = true
		var c: Vector3 = layout.rooms[r].c
		drop_loot(c, 1.6 if not rit else 2.6, 1 if not rit else 2, 2 if rit else 1)
		drop_gold(c, 8)
		if rit:
			Drop.spawn({"mat": "essence", "n": 1 + int(cfg.diff)}, c)
		set_obj("obj_explore")
		checkpoint()
		Audio.play("clear", c)

# ---- boss
func _boss_intro(R: Dictionary) -> void:
	set_obj("obj_boss")
	player.control = false
	player.act = {}
	var from := player.global_position
	var dr := (R.c - from as Vector3).normalized()
	boss = Boss.new()
	boss.setup(DB.dungeons[theme].boss, ml + 1)
	boss.position = R.c
	add_child(boss)
	enemies.append(boss)
	boss.died.connect(_on_boss_dead)
	Audio.boss(true)
	var tw := create_tween()
	tw.tween_property(player, "global_position", layout.free_spot(from + dr * 3.0, from), .5)
	player.rig.set_loco(Vector2(0, 1), 0, 1)
	for g in gates.get(R.id, []):
		g.set_shut(true)
	_in = from
	seal = R.id
	stat["pre"] = player.dmg_taken
	cam.pan(R.c + Vector3(0, 1.0, 0))
	var ow := cam.want
	cam.want = 20.0
	if ui:
		ui.boss_card(boss)
	await _wait(.9)
	if over or not is_inside_tree():
		return
	boss.intro()
	var t := 0.0
	while t < 2.6 and not Hub.bot.has("skip") and not Input.is_action_just_pressed("dodge") and not Input.is_action_just_pressed("ui_accept") and not Hub.t_held.get("skip", false):
		await get_tree().process_frame
		t += get_process_delta_time()
		if not is_inside_tree():
			return
	cam.release()
	cam.want = minf(ow + 2.5, IsoCam.FAR)
	await _wait(.5)
	if not is_inside_tree():
		return
	player.control = true
	boss.engage()
	if ui:
		ui.boss_bar(boss)
func _wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout
func phase_banner(n: int) -> void:
	if ui:
		ui.banner(DB.u("phase") + " " + "I".repeat(n + 1), boss.col)

func _on_boss_dead(b: Actor) -> void:
	seal = -1
	enemies.erase(b)
	for e in enemies.duplicate():
		if not e.dead:
			e.hp = 0
			e.die({"type": "shadow", "dir": Vector3.FORWARD, "kb": 0.0, "back": false, "crit": false, "src": "boss"})
	hz.L.clear()
	for p in Projectile.pool:
		if is_instance_valid(p):
			p.off()
	Audio.boss(false)
	slowmo(1.6, .3)
	VFX.shake(1.0)
	player.inv = 4
	var id: String = b.id
	Profile.count(id)
	_xp(int(DB.xp_enemy(b.D.xp, ml) * 1.0))
	if player.dmg_taken - stat.get("pre", 0.0) < 1:
		Profile.count("flawless")
	if ui:
		ui.boss_bar(null)
	await _wait(2.2)
	if not is_inside_tree():
		return
	var c: Vector3 = layout.rooms[-1].c
	for r in layout.rooms:
		if r.kind == "boss":
			c = r.c
			state[r.id].cleared = true
			for g in gates.get(r.id, []):
				g.set_shut(false)
	var luck := _luck()
	var n := 3 + int(cfg.diff) / 2
	for i in n:
		Drop.spawn({"item": Items.make(ml + 1, Items.roll_rarity(luck * 2.2, 1 if i else 2))}, c)
	if randf() < .16 + .08 * int(cfg.diff):
		Drop.spawn({"item": Items.make(ml + 1, 4, "", DB.items.boss_leg[id].pick_random() if DB.items.boss_leg[id] is Array else DB.items.boss_leg[id])}, c)
	Drop.spawn({"mat": "heart", "n": 1 + int(cfg.diff)}, c)
	Drop.spawn({"mat": "essence", "n": 2 + int(cfg.diff)}, c)
	drop_gold(c, 30)
	var u := Usable.make("portal", 0)
	u.position = Vector3(c.x, 0, c.z) + Vector3(-2.5, 0, -2.5)
	u.rotation.y = PI / 4
	add_child(u)
	usables.append(u)
	VFX.burst("magic", u.position + Vector3.UP, Vector3.UP, null, 2)
	set_obj("obj_portal")
	player.rig.action("victory")
	checkpoint()

func portal() -> void:
	if over:
		return
	_finish(true)
func _finish(win: bool) -> void:
	over = true
	player.control = false
	Hub.clear()
	VFX.time_reset()
	for d in Drop.live.duplicate():
		if win and is_instance_valid(d) and not d.d.has("orb"):
			if d.d.has("item"):
				d._take_item()
			else:
				d._take(player)
	ended.emit(win)
func _on_death(_a: Actor) -> void:
	slowmo(1.2, .35)
	Audio.play("death", player.global_position)
	if ui:
		ui.boss_bar(null)
	await _wait(1.9)
	if is_inside_tree() and not over:
		_finish(false)

# ---------------------------------------------------------------- uccisioni e bottino
func _luck() -> float:
	return diff.loot * (1.0 + _mod_loot()) * (1.35 if player.buffs.has("luck") else 1.0) * (1 + .03 * int(cfg.get("floor", 0)))
func _mod_loot() -> float:
	var t := 0.0
	for m in mods:
		t += DB.bal.modifiers[m].loot
	return t
func _xp(n: int) -> void:
	stat.xp += n
	Profile.add_xp(n)
func _on_kill(e: Enemy) -> void:
	enemies.erase(e)
	if over:
		return
	if e.is_boss:
		return
	stat.kills += 1
	if cfg.has("orda"):  # prova di carico: niente bottino né rallentamenti
		return
	kill_n = kill_n + 1 if kill_t > 0 else 1
	kill_t = .3
	if kill_n == 5:  # strage: breve dilatazione del tempo
		slowmo(.16, .35)
		VFX.shake(.3)
	Profile.count("kills")
	var x := DB.xp_enemy(e.D.xp, ml) * (4 if e.elite else 1) * (.35 if e.summoned and boss else 1.0) * (1 + .15 * int(cfg.diff)) * (1.0 if e.elite else float(DB.bal.crowd_xp))
	_xp(int(ceilf(x)))
	if e.elite:
		stat.elites += 1
		Profile.count("elites")
		drop_loot(e.global_position, 1.8, 1, 1)
		drop_gold(e.global_position, 6)
		if randf() < .5:
			Drop.spawn({"mat": "essence", "n": 1}, e.global_position)
	elif not (e.summoned and boss):
		if randf() < .06:
			drop_loot(e.global_position, 1.0, 0, 1)
		if randf() < .35:
			drop_gold(e.global_position, 1)
		if randf() < .07:
			Drop.spawn({"orb": 1}, e.global_position)
		if randf() < .10:
			Drop.spawn({"mat": "iron" if randf() < .5 else "silk", "n": 1}, e.global_position)
		if randf() < .02:
			Drop.spawn({"pot": "hp"}, e.global_position)
	var left := queue.any(func(q): return q.r == e.room); for o in enemies: if o.room == e.room and not o.dead: left = true
	if not left and state.has(e.room) and state[e.room].spawned and not state[e.room].cleared and wave.is_empty():
		state[e.room].cleared = true
		Audio.play("clear", player.global_position, 1.1)
		checkpoint()
func drop_loot(p: Vector3, luck: float, minr: int, n: int) -> void:
	for i in n:
		Drop.spawn({"item": Items.make(ml, Items.roll_rarity(_luck() * luck, minr))}, p)
func drop_gold(p: Vector3, k: int) -> void:
	var tot: float = 4.0 * k * pow(1.065, ml - 1) * diff.gold * (1.5 if "fortune" in mods else 1.0) * randf_range(.8, 1.3) * (1 + player.s.get("gold", 0.0))
	var n := clampi(1 + k / 3, 1, 7)
	for i in n:
		Drop.spawn({"gold": maxi(int(tot / n), 1)}, p)
func open_chest(u: Usable) -> void:
	var rare := u.kind == "chest_rare"
	var p := u.global_position + Vector3(.5, 0, .5)
	drop_gold(p, 12 if rare else 6)
	drop_loot(p, 2.2 if rare else 1.2, 1 if rare else 0, 2 if rare else 1)
	Drop.spawn({"mat": ["iron", "silk"].pick_random(), "n": randi_range(1, 3) + (2 if rare else 0)}, p)
	if randf() < (.8 if rare else .4):
		Drop.spawn({"pot": "hp" if randf() < .65 else "en"}, p)
	u.set_meta("opened", true)
func secret_open(c: int) -> void:
	for b in breaks.duplicate():
		if b.secret and b.cor == c:
			b.smash()
	var r: Rect2i = layout.cors[c].rect
	layout.release(Vector3(r.position.x + r.size.x * .5, 0, r.position.y + r.size.y * .5) * 2, r.size.x + 1, r.size.y + 1)
	var rm: int = layout.cors[c].b
	if not state[rm].get("found", false):
		state[rm].found = true
		Profile.count("secrets")
		Audio.play("secret", player.global_position)
		if ui:
			ui.banner(DB.u("secret_found"), Color(.75, .6, 1))
func blessing(b: String, p: Vector3) -> void:
	player.buff(b, 90.0)
	player.heal(player.max_hp * .35)
	VFX.ring(p, 4, Color(.4, .8, 1), .7)
	VFX.burst("heal", player.center(), Vector3.UP, Color(.4, .8, 1), 1.3)
	Audio.play("shrine", p)
	if ui:
		ui.banner(DB.u("bless_" + b), Color(.5, .85, 1))

# ---------------------------------------------------------------- servizi per attori
func ask_token(e: Enemy, ranged: bool) -> bool:
	var n := 0
	for t in tokens:
		if tokens[t] == ranged:
			n += 1
	if token_cd > 0 or n >= int(DB.bal.tokens[1 if ranged else 0]) + int(int(cfg.diff) > 1):
		return false
	tokens[e] = ranged
	token_cd = .2
	return true
func free_token(e: Enemy) -> void:
	tokens.erase(e)
func hazard(p: Vector3, r: float, dmg: float, t: float, o := {}) -> void:
	hz.add("c", p, r, 0, 0, dmg, t, o)
func hazard_line(p: Vector3, yaw: float, len_: float, w: float, dmg: float, t: float, o := {}) -> void:
	hz.add("l", p, len_, w, yaw, dmg, t, o)
func hazard_ring(p: Vector3, a: float, b: float, dmg: float, t: float, o := {}) -> void:
	hz.add("r", p, a, b, 0, dmg, t, o)
func hazard_blast(p: Vector3, r: float, dmg: float, o := {}) -> void:
	VFX.ring(p, r, o.get("col", Color(.7, .3, 1)), .35)
	Audio.play("blast", p)
	if player.flat_to(p).length() < r + .2:
		player.take(dmg, p, o)
func trap_dmg() -> float:
	return player.max_hp * .13 * (1 + .12 * int(cfg.diff))
func breakables(p: Vector3, r: float, dir := Vector3.ZERO, deg := 360.0) -> Array:
	return breaks.filter(func(b): var d: Vector3 = b.global_position - p; d.y = 0; return d.length() < r + b.half.x and (deg > 350 or d.length() < .8 or rad_to_deg(dir.angle_to(d)) < deg * .5 + 12))
func breakables_line(a: Vector3, b: Vector3, w: float) -> Array:
	return breaks.filter(func(x): var q := Geometry3D.get_closest_point_to_segment(x.global_position, a, b); return q.distance_to(x.global_position) < w * .5 + x.half.x)
func free_spot(p: Vector3, fb: Vector3) -> Vector3:
	return layout.free_spot(p, fb)
func ray_floor(a: Vector3, d: Vector3, n: float) -> Vector3:
	return layout.ray(a, d, n)
func lose_target() -> void:
	for e in enemies:
		if not e.is_boss and e.state in [Enemy.S.CHASE, Enemy.S.CIRCLE]:
			e.goal = player.global_position
			e.set_state(Enemy.S.SEARCH, 3.0)
			e.alert = 0
func darken(t: float) -> void:
	world.dark = maxf(world.dark, t)
func slowmo(t: float, k: float) -> void:
	VFX.slow(t, k)
func popup(p: Vector3, tx: String, c := Color.WHITE, sc := 1.0) -> void:
	float_.add(p, tx, c, sc)
func dmg_number(e: Enemy, n: float, o: Dictionary) -> void:
	e.set_meta("bar", 4.0)
	if not Settings.v.dmgnum:
		return
	var c: Color = {"poison": Color(.55, 1, .3), "bleed": Color(1, .25, .2), "shadow": Color(.78, .55, 1)}.get(o.type, Color(.96, .93, .88))
	if o.crit:
		c = Color(1, .82, .3)
	var minor: bool = o.src in ["dot", "proc", "shade", "dominion"]
	float_.damage(e, n, c, (1.45 if o.crit else .95) * (.72 if minor else 1.0), o.crit, minor)
func interact() -> bool:
	if near:
		near.use()
		return true
	return false
func hud_loot(n: String, c: Color) -> void:
	if ui:
		ui.loot(n, c)
func set_obj(k: String) -> void:
	objective = k

# ---------------------------------------------------------------- checkpoint
func checkpoint() -> void:
	if over or not player or player.dead or cfg.has("orda"):
		return
	var cl := []
	for k in state:
		if state[k].cleared and state[k].seen:
			cl.append(k)
	var seen := []
	for k in state:
		if state[k].seen:
			seen.append(k)
	var safe := room
	if layout.rooms[room].kind in ["boss", "ambush", "event"] and not state[room].cleared:
		safe = layout.cors[layout.rooms[room].doors[0]].a
	var op := []
	for i in usables.size():
		if usables[i].used:
			op.append(i)
	var c := cfg.duplicate(true)
	c.cleared = cl
	c.seen = seen
	c.safe = safe
	c.opened = op
	c.hp = player.hp / player.max_hp
	c.found = state.keys().filter(func(k): return state[k].get("found", false)); c.stat = stat.duplicate(true); Profile.d.run = c; Profile.save_game()
func _restore() -> void:
	for k in cfg.cleared:
		state[int(k)].cleared = true
		state[int(k)].spawned = true
	for k in cfg.seen:
		state[int(k)].seen = true
	for k in cfg.found:
		for c in layout.cors:
			if c.b == int(k):
				for b in breaks.duplicate():
					if b.secret and b.cor == c.id:
						state[int(k)].found = true
						b.smash()
	for i in cfg.opened:
		if int(i) < usables.size():
			usables[int(i)].set_open()
	player.global_position = layout.free_spot(layout.rooms[int(cfg.safe)].c + Vector3(1.6, 0, 1.6), layout.rooms[int(cfg.safe)].c)
	player.hp = player.max_hp * maxf(cfg.hp, .3)
	cam.snap()
	for r in layout.rooms:
		if r.kind == "boss" and state[r.id].cleared:
			var u := Usable.make("portal", 0)
			u.position = r.c + Vector3(-2.5, 0, -2.5)
			u.rotation.y = PI / 4
			add_child(u)
			usables.append(u)
			set_obj("obj_portal")

# ---------------------------------------------------------------- riscaldamento
## Mostra per qualche fotogramma, dietro la schermata di caricamento, nemici ed effetti: compila gli shader in anticipo.
var _warm: Node3D
func warm() -> void:
	_warm = Node3D.new()
	add_child(_warm)
	var i := 0
	var D: Dictionary = DB.dungeons[theme]
	for k in D.pool.keys() + [D.boss]:
		var r := Rig.make(k)
		_warm.add_child(r)
		r.position = player.global_position + Vector3(i * 1.2 - 3, 0, -2)
		i += 1
	VFX.pri = 3
	for k in VFX.P:
		VFX.burst(k, player.global_position + Vector3(0, 1, -1))
	VFX.distort(player.center(), 1.0)
	swarm.L.append({"p": player.center(), "v": Vector3.UP, "e": null, "t": 0.0, "w": 1.0, "m": 0.0, "o": {}, "c": Color.WHITE})
	VFX.slash(player.center(), 0, 2.5)
	VFX.ring(player.global_position, 2)
	VFX.tele(0, player.global_position, 0, 1, 0, .1)
	VFX.ghost(player.rig)
	VFX.blood(player.global_position)
	for m in 8:
		VFX.glow(m, player.center(), Vector3.ONE, Color.WHITE, .3)
	VFX.pri = 1
	for q in [{"orb": 1}, {"gold": 1}, {"mat": "iron"}, {"pot": "hp"}]:
		var mi := MeshInstance3D.new()
		mi.mesh = QuadMesh.new()
		mi.material_override = Mats.shader("orb") if q.has("orb") else (Drop._icon("mat_iron") if q.has("mat") else Drop._mat(Color.WHITE))
		_warm.add_child(mi)
		mi.global_position = player.center()
	for r in _warm.get_children():
		if r is Rig:
			for m in r.meshes:
				m.set_instance_shader_parameter("dissolve", .3)
func unwarm() -> void:
	if is_instance_valid(_warm):
		_warm.queue_free()
	swarm.L.clear()
	VFX.clear()
