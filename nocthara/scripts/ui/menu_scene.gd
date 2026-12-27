extends Node3D
## Sfondo 3D del menu: sala con bracieri, nebbia e l'assassino con l'equipaggiamento attuale. La telecamera respira.
var cam: Camera3D
var rig: Rig
var t := 0.0
var lights := []
var w: WorldEnv
const GESTI := ["menu_lama", "menu_filo", "menu_collo", "menu_guardia"]
var prova := []  ## banco prova: animazioni scelte
var _pos := 0.0
const Pose := preload("res://scripts/actors/pose.gd")
const Armi := preload("res://scripts/actors/armi.gd")
var disciplina := "pugnali"
var giro := ""
var th := ""  ## tema e figura (vuoti = quelli del giocatore)
var who := "assassin"
var scie := {}  ## mezzelune di luce dietro le lame quando girano svelte: lato -> [scia, ultima punta]
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if th == "":
		th = "sanc" if Profile.d.cnt.get("boss_jailer", 0) > 0 else ("pris" if Profile.d.cnt.get("boss_king", 0) > 0 else "cata")
	w = WorldEnv.make(th)
	add_child(w)
	# Fondale in ombra, luce fredda di taglio e riempimento caldo sul volto.
	w.env.ambient_light_energy = .66
	w.env.ambient_light_color = Color("98a2cc")
	w.env.tonemap_exposure = 1.18
	w.env.adjustment_saturation = 1.0
	w.env.adjustment_contrast = 1.035
	w.env.background_color = Color("191528")
	w.hero.light_color = Color("ffe6cf")
	w.hero.light_energy = 1.85
	w.hero.omni_range = 5.0
	w.hero.omni_attenuation = .91
	w.sun.light_color = Color("9bafff")
	_qualita_rifugio()
	Settings.changed.connect(_qualita_rifugio)
	w.sun.rotation_degrees = Vector3(-38, 145, 0)
	w.sun.light_energy = .72
	w.motes.position = Vector3(0, 1.5, 0)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	fl.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/floor.gdshader")
	for k in ["col", "orm", "nrm", "h"]:
		m.set_shader_parameter("t_" + k, load("res://assets/tex/floor_%s_%s.png" % [th, k]))
	m.set_shader_parameter("wet", .29)
	m.set_shader_parameter("bright", .61)
	m.set_shader_parameter("tile", 4.85)
	fl.material_override = m
	add_child(fl)
	# Ombra di contatto sfumata anche senza atlante delle ombre mobili.
	_ombra(Vector3(.04,.005,-.1),Vector2(1.64,.98),.65)
	for s in [-1,1]:
		_ombra(Vector3(.17*s,.007,.0),Vector2(.44,.62),.74)
	# Copri il vuoto sopra ai muri corti dell'arena.
	for x in range(-5, 6):
		_put("%s_wall_a" % th, Vector3(x*2, 2.45, -7.45))
	for x in range(-7, 8):
		_put("%s_wall_%s" % [th, ["a", "a", "b", "c", "a"][posmod(x * 3 + 2, 5)]], Vector3(x * 2, 0, -7))
	for s in [-1, 1]:
		for z in 4:
			_put(th + "_column", Vector3(s * 3.6, 0, -5.5 + z * 3.4))
		for z in 6:
			_put("%s_wall_a" % th, Vector3(s * 8, 0, -6 + z * 2), -s * PI / 2)
		_put("brazier", Vector3(s * 2.68, 0, -2.75))
		_fire(Vector3(s * 2.68, .95, -2.75), .62, 1.58)
		_put("candles", Vector3(s * 1.7, 0, -4.6), s, 1.3)
		_put("candles", Vector3(s * 3.1, 0, .2), s * 2.0, 1.1)
		_put("statue", Vector3(s * 5.4, 0, -5.6))
	_put(th + "_arch", Vector3(0, 0, -6.6))
	_put({"cata": "sarcophagus", "pris": "cage", "sanc": "altar"}[th], Vector3(0, 0, -5.2), PI / 2 if th == "cata" else 0.0)
	_put("rubble", Vector3(-4.6, 0, -1.4))
	_put("bones", Vector3(4.4, 0, -.6), 1.0)
	rig = Rig.make(who, false, false, who == "assassin")
	rig.rotation.y = -.28
	add_child(rig)
	if who == "assassin":
		_fermaglio()
		giro = _giro_pugnale()
		preview_discipline("pugnali")
		rig.aria = Vector3(.84, .09, -.38)
		for s in ["l", "r"]:
			scie[s] = [Trail.new(rig, s, Color(.62, .38, 1)), Vector3.INF]
			scie[s][0].material_override.set_shader_parameter("power", .30)
			add_child(scie[s][0])
	rig.play("menu" if rig.has("menu") else "idle", 0)
	Profile.updated.connect(_look)
	cam = Camera3D.new()
	cam.fov = 30.0
	cam.current = true
	add_child(cam)
	RenderingServer.global_shader_parameter_set("occl_on", 0.0)
var _scala_partita := -1.0

func _qualita_rifugio() -> void:
	if Settings.mobile and not Settings.web:
		var vp := get_viewport()
		_scala_partita = vp.scaling_3d_scale
		vp.scaling_3d_scale = maxf(_scala_partita, [0.74,0.84,0.93,1.0][int(Settings.v.quality)])
	w.env.fog_light_color = Color("48416c")
	w.env.fog_density = .026
	w.env.fog_light_energy = .47

func _ombra(pos:Vector3, dimensioni:Vector2, alpha:float) -> void:
	var mi := MeshInstance3D.new()
	var piano := PlaneMesh.new()
	piano.size = dimensioni
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = load("res://assets/tex/p_soft.png")
	m.albedo_color = Color(.014,.009,.032,alpha)
	mi.mesh = piano
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	add_child(mi)

func _exit_tree() -> void:
	if _scala_partita > 0.0: get_viewport().scaling_3d_scale = _scala_partita
	RenderingServer.global_shader_parameter_set("occl_on", 1.0)
func _look() -> void:
	if who == "assassin" and disciplina == "pugnali":
		Player.look_from_equip(rig)
		for lama in rig.weapons.values():
			Armi.pugnale(lama)

# Le librerie possono avere gesti diversi. Il giro vero muove il perno
# rispetto all'indice, non soltanto il braccio rispetto al busto.
func _giro_pugnale() -> String:
	var migliore := ""
	var massimo := 0.0
	for gesto in GESTI:
		if not rig.has(gesto):
			continue
		var anim := rig.ap.get_animation(gesto)
		for side in ["r", "l"]:
			var tr := anim.find_track(NodePath("Skeleton3D:weapon_" + side), Animation.TYPE_ROTATION_3D)
			if tr < 0:
				continue
			var arco := 0.0
			for i in range(1, anim.track_get_key_count(tr)):
				var prima: Quaternion = anim.track_get_key_value(tr, i - 1)
				arco += prima.angle_to(anim.track_get_key_value(tr, i))
			if arco > massimo:
				massimo = arco
				migliore = gesto
	return migliore

## Anteprima 3D live nel Rifugio: mostra l'arma o l'aura elementale della disciplina selezionata!
func preview_discipline(disc: String, mago_elem := 0) -> void:
	if not is_instance_valid(rig):
		return
	disciplina = disc
	rig.rotation.y = float({"mago":-.015,"katana":-.12,"pugnali":-.65}.get(disc,-.28))
	for lato in scie:
		var scia: Trail = scie[lato][0]
		scia.on = 0.0
		scia.pts.clear()
		scia.im.clear_surfaces()
		scie[lato][1] = Vector3.INF
	if rig.cur != "menu":
		rig.play("menu", 0.0)
	_pos = 0.0
	rig.equip("l", "")
	rig.equip("r", "")
	if disc == "pugnali":
		rig.set_meta("wr", "-")
		rig.set_meta("wl", "-")
		_look()
	elif disc == "mago":
		var col: Color = [Color("ff6218"), Color("48d8ff"), Color("b848ff")][mago_elem % 3]
		for side in ["r", "l"]:
			rig.equip(side, "dagger1")
			var wm: MeshInstance3D = rig.weapons[side]
			(wm.get_parent() as BoneAttachment3D).bone_name = "hand_" + side
			wm.mesh = Armi.mesh("mago_aura")
			wm.material_override = null
			wm.position = Vector3(0, 0.06, 0)
			wm.basis = Basis.IDENTITY
			wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wm.set_instance_shader_parameter("col", Color(col.r, col.g, col.b, 0.85))
	elif disc == "shuriken":
		for side in ["r", "l"]:
			rig.equip(side, "dagger1")
			var wm: MeshInstance3D = rig.weapons[side]
			wm.mesh = Armi.mesh("shuriken_hand")
			wm.material_override = null
	else:
		rig.equip("r", "sword" if disc == "katana" else "scythe")
		var arma: MeshInstance3D = rig.weapons.r
		arma.mesh = Armi.mesh(disc)
		arma.material_override = null
	if prova.is_empty():
		rig.set_meta("lab_pose", Pose.new(rig, null, disc))

func _put(n: String, p: Vector3, yaw := 0.0, s := 1.0) -> void:
	var i := Mats.prop(n, {"bright":.43 if p.z < -4.8 else .76, "emi_mul":.82})
	i.position = p
	i.rotation.y = yaw
	i.scale = Vector3.ONE * s
	add_child(i)
func _fire(p: Vector3, s: float, e: float) -> void:
	var i := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.center_offset = Vector3(0, .5, 0)
	i.mesh = q
	i.material_override = Mats.shader("flame", {"col": Color(1, .42, .10)})
	i.scale = Vector3(s, s * 1.6, s)
	i.position = p
	i.cast_shadow = 0
	add_child(i)
	var l := OmniLight3D.new()
	l.light_color = Color(1, .64, .34)
	l.light_energy = e
	l.omni_range = 5.25
	l.shadow_enabled = int(Settings.v.shadows) > 0
	l.position = p + Vector3(0, .6, 0)
	add_child(l)
	l.set_meta("e", e)
	lights.append(l)
func _process(dt: float) -> void:
	t += dt
	for i in lights.size():
		lights[i].light_energy = lights[i].get_meta("e") * (.91 + .067 * sin(t * 5.4 + i * 2.1) + .038 * sin(t * 12.0 + i))
	var ar := get_viewport().get_visible_rect().size.aspect()
	var side := -.98 * clampf(ar / 1.78, .7, 1.47)  # il personaggio sta a destra, i pulsanti a sinistra
	cam.position = Vector3(side + sin(t * .21) * .055, 1.26 + sin(t * .33) * .024, 5.0)
	cam.look_at(Vector3(side * .96, 1.04, 0))
	w.hero.global_position = Vector3(-1.18, 2.65, 2.15)
	for s in scie:
		if disciplina == "pugnali" and rig.weapons.has(s):
			var q := rig.tip(s)
			if scie[s][1] != Vector3.INF and q.distance_to(scie[s][1]) > 3.6 * dt:
				scie[s][0].on = dt + .02
			scie[s][1] = q
	if prova.size():
		var p := rig.ap.current_animation_position if rig.ap.is_playing() else -1.0
		if rig.cur == prova[0] and p < _pos:
			prova.append(prova.pop_front())
		if rig.cur != prova[0] or p < 0:
			rig.play(prova[0], .25)
			p = 0.0
		_pos = p
	elif rig.cur == "menu":  # il gesto parte solo quando il riposo ricomincia: la posa coincide e non si vede lo stacco
		var p := rig.ap.current_animation_position
		if p < _pos and disciplina == "pugnali" and giro != "":
			rig.play(giro, .25)
			p = 0.0
		_pos = p
	elif rig.has("menu") and not rig.ap.is_playing():
		rig.play("menu", .25)
		_pos = 0.0

# Fermaglio dell'Ordine. Una sola superficie per cornice, incasso,
# riflessi dell'ametista e due foglie d'argento sulla spalla.
func _fermaglio() -> void:
	var perno := BoneAttachment3D.new()
	perno.bone_name = "clav_l"
	rig.sk.add_child(perno)
	var mi := MeshInstance3D.new()
	mi.name = "Fermaglio"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	var v := [Vector3(0,.044,0),Vector3(.034,.009,0),Vector3(.026,-.018,0),Vector3(0,-.060,0),Vector3(-.026,-.018,0),Vector3(-.034,.009,0)]
	var palette := ["f3debc","bc936e","876349","f2be86","bd8a5d","fff1d2"]
	var gemma := ["f7eaff","ae89ff","6d32dc","ad6df7","673cb2","d5aaff"]
	for i in 6:
		var a:Vector3=v[i]
		var b:Vector3=v[(i+1)%6]
		for strato in [[1.14,.0,"190f2c"],[1.0,.003,palette[i]],[.78,.006,"241735"],[.56,.009,gemma[i]]]:
			var z:=Vector3.BACK*float(strato[1])
			st.set_color(Color(strato[2]).srgb_to_linear())
			st.add_vertex(a*float(strato[0])+z)
			st.add_vertex(b*float(strato[0])+z)
			st.add_vertex(z+Vector3.BACK*.002)
	for i in 2:
		var a := Vector3(.012,-.021-i*.013,.002)
		var b := Vector3(.084-.015*i,.020-.017*i,-.011)
		st.set_color(Color("cd9d6c" if i else "fff1da").srgb_to_linear())
		for q in [a,b,a+Vector3(.017,.027,0)]: st.add_vertex(q)
	st.generate_normals()
	mi.mesh=st.commit()
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rest:=rig.sk.get_bone_global_rest(rig.sk.find_bone("clav_l"))
	mi.transform=rest.affine_inverse()*Transform3D(Basis(Vector3.UP,.27),Vector3(.115,1.485,.138))
	perno.add_child(mi)
