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
	w.amb = .75
	w.sun.rotation_degrees = Vector3(-38, 145, 0)
	w.sun.light_energy = .8
	w.motes.position = Vector3(0, 1.5, 0)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	fl.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/floor.gdshader")
	for k in ["col", "orm", "nrm", "h"]:
		m.set_shader_parameter("t_" + k, load("res://assets/tex/floor_%s_%s.png" % [th, k]))
	m.set_shader_parameter("wet", .5)
	fl.material_override = m
	add_child(fl)
	for x in range(-7, 8):
		_put("%s_wall_%s" % [th, ["a", "a", "b", "c", "a"][posmod(x * 3 + 2, 5)]], Vector3(x * 2, 0, -7))
	for s in [-1, 1]:
		for z in 4:
			_put(th + "_column", Vector3(s * 3.6, 0, -5.5 + z * 3.4))
		for z in 6:
			_put("%s_wall_a" % th, Vector3(s * 8, 0, -6 + z * 2), -s * PI / 2)
		_put("brazier", Vector3(s * 2.5, 0, -2.2))
		_fire(Vector3(s * 2.5, .95, -2.2), .85, 2.8)
		_put("candles", Vector3(s * 1.7, 0, -4.6), s, 1.3)
		_put("candles", Vector3(s * 3.1, 0, .2), s * 2.0, 1.1)
		_put("statue", Vector3(s * 5.4, 0, -5.6))
	_put(th + "_arch", Vector3(0, 0, -6.6))
	_put({"cata": "sarcophagus", "pris": "cage", "sanc": "altar"}[th], Vector3(0, 0, -5.2), PI / 2 if th == "cata" else 0.0)
	_put("rubble", Vector3(-4.6, 0, -1.4))
	_put("bones", Vector3(4.4, 0, -.6), 1.0)
	rig = Rig.make(who)
	rig.rotation.y = -.28
	add_child(rig)
	if who == "assassin":
		giro = _giro_pugnale()
		preview_discipline("pugnali")
		rig.aria = Vector3(1.5, .15, -.35)
		for s in ["l", "r"]:
			scie[s] = [Trail.new(rig, s, Color(.62, .38, 1)), Vector3.INF]
			scie[s][0].material_override.set_shader_parameter("power", .30)
			add_child(scie[s][0])
	rig.play("menu" if rig.has("menu") else "idle", 0)
	Profile.updated.connect(_look)
	cam = Camera3D.new()
	cam.fov = 34
	cam.current = true
	add_child(cam)
	RenderingServer.global_shader_parameter_set("occl_on", 0.0)
func _exit_tree() -> void:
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
	var i := Mats.prop(n)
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
	l.light_color = Color(1, .58, .28)
	l.light_energy = e
	l.omni_range = 9
	l.shadow_enabled = int(Settings.v.shadows) > 0
	l.position = p + Vector3(0, .6, 0)
	add_child(l)
	l.set_meta("e", e)
	lights.append(l)
func _process(dt: float) -> void:
	t += dt
	for i in lights.size():
		lights[i].light_energy = lights[i].get_meta("e") * (.86 + .12 * sin(t * 8.7 + i * 2.1) + .08 * sin(t * 21.0 + i))
	var ar := get_viewport().get_visible_rect().size.aspect()
	var side := -.92 * clampf(ar / 1.78, .7, 1.4)  # il personaggio sta a destra, i pulsanti a sinistra
	cam.position = Vector3(side + sin(t * .21) * .12, 1.42 + sin(t * .33) * .05, 5.0)
	cam.look_at(Vector3(side * .96, 1.12, 0))
	w.hero.global_position = Vector3(1.2, 2.6, 2.4)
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
