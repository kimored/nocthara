extends Node3D
## Effetti in pool con budget: particelle, fendenti, anelli, telegrafi, luci, distorsioni, decal, cloni residui, tremolio e tempo.
## Priorità: 0 secondario, 1 normale, 2 protagonista, 3 pericolo (mai scartato). Il danno non passa mai da qui.

const P := {  # texture, additivo, quantità, vita, velocità, spread, gravità, scala, damping, colore
	"spark": ["p_spark", 1, 18, .35, [4, 11], 50, -9, [.10, .26], 3, "ffd9a0", 1], "crit": ["p_edge", 0, 12, .38, [5, 12], 65, -6, [.14, .40], 4, "ffd76a", 1], "shard": ["p_edge", 0, 16, .5, [3, 10], 70, -7, [.12, .34], 3, "8a40ff", 1], "blood": ["p_blood", 0, 16, .55, [2, 7], 42, -14, [.05, .16], 1, "5a0808", 0], "smoke": ["p_smoke", 0, 14, 1.0, [.5, 2.2], 180, .5, [.7, 1.7], 2, "17131f", 0],
	"dust": ["p_smoke", 0, 8, .7, [.6, 1.8], 90, .2, [.3, .8], 2, "4a4238", 0], "magic": ["p_star", 1, 26, .7, [1.5, 6], 180, 1, [.08, .28], 3, "9a50ff", 0], "ember": ["p_ember", 1, 30, .9, [1, 6], 180, 2.5, [.03, .10], 1.5, "ff7a20", 0],
	"bone": ["p_shard", 0, 12, .8, [2, 6], 60, -14, [.05, .14], .5, "a89878", 0], "stone": ["p_shard", 0, 14, .8, [2, 7], 60, -14, [.06, .2], .5, "4a4640", 0], "poison": ["p_ember", 1, 14, .9, [.4, 1.6], 180, 1.2, [.04, .12], 1, "70ff40", 0],
	"heal": ["p_star", 1, 20, 1.0, [.4, 1.2], 180, 2.4, [.08, .2], .5, "ff5070", 0], "level": ["p_star", 1, 70, 1.5, [2, 7], 180, 1.5, [.1, .35], 2, "ffd070", 0], "wisp": ["p_soft", 1, 12, .8, [.5, 2], 180, 1.8, [.1, .4], 1, "6a30ff", 0], "fire": ["p_flame", 1, 26, .7, [1, 5], 180, 3, [.3, .9], 2, "ff6a18", 0]}
var pools := {}
var idx := {}
var cam_shake := 0.0
var _slash := []
var _glow := []
var _tele := []
var _lights := []
var _decals := []
var _ghosts := []
var _dist := []
var _flare := []
var _late := []
var _poses := {}
var _fxn := 2
var _stop := 0.0
var _gap := 0.0
var _slow := 0.0
var _slow_k := 1.0
var pri := 1
var load_ := 0.0  ## costo visivo recente
var dyn := 1.0  ## adattamento al tempo di fotogramma
var skipped := 0
var _gain := 1.0  ## meno luminosi quando sono tanti: si legge sempre la scena
var shown := 0

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_mode = PROCESS_MODE_ALWAYS
	_fxn = int(Settings.v.fx)
	Settings.changed.connect(func(): _fxn = int(Settings.v.fx))
	var mob: bool = Settings.mobile
	for i in 16 if mob else 30:
		_slash.append(_mi(null, "slash"))
	var q := PlaneMesh.new()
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
		var l := OmniLight3D.new()
		l.visible = false
		l.shadow_enabled = false
		add_child(l)
		_lights.append(l)

# ---------------------------------------------------------------- budget
func lim(k: String) -> int:
	return int(DB.bal.vfx[k + ("_mobile" if Settings.mobile else "_pc")][_fxn])
func ok(cost: float) -> bool:
	if pri < 3 and load_ + cost > lim("cap") * dyn * [.5, .8, 1.0][pri]:
		skipped += 1
		return false
	load_ += cost
	shown += 1
	return true
func at(p: int, f: Callable) -> void:  ## esegue f con una priorità diversa
	var o := pri
	pri = p
	f.call()
	pri = o

func _mi(m: Mesh, sh: String) -> MeshInstance3D:
	var i := MeshInstance3D.new()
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
	var g := GPUParticles3D.new()
	g.one_shot = true
	g.emitting = false
	g.amount = c[2]
	g.lifetime = c[3]
	g.explosiveness = .92
	g.fixed_fps = 60
	g.local_coords = false
	var m := ParticleProcessMaterial.new()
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
	m.emission_sphere_radius = .15
	m.angle_min = 0.0 if c[10] else -180.0
	m.angle_max = 0.0 if c[10] else 180.0
	if c[10]:
		m.particle_flag_align_y = true
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(.6, Color(1, 1, 1, .8))
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	m.color_ramp = gt
	var cu := Curve.new()
	cu.add_point(Vector2(0, .5 if kind in ["smoke", "dust"] else 1.0))
	cu.add_point(Vector2(1, 1.0 if kind in ["smoke", "dust"] else .1))
	var ct := CurveTexture.new()
	ct.curve = cu
	m.scale_curve = ct
	g.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(.25, 1) if c[10] else Vector2.ONE
	var s := StandardMaterial3D.new()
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

func burst(kind: String, pos: Vector3, dir := Vector3.UP, col = null, sc := 1.0) -> void:
	if not ok(P[kind][2] * .09 * [.4, .7, 1.0][_fxn]):
		return
	if not pools.has(kind):
		pools[kind] = []
	var a: Array = pools[kind]
	if a.size() < (6 if Settings.mobile else 12):
		a.append(_make(kind))
	idx[kind] = (idx.get(kind, -1) + 1) % a.size()
	var g: GPUParticles3D = a[idx[kind]]
	g.amount_ratio = [.4, .7, 1.0][_fxn] * clampf(1.25 - load_ / maxf(lim("cap"), 1), .35, 1.0)
	g.global_position = pos
	if dir.length() > .01:
		g.basis = Basis.looking_at(-dir.normalized(), Vector3.RIGHT if absf(dir.normalized().y) > .95 else Vector3.UP)
	(g.process_material as ParticleProcessMaterial).color = Color(col) if col != null else Color(P[kind][9])
	g.scale = Vector3.ONE * sc
	g.restart()
	g.emitting = true

static var _arcs := {}
static func arc_mesh(r: float, w: float, deg: float) -> ArrayMesh:
	var key := "%.2f_%.2f_%d" % [r, w, deg]
	if _arcs.has(key):
		return _arcs[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	for i in n:
		for k in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var u := float(i + k[0]) / n
			var a := deg_to_rad(deg) * (u - .5)
			var rr := lerpf(r - w * sin(PI * clampf(u, .04, .96)), r, k[1])
			st.set_uv(Vector2(u, k[1]))
			st.add_vertex(Vector3(sin(a) * rr, 0, cos(a) * rr))
	_arcs[key] = st.commit()
	return _arcs[key]

## Fendente: arco davanti a yaw. tilt inclina; flip inverte il verso.
func slash(pos: Vector3, yaw: float, r: float, deg := 150.0, tilt := 0.0, flip := false, col := Color(.5, .22, 1), t := .22, pitch := 0.0) -> void:
	if not ok(2.0):
		return
	var m: MeshInstance3D = _next(_slash, "slash")
	m.mesh = arc_mesh(r * .98, r * .40, deg)
	m.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, tilt + (PI if flip else 0.0)), pos)
	m.set_instance_shader_parameter("col", col)
	_run(m, t)

func _run(m: Node3D, t: float, from := 0.0) -> void:
	m.visible = true
	m.set_instance_shader_parameter("prog", from)
	var tw := create_tween()
	tw.tween_method(func(x): m.set_instance_shader_parameter("prog", x), from, 1.0, t); tw.tween_callback(func(): m.visible = false); m.set_meta("tw", tw)

func glow(mode: int, pos: Vector3, size: Vector3, col: Color, t: float, basis_ := Basis()) -> MeshInstance3D:
	if not ok(1.2 if mode != 6 else .5):
		return null
	var m: MeshInstance3D = _next(_glow, "glow") if mode != 6 else _next(_flare, "flare")
	m.global_transform = Transform3D(basis_.scaled(size), pos)
	if mode != 6:
		m.set_instance_shader_parameter("mode", float(mode))
	m.set_instance_shader_parameter("col", col)
	_run(m, t)
	return m

func ring(pos: Vector3, r: float, col := Color(.5, .22, 1), t := .4) -> void:
	glow(0, pos + Vector3(0, .08, 0), Vector3(r, 1, r), col, t)

## Area persistente (vortice a terra)
func field(pos: Vector3, r: float, col: Color, t: float) -> void:
	var o := pri
	pri = 3
	var m := glow(2, pos + Vector3(0, .05, 0), Vector3(r, 1, r), col, .4)
	pri = o
	(m.get_meta("tw") as Tween).kill()
	m.set_instance_shader_parameter("prog", 0.0)
	var tw := create_tween()
	tw.tween_interval(t)
	tw.tween_method(func(x): m.set_instance_shader_parameter("prog", x), 0.0, 1.0, .4); tw.tween_callback(func(): m.visible = false); m.set_meta("tw", tw)

## Telegrafo: shape 0 cerchio(r) 1 cono(r,arc°) 2 linea(len,larg) 3 anello(r,interno 0..1)
func tele(shape: int, pos: Vector3, yaw: float, a: float, b: float, t: float, col := Color(1, .13, .05)) -> Array:
	var m: MeshInstance3D = _next(_tele, "tele")
	pos.y = .06
	if Settings.v.cblind > 0:
		col = Color(1, .75, .1)
	if shape == 2:
		m.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(b * .5, 1, a * .5)), pos + Basis(Vector3.UP, yaw) * Vector3(0, 0, a * .5))
	else:
		m.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(a, 1, a)), pos)
	m.set_instance_shader_parameter("shape", float(shape))
	m.set_instance_shader_parameter("arc", deg_to_rad(b * .5))
	m.set_instance_shader_parameter("inner", b if shape == 3 else 0.0)
	m.set_instance_shader_parameter("col", col)
	_run(m, t)
	return [m, m.get_meta("id")]

func cancel(h: Array) -> void:
	if h.size() == 2 and h[0].get_meta("id") == h[1]:
		h[0].visible = false

func light(pos: Vector3, col: Color, e := 4.0, r := 6.0, t := .25) -> void:
	if _fxn == 0 or not ok(2.0):
		return
	var l: OmniLight3D = _next(_lights, "light")
	l.global_position = pos + Vector3.UP * 1.1
	l.light_color = col.lerp(Color(.8, .75, 1), .25)
	l.omni_range = minf(r, 8.0)
	l.light_energy = minf(e, 7.0) * .24 * clampf(1.2 - load_ / maxf(lim("cap"), 1), .3, 1.0) * (.4 if Settings.v.flash else 1.0)
	l.visible = true
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, t)
	tw.tween_callback(func(): l.visible = false); l.set_meta("tw", tw)

func blood(pos: Vector3, col := Color(.25, .01, .01), sc := 1.0) -> void:
	if _fxn == 0 or not ok(.8):
		return
	var d: Decal
	if _decals.size() < 40:
		d = Decal.new()
		d.texture_albedo = load("res://assets/tex/p_blood.png")
		d.cull_mask = 1
		d.upper_fade = .01
		d.lower_fade = .01
		d.distance_fade_enabled = true
		d.distance_fade_begin = 30
		add_child(d)
		_decals.append(d)
		d.set_meta("id", 0)
	else:
		d = _next(_decals, "decal")
	var s := randf_range(.7, 1.6) * sc
	d.size = Vector3(s, .6, s)
	d.rotation.y = randf() * TAU
	d.global_position = Vector3(pos.x, .1, pos.z)
	d.modulate = Color(col, .85)
	d.visible = true
	var tw := create_tween()
	tw.tween_interval(14.0)
	tw.tween_property(d, "modulate:a", 0.0, 4.0)
	d.set_meta("tw", tw)

## Lampo d'impatto rivolto alla telecamera
func flare(pos: Vector3, size: float, col := Color(.7, .45, 1), t := .16) -> void:
	var c := get_viewport().get_camera_3d()
	if c:
		glow(6, pos, Vector3.ONE * size, col, t, c.global_basis.orthonormalized() * Basis(Vector3.BACK, randf_range(-.6, .6)) * Basis(Vector3.RIGHT, PI * .5))
## Cicatrice luminosa che resta a terra lungo dir
func scar(pos: Vector3, yaw: float, len_: float, col := Color(.5, .22, 1), t := .9, w := .55) -> void:
	glow(5, Vector3(pos.x, .07, pos.z), Vector3(w, 1, len_ * .5), col, t, Basis(Vector3.UP, yaw))
func beam(a: Vector3, b: Vector3, w: float, col := Color(.5, .22, 1), t := .3) -> void:
	var d := b - a
	if d.length() > .2:
		glow(1, (a + b) * .5, Vector3(w * .55, 1, d.length() * .5), col, t, Basis(Vector3.UP, atan2(d.x, d.z)))
## Distorsione dello spazio (PC, effetti alti)
func distort(pos: Vector3, r: float, t := .35, amt := 1.0) -> void:
	var c := get_viewport().get_camera_3d()
	if _dist.is_empty() or _fxn < 2 or not c or not ok(4.0):
		return
	var m: MeshInstance3D = _next(_dist, "dist")
	m.global_transform = Transform3D((c.global_basis.orthonormalized() * Basis(Vector3.RIGHT, PI * .5)).scaled(Vector3.ONE * r), pos)
	m.set_instance_shader_parameter("amt", amt * (.4 if Settings.v.cam_calm else 1.0))
	_run(m, t)

# ---- composizioni a strati descritte in data/vfx.json
func fx(id: String, pos: Vector3, dir := Vector3.FORWARD, k := 1.0) -> void:
	for l in DB.vfx.get(id, []):
		if l.has("dl"):
			_late.append([l.dl, l, pos, dir, k, pri])
		else:
			_layer(l, pos, dir, k)
func _layer(l: Dictionary, pos: Vector3, dir: Vector3, k: float) -> void:
	var c := Color(l.get("c", "8038ff"))
	var p := pos + Vector3(0, l.get("y", 0.0), 0)
	var r: float = l.get("r", 1.0) * k
	var t: float = l.get("t", .35)
	var yaw := atan2(dir.x, dir.z)
	var o := pri
	pri = clampi(pri + int(l.get("p", 0)), 0, 3)
	match l.k:
		"ring": ring(p, r, c, t)
		"rune": glow(7, p + Vector3(0, .09, 0), Vector3(r, 1, r), c, t, Basis(Vector3.UP, randf() * TAU))
		"flare": flare(p, r, c, t)
		"distort": distort(p, r, t, l.get("a", 1.0))
		"burst": burst(l.b, p, dir if l.get("dir", 0) else Vector3.UP, c if l.has("c") else null, r)
		"light": light(p, c, l.get("e", 5.0), r, t)
		"scar": scar(p, yaw + l.get("a", 0.0), r, c, t, l.get("w", .55))
		"slash": slash(p, yaw + l.get("ya", 0.0), r, l.get("arc", 170.0), l.get("a", 0.0), l.get("f", 0) > 0, c, t)
		"dome": glow(3, p, Vector3(r, r, r), c, t)
		"shake": shake(l.a)
	pri = o

# ---- immagini residue dell'assassino (modello leggero a mesh unica)
func pose(r: Rig, a: String, t: float) -> Dictionary:  ## posa campionata da un'animazione, in cache
	var key := "%s_%.2f" % [a, t]
	if _poses.has(key):
		return _poses[key]
	var an := r.ap.get_animation(a)
	var o := {}
	for i in an.get_track_count():
		var b := r.sk.find_bone(str(an.track_get_path(i)).get_slice(":", 1))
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

func ghost(r: Rig, col := Color(.45, .18, 1), t := .35, xf = null, po = null, body := .5) -> void:
	var mx := lim("ghosts")
	if mx == 0 or not ok(3.0):
		return
	if _ghosts.size() < mx:
		var pth := "res://assets/chars/%s_lite.glb" % r.char_name
		if not ResourceLoader.exists(pth):
			pth = "res://assets/chars/assassin_lite.glb"
		var g := (load(pth) as PackedScene).instantiate() as Node3D
		add_child(g)
		var s: Skeleton3D = g.find_children("*", "Skeleton3D", true, false)[0]
		var ms := s.find_children("*", "MeshInstance3D", true, false)
		for m in ms:
			m.material_override = Mats.shader("ghost")
			m.cast_shadow = 0
		var mp := []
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
		m.set_instance_shader_parameter("prog", .05)
	var tw := create_tween()
	tw.tween_method(func(x): for m in ms: m.set_instance_shader_parameter("prog", x), .05, 1.0, t); tw.tween_callback(func(): g.visible = false); g.set_meta("tw", tw)

func shake(a: float) -> void:
	cam_shake = maxf(cam_shake, a * Settings.v.shake * (.25 if Settings.v.cam_calm else 1.0))

# ---- tempo: arresto d'impatto e rallentatore, in secondi reali
func hitstop(ms: float, strong := false) -> void:
	if _gap > 0 and not strong:
		return
	_stop = maxf(_stop, ms * .001)
	_gap = _stop + DB.bal.combat.hitstop.gap
	Engine.time_scale = .06
func slow(t: float, k: float) -> void:
	_slow = t
	_slow_k = k
	if _stop <= 0:
		Engine.time_scale = k
func time_reset() -> void:
	_slow = 0.0
	_stop = 0.0
	Engine.time_scale = 1.0

func _process(dt: float) -> void:
	var rt := dt / maxf(Engine.time_scale, .01)
	if not get_tree().paused:
		_gap -= rt
		if _stop > 0 or _slow > 0:
			if _stop > 0:
				_stop -= rt
			else:
				_slow -= rt
			Engine.time_scale = .06 if _stop > 0 else (_slow_k if _slow > 0 else 1.0)
	_gain = lerpf(_gain, clampf(1.15 - load_ / maxf(lim("cap"), 1) * 1.1, .42, 1.0) * (.6 if Settings.v.flash else 1.0), clampf(rt * 8, 0, 1))
	RenderingServer.global_shader_parameter_set("fx_gain", _gain)
	load_ *= exp(-DB.bal.vfx.drain * rt)
	var tgt := 1.0 / float(Settings.v.fps if int(Settings.v.fps) > 0 else 60)
	dyn = clampf(dyn + (rt * .2 if rt < tgt * 1.2 else -minf(rt, .1) * 1.5), .3, 1.0)
	cam_shake = move_toward(cam_shake, 0, rt * (1.0 + cam_shake * 5.0))
	if _late.size():
		var L := _late
		_late = []
		for x in L:
			x[0] -= dt
			if x[0] <= 0:
				var o := pri
				pri = x[5]
				_layer(x[1], x[2], x[3], x[4])
				pri = o
			else:
				_late.append(x)

func clear() -> void:
	for a in [_slash, _glow, _tele, _lights, _decals, _ghosts, _dist, _flare]:
		for n in a:
			n.visible = false
	_late.clear()
	load_ = 0.0
	time_reset()
