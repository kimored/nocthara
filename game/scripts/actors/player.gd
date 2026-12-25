class_name Player extends Actor
## L'assassino: movimento, combo, scatti, aggancio, frenesia. Le abilità sono in player_skills.gd, le reazioni in combat/procs.gd.
## Priorità delle azioni: scatto > pozioni > suprema > abilità > interazione > attacco. I valori stanno in balance.json (combat, frenzy).
signal attacked(anim: String, spd: float, hits: Array)  ## replicato dai riflessi
signal changed

var s: Dictionary  ## statistiche correnti
var energy := 100.0
var cds := {}  ## abilità -> secondi rimanenti
var act := {}  ## azione in corso
var combo := 0
var combo_t := 0.0
var dodge_n := 2
var dodge_cd := 0.0
var inv := 0.0
var dodge_t := 9.0
var buffs := {}  ## nome -> {t, ...}
var skills: PlayerSkills
var aim := Vector3.FORWARD
var aim_pos := Vector3.ZERO
var streak := 0
var streak_t := 0.0
var dmg_taken := 0.0
var sprinting := false
var trails := []
var death_save := 0.0
var in_smoke := 0.0
var shades: Array[Node3D] = []
var procs: Procs
var C: Dictionary  ## parametri di combattimento
var target: Enemy  ## bersaglio agganciato
var target_t := 0.0
var fz := 0.0  ## frenesia 0..100
var fz_t := 0.0
var tier := 0
var chain := []  ## abilità diverse concatenate di recente
var chain_t := 0.0
var _step := 0.0
var _ghost_t := 0.0
var control := true

func _ready() -> void:
	radius = .4
	height = 1.85
	_setup_body(2)
	rig = Rig.make("assassin", true)
	add_child(rig)
	C = DB.bal.combat
	skills = PlayerSkills.new(self)
	procs = Procs.new(self)
	refresh(true)
	Profile.updated.connect(refresh)
	for sd in ["r", "l"]:
		var t := Trail.new(rig, sd)
		add_child(t)
		trails.append(t)

func refresh(heal := false) -> void:
	var old := max_hp
	s = Profile.stats()
	max_hp = s.hp
	lv = int(Profile.d.lv)
	procs.rebuild()
	hp = max_hp if heal else clampf(hp * max_hp / maxf(old, 1), 0, max_hp)
	look_from_equip(rig)
	changed.emit()

static func look_from_equip(r: Rig) -> void:
	var e: Dictionary = Profile.d.equip
	for p in [["r", "weapon"], ["l", "offhand"]]:
		var w := "dagger%d" % (int(e[p[1]].rar) + 1) if e.has(p[1]) else ""
		if r.get_meta("w" + p[0], "-") != w:
			r.set_meta("w" + p[0], w)
			r.equip(p[0], w)
	for m in r.meshes:
		var sl: String = {"m_hood": "hood", "m_armor": "armor", "m_pauldron": "armor", "m_gloves": "gloves", "m_pants": "pants", "m_boots": "boots", "m_cape": "cloak"}.get(str(m.name), "")
		if sl == "":
			continue
		if sl == "cloak" or sl == "hood":
			m.visible = true
		var c := Color(1, 1, 1, 0)
		if e.has(sl) and int(e[sl].rar) >= 1:
			c = Color(Items.color(e[sl]).lerp(Color(.5, .5, .5), .45), [0, .16, .24, .30, .34, .40][int(e[sl].rar)])
		m.set_instance_shader_parameter("tint", c)

func regen_energy(n: float) -> void:
	energy = minf(energy + n, s.energy)
func heal(n: float) -> void:
	if dead:
		return
	hp = minf(hp + n, max_hp)
func hidden() -> bool:
	return buffs.has("veil") or buffs.has("blink")

func buff(k: String, t: float, o := {}) -> void:
	var b := {"t": t, "max": t}
	b.merge(o)
	buffs[k] = b
	changed.emit()

func dmg_mult() -> float:
	var m: float = 1.0 + s.dmg
	if buffs.has("dominion"):
		m *= 1.4
	if buffs.has("perfect"):
		m *= 1.5
	if buffs.has("fury"):
		m *= 1.3
	return m * (1.0 + DB.bal.frenzy.dmg * tier) * (1.0 + C.chain.dmg * maxi(chain.size() - 1, 0))

func atk_speed() -> float:
	return minf(s.aspd * C.speed * (1.0 + DB.bal.frenzy.aspd * tier) * (1.3 if buffs.has("dominion") else 1.0) * (1.2 if buffs.has("rush") else 1.0), C.max_speed)
func max_dash() -> int:
	return int(C.dash.charges) + int(s.get("dodge_charges", 0))
func restore_dash() -> void:
	dodge_n = mini(dodge_n + 1, max_dash())

# ---------------------------------------------------------------- frenesia
func frenzy(k: String, n := 1.0) -> void:
	var v: float = DB.bal.frenzy[k] * n
	if v > 0:
		v *= 1.0 + s.get("frz", 0.0)
		fz_t = DB.bal.frenzy.grace
	fz = clampf(fz + v, 0, DB.bal.frenzy.max)
	_tier()
func _tier() -> void:
	var T: Array = DB.bal.frenzy.tiers
	var n := 0
	for i in T.size():
		if fz >= T[i] - (6.0 if i < tier else 0.0):
			n = i + 1
	if n > tier:
		VFX.at(2, VFX.fx.bind("frenzy" if n == 4 else "tier", global_position, fwd(), .7 + n * .1))
		if n == 4:
			Run.cur.popup(center() + Vector3(0, 1.0, 0), DB.u("frenzy"), Color(.85, .6, 1), 1.4)
			Audio.play("ult", global_position, 1.5)
			Profile.count("frenzy")
	if n != tier:
		tier = n
		rig.param("aura", Color(.45, .16, 1, tier * .035))

# ---------------------------------------------------------------- ciclo
func _physics_process(dt: float) -> void:
	if dead:
		return
	_tick(dt)
	_aim()
	var mv := Hub.move() if control else Vector2.ZERO
	var dir := Vector3(mv.x, 0, mv.y)
	var stun := st.has("stun")
	if not stun and control:
		_inputs(dir)
	var want := Vector3.ZERO
	var spd: float = DB.bal.run * s.move * speed_mult() * (1.35 if hidden() else 1.0) * (1.0 + DB.bal.frenzy.move * tier)
	sprinting = Hub.held("sprint") and dir.length() > .5 and act.is_empty() and control
	if act.size():
		_run_action(dt)
		if act.size():
			var f: float = act.get("walk", .0)
			want = dir * spd * f
			if act.has("vel"):
				want += act.vel.call(act.t) * act.spd
	elif not stun:
		want = dir * spd * (DB.bal.sprint if sprinting else 1.0)
	var acc := 95.0 if want.length() > .1 else 70.0
	velocity = velocity.move_toward(want, acc * dt) if not (act.has("vel")) else want
	knock = knock.move_toward(Vector3.ZERO, 40 * dt)
	velocity += knock
	velocity.y = 0
	move_and_slide()
	velocity -= knock
	global_position.y = 0
	# orientamento
	var face: Vector3 = act.get("dir", Vector3.ZERO) if act.size() else (dir if dir.length() > .1 else Vector3.ZERO)
	if face.length() > .1:
		yaw = lerp_angle(yaw, atan2(face.x, face.z), 1.0 - exp(-(30.0 if act.size() else 18.0) * dt))
	rig.rotation.y = yaw
	var lv_ : Vector3 = velocity.rotated(Vector3.UP, -yaw) / DB.bal.run
	rig.set_loco(Vector2(lv_.x, lv_.z).limit_length(1.42), 1.0 if hidden() and velocity.length() > 1 else 0.0, dt)
	rig.loco_speed(clampf(velocity.length() / maxf(minf(velocity.length(), DB.bal.run * (1.42 if sprinting else 1.0)), .1), .8, 1.5))
	if stun and rig.act != "stun":
		rig.action("stun", 1, true)
	elif not stun and rig.act == "stun":
		rig.stop_action()
	_steps(dt)
	RenderingServer.global_shader_parameter_set("player_pos", global_position)

func _steps(dt: float) -> void:
	if velocity.length() > 2.5 and act.is_empty():
		_step -= dt * velocity.length()
		if _step <= 0:
			_step = 1.75
			Audio.step(Run.cur.theme if Run.cur else "cata", hidden())
			if sprinting:
				VFX.burst("dust", global_position + Vector3(0, .1, 0), Vector3.UP, null, .6)

func _tick(dt: float) -> void:
	_tick_status(dt)
	inv = maxf(inv - dt, 0)
	dodge_t += dt
	combo_t -= dt
	death_save -= dt
	in_smoke -= dt
	target_t -= dt
	chain_t -= dt
	if chain_t <= 0:
		chain.clear()
	fz_t -= dt
	if fz_t <= 0 and fz > 0:
		fz = maxf(fz - DB.bal.frenzy.decay * dt, 0)
		_tier()
	procs.tick(dt)
	_ghost_t -= dt
	if tier >= 3 and _ghost_t <= 0 and velocity.length() > 5:
		_ghost_t = .13 if tier > 3 else .22
		VFX.at(0, VFX.ghost.bind(rig, Color(.4, .15, 1, .7), .3, null, null, .25))
	if combo_t <= 0 and act.is_empty():
		combo = 0
	streak_t -= dt
	if streak_t <= 0:
		streak = 0
	regen_energy(s.enreg * dt * (2.0 if buffs.has("dominion") or buffs.has("vigor") else 1.0))
	if not (Run.cur and "thirst" in Run.cur.mods):
		heal(max_hp * s.hpreg * dt)
	for k in cds.keys():
		cds[k] -= dt * (1.0 if k.begins_with("pot") else 1.0 + DB.bal.frenzy.cdr * tier)
		if cds[k] <= 0:
			cds.erase(k)
			Audio.ui("ready", -10)
	if dodge_n < max_dash():
		dodge_cd -= dt
		if dodge_cd <= 0:
			dodge_n += 1
			dodge_cd = C.dash.cd
	for k in buffs.keys():
		buffs[k].t -= dt
		if buffs[k].t <= 0:
			buffs.erase(k)
			skills.buff_end(k)
			changed.emit()
	skills.tick(dt)
	rig.param("ghost", lerpf(0.0, .62, float(hidden())))

func _aim() -> void:
	var v := get_viewport()
	var cam := v.get_camera_3d()
	var d := Vector3.ZERO
	if Hub.bot.has("aim"):
		d = Hub.bot.aim
		aim_pos = global_position + d
	elif Hub.dev == "kbm" and cam:
		var m := v.get_mouse_position()
		var o := cam.project_ray_origin(m)
		var n := cam.project_ray_normal(m)
		if n.y < -.01:
			aim_pos = o + n * ((.9 - o.y) / n.y)
			aim_pos.y = 0
			d = flat_to(aim_pos)
	else:
		var j := Hub.stick_aim()
		if j != Vector2.ZERO:
			d = Vector3(j.x, 0, j.y)
			aim_pos = global_position + d * 7
		else:
			var e := nearest(global_position, 11.0, Vector3.ZERO)
			if e and Settings.v.auto_aim:
				d = flat_to(e.global_position)
				aim_pos = e.global_position
			else:
				var mv := Hub.move()
				d = Vector3(mv.x, 0, mv.y) if mv.length() > .2 else fwd()
				aim_pos = global_position + d.normalized() * 6
	if d.length() > .05:
		aim = d.normalized()

func nearest(p: Vector3, r: float, dir := Vector3.ZERO, deg := 360.0, skip := []) -> Enemy:
	var best: Enemy = null
	var bs := 1e9
	if not Run.cur:
		return null
	for e in Run.cur.near_enemies(p, r):
		if e.dead or e.untargetable or e in skip:
			continue
		var d: Vector3 = e.global_position - p
		d.y = 0
		var l := d.length() - e.radius
		if l > r:
			continue
		var a := 0.0
		if dir != Vector3.ZERO:
			a = rad_to_deg(dir.angle_to(d))
			if a > deg * .5 and l > .6:
				continue
		var sc := l + a * .05 - (2.0 if e.st.has("mark") else 0.0)
		if sc < bs and not Run.cur.layout.muro(p, e.global_position):
			bs = sc
			best = e
	return best

## Aggancio intelligente: pesa angolo, distanza, vita residua, marchio e bersaglio precedente
func acquire(d: Vector3, r: float) -> Enemy:
	var best: Enemy = null
	var bs := 1e9
	for e in Run.cur.near_enemies(global_position, r):
		if e.dead or e.untargetable:
			continue
		var v := flat_to(e.global_position)
		var l := v.length() - e.radius
		var a := rad_to_deg(d.angle_to(v)) if v.length() > .1 else 0.0
		if l > r or (a > C.lock.deg * .5 and l > 1.0):
			continue
		var sc: float = l + a * .035 + e.hp / e.max_hp * .5 - (1.5 if e.st.has("mark") else 0.0) - (C.lock.stick if e == target and target_t > 0 else 0.0)
		if sc < bs and (l < .9 or not Run.cur.layout.muro(global_position, e.global_position)):
			bs = sc
			best = e
	if best:
		target = best
		target_t = C.lock.keep
	return best

# ---------------------------------------------------------------- input
## t < ca: impegnato; ca..can: annullabile in un'abilità; dopo can: anche in un nuovo attacco. Lo scatto annulla sempre.
func _inputs(dir: Vector3) -> void:
	if Hub.peek("dodge") and dodge_n > 0 and not act.has("nododge") and (not act.has("dash") or act.t >= act.can):
		Hub.consume("dodge")
		_dodge(dir)
		return
	for p in [["potion1", "hp"], ["potion2", "en"]]:
		if Hub.peek(p[0]):
			Hub.consume(p[0])
			drink(p[1])
	if act.size() and act.t < act.get("ca", 0.0):
		return
	if Hub.peek("ult") and Profile.d.ult != "" and skills.use(Profile.d.ult, dir):
		Hub.consume("ult")
		return
	var L: Array = Profile.d.load
	for i in 3:
		if Hub.peek("skill%d" % (i + 1)) and L[i] != "":
			if skills.use(L[i], dir):
				Hub.consume("skill%d" % (i + 1))
				return
	if act.size() and act.t < act.get("can", 0.0):
		return
	if Hub.peek("interact") and Run.cur and Run.cur.interact():
		Hub.consume("interact")
		return
	if Hub.peek("attack") or Hub.held("attack"):
		Hub.consume("attack")
		_attack(dir)

func drink(k: String) -> void:
	if Profile.d.pot[k] <= 0 or cds.has("pot_" + k):
		Audio.ui("deny")
		return
	Profile.d.pot[k] -= 1
	cds["pot_" + k] = 6.0
	if k == "hp":
		heal(max_hp * .45)
		VFX.burst("heal", center())
	else:
		regen_energy(s.energy * .7)
		VFX.burst("magic", center())
	Audio.play("potion", global_position)
	changed.emit()

# ---------------------------------------------------------------- azioni
## o: {a, spd, rs (velocità sola animazione), dur, can, ca, ev:[[t,Callable]], vel:Callable, dir, walk, full, inv}
func start(o: Dictionary) -> void:
	o.merge({"t": 0.0, "spd": 1.0, "walk": 0.0, "full": false, "ev": []})
	act = o
	if o.has("a"):
		rig.action(o.a, o.get("rs", o.spd), o.full, o.get("blend", .05))
	if not o.has("dur"):
		o.dur = rig.length(o.a)
	if not o.has("ca"):  # finestra di annullamento: subito dopo l'ultimo impatto
		o.ca = minf(o.get("can", 0.0), (o.ev[-1][0] + C.after_hit) if o.ev.size() else 0.0)
	if o.has("inv"):
		inv = maxf(inv, o.inv)

func _run_action(dt: float) -> void:
	var a := act
	a.t += dt * a.spd
	while a.ev.size() and a.t >= a.ev[0][0]:
		var e: Array = a.ev.pop_front()
		e[1].call()
		if act != a:
			return
	if a.t >= a.dur:
		act = {}
		if a.has("end"):
			a.end.call()

func _attack(dir: Vector3) -> void:
	var i := combo % 4
	var c: Dictionary = C.combo[i]
	var spd := atk_speed()
	var dash: bool = dodge_t < C.dash.atk_window
	var t := acquire(aim, C.lock.range + (1.5 if dash else 0.0))
	var d := flat_to(t.global_position).normalized() if t and flat_to(t.global_position).length() > .05 else aim
	var gap := clampf((flat_to(t.global_position).length() - t.radius - 1.1) if t else .5, 0, C.lock.warp)
	var lunge: float = gap + .1 if t else c.lunge * .7
	var run: bool = dash or sprinting or (velocity.length() > DB.bal.run * .9 and dir.dot(d) > .5)
	var an: String = "atk_run" if i == 0 and run else c.a
	combo = i + 1
	combo_t = C.combo_window
	for tr in trails:
		tr.go(c.can / spd + .08)
	var mult: float = c.mult * (C.dash.atk_mult if dash else 1.0)
	var fin := i == 3
	var sc := "dash_atk" if dash else "atk"
	if lunge > 1.5:  # affondo rapido sul bersaglio
		VFX.at(0, VFX.ghost.bind(rig, Color(.45, .18, 1), .26, null, null, .35))
		VFX.at(0, VFX.fx.bind("dash", global_position, -d))
	start({"a": an, "spd": spd, "dir": d, "walk": C.walk, "can": c.can, "ca": c.hit + C.after_hit, "blend": .035,
		"ev": [[.04, func(): Audio.play("swing", global_position, randf_range(.95, 1.2) - i * .05)], [c.hit, func(): _combo_hit(c, d, mult, fin, sc)]],
		"vel": func(tt: float) -> Vector3: return d * (lunge / .12) if tt > c.hit - .11 and tt < c.hit + .01 else Vector3.ZERO})
	attacked.emit(c.a, spd, [[c.hit, mult, c.r, c.arc]])
	procs.fire("attack", {"src": sc, "e": t, "pos": global_position, "dir": d})

func _combo_hit(c: Dictionary, d: Vector3, mult: float, fin: bool, sc: String) -> void:
	var ex: float = s.get("finisher", 0.0) if fin else 0.0
	var r: float = c.r * (1 + ex * .5) * (1.0 + .05 * tier)
	var y := Vector3(0, 1.05 if not fin else .55, 0)
	var yw := atan2(d.x, d.z)
	VFX.pri = 2
	VFX.slash(global_position + y + d * .25, yw, r, c.arc, c.tilt, c.flip, trail_col(), .22)
	VFX.pri = 1
	if tier >= 2:  # la frenesia aggiunge fendenti d'eco
		VFX.slash(global_position + y + d * .5, yw + randf_range(-.4, .4), r * 1.15, c.arc, -c.tilt + randf_range(-.5, .5), not c.flip, trail_col().lerp(Color(.8, .75, 1), .4), .26)
	var hits := area(global_position + d * .3, r, d, c.arc)
	var kills := 0
	for e in hits:
		deal(e, mult * (1 + ex), {"kb": c.kb, "src": sc, "fin": fin})
		kills += int(e.dead)
	if hits.size():
		regen_energy(DB.bal.energy_hit + hits.size() * .5)
		VFX.hitstop(C.hitstop.fin if fin else (C.hitstop.kill if kills else C.hitstop.hit), fin or kills > 0)
		VFX.shake(.24 if fin else (.14 if kills else .07))
		Hub.rumble(.7 if fin else .3, .08)
	if fin:
		VFX.at(2, VFX.fx.bind("fin", global_position + d * 1.0, d, r / 3.4))
		frenzy("combo")
		procs.fire("combo", {"src": sc, "pos": global_position + d, "dir": d, "e": hits[0] if hits.size() else null})
		if s.get("f_storm", 0) > 0:
			skills.wave(d, 1.0)
		if s.leg.has("m_storm"):
			skills.free_dance()
		if s.get("poison_burst", 0) > 0:
			for e in hits:
				if e.st.has("poison"):
					deal(e, 0, {"flat": e.st.poison.dps * e.st.poison.stacks * e.st.poison.t * s.poison_burst, "type": "poison", "nocrit": true, "src": "burst"})

func trail_col() -> Color:
	return Color(.35, 1, .25) if buffs.has("venom") else Color(.5, .22, 1)

func area(p: Vector3, r: float, dir := Vector3.ZERO, deg := 360.0) -> Array:
	var o := []
	if not Run.cur:
		return o
	for e in Run.cur.near_enemies(p, r):
		if e.dead or e.untargetable:
			continue
		var d: Vector3 = e.global_position - p
		d.y = 0
		if d.length() > r + e.radius:
			continue
		if deg < 359 and d.length() > e.radius + .5 and rad_to_deg(dir.angle_to(d)) > deg * .5 + 8:
			continue
		o.append(e)
	for b in Run.cur.breakables(p, r, dir, deg):
		b.smash()
	return o

## Infligge danni a un nemico. o: {kb, src, type, crit, flat, nocrit, fin, back, d (profondità reazione), via (reazioni attraversate)}
func deal(e: Enemy, mult: float, o := {}) -> float:
	if e.dead:
		return 0
	var ty: String = o.get("type", "phys")
	var src: String = o.get("src", "atk")
	var direct: bool = not src in ["dot", "burst"]
	var dep: int = o.get("d", 0)
	var n: float = o.flat if o.has("flat") else s.atk * mult * dmg_mult() * randf_range(.94, 1.06)
	var dir := e.flat_to(global_position).normalized()
	var back: bool = o.get("back", false) or (direct and e.fwd().dot(dir) < -.35)
	var crit: bool = not o.get("nocrit", false) and (o.get("crit", false) or randf() < s.crit)
	if direct:
		if buffs.has("veil") and src != "shade" and dep == 0:
			n *= 2.2
			back = true
			buffs.veil.t = 0.0
			crit = true
		if buffs.has("faceless"):
			crit = true
			buffs.erase("faceless")
		if back:
			n *= 1.0 + s.backstab
			Profile.count("backstabs")
		if e.hp < e.max_hp * .3:
			n *= 1.0 + s.get("execute", 0.0)
	if crit:
		n *= 1.0 + s.critd
	if e.st.has("mark"):
		n *= 1.3
	n = e.hurt(n, {"type": ty, "crit": crit, "back": back, "dir": -dir, "kb": o.get("kb", 0.0), "src": src, "lv": lv, "d": dep, "via": o.get("via", [])})
	if direct:
		var pc: float = DB.bal.proc.coef.get(src, .4)
		frenzy("hit", clampf(pc, .15, 1.0))
		streak += 1
		streak_t = 3.0
		Profile.set_max("streak", streak)
		if s.leech > 0:
			heal(minf(n * s.leech, max_hp * .03))
		if randf() < s.get("bleed", 0.0) * maxf(pc, .3) and ty == "phys":
			e.add_status("bleed", 4.0, {"dps": s.atk * .28})
		if buffs.has("venom") or s.leg.has("m_venom"):
			poison(e, 2 if src == "knives" and buffs.has("venom") else 1)
		if crit:
			frenzy("crit", pc)
			if dep == 0:
				VFX.fx("crit", e.center(), -dir)
				VFX.hitstop(C.hitstop.crit)
			if s.leg.has("l_crit"):
				regen_energy(3 * pc)
			if s.get("f_storm", 0) > 0:
				reduce_cds(.3 * pc)
		var cx := {"e": e, "src": src, "d": dep, "via": o.get("via", []), "pc": pc, "pos": e.global_position, "dir": -dir}
		procs.fire("hit", cx)
		if crit:
			procs.fire("crit", cx)
		if back:
			procs.fire("back", cx)
		if e.dead:
			frenzy("kill")
			cx.pc = maxf(pc, .5)
			procs.fire("kill", cx)
	return n

func poison(e: Enemy, n: int) -> void:
	var v := DB.skill_val("venom", maxi(Profile.rank("venom"), 1))
	var cur: int = e.st.poison.stacks if e.st.has("poison") else 0
	e.add_status("poison", 4.0 + s.get("poison_dur", 0.0), {"stacks": mini(cur + n, 10 if s.get("f_plague", 0) > 0 else 5), "dps": s.atk * v.mult * (1 + s.get("poison_dmg", 0.0))})
	if s.get("poison_slow", 0) > 0:
		e.add_status("slow", 1.2, {"v": s.poison_slow})

func reduce_cds(t: float) -> void:
	for k in cds:
		if not k.begins_with("pot"):
			cds[k] -= t

func _dodge(dir: Vector3) -> void:
	var X: Dictionary = C.dash
	var d := dir.normalized() if dir.length() > .2 else (-aim if act.is_empty() and Hub.dev == "kbm" and dir == Vector3.ZERO else fwd())
	if dodge_n == max_dash():
		dodge_cd = X.cd
	dodge_n -= 1
	dodge_t = 0
	knock = Vector3.ZERO
	var V: float = X.dist * minf(s.move, 1.3) / X.time
	var from := global_position
	var ev := []
	for i in 4:
		ev.append([i * X.time * .3, func(): VFX.ghost(rig, Color(.45, .18, 1), .32)])
	start({"a": "dash", "dash": true, "dir": d, "full": true, "rs": rig.length("dash") / (X.time + .12), "inv": X.inv, "can": X.cancel, "ca": X.cancel * .6, "dur": X.time + .03, "blend": .02, "ev": ev,
		"vel": func(t: float) -> Vector3: return d * V * (1.12 if t < X.time * .7 else (.72 if t < X.time else .3))})
	for tr in trails:
		tr.go(X.time + .1, .84)
	Audio.play("dodge", global_position, randf_range(1.05, 1.25))
	VFX.at(2, VFX.fx.bind("dash", global_position, -d))
	VFX.scar(global_position + d * X.dist * .5, atan2(d.x, d.z), X.dist, Color(.36, .12, .9), .5, .35)
	procs.fire("dash", {"src": "dash", "pos": from, "dir": d})
	if s.leg.has("l_dodge"):
		skills.delayed_blast(from, 2.6, 1.5, .35)

func perfect_dodge() -> void:
	if dodge_t > 5:
		return
	dodge_t = 9
	Profile.count("perfect")
	regen_energy(25)
	inv = maxf(inv, .3)
	buff("focus", 1.0)
	Run.cur.slowmo(.35, .45)
	if s.get("f_perfect", 0) > 0:
		reduce_cds(s.f_perfect)
	if s.leg.has("m_perfect"):
		buff("perfect", 4.0)
	frenzy("perfect")
	restore_dash()
	VFX.at(2, VFX.fx.bind("perfect", global_position))
	procs.fire("perfect", {"src": "dash", "pos": global_position, "dir": fwd()})
	Audio.play("perfect", global_position)
	Run.cur.popup(center() + Vector3(0, .9, 0), DB.u("perfect"), Color(.7, .85, 1), 1.1)

# ---------------------------------------------------------------- danni subiti
func take(n: float, from: Vector3, o := {}) -> bool:
	if dead or not control:
		return false
	if inv > 0:
		if dodge_t < DB.bal.perfect_window + .10 and not o.get("ground", false):
			perfect_dodge()
		return false
	var ev: float = s.eva + (.4 if in_smoke > 0 else 0.0)
	if randf() < ev and not o.get("sure", false):
		Run.cur.popup(center() + Vector3(0, .6, 0), DB.u("evaded"), Color(.7, .7, .8), .8)
		return false
	var red: float = s.def / (s.def + 60.0 * DB.growth(o.get("lv", lv)))
	n *= (1.0 - red)
	if o.get("type", "phys") != "phys":
		n *= 1.0 - s.res
	if st.has("exposed"):
		n *= 1.2
	if buffs.has("ward"):
		n *= .7
	hp -= n
	dmg_taken += n
	damaged.emit(self, n)
	flash(Color(1, .2, .2))
	streak = 0
	frenzy("hurt", clampf(n / max_hp * 8.0, .3, 1.5))
	procs.fire("hurt", {"src": "hurt", "pos": global_position, "dir": (from - global_position).normalized()})
	Audio.play("hurt", global_position)
	VFX.burst("blood", center(), (global_position - from).normalized())
	VFX.shake(clampf(n / max_hp * 3.0, .1, .6))
	Hub.rumble(.8, .15)
	if o.has("fx"):
		for k in o.fx:
			if k == "slow":
				add_status("slow", 2.0, {"v": o.fx.slow})
			elif k == "stun":
				add_status("stun", o.fx.stun)
				act = {}
			elif k == "poison":
				add_status("poison", 4.0, {"dps": n * .16, "stacks": 1})
			elif k == "burn":
				add_status("burn", 3.0, {"dps": n * .2, "tick": .5})
	if o.get("kb", 0.0) > 0:
		knock = (global_position - from).normalized() * o.kb
	if hp <= 0:
		_fatal()
	elif n > max_hp * .12 and act.is_empty() and tier < 3:
		rig.action("hit", 1.1)
	return true

func _dot(k: String, sd: Dictionary) -> void:
	if k == "bleed" or k == "poison" or k == "burn":
		hp -= sd.dps * .5
		if hp <= 0:
			_fatal()

func _fatal() -> void:
	if s.leg.has("m_death") and death_save <= 0:
		hp = max_hp * .3
		death_save = 60
		inv = 1.5
		buff("veil", 3.0)
		VFX.ring(global_position, 5, Color(1, .2, .25), .6)
		VFX.burst("smoke", center(), Vector3.UP, null, 1.6)
		return
	hp = 0
	dead = true
	act = {}
	velocity = Vector3.ZERO
	rig.action("death", 1, true)
	died.emit(self)
