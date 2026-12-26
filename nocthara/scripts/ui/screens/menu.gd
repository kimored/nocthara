extends Screen
## Rifugio dell'Ordine Muto: menu principale immersivo sopra la scena 3D con il protagonista animato a destra.
func _init() -> void:
	key = ""
	can_back = false

func _frame() -> void:
	var g := TextureRect.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.01, 0.006, 0.02, 0.92))
	gr.set_color(1, Color(0.01, 0.006, 0.02, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill_to = Vector2(1, 0)
	g.texture = gt
	g.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	g.anchor_right = 0.56
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(g)
	body = Control.new()
	body.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	body.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(body)

func build() -> void:
	var sf := TouchPad.safe()
	var col := UI.vbox([], 14)
	col.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	col.offset_left = 72 + sf.x
	col.offset_right = 640 + sf.x
	col.offset_top = 48 + sf.y
	col.offset_bottom = -48 - sf.w
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(col)

	col.add_child(UI.label("NOCTHARA", 80, UI.GOLD, true))
	col.add_child(UI.label("Rifugio dell'Ordine Muto · Living RPG", 22, Color("d4b8ff"), false))
	var runs := int(Profile.d.get("living_runs", 0))
	var wins := int(Profile.d.get("living_wins", 0))
	var esh := int(Profile.d.get("eclipse_shards", 0))
	col.add_child(UI.label("Frammenti d'Eclissi: %d  ·  Spedizioni: %d (%d vinte)" % [esh, runs, wins], 18, UI.DIM, false))
	col.add_child(UI.sep())

	var saved: Dictionary = Profile.d.get("living_run", {})
	if RunState.is_valid_save(saved):
		var d_name: String = LivingDB.discipline(str(saved.discipline)).name
		var b_res := UI.button("Riprendi Spedizione (%s)" % d_name, func(): Game.resume_living(), 460, 26, "s_arrow")
		b_res.modulate = Color("a8ffb8")
		col.add_child(b_res)

	var b_new := UI.button("Inizia Spedizione", func(): Game.open("spedizione_setup"), 460, 28, "s_sword")
	b_new.modulate = Color("f4dcff")
	col.add_child(b_new)
	col.add_child(UI.button("Benedizioni & Maestrie", func(): Game.open("maestrie_living"), 460, 24, "s_star"))
	col.add_child(UI.button("Grimorio", func(): Game.open("grimorio_living"), 460, 24, "s_scroll"))
	col.add_child(UI.button("Armeria (Allenamento)", func(): Game.start_armory("pugnali"), 460, 24, "s_hammer"))
	col.add_child(UI.button("Impostazioni", func(): Game.open("settings"), 460, 24, "s_gear"))
	if not Settings.mobile and not OS.has_feature("web"):
		col.add_child(UI.button("Esci", func(): Game.quit(), 460, 22, "s_x"))
	focus_first.call_deferred()

func refresh() -> void:
	UI.clear(body)
	build()
