extends Screen
func _init() -> void:
	modal = true
	width = 460
	key = "pause"
func build() -> void:
	body.add_child(UI.button("Riprendi", close))
	body.add_child(UI.button("Impostazioni", func (): Game.open("settings")))
	body.add_child(UI.button("Ricomincia", func (): close(); Game.orda_start()))
	body.add_child(UI.button("Esci", get_tree().quit))
