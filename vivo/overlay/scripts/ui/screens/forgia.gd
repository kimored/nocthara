extends Screen
## Forgia nella prima stanza: rivedi le tecniche e, quando ne hai due, scambi i pezzi tra loro.
func _init() -> void:
	modal = true
	width = 1500
func build() -> void:
	var F = args.run.forgia
	for q in [["La Forgia", 44, UI.GOLD, true], ["Forma + Essenza + Comportamento = super skill. I pezzi si trovano nelle stanze e nei sigilli assorbiti.", 24, UI.TXT, false]]:
		var l := UI.label(q[0], q[1], q[2], q[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(l)
	for i in F.T.size():
		body.add_child(_riga(F, i))
	if F.T.size() == 2:
		var h := UI.hbox([], 24)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		for q in [["e", "Scambia le essenze"], ["c", "Scambia i comportamenti"]]:
			var b := UI.button(q[1], func(): F.scambia(q[0]); dirty = true, 420, 26)
			b.disabled = F.T[0][q[0]] == "" and F.T[1][q[0]] == ""
			h.add_child(b)
		body.add_child(h)
	var ok := UI.button("Fatto", close, 380, 30)
	ok.size_flags_horizontal = SIZE_SHRINK_CENTER
	body.add_child(ok)
func _riga(F, i: int) -> Control:
	var v := UI.vbox([UI.label(F.nome(i), 32, F.colore(i).lightened(0.3), true)], 10)
	var h := UI.hbox([], 18)
	for q in ["f", "e", "c"]:
		var id: String = F.T[i][q]
		var P: Dictionary = F.PEZZI[q][1].get(id, {"n": "da trovare", "d": "", "i": "s_lock", "c": "8a8398"})
		var d := UI.label(P.d.substr(0, 1).to_upper() + P.d.substr(1), 19, UI.TXT, false, true)
		d.custom_minimum_size.x = 330
		var t := UI.vbox([UI.label(F.PEZZI[q][0], 18, UI.DIM), UI.label(P.n, 25, Color(P.c).lightened(0.3), true), d], 2)
		h.add_child(UI.grow(UI.hbox([UI.img(P.i, 62), t], 12)))
	v.add_child(h)
	return UI.panel(v, "tip", 20)
func refresh() -> void:
	UI.clear(body)
	build()
