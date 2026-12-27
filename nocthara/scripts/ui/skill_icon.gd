class_name SkillIcon extends Control
## Riquadro abilità di HUD: icona, recupero circolare, costo, tasto. Quadrato su PC, tondo su touch.
var action := ""
var id := ""
var rnd := false
var ic: TextureRect
var last_cd := 0.0
var flash := 0.0
var down := false
func _init(a: String, s: float, r := false) -> void:
	action = a
	rnd = r
	custom_minimum_size = Vector2(s, s)
	size = custom_minimum_size
	mouse_filter = MOUSE_FILTER_IGNORE
	ic = UI.img("", 0)
	ic.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 5 if not r else int(s * .11))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/skill.gdshader")
	m.set_shader_parameter("round_", 1.0 if r else 0.0)
	ic.material = m
	ic.show_behind_parent = true
	ic.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(ic)
func set_id(i: String) -> void:
	if i != id:
		last_cd = 0.0
		flash = 0.0
		for k in ["cd", "flash", "dim"]:
			(ic.material as ShaderMaterial).set_shader_parameter(k, 0.0)
	id = i
	ic.texture = UI.tex(("items/pot_" + i.substr(4)) if i.begins_with("pot_") else "skills/" + i) if i != "" else null
func _process(dt: float) -> void:
	if not Run.cur or not Run.cur.player:
		return
	var p := Run.cur.player
	var cd := 0.0
	var tot := 1.0
	var dim := 0.0
	if id == "attack":
		if p.has_method("attack_icon_id"):
			var aid: String = p.call("attack_icon_id")
			ic.texture = UI.tex("skills/" + aid)
	elif id == "dodge":
		cd = p.dodge_cd if p.dodge_n == 0 else 0.0
		tot = DB.bal.combat.dash.cd
	elif id.begins_with("pot_"):
		cd = p.cds.get(id, 0.0)
		tot = 6.0
		dim = 1.0 if Profile.d.pot[id.substr(4)] <= 0 else 0.0
	elif id != "":
		cd = p.cds.get(id, 0.0)
		tot = maxf(p.skills.cooldown(id), .1)
		if action == "ult" and not bool(p.get("armory_mode")):
			var ch: float = float(p.get("ult_charge"))
			if ch < 99.5:
				dim = 0.72
				cd = maxf(cd, (100.0 - ch) / 100.0 * tot)
		else:
			dim = 0.0
	if last_cd > 0 and cd <= 0:
		flash = 1.0
	last_cd = cd
	flash = move_toward(flash, 0, dt * 2.5)
	var m := ic.material as ShaderMaterial
	m.set_shader_parameter("cd", clampf(cd / tot, 0, 1))
	m.set_shader_parameter("dim", dim)
	m.set_shader_parameter("flash", flash * .8 + (.25 if down else 0.0))
	scale = scale.lerp(Vector2.ONE * (.92 if down else 1.0), .4)
	pivot_offset = size * .5
	queue_redraw()
func _draw() -> void:
	if rnd:
		draw_texture_rect(UI.tex("ring_big" if action == "ult" else "ring"), Rect2(-size * .06, size * 1.12), false, Color(1, 1, 1, 1) if id != "" else Color(1, 1, 1, .4))
	else:
		draw_texture_rect(UI.tex("hud_slot_h" if action == "ult" else "hud_slot"), Rect2(-size * .07, size * 1.14), false)
	if Run.cur and Run.cur.player is Duellante and last_cd<=0.0 and id!="":
		var e:Enemy=Run.cur.player.target
		if is_instance_valid(e) and not e.dead and ((action=="ult" and e.st.has("rotto")) or (id=="kat0" and e.st.has("sigillo")) or (id=="shu0" and e.st.has("rete")) or (e.st.has("fragile") and LivingDB.skill_element(id) in ["fulmine","fuoco"])):
			draw_arc(size*.5,size.x*.52,0,TAU,48,Color("ffe587"),4,true)
	var f := UI.bold()
	if action == "ult" and Run.cur and Run.cur.player and not bool(Run.cur.player.get("armory_mode")) and float(Run.cur.player.get("ult_charge")) < 99.5:
		var pct := "%d%%" % int(Run.cur.player.get("ult_charge"))
		var z := int(size.x * .30)
		var w := f.get_string_size(pct, 0, -1, z).x
		draw_string_outline(f, Vector2((size.x - w) * .5, size.y * .5 + z * .36), pct, 0, -1, z, 6, Color(0, 0, 0, .9))
		draw_string(f, Vector2((size.x - w) * .5, size.y * .5 + z * .36), pct, 0, -1, z, Color("ffd36a"))
	elif last_cd > 0:
		var s := str(ceili(last_cd)) if last_cd > 1 else "%.1f" % last_cd
		var z := int(size.x * .36)
		var w := f.get_string_size(s, 0, -1, z).x
		draw_string_outline(f, Vector2((size.x - w) * .5, size.y * .5 + z * .36), s, 0, -1, z, 6, Color(0, 0, 0, .9))
		draw_string(f, Vector2((size.x - w) * .5, size.y * .5 + z * .36), s, 0, -1, z, Color.WHITE)
	if id.begins_with("pot_"):
		var s := str(int(Profile.d.pot[id.substr(4)]))
		draw_string_outline(f, Vector2(size.x - 20, size.y - 8), s, 0, -1, 20, 5, Color.BLACK)
		draw_string(f, Vector2(size.x - 20, size.y - 8), s, 0, -1, 20, UI.GOLD)
	if not rnd:
		var k := Hub.label(action)
		var w := f.get_string_size(k, 0, -1, 16).x
		var at := Vector2(size.x * .5 - w * .5, size.y + 41 - (size.y - 74) * .5)
		draw_string_outline(f, at, k, 0, -1, 16, 6, Color(.03, .015, .05, .95))
		draw_string(f, at, k, 0, -1, 16, UI.TXT)
