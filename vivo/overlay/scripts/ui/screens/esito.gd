extends Screen
## Fine della discesa: che cosa hai costruito, te stesso e il Re.
func _init() -> void:
	modal = true
	width = 1400
	can_back = false
func build() -> void:
	var r = args.run
	var win: bool = args.win
	var L := [[("Vhorgast è caduto" if win else ("Vhorgast ti ha sconfitto" if r.boss else "Il dungeon ti ha preso")), 54, UI.GOLD if win else UI.RED, true],
		["%d:%02d   ·   stanze visitate: %d su %d   ·   %d nemici" % [int(r.stat.t) / 60, int(r.stat.t) % 60, int(r.stat.get("stanze", 0)) - int(r.boss != null), r.layout.rooms.size() - 2, r.stat.kills], 25, UI.TXT, false]]
	for q in L:
		var l := UI.label(q[0], q[1], q[2], q[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(l)
	body.add_child(UI.sep())
	var a := UI.vbox([UI.label("La tua build", 28, UI.GOLD, true)], 8)
	for i in r.forgia.T.size():
		var t: Dictionary = r.forgia.T[i]
		a.add_child(UI.label(r.forgia.nome(i), 26, r.forgia.colore(i).lightened(0.3), true))
		a.add_child(UI.label("%s, usata %d volte su %d nemici" % [r.forgia.FORME[t.f].n, t.usi, t.colpiti], 19, UI.TXT, false, true))
	a.add_child(UI.label("Reazioni tra essenze: %d" % r.forgia.reazioni, 21, Color("ff9ad8")))
	var b := UI.vbox([UI.label("Il Re che hai creato", 28, UI.GOLD, true)], 8)
	for id in r.SIGILLI:
		var k: String = r.sigilli.get(id, "")
		b.add_child(UI.label("%s: %s" % [r.SIGILLI[id].n, {"spezza": "spezzato", "assorbi": "assorbito", "lascia": "lasciato", "": "mai deciso"}[k]], 21, {"spezza": Color("62c8ff"), "assorbi": Color("ff7a80"), "lascia": UI.GOLD, "": UI.DIM}[k]))
	if r.boss:
		b.add_child(UI.label("Forma: %s" % r.Re.FORME[r.forma_re()].n, 24, Color(r.Re.FORME[r.forma_re()].c).lightened(0.2), true))
	b.add_child(UI.label("Allerta massima: %d%%" % roundi(r.stat.get("allerta", 0)), 21, UI.TXT))
	var c := UI.vbox([UI.label("Il dungeon", 28, UI.GOLD, true)], 8)
	for s in r.storia.slice(-6):
		c.add_child(UI.label(s, 19, UI.TXT, false, true))
	body.add_child(UI.hbox([UI.grow(a), UI.grow(b), UI.grow(c)], 30))
	body.add_child(UI.sep())
	var h := UI.hbox([UI.button("Nuova discesa", Game.orda_start, 380, 30), UI.button("Esci", get_tree().quit, 260, 30)], 24)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(h)
