extends Screen
## Forgia: in alto le tre tecniche, sotto i componenti trovati. Si tocca una tecnica, poi un QUANDO e un COSA.
var scelto := 0
func _init() -> void:
	modal = true
	width = 1660
func _ready() -> void:
	var F = args.run.forgia
	for i in F.POSTI:
		if not F.intera(i):
			scelto = i
			break
	if args.get("nuovo", "") != "" and F.posto_di(args.nuovo) >= 0:
		scelto = F.posto_di(args.nuovo)
	super()
func build() -> void:
	var F = args.run.forgia
	var t := UI.label("Forgia delle tecniche", 42, UI.GOLD, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(t)
	var h := UI.hbox([], 16)
	body.add_child(h)
	for i in F.POSTI:
		var q: Dictionary = F.posti[i]
		var b := UI.button("%d.  %s\n%s" % [i + 1, F.INNESCHI[q.t].n if q.t != "" else "scegli QUANDO", F.ESSENZE[q.e].n if q.e != "" else "scegli COSA"], func(): scelto = i; dirty = true, 0, 25)
		b.toggle_mode = true
		b.button_pressed = i == scelto
		b.custom_minimum_size.y = 104
		b.add_theme_color_override("font_color", F.colore(q.e).lightened(0.35) if q.e != "" else UI.DIM)
		if i == scelto:
			b.add_theme_color_override("font_pressed_color", UI.GOLD)
		h.add_child(UI.grow(b))
	var f := UI.label(F.frase(scelto), 26, UI.TXT, false, true)
	f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.custom_minimum_size.y = 44
	body.add_child(f)
	var due := UI.hbox([], 30)
	body.add_child(due)
	due.add_child(UI.grow(_colonna("QUANDO", F.INNESCHI, "t")))
	due.add_child(UI.grow(_colonna("COSA SUCCEDE", F.ESSENZE, "e")))
	var ok := UI.button("Fatto", close, 380, 30)
	ok.size_flags_horizontal = SIZE_SHRINK_CENTER
	body.add_child(ok)
func _colonna(nome: String, D: Dictionary, k: String) -> Control:
	var F = args.run.forgia
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	for id in D:
		var ho: bool = id in F.avute
		var j: int = F.posto_di(id)
		var b := UI.button((D[id].n + ("   (%d)" % (j + 1) if j >= 0 else "")) if ho else "da trovare", func(): F.metti(scelto, id); dirty = true, 0, 23)
		b.disabled = not ho
		b.icon = UI.tex(D[id].i) if ho else UI.tex("s_lock")
		b.expand_icon = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width", 46)
		b.custom_minimum_size.y = 72
		if ho and F.posti[scelto][k] == id:
			b.add_theme_color_override("font_color", UI.GOLD)
		elif id == args.get("nuovo", ""):
			b.add_theme_color_override("font_color", UI.GRN)
		g.add_child(UI.grow(b))
	return UI.vbox([UI.label(nome, 24, UI.GOLD, true), g], 8)
func refresh() -> void:
	UI.clear(body)
	build()
