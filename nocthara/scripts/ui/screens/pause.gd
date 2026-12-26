extends Screen
## Menu Pausa durante la spedizione o l'Armeria.
func _init() -> void:
	modal = true
	width = 560

func build() -> void:
	var is_living := Game.run is LivingRun
	body.add_child(UI.label("PAUSA", 44, UI.GOLD, true))
	body.add_child(UI.button("Riprendi", close, 380, 24, "s_arrow"))
	if is_living:
		body.add_child(UI.button("Forgia & Build", func(): close(); (Game.run as LivingRun).apri_forgia(), 380, 22, "s_hammer"))
		body.add_child(UI.button("Mappa Completa", func(): close(); Game.open("map"), 380, 22, "s_map"))
	body.add_child(UI.button("Impostazioni", func(): Game.open("settings"), 380, 22, "s_gear"))
	if is_living:
		body.add_child(UI.button("Salva e Torna al Rifugio", func(): close(); Game.to_menu(), 380, 22, "s_scroll"))
		body.add_child(UI.button("Abbandona Spedizione", func(): close(); Game.abandon(), 380, 20, "s_x"))
	else:
		body.add_child(UI.button("Torna al Rifugio", func(): close(); Game.to_menu(), 380, 22, "s_arrow"))
	for c in body.get_children():
		c.size_flags_horizontal = SIZE_SHRINK_CENTER
