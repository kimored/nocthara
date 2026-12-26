extends Screen
func _init() -> void:
	modal = true
	width = 760
	key = "pause"
func build() -> void:
	var r = Game.run
	if r and r.get("forgia"):
		for a in r.forgia.posti:
			var p: String = r.forgia.posti[a]
			if p != "":
				body.add_child(UI.label(r.forgia.frase(a, p), 19, r.forgia.colore(p).lightened(0.3), false, true))
		for id in r.sigilli:
			body.add_child(UI.label((r.SIGILLI[id].perde + " " + r.SIGILLI[id].prezzo) if r.sigilli[id] == "spezza" else (r.SIGILLI[id].suo + " " + r.SIGILLI[id].tuo), 19, Color("62c8ff") if r.sigilli[id] == "spezza" else Color("ff7a80"), false, true))
		body.add_child(UI.sep())
	body.add_child(UI.button("Riprendi", close))
	body.add_child(UI.button("Impostazioni", func(): Game.open("settings")))
	body.add_child(UI.button("Nuova discesa", func(): close(); Game.orda_start()))
	body.add_child(UI.button("Esci", get_tree().quit))
