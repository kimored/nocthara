class_name Boss extends Enemy
## Boss a fasi: sceglie pattern dalla lista della fase corrente. Ogni pattern è una coroutine con preavvisi visivi.
var phase := 0
var busy := false
var last := ""
var rest := 1.2
var active := false
var col: Color
var center_pos: Vector3
var spin_dmg := 0.0
var gen := 0

func _ready() -> void:
	is_boss = true
	super()
	max_hp = D.hp * DB.bal.boss_hp * lerpf(.55, 1.0, clampf(lv / 12.0, 0, 1)) * DB.growth(lv) * Run.cur.diff.hp * (1.35 if "iron" in Run.cur.mods else 1.0)
	hp = max_hp
	scale_k = 1.0
	rig.scale = Vector3.ONE
	col = Color(D.color)
	center_pos = global_position
	poise = 99
	untargetable = true
	yaw = 0
	rig.rotation.y = 0
	var l := OmniLight3D.new()
	l.light_color = col
	l.omni_range = 7
	l.light_energy = 1.5
	l.position.y = 2.6
	add_child(l)

func intro() -> void:
	rig.play("roar", .2)
	Audio.creature(D.sfx, "roar", global_position)
	VFX.shake(.6)
	VFX.ring(global_position, 9, col, .9)

func engage() -> void:
	active = true
	untargetable = false
	state = S.CHASE
	alert = 999

func _physics_process(dt: float) -> void:
	if dead:
		return
	if not active:
		rig.rotation.y = yaw
		return
	super(dt)
	if dead:
		return
	rest -= dt
	if state != S.CHASE and state != S.ATTACK:
		state = S.CHASE
	var np := 0
	for i in D.phases.size():
		if hp / max_hp <= D.phases[i]:
			np = i
	if np > phase and not busy:
		phase = np
		_phase_up()
		return
	if not busy and rest <= 0 and not player().dead:
		_next()

func _sense(_p: Player, _L: float) -> void:
	los = true
func _move(mv: Vector3, dt: float) -> void:
	if busy:
		mv = atk.get("mv", Vector3.ZERO)
	elif flat_to(player().global_position).length() < 2.6 + radius:
		mv = Vector3.ZERO
		_face(flat_to(player().global_position), dt, 5)
	super(mv, dt)
func _attack_tick(_dt: float, _p: Player, _d: Vector3, _L: float) -> void:
	pass
func _loco(mv: Vector3) -> void:
	if not busy:
		super(mv)

func w(t: float) -> bool:
	## attesa: falso se il boss è morto o la spedizione è finita
	var g := gen
	await get_tree().create_timer(t / (1.0 + .12 * phase), false, true).timeout
	return is_inside_tree() and not dead and g == gen
func T(t: float) -> float:
	return t / (1.0 + .12 * phase)
func anim(a: String, s := 1.0) -> void:
	rig.cur = ""
	rig.play(a, .12, s * (1.0 + .12 * phase))
func look() -> void:
	var d := flat_to(player().global_position)
	if d.length() > .1:
		yaw = atan2(d.x, d.z)
func turn(t: float) -> void:
	var tw := create_tween()
	var d := flat_to(player().global_position)
	tw.tween_property(self, "yaw", yaw + angle_difference(yaw, atan2(d.x, d.z)), T(t))
func opt(kb := 0.0, fx := {}) -> Dictionary:
	return {"lv": lv, "kb": kb, "fx": fx}

func _phase_up() -> void:
	busy = true
	untargetable = true
	gen += 1
	state = S.ATTACK
	atk = {}
	anim("roar")
	Audio.creature(D.sfx, "roar", global_position)
	VFX.shake(.7)
	VFX.ring(global_position, 10, col, .8)
	Run.cur.phase_banner(phase)
	rig.param("aura", Color(col, .35 * phase))
	player().knock = player().global_position.direction_to(global_position) * -10
	if not await w(1.7):
		untargetable = false
		return
	untargetable = false
	busy = false
	rest = .3

func _next() -> void:
	var L := flat_to(player().global_position).length()
	var o: Array = call("_pool_" + id, L)
	o.erase(last)
	last = o.pick_random()
	busy = true
	state = S.ATTACK
	atk = {}
	var g := gen
	await call(last)
	if g != gen or dead:
		return
	busy = false
	atk = {}
	state = S.CHASE
	rest = [1.1, .8, .55][phase] * randf_range(.8, 1.2)

# ---- mattoni riutilizzabili
func melee(a: String, wind: float, hit: float, r: float, arc: float, m: float, lunge := 0.0, kb := 7.0) -> bool:
	turn(wind * .5)
	anim(a)
	VFX.tele(1, global_position + fwd() * lunge * .0, atan2(flat_to(player().global_position).x, flat_to(player().global_position).z), r + lunge, arc, T(hit), Color(col, 1).lerp(Color(1, .15, .05), .7))
	if not await w(hit - .18):
		return false
	atk.mv = fwd() * lunge / T(.18)
	if not await w(.18):
		return false
	atk.mv = Vector3.ZERO
	VFX.slash(global_position + Vector3(0, 1.3, 0), yaw, r, arc, randf_range(-.15, .15), false, col, .3)
	VFX.shake(.3)
	Audio.play("heavy", global_position)
	var d := flat_to(player().global_position)
	if d.length() < r + .3 and rad_to_deg(fwd().angle_to(d)) < arc * .5 + 5:
		player().take(out_dmg(m), global_position, opt(kb))
	return await w(.45)
func circle(pos: Vector3, r: float, t: float, m: float, kind := "magic", fx := {}) -> void:
	Run.cur.hazard(pos, r, out_dmg(m), T(t), {"lv": lv, "fx": fx, "vfx": kind, "col": col, "kb": 5.0})
func shots(n: int, spread: float, spd_: float, m: float, kind := "void", off := 0.0, home := 0.0) -> void:
	var b := flat_to(player().global_position).normalized() if spread < 6 else Vector3.BACK
	Audio.play("cast", global_position)
	for i in n:
		Projectile.fire(self, center() - Vector3(0, height * .55 - 1.1, 0), b.rotated(Vector3.UP, off + (i - (n - 1) * .5) * spread / maxf(n if spread > 6 else n - 1, 1)), {"kind": kind, "spd": spd_, "life": 3.2, "dmg": out_dmg(m), "r": .42, "size": 1.3, "col": col, "lv": lv, "type": "magic", "home": home})
func summon(k: String, n: int) -> void:
	var alive := Run.cur.enemies.filter(func(e): return e != self and e.summoned).size()
	n = mini(n, (5 if lv < 10 else 9) - alive)
	for i in n:
		var a := TAU * i / n + randf()
		Run.cur.spawn(k, Run.cur.free_spot(center_pos + Vector3(sin(a), 0, cos(a)) * 7, center_pos), "", true)
func lines(n: int, off: float, t: float, len_: float, wd: float, m: float) -> void:
	for i in n:
		Run.cur.hazard_line(global_position, yaw + off + TAU * i / n, len_, wd, out_dmg(m), T(t), {"lv": lv, "col": col, "kb": 5.0})

# ---- Vhorgast
func _pool_boss_king(L: float) -> Array:
	var o := ["k_sweep", "k_slam"] if L < 5.5 else ["k_charge", "k_bones", "k_slam"]
	if phase >= 1:
		o.append_array(["k_spin", "k_grave"])
		if phase >= 2:
			o.append_array(["k_cross", "k_bones"])
	return o
func k_sweep() -> void:
	if await melee("atk1", .6, .94, 5.2, 170, 1.0, 1.6):
		if await melee("atk1b", .3, .56, 5.2, 170, 1.0, 1.4) and phase >= 1:
			await k_slam()
func k_slam() -> void:
	turn(.5)
	anim("atk2")
	var p := global_position + flat_to(player().global_position).limit_length(4.2)
	circle(p, 3.2, 1.12, 1.7, "stone")
	if not await w(1.12):
		return
	Run.cur.hazard_line(global_position, yaw, 13, 1.8, out_dmg(1.2), T(.35), {"lv": lv, "col": col})
	if phase >= 1:
		for s in [-.5, .5]:
			Run.cur.hazard_line(global_position, yaw + s, 13, 1.8, out_dmg(1.2), T(.45), {"lv": lv, "col": col})
	await w(.9)
func k_charge() -> void:
	look()
	anim("roar", 1.6)
	var d := fwd()
	var L := minf(global_position.distance_to(Run.cur.ray_floor(global_position, d, 15)), flat_to(player().global_position).length() + 3)
	VFX.tele(2, global_position, yaw, L, 2.6, T(.85))
	if not await w(.85):
		return
	anim("run", 1.8)
	atk.mv = d * L / T(.5)
	for i in 5:
		if not await w(.1):
			return
		if flat_to(player().global_position).length() < 2.3:
			player().take(out_dmg(1.3), global_position, opt(12))
	atk.mv = Vector3.ZERO
	await melee("atk1", .2, .8, 5.2, 170, 1.1)
func k_bones() -> void:
	anim("cast")
	if not await w(1.1):
		return
	for i in 3 + phase:
		circle(player().global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (0.0 if i == 0 else 3.0), 2.1, .75, 1.1, "bone")
		if not await w(.32):
			return
	await w(.3)
func k_spin() -> void:
	rig.cur = ""
	rig.play("spin", .3, 1.2)
	VFX.tele(0, global_position, 0, 4.6, 0, T(.7))
	if not await w(.7):
		return
	for i in 16:
		var d := flat_to(player().global_position)
		atk.mv = d.normalized() * 3.9
		if i % 2 == 0:
			VFX.slash(global_position + Vector3(0, 1.1, 0), i * 1.9, 4.6, 320, .08, false, col, .3)
			Audio.play("swing", global_position, .6)
		if d.length() < 4.4 and i % 2 == 0:
			player().take(out_dmg(.6), global_position, opt(6))
		if not await w(.2):
			return
	atk.mv = Vector3.ZERO
	anim("stun")
	await w(1.6)
func k_grave() -> void:
	anim("cast")
	if not await w(1.0):
		return
	summon("skeleton", 2 + phase)
	if phase >= 2:
		summon("archer", 1)
		await w(.7)
func k_cross() -> void:
	anim("cast")
	for k in 3:
		lines(4, k * PI / 4, 1.0, 16, 2.0, 1.2)
		if not await w(.8):
			return
	await w(.6)

# ---- Maelkor
func _pool_boss_jailer(L: float) -> Array:
	var o := ["j_swing", "j_slam"] if L < 5.5 else ["j_hook", "j_hook", "j_chains", "j_slam"]
	if phase >= 1:
		o.append_array(["j_spin", "j_brand", "j_chains"])
		if phase >= 2:
			o.append_array(["j_cage", "j_hounds"])
	return o
func j_swing() -> void:
	await melee("atk1", .7, 1.06, 5.0, 190, 1.15, 1.8, 11)
func j_slam() -> void:
	turn(.6)
	anim("atk2")
	circle(global_position + fwd() * 3.0, 3.4, 1.18, 1.8, "stone")
	if not await w(1.18):
		return
	for i in 1 + phase:
		Run.cur.hazard_ring(global_position + fwd() * 3.0, 3.4 + i * 3.0, 6.4 + i * 3.0, out_dmg(1.1), T(.65), {"lv": lv, "col": col})
		if not await w(.5):
			return
	await w(.5)
func j_hook() -> void:
	look()
	anim("cast")
	var d := fwd()
	VFX.tele(2, global_position, yaw, 14, 1.3, T(.72))
	if not await w(.72):
		return
	Audio.play("chain", global_position)
	var a := global_position
	var b := a + d * 14
	VFX.glow(1, (a + b) * .5 + Vector3.UP, Vector3(.35, 1, 7), col, .5, Basis(Vector3.UP, yaw))
	var p := player()
	var q := Geometry3D.get_closest_point_to_segment(p.global_position, a, b)
	if q.distance_to(p.global_position) < 1.0 and p.take(out_dmg(.7), global_position, opt(0, {"stun": .7})):
		var tw := create_tween()
		tw.tween_property(p, "global_position", a + d * 2.6, .28)
		if not await w(.35):
			return
		await melee("atk1", .1, .75, 5.0, 190, 1.2, 0, 12)
	else:
		await w(.7)
func j_chains() -> void:
	anim("cast")
	if not await w(.6):
		return
	var o := randf() * TAU
	for k in 2 + phase:
		for i in 3:
			Run.cur.hazard_line(player().global_position - Vector3(sin(o + k * 1.1), 0, cos(o + k * 1.1)) * 9 + Vector3(cos(o + k * 1.1), 0, -sin(o + k * 1.1)) * (i - 1) * 4.2, o + k * 1.1, 18, 1.5, out_dmg(1.0), T(.95), {"lv": lv, "col": col, "fx": {"slow": .4}})
		if not await w(.75):
			return
	await w(.8)
func j_spin() -> void:
	rig.cur = ""
	rig.play("spin", .3, 1.2)
	VFX.tele(0, global_position, 0, 5, 0, T(.8))
	if not await w(.8):
		return
	for i in 14:
		var d := flat_to(player().global_position)
		atk.mv = d.normalized() * 4.4
		if i % 2 == 0:
			VFX.slash(global_position + Vector3(0, 1.1, 0), i * 1.9, 4.9, 320, .08, false, col, .3)
			Audio.play("swing", global_position, .5)
			if d.length() < 4.8:
				player().take(out_dmg(.7), global_position, opt(8))
		if i % 4 == 3:
			circle(global_position, 2.2, 1.0, .9, "fire", {"burn": 1})
		if not await w(.22):
			return
	atk.mv = Vector3.ZERO
	anim("stun")
	await w(1.8)
func j_brand() -> void:
	anim("roar", 1.2)
	if not await w(.8):
		return
	for i in 5 + phase * 2:
		circle(player().global_position + player().velocity * .35, 2.3, .9, 1.0, "fire", {"burn": 1})
		if not await w(.34):
			return
	await w(.5)
func j_cage() -> void:
	anim("cast")
	var c := player().global_position
	Run.cur.hazard_ring(c, 3.2, 9.0, out_dmg(1.3), T(1.3), {"lv": lv, "col": col})
	if not await w(1.5):
		return
	circle(c, 3.4, .9, 1.5, "fire", {"burn": 1})
	await w(1.2)
func j_hounds() -> void:
	anim("roar")
	if not await w(.9):
		return
	summon("hound", 3)
	await w(.5)

# ---- Nyxara
func _pool_boss_oracle(L: float) -> Array:
	var o := ["o_reap", "o_blink"] if L < 5 else ["o_orbs", "o_stars", "o_blink"]
	if phase >= 1:
		o.append_array(["o_spiral", "o_beams", "o_orbs"])
		if phase >= 2:
			o.append_array(["o_eclipse", "o_twins"])
	return o
func o_reap() -> void:
	if await melee("atk1", .6, .9, 5.4, 200, 1.1, 2.4):
		if phase >= 1:
			await o_blink()
func o_blink() -> void:
	for i in 1 + phase:
		VFX.burst("smoke", center(), Vector3.UP, null, 2)
		VFX.burst("wisp", center())
		var p := player()
		global_position = Run.cur.free_spot(p.global_position - p.fwd() * 3.0, center_pos)
		reset_physics_interpolation()
		look()
		rig.rotation.y = yaw
		VFX.burst("magic", center(), Vector3.UP, col, 1.6)
		Audio.play("teleport", global_position)
		if not await melee("atk1", .2, .86, 5.0, 170, 1.1):
			return
func o_orbs() -> void:
	anim("atk2")
	if not await w(1.1):
		return
	for i in 2 + phase:
		shots(5 + phase, 1.3, 9.5, .8, "void")
		if not await w(.42):
			return
	await w(.4)
func o_stars() -> void:
	anim("cast")
	if not await w(.6):
		return
	for i in 6 + phase * 3:
		circle(player().global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (4.5 if i % 3 else .4), 1.9, .95, 1.0)
		if not await w(.22):
			return
	await w(.7)
func o_spiral() -> void:
	global_position = center_pos
	reset_physics_interpolation()
	VFX.burst("magic", center(), Vector3.UP, col, 2)
	anim("cast")
	if not await w(.8):
		return
	var s := 1.0 if randf() < .5 else -1.0
	for i in 14 + phase * 4:
		shots(5, TAU, 7.0, .7, "void", i * .21 * s)
		if i % 6 == 0:
			anim("cast")
		if not await w(.24):
			return
	await w(.6)
func o_beams() -> void:
	anim("cast")
	var s := 1.0 if randf() < .5 else -1.0
	for i in 6 + phase * 2:
		lines(3, i * .26 * s, .85, 17, 1.5, 1.2)
		if not await w(.36):
			return
	await w(.8)
func o_eclipse() -> void:
	global_position = center_pos
	reset_physics_interpolation()
	anim("cast")
	Run.cur.darken(3.0)
	var a := randf() * TAU
	var safe := center_pos + Vector3(sin(a), 0, cos(a)) * 5.0
	VFX.tele(0, safe, 0, 2.7, 0, T(2.6), Color(.3, 1, .7))
	VFX.tele(0, center_pos, 0, 13, 0, T(2.6), Color(.5, .1, 1))
	VFX.glow(1, safe + Vector3(0, 2, 0), Vector3(1.5, 1, 2), Color(.3, 1, .7), T(2.6), Basis(Vector3.RIGHT, -PI / 2))
	if not await w(2.6):
		return
	VFX.shake(1.0)
	VFX.ring(center_pos, 13, col, .7)
	VFX.light(center_pos + Vector3.UP * 3, col, 9, 18, .6)
	Audio.play("ult", center_pos, .6)
	if player().global_position.distance_to(safe) > 2.9:
		player().take(out_dmg(2.6), center_pos, opt(8).merged({"sure": true}))
	await w(1.4)
func o_twins() -> void:
	anim("roar")
	if not await w(.9):
		return
	summon("specter", 2)
	summon("mage", 1)
	await w(.5)

func hurt(n: float, o: Dictionary) -> float:
	return super(minf(n, max_hp * .12), o)
func stun(_t: float) -> void:
	pass
func die(o: Dictionary) -> void:
	gen += 1
	super(o)
func _death_fx(_o: Dictionary) -> void:
	rig.param("flash", Color(1, 1, 1, 0))
	anim("death", .55)
	Audio.creature(D.sfx, "roar", global_position)
	var tw := create_tween()
	for i in 6:
		tw.tween_callback(func(): VFX.burst("magic", global_position + Vector3(randf_range(-1, 1), randf_range(.5, 2.5), randf_range(-1, 1)), Vector3.UP, col, 1.4); VFX.ring(global_position, 3 + i, col); VFX.shake(.35)); tw.tween_interval(.28)
	tw.tween_method(func(x): rig.param("dissolve", x), 0.0, 1.0, 1.6); tw.tween_callback(queue_free)
