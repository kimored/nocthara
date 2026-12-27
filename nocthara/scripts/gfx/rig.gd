class_name Rig extends Node3D


const UPPER:= ["spine", "chest", "neck", "head", "clav", "uarm", "farm", "hand", "dito", "weapon"]
const PERNO:= Vector3(0.0035, 0, - 0.034)
var char_name: String
var sk: Skeleton3D
var ap: AnimationPlayer
var meshes: Array[MeshInstance3D] = []
var weapons:= {}
var layered:= false
var tree: AnimationTree
var time_scale:= 1.0
var cur:= ""

var act:= ""
var act_t:= 0.0
var act_len:= 0.0
var act_spd:= 1.0
var act_loop:= false
var _ab:= 0.0
var _slot:= 0
var _t:= [0.0, 0.0]
var _up:= 0.0
var _legs:= 0.0
var _bp:= Vector2.ZERO
var moving:= 0.0
var full:= false
var blend_in:= 0.06
var lite:= false
var skip:= 1
var squash:= 0.0
var _lp:= Vector3.INF
var _sm:= Vector3.ZERO
var _vel:= Vector3.ZERO
var _model: Node3D
var cloth: SpringBoneSimulator3D
var _grav:= []
var aria:= Vector3.ZERO
var _tv:= 0.0
var _occhi:= 1.4
var _acc:= 0.0
var v5_pose_clock := 0.0
var _n:= randi() % 8

static func make(n: String, layered_:= false, lite_:= false, ritratto:= false) -> Rig:
	var r:= Rig.new()
	r.lite = lite_
	r.char_name = n
	r.layered = layered_
	r._build(ritratto)
	return r

func _build(ritratto:= false) -> void:
	var s: Node3D = (load("res://assets/chars/%s%s.glb" % [char_name, "_lite" if lite else ""]) as PackedScene).instantiate()
	add_child(s)
	_model = s
	sk = s.find_children("*", "Skeleton3D", true, false)[0]
	sk.name = "Skeleton3D"
	var m:= Mats.pbr("chars", char_name, "hero", {"emi_mul": 2.6}) if char_name == "assassin" else (Mats.pbr("chars", char_name, "char") if ResourceLoader.exists("res://assets/chars/%s_nrm.png" % char_name) else Mats.pbr("chars", char_name, "hero", {"emi_mul": 2.2, "moon_str": 0.34, "fill": 0.46, "cap": 0.42}))
	# Su tutti i dispositivi conserva lo skin del GLB e i suoi LOD importati. Le armi
	# sono nodi separati e restano visibili anche se il corpo viene scartato.
	var corpo_nemico := char_name != "assassin"
	for c in sk.find_children("*", "MeshInstance3D", true, false):
		if corpo_nemico:
			c.custom_aabb = c.mesh.get_aabb().grow(1.5)
		elif Settings.mobile and not lite and not ritratto:
			# Dettaglio del volto e delle mani anche in gioco sui profili alti.
			var primo_piano := char_name == "assassin" and int(Settings.v.quality) >= 2 and c.name in ["m_head","m_gloves"]
			var reduced:= "res://orda_meshes/%s_%s.res" % [char_name, c.name]
			if not primo_piano and ResourceLoader.exists(reduced):
				c.mesh = load(reduced)
		c.material_override = m
		c.lod_bias = (1.4 if Settings.mobile else 2.0) if char_name.begins_with("boss_") else (1.5 if char_name == "assassin" else [0.5, 0.7, 1.0][int(Settings.v.outline)]) * (0.45 if Settings.mobile else 1.0)
		if char_name == "assassin" and not lite:
			# Il materiale del protagonista è separato dagli altri utilizzatori di hero.
			var stoffa := c.name in ["m_hood","m_cape","m_pants"]
			var metallo := c.name in ["m_pauldron","m_gloves","m_boots","m_armor"]
			var volto := c.name in ["m_head","m_body"]
			var finitura := Vector3(float(stoffa),float(metallo),float(volto))
			c.material_override = Mats.pbr("chars","assassin","hero",{
				"emi_mul":2.15, "moon_str":.54, "cap":1.12 if ritratto else 1.65,
				"finitura":finitura, "ritratto":ritratto, "fill":.49 if ritratto else .55})
			if ritratto: c.lod_bias = 12.0
			elif int(Settings.v.quality) >= 2 and c.name in ["m_head","m_gloves"]: c.lod_bias = 1.65
		meshes.append(c)
	ap = AnimationPlayer.new()
	sk.get_parent().add_child(ap)
	ap.root_node = NodePath("..")
	ap.add_animation_library("", load("res://assets/anim/%s.res" % char_name))
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if layered:
		_build_tree()
	else:
		ap.deterministic = char_name == "assassin"
		play("idle", 0)
	_cloth()

func _cloth() -> void:
	var ch:= []
	for i in sk.get_bone_count():
		var n:= sk.get_bone_name(i)
		if (n.begins_with("cape") and n.ends_with("_0")):
			var j:= 0
			while sk.find_bone(n.trim_suffix("0") + str(j + 1)) >= 0:
				j += 1
			ch.append([n, n.trim_suffix("0") + str(j)])
		elif n.begins_with("flap") and n.ends_with("0"):
			ch.append([n, n.trim_suffix("0") + "1"])
	if ch.is_empty():
		return
	var sp:= SpringBoneSimulator3D.new()
	cloth = sp
	sk.add_child(sp)
	sp.setting_count = ch.size()
	for i in ch.size():
		sp.set_root_bone_name(i, ch[i][0])
		sp.set_end_bone_name(i, ch[i][1])
		sp.set_extend_end_bone(i, true)
		sp.set_end_bone_length(i, 0.22)
		sp.set_stiffness(i, 2.4 if ch[i][0].begins_with("capeHP") else (1.6 if ch[i][0].begins_with("flap") else (0.55 if ch[i][0].begins_with("capeS") else 0.9)))
		sp.set_drag(i, 0.32 if ch[i][0].begins_with("capeH") else 0.45)
		sp.set_gravity(i, 1.0 if ch[i][0].begins_with("capeHP") else (2.0 if ch[i][0].begins_with("capeS") else 3.0))
		sp.set_radius(i, 0.03 if ch[i][0].begins_with("capeH") else 0.05)
		_grav.append(sp.get_gravity(i))
	for b in [["chest", 0.17, 0.5], ["pelvis", 0.17, 0.4], ["thigh_l", 0.1, 0.5], ["thigh_r", 0.1, 0.5]]:
		if sk.find_bone(b[0]) < 0:
			continue
		var c:= SpringBoneCollisionCapsule3D.new()
		c.bone_name = b[0]
		c.radius = b[1]
		c.height = b[2]
		c.position_offset = Vector3(0, 0.12, 0)
		sp.add_child(c)


func _palpebre(dt: float) -> void:
	_occhi -= dt
	if _occhi < - 0.27:
		_occhi = randf_range(1.8, 5.0) if randf() > 0.2 else 0.11
	for m in meshes:
		if m.name == "m_head":
			m.set_instance_shader_parameter("blink", smoothstep(0, 0.07, - _occhi) * (1.0 - smoothstep(0.1, 0.26, - _occhi)))


func vento(dir: Vector3, t: float) -> void:
	for i in _grav.size():
		if not cloth.is_config_individual(i):
			cloth.set_individual_config(i, true)
		var u:= t - i * 0.23
		var forza:= 0.84 + 0.2 * sin(u * 0.7 + 1.3 * sin(u * 0.29)) + 0.08 * sin(u * 2.1 + i)
		for j in cloth.get_joint_count(i):
			var o:= u * 3.4 - j * 1.15 + i * 1.7
			var f: Vector3 = Vector3.DOWN * _grav[i] + dir * forza + Vector3(0.1 * sin(o * 0.6), 0.34 * sin(o), 0.26 * cos(o * 0.8)) * dir.length() * (0.4 + 0.25 * j)
			cloth.set_joint_gravity(i, j, f.length())
			cloth.set_joint_gravity_direction(i, j, f.normalized())

func equip(side: String, weapon: String) -> void:
	if weapons.has(side):
		weapons[side].get_parent().queue_free()
		weapons.erase(side)
	if weapon == "":
		return
	var ba:= BoneAttachment3D.new()
	ba.bone_name = "weapon_" + side
	sk.add_child(ba)
	var w:= Mats.weapon(weapon)
	if sk.find_bone("dito10_" + side) >= 0 and weapon.begins_with("dagger"):
		w.basis = Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP)
		w.position = - (w.basis * PERNO)
	else:
		w.basis = sk.get_bone_global_rest(sk.find_bone("weapon_" + side)).basis.orthonormalized().inverse()
	ba.add_child(w)
	weapons[side] = w
	if weapon == "shield":
		w.position = w.basis * Vector3(0.04, 0, 0.02)
		w.basis = w.basis * Basis(Vector3.UP, 0.5)
	meshes.append(w)
	w.tree_exiting.connect(func (): meshes.erase(w))


func _filo(side: String, u: float) -> Vector3:
	var w: MeshInstance3D = weapons[side]
	if w.has_meta("lab_tip"):
		return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_" + side)) * w.transform * (w.get_meta("lab_base") as Vector3).lerp(w.get_meta("lab_tip"), u)
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("weapon_" + side)) * w.transform * Vector3(0, 0, w.mesh.get_aabb().end.z * u)
func tip(side: String) -> Vector3:
	return _filo(side, 0.97)
func base(side: String) -> Vector3:
	return _filo(side, 0.22)

func param(k: String, val) -> void:
	for m in meshes:
		m.set_instance_shader_parameter(k, val)

func has(a: String) -> bool:
	return ap.has_animation(a)
func length(a: String) -> float:
	return ap.get_animation(a).length


func play(a: String, blend:= 0.12, spd:= 1.0) -> void:
	if not ap.has_animation(a):
		return
	if a == cur and ap.get_animation(a).loop_mode != Animation.LOOP_NONE:
		if absf(ap.speed_scale - spd) > 0.02: ap.speed_scale = spd
		return
	cur = a
	ap.speed_scale = spd
	ap.play(a, blend)
	if ap.get_animation(a).loop_mode == Animation.LOOP_NONE:
		ap.seek(0, false)

func _process(dt: float) -> void:
	_deform(dt)
	if aria != Vector3.ZERO:
		_tv += dt
		vento(aria, _tv)
		_palpebre(dt)
	dt *= time_scale
	if layered:
		var started := Time.get_ticks_usec()
		_advance(dt)
		if is_instance_valid(Run.cur): Run.cur.v5_anim_us += Time.get_ticks_usec()-started
	else:
		_acc += dt
		_n += 1
		var advance_pose := _n % skip == 0
		if Settings.mobile and char_name != "assassin":
			# Stagger guard locomotion, but preserve full-rate hero and threat attacks.
			var locomotion := char_name == "skeleton" and cur in ["idle","walk","walk_b","walk_l","walk_r","run"]
			var interval := 1.0 / (30.0 if locomotion or skip > 1 else 60.0)
			v5_pose_clock += dt / maxf(0.06,Engine.time_scale)
			advance_pose = v5_pose_clock >= interval
			if advance_pose: v5_pose_clock = fmod(v5_pose_clock,interval)
		if advance_pose:
			var started := Time.get_ticks_usec()
			ap.advance(_acc)
			if has_meta("lab_pose"):
				get_meta("lab_pose").aggiorna(_acc)
			_acc = 0.0
			if is_instance_valid(Run.cur): Run.cur.v5_anim_us += Time.get_ticks_usec()-started

func _physics_process(dt: float) -> void:
	var g:= global_position
	_vel = (g - _lp) / dt if _lp != Vector3.INF and dt > 0 else Vector3.ZERO
	_vel.y = 0
	_lp = g

func _deform(dt: float) -> void:
	if dt <= 0 or not is_visible_in_tree():
		return
	var v:= _vel
	var l:= v.length()
	var want:= v / l * minf((l - 14.0) * 0.045, 0.6) if l > 14.0 and l < 90 else Vector3.ZERO
	if want != Vector3.ZERO or _sm != Vector3.ZERO:
		_sm = want if want.length() > _sm.length() else _sm.lerp(want, 1 - exp(-34 * dt))
		if _sm.length() < 0.02:
			_sm = Vector3.ZERO
		for m in meshes:
			if m.get_parent() == sk:
				m.set_instance_shader_parameter("smear", m.global_basis.inverse() * _sm)
	if squash > 0:
		squash = maxf(squash - dt * 6.5, 0)
		var q:= squash * squash
		_model.scale = Vector3(1 + 0.13 * q, 1 - 0.15 * q, 1 + 0.13 * q)


func _build_tree() -> void:
	var bt:= AnimationNodeBlendTree.new()
	var an:= func (n: String) -> AnimationNodeAnimation: var a:= AnimationNodeAnimation.new(); a.animation = n; return a
	var bs:= AnimationNodeBlendSpace2D.new()
	bs.min_space = Vector2(-2, -2)
	bs.max_space = Vector2(2, 2)
	bs.sync = true
	for p in [["idle", Vector2(0, 0)], ["walk", Vector2(0, 0.34)], ["run_f", Vector2(0, 1)], ["run_b", Vector2(0, -1)], ["run_l", Vector2(1, 0)], ["run_r", Vector2(-1, 0)], ["sprint", Vector2(0, 1.42)]]:
		bs.add_blend_point(an.call(p[0]), p[1], -1, p[0])
	bt.add_node("loco", bs)
	bt.add_node("sneakA", an.call("sneak"))
	bt.add_node("sneak", AnimationNodeBlend2.new())
	bt.add_node("lts", AnimationNodeTimeScale.new())
	bt.connect_node("sneak", 0, "loco")
	bt.connect_node("sneak", 1, "sneakA")
	bt.connect_node("lts", 0, "sneak")
	for k in ["", "2"]:
		for q in ["A", "B"]:
			bt.add_node("act" + q + k, an.call("atk1"))
			bt.add_node("seek" + q + k, AnimationNodeTimeSeek.new())
			bt.connect_node("seek" + q + k, 0, "act" + q + k)
		bt.add_node("mix" + k, AnimationNodeBlend2.new())
		bt.connect_node("mix" + k, 0, "seekA" + k)
		bt.connect_node("mix" + k, 1, "seekB" + k)
	var lg:= AnimationNodeBlend2.new()
	var up:= AnimationNodeBlend2.new()
	lg.filter_enabled = true
	up.filter_enabled = true
	for i in sk.get_bone_count():
		var n:= sk.get_bone_name(i)
		var u:= false
		for q in UPPER:
			if n.begins_with(q):
				u = true
		(up if u else lg).set_filter_path(NodePath("Skeleton3D:" + n), true)
	bt.add_node("legs", lg)
	bt.add_node("up", up)
	bt.connect_node("legs", 0, "lts")
	bt.connect_node("legs", 1, "mix")
	bt.connect_node("up", 0, "legs")
	bt.connect_node("up", 1, "mix2")
	bt.connect_node("output", 0, "up")
	tree = AnimationTree.new()
	sk.get_parent().add_child(tree)
	tree.anim_player = tree.get_path_to(ap)
	tree.root_node = NodePath("..")
	tree.tree_root = bt
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.active = true

func action(a: String, spd:= 1.0, full_:= false, blend:= 0.06, from:= 0.0) -> void:
	_slot = 1 - _slot
	act = a
	act_t = from
	act_len = length(a)
	act_spd = spd
	full = full_
	blend_in = blend
	act_loop = ap.get_animation(a).loop_mode != Animation.LOOP_NONE
	for k in ["", "2"]:
		((tree.tree_root as AnimationNodeBlendTree).get_node("act" + "AB"[_slot] + k) as AnimationNodeAnimation).animation = a
	if _up < 0.05:
		_ab = float(_slot)

func stop_action(_b:= 0.12) -> void:
	act = ""

func set_loco(v: Vector2, sneak: float, dt: float) -> void:
	_bp = _bp.lerp(v, 1.0 - exp(-16.0 * dt))
	tree.set("parameters/loco/blend_position", _bp)
	tree.set("parameters/sneak/blend_amount", lerpf(tree.get("parameters/sneak/blend_amount"), sneak, 1.0 - exp(-12.0 * dt)))
	moving = clampf(v.length() * 1.6, 0, 1)

func loco_speed(s: float) -> void:
	tree.set("parameters/lts/scale", s)

func _advance(dt: float) -> void:
	if act != "":
		act_t += dt * act_spd
		if act_loop:
			act_t = fmod(act_t, act_len)
		elif act_t >= act_len:
			act = ""
	_t[_slot] = act_t if act != "" else minf(_t[_slot] + dt, act_len)
	_ab = move_toward(_ab, float(_slot), dt / maxf(blend_in, 0.01))
	var on:= act != ""
	_up = move_toward(_up, 1.0 if on else 0.0, dt / (blend_in if on else 0.14))
	_legs = move_toward(_legs, (1.0 if full else 1.0 - moving) if on else 0.0, dt / (blend_in if on else 0.12))
	for k in ["", "2"]:
		tree.set("parameters/seekA%s/seek_request" % k, _t[0])
		tree.set("parameters/seekB%s/seek_request" % k, _t[1])
		tree.set("parameters/mix%s/blend_amount" % k, _ab)
	tree.set("parameters/legs/blend_amount", smoothstep(0, 1, _legs))
	tree.set("parameters/up/blend_amount", smoothstep(0, 1, _up))
	tree.advance(dt)
	if has_meta("lab_pose"):
		get_meta("lab_pose").aggiorna(dt)
