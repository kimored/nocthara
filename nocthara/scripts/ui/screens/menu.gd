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

const V=preload("res://scripts/combat/vie.gd")
func build() -> void:
	var sf := TouchPad.safe()
	var col := UI.vbox([], 14)
	col.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	col.offset_left = 72 + sf.x
	col.offset_right = 750 + sf.x
	col.offset_top = 48 + sf.y
	col.offset_bottom = -48 - sf.w
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(col)

	var id:=str(Profile.d.get("ultima_via","pugnali"))
	var b:=V.build_for(id)
	var d:=LivingDB.discipline(id)
	if Game.menu_ and Game.menu_.has_method("preview_discipline"):
		Game.menu_.call("preview_discipline",id,int(b.aura))
	col.add_child(UI.label("V A E L     /     R I F U G I O",19,Color("cbafff")))
	col.add_child(UI.label("NOCTHARA",78,UI.GOLD,true))
	col.add_child(UI.label("L’ultima lama dell’Ordine Muto",24,UI.TXT))
	col.add_child(UI.sep())
	var info:=UI.vbox([],10)
	info.add_child(UI.label("%s    ·    %s"%[d.name,d.mechanic],23,Color(d.color).lightened(.35),true))
	var icons:=UI.hbox([],10)
	for k in b.slots+[b.finale]:
		if k!="": icons.add_child(UI.img("skills/"+k,60))
		else:
			var vuoto:=UI.label("  +  ",24,UI.DIM)
			vuoto.custom_minimum_size.x=58
			icons.add_child(vuoto)
	icons.add_child(UI.grow(UI.label("   %d frammenti   ·   %d vittorie"%[Profile.d.eclipse_shards,Profile.d.living_wins],19,UI.GOLD,false,true)))
	info.add_child(icons)
	col.add_child(UI.panel(info,"tip",20))
	var saved:Dictionary=Profile.d.get("living_run",{})
	if RunState.is_valid_save(saved):
		col.add_child(V.btn("Riprendi   ·   "+LivingDB.discipline(saved.discipline).name,Game.resume_living,true,"s_arrow",23))
	col.add_child(V.btn("Nuova spedizione    ·    Catacombe",V.parti.bind(id),true,"s_sword",24))
	col.add_child(V.btn("Armi e albero delle tecniche",Game.open.bind("spedizione_setup"),false,"s_star",22))
	col.add_child(UI.hbox([V.btn("Maestrie",Game.open.bind("maestrie_living"),false,"s_star"),V.btn("Grimorio",Game.open.bind("grimorio_living"),false,"s_scroll")]))
	col.add_child(UI.hbox([V.btn("Allenamento",Game.start_armory.bind(id),false,"s_hammer"),V.btn("Impostazioni",Game.open.bind("settings"),false,"s_gear")]))
	if not Settings.mobile and not OS.has_feature("web"):
		col.add_child(UI.button("Esci", func(): Game.quit(), 460, 22, "s_x"))
	focus_first.call_deferred()

func refresh() -> void:
	UI.clear(body)
	build()
