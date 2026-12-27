class_name Enemy extends Actor

enum S {SLEEP, PATROL, CHASE, CIRCLE, ATTACK, HIT, STUN, FLEE, DEAD, SPAWN, SEARCH}
const ORGANIC:= ["human", "beast", "insect", "demon"]
var id: String
var D: Dictionary
var state:= S.PATROL
var st_t:= 0.0
var room:= -1
var dmg:= 10.0
var def_:= 0.0
var spd:= 3.0
var poise:= 1.0
var untargetable:= false
var elite:= ""
var summoned:= false
var atk:= {}
var cds:= []
var hits:= []
var home: Vector3
var goal: Vector3
var path:= PackedVector3Array()
var path_t:= 0.0
var think:= 0.0
var circ:= 1.0
var alert:= 0.0
var los:= false
var tele:= []
var scale_k:= 1.0
var meta: Dictionary
var walk:= 0.0
var shield:= 0.0
var regen:= 0.0
var is_boss:= false
var aura_col:= Color.BLACK
var v5_separation := Vector3.ZERO

func setup(k: String, level: int, elite_:= "") -> void:
	id = k
	D = DB.enemies[k] if DB.enemies.has(k) else DB.bosses[k]
	lv = level
	elite = elite_

func _ready() -> void:
	var g:= DB.growth(lv)
	var df: Dictionary = Run.cur.diff
	radius = D.r
	height = D.h
	max_hp = D.hp * g * df.hp * DB.bal.enemy_hp * (3.4 if elite else 1.0) * (1.35 if "iron" in Run.cur.mods else 1.0)
	hp = max_hp
	dmg = D.dmg * g * df.dmg * DB.bal.get("enemy_dmg", 1.5) * (1.3 if elite else 1.0)
	def_ = D.def * g
	spd = D.spd * (1.2 if "frenzy" in Run.cur.mods else 1.0) * (1.35 if elite == "swift" else 1.0)
	poise = D.get("poise", 9.0) + (3 if elite else 0)
	_setup_body(4)
	rig = Rig.make(id)
	add_child(rig)
	meta = DB.anim_meta[id]
	var w: Array = D.get("weapon", [])
	for i in w.size():
		if w[i]:
			rig.equip("rl"[i], w[i])
	scale_k = (1.22 if elite else randf_range(0.95, 1.05))
	rig.scale = Vector3.ONE * scale_k
	radius *= scale_k
	height *= scale_k
	if elite:
		aura_col = Color(DB.bal.elite[elite].c)
		rig.param("aura", Color(aura_col, 0.9))
		var l:= OmniLight3D.new()
		l.light_color = aura_col
		l.omni_range = 4
		l.light_energy = 1.3
		l.position.y = 1.2
		add_child(l)
	if D.get("ghost", false):
		rig.param("ghost", - 0.45)
	if elite == "warded":
		shield = max_hp * 0.3
	for a in D.get("atk", []):
		cds.append(randf() * float(a.cd) * 0.5)
	home = global_position
	goal = home
	circ = 1.0 if randf() < 0.5 else -1.0
	yaw = randf() * TAU
	rig.rotation.y = yaw
	think = randf() * 0.3

func player() -> Player:
	return Run.cur.player
func set_state(s: int, t:= 0.0) -> void:
	state = s
	st_t = t

func rise() -> void:
	set_state(S.SPAWN, 0.95)
	rig.play("spawn", 0, 1.0)
	VFX.burst("dust", global_position)
	VFX.ring(global_position, 1.2, Color(0.5, 0.3, 0.8))
	alert = 6

func _physics_process(dt: float) -> void:
	if dead: return
	var started := Time.get_ticks_usec()
	_physics_step(dt)
	if is_instance_valid(Run.cur):
		Run.cur.v5_enemy_phys_us += Time.get_ticks_usec()-started

func _physics_step(dt: float) -> void:
	if dead:
		return
	var p:= player()
	var d:= p.global_position - global_position
	d.y = 0
	var L:= d.length()
	if L > 34 and not is_boss:
		rig.visible = false
		rig.set_process(false)
		return
	if not rig.visible:
		rig.visible = true
		rig.set_process(true)
	_tick_status(dt)
	if not dead and p is Duellante: tattica(dt)
	if dead:
		return
	st_t -= dt
	alert -= dt
	think -= dt
	for i in cds.size():
		cds[i] -= dt
	if elite == "vampire" and hp < max_hp and state == S.ATTACK:
		hp += max_hp * 0.012 * dt
	if think <= 0:
		var crowd:= Run.cur.enemies.size()
		think = randf_range(0.20,0.34) if Settings.mobile and id == "skeleton" and L > 5.0 else randf_range(0.16, 0.28) * (1.0 if crowd < 30 else 1.8)
		rig.skip = 1 if crowd < 24 or is_boss else (2 if crowd < 60 or L < 5 else 3)
		_sense(p, L)
		if not is_boss:
			_decide(p, d, L)
	var mv:= Vector3.ZERO
	match state:
		S.PATROL:
			mv = _patrol()
		S.SEARCH:
			mv = _follow(goal, 0.75)
			if st_t <= 0:
				set_state(S.PATROL)
		S.CHASE:
			mv = _follow(p.global_position, 1.0)
		S.CIRCLE:
			mv = _circle(d, L)
		S.FLEE:
			mv = - d.normalized() * spd
			_face(d, dt, 8)
			if st_t <= 0:
				set_state(S.CHASE)
		S.ATTACK:
			_attack_tick(dt, p, d, L)
			mv = atk.get("mv", Vector3.ZERO)
		S.HIT, S.SPAWN:
			if st_t <= 0:
				set_state(S.CHASE)
		S.STUN:
			if st_t <= 0:
				set_state(S.CHASE)
	_move(mv, dt)

func _sense(p: Player, L: float) -> void:
	los = L < 22 and not Run.cur.layout.blocked(global_position, p.global_position)
	if p.hidden() or p.dead:
		if L > 2.0 or p.dead:
			if state in [S.CHASE, S.CIRCLE]:
				goal = p.global_position
				set_state(S.SEARCH, 3.0)
				alert = 0
		return
	var see:= los and L < (15.0 if alert > 0 else 11.0) and (alert > 0 or L < 5 or fwd().dot(flat_to(p.global_position).normalized()) > - 0.1)
	if see:
		if alert <= 0:
			_wake()
		alert = 5.0
		if state in [S.PATROL, S.SEARCH, S.SLEEP]:
			set_state(S.CHASE)

func _wake() -> void:
	Audio.creature(D.sfx, "alert", global_position)
	for e in Run.cur.enemies:
		if e != self and not e.dead and e.alert <= 0 and e.global_position.distance_to(global_position) < 8:
			e.alert = 5.0
			if e.state in [S.PATROL, S.SLEEP]:
				e.set_state(S.CHASE)

func _decide(p: Player, d: Vector3, L: float) -> void:
	if state not in [S.CHASE, S.CIRCLE] or p.dead:
		return
	if alert <= 0 and L > 16:
		set_state(S.PATROL)
		goal = home
		return
	if D.has("dodge") and p.act.size() and L < 3.5 and randf() < D.dodge * 0.35 and rig.has("dodge"):
		atk = {"mv": - d.normalized() * 7.5 if randf() < 0.5 else d.normalized().cross(Vector3.UP) * 7 * circ, "ev": [], "t": 0.0, "dur": 0.4, "n": -1}
		rig.play("dodge", 0.05)
		set_state(S.ATTACK, 9)
		return
	if D.get("blink", false) and L < 3.2 and randf() < 0.12:
		_blink(p)
		return
	var ranged: bool = D.role == "ranged"
	if ranged and L < 3.6 and los and state != S.FLEE and randf() < 0.3:
		set_state(S.FLEE, 0.8)
		return
	if los or L < 3:
		var i:= _pick(L)
		if i >= 0 and Run.cur.ask_token(self, D.atk[i].has("proj") or D.atk[i].has("aoe")):
			_begin(i, p)
			return
	if ranged:
		set_state(S.CIRCLE if los and L < D.keep + 2.5 else S.CHASE)
	else:
		set_state(S.CIRCLE if los and L < 2.3 and _pick(L) < 0 else S.CHASE)

func _pick(L: float) -> int:
	var o:= []
	for i in D.atk.size():
		var a: Dictionary = D.atk[i]
		if cds[i] <= 0 and L - radius < a.rng and not (a.has("leap") and L < 2.2) and not (a.has("proj") and L < 2.5):
			o.append(i)
	return o.pick_random() if o.size() else -1

func _blink(p: Player) -> void:
	VFX.burst("smoke", center())
	var a:= randf() * TAU
	var q: Vector3 = Run.cur.free_spot(p.global_position + Vector3(sin(a), 0, cos(a)) * 8, p.global_position)
	global_position = q
	reset_physics_interpolation()
	VFX.burst("wisp", center())
	Audio.play("teleport", q)


func _patrol() -> Vector3:
	if st_t <= 0:
		st_t = randf_range(2.5, 6)
		var a:= randf() * TAU
		var q:= home + Vector3(sin(a), 0, cos(a)) * randf_range(1, 4)
		goal = q if not Run.cur.layout.solid(q) and not Run.cur.layout.blocked(home, q) else home
	var d:= flat_to(goal)
	return d.normalized() * minf(spd * 0.38, d.length() * 2) if d.length() > 0.4 else Vector3.ZERO

func _follow(to: Vector3, k: float) -> Vector3:
	if los or global_position.distance_to(to) < 2.0:
		path = []
		var d:= flat_to(to)
		return d.normalized() * spd * k if d.length() > radius + 0.8 else Vector3.ZERO
	path_t -= get_physics_process_delta_time()
	if path_t <= 0:
		path_t = randf_range(0.5, 0.9)
		path = Run.cur.layout.find_path(global_position, to)
	while path.size() and flat_to(path[0]).length() < 0.7:
		path.remove_at(0)
	return flat_to(path[0]).normalized() * spd * k if path.size() else Vector3.ZERO

func _circle(d: Vector3, L: float) -> Vector3:
	var want: float = D.get("keep", 3.2 + radius)
	if randf() < 0.004:
		circ = - circ
	var n:= d.normalized()
	return (n.cross(Vector3.UP) * circ * 0.55 + n * clampf((L - want) * 0.7, -1, 1)) * spd * 0.62

func _move(mv: Vector3, dt: float) -> void:
	mv *= speed_mult()*(1.25 if st.has("rabbia") else 1.0)
	var guard := Settings.mobile and id == "skeleton"
	if state == S.ATTACK or is_boss:
		v5_separation = Vector3.ZERO
	elif not guard or (Engine.get_physics_frames()+get_instance_id()) % 2 == 0:
		v5_separation = Vector3.ZERO
		for e in Run.cur.near_enemies(global_position, radius + 0.3):
			if e == self or e.dead: continue
			var v := global_position-e.global_position
			v.y = 0.0
			var m := radius+e.radius+0.18
			var l2 := v.length_squared()
			if l2 < m*m:
				var l := sqrt(l2)
				v5_separation += (v/l if l>0.01 else Vector3(randf()-0.5,0,randf()-0.5))*(m-l)*7.0
	var sep := v5_separation
	var pv: Vector3 = global_position - player().global_position
	pv.y = 0
	if pv.length() < radius + 0.35 and state != S.ATTACK:
		sep += pv.normalized() * 4
	if is_boss:
		sep = Vector3.ZERO
	knock = knock.move_toward(Vector3.ZERO, 32 * dt)
	velocity = velocity.move_toward(mv, 40 * dt) if state != S.ATTACK else mv
	var keep:= velocity
	velocity += knock + (Vector3.ZERO if state == S.ATTACK else sep)
	velocity.y = 0
	if velocity.length() > 0.02:
		move_and_slide()
	velocity = keep
	if absf(global_position.y) > 0.0001: global_position.y = 0
	if state in [S.CHASE, S.PATROL, S.SEARCH] and mv.length() > 0.3:
		_face(mv, dt, 9)
	elif state == S.CIRCLE:
		_face(flat_to(player().global_position), dt, 8)
	rig.rotation.y = yaw
	if state in [S.PATROL, S.CHASE, S.CIRCLE, S.SEARCH, S.FLEE]:
		_loco(mv)

func _loco(mv: Vector3) -> void:
	var v:= mv.length()
	if v < 0.25:
		rig.play("idle", 0.2)
		return
	var l:= mv.rotated(Vector3.UP, - yaw) / v
	var a:= "walk"
	if l.z > 0.6:
		a = "run" if v > lerpf(meta.get("walk", 1.5), meta.get("run", 3.5), 0.4) else "walk"
	elif l.z < - 0.6:
		a = "walk_b"
	else:
		a = "walk_l" if l.x > 0 else "walk_r"
	rig.play(a, 0.18, clampf(v / (float(meta.get(a, 2.0)) * scale_k), 0.5, 2.2))

func _face(d: Vector3, dt: float, k: float) -> void:
	if d.length() > 0.05:
		yaw = lerp_angle(yaw, atan2(d.x, d.z), 1 - exp(- k * dt))


func _begin(i: int, p: Player) -> void:
	var a: Dictionary = D.atk[i]
	var sp:= float(a.hit) / (1.1 if id == "archer" else (1.25 if id == "golem" else 0.65))
	cds[i] = float(a.cd) * randf_range(0.85, 1.25)
	set_state(S.ATTACK, 9)
	rig.play(a.a, 0.08, sp)
	var ev:= [[a.hit / sp, _strike.bind(a)]]
	if a.has("hit2"):
		ev.append([a.hit2 / sp, _strike.bind(a)])
	atk = {"n": i, "a": a, "t": 0.0, "dur": rig.length(a.a) / sp * 0.94, "hit": a.hit / sp, "ev": ev, "mv": Vector3.ZERO, "aim": p.global_position}
	if a.has("leap"):
		atk.leap = [maxf(a.hit / sp - 0.22, 0), a.hit / sp, 0.0]
	if a.has("aoe"):
		tele = VFX.tele(0, p.global_position, 0, a.aoe, 0, atk.hit)
		atk.aim = p.global_position
	elif a.has("nova"):
		tele = VFX.tele(0, global_position, 0, a.nova, 0, atk.hit)
	elif not a.has("proj"):
		atk.tl = true
	Audio.creature(D.sfx, "attack", global_position)

func _attack_tick(dt: float, p: Player, d: Vector3, L: float) -> void:
	var a:= atk
	a.t += dt
	if a.n >= 0:
		var lock: float = a.hit * 0.35
		if a.t < lock and not p.hidden():
			_face(d, dt, 7)
		if a.get("tl", false) and a.t >= a.hit * 0.35:
			a.tl = false
			var r: float = a.a.rng + radius + (a.a.get("leap", 0.0) * 0.0)
			tele = VFX.tele(1, global_position, yaw, r, a.a.arc, a.hit * 0.65)
		if a.has("leap"):
			if a.t < a.leap[0]:
				a.leap[2] = clampf(L - radius - 0.8, 0, a.a.leap)
			a.mv = fwd() * a.leap[2] / (a.leap[1] - a.leap[0]) if a.t >= a.leap[0] and a.t < a.leap[1] else Vector3.ZERO
	while a.ev.size() and a.t >= a.ev[0][0]:
		var e: Array = a.ev.pop_front()
		e[1].call()
		if atk != a or dead:
			return
	if a.t >= a.dur:
		atk = {}
		Run.cur.free_token(self)
		set_state(S.CHASE)

func out_dmg(m: float) -> float:
	if st.has("comando"): m*=1.15
	if st.has("vendetta") or st.has("rabbia"): m*=1.25
	if st.has("ira"):
		m *= 1.0 + st.ira.v
	if st.has("fiacco"):
		m *= 1.0 - st.fiacco.v
	return dmg * m * randf_range(0.9, 1.1) * (1.0 - (player().s.get("poison_weak", 0.0) if st.has("poison") else 0.0))
func fx_of(a: Dictionary) -> Dictionary:
	var f: Dictionary = a.get("fx", {}).duplicate()
	if elite == "blazing":
		f.burn = 1
	return {"fx": f, "lv": lv, "ostile":true,"mostro":id,"mutismo":affisso=="Silenzioso"}

func _strike(a: Dictionary) -> void:
	Run.cur.call("strike", self, a, player().hp)
	var p:= player()
	var o:= fx_of(a)
	var d:= flat_to(p.global_position)
	if a.has("proj"):
		var n:= int(a.get("count", 1))
		var dr:= d.normalized() if not p.hidden() else fwd()
		for i in n:
			Projectile.fire(self, center() + dr * (radius + 0.3), dr.rotated(Vector3.UP, (i - (n - 1) * 0.5) * 0.26), {"kind": a.proj, "spd": a.spd, "life": 1.6, "dmg": out_dmg(a.m), "r": 0.28 if a.proj == "arrow" else 0.4, "col": {"void": Color(0.6, 0.2, 1), "fire": Color(1, 0.4, 0.1), "web": Color(0.7, 0.9, 0.7)}.get(a.proj, Color.WHITE), "fx": o.fx, "ostile":true,"mostro":id,"mutismo":affisso=="Silenzioso", "type": "phys" if a.proj == "arrow" else "magic", "lv": lv, "home": a.get("home", 0.0)})
		Audio.play("bow" if a.proj == "arrow" else "cast", global_position)
	elif a.has("aoe"):
		Run.cur.hazard_blast(atk.aim, a.aoe, out_dmg(a.m), o)
		VFX.burst("magic", atk.aim + Vector3.UP * 0.5, Vector3.UP, null, 1.3)
		VFX.light(atk.aim + Vector3.UP, Color(0.6, 0.2, 1), 5)
	elif a.has("nova"):
		Run.cur.hazard_blast(global_position, a.nova, out_dmg(a.m), o)
		VFX.burst("stone" if D.sfx == "stone" else "wisp", global_position + Vector3.UP * 0.3, Vector3.UP, null, 1.4)
		VFX.shake(0.35)
	else:
		VFX.slash(center() - Vector3(0, 0.1, 0), yaw, a.rng + radius * 0.5, a.arc, randf_range(- 0.25, 0.25), atk.get("n", 0) % 2 == 1, Color(aura_col if elite else Color(0.75, 0.7, 0.62), 0.5), 0.2)
		Audio.play("swing", global_position, 0.75)
		if d.length() < a.rng + radius + 0.25 and (rad_to_deg(fwd().angle_to(d)) < a.arc * 0.5 + 6 or d.length() < radius + 0.5):
			o.kb = 6.0 if a.get("tele", false) else 0.0
			if p.take(out_dmg(a.m), global_position, o) and elite == "vampire":
				hp = minf(hp + max_hp * 0.06, max_hp)

func interrupt() -> void:
	if atk.size():
		VFX.cancel(tele)
		atk = {}
		Run.cur.free_token(self)

func stun(t: float) -> void:
	if dead or anti_stun>0: return
	if is_boss:
		add_status("fessura",2.0)
		anti_stun=6.0
		return
	if id=="golem": t*=.5
	anti_stun=t+2.0
	if poise > 50:
		t *= 0.5
	interrupt()
	set_state(S.STUN, t)
	rig.play("stun", 0.1)


func hurt(n: float, o: Dictionary) -> float:
	var R: Dictionary = D.get("res", {})
	var ty: String = o.type
	n *= 1.0 - R.get(ty, 0.0) if ty != "phys" or not R.has("phys") else 1.0 - R.phys
	if ty == "phys":
		var dif:=def_
		if o.src in ["atk","dash_atk"] and player().buffs.has("luna"): dif*=.6
		n *= 1.0 - dif / (dif + 60.0 * DB.growth(o.lv))
	if elite == "shade" and not o.back:
		n *= 0.65
	if untargetable:
		return 0
	if o.src != "dot":
		if id=="skeleton" and state==S.ATTACK and not o.back and not st.has("rotto"): n*=.5
		if id=="knight" and o.crit and not st.has("rotto"): n*=.78
		if st.has("scorta"): n*=.8
		var extra:=.3 if st.has("mark") else 0.0
		if st.has("breccia"): extra+=st.breccia.v
		if st.has("scossa"): extra+=st.scossa.v
		if st.has("fessura"): extra+=.08
		n*=1.35 if st.has("rotto") else 1.0+minf(extra,.35)
		if guardia() and player() is Duellante:
			sbilancia(6.0+(8 if o.crit else 0)+(5 if o.back else 0)+(9 if o.kb>=3 else 0)+minf(20,100*n/max_hp))
	if shield > 0:
		var a:= minf(shield, n * 0.8)
		shield -= a
		n -= a
		if shield <= 0 and a > 0:
			VFX.ring(global_position, 2, Color(0.4, 0.6, 1))
			VFX.burst("magic", center(), Vector3.UP, Color(0.4, 0.6, 1))
	n = maxf(n, 1)
	var prima := hp
	hp -= n
	var ira := Stati.IRA
	if not is_boss and hp > 0 and prima > max_hp * ira.soglia and hp <= max_hp * ira.soglia and player() is Duellante:
		add_status("ira",ira.dur,{"v":ira.v,"fonte":"Sotto metà vita"})
	Run.cur.dmg_number(self, n, o)
	var dot: bool = o.src in ["dot"]
	if not dot:
		flash(Color(1, 0.85, 0.7) if o.crit else Color(1, 1, 1))
		alert = 6
		if state in [S.PATROL, S.SEARCH, S.SLEEP]:
			set_state(S.CHASE)
		VFX.burst("spark", center() + o.dir * - radius * 0.5, o.dir, null, 1.3 if o.crit else 0.8)
		var s: String = D.sfx
		if s in ORGANIC:
			VFX.burst("blood", center(), o.dir, Color(0.22, 0.34, 0.08) if s == "insect" else null, 1.2 if o.crit else 0.8)
			if randf() < 0.35:
				VFX.blood(global_position + o.dir * 0.5, Color(0.07, 0.12, 0.025) if s == "insect" else Color(0.25, 0.01, 0.01), 0.7)
		elif s == "bone":
			VFX.burst("bone", center(), o.dir, null, 0.8)
		elif s in ["stone", "armor"]:
			VFX.burst("stone", center(), o.dir, null, 0.7)
		Audio.hit(s, global_position, o.crit)
		if o.crit:
			VFX.shake(0.08)
		if o.kb != 0 and not is_boss:
			knock = o.dir * o.kb * (1.0 if poise < 2 else 0.45) * (0.0 if poise > 50 else 1.0)
	if hp <= 0:
		die(o)
	elif not dot and not is_boss:
		_react(n, o)
	return n

func _react(n: float, o: Dictionary) -> void:
	if poise > 50 or state in [S.STUN, S.SPAWN]:
		return
	poise -= 0.35 + n / max_hp * 4 + (0.6 if o.kb > 2.5 else 0.0)
	if poise <= 0 or n > max_hp * 0.4:
		poise = D.get("poise", 1.0) + (3 if elite else 0)
		interrupt()
		set_state(S.HIT, 0.32)
		rig.cur = ""
		rig.play("hit", 0.04, 1.1)

func _dot(k: String, s: Dictionary) -> void:
	var R: Dictionary = D.get("res", {})
	var p:= player()
	var n: float = s.dps * 0.5 * (s.get("stacks", 1)) * (1.0 - R.get(k, 0.0))
	var c:= false
	if k=="poison" and p.buffs.has("tossina"): n*=1.25
	if k == "poison":
		VFX.burst("poison", center(), Vector3.UP, null, 0.7)
		if p.s.get("poison_energy", 0) > 0:
			p.regen_energy(p.s.poison_energy)
		if p.s.get("f_plague", 0) > 0 and randf() < p.s.crit:
			c = true
			n *= 1 + p.s.critd
	if n < 0.5:
		return
	hurt(n * p.dmg_mult(), {"type": k, "crit": c, "back": false, "dir": Vector3.ZERO, "kb": 0.0, "src": "dot", "lv": p.lv})

func die(o: Dictionary) -> void:
	if dead:
		return
	var p:= player()
	dead = true
	for a in Run.cur.enemies:
		if not a.dead and a.affisso=="Vendicativo" and a.global_position.distance_squared_to(global_position)<49: a.add_status("vendetta",4)
	if affisso=="Instabile":
		Run.cur.hazard(global_position,3.0,dmg*1.25,1.2,{"lv":lv,"col":Color("ff634d")})
	if affisso=="Maledetto":
		var q0:=global_position
		VFX.field(q0,3.0,Color("b078ff"),3.0)
		p.skills.fields.append({"pos":q0,"r":3.0,"t":3.0,"tick":.01,"every":.35,"fn":func(_f):
			if p.global_position.distance_to(q0)<3: p.add_status("slow",.55,{"v":.35})})
	hp = 0
	interrupt()
	Run.cur.free_token(self)
	collision_layer = 0
	state = S.DEAD

	var cx:= {"e": self, "src": o.src, "d": o.get("d", 0), "via": o.get("via", []), "pc": 1.0, "pos": global_position, "dir": o.dir}
	p.procs.fire("death", cx)
	if st.has("mark"):
		p.procs.later(0.03, func (): if is_instance_valid(self): p.skills.mark_death(self))
	if st.has("poison"):
		if o.type == "poison":
			Profile.count("poison_kills")
		var n:= int(p.s.get("poison_spread", 0))
		if n:
			for e in p.area(global_position, 4.5):
				p.poison(e, n)
	if st.has("bleed") and p.s.leg.has("l_blood"):
		var q:= global_position
		p.procs.later(0.03, func (): p.skills.blast(q, 3.2, 1.2, Color(1, 0.1, 0.1), "blast", {"d": 1, "via": ["l_blood"]}))
	if p.s.get("kill_energy", 0) > 0 and (o.back or p.hidden()):
		p.regen_energy(p.s.kill_energy)
	if elite == "splitting" or "volatile" in Run.cur.mods:
		Run.cur.hazard(global_position, 3.0, dmg * 1.2, 1.0, {"lv": lv})
	_death_fx(o)
	died.emit(self)


func _death_fx(o: Dictionary) -> void:
	Audio.creature(D.sfx, "death", global_position)
	rig.param("flash", Color(1, 1, 1, 0))
	rig.skip = 1
	var crowd:= Run.cur.enemies.size() > 14
	var shadow: bool = o.type == "shadow" or o.src in ["proc", "shade"]
	var heavy: bool = o.crit or absf(o.kb) > 3.0
	rig.play("death", 0.06, 1.7 if crowd else 1.35)
	if D.sfx in ORGANIC:
		VFX.blood(global_position, Color(0.07, 0.12, 0.025) if D.sfx == "insect" else Color(0.25, 0.01, 0.01), 1.6)
	VFX.fx("kill", center(), o.dir)
	if heavy:
		VFX.scar(global_position + o.dir * 0.8, atan2(o.dir.x, o.dir.z), 2.6, Color(0.55, 0.2, 1), 0.8)
	var push: Vector3 = o.dir * (2.6 if heavy else 1.0) * (0.0 if poise > 50 else 1.0)
	var to:= global_position + push
	if Run.cur.layout.solid(to):
		to = global_position
	var tw:= create_tween()
	tw.tween_property(self, "global_position", to, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if heavy and poise <= 50:
		var h:= create_tween()
		h.tween_property(rig, "position:y", 0.7, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		h.tween_property(rig, "position:y", 0.0, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if not shadow:
		tw.tween_interval(0.25 if Settings.mobile else (0.35 if crowd else 1.0))
	tw.tween_callback(func (): VFX.burst("wisp", global_position + Vector3.UP * 0.3))
	tw.tween_method(func (x): rig.param("dissolve", x), 0.0, 1.0, 0.5 if shadow or crowd else 0.9)
	tw.tween_callback(func (): if is_instance_valid(Run.cur): Run.cur.call("release_enemy", self))

const AFFISSI := {
	"Elusivo":"Elusione +15 punti. Colpisci alle spalle.",
	"Vendicativo":"Quando un alleato vicino muore infligge +25% danni per 4 s.",
	"Corazzato":"Perde il 30% di Equilibrio in meno.",
	"Silenzioso":"I suoi colpi bloccano le abilità per 1,3 s. Immunità successiva.",
	"Purificatore":"Rimuove un malus ogni 8 s, esclusa la rottura.",
	"Berserker":"Sotto il 30% di vita guadagna +25% danni e movimento.",
	"Protettore":"Danni diretti subiti dagli alleati entro 5 m −20%.",
	"Maledetto":"Alla morte lascia una zona che rallenta per 3 s.",
	"Instabile":"Esplode dopo 1,2 s. Esci dal cerchio.",
	"Vampirico":"I colpi in mischia rubano vita."
}
const RUOLI := {"skeleton":"Scudo alzato durante la preparazione. Aggira la guardia.","archer":"Riduce la precisione per 2,5 s.","spider":"La tela annulla l’elusione innata.","corrupted":"Rafforza gli alleati vicini del 15%.","hound":"Elusivo durante la corsa.","knight":"Resiste ai critici finché ha Equilibrio.","mage":"Ritarda di 0,6 s le abilità in ricarica.","specter":"Riduce la probabilità di critico.","golem":"Resiste agli stordimenti.","demon":"I colpi provocano ustioni."}
var equilibrio:=100.0
var mini:=false
var affisso:=""
var ricariche:={}
var pulse:=0.0
var clean:=8.0
var tregua:=0.0
var anti_stun:=0.0
var era:=0
func nuova_guardia() -> void:
	equilibrio=100
	mini=false
	affisso=""
	ricariche.clear()
	pulse=0
	clean=8
	tregua=0
	anti_stun=0
	era+=1

func assegna_affisso(seed_:int) -> void:
	if elite!="":
		affisso="Vampirico" if elite=="vampire" else AFFISSI.keys()[seed_%9]

func guardia() -> bool:
	return is_boss or mini or elite!="" or id in ["knight","golem"]

func sbilancia(valore:float) -> void:
	if dead or not guardia() or tregua>0 or untargetable or st.has("rotto"): return
	equilibrio=maxf(0,equilibrio-valore*(.7 if affisso=="Corazzato" else 1.0)*(.38 if is_boss else (.7 if mini else 1.0)))
	if equilibrio>0: return
	var durata:=2.0 if is_boss else (2.5 if mini else 3.0)
	add_status("rotto",durata)
	tregua=durata+3
	Run.cur.popup(center(),"GUARDIA ROTTA",Color("ffcc79"),.94)
	VFX.ring(global_position,2.1,Color("ffc573"))
	if has_method("apri"): call("apri",durata)

func tattica(dt:float) -> void:
	tregua=maxf(0,tregua-dt)
	anti_stun=maxf(0,anti_stun-dt)
	if equilibrio<=0 and not st.has("rotto"): equilibrio=100
	if affisso=="Purificatore":
		clean-=dt
		if clean<=0:
			clean=8
			for k in st.keys():
				if k not in ["rotto","ira","scorta","comando","vendetta","rabbia","tregua"]:
					st.erase(k)
					break
	pulse-=dt
	if pulse>0: return
	pulse=.6
	if affisso=="Berserker" and hp<max_hp*.3: add_status("rabbia",.85)
	if id=="corrupted" or affisso=="Protettore":
		for a in Run.cur.enemies:
			if a!=self and not a.dead and global_position.distance_squared_to(a.global_position)<25:
				if id=="corrupted": a.add_status("comando",.85)
				if affisso=="Protettore": a.add_status("scorta",.85)
