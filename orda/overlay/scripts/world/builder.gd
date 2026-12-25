class_name Builder

const FOOT:= {"sarcophagus": [0.62, 1.25, 3], "statue": [0.55, 0.5, 2], "column": [0.45, 0.45, 2], "tomb": [0.46, 0.3, 3], "altar": [0.9, 0.5, 3], "rack": [1.0, 0.5, 3], "cage": [0.5, 0.5, 2], "crystals": [0.5, 0.5, 3], "brazier": [0.4, 0.4, 3], "shrine": [0.6, 0.6, 3]}
const CH:= 6
var L: Layout
var th: String
var run: Run
var root: Node3D
var mm:= {}
var rng: RandomNumberGenerator
var body: StaticBody3D
var solidi:= []
var col: Color
var flames:= 0

func build(r: Run) -> void:
	run = r
	L = r.layout
	th = r.theme
	rng = L.rng
	root = Node3D.new()
	root.name = "Mondo"
	r.add_child(root)
	body = StaticBody3D.new()
	body.collision_layer = 1
	root.add_child(body)
	col = Color(DB.dungeons[th].light)
	_floors()
	_abyss()
	_walls()
	_arches()
	_collide()
	for rm in L.rooms:
		_dress(rm)
	for c in L.cors:
		_dress_cor(c)
	for o in solidi:
		L.stamp(o[0], o[1], o[2], o[3], o[4])
	_flush()

func inst(m: String, x: Transform3D) -> void:
	var grouped := Settings.mobile and m in ["bones", "candles", "rubble", "roots", "mushrooms", "urn", "barrel", "crate", "crystals", "tomb"]
	var k := m + "|0|0" if grouped else "%s|%d|%d" % [m, int(x.origin.x / 2 / CH), int(x.origin.z / 2 / CH)]
	if not mm.has(k):
		mm[k] = []
	mm[k].append(x)
func _flush() -> void:
	for k in mm:
		var a: Array = mm[k]
		var m: String = k.get_slice("|", 0)
		var mi:= MultiMeshInstance3D.new()
		var M:= MultiMesh.new()
		M.transform_format = MultiMesh.TRANSFORM_3D
		M.mesh = Mats.mesh("env", m)
		M.instance_count = a.size()
		for i in a.size():
			M.set_instance_transform(i, a[i])
		mi.multimesh = M
		mi.material_override = Mats.pbr("env", m, "env", {"moss": {"cata": 0.35, "pris": 0.8, "sanc": 0.0} [th], "deep": {"cata": Color(0.5, 0.1, 0.86), "pris": Color(0.05, 0.42, 0.62), "sanc": Color(0.62, 0.08, 0.5)} [th]} if "wall" in m or "column" in m or "post" in m or "stairs" in m else {})
		if m in ["bones", "candles", "rubble", "roots", "mushrooms"]:
			mi.cast_shadow = 0
		root.add_child(mi)
		if ("wall" in m or "column" in m) and not "low" in m:
			mi.cast_shadow = 0
			var ab:= M.mesh.get_aabb()
			var bx:= BoxMesh.new()
			bx.size = ab.size * (Vector3(0.78, 1, 0.78) if "column" in m else Vector3(1, 0.98, 0.7))
			var S:= MultiMesh.new()
			S.transform_format = MultiMesh.TRANSFORM_3D
			S.mesh = bx
			S.instance_count = a.size()
			for i in a.size():
				S.set_instance_transform(i, a[i] * Transform3D(Basis(), ab.get_center()))
			var sh:= MultiMeshInstance3D.new()
			sh.multimesh = S
			sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			root.add_child(sh)

func _floors() -> void:
	var mat:= ShaderMaterial.new()
	mat.shader = load("res://shaders/floor_fast.gdshader" if Settings.mobile else "res://shaders/floor.gdshader")
	for k in (["col", "orm", "nrm"] if Settings.mobile else ["col", "orm", "nrm", "h"]):
		mat.set_shader_parameter("t_" + k, load("res://assets/tex/floor_%s_%s.png" % [th, k]))
	mat.set_shader_parameter("wet", {"cata": 0.4, "pris": 0.56, "sanc": 0.34} [th])
	mat.set_shader_parameter("dirt_amt", {"cata": 0.75, "pris": 0.5, "sanc": 0.22} [th])
	var chunk := maxi(L.W, L.H) if Settings.mobile else CH
	for cy in range(0, L.H, chunk):
		for cx in range(0, L.W, chunk):
			var s:= SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			s.set_normal(Vector3.UP)
			var n:= 0
			for y in range(cy, mini(cy + chunk, L.H)):
				var x:= cx
				while x < mini(cx + chunk, L.W):
					if L.cell(x, y) < 0:
						x += 1
						continue
					var e:= x
					while e < mini(cx + chunk, L.W) and L.cell(e, y) >= 0:
						e += 1
					var a:= Vector3(x * 2 - 0.06, 0, y * 2 - 0.06)
					var b:= Vector3(e * 2 + 0.06, 0, y * 2 + 2.06)
					for v in [a, Vector3(b.x, 0, a.z), b, a, b, Vector3(a.x, 0, b.z)]:
						s.set_uv(Vector2(v.x, v.z))
						s.add_vertex(v)
					n += 1
					x = e
			if n:
				var mi:= MeshInstance3D.new()
				mi.mesh = s.commit()
				mi.material_override = mat
				mi.cast_shadow = 0
				mi.layers = 3
				root.add_child(mi)

func _walls() -> void:
	var hi:= {}
	var skip:= _stairs()
	for y in L.H:
		for x in L.W:
			if L.cell(x, y) < 0:
				continue
			for d in Layout.DIRS:
				if L.cell(x + d.x, y + d.y) >= 0:
					continue
				var tall: bool = (d.x < 0 or d.y < 0) and L.cell(x, y) < 1000
				if tall:
					hi[Vector2i(x, y)] = 1
					hi[Vector2i(x + (1 if d.y else 0), y + (1 if d.x else 0))] = 1
				if skip.has(Vector4i(x, y, d.x, d.y)):
					continue
				var p:= Vector3(x * 2 + 1 + d.x, 0, y * 2 + 1 + d.y)
				var h:= absi(hash(Vector3i(x, y, d.x * 3 + d.y))) % 100
				var B:= Basis(Vector3.UP, atan2(- d.x, - d.y))
				var k:= "low" if not tall else ("a" if h < 58 else ("b" if h < 84 else "c"))
				inst("%s_wall_%s" % [th, k], Transform3D(B if tall else B.rotated(Vector3.UP, PI), p))
				if tall:
					var o:= B * Vector3(0, 0, 1)
					if (x if d.y else y) % 5 == 2 or (h % 17 == 0):
						torch(p + o * 0.12 + Vector3(0, 2.05, 0), atan2(o.x, o.z))
					elif h % 13 == 1 and th != "pris":
						inst("banner", Transform3D(B, p + o * 0.17 + Vector3(0, 0.95, 0)))
					elif h % 11 == 2 and th != "sanc":
						inst("chains", Transform3D(B, p + o * 0.22 + Vector3(0, 3.3, 0)))
					elif h % 9 == 3 and th != "sanc":
						inst("roots", Transform3D(B, p + o * 0.25))
	for y in range(1, L.H):
		for x in range(1, L.W):
			var q:= [L.cell(x - 1, y - 1) >= 0, L.cell(x, y - 1) >= 0, L.cell(x - 1, y) >= 0, L.cell(x, y) >= 0]
			var n:= q.count(true)
			var tall:= hi.has(Vector2i(x, y))
			if n != 1 and n != 3:
				continue
			var p:= Vector3(x * 2, 0, y * 2)
			inst(th + ("_column" if tall else "_post"), Transform3D(Basis(), p))
			if not tall and absi(hash(Vector2i(x, y))) % 5 < 2:
				flame(p + Vector3(0, 1.72, 0), 0.42, 1.8, 6.0)
				inst("candles", Transform3D(Basis.from_scale(Vector3.ONE * 0.5), p + Vector3(0, 1.62, 0)))


func _stairs() -> Dictionary:
	var out:= {}
	for rm in L.rooms:
		if rm.kind == "secret":
			continue
		var R: Rect2i = rm.r
		var ok:= []
		for d: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0)]:
			var s:= Vector2i(absi(d.y), absi(d.x))
			for k in range(1, (R.size.x if d.y else R.size.y) - 3):
				var a:= R.position + s * k
				var good:= true
				for j in range(-1, 3):
					var c:= a + s * j
					good = good and L.cell(c.x, c.y) == rm.id
					for q in range(1, 4):
						good = good and L.cell(c.x + d.x * q, c.y + d.y * q) < 0
				if good:
					ok.append([a, d, s])
		if ok.is_empty() or (rm.kind != "start" and rng.randf() > 0.6):
			continue
		var o: Array = ok[rng.randi() % ok.size()]
		var a: Vector2i = o[0]
		var d: Vector2i = o[1]
		var c2: Vector2i = a + o[2]
		out[Vector4i(a.x, a.y, d.x, d.y)] = 1
		out[Vector4i(c2.x, c2.y, d.x, d.y)] = 1
		var p:= Vector3(a.x + c2.x + 1 + d.x, 0, a.y + c2.y + 1 + d.y)
		var B:= Basis(Vector3.UP, atan2(- d.x, - d.y))
		inst(th + "_stairs", Transform3D(B, p))
		for sg in [-1, 1]:
			flame(p + B * Vector3(1.6 * sg, 1.56, 0.12), 0.5, 2.2, 6.5)
			inst("candles", Transform3D(B * Basis.from_scale(Vector3.ONE * 0.55), p + B * Vector3(1.6 * sg, 1.55, 0.12)))
		var l:= OmniLight3D.new()
		l.light_color = {"cata": Color(0.25, 0.95, 0.95), "pris": Color(0.3, 0.7, 1), "sanc": Color(0.75, 0.3, 1)} [th]
		l.light_energy = 3.0
		l.omni_range = 5.5
		l.position = p + B * Vector3(0, 3.2, -2.4)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 30
		root.add_child(l)
	return out

func medal(c: Vector3, d: float) -> void:
	var k:= Decal.new()
	k.texture_albedo = load("res://assets/tex/medal_%s.png" % th)
	k.size = Vector3(d, 1.0, d)
	k.position = c
	k.rotation.y = Hub.CAM_YAW
	k.cull_mask = 2
	k.distance_fade_enabled = true
	k.distance_fade_begin = 40
	root.add_child(k)

func _abyss() -> void:
	var mi:= MeshInstance3D.new()
	var pm:= PlaneMesh.new()
	pm.size = Vector2(L.W, L.H) * 2.0 + Vector2(80, 80)
	mi.mesh = pm
	mi.position = Vector3(L.W, -4.7, L.H)
	mi.material_override = Mats.shader("abyss", {"col": {"cata": Color(0.5, 0.1, 0.86), "pris": Color(0.05, 0.42, 0.62), "sanc": Color(0.62, 0.08, 0.5)} [th]})
	mi.cast_shadow = 0
	root.add_child(mi)

func _collide() -> void:
	for y in L.H:
		var x:= 0
		while x < L.W:
			var near:= func (a: int, b: int) -> bool:
				if L.cell(a, b) >= 0:
					return false
				for j in range(-1, 2):
					for i in range(-1, 2):
						if L.cell(a + i, b + j) >= 0:
							return true
				return false
			if not near.call(x, y):
				x += 1
				continue
			var e:= x
			while e < L.W and near.call(e, y):
				e += 1
			box(Vector3(x + e, 2, y * 2 + 1), Vector3((e - x) * 2, 4, 2))
			x = e
func box(p: Vector3, s: Vector3, yaw:= 0.0) -> void:
	var c:= CollisionShape3D.new()
	var b:= BoxShape3D.new()
	b.size = s
	c.shape = b
	c.position = p
	c.rotation.y = yaw
	body.add_child(c)

func _arches() -> void:
	for c in L.cors:
		if c.secret:
			continue
		var r: Rect2i = c.rect
		for e in 2:
			var p:= Vector3((r.position.x if e == 0 else r.end.x) * 2, 0, r.position.y * 2 + 2) if c.hz else Vector3(r.position.x * 2 + 2, 0, (r.position.y if e == 0 else r.end.y) * 2)
			inst(th + "_arch", Transform3D(Basis(Vector3.UP, PI / 2 if c.hz else 0.0), p))

func flame(p: Vector3, s: float, light:= 3.6, rng_:= 8.0) -> void:
	var m:= MeshInstance3D.new()
	var q:= QuadMesh.new()
	q.size = Vector2.ONE
	q.center_offset = Vector3(0, 0.5, 0)
	m.mesh = q
	m.material_override = Mats.shader("flame", {"col": Color(1, 0.42, 0.1) if th != "sanc" else Color(0.5, 0.22, 1)})
	m.scale = Vector3(s, s * 1.5, s)
	m.position = p
	m.cast_shadow = 0
	m.visibility_range_end = 45
	root.add_child(m)
	var l:= OmniLight3D.new()
	l.light_color = col
	l.light_energy = light
	l.omni_range = rng_
	l.omni_attenuation = 1.15
	l.position = p + Vector3(0, s * 0.7, 0)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 26
	l.distance_fade_length = 6
	l.shadow_blur = 1.5
	root.add_child(l)
	run.lights.append(l)
	l.set_meta("e", light)
	l.set_meta("ph", flames * 1.7)
	flames += 1
func torch(p: Vector3, yaw: float) -> void:
	var B:= Basis(Vector3.UP, yaw)
	inst("torch", Transform3D(B, p))
	flame(p + B * Vector3(0, 0.22, 0.2), 0.34)

func put(k: String, p: Vector3, yaw: float, sc:= 1.0) -> void:
	inst(k if k != "column" else th + "_column", Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), Vector3(p.x, 0, p.z)))
	if FOOT.has(k):
		var f: Array = FOOT[k]
		var q:= absf(sin(yaw)) > 0.7
		L.occupy(p, (f[1] if q else f[0]) * sc, (f[0] if q else f[1]) * sc, f[2])
		box(Vector3(p.x, 1, p.z), Vector3(f[0] * 2 * sc, 2, f[1] * 2 * sc), yaw)
		solidi.append([p, f[0] * sc, f[1] * sc, yaw, f[2]])
	if k == "brazier":
		flame(p + Vector3(0, 0.95 * sc, 0), 0.95, 5.5, 10.5)
	elif k == "candles":
		if rng.randf() < 0.5 and not Settings.mobile:
			var l:= OmniLight3D.new()
			l.light_color = Color(1, 0.65, 0.3) if th != "sanc" else Color(0.8, 0.5, 1)
			l.light_energy = 0.8
			l.omni_range = 2.6
			l.position = p + Vector3(0, 0.5, 0)
			l.distance_fade_enabled = true
			l.distance_fade_begin = 20
			root.add_child(l)
	elif k == "crystals" or k == "mushrooms":
		if rng.randf() < 0.7 and not Settings.mobile:
			var l:= OmniLight3D.new()
			l.light_color = Color(0.55, 0.3, 1) if k == "crystals" else Color(0.2, 0.9, 0.8)
			l.light_energy = 1.0
			l.omni_range = 3.2
			l.position = p + Vector3(0, 0.8, 0)
			l.distance_fade_enabled = true
			l.distance_fade_begin = 20
			root.add_child(l)

func breakable(k: String, p: Vector3) -> void:
	if not L.walkable(p):
		return
	var b:= Breakable.make(k, 0.3, 0.3)
	b.position = Vector3(p.x, 0, p.z)
	b.rotation.y = rng.randf() * TAU
	L.occupy(p, 0.5, 0.5, 3)
	solidi.append([p, 0.3, 0.3, b.rotation.y, 0])
	root.add_child(b)
	run.breaks.append(b)
func on_cross(rm: Dictionary, p: Vector3, m:= 0.5) -> bool:
	if absf(p.x - rm.c.x) < 2 + m or absf(p.z - rm.c.z) < 2 + m:
		return true
	for i in rm.doors:
		var r: Rect2i = L.cors[i].rect
		if L.cors[i].hz and absf(p.z - (r.position.y * 2 + 2)) < 2 + m:
			return true
		elif not L.cors[i].hz and absf(p.x - (r.position.x * 2 + 2)) < 2 + m:
			return true
	return false
func inside(rm: Dictionary, p: Vector3, m:= 0.5) -> bool:
	for o in [Vector3.ZERO, Vector3(m, 0, m), Vector3(- m, 0, m), Vector3(m, 0, - m), Vector3(- m, 0, - m)]:
		if L.room_at(p + o) != rm.id:
			return false
	return true
func usable(k: String, p: Vector3, rm: Dictionary, yaw:= 0.0) -> Usable:
	var u:= Usable.make(k, rm.id)
	u.position = Vector3(p.x, 0, p.z)
	u.rotation.y = yaw
	root.add_child(u)
	run.usables.append(u)
	if k != "portal":
		L.occupy(p, 0.7, 0.5, 3)
		var m:= Vector3(1.1, 1, 0.8) if "chest" in k else Vector3(1.3, 1, 1.3)
		box(Vector3(p.x, 0.5, p.z), m, yaw)
		solidi.append([p, m.x * 0.5, m.z * 0.5, yaw, 3])
	return u

func _dress(rm: Dictionary) -> void:
	var c: Vector3 = rm.c
	var s:= Vector2(rm.r.size) * 2.0
	var P: Array = DB.dungeons[th].props
	var kind: String = rm.kind
	if kind == "boss":
		medal(c, minf(s.x, s.y) * 0.72)
		_arena(rm)
		return

	var big: bool = mini(int(s.x), int(s.y)) >= 14
	if big or kind == "start":
		medal(c, minf(minf(s.x, s.y) * 0.62, 11.0))
	if big and kind in ["combat", "elite", "ambush", "event", "exit"]:
		var st:= rng.randi() % 3
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				var p:= c + Vector3(sx * 3.5, 0, sz * 3.5)
				if on_cross(rm, p, 0.4) or not inside(rm, p, 0.8):
					continue
				match st:
					0:
						put("column", p, 0)
					1:
						put("brazier" if (sx * sz > 0) else "column", p, 0)
					2:
						put("statue" if th != "pris" else "cage", p, atan2(- sx, - sz))
	elif kind == "start":
		var n:= 0
		for o in [Vector3(-4, 0, -4), Vector3(4, 0, -4), Vector3(-4, 0, 4), Vector3(3.6, 0, 3.6), Vector3(-5, 0, -3), Vector3(5, 0, -3), Vector3(-3, 0, -5)]:
			if n < 2 and inside(rm, c + o, 0.5) and not on_cross(rm, c + o, 0.1):
				put("brazier", c + o, 0)
				n += 1
	match kind:
		"treasure":
			usable("chest_rare", c + Vector3(0, 0, - 0.5), rm, PI / 4)
			for k in 4:
				_deco(rm, "candles", 1.0)
		"secret":
			usable("chest_rare" if rng.randf() < 0.5 else "chest", c, rm, PI / 4)
			for k in 5:
				_deco(rm, ["bones", "candles", "crystals", "mushrooms"][rng.randi() % 4], 1.0)
		"shrine":
			usable("shrine", c, rm, PI / 4)
			for k in 5:
				_deco(rm, "candles", 0.8)
		"event":
			usable("ritual", c, rm, PI / 4)
			for k in 6:
				_deco(rm, "bones" if k % 2 else "candles", 1.0)
		"exit":
			usable("portal", c, rm, PI / 4)
		"combat", "elite", "ambush":
			if rng.randf() < 0.55:
				var p:= _wall_spot(rm)
				if p != Vector3.INF and not on_cross(rm, p, 0.3):
					usable("chest", p, rm, PI / 4)
	if kind in ["combat", "elite"] and rng.randf() < 0.5:
		var o:= Vector3(rng.randi_range(-2, 2), 0, rng.randi_range(-2, 2)) * 2.0
		var ax:= rng.randf() < 0.5
		for k in rng.randi_range(2, 4):
			var p:= c + o + (Vector3(k * 2 - 3, 0, 1) if ax else Vector3(1, 0, k * 2 - 3))
			if inside(rm, p, 0.9) and L.walkable(p):
				_trap(p, k * 0.28)

	var area:= s.x * s.y
	var n:= int(area / 13.0) + 2
	for i in n:
		var p:= _wall_spot(rm)
		if p == Vector3.INF:
			continue
		var k: String = P[rng.randi() % P.size()]
		if k in ["urn", "barrel", "crate"]:
			if on_cross(rm, p, - 0.6):
				continue
			for j in rng.randi_range(1, 4):
				var q:= p + Vector3(rng.randf_range(- 0.9, 0.9), 0, rng.randf_range(- 0.9, 0.9))
				if inside(rm, q, 0.35) and not on_cross(rm, q, - 0.6):
					breakable(k, q)
		elif FOOT.has(k):
			if not on_cross(rm, p, 0.4) and inside(rm, p, maxf(FOOT[k][0], FOOT[k][1]) + 0.1) and L.walkable(p):
				put(k, p, _wall_yaw(rm, p))
		else:
			put(k, p, rng.randf() * TAU, rng.randf_range(0.8, 1.25))
	for k in int(area / 40.0):
		_deco(rm, ["rubble", "bones", "rubble"][rng.randi() % 3] if th != "sanc" else ["crystals", "rubble", "candles"][rng.randi() % 3], rng.randf_range(0.5, 0.9))

func _trap(p: Vector3, off: float) -> void:
	return
	var t:= Trap.make(DB.dungeons[th].trap, off)
	t.position = Vector3(p.x, 0.02, p.z)
	root.add_child(t)
func _wall_spot(rm: Dictionary) -> Vector3:
	var R: Rect2i = rm.r
	for t in 30:
		var x:= rng.randi_range(R.position.x, R.end.x - 1)
		var y:= rng.randi_range(R.position.y, R.end.y - 1)
		if L.cell(x, y) != rm.id:
			continue
		for d in Layout.DIRS:
			if L.cell(x + d.x, y + d.y) < 0:
				var p:= Vector3(x * 2 + 1 + d.x * 0.22, 0, y * 2 + 1 + d.y * 0.22)
				if L.walkable(p):
					return p
	return Vector3.INF
func _wall_yaw(rm: Dictionary, p: Vector3) -> float:

	for d in Layout.DIRS:
		if L.room_at(p + Vector3(d.x, 0, d.y) * 1.5) < 0:
			return atan2(- d.x, - d.y)
	return 0.0
func _deco(rm: Dictionary, k: String, sc: float) -> void:
	for t in 12:
		var R: Rect2i = rm.r
		var p:= Vector3(rng.randf_range(R.position.x, R.end.x), 0, rng.randf_range(R.position.y, R.end.y)) * 2.0
		if inside(rm, p, 0.6) and L.walkable(p) and not (FOOT.has(k) and on_cross(rm, p, 0.3)):
			put(k, p, rng.randf() * TAU, sc)
			return

func _dress_cor(c: Dictionary) -> void:
	var r: Rect2i = c.rect
	var m:= Vector3(r.position.x + r.size.x * 0.5, 0, r.position.y + r.size.y * 0.5) * 2.0
	var ln:= (r.size.x if c.hz else r.size.y)
	if c.secret:
		var A: Dictionary = L.rooms[c.a]
		var hz: bool = c.hz
		var e: int = (r.position.x if A.r.position.x < r.position.x else r.end.x) if hz else (r.position.y if A.r.position.y < r.position.y else r.end.y)
		var sg:= 1 if (r.position.x if hz else r.position.y) == e else -1
		for k in 2:
			var p:= Vector3(e * 2, 0, (r.position.y + k) * 2 + 1) if hz else Vector3((r.position.x + k) * 2 + 1, 0, e * 2)
			var tall:= sg < 0
			var b:= Breakable.make(th + ("_wall_c" if tall else "_wall_low"), 1.0, 0.4)
			b.secret = true
			b.cor = c.id
			b.position = p
			b.rotation.y = atan2(- sg if hz else 0, 0 if hz else - sg) + (0.0 if tall else PI)
			root.add_child(b)
			run.breaks.append(b)
			var q:= p + (Vector3(sg, 0, 0) if hz else Vector3(0, 0, sg))
			for z in range(floori(q.z - 1), ceili(q.z + 1)):
				for x in range(floori(q.x - 1), ceili(q.x + 1)):
					L.set_block(x, z, 1)
			put("rubble", p - (Vector3(sg, 0, 0) if hz else Vector3(0, 0, sg)) * 0.6, rng.randf() * TAU, 0.8)
		return
	if ln >= 4 and rng.randf() < 0.45:
		for k in 2:
			_trap(m + (Vector3(0, 0, k * 2 - 1) if c.hz else Vector3(k * 2 - 1, 0, 0)), 0.0)
	else:
		put(["rubble", "bones", "candles"][rng.randi() % 3], m + (Vector3(0, 0, 1.3) if c.hz else Vector3(1.3, 0, 0)), rng.randf() * TAU, 0.8)
	if ln >= 3:
		if c.hz:
			_lamp(Vector3(m.x + 1, 0, r.position.y * 2))
		else:
			_lamp(Vector3(r.position.x * 2, 0, m.z + 1))

func _lamp(p: Vector3) -> void:
	p = Vector3(roundf(p.x / 2) * 2, 0, roundf(p.z / 2) * 2)
	inst(th + "_post", Transform3D(Basis(), p))
	inst("candles", Transform3D(Basis.from_scale(Vector3.ONE * 0.5), p + Vector3(0, 1.62, 0)))
	flame(p + Vector3(0, 1.72, 0), 0.5, 2.4, 7.5)

func _arena(rm: Dictionary) -> void:
	var c: Vector3 = rm.c
	var ring:= func (k: String, n: int, r: float, off:= 0.0, face:= true, sc:= 1.0) -> void:
		for i in n:
			var a:= TAU * (i + off) / n
			var p:= c + Vector3(sin(a), 0, cos(a)) * r
			if on_cross(rm, p, 0.5) or not inside(rm, p, 0.7) or not L.walkable(p):
				continue
			if k in ["urn", "barrel"]:
				breakable(k, p)
			else:
				put(k, p, a + (PI if face else 0.0), sc)
	match th:
		"cata":
			ring.call("column", 8, 10.6, 0.5)
			ring.call("brazier", 8, 8.6, 0.5)
			ring.call("sarcophagus", 12, 12.4, 0.5)
			ring.call("candles", 30, 12.9)
			ring.call("bones", 14, 11.5, 0.3)
			ring.call("statue", 8, 13.2, 0.3)
		"pris":
			ring.call("cage", 8, 11.2, 0.5)
			ring.call("brazier", 8, 9.2, 0.5)
			ring.call("rack", 12, 12.6, 0.3)
			ring.call("barrel", 16, 12.8, 0.2)
			ring.call("rubble", 12, 12.0)
			ring.call("mushrooms", 10, 12.9)
		"sanc":
			ring.call("crystals", 12, 11.6, 0.5, false, 1.5)
			ring.call("statue", 8, 9.6, 0.5)
			ring.call("brazier", 8, 12.4, 0.5)
			ring.call("candles", 36, 12.9)
	for i in 14:
		_deco(rm, "rubble" if th != "sanc" else "candles", 0.8)
