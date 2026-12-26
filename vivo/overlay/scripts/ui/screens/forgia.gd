extends Screen
## Forgia. Con "nuovo": dove metti il potere appena preso? Senza: si tocca un pulsante e poi il potere da metterci.
var scelto := "attacco"
func _init() -> void:
	modal = true
	width = 1660
func _ready() -> void:
	can_back = args.get("nuovo", "") == ""
	super()
func build() -> void:
	var F = args.run.forgia
	var nuovo: String = args.get("nuovo", "")
	for q in [["Dove metti %s?" % F.POTERI[nuovo].n if nuovo != "" else "La Forgia", 44, UI.GOLD, true],
		["Scegli il pulsante che lo farà partire. Alla Forgia potrai sempre spostarlo." if nuovo != "" else "1. Tocca un pulsante      2. Tocca il potere da metterci", 24, UI.TXT, false]]:
		var l := UI.label(q[0], q[1], q[2], q[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(l)
	var h := UI.hbox([], 20)
	body.add_child(h)
	for a in F.AZIONI:
		h.add_child(UI.grow(_azione(F, a, nuovo)))
	if nuovo != "":
		return
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 10)
	for id in F.POTERI:
		var ho: bool = F.ha(id)
		var d: String = F.dove(id)
		var b := UI.button((F.titolo(id) + ("   su " + F.AZIONI[d].n if d != "" else "   libero")) if ho else "da trovare", func(): F.metti(scelto, id); dirty = true, 0, 23)
		b.disabled = not ho
		b.icon = UI.tex(F.POTERI[id].i if ho else "s_lock")
		b.expand_icon = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width", 46)
		b.custom_minimum_size.y = 72
		if ho:
			b.add_theme_color_override("font_color", UI.GOLD if d == scelto else F.colore(id).lightened(0.35))
		g.add_child(UI.grow(b))
	body.add_child(g)
	var ok := UI.button("Fatto", close, 380, 30)
	ok.size_flags_horizontal = SIZE_SHRINK_CENTER
	body.add_child(ok)
func _azione(F, a: String, nuovo: String) -> Control:
	var ora: String = F.posti[a]
	var v := UI.vbox([], 10)
	v.custom_minimum_size.x = 470
	var testa := UI.hbox([UI.img(F.AZIONI[a].i, 72)], 16)
	testa.add_child(UI.vbox([UI.label(F.AZIONI[a].n, 32, UI.GOLD, true), UI.label(F.titolo(ora) if ora != "" else "vuoto", 24, F.colore(ora).lightened(0.3))], 2))
	if ora != "":
		testa.add_child(UI.img(F.POTERI[ora].i, 60))
	testa.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(testa)
	var id := nuovo if nuovo != "" else ora
	var t := UI.label(F.frase(a, id) if id != "" else F.AZIONI[a].d + ": per ora non succede niente.", 22, UI.TXT, false, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.custom_minimum_size = Vector2(440, 96)
	v.add_child(t)
	var b: Button
	if nuovo != "":
		b = UI.button("Metti qui" if ora == "" else "Sostituisci", func(): F.metti(a, nuovo); close(), 300, 28)
	else:
		b = UI.button("Scelto" if a == scelto else "Cambia", func(): scelto = a; dirty = true, 300, 26)
		if a == scelto:
			b.add_theme_color_override("font_color", UI.GOLD)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(b)
	return UI.panel(v, "tip", 20)
func refresh() -> void:
	UI.clear(body)
	build()
