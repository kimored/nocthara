extends Node3D


const P:= {
	"spark": ["p_spark", 1, 18, 0.35, [4, 11], 50, -9, [0.1, 0.26], 3, "ffd9a0", 1], "crit": ["p_edge", 0, 12, 0.38, [5, 12], 65, -6, [0.14, 0.4], 4, "ffd76a", 1], "shard": ["p_edge", 0, 16, 0.5, [3, 10], 70, -7, [0.12, 0.34], 3, "8a40ff", 1], "blood": ["p_blood", 0, 16, 0.55, [2, 7], 42, -14, [0.05, 0.16], 1, "5a0808", 0], "smoke": ["p_smoke", 0, 14, 1.0, [0.5, 2.2], 180, 0.5, [0.7, 1.7], 2, "17131f", 0],
	"dust": ["p_smoke", 0, 8, 0.7, [0.6, 1.8], 90, 0.2, [0.3, 0.8], 2, "4a4238", 0], "magic": ["p_star", 1, 26, 0.7, [1.5, 6], 180, 1, [0.08, 0.28], 3, "9a50ff", 0], "ember": ["p_ember", 1, 30, 0.9, [1, 6], 180, 2.5, [0.03, 0.1], 1.5, "ff7a20", 0],
	"bone": ["p_shard", 0, 12, 0.8, [2, 6], 60, -14, [0.05, 0.14], 0.5, "a89878", 0], "stone": ["p_shard", 0, 14, 0.8, [2, 7], 60, -14, [0.06, 0.2], 0.5, "4a4640", 0], "poison": ["p_ember", 1, 14, 0.9, [0.4, 1.6], 180, 1.2, [0.04, 0.12], 1, "70ff40", 0],
	"heal": ["p_star", 1, 20, 1.0, [0.4, 1.2], 180, 2.4, [0.08, 0.2], 0.5, "ff5070", 0], "level": ["p_star", 1, 70, 1.5, [2, 7], 180, 1.5, [0.1, 0.35], 2, "ffd070", 0], "wisp": ["p_soft", 1, 12, 0.8, [0.5, 2], 180, 1.8, [0.1, 0.4], 1, "6a30ff", 0], "fire": ["p_flame", 1, 26, 0.7, [1, 5], 180, 3, [0.3, 0.9], 2, "ff6a18", 0]}
var pools:= {}
var idx:= {}
var cam_shake:= 0.0
var _slash:= []
var _glow:= []
var _tele:= []
var _lights:= []
var _decals:= []
var _ghosts:= []
var _dist:= []
var _flare:= []
var _late:= []
var _poses:= {}
var _fxn:= 2
var _stop:= 0.0
var _gap:= 0.0
var v5_wall_us := 0
var v5_gain_sent := -1.0
var _slow:= 0.0
var _slow_k:= 1.0
var pri:= 1
var load_:= 0.0
var dyn:= 1.0
var skipped:= 0
var _gain:= 1.0
var shown:= 0

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_mode = PROCESS_MODE_ALWAYS
	_fxn = int(Settings.v.fx)
	Settings.changed.connect(func (): _fxn = int(Settings.v.fx))
	var mob: bool = Settings.mobile
	for i in 16 if mob else 30:
		_slash.append(_mi(null, "slash"))
	var q:= PlaneMesh.new()
	q.size = Vector2(2, 2)
	for i in 26 if mob else 56:
		_glow.append(_mi(q, "glow"))
	for i in 60:
		_tele.append(_mi(q, "tele"))
	for i in 12 if mob else 26:
		_flare.append(_mi(q, "flare"))
	for i in 0 if mob else 5:
		_dist.append(_mi(q, "distort"))
	for i in 4 if mob else 10:
		var l:= OmniLight3D.new()
		l.visible = false
		l.shadow_enabled = false
		add_child(l)
		_lights.append(l)


func lim(k: String) -> int:
	return int(DB.bal.vfx[k + ("_mobile" if Settings.mobile else "_pc")][_fxn])
func ok(cost: float) -> bool:
	if pri < 3 and load_ + cost > lim("cap") * dyn * [0.5, 0.8, 1.0][pri]:
		skipped += 1
		return false
	load_ += cost
	shown += 1
	return true
func at(p: int, f: Callable) -> void:
	var o:= pri
	pri = p
	f.call()
	pri = o

func _mi(m: Mesh, sh: String) -> MeshInstance3D:
	var i:= MeshInstance3D.new()
	i.mesh = m
	i.material_override = Mats.shader(sh)
	i.visible = false
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.set_meta("t", 0)
	add_child(i)
	return i

func _next(a: Array, k: String) -> Node3D:
	idx[k] = (idx.get(k, -1) + 1) % a.size()
	var n: Node3D = a[idx[k]]
	if n.has_meta("tw") and n.get_meta("tw") is Tween:
		(n.get_meta("tw") as Tween).kill()
	n.set_meta("id", n.get_meta("id", 0) + 1)
	return n

func _make(kind: String) -> GPUParticles3D:
	var c: Array = P[kind]
	var g:= GPUParticles3D.new()
	g.one_shot = true
	g.emitting = false
	g.amount = c[2]
	g.lifetime = c[3]
	g.explosiveness = 0.92
	g.fixed_fps = 30 if Settings.mobile else 60
	g.local_coords = false
	var m:= ParticleProcessMaterial.new()
	m.direction = Vector3(0, 0, 1)
	m.spread = c[5]
	m.initial_velocity_min = c[4][0]
	m.initial_velocity_max = c[4][1]
	m.gravity = Vector3(0, c[6], 0)
	m.scale_min = c[7][0]
	m.scale_max = c[7][1]
	m.damping_min = c[8]
	m.damping_max = c[8] * 1.5
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.15
	m.angle_min = 0.0 if c[10] else -180.0
	m.angle_max = 0.0 if c[10] else 180.0
	if c[10]:
		m.particle_flag_align_y = true
	var gr:= Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(0.6, Color(1, 1, 1, 0.8))
	var gt:= GradientTexture1D.new()
	gt.gradient = gr
	m.color_ramp = gt
	var cu:= Curve.new()
	cu.add_point(Vector2(0, 0.5 if kind in ["smoke", "dust"] else 1.0))
	cu.add_point(Vector2(1, 1.0 if kind in ["smoke", "dust"] else 0.1))
	var ct:= CurveTexture.new()
	ct.curve = cu
	m.scale_curve = ct
	g.process_material = m
	var q:= QuadMesh.new()
	q.size = Vector2(0.25, 1) if c[10] else Vector2.ONE
	var s:= StandardMaterial3D.new()
	s.albedo_texture = load("res://assets/tex/%s.png" % c[0])
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.vertex_color_use_as_albedo = true
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if c[1] else BaseMaterial3D.BLEND_MODE_MIX
	if c[10]:
		s.albedo_texture = load("res://assets/tex/%s.png" % ("p_edge" if c[0] == "p_edge" else "p_dart"))
		s.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		s.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		s.billboard_keep_scale = true
	if c[1]:
		s.albedo_color = Color(2.2, 2.2, 2.2)
	q.material = s
	g.draw_pass_1 = q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_aabb = AABB(Vector3(-6, -4, -6), Vector3(12, 10, 12))
	add_child(g)
	return g

func burst(kind: String, pos: Vector3, dir:= Vector3.UP, col = null, sc:= 1.0) -> void:
	if not ok(P[kind][2] * 0.09 * [0.4, 0.7, 1.0][_fxn]):
		return
	if not pools.has(kind):
		pools[kind] = []
	var a: Array = pools[kind]
	if a.size() < (6 if Settings.mobile else 12):
		a.append(_make(kind))
	idx[kind] = (idx.get(kind, -1) + 1) % a.size()
	var g: GPUParticles3D = a[idx[kind]]
	g.amount_ratio = (0.7 if Settings.mobile and int(Settings.v.fps) == 120 else 1.0) * [0.4, 0.7, 1.0][_fxn] * clampf(1.25 - load_ / maxf(lim("cap"), 1), 0.35, 1.0)
	g.global_position = pos
	if dir.length() > 0.01:
		g.basis = Basis.looking_at(- dir.normalized(), Vector3.RIGHT if absf(dir.normalized().y) > 0.95 else Vector3.UP)
	(g.process_material as ParticleProcessMaterial).color = Color(col) if col != null else Color(P[kind][9])
	g.scale = Vector3.ONE * sc
	g.visible = true
	g.restart()
	g.emitting = true

static var _arcs:= {}
static var _slash_arcs := {}
static func clear_cache() -> void:
	_arcs.clear()
	_slash_arcs.clear()
static func arc_mesh(r: float, w: float, deg: float, snap := true) -> ArrayMesh:
	if snap:
		r = snappedf(r, 0.05)
		w = snappedf(w, 0.05)
	var key:= "%.2f_%.2f_%d_%s" % [r, w, deg, str(snap)]
	if _arcs.has(key):
		return _arcs[key]
	var st:= SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:= 40
	for i in n:
		for k in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var u:= float(i + k[0]) / n
			var a:= deg_to_rad(deg) * (u - 0.5)
			var rr:= lerpf(r - w * sin(PI * clampf(u, 0.04, 0.96)), r, k[1])
			st.set_uv(Vector2(u, k[1]))
			st.add_vertex(Vector3(sin(a) * rr, 0, cos(a) * rr))
	if _arcs.size() >= 256: _arcs.clear()
	_arcs[key] = st.commit()
	return _arcs[key]


func slash(pos: Vector3, yaw: float, r: float, deg:= 150.0, tilt:= 0.0, flip:= false, col:= Color(0.5, 0.22, 1), t:= 0.22, pitch:= 0.0, lab_kind:= 0) -> void:
	if not ok(2.0):
		return
	col.a = minf(col.a, 0.78 if pri == 2 else 0.42)
	var m: MeshInstance3D = _next(_slash, "slash")
	# All slashes have the same radius/width ratio. Share one unit mesh per angle,
	# scaling its transform rather than allocating a differently sized mesh.
	if not _slash_arcs.has(deg): _slash_arcs[deg] = arc_mesh(0.98, 0.4, deg, false)
	m.mesh = _slash_arcs[deg]
	var orientation := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, tilt + (PI if flip else 0.0))
	m.global_transform = Transform3D(orientation.scaled_local(Vector3(r, 1, r)), pos)
	m.set_instance_shader_parameter("col", col)
	m.set_instance_shader_parameter("lab_kind", float(lab_kind))
	_run(m, t)

func _run(m: Node3D, t: float, from:= 0.0) -> void:
	m.visible = true
	m.set_instance_shader_parameter("prog", from)
	var tw:= create_tween()
	tw.tween_method(func (x): m.set_instance_shader_parameter("prog", x), from, 1.0, t); tw.tween_callback(func (): m.visible = false); m.set_meta("tw", tw)

func glow(mode: int, pos: Vector3, size: Vector3, col: Color, t: float, basis_:= Basis()) -> MeshInstance3D:
	if not ok(1.2 if mode != 6 else 0.5):
		return null
	var m: MeshInstance3D = _next(_glow, "glow") if mode != 6 else _next(_flare, "flare")
	m.global_transform = Transform3D(basis_.scaled(size), pos)
	if mode != 6:
		m.set_instance_shader_parameter("mode", float(mode))
	m.set_instance_shader_parameter("col", col)
	_run(m, t)
	return m

func ring(pos: Vector3, r: float, col:= Color(0.5, 0.22, 1), t:= 0.4) -> void:
	glow(0, pos + Vector3(0, 0.08, 0), Vector3(r, 1, r), col, t)


func field(pos: Vector3, r: float, col: Color, t: float) -> void:
	var o:= pri
	pri = 3
	var m:= glow(2, pos + Vector3(0, 0.05, 0), Vector3(r, 1, r), col, 0.4)
	pri = o
	(m.get_meta("tw") as Tween).kill()
	m.set_instance_shader_parameter("prog", 0.0)
	var tw:= create_tween()
	tw.tween_interval(t)
	tw.tween_method(func (x): m.set_instance_shader_parameter("prog", x), 0.0, 1.0, 0.4); tw.tween_callback(func (): m.visible = false); m.set_meta("tw", tw)


func tele(shape: int, pos: Vector3, yaw: float, a: float, b: float, t: float, col:= Color("ff594d")) -> Array:
	var m: MeshInstance3D = _next(_tele, "tele")
	pos.y = 0.06
	if Settings.v.cblind > 0:
		col = Color(1, 0.75, 0.1)
	if shape == 2:
		m.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(b * 0.5, 1, a * 0.5)), pos + Basis(Vector3.UP, yaw) * Vector3(0, 0, a * 0.5))
	else:
		m.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(a, 1, a)), pos)
	m.set_instance_shader_parameter("shape", float(shape))
	m.set_instance_shader_parameter("arc", deg_to_rad(b * 0.5))
	m.set_instance_shader_parameter("inner", b if shape == 3 else 0.0)
	m.set_instance_shader_parameter("col", col)
	_run(m, t)
	return [m, m.get_meta("id")]

func cancel(h: Array) -> void:
	if h.size() == 2 and h[0].get_meta("id") == h[1]:
		h[0].visible = false

func light(pos: Vector3, col: Color, e:= 4.0, r:= 6.0, t:= 0.25) -> void:
	if _fxn == 0 or not ok(2.0):
		return
	var l: OmniLight3D = _next(_lights, "light")
	l.global_position = pos + Vector3.UP * 1.1
	l.light_color = col.lerp(Color(0.8, 0.75, 1), 0.25)
	l.omni_range = minf(r, 8.0)
	l.light_energy = minf(e, 7.0) * 0.24 * clampf(1.2 - load_ / maxf(lim("cap"), 1), 0.3, 1.0) * (0.4 if Settings.v.flash else 1.0)
	l.visible = true
	var tw:= create_tween()
	tw.tween_property(l, "light_energy", 0.0, t)
	tw.tween_callback(func (): l.visible = false); l.set_meta("tw", tw)

func decal_capacity() -> int:
	return 16 if Settings.mobile and int(Settings.v.fps) == 120 else 40

func blood(pos: Vector3, col:= Color(0.25, 0.01, 0.01), sc:= 1.0) -> void:
	if _fxn == 0 or not ok(0.8):
		return
	var d: Decal
	if _decals.size() < decal_capacity():
		d = Decal.new()
		d.texture_albedo = load("res://assets/tex/p_blood.png")
		d.cull_mask = 1
		d.upper_fade = 0.01
		d.lower_fade = 0.01
		d.distance_fade_enabled = true
		d.distance_fade_begin = 30
		add_child(d)
		_decals.append(d)
		d.set_meta("id", 0)
	else:
		# Restrict indexing even if the player warmed a larger pool in a different profile.
		var limit := mini(decal_capacity(), _decals.size())
		idx["decal"] = (idx.get("decal", -1) + 1) % limit
		d = _decals[idx["decal"]]
		if d.has_meta("tw") and d.get_meta("tw") is Tween: (d.get_meta("tw") as Tween).kill()
	var s:= randf_range(0.7, 1.6) * sc
	d.size = Vector3(s, 0.6, s)
	d.rotation.y = randf() * TAU
	d.global_position = Vector3(pos.x, 0.1, pos.z)
	d.modulate = Color(col, 0.85)
	d.visible = true
	var tw:= create_tween()
	var fast := Settings.mobile and int(Settings.v.fps) == 120
	tw.tween_interval(4.0 if fast else 14.0)
	tw.tween_property(d, "modulate:a", 0.0, 1.5 if fast else 4.0)
	tw.tween_callback(d.hide)
	d.set_meta("tw", tw)


func flare(pos: Vector3, size: float, col:= Color(0.7, 0.45, 1), t:= 0.16) -> void:
	var c:= get_viewport().get_camera_3d()
	if c:
		glow(6, pos, Vector3.ONE * size, col, t, c.global_basis.orthonormalized() * Basis(Vector3.BACK, randf_range(- 0.6, 0.6)) * Basis(Vector3.RIGHT, PI * 0.5))

func scar(pos: Vector3, yaw: float, len_: float, col:= Color(0.5, 0.22, 1), t:= 0.9, w:= 0.55) -> void:
	glow(5, Vector3(pos.x, 0.07, pos.z), Vector3(w, 1, len_ * 0.5), col, t, Basis(Vector3.UP, yaw))
func beam(a: Vector3, b: Vector3, w: float, col:= Color(0.5, 0.22, 1), t:= 0.3) -> void:
	var d:= b - a
	if d.length() > 0.2:
		glow(1, (a + b) * 0.5, Vector3(w * 0.55, 1, d.length() * 0.5), col, t, Basis(Vector3.UP, atan2(d.x, d.z)))

func distort(pos: Vector3, r: float, t:= 0.35, amt:= 1.0) -> void:
	var c:= get_viewport().get_camera_3d()
	if _dist.is_empty() or _fxn < 2 or not c or not ok(4.0):
		return
	var m: MeshInstance3D = _next(_dist, "dist")
	m.global_transform = Transform3D((c.global_basis.orthonormalized() * Basis(Vector3.RIGHT, PI * 0.5)).scaled(Vector3.ONE * r), pos)
	m.set_instance_shader_parameter("amt", amt * (0.4 if Settings.v.cam_calm else 1.0))
	_run(m, t)


func fx(id: String, pos: Vector3, dir:= Vector3.FORWARD, k:= 1.0) -> void:
	for l in DB.vfx.get(id, []):
		if l.has("dl"):
			_late.append([l.dl, l, pos, dir, k, pri])
		else:
			_layer(l, pos, dir, k)
func _layer(l: Dictionary, pos: Vector3, dir: Vector3, k: float) -> void:
	var c:= Color(l.get("c", "8038ff"))
	var p:= pos + Vector3(0, l.get("y", 0.0), 0)
	var r: float = l.get("r", 1.0) * k
	var t: float = l.get("t", 0.35)
	var yaw:= atan2(dir.x, dir.z)
	var o:= pri
	pri = clampi(pri + int(l.get("p", 0)), 0, 3)
	match l.k:
		"ring": ring(p, r, c, t)
		"rune": glow(7, p + Vector3(0, 0.09, 0), Vector3(r, 1, r), c, t, Basis(Vector3.UP, randf() * TAU))
		"flare": flare(p, r, c, t)
		"distort": distort(p, r, t, l.get("a", 1.0))
		"burst": burst(l.b, p, dir if l.get("dir", 0) else Vector3.UP, c if l.has("c") else null, r)
		"light": light(p, c, l.get("e", 5.0), r, t)
		"scar": scar(p, yaw + l.get("a", 0.0), r, c, t, l.get("w", 0.55))
		"slash": slash(p, yaw + l.get("ya", 0.0), r, l.get("arc", 170.0), l.get("a", 0.0), l.get("f", 0) > 0, c, t)
		"dome": glow(3, p, Vector3(r, r, r), c, t)
		"shake": shake(l.a)
	pri = o


func pose(r: Rig, a: String, t: float) -> Dictionary:
	var key:= "%s_%.2f" % [a, t]
	if _poses.has(key):
		return _poses[key]
	var an:= r.ap.get_animation(a)
	var o:= {}
	for i in an.get_track_count():
		var b:= r.sk.find_bone(str(an.track_get_path(i)).get_slice(":", 1))
		if b < 0:
			continue
		if not o.has(b):
			o[b] = [null, null]
		if an.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			o[b][0] = an.rotation_track_interpolate(i, t)
		elif an.track_get_type(i) == Animation.TYPE_POSITION_3D:
			o[b][1] = an.position_track_interpolate(i, t)
	_poses[key] = o
	return o

func ghost(r: Rig, col:= Color(0.45, 0.18, 1), t:= 0.35, xf = null, po = null, body:= 0.5) -> void:
	var mx:= lim("ghosts")
	if mx == 0 or not ok(3.0):
		return
	if _ghosts.size() < mx:
		var pth:= "res://assets/chars/%s_lite.glb" % r.char_name
		if not ResourceLoader.exists(pth):
			pth = "res://assets/chars/assassin_lite.glb"
		var g:= (load(pth) as PackedScene).instantiate() as Node3D
		add_child(g)
		var s: Skeleton3D = g.find_children("*", "Skeleton3D", true, false)[0]
		var ms:= s.find_children("*", "MeshInstance3D", true, false)
		for m in ms:
			m.material_override = Mats.shader("ghost")
			m.cast_shadow = 0
		var mp:= []
		for i in s.get_bone_count():
			mp.append(r.sk.find_bone(s.get_bone_name(i)))
		g.set_meta("sk", s)
		g.set_meta("ms", ms)
		g.set_meta("mp", mp)
		g.set_meta("id", 0)
		_ghosts.append(g)
		idx["ghost"] = _ghosts.size() - 2
	var g: Node3D = _next(_ghosts, "ghost")
	var s: Skeleton3D = g.get_meta("sk")
	var mp: Array = g.get_meta("mp")
	g.global_transform = r.global_transform if xf == null else xf
	g.visible = true
	for i in mp.size():
		var b: int = mp[i]
		if b < 0:
			continue
		var q = po.get(b) if po != null else null
		s.set_bone_pose_rotation(i, q[0] if q and q[0] != null else r.sk.get_bone_pose_rotation(b))
		s.set_bone_pose_position(i, q[1] if q and q[1] != null else r.sk.get_bone_pose_position(b))
	var ms: Array = g.get_meta("ms")
	for m in ms:
		m.set_instance_shader_parameter("col", col)
		m.set_instance_shader_parameter("body", body)
		m.set_instance_shader_parameter("prog", 0.05)
	var tw:= create_tween()
	tw.tween_method(func (x): for m in ms: m.set_instance_shader_parameter("prog", x), 0.05, 1.0, t); tw.tween_callback(func (): g.visible = false); g.set_meta("tw", tw)

func shake(a: float) -> void:
	cam_shake = maxf(cam_shake, minf(a, 0.4) * Settings.v.shake * (0.25 if Settings.v.cam_calm else 1.0))


func hitstop(ms: float, strong:= false) -> void:
	if is_instance_valid(Run.cur) and Run.cur.get("benchmark") == true: return
	if _gap > 0 and (Settings.mobile or not strong):
		return
	var duration := minf(ms,32.0 if strong else 14.0) if Settings.mobile else ms
	_stop = maxf(_stop,duration * 0.001)
	_gap = _stop + DB.bal.combat.hitstop.gap
	Engine.time_scale = 0.06
func slow(t: float, k: float) -> void:
	if is_instance_valid(Run.cur) and Run.cur.get("benchmark") == true: return
	_slow = t
	_slow_k = k
	if _stop <= 0:
		Engine.time_scale = k
func time_reset() -> void:
	_slow = 0.0
	_stop = 0.0
	Engine.time_scale = 1.0

func _process(dt: float) -> void:
	var now := Time.get_ticks_usec()
	var rt := float(now-v5_wall_us) / 1000000.0 if v5_wall_us > 0 else dt
	v5_wall_us = now
	if DisplayServer.get_name() == "headless" or "--orda-test" in OS.get_cmdline_user_args():
		rt = dt / maxf(Engine.time_scale,0.01)
	rt = clampf(rt,0.0,0.25)
	if not get_tree().paused:
		_gap -= rt
		if _stop > 0 or _slow > 0:
			if _stop > 0:
				_stop -= rt
			else:
				_slow -= rt
			Engine.time_scale = 0.06 if _stop > 0 else (_slow_k if _slow > 0 else 1.0)
	_gain = lerpf(_gain, clampf(1.15 - load_ / maxf(lim("cap"), 1) * 1.1, 0.42, 1.0) * (0.6 if Settings.v.flash else 1.0), clampf(rt * 8, 0, 1))
	if absf(v5_gain_sent-_gain) > 0.005:
		v5_gain_sent = _gain
		RenderingServer.global_shader_parameter_set("fx_gain", _gain)
	load_ *= exp(- DB.bal.vfx.drain * rt)
	var tgt:= 1.0 / float(Settings.v.fps if int(Settings.v.fps) > 0 else 60)
	dyn = clampf(dyn + (rt * 0.2 if rt < tgt * 1.2 else - minf(rt, 0.1) * 1.5), 0.3, 1.0)
	cam_shake = move_toward(cam_shake, 0, rt * (1.0 + cam_shake * 5.0))
	if _late.size():
		var L:= _late
		_late = []
		for x in L:
			x[0] -= dt
			if x[0] <= 0:
				var o:= pri
				pri = x[5]
				_layer(x[1], x[2], x[3], x[4])
				pri = o
			else:
				_late.append(x)

func clear() -> void:
	for a in pools.values():
		for g in a:
			g.emitting = false
			g.hide()
	for a in [_slash, _glow, _tele, _lights, _decals, _ghosts, _dist, _flare]:
		for n in a:
			if n.has_meta("tw") and n.get_meta("tw") is Tween: (n.get_meta("tw") as Tween).kill()
			n.visible = false
	_late.clear()
	load_ = 0.0
	time_reset()

func preload_orda_particles(pos: Vector3) -> void:
	for kind in P:
		if not pools.has(kind): pools[kind] = []
		var a: Array = pools[kind]
		while a.size() < (6 if Settings.mobile else 12):
			var g:= _make(kind)
			g.hide()
			g.finished.connect(g.hide)
			a.append(g)
		var sample: GPUParticles3D = a[0]
		sample.show()
		sample.global_position = pos
		sample.restart()
		sample.emitting = true
		await get_tree().process_frame
		await get_tree().process_frame
		sample.emitting = false
		sample.hide()


# Called while the loading screen is still opaque. No damage, movement, or actual
# skill logic is triggered: only render resources and the existing VFX pool.
func preload_orda_effects(pos: Vector3) -> void:
	var old_pri := pri
	pri = 3
	var angles := [150.0, 155.0, 165.0, 170.0, 175.0, 180.0, 300.0]
	for recipe in DB.vfx.values():
		for layer in recipe:
			if layer.k == "slash":
				var arc: float = layer.get("arc", 170.0)
				if not angles.has(arc): angles.append(arc)
	for angle in angles:
		slash(pos, 0.0, 2.4, angle)
		await get_tree().process_frame
	# Play each effect's visual layers once, including delayed layers, without
	# invoking any camera shake or modifying combat state.
	for recipe in DB.vfx.values():
		for layer in recipe:
			if layer.k == "shake": continue
			_layer(layer, pos, Vector3.FORWARD, 1.0)
		await get_tree().process_frame
		await get_tree().process_frame
		clear()
	for i in 4:
		tele(i, pos, 0.0, 2.0, 1.0, 0.4)
	await get_tree().process_frame
	clear()
	if _fxn > 0:
		# Allocate the normal 40-entry decal pool before the first hit.
		while _decals.size() < decal_capacity():
			blood(pos)
			if _decals.size() % 5 == 0:
				await get_tree().process_frame
				clear()
			if _decals.size() < decal_capacity() and load_ >= lim("cap"): load_ = 0.0
	clear()
	cam_shake = 0.0
	dyn = 1.0
	pri = old_pri
