extends Screen
## Forgia delle Tecniche: ispeziona build, sinergie attive e reliquie;
## spendi Frammenti per infondere Essenze, forgiare Comportamenti, potenziare abilità o cambiare elemento del Mago.
const Tecniche := preload("res://scripts/actors/living_skills.gd")

func _init() -> void:
	modal = true
	width = 1520

func build() -> void:
	var run: LivingRun = args.run
	var p: Duellante = run.player
	var hdr := UI.hbox([], 20)
	hdr.add_child(UI.label("Forgia delle Tecniche", 40, UI.GOLD, true))
	hdr.add_child(UI.label("Frammenti: %d  ·  %s" % [run.shards, LivingDB.discipline(run.disciplina).name], 24, Color("ffd878")))
	body.add_child(hdr)

	var lista:=UI.vbox([],10)
	var sc:=UI.scroll(lista)
	sc.custom_minimum_size.y=minf(650,get_viewport_rect().size.y-320)
	body.add_child(sc)
	# Cambio elemento base del Mago in Forgia (gratuito)
	if run.disciplina == "mago":
		var er := UI.hbox([UI.label("Elemento base aura e combo:", 20, UI.TXT)], 10)
		var en := ["Fuoco", "Ghiaccio", "Fulmine"]
		for k in 3:
			var b := UI.button(en[k], func():
				p.mago_elem = k
				Game.hud.refresh()
				run.checkpoint()
				refresh(), 145, 19)
			b.modulate = Color(["ff6218", "48d8ff", "b848ff"][k]).lightened(0.25) if k == p.mago_elem else Color(0.7, 0.7, 0.78)
			er.add_child(b)
		lista.add_child(er)
		lista.add_child(UI.label(Duellante.Vie.sintesi(Profile.d.load),21,UI.GOLD))

	var infusioni:Array=LivingDB.INFUSIONI[run.disciplina].map(func(k): return LivingDB.essences()[k].name)
	lista.add_child(UI.label("Essenze per "+LivingDB.discipline(run.disciplina).name+"   ·   "+", ".join(infusioni),21,UI.GOLD,false,true))
	# Elenco dei 3 slot abilità + Ultimate
	var slots: Array = (Profile.d.load as Array).duplicate()
	slots.append(Profile.d.ult)
	for i in slots.size():
		var sid: String = str(slots[i])
		if sid == "":
			continue
		var is_u: bool = i == 3
		var m := p.modifiers.get_mod(sid)
		var row := UI.hbox([], 14)
		row.add_child(UI.img("skills/" + sid, 60))
		var info := UI.vbox([], 4)
		info.size_flags_horizontal = SIZE_EXPAND_FILL
		var ttl := p.modifiers.display_title(sid, Tecniche.skill_name(sid))
		info.add_child(UI.label(("[ULT] " if is_u else "") + ttl, 22, UI.GOLD if is_u or m.mutation != "" else UI.TXT, true))
		var det := "Livello +%d  ·  Essenza: %s  ·  Comportamento: %s" % [int(m.level), LivingDB.essences()[m.essence].name if m.essence != "" else "nessuna", m.behavior if m.behavior != "" else "nessuno"]
		info.add_child(UI.label(det, 17, UI.DIM))
		row.add_child(info)

		# Pulsante Tempra (+14% danni, -5% CD) - costa 40 Frammenti
		var cost_up := 40 + int(m.level) * 20
		row.add_child(UI.button("Tempra (%d Fr.)" % cost_up, func():
			if run.shards < cost_up:
				Game.note("Servono %d Frammenti" % cost_up, UI.RED)
				return
			run.shards -= cost_up
			p.modifiers.upgrade_level(sid)
			run.checkpoint()
			refresh(), 200, 18))

		# Pulsante Infondi Essenza casuale (55 Fr.) se vuota
		if m.essence == "":
			row.add_child(UI.button("Infondi Essenza (55)", func():
				if run.shards < 55:
					Game.note("Servono 55 Frammenti", UI.RED)
					return
				run.shards -= 55
				var ek: String = LivingDB.INFUSIONI[run.disciplina].pick_random()
				p.modifiers.set_essence(sid, ek)
				run.avviso("%s infusa: %s" % [Tecniche.skill_name(sid), LivingDB.essences()[ek].name])
				run.checkpoint()
				refresh(), 220, 18))
		elif m.behavior == "":
			row.add_child(UI.button("Forgia Comp. (65)", func():
				if run.shards < 65:
					Game.note("Servono 65 Frammenti", UI.RED)
					return
				run.shards -= 65
				var bk_list := LivingDB.compatible_behaviors(sid)
				var bk: String = bk_list[randi() % bk_list.size()]
				p.modifiers.set_behavior(sid, bk)
				run.avviso("%s forgiata: %s" % [Tecniche.skill_name(sid), LivingDB.behaviors()[bk].name])
				run.checkpoint()
				refresh(), 220, 18))

		lista.add_child(UI.panel(row, "tip", 12))

	# Sinergie attive e Reliquie
	var syns := p.synergies.active_synergies(Profile.d.load.filter(func(x): return x != ""))
	var syn_txt := "Sinergie attive: " + ("nessuna (combina coppie complementari!)" if syns.is_empty() else ", ".join(syns.map(func(s): return s.name)))
	lista.add_child(UI.label(syn_txt, 19, Color("a8ffb8") if syns.size() > 0 else UI.DIM, false, true))
	var rel_names := p.relics.owned.map(func(id): return LivingDB.relics()[id].name)
	lista.add_child(UI.label("Reliquie (%d): %s" % [rel_names.size(), ", ".join(rel_names) if rel_names.size() > 0 else "nessuna"], 18, UI.TXT, false, true))

	var b_ok := UI.button("Chiudi Forgia", close, 280, 24)
	b_ok.size_flags_horizontal = SIZE_SHRINK_CENTER
	body.add_child(b_ok)

func refresh() -> void:
	UI.clear(body)
	build()
