class_name TouchPad extends Control
## Comandi touch: joystick virtuale, attacco, abilità con mira a trascinamento, schivata, interazione contestuale.
## Posizioni relative all'angolo in basso a destra (o sinistra per il joystick), modificabili da Impostazioni.
const DEFAULT := {"attack": [-205, -190, 98], "dodge": [-395, -120, 64], "skill1": [-385, -285, 64], "skill2": [-235, -395, 64], "skill3": [-75, -405, 64], "ult": [-520, -215, 70], "potion1": [-560, -88, 44], "potion2": [-665, -88, 44], "interact": [-560, -370, 62], "stick": [270, -240, 125]}
const DEAD := .12
var btn := {}  ## nome -> SkillIcon
var fingers := {}  ## indice -> {n, from, pos}
var knob := Vector2.ZERO
var base := Vector2.ZERO
var stick_on := false
var editing := false
var edit_n := ""
var aim_mesh: MeshInstance3D

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE if not editing else MOUSE_FILTER_STOP
	for n in DEFAULT:
		if n == "stick":
			continue
		var s := SkillIcon.new(n, 100, true)
		add_child(s)
		btn[n] = s
	refresh()
	resized.connect(place)
	Settings.changed.connect(place)
	Profile.updated.connect(refresh)
	place()

func refresh() -> void:
	var L: Array = Profile.d.load
	for i in 3:
		var icon: SkillIcon = btn["skill%d" % (i + 1)]
		icon.set_id(L[i])
		icon.visible = editing or icon.id != ""
	btn.ult.set_id(Profile.d.ult)
	btn.ult.visible = editing or btn.ult.id != ""
	btn.attack.set_id("attack")
	btn.dodge.set_id("dodge")
	btn.potion1.set_id("pot_hp")
	btn.potion2.set_id("pot_en")
	btn.interact.ic.texture = UI.tex("s_hand")

func pos_of(n: String) -> Vector2:
	var d: Array = Settings.v.t_pos.get(n, DEFAULT[n])
	var m := safe()
	return Vector2(m.x + d[0], size.y - m.w + d[1]) if n == "stick" else Vector2(size.x - m.z + d[0], size.y - m.w + d[1])
func rad(n: String) -> float:
	return DEFAULT[n][2] * Settings.v.t_size
## Margini sicuri (tacca, bordi arrotondati): sinistra, sopra, destra, sotto
static func safe() -> Vector4:
	if not Settings.mobile or not OS.has_feature("mobile"):
		return Vector4(24, 16, 24, 16) if Settings.mobile else Vector4.ZERO
	var s := DisplayServer.get_display_safe_area()
	var w := DisplayServer.screen_get_size()
	var tree := Engine.get_main_loop() as SceneTree
	var k: float = tree.root.get_visible_rect().size.x / maxf(w.x, 1)
	return Vector4(s.position.x, s.position.y, w.x - s.end.x, w.y - s.end.y) * k + Vector4(16, 10, 16, 10)

func place() -> void:
	for n in btn:
		var r := rad(n)
		btn[n].size = Vector2(r, r) * 2
		btn[n].custom_minimum_size = btn[n].size
		btn[n].position = pos_of(n) - Vector2(r, r)
		btn[n].modulate.a = Settings.v.t_alpha
	base = pos_of("stick")
	queue_redraw()

func _input(e: InputEvent) -> void:
	if editing:
		return
	if not Hub.enabled or not is_visible_in_tree():
		if fingers.size():
			_release_all()
		return
	if e is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed:
			_down(e.index, p)
		else:
			_up(e.index)
	elif e is InputEventScreenDrag and fingers.has(e.index):
		fingers[e.index].pos = get_global_transform_with_canvas().affine_inverse() * e.position
		_drag(fingers[e.index])

func _down(i: int, p: Vector2) -> void:
	var best := ""
	var bd := 1e9
	for n in btn:
		if not btn[n].visible:
			continue
		var d: float = p.distance_to(pos_of(n)) - rad(n)
		if d < 22 and d < bd:
			bd = d
			best = n
	if best != "":
		fingers[i] = {"n": best, "from": p, "pos": p}
		btn[best].down = true
		Hub.t_held[best] = true
		if best == "attack" or best in ["dodge", "interact", "potion1", "potion2"]:
			Hub.press(best)
		if Settings.v.vibro and Settings.mobile:
			Input.vibrate_handheld(12)
	elif p.x < size.x * .45 and p.y > size.y * .25 and not stick_on:
		if Settings.v.t_float:
			base = Vector2(maxf(p.x, 130), minf(p.y, size.y - 120))
		stick_on = true
		fingers[i] = {"n": "stick", "from": base, "pos": p}
		_drag(fingers[i])

func _drag(f: Dictionary) -> void:
	if f.n == "stick":
		var R := rad("stick")
		var d: Vector2 = (f.pos - base) / R
		if d.length() > 1.35 and Settings.v.t_float:
			base += (f.pos - base).normalized() * (d.length() - 1.35) * R
		knob = d.limit_length()
		var l := knob.length()
		Hub.t_move = Vector2.ZERO if l < DEAD else knob.normalized() * minf((l - DEAD) / (.85 - DEAD), 1.0)
		Hub.t_held["sprint"] = d.length() > 1.25
		queue_redraw()
	elif f.n.begins_with("skill") or f.n == "ult":
		var id: String = btn[f.n].id
		var d: Vector2 = (f.pos - f.from) / 130.0
		if id != "" and d.length() > .25:
			Hub.t_aim[id] = d.limit_length().rotated(-Hub.CAM_YAW)
		else:
			Hub.t_aim.erase(id)

func _up(i: int) -> void:
	if not fingers.has(i):
		return
	var f: Dictionary = fingers[i]
	fingers.erase(i)
	Hub.t_held.erase(f.n)
	if f.n == "stick":
		stick_on = false
		knob = Vector2.ZERO
		Hub.t_move = Vector2.ZERO
		Hub.t_held.erase("sprint")
		base = pos_of("stick")
		queue_redraw()
		return
	btn[f.n].down = false
	if f.n.begins_with("skill") or f.n == "ult":
		if (f.pos - f.from).length() < 260 or Hub.t_aim.has(btn[f.n].id):
			Hub.press(f.n)

func _release_all() -> void:
	for i in fingers.keys():
		_up(i)
	Hub.clear()

func _process(_d: float) -> void:
	if editing:
		return
	var r := Run.cur
	if not r or not r.player:
		return
	btn.interact.visible = r.near != null
	_aim_line(r)

func _aim_line(r: Run) -> void:
	var a := Vector2.ZERO
	var id := ""
	for f in fingers.values():
		if f.n in btn and Hub.t_aim.has(btn[f.n].id):
			id = btn[f.n].id
			a = Hub.t_aim[id]
	if not is_instance_valid(aim_mesh):
		aim_mesh = MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(2, 2)
		aim_mesh.mesh = q
		aim_mesh.material_override = Mats.shader("tele")
		aim_mesh.cast_shadow = 0
		aim_mesh.set_instance_shader_parameter("col", Color(.6, .35, 1, .9))
		aim_mesh.set_instance_shader_parameter("prog", 1.0)
		r.add_child(aim_mesh)
	aim_mesh.visible = id != ""
	if id == "":
		return
	var v := r.player.skills.val(id)
	var o := r.player.global_position
	var yaw := atan2(a.x, a.y)
	if DB.skills[id].get("aim", "") == "ground":
		aim_mesh.set_instance_shader_parameter("shape", 0.0)
		aim_mesh.global_transform = Transform3D(Basis.from_scale(Vector3(v.rad, 1, v.rad)), o + Vector3(a.x, 0, a.y) * v.rng + Vector3(0, .07, 0))
	else:
		aim_mesh.set_instance_shader_parameter("shape", 2.0)
		aim_mesh.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(.7, 1, v.rng * .5)), o + Vector3(sin(yaw), 0, cos(yaw)) * v.rng * .5 + Vector3(0, .07, 0))

func _draw() -> void:
	var R := rad("stick")
	var a: float = Settings.v.t_alpha
	draw_texture_rect(UI.tex("ring_t"), Rect2(base - Vector2(R, R) * 1.07, Vector2(R, R) * 2.14), false, Color(1, 1, 1, a * (.95 if stick_on or editing else .55)))
	draw_texture_rect(UI.tex("knob"), Rect2(base + knob * R * .72 - Vector2(R, R) * .72, Vector2(R, R) * 1.44), false, Color(1, 1, 1, a))

# ---- modalità modifica
func _gui_input(e: InputEvent) -> void:
	if not editing:
		return
	if e is InputEventMouseButton:
		edit_n = ""
		if e.pressed:
			for n in DEFAULT:
				if e.position.distance_to(pos_of(n)) < rad(n):
					edit_n = n
	elif e is InputEventMouseMotion and edit_n != "":
		var m := safe()
		var p: Vector2 = e.position.clamp(Vector2(40, 40), size - Vector2(40, 40))
		Settings.v.t_pos[edit_n] = [p.x - m.x, p.y - size.y + m.w] if edit_n == "stick" else [p.x - size.x + m.z, p.y - size.y + m.w]
		place()
