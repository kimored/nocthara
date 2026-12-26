extends Screen
## Preparazione Spedizione: scelta della Disciplina con anteprima 3D live nel Rifugio,
## elemento iniziale del Mago, abilità iniziale (tra 3) e Ultimate iniziale (tra 3).
const Tecniche := preload("res://scripts/actors/living_skills.gd")
const ORDER := ["pugnali", "katana", "falce", "shuriken", "mago"]

var disc := "pugnali"
var mago_elem := 0
var starter_idx := 0
var ult_idx := 0

func _frame() -> void:
	var g := TextureRect.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.01, 0.006, 0.02, 0.94))
	gr.set_color(1, Color(0.01, 0.006, 0.02, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill_to = Vector2(1, 0)
	g.texture = gt
	g.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	g.anchor_right = 0.68
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(g)
	body = Control.new()
	body.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	body.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(body)

func build() -> void:
	var sf := TouchPad.safe()
	var root_box := UI.vbox([], 12)
	root_box.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	root_box.offset_left = 48 + sf.x
	root_box.offset_right = 920 + sf.x
	root_box.offset_top = 36 + sf.y
	root_box.offset_bottom = -36 - sf.w
	body.add_child(root_box)

	var top := UI.hbox([], 16)
	top.add_child(UI.button("Indietro", close, 160, 20, "s_arrow"))
	top.add_child(UI.label("Prepara la Spedizione · Catacombe Dimenticate", 34, UI.GOLD, true))
	root_box.add_child(top)

	# 1. Disciplina (aggiorna l'anteprima 3D live!)
	var d_row := UI.hbox([], 10)
	for id in ORDER:
		var dd := LivingDB.discipline(id)
		var b := UI.button(dd.name, func():
			disc = id
			starter_idx = 0
			ult_idx = 0
			_sync_preview()
			refresh(), 158, 20)
		b.modulate = Color(dd.color).lightened(0.35) if id == disc else Color(0.7, 0.68, 0.8)
		d_row.add_child(b)
	root_box.add_child(d_row)

	var cur := LivingDB.discipline(disc)
	var info := UI.vbox([
		UI.label("%s (%s)  ·  %s" % [cur.name, cur.weapon, cur.mechanic], 24, Color(cur.color).lightened(0.3), true),
		UI.label(cur.summary + "  " + cur.mechanic_desc, 18, UI.TXT, false, true),
	], 6)
	root_box.add_child(UI.panel(info, "tip", 14))

	if disc == "mago":
		var e_row := UI.hbox([UI.label("Aura / Attacco base:", 19, UI.GOLD)], 10)
		var enames := ["Fuoco", "Ghiaccio", "Fulmine"]
		var ecols := ["ff6218", "48d8ff", "b848ff"]
		for k in 3:
			var eb := UI.button(enames[k], func():
				mago_elem = k
				_sync_preview()
				refresh(), 140, 19)
			eb.modulate = Color(ecols[k]).lightened(0.25) if k == mago_elem else Color(0.7, 0.7, 0.75)
			e_row.add_child(eb)
		root_box.add_child(e_row)

	root_box.add_child(UI.label("Prima Abilità (scegli 1 di 3 — le altre si trovano nel dungeon):", 19, UI.GOLD))
	var s_row := UI.hbox([], 12)
	var starters: Array = cur.starters
	for i in starters.size():
		var sid: String = starters[i]
		var sb := UI.button(Tecniche.skill_name(sid), func(): starter_idx = i; refresh(), 255, 19, "skills/" + sid)
		sb.modulate = Color("f4dcff") if i == starter_idx else Color(0.72, 0.70, 0.80)
		s_row.add_child(sb)
	root_box.add_child(s_row)

	root_box.add_child(UI.label("Ultimate Iniziale (si carica combattendo):", 19, UI.GOLD))
	var u_row := UI.hbox([], 12)
	var ults: Array = cur.ults
	for i in ults.size():
		var uid: String = ults[i]
		var ub := UI.button(Tecniche.skill_name(uid), func(): ult_idx = i; refresh(), 255, 19, "skills/" + uid)
		ub.modulate = Color("ffd878") if i == ult_idx else Color(0.72, 0.70, 0.80)
		u_row.add_child(ub)
	root_box.add_child(u_row)

	var go_row := UI.hbox([], 16)
	var b_go := UI.button("Scendi nelle Catacombe", func():
		Game.start_living({
			"discipline": disc,
			"mago_elem": mago_elem,
			"starter_skill": starters[starter_idx],
			"starter_ult": ults[ult_idx],
			"seed": randi() % 1000000,
		}), 380, 26, "s_sword")
	b_go.modulate = Color("a8ffb8")
	go_row.add_child(b_go)
	go_row.add_child(UI.button("Prova in Armeria", func(): Game.start_armory(disc), 240, 22, "s_hammer"))
	root_box.add_child(go_row)

	_sync_preview()

func _sync_preview() -> void:
	if Game.menu_ and Game.menu_.has_method("preview_discipline"):
		Game.menu_.call("preview_discipline", disc, mago_elem)

func refresh() -> void:
	UI.clear(body)
	build()
