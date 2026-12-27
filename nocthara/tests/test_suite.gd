extends Node
## Suite di test automatici obbligatori per NOCTHARA — Living RPG (Milestone 1).
## Avvio: godot --headless --path nocthara --fixed-fps 60 -- --test-suite
const Tecniche := preload("res://scripts/actors/living_skills.gd")
const Armi := preload("res://scripts/actors/armi.gd")

var failures: Array[String] = []

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("TEST FAIL: " + msg)

func _ready() -> void:
	_run_all.call_deferred()

func _run_all() -> void:
	print("=== NOCTHARA LIVING RPG TEST SUITE ===")
	Tecniche.registra()

	# ---------------------------------------------------------------- 1. 1000 DUNGEON SEEDS + RAGGIUNGIBILITÀ DOPO OGNI SCELTA SIGILLO
	var t0 := Time.get_ticks_msec()
	var min_rooms := 999
	var max_rooms := 0
	var collapse_ok := 0
	for sd in range(1, 1001):
		var g := DungeonGraph.new()
		g.genera(sd)
		var n := g.rooms.size()
		min_rooms = mini(min_rooms, n)
		max_rooms = maxi(max_rooms, n)
		_assert(n >= 10 and n <= 14, "Seed %d: stanze fuori range 10..14 (%d)" % [sd, n])
		_assert(g.verify_critical_reachability({}, {}), "Seed %d: sigilli o boss non raggiungibili inizialmente" % sd)
		var tipi := {}
		for r in g.rooms:
			tipi[r.tipo] = int(tipi.get(r.tipo, 0)) + 1
		_assert(int(tipi.get("sigillo", 0)) == 3, "Seed %d: attesi 3 sigilli, trovati %d" % [sd, int(tipi.get("sigillo", 0))])
		_assert(int(tipi.get("mercante", 0)) >= 1, "Seed %d: manca mercante" % sd)
		_assert(int(tipi.get("miniboss", 0)) >= 1, "Seed %d: manca miniboss" % sd)
		_assert(int(tipi.get("segreta", 0)) >= 1, "Seed %d: manca stanza segreta" % sd)
		_assert(int(tipi.get("santuario", 0)) >= 1, "Seed %d: manca santuario" % sd)
		# Simula chiusura di TUTTE le scorciatoie + crollo di una stanza foglia valida
		var blk := {}
		for c in range(g.tronchi, g.cors.size()):
			blk[c] = true
		_assert(g.verify_critical_reachability(blk, {}), "Seed %d: sigilli/boss irraggiungibili con scorciatoie chiuse" % sd)
		var col_map := {}
		for r in g.rooms:
			if g.can_collapse(r.id, 0, blk, col_map):
				col_map[r.id] = true
				for c in r.doors:
					blk[c] = true
				_assert(g.verify_critical_reachability(blk, col_map), "Seed %d: crollo stanza %d ha isolato sigilli/boss" % [sd, r.id])
				collapse_ok += 1
				break
	print("1) 1000 seed verificati in %d ms (stanze %d..%d, crolli validati %d)" % [Time.get_ticks_msec() - t0, min_rooms, max_rooms, collapse_ok])

	# ---------------------------------------------------------------- 2. VERIFICA 61 ABILITÀ E ICONE
	var all_normal := []
	var all_ults := []
	for disc_id in ["pugnali", "katana", "falce", "shuriken", "mago"]:
		for sid in LivingDB.discipline_skills(disc_id):
			all_normal.append(sid)
		for uid in LivingDB.discipline_ults(disc_id):
			all_ults.append(uid)
	_assert(all_normal.size() == 46, "Attese 46 abilità normali, trovate %d" % all_normal.size())
	_assert(all_ults.size() == 15, "Attese 15 Ultimate, trovate %d" % all_ults.size())
	for sid in all_normal + all_ults:
		_assert(DB.skills.has(sid), "Skill non registrata in DB.skills: " + sid)
		_assert(ResourceLoader.exists("res://assets/ui/skills/%s.png" % sid), "Icona PNG mancante per skill: " + sid)
	for aid in ["attack", "kat_attack", "fal_attack", "shu_attack", "mag_attack_0", "mag_attack_1", "mag_attack_2"]:
		_assert(ResourceLoader.exists("res://assets/ui/skills/%s.png" % aid), "Icona attacco base mancante: " + aid)
	print("2) 61 abilità (46 normali + 15 Ultimate) e tutte le icone PNG verificate")

	# ---------------------------------------------------------------- 3. TEST LIVE DI LIVINGRUN: 5 DISCIPLINE, 61 SKILL, FORGIA, SINERGIE, RELIQUIE, SIGILLI, SAVE/LOAD
	var run := LivingRun.new()
	Game.run = run
	run.setup({"dungeon": "cata", "diff": 0, "mods": ["thirst"], "seed": 4242, "discipline": "katana", "starter_skill": "kat0", "starter_ult": "kat3"})
	get_tree().root.add_child(run)
	run.build()
	var hud := Hud.new(run)
	Game.hud = hud
	run.ui = hud
	get_tree().root.add_child(hud)
	await run.prepare_pool()
	run.warm()
	await run.prepare_render_warmup()
	run.unwarm()
	run.begin_trial()
	await get_tree().process_frame

	var p: Duellante = run.player
	var prima: Array = Profile.d.load.duplicate()
	_assert(not hud.touch.btn.skill2.visible and not hud.touch.btn.skill3.visible, "Slot iniziali vuoti")
	run._equip_new_skill("kat1")
	run._equip_new_skill("kat2")
	for i in 3:
		var icon: SkillIcon = hud.touch.btn["skill%d" % (i + 1)]
		var sid := "kat%d" % i
		_assert(icon.visible and icon.id == sid and icon.ic.texture != null and icon.ic.texture == UI.tex("skills/" + sid), "Icona touch mancante " + sid)
	Profile.d.load[1] = "kat4"
	hud.refresh()
	_assert(hud.touch.btn.skill2.id == "kat4" and hud.touch.btn.skill2.ic.texture == UI.tex("skills/kat4"), "Sostituzione slot 2")
	Profile.d.load = prima
	hud.refresh()
	_assert(not hud.touch.btn.skill2.visible and hud.touch.btn.skill2.ic.texture == null, "Ripristino slot")
	# Esercita anche il percorso WebGL nel processo headless, senza simulare la GPU.
	var web_prima := Settings.web
	var mobile_prima := Settings.mobile
	Settings.web = true
	Settings.mobile = true
	for tipo in ["skeleton", "archer", "knight", "corrupted", "spider"]:
		var corpo := Rig.make(tipo)
		_assert(not corpo.meshes.is_empty(), "Corpo assente " + tipo)
		for m in corpo.meshes:
			_assert(m.mesh.get_surface_count() > 0 and m.custom_aabb.has_volume(), "Corpo web vuoto " + tipo)
		corpo.free()
	Settings.web = web_prima
	Settings.mobile = mobile_prima
	var riciclo := run.spawn("skeleton", p.global_position)
	_assert(riciclo != null, "Nemico di prova non disponibile")
	if riciclo:
		run.enemies.erase(riciclo)
		riciclo.rig.hide()
		riciclo.rig.param("dissolve", 1.0)
		run.release_enemy(riciclo, true)
		var gruppo: Array = run.riserva["skeleton|"]
		gruppo.erase(riciclo)
		gruppo.push_front(riciclo)
		var riuso := run.spawn("skeleton", p.global_position)
		_assert(riuso == riciclo and riuso.rig.is_visible_in_tree(), "Riuso dello scheletro")
		if riuso:
			run.enemies.erase(riuso)
			run.release_enemy(riuso, true)
	print("2b) Slot touch, corpi Web e riuso nemico verificati")

	# Posiziona alcuni nemici bersaglio vicini al giocatore nella stanza 0 per testare hit/sinergie/reazioni
	var dummies: Array[Enemy] = []
	for k in 4:
		var e := run.spawn("skeleton", p.global_position + Vector3(cos(k * TAU / 4.0) * 3.0, 0, sin(k * TAU / 4.0) * 3.0), "", false)
		if e:
			e.max_hp = 50000.0
			e.hp = 50000.0
			e.room = 0
			dummies.append(e)
	_assert(dummies.size() >= 3, "Impossibile spawnare nemici di prova dal pool")

	# Attiva TUTTE le 61 skill across all 5 disciplines!
	var tested_skills := 0
	for disc_id in ["pugnali", "katana", "falce", "shuriken", "mago"]:
		p.scegli(disc_id, true)
		p.armory_mode = false
		# Combo base 4 colpi
		for step in 4:
			p._attack(Vector3.FORWARD)
			await get_tree().process_frame
		var sks := LivingDB.discipline_skills(disc_id) + LivingDB.discipline_ults(disc_id)
		for sid in sks:
			p.cds.clear()
			p.act = {}
			p.ult_charge = 100.0
			p.focus = 100.0
			p.fury = 100.0
			if disc_id == "mago":
				p.mago_elem = 0 if sid in ["mag0", "mag1", "mag2", "mag3"] else (1 if sid in ["mag4", "mag5", "mag6", "mag10"] else 2)
			var ok: bool = p.skills.use(sid, Vector3.FORWARD)
			_assert(ok, "Skill non attivata: %s (%s)" % [sid, disc_id])
			tested_skills += 1
			for _f in 3:
				await get_tree().process_frame
	_assert(tested_skills == 61, "Attese 61 attivazioni skill, eseguite %d" % tested_skills)
	print("3) Tutte le 61 abilità attivate con successo sulle 5 discipline")

	# ---------------------------------------------------------------- 4. MODIFICATORI FORGIA, SINERGIE, REAZIONI ELEMENTALI E 12 RELIQUIE
	p.scegli("mago", true)
	for sid in ["kat0", "fal8", "shu0", "mag0", "shadowstep"]:
		var comp := LivingDB.compatible_behaviors(sid)
		_assert(comp.size() >= 3, "Nessun comportamento compatibile per " + sid)
	for mid in LivingDB.mutations():
		var md: Dictionary = LivingDB.mutations()[mid]
		p.modifiers.set_mutation(md.skill, mid)
		p.modifiers.on_cast(p, md.skill, Vector3.FORWARD)
	# Test 3 reazioni elementali Mago
	var dummy := dummies[0]
	p.synergies.on_hit(p, "mag0", dummy, "fuoco")
	p.synergies.on_hit(p, "mag4", dummy, "ghiaccio")
	p.synergies.on_hit(p, "mag4", dummy, "ghiaccio")
	p.synergies.on_hit(p, "mag7", dummy, "fulmine")
	p.synergies.on_hit(p, "mag0", dummy, "fuoco")
	p.synergies.on_hit(p, "mag7", dummy, "fulmine")
	_assert(p.synergies.reactions_count >= 1, "Reazioni elementali non attivate")
	# Test Sinergia cross-skill Samurai
	p.synergies.on_hit(p, "kat0", dummy)
	p.synergies.on_hit(p, "kat9", dummy)
	_assert(p.synergies.synergies_count >= 1, "Sinergia cross-skill non attivata")
	# Test tutte le 12 Reliquie
	for rid in LivingDB.relics():
		_assert(p.relics.add_relic(rid, run), "Impossibile aggiungere reliquia: " + rid)
	_assert(p.relics.owned.size() == 12, "Attese 12 reliquie, trovate %d" % p.relics.owned.size())
	_assert(run.secret_unlocked, "Reliquia Occhio dell'Eclissi non ha aperto la Camera Segreta")
	p.perfect_dodge()
	p.relics.on_skill_cast(p, "kat0", Vector3.FORWARD)
	p.relics.on_skill_cast(p, "kat0", Vector3.FORWARD)
	p.relics.on_skill_cast(p, "kat0", Vector3.FORWARD)
	print("4) Forgia (14 mutazioni), Reazioni Elementali (%d), Sinergie (%d) e 12 Reliquie verificate" % [p.synergies.reactions_count, p.synergies.synergies_count])

	# ---------------------------------------------------------------- 5. SIGILLI, ALLERTA, CAMBIO STANZA, SAVE/LOAD, VITTORIA E MORTE
	run.sigillo("lama", "assorbi")
	run.sigillo("ossa", "spezza")
	run.sigillo("corona", "lascia")
	_assert(run.rotti() == 3, "Attesi 3 sigilli decisi")
	_assert(run.allerta >= 55.0, "Allerta attesa >= 55 dopo sigilli, trovata %.1f" % run.allerta)
	# Cambio stanza
	run._enter(2)
	_assert(run.room == 2 and run.state[2].seen, "Cambio stanza 2 non riuscito")
	# Salvataggio e ripristino RunState
	var packed := RunState.pack(run)
	_assert(RunState.is_valid_save(packed), "RunState.pack non valido")
	Profile.d["living_run"] = packed
	Profile.save_game()
	Profile.d["living_run"] = {}
	Profile.load_game()
	_assert(RunState.is_valid_save(Profile.d.get("living_run", {})), "Salvataggio/caricamento su disco fallito")
	_assert(int(Profile.d.living_run.seed) == 4242, "Seed non preservato nel salvataggio")
	_assert(int((Profile.d.living_run.relics as Array).size()) == 12, "Reliquie non preservate nel salvataggio")

	# Test vittoria + progressione permanente + test morte/ripartenza + Armeria
	var before_esh := int(Profile.d.get("eclipse_shards", 0))
	run._finish(true)
	_assert(int(Profile.d.get("eclipse_shards", 0)) > before_esh, "Frammenti permanenti non assegnati a fine spedizione")
	_assert(Profile.d.living_run.is_empty(), "living_run non pulito dopo completamento")
	run.over = false
	var before_death_esh := int(Profile.d.get("eclipse_shards", 0))
	run._finish(false)
	_assert(int(Profile.d.get("eclipse_shards", 0)) > before_death_esh, "Frammenti permanenti non assegnati alla sconfitta")
	print("5) Sigilli, Allerta, cambio stanza, Save/Load, Vittoria, Sconfitta e Progressione Permanente verificati")

	# Test schermate UI Rifugio, anteprima 3D 5 armi, Forgia, Maestrie, Grimorio, Pausa
	var ms: Node3D = load("res://scripts/ui/menu_scene.gd").new()
	Game.menu_ = ms
	get_tree().root.add_child(ms)
	for disc_id in ["pugnali", "katana", "falce", "shuriken", "mago"]:
		ms.call("preview_discipline", disc_id, 1)
		var manichino: Rig = ms.get("rig")
		manichino._process(1.0 / 60.0)
		var postura = manichino.get_meta("lab_pose")
		_assert(postura.stile == disc_id, "Posa errata " + disc_id)
		if disc_id in ["katana", "falce"]:
			_assert(postura.grip_samples > 0 and postura.grip_error < .002, "Presa a due mani " + disc_id)
		for lato in manichino.weapons:
			var attacco: BoneAttachment3D = manichino.weapons[lato].get_parent()
			var osso: String = ("weapon_" if disc_id == "pugnali" else "hand_") + lato
			_assert(attacco.bone_name == osso, "Attacco mano " + disc_id)
	print("Giro del pugnale: ", ms.get("giro"))
	for scr in [["menu", {}], ["spedizione_setup", {}], ["maestrie_living", {}], ["grimorio_living", {}], ["forgia_living", {"run": run}], ["pause", {}]]:
		var sc: Screen = Game.open(scr[0], scr[1])
		_assert(is_instance_valid(sc), "Schermata non aperta: " + scr[0])
		await get_tree().process_frame
		Game.close_all()
	ms.queue_free()
	Game.menu_ = null
	print("6) Anteprima 3D 5 armi nel Rifugio e tutte le schermate UI verificate")

	# ---------------------------------------------------------------- 7. PULIZIA RISORSE & CHIUSURA
	Game.close_all()
	if is_instance_valid(hud):
		hud.queue_free()
	if is_instance_valid(run):
		run.queue_free()
	Game.run = null
	Game.hud = null
	await get_tree().process_frame
	await get_tree().process_frame
	# Test rapido Armeria separata + pulizia
	var arm := ArmoryRun.new()
	Game.run = arm
	arm.setup({"dungeon": "cata", "diff": 0, "mods": [], "seed": 741, "discipline": "falce"})
	get_tree().root.add_child(arm)
	arm.build()
	_assert(arm.player is Duellante and arm.player.armory_mode, "ArmoryRun non ha inizializzato Duellante in armory_mode")
	arm.queue_free()
	Game.run = null
	await get_tree().process_frame
	await get_tree().process_frame
	Armi.clear_cache()
	Mats.clear_cache()
	VFX.clear_cache()
	LivingDB.clear_cache()
	UI.clear_cache()
	Projectile.clear_cache()
	Drop.clear_cache()
	Shade.pool.clear()
	Run.cur = null

	if failures.is_empty():
		print("TEST_SUITE_PASS 0")
		get_tree().quit(0)
	else:
		print("TEST_SUITE_FAIL ", failures.size())
		for f in failures:
			print(" - ", f)
		get_tree().quit(1)
