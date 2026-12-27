extends RefCounted
## Due modelli originali low-poly, asse Y lungo il manico. Nessun asset preso da altri giochi.
const PUNTA := Vector3(.632, .508, 0)
static var modelli := {}
static func clear_cache() -> void:
	modelli.clear()
static func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.55
	m.roughness = 0.46
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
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
	var nero := mat(Color("0b0913"))
	var acciaio := mat(Color("292138"))
	var luce := mat(Color("b42cff"), 3.8)
	if stile == "katana":
		# Lama sottile, singolo filo curvo, tsuba compatta e impugnatura a due mani.
		_pezzo(out,PackedVector2Array([Vector2(-.018,-.29),Vector2(.018,-.29),Vector2(.018,.075),Vector2(-.018,.075)]),.016,nero)
		for j in 5:
			var y := -.27+j*.063
			_pezzo(out,PackedVector2Array([Vector2(-.019,y),Vector2(.019,y+.02),Vector2(.019,y+.037),Vector2(-.019,y+.016)]),.018,acciaio)
		_pezzo(out,PackedVector2Array([Vector2(-.070,.06),Vector2(.070,.06),Vector2(.078,.08),Vector2(.07,.10),Vector2(-.07,.10),Vector2(-.078,.08)]),.038,nero)
		_lama_katana(out)
	elif stile == "mago_aura":
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(Mats.shader("lab_hand_aura"))
		for uv in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			st.set_uv(uv)
			st.add_vertex(Vector3(uv.x-.5,uv.y-.5,0)*.405)
		st.commit(out)
	elif stile == "shuriken_hand":
		# Shuriken compatto e proporzionato al palmo (raggio 11 cm) per quando è impugnato in mano.
		var arg := mat(Color("7a7090"))
		var pts_h := PackedVector2Array([
			Vector2(0,.115),Vector2(.032,.032),Vector2(.115,0),Vector2(.032,-.032),
			Vector2(0,-.115),Vector2(-.032,-.032),Vector2(-.115,0),Vector2(-.032,.032)
		])
		_pezzo(out,pts_h,.006,arg)
		_pezzo(out,PackedVector2Array([Vector2(0,.12),Vector2(.014,.045),Vector2(0,.025),Vector2(-.014,.045)]),.008,luce)
		_pezzo(out,PackedVector2Array([Vector2(.12,0),Vector2(.045,.014),Vector2(.025,0),Vector2(.045,-.014)]),.008,luce)
		_pezzo(out,PackedVector2Array([Vector2(0,-.12),Vector2(.014,-.045),Vector2(0,-.025),Vector2(-.014,-.045)]),.008,luce)
		_pezzo(out,PackedVector2Array([Vector2(-.12,0),Vector2(-.045,.014),Vector2(-.025,0),Vector2(-.045,-.014)]),.008,luce)
	elif stile == "shuriken":
		# Stella ninja affilata e ben leggibile dall'alto: 4 lame larghe bicolore + nucleo brillante.
		var argento := mat(Color("7a7090"))
		var core_w := mat(Color("f4d8ff"), 4.2)
		var pts := PackedVector2Array([
			Vector2(0,.36),Vector2(.09,.10),Vector2(.36,0),Vector2(.10,-.09),
			Vector2(0,-.36),Vector2(-.09,-.10),Vector2(-.36,0),Vector2(-.10,.09)
		])
		_pezzo(out,pts,.014,nero)
		_pezzo(out,PackedVector2Array([Vector2(0,.36),Vector2(.08,.11),Vector2(0,.07),Vector2(-.03,.15)]),.016,argento)
		_pezzo(out,PackedVector2Array([Vector2(.36,0),Vector2(.11,-.08),Vector2(.07,0),Vector2(.15,.03)]),.016,argento)
		_pezzo(out,PackedVector2Array([Vector2(0,-.36),Vector2(-.08,-.11),Vector2(0,-.07),Vector2(.03,-.15)]),.016,argento)
		_pezzo(out,PackedVector2Array([Vector2(-.36,0),Vector2(-.11,.08),Vector2(-.07,0),Vector2(-.15,-.03)]),.016,argento)
		_pezzo(out,PackedVector2Array([Vector2(0,.37),Vector2(.03,.14),Vector2(0,.08),Vector2(-.03,.14)]),.018,luce)
		_pezzo(out,PackedVector2Array([Vector2(.37,0),Vector2(.14,.03),Vector2(.08,0),Vector2(.14,-.03)]),.018,luce)
		_pezzo(out,PackedVector2Array([Vector2(0,-.37),Vector2(.03,-.14),Vector2(0,-.08),Vector2(-.03,-.14)]),.018,luce)
		_pezzo(out,PackedVector2Array([Vector2(-.37,0),Vector2(-.14,.03),Vector2(-.08,0),Vector2(-.14,-.03)]),.018,luce)
		_pezzo(out,PackedVector2Array([Vector2(0,.06),Vector2(.06,0),Vector2(0,-.06),Vector2(-.06,0)]),.020,core_w)
	elif stile == "ghiaccio":
		# Cristallo di ghiaccio 3D sfaccettato (punta glaciale ciano + nucleo bianco).
		var ice := mat(Color("48d8ff"), 2.6)
		var frost := mat(Color("e4fbff"), 3.6)
		_pezzo(out,PackedVector2Array([Vector2(0,0),Vector2(.16,.35),Vector2(.12,1.15),Vector2(0,1.65),Vector2(-.12,1.15),Vector2(-.16,.35)]),.09,ice)
		_pezzo(out,PackedVector2Array([Vector2(0,.20),Vector2(.08,.55),Vector2(0,1.58),Vector2(-.08,.55)]),.11,frost)
	elif stile == "meteora":
		# Cristallo di lava / meteora infuocata spigolosa (niente sfera liscia!).
		var lava := mat(Color("ff4808"), 3.2)
		var gold := mat(Color("ffd24a"), 4.0)
		var rock := mat(Color("240c08"))
		_pezzo(out,PackedVector2Array([Vector2(0,.52),Vector2(.34,.28),Vector2(.46,-.08),Vector2(.22,-.44),Vector2(-.26,-.42),Vector2(-.48,-.04),Vector2(-.30,.32)]),.32,rock)
		_pezzo(out,PackedVector2Array([Vector2(0,.56),Vector2(.24,.22),Vector2(.38,-.06),Vector2(.14,-.40),Vector2(-.18,-.36),Vector2(-.38,-.04),Vector2(-.22,.26)]),.36,lava)
		_pezzo(out,PackedVector2Array([Vector2(0,.34),Vector2(.22,0),Vector2(0,-.34),Vector2(-.22,0)]),.39,gold)
	else:
		# Falce da guerra. Il pomolo a -55 cm è il punto di appoggio.
		_pezzo(out, PackedVector2Array([Vector2(-.014,-.55), Vector2(.014,-.55), Vector2(.022,.90), Vector2(-.022,.90)]), .018, nero)
		for y in [-.53, -.37, -.27, .07, .16, .69, .77, .87]:
			_pezzo(out, PackedVector2Array([Vector2(-.026,y),Vector2(.026,y),Vector2(.026,y+.021),Vector2(-.026,y+.021)]), .023, acciaio)
		# Due profili curvi convergono nella stessa punta. Bisello e filo
		# luminoso seguono la curva interna anziché gonfiare la sagoma.
		var esterno := PackedVector2Array()
		var interno := PackedVector2Array()
		var filo := PackedVector2Array()
		for i in 17:
			var t := float(i) / 16.0
			var a := Vector2(-.032,.945).bezier_interpolate(Vector2(.24,1.055),Vector2(.56,.94),Vector2(PUNTA.x,PUNTA.y),t)
			var b := Vector2(-.032,.786).bezier_interpolate(Vector2(.25,.852),Vector2(.462,.823),Vector2(PUNTA.x,PUNTA.y),t)
			esterno.append(a)
			interno.append(b)
			filo.append(b.lerp(a, .19))
		var lama := esterno.duplicate()
		var bordo := filo.duplicate()
		for i in range(15,-1,-1):
			lama.append(interno[i])
			bordo.append(interno[i])
		_pezzo(out,lama,.014,nero)
		_pezzo(out,bordo,.016,luce)
		_pezzo(out,PackedVector2Array([Vector2(-.067,.87),Vector2(0,1.015),Vector2(.086,.89),Vector2(0,.728)]),.031,acciaio)
		_pezzo(out,PackedVector2Array([Vector2(-.024,.87),Vector2(0,.936),Vector2(.026,.87),Vector2(0,.812)]),.033,luce)
		_edge(out,interno,.022)
	modelli[stile] = out
	return out

# La costa, il piatto e il bisello condividono una superficie opaca.
# Il filo è una striscia di metallo separata, affilata fino al kissaki.
static func _lama_katana(out: ArrayMesh) -> void:
	var steel := mat(Color.WHITE)
	steel.vertex_color_use_as_albedo = true
	steel.vertex_color_is_srgb = true
	steel.metallic = .23
	steel.roughness = .38
	var edge := mat(Color("b04bff"), .72)
	var body := SurfaceTool.new()
	var line := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	line.begin(Mesh.PRIMITIVE_TRIANGLES)
	body.set_material(steel)
	line.set_material(edge)
	var prev := PackedVector2Array()
	var colors := [Color("34344a"), Color("787e97"), Color("d4deed")]
	for i in 25:
		var t := i / 24.0
		var y := .10 + .88*t
		# La punta converge negli ultimi 11 cm. Il filo non oltrepassa la sagoma.
		var taper := 1.0 - pow(maxf(0.0, (t-.875)*8.0), 1.65)
		var x := -.027 + .015*t + .080*t*t + .030*(1.0-taper)
		var width := lerpf(.054,.041,t)*taper
		var row := PackedVector2Array()
		for f in [1.0,.84,.42,.125,0.0]:
			row.append(Vector2(x+width*f,y))
		if i>0:
			for band in 4:
				var target := line if band==3 else body
				var verts := [prev[band],row[band],row[band+1],prev[band+1]]
				for side in [-1.0,1.0]:
					# Alla punta resta un solo triangolo per faccia.
					var order := [0,1,2,0,2,3] if side<0.0 else [0,2,1,0,3,2]
					for n in range(3 if i==24 else 0,6):
						var idx:int=order[n]
						var pt: Vector2 = verts[idx]
						var j := band + (1 if idx>=2 else 0)
						var z: float = [.006,.009,.009,.0025,0.0][j]
						if pt.y > .979: z=0.0
						if band != 3: target.set_color(colors[band])
						target.add_vertex(Vector3(pt.x,pt.y,z*side))
			# Dorso chiuso anche quando l'arma è vista di taglio.
			for k in ([0,2,3] if i==24 else [0,1,2,0,2,3]):
				var v := prev[0] if k==0 or k==3 else row[0]
				body.set_color(colors[0])
				body.add_vertex(Vector3(v.x,v.y,0.0 if v.y>.979 else (-.006 if k<2 else .006)))
		prev = row
	for st in [body,line]:
		st.generate_normals()
		st.commit(out)
	_pezzo(out,PackedVector2Array([Vector2(-.031,.1),Vector2(.031,.1),Vector2(.029,.133),Vector2(-.028,.133)]),.013,mat(Color("bca079")))

# Due nastri incrociati per avere un alone sottile da ogni angolo, senza luci dinamiche.
static func _edge(out: ArrayMesh, points: Array, w: float) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(Mats.shader("lab_edge"))
	for j in range(points.size()-1):
		var a: Vector2=points[j]
		var b: Vector2=points[j+1]
		var av:=Vector3(a.x,a.y,0)
		var bv:=Vector3(b.x,b.y,0)
		var side:=Vector3(b.y-a.y,a.x-b.x,0).normalized()
		for axis in [side,Vector3.BACK]:
			for item in [[av-axis*w,0.0,0.0],[bv-axis*w,1.0,0.0],[bv+axis*w,1.0,1.0],[av-axis*w,0.0,0.0],[bv+axis*w,1.0,1.0],[av+axis*w,0.0,1.0]]:
				st.set_uv(Vector2(item[1],item[2]))
				st.add_vertex(item[0])
	st.commit(out)

# Pugnali esistenti: ricostruisce solo i due bordi dalla geometria della lama.
# Campioni da sezioni dei triangoli, una volta per modello equipaggiato.
static func pugnale(w: MeshInstance3D) -> void:
	if w.has_meta("lab_neon"): return
	w.set_meta("lab_neon",true)
	var key: String=str(w.mesh.resource_path)+str(w.mesh.get_aabb())
	if not modelli.has(key):
		var bounds:=w.mesh.get_aabb()
		var z0:=maxf(.085,bounds.end.z*.19)
		var z1:=bounds.end.z-.001
		var left: Array=[]
		var right: Array=[]
		for j in 19:
			var z:=lerpf(z0,z1,j/18.0)
			var lo:=INF
			var hi:=-INF
			for i in w.mesh.get_surface_count():
				var arr:=w.mesh.surface_get_arrays(i)
				var verts: PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
				var inds: PackedInt32Array=arr[Mesh.ARRAY_INDEX]
				var n:=inds.size() if not inds.is_empty() else verts.size()
				for k in range(0,n-2,3):
					for l in 3:
						var ia:=k+l
						var ib:=k+(l+1)%3
						var a:=verts[inds[ia] if not inds.is_empty() else ia]
						var b:=verts[inds[ib] if not inds.is_empty() else ib]
						if (a.z-z)*(b.z-z)>0 or absf(a.z-b.z)<.00001: continue
						var x:=lerpf(a.x,b.x,(z-a.z)/(b.z-a.z))
						lo=minf(lo,x); hi=maxf(hi,x)
			if lo<INF:
				left.append(Vector2(lo,z)); right.append(Vector2(hi,z))
		var out:=ArrayMesh.new()
		if left.size()>1:
			_edge(out,left,.024); _edge(out,right,.024)
			modelli[key]=out
	if not modelli.has(key): return
	var edge:=MeshInstance3D.new()
	edge.mesh=modelli[key]
	edge.rotation.x=PI*.5
	edge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(edge)
