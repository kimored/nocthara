extends RefCounted
## Due modelli originali low-poly, asse Y lungo il manico. Nessun asset preso da altri giochi.
static var modelli := {}
static func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.55
	m.roughness = 0.46
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

static func _pezzo(out: ArrayMesh, points: PackedVector2Array, z: float, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m)
	var indices := Geometry2D.triangulate_polygon(points)
	for side in [-1, 1]:
		for i in range(0, indices.size(), 3):
			for j in 3:
				var p := points[indices[i + (j if side > 0 else 2 - j)]]
				st.add_vertex(Vector3(p.x, p.y, z * side))
	for i in points.size():
		var a := points[i]
		var b := points[(i+1)%points.size()]
		for p in [Vector3(a.x,a.y,-z), Vector3(b.x,b.y,-z), Vector3(b.x,b.y,z), Vector3(a.x,a.y,-z), Vector3(b.x,b.y,z), Vector3(a.x,a.y,z)]:
			st.add_vertex(p)
	st.generate_normals()
	st.commit(out)

static func mesh(stile: String) -> ArrayMesh:
	if modelli.has(stile): return modelli[stile]
	var out := ArrayMesh.new()
	var nero := mat(Color("14111d"))
	var acciaio := mat(Color("474356"))
	var luce := mat(Color("ac43ff"), 2.2)
	var bianco := mat(Color("b7c3d5"), 0.12)
	if stile == "katana":
		_pezzo(out,PackedVector2Array([Vector2(-.045,-.34),Vector2(.045,-.34),Vector2(.045,.1),Vector2(-.045,.1)]),.035,nero)
		for j in 5:
			var y := -.31 + j*.075
			_pezzo(out,PackedVector2Array([Vector2(-.047,y),Vector2(.047,y+.02),Vector2(.047,y+.04),Vector2(-.047,y+.02)]),.039,acciaio)
		_pezzo(out,PackedVector2Array([Vector2(-.13,.07),Vector2(.13,.07),Vector2(.13,.115),Vector2(-.13,.115)]),.06,nero)
		_pezzo(out,PackedVector2Array([Vector2(-.045,.11),Vector2(.045,.11),Vector2(.07,.65),Vector2(.135,1.12),Vector2(.11,1.38),Vector2(.025,1.17),Vector2(-.025,.65)]),.019,acciaio)
		_pezzo(out,PackedVector2Array([Vector2(.026,.11),Vector2(.045,.11),Vector2(.07,.65),Vector2(.135,1.12),Vector2(.11,1.38),Vector2(.105,1.12),Vector2(.045,.65)]),.021,bianco)
	else:
		_pezzo(out,PackedVector2Array([Vector2(-.048,-.78),Vector2(.048,-.78),Vector2(.055,1.35),Vector2(-.055,1.35)]),.047,nero)
		for y in [-.73,-.28,.25,1.15,1.29]:
			_pezzo(out,PackedVector2Array([Vector2(-.063,y),Vector2(.063,y),Vector2(.063,y+.05),Vector2(-.063,y+.05)]),.054,acciaio)
		_pezzo(out,PackedVector2Array([Vector2(-.07,1.28),Vector2(.30,1.45),Vector2(.68,1.41),Vector2(.98,1.18),Vector2(1.13,.77),Vector2(.86,1.01),Vector2(.61,1.1),Vector2(.25,1.12),Vector2(.03,1.05)]),.035,nero)
		_pezzo(out,PackedVector2Array([Vector2(.03,1.05),Vector2(.25,1.12),Vector2(.61,1.1),Vector2(.86,1.01),Vector2(1.13,.77),Vector2(.91,1.16),Vector2(.63,1.24),Vector2(.25,1.24)]),.037,luce)
		_pezzo(out,PackedVector2Array([Vector2(.07,1.07),Vector2(.25,1.12),Vector2(.61,1.1),Vector2(.86,1.01),Vector2(1.13,.77),Vector2(.87,1.045),Vector2(.60,1.14),Vector2(.25,1.16)]),.039,mat(Color("e7b6ff"),1.7))
	modelli[stile] = out
	return out
