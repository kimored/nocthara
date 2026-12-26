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
	for i in r.forgia.POSTI:
		if r.forgia.intera(i):
			var n: String = r.forgia.nome(i)
			a.add_child(UI.label("%s   (%d volte)" % [n, int(r.forgia.usi.get(n, 0))], 21, r.forgia.colore(r.forgia.posti[i].e).lightened(0.3)))
	var b := UI.vbox([UI.label("Il Re che hai creato", 28, UI.GOLD, true)], 8)
	for id in r.SIGILLI:
		var k: String = r.sigilli.get(id, "")
		b.add_child(UI.label("%s: %s" % [r.SIGILLI[id].n, {"spezza": "spezzato", "assorbi": "assorbito", "": "mai deciso"}[k]], 21, {"spezza": Color("62c8ff"), "assorbi": Color("ff7a80"), "": UI.DIM}[k]))
	b.add_child(UI.label("Stanze saltate in sua difesa: %d" % (r.boss.guardie if r.boss else r.ignorate()), 21, UI.TXT))
	var c := UI.vbox([UI.label("Il dungeon", 28, UI.GOLD, true)], 8)
	for s in r.storia.slice(-6):
		c.add_child(UI.label(s, 19, UI.TXT, false, true))
	body.add_child(UI.hbox([UI.grow(a), UI.grow(b), UI.grow(c)], 30))
	body.add_child(UI.sep())
	var h := UI.hbox([UI.button("Nuova discesa", Game.orda_start, 380, 30), UI.button("Esci", get_tree().quit, 260, 30)], 24)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(h)
