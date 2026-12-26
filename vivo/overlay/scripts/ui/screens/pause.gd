extends Screen
func _init() -> void:
	modal = true
	width = 760
	key = "pause"
func build() -> void:
	var r = Game.run
	if r and r.get("forgia"):
		for i in r.forgia.T.size():
			body.add_child(UI.label(r.forgia.nome(i), 24, r.forgia.colore(i).lightened(0.3), true))
			body.add_child(UI.label(r.forgia.frase(i), 18, UI.TXT, false, true))
		for id in r.sigilli:
			var S: Dictionary = r.SIGILLI[id]
			body.add_child(UI.label({"spezza": S.perde + " " + S.prezzo, "assorbi": S.suo + " " + S.tuo, "lascia": S.n + " lasciato al Re."}[r.sigilli[id]], 18, {"spezza": Color("62c8ff"), "assorbi": Color("ff7a80"), "lascia": UI.GOLD}[r.sigilli[id]], false, true))
		body.add_child(UI.sep())
	body.add_child(UI.button("Riprendi", close))
	body.add_child(UI.button("Impostazioni", func(): Game.open("settings")))
	body.add_child(UI.button("Nuova discesa", func(): close(); Game.orda_start()))
	body.add_child(UI.button("Esci", get_tree().quit))
