class_name DungeonBuilder extends Builder
## Costruttore multi-bioma del Dungeon Vivente (basato su Orda V14 MultiMesh + LOD compatti).
## Posiziona ambienti distinti, trappole reattive all'Allerta, forzieri, Altare Forgia, Mercante, Santuario e Reliquiario Segreto.
const Ambienti := preload("res://scripts/living/ambienti.gd")
const Trappola := preload("res://scripts/living/trap_living.gd")

var aria := {}
var messi := []

func amb(r: int) -> Dictionary:
	return L.rooms[r].amb if r >= 0 and r < L.rooms.size() and L.rooms[r].has("amb") else Ambienti.CASA

func di(p: Vector3) -> int:
	for r in L.rooms:
		if L.distanza(r.id, p) <= 0.6:
			return r.id
	return -1

func build(r: Run) -> void:
	aria = Ambienti.ARIE[absi(hash(int(r.cfg.seed) * 13 + 5)) % Ambienti.ARIE.size()]
	run = r
	if Settings.mobile:
		_alleggerisci(r)
	super(r)
	var w: WorldEnv = r.world
	w.sun.light_color = aria.sole
	if aria.nebbia != Color():
		w.env.background_color = aria.nebbia * 0.4
		w.env.fog_light_color = aria.nebbia.lightened(0.06)
	for m in root.get_children():
		if m is MultiMeshInstance3D and m.material_override is ShaderMaterial and m.material_override.get_shader_parameter("deep") is Color:
			m.material_override.set_shader_parameter("deep", aria.abisso)
			r.vene.append([m.material_override, "deep", aria.abisso])

func _alleggerisci(r) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for st in ["pris", "sanc"]:
		for k in ["wall_a", "wall_b", "wall_c", "wall_low", "column", "post", "arch", "stairs"]:
			var n := "env/%s_%s" % [st, k]
			var m = Mats.mesh("env", "%s_%s" % [st, k])
			if Mats._s.has(n + "#"):
				continue
			Mats._s[n + "#"] = true
			for liv in [1, 0]:
				var c = r._compatta(m, liv) if m is ArrayMesh and r.has_method("_compatta") else null
				if c and c.surface_get_array_index_len(0) >= 1800 and c.surface_get_array_index_len(0) < m.surface_get_array_index_len(0):
					Mats._s[n] = c
					break

func inst(m: String, x: Transform3D) -> void:
	if m.begins_with(th + "_"):
		m = amb(di(x.origin)).st + m.substr(th.length())
	super(m, x)

func flame(p: Vector3, s: float, light := 3.6, rng_ := 8.0) -> void:
	var q := [th, col]
	var a := amb(di(p))
	col = Color(a.luce)
	th = "sanc" if col.b > col.r else "cata"
	super(p, s, light, rng_)
	th = q[0]
	col = q[1]

func _floors() -> void:
	var gruppi := {}
	for y in L.H:
		var x := 0
		while x < L.W:
			var c := L.cell(x, y)
			if c < 0:
				x += 1
				continue
			var e := x
			while e < L.W and L.cell(e, y) == c and e / CH == x / CH:
				e += 1
			var A: Dictionary = amb(c) if c < 1000 else Ambienti.CASA
			var k := "%s|%s|%d|%d" % [A.st, A.pav, x / CH, y / CH]
			if not gruppi.has(k):
				gruppi[k] = [A, []]
			gruppi[k][1].append([x, e, y])
			x = e
	var mats := {}
	for k in gruppi:
		var A: Dictionary = gruppi[k][0]
		var mk := "%s|%s" % [A.st, A.pav]
		if not mats.has(mk):
			var mat := ShaderMaterial.new()
			mat.shader = load("res://shaders/floor_vivo.gdshader")
			for t in ["col", "orm", "nrm"]:
				mat.set_shader_parameter("t_" + t, load("res://assets/tex/floor_%s_%s.png" % [A.st, t]))
			for i in 4:
				mat.set_shader_parameter(["tile", "wet", "dirt_amt", "bright"][i], A.pav[i])
			mat.set_shader_parameter("tinta", A.pav[4])
			mats[mk] = [mat, 0.003 * mats.size()]
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		s.set_normal(Vector3.UP)
		var h: float = mats[mk][1]
		for q in gruppi[k][1]:
			var a := Vector3(q[0] * 2 - 0.06, h, q[2] * 2 - 0.06)
			var b := Vector3(q[1] * 2 + 0.06, h, q[2] * 2 + 2.06)
			for v in [a, Vector3(b.x, h, a.z), b, a, b, Vector3(a.x, h, b.z)]:
				s.set_uv(Vector2(v.x, v.z))
				s.add_vertex(v)
		var mi := MeshInstance3D.new()
		mi.mesh = s.commit()
		mi.material_override = mats[mk][0]
		mi.cast_shadow = 0
		mi.layers = 3
		root.add_child(mi)

func _abyss() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(L.W, L.H) * 2.0 + Vector2(80, 80)
	mi.mesh = pm
	mi.position = Vector3(L.W, -4.7, L.H)
	mi.material_override = Mats.shader("abyss", {"col": aria.abisso})
	run.vene.append([mi.material_override, "col", aria.abisso])
	mi.cast_shadow = 0
	root.add_child(mi)

# La grata di LivingRun è l'unico ostacolo. Il muro distruttibile della
# campagna avrebbe lasciato una seconda collisione anche a grata aperta.
func _dress_cor(c: Dictionary) -> void:
	if not c.secret: super(c)

func _dress(rm: Dictionary) -> void:
	var prima := th
	messi = []
	if rm.kind in ["boss", "start"]:
		th = rm.amb.st
		super(rm)
		th = prima
		return
	var A: Dictionary = rm.amb
	var c: Vector3 = rm.c
	var s := Vector2(rm.r.size) * 2.0
	th = A.st
	if rng.randf() < 0.55 or rm.tipo in ["sigillo", "miniboss", "segreta"]:
		medal(c, minf(minf(s.x, s.y) * 0.62, 11.0))
	if rm.tipo == "sigillo":
		usable("ritual", c, rm, PI / 4)
	elif rm.tipo in ["mercante", "santuario", "segreta"]:
		var inter := LivingInteractables.Altare.crea(c, rm.id, rm.tipo)
		root.add_child(inter)
		run.usables.append(inter)
		L.occupy(inter.position, 0.9, 0.9, 3)
	else:
		_ostacoli(rm, A.ost, s)
		_trappole(rm, A, s)
		if rm.tipo == "tesoro" or rng.randf() < 0.35:
			var q := _wall_spot(rm)
			if q != Vector3.INF and not on_cross(rm, q, 0.3):
				usable("chest", q, rm, PI / 4)
	var area := s.x * s.y
	for i in int(area / 18.0) + 2:
		var p := _wall_spot(rm)
		if p == Vector3.INF:
			continue
		var k: String = A.cose[rng.randi() % A.cose.size()]
		if k in ["urn", "barrel", "crate"]:
			for j in rng.randi_range(1, 3):
				var q := p + Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-0.9, 0.9))
				if inside(rm, q, 0.35) and not on_cross(rm, q, -0.6):
					breakable(k, q)
		elif FOOT.has(k):
			_metti(rm, k, p, _wall_yaw(rm, p), 1.0, 1.6)
		else:
			put(k, p, rng.randf() * TAU, rng.randf_range(0.8, 1.25))
	for i in int(area / 45.0):
		var p := c + Vector3(rng.randf_range(-0.5, 0.5) * s.x, 0, rng.randf_range(-0.5, 0.5) * s.y)
		if not FOOT.has(A.sparsi) and inside(rm, p, 0.5) and L.walkable(p):
			put(A.sparsi, p, rng.randf() * TAU, rng.randf_range(0.5, 0.95))
	th = prima

func _metti(rm: Dictionary, k: String, p: Vector3, yaw: float, sc := 1.0, spazio := 2.3) -> bool:
	var f: Array = FOOT.get(k, [0.4, 0.4, 0])
	if on_cross(rm, p, 0.4) or not inside(rm, p, maxf(f[0], f[1]) * sc + 0.15) or not L.walkable(p):
		return false
	for q in messi:
		if q.distance_to(p) < spazio:
			return false
	messi.append(p)
	put(k, p, yaw, sc)
	return true

func _ostacoli(rm: Dictionary, tipo: String, s: Vector2) -> void:
	var c := Vector3(rm.r.position.x * 2 + s.x * 0.5, 0, rm.r.position.y * 2 + s.y * 0.5)
	var lungo := s.x >= s.y
	var u := Vector3.RIGHT if lungo else Vector3.BACK
	var v := Vector3.BACK if lungo else Vector3.RIGHT
	var a := maxf(s.x, s.y) * 0.5
	var b := minf(s.x, s.y) * 0.5
	var yu := 0.0 if lungo else PI / 2
	match tipo:
		"colonne":
			var passo := rng.randf_range(3.6, 4.8)
			var x := -a + 2.6
			while x < a - 2:
				for sg in [-1, 1]:
					_metti(rm, "column" if rng.randf() < 0.85 else "statue", c + u * x + v * sg * b * 0.52, 0)
				x += passo
		"tombe", "lapidi":
			var k := "sarcophagus" if tipo == "tombe" else "tomb"
			var du := 3.6 if tipo == "tombe" else 2.7
			var dv := 4.2 if tipo == "tombe" else 3.0
			var x := -a + 2.2
			while x < a - 1.5:
				var z := -b + 2.4
				while z < b - 1.8:
					if rng.randf() < 0.62:
						_metti(rm, k, c + u * x + v * z, yu)
					z += dv
				x += du
		"casse":
			for i in rng.randi_range(5, 8):
				var p := c + u * rng.randf_range(-a, a) * 0.8 + v * rng.randf_range(-b, b) * 0.8
				for j in rng.randi_range(3, 5):
					var q := p + Vector3((j % 2) * 1.05, 0, (j / 2) * 1.05)
					if inside(rm, q, 0.5) and not on_cross(rm, q, 0.2):
						breakable("crate" if rng.randf() < 0.65 else "barrel", q)
		"celle":
			for i in 10:
				var t := TAU * i / 10.0 + rng.randf() * 0.3
				_metti(rm, "cage" if i % 3 else "rack", c + u * sin(t) * a * 0.62 + v * cos(t) * b * 0.6, -t)
		"cristalli":
			for i in 26:
				if messi.size() < 9:
					_metti(rm, "crystals", c + u * rng.randf_range(-a, a) * 0.85 + v * rng.randf_range(-b, b) * 0.85, rng.randf() * TAU, rng.randf_range(0.9, 1.9), 3.0)
		"funghi":
			for i in 22:
				var p := c + u * rng.randf_range(-a, a) * 0.92 + v * rng.randf_range(-b, b) * 0.92
				if inside(rm, p, 0.4) and L.walkable(p):
					put("mushrooms", p, rng.randf() * TAU, rng.randf_range(0.8, 2.1))
		"statue":
			var n := rng.randi_range(6, 9)
			for i in n:
				var t := TAU * (i + 0.5) / n
				_metti(rm, "statue" if i % 2 else "brazier", c + u * sin(t) * a * 0.6 + v * cos(t) * b * 0.6, t + PI if lungo else -t)

func _trappole(rm: Dictionary, A: Dictionary, s: Vector2) -> void:
	var trap_room: bool = rm.tipo == "trappole"
	if not trap_room and rng.randf() > (0.90 if rm.tipo in ["elite", "miniboss"] else 0.72):
		return
	var kind: String = A.get("trap", "spikes")
	var n := rng.randi_range(8, 11) if trap_room else (rng.randi_range(5, 7) if rm.tipo in ["elite", "miniboss"] else rng.randi_range(3, 5))
	var c: Vector3 = rm.c
	var punti := []
	if rng.randf() < 0.5 or trap_room:
		var u := Vector3.RIGHT if rng.randf() < 0.5 else Vector3.BACK
		var q := c + u.cross(Vector3.UP) * rng.randf_range(3.0, 4.8) * (1 if rng.randf() < 0.5 else -1)
		for i in n:
			punti.append(q + u * (i - (n - 1) * 0.5) * 2.3)
	for i in 40:
		punti.append(c + Vector3(rng.randf_range(-0.42, 0.42) * s.x, 0, rng.randf_range(-0.42, 0.42) * s.y))
	var messe := 0
	for p: Vector3 in punti:
		if messe >= n:
			break
		p = Vector3(roundf(p.x), 0.02, roundf(p.z))
		if p.distance_to(c) < 2.8 or not inside(rm, p, 1.1) or not L.walkable(p):
			continue
		if rm.doors.any(func(d): return L.soglia(d, rm.id).distance_to(p) < 3.4) or messi.any(func(q): return q.distance_to(p) < 2.2):
			continue
		var t: Trap = Trappola.crea(kind, rm.id, messe * 0.30, (not trap_room) and messe >= int(n * 0.55))
		t.position = p
		root.add_child(t)
		run.trappole.append(t)
		messi.append(p)
		messe += 1
