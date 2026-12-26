extends Screen
## Riepilogo fine spedizione (Vittoria o Sconfitta) con build, scelte dei Sigilli e ricompense permanenti.
const Tecniche := preload("res://scripts/actors/living_skills.gd")

func _init() -> void:
	modal = true
	can_back = false
	width = 1480

func build() -> void:
	var win: bool = bool(args.get("win", false))
	var run: LivingRun = args.run
	var p: Duellante = run.player
	var title_l := UI.label("VHORGAST SCONFITTO" if win else "CADUTO NELLE CATACOMBE", 52, Color("7fe08a") if win else UI.RED, true)
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(title_l)
	var sub_l := UI.label("Disciplina: %s  ·  Seed: %d  ·  Tempo: %ds" % [LivingDB.discipline(run.disciplina).name, int(run.cfg.seed), int(run.stat.t)], 22, UI.TXT)
	sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(sub_l)

	var cols := UI.hbox([], 20)
	cols.alignment = BoxContainer.ALIGNMENT_CENTER
	# Colonna 1: Statistiche & Ricompense permanenti
	var c1 := UI.vbox([
		UI.label("Esito & Progressione", 26, UI.GOLD, true),
		UI.label("Stanze liberate: %d" % int(run.stat.get("liberate", 0)), 20, UI.TXT),
		UI.label("Nemici sconfitti: %d (Élite: %d)" % [int(run.stat.kills), int(run.stat.elites)], 20, UI.TXT),
		UI.label("Reazioni / Sinergie: %d / %d" % [p.synergies.reactions_count, p.synergies.synergies_count], 20, UI.TXT),
		UI.label("Allerta massima: %d%%" % int(run.stat.get("allerta", 0)), 20, UI.TXT),
		UI.sep(),
		UI.label("+%d Frammenti d'Eclissi permanenti" % int(args.get("perm_shards", 0)), 22, Color("d4a8ff"), true),
		UI.label("+%d XP Maestria %s" % [int(args.get("mastery_xp", 0)), LivingDB.discipline(run.disciplina).name], 21, Color("7fe08a"), true),
	], 8)
	c1.custom_minimum_size = Vector2(450, 0)
	cols.add_child(UI.panel(c1, "tip", 18))

	# Colonna 2: Build & Sigilli
	var c2 := UI.vbox([UI.label("Build & Decisioni", 26, UI.GOLD, true)], 8)
	c2.custom_minimum_size = Vector2(540, 0)
	for sid in Profile.d.load:
		if sid != "":
			c2.add_child(UI.label("• " + p.modifiers.display_title(sid, Tecniche.skill_name(sid)), 19, Color("e6c8ff")))
	c2.add_child(UI.label("• [ULT] " + Tecniche.skill_name(Profile.d.ult), 19, UI.GOLD))
	c2.add_child(UI.label("Reliquie: %d" % p.relics.owned.size(), 19, UI.TXT))
	c2.add_child(UI.label("Sigilli decisi: %d / 3 · Forma Boss: %s" % [run.rotti(), run.Re.FORME[run.forma_re()].n], 19, Color("ffd878")))
	cols.add_child(UI.panel(c2, "tip", 18))
	body.add_child(cols)

	var btns := UI.hbox([], 20)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_child(UI.button("Nuova Spedizione", func():
		close()
		Game.start_living({
			"discipline": run.disciplina,
			"mago_elem": p.mago_elem,
			"starter_skill": LivingDB.discipline(run.disciplina).starters[0],
			"starter_ult": LivingDB.discipline_ults(run.disciplina)[0],
			"seed": randi() % 1000000,
		}), 300, 24, "s_sword"))
	btns.add_child(UI.button("Torna al Rifugio", func(): close(); Game.to_menu(), 300, 24, "s_arrow"))
	body.add_child(btns)
