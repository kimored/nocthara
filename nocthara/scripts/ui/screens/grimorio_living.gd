extends Screen
## Grimorio dell'Ordine Muto: Reliquie scoperte, Mutazioni Leggendarie, Forme di Vhorgast e Frammenti di Storia.
func _init() -> void:
	modal = true
	width = 1480

func build() -> void:
	var g: Dictionary = Profile.d.get("grimorio", {"relics": [], "mutations": [], "boss_forms": [], "lore": ["lore_vael"]})
	body.add_child(UI.label("Grimorio dell'Ordine Muto", 40, UI.GOLD, true))
	var stats_s := "Reliquie: %d/%d  ·  Mutazioni: %d/%d  ·  Forme Vhorgast: %d/3" % [
		(g.get("relics", []) as Array).size(), LivingDB.relics().size(),
		(g.get("mutations", []) as Array).size(), LivingDB.mutations().size(),
		(g.get("boss_forms", []) as Array).size(),
	]
	body.add_child(UI.label(stats_s, 22, Color("d4b8ff")))
	body.add_child(UI.sep())

	body.add_child(UI.label("Frammenti di Memoria (Vael & Ordine Muto)", 25, UI.GOLD, true))
	var lore_seen: Array = g.get("lore", [])
	for lf in LivingDB.lore():
		var unlocked: bool = lf.id in lore_seen
		var box := UI.vbox([
			UI.label(lf.title if unlocked else "???", 21, UI.GOLD if unlocked else UI.DIM, true),
			UI.label(lf.text if unlocked else "Completa spedizioni per sbloccare questo frammento di memoria.", 17, UI.TXT if unlocked else UI.DIM, false, true),
		], 4)
		body.add_child(UI.panel(box, "tip", 12))

	body.add_child(UI.label("Reliquie Scoperte", 23, UI.GOLD, true))
	var r_seen: Array = g.get("relics", [])
	var r_names := []
	for id in LivingDB.relics():
		r_names.append(LivingDB.relics()[id].name if id in r_seen else "???")
	body.add_child(UI.label("  ·  ".join(r_names), 17, UI.TXT, false, true))

	var b_cl := UI.button("Torna al Rifugio", close, 280, 24)
	b_cl.size_flags_horizontal = SIZE_SHRINK_CENTER
	body.add_child(b_cl)

func refresh() -> void:
	UI.clear(body)
	build()
