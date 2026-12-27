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
	_assert(not run.breaks.any(func(w): return w.secret),"Muro doppio nella segreta")
	for c in run.layout.cors:
		if c.secret:
			_assert(run.porte[Vector2i(c.id,c.b)].shut and run.porte[Vector2i(c.id,c.a)].shut,"Grate segreta chiuse")
	for id in LivingDB.disciplines():
		for k in LivingDB.discipline_skills(id)+LivingDB.discipline_ults(id):
			_assert(not LivingDB.compatible_behaviors(k).is_empty(),"Comportamenti "+k)
			for mut in LivingDB.mutations_for_skill(k):
				var md:Dictionary=LivingDB.mutations()[mut]
				_assert(md.essence in LivingDB.INFUSIONI[id],"Essenza "+mut)
		if id!="pugnali":
			_assert("ombra" not in LivingDB.INFUSIONI[id] and "specchio_ordine" not in LivingDB.reliquie_per(id),"Ombra esclusiva")
	var vecchio:=SkillModifierSystem.new()
	vecchio.deserialize({"fal0":{"essence":"ombra","level":2,"mutation":"","behavior":"duplicazione"}})
	_assert(vecchio.mods.fal0.essence=="sangue" and vecchio.mods.fal0.level==2,"Conversione vecchie infusioni")
	var guida:=Game.open("pause",{"guida":true})
	await get_tree().process_frame
	_assert(get_tree().paused and guida.body.get_child_count()>=8,"Guida introduttiva")
	Game.close_all()
	var ardente:=run.spawn("knight",run.player.global_position,"blazing")
	_assert(ardente!=null,"Cavaliere Ardente in riserva")
	if ardente:
		ardente.rig.param("dissolve",1.0)
		ardente.rig._model.hide()
		for mesh in ardente.rig.meshes: mesh.hide()
		run.enemies.erase(ardente)
		run.release_enemy(ardente,true)
		var gruppo_ardente:Array=run.riserva["knight|blazing"]
		gruppo_ardente.erase(ardente)
		gruppo_ardente.push_front(ardente)
		var vivo:=run.spawn("knight",run.player.global_position,"blazing")
		_assert(vivo==ardente and vivo.rig.meshes.size()>0,"Riuso Cavaliere Ardente")
		# La lista contiene anche gli accessori, che usano i limiti nativi.
		var corpi:=0
		for mesh in vivo.rig.meshes:
			_assert(mesh.is_visible_in_tree() and mesh.mesh.get_surface_count()>0,"Mesh Cavaliere invisibile "+mesh.name)
			if mesh in vivo.rig.weapons.values():
				_assert(mesh.mesh.get_aabb().has_volume(),"Volume arma "+mesh.name)
				continue
			corpi+=1
			_assert(mesh.custom_aabb.has_volume(),"Volume corpo "+mesh.name)
		_assert(corpi>0,"Cavaliere senza corpo")
		print("CAVALIERE · mesh corpo ",corpi," · accessori ",vivo.rig.weapons.size())
		run.enemies.erase(vivo)
		run.release_enemy(vivo,true)
	var portafoglio:=run.shards
	run.shards=150
	run.allerta=56
	_assert(run.offri_silenzio() and not run.offri_silenzio() and run.shards==75 and run.allerta==41,"Offerta singola")
	_assert("silenzio" in RunState.pack(run).shop_bought,"Offerta serializzata")
	run.shards=portafoglio
	run.shop_bought.clear()
	run.allerta=0
	print("VAEL 9 OK · guida, infusioni, prezzi, offerta singola")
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
		riciclo.add_status("ira",3.0,{"v":0.15})
		riciclo.add_status("gelo",4.0,{"v":0.4})
		riciclo.rig.hide()
		riciclo.rig.param("dissolve", 1.0)
		run.release_enemy(riciclo, true)
		var gruppo: Array = run.riserva["skeleton|"]
		gruppo.erase(riciclo)
		gruppo.push_front(riciclo)
		var riuso := run.spawn("skeleton", p.global_position)
		_assert(riuso == riciclo and riuso.rig.is_visible_in_tree(), "Riuso dello scheletro")
		if riuso:
			_assert(riuso.st.is_empty(), "Stati sul nemico riciclato")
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

	# Prova indipendente: il quarto colpo sposta i bersagli delle altre skill.
	if "--test-stati" in OS.get_cmdline_user_args():
		await _vie(p,dummies)
		await _prova_stati(p,dummies[0])
		await _pulisci(hud,run)
		return
	if "--test-fulmini" in OS.get_cmdline_user_args():
		_prova_effetti(run,p)
		await _pulisci(hud,run)
		return

	# Attiva TUTTE le 61 skill across all 5 disciplines!
	var tested_skills := 0
	for disc_id in ["pugnali", "katana", "falce", "shuriken", "mago"]:
		p.scegli(disc_id, true)
		p.armory_mode = false
		# Combo base 4 colpi
		for step in 4:
			# Le abilità della disciplina precedente possono aver spostato i bersagli.
			if disc_id in ["katana","falce"]:
				p.aim = Vector3.FORWARD
				for j in dummies.size():
					dummies[j].global_position = p.global_position + Vector3.FORWARD.rotated(Vector3.UP,j*TAU/4.0)*2.5
			p._attack(Vector3.FORWARD)
			if disc_id in ["katana","falce","shuriken","mago"]:
				_assert(not p.act.has("jump_h"), "Salto in combo " + disc_id)
				var pose = p.rig.get_meta("lab_pose")
				var inizio:float = p.act.t
				p.velocity = Vector3.ZERO
				var suolo := 0.0
				# Il test da fermo riparte da un appoggio neutro.
				pose.impronte.clear()
				pose.sollevato = ""
				if disc_id in ["katana","falce"] and step == 3:
					_assert(not p.act.has("vel"),"Affondo superfluo con bersaglio vicino")
				for campione in 33:
					p.act.t = float(p.act.dur)*campione/32.0
					pose.aggiorna(float(p.act.dur)/32.0)
					for side in ["l","r"]:
						var piede := p.rig.sk.get_bone_global_pose(pose.feet["foot_"+side])
						suolo = maxf(suolo,absf(piede.origin.y-.09+p.rig.position.y))
					_assert(p.rig.sk.get_bone_global_pose(pose.bones.hand_r).is_finite(),"Polso non valido "+disc_id)
				p.act.t = inizio
				_assert(suolo < .015, "Piedi " + disc_id + " colpo " + str(step+1) + " scarto " + str(suolo))
				if disc_id=="falce": _assert(pose.grip_error < .002,"Mano fuori presa in combo falce")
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
	for c in run.layout.cors:
		if c.secret:
			for id in [c.a,c.b]:
				var gate:Gate=run.porte[Vector2i(c.id,id)]
				_assert(not gate.shut and gate.body.collision_layer==0,"Grata segreta aperta")
			var start:Vector3=run.layout.soglia(c.id,c.a,.5)
			var end:Vector3=run.layout.soglia(c.id,c.b,.5)
			for i in 12:
				_assert(not run.layout.solid(start.lerp(end,i/11.0)),"Collisione nel passaggio segreto")
			print("CAMERA OK · percorso attraversabile")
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
	var scala_iniziale := get_viewport().scaling_3d_scale
	var ms: Node3D = load("res://scripts/ui/menu_scene.gd").new()
	Game.menu_ = ms
	get_tree().root.add_child(ms)
	for disc_id in ["pugnali", "katana", "falce", "shuriken", "mago"]:
		ms.call("preview_discipline", disc_id, 1)
		var manichino: Rig = ms.get("rig")
		manichino._process(1.0 / 60.0)
		var postura = manichino.get_meta("lab_pose")
		var viso := manichino.sk.find_child("m_head",true,false) as MeshInstance3D
		_assert(viso!=null and viso.mesh.surface_get_arrays(0)[0].size() > 15000, "Volto non completo")
		if disc_id in ["katana","mago"]:
			for frame in 470:
				manichino._process(1.0/60)
				for lato in ["l","r"]:
					if disc_id=="katana":
						_assert(_polso(manichino.sk,postura,lato)<30.0,"Polso in guardia "+lato)
					else:
						var palmo := manichino.sk.get_bone_global_pose(postura.bones["hand_"+lato])
						var centro:Vector3=palmo*manichino.weapons[lato].position
						_assert(centro.y>palmo.origin.y+.075 and absf(centro.x)>.47,"Magia sul polso "+lato)
		if disc_id == "mago":
			_assert(manichino.weapons.r.mesh.surface_get_arrays(0)[0].size()==6,"Superfici aura duplicate")
		if disc_id == "katana":
			_assert(postura.grip_samples > 0 and postura.grip_error < .002,"Presa katana a riposo")
		_assert(postura.stile == disc_id, "Posa errata " + disc_id)
		if disc_id in ["katana", "falce"]:
			var blade: MeshInstance3D = manichino.weapons.r
			var right := manichino.sk.get_bone_global_pose(postura.bones.hand_r)
			var palm: Vector3 = right * postura.palmi.r.at
			var hold: Transform3D = right * blade.transform
			_assert((palm - hold.origin).cross(hold.basis.y).length() < .002, "Mano destra fuori asse " + disc_id)
			if disc_id == "katana":
				var punta := hold * Vector3(.098,.98,0)
				var libera := manichino.sk.get_bone_global_pose(postura.bones.hand_l).origin
				_assert(hold.origin.x<-.23 and punta.x>.28 and punta.y<hold.origin.y-.27 and punta.y>.23,"Guardia diagonale bassa")
				_assert(libera.x>.22 and libera.distance_to(hold.origin)>.54,"Mano sinistra libera")
			if disc_id == "falce":
				_assert(blade.mesh.get_aabb().size.y < 1.60, "Falce sproporzionata")
				_assert(absf((hold * Vector3(0,-.55,0)).y) < .015, "Pomolo sollevato")
		if disc_id != "pugnali":
			var modello := Duellante.new()
			var ciclo := Duellante.Pose.new(manichino, modello, disc_id)
			if disc_id=="katana": _prova_guardia(manichino,modello,ciclo)
			if disc_id in ["katana","falce"]:
				_prova_piedi(manichino,modello,ciclo,disc_id)
			var scatto := 0.0
			for i in 145:
				modello.velocity = Vector3.BACK * (6.6 if i > 5 and i < 125 else 0.0)
				var prima_rot := manichino.sk.get_bone_global_pose(ciclo.bones.uarm_r).basis.get_rotation_quaternion()
				ciclo.aggiorna(1.0/60)
				var dopo_rot := manichino.sk.get_bone_global_pose(ciclo.bones.uarm_r).basis.get_rotation_quaternion()
				if i>0: scatto=maxf(scatto,prima_rot.angle_to(dopo_rot))
			_assert(scatto < 1.0, "Rotazione discontinua in corsa " + disc_id)
			if disc_id in ["katana","falce"]:
				_assert(ciclo.grip_samples > 140 and ciclo.grip_error < .002, "Presa in corsa " + disc_id)
			modello.free()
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
	await get_tree().process_frame
	_assert(is_equal_approx(scala_iniziale,get_viewport().scaling_3d_scale),"Risoluzione non ripristinata")
	print("6) Anteprima 3D 5 armi nel Rifugio e tutte le schermate UI verificate")

	await _pulisci(hud,run)

func _pulisci(hud:Hud,run:LivingRun) -> void:
	# ---------------------------------------------------------------- 7. PULIZIA RISORSE & CHIUSURA
	# Le 14 mutazioni e le reliquie partono insieme nella prova sintetica.
	# Esaurisci anche gli eventi ritardati prima di distruggere il giocatore.
	Game.close_all()
	run.over = true
	run.process_mode = Node.PROCESS_MODE_DISABLED
	VFX.time_reset()
	await get_tree().create_timer(1.0).timeout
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

func _polso(sk:Skeleton3D,pose,lato:String) -> float:
	var mano := sk.get_bone_global_pose(pose.bones["hand_"+lato]).origin
	var gomito := sk.get_bone_global_pose(pose.bones["farm_"+lato]).origin
	var dita := Vector3.ZERO
	for j in [3,6,9,12]:
		dita += sk.get_bone_global_pose(pose.dita[lato][j][0]).origin*.25
	return rad_to_deg((mano-gomito).angle_to(dita-mano))

func _prova_piedi(rig:Rig,pl:Duellante,pose,disc:String) -> void:
	var origine := rig.transform
	var errore := 0.0
	var piega := 0.0
	var appoggi := 0
	for fps in [30,60,120]:
		var dt := 1.0/float(fps)
		pose.impronte.clear()
		pose.sollevato=""
		for i in range(fps*4):
			var t:=float(i)*dt
			var azione:=int(t/.4)
			pl.act={"lab":azione%4,"lab_serial":azione,"dur":.4,"hit":.19,"t":fmod(t,.4)}
			pl.act["base_"+disc]=true
			pl.velocity = Vector3.BACK*2.7 if t<1.6 else Vector3.RIGHT*2.1 if t<3.2 else Vector3.ZERO
			rig.position+=pl.velocity*dt
			rig.rotation.y=sin(t*3.)*.52
			pose.aggiorna(dt)
			for lato in ["l","r"]:
				piega=maxf(piega,_polso(rig.sk,pose,lato))
				if pose.sollevato==lato: continue
				var piede := rig.global_transform*rig.sk.get_bone_global_pose(pose.feet["foot_"+lato]).origin
				errore=maxf(errore,piede.distance_to(pose.impronte[lato].origin))
				appoggi+=1
	rig.transform=origine
	pl.act={}
	pl.velocity=Vector3.ZERO
	pose.impronte.clear()
	pose.sollevato=""
	_assert(appoggi>=840 and errore<.002,"Scivolamento "+disc)
	_assert(piega<36.0,"Polso in combo "+disc)
	print("Appoggi ",disc," ",appoggi,". Errore massimo ",errore*1000," mm. Polso max ",piega)

func _prova_effetti(run:LivingRun,p:Duellante) -> void:
	var katana := Armi.mesh("katana")
	var luminous := 0
	for i in katana.get_surface_count():
		var mat := katana.surface_get_material(i) as StandardMaterial3D
		_assert(mat != null,"Alone sovrapposto alla katana")
		if not mat or not mat.emission_enabled: continue
		luminous+=1
		var vert: PackedVector3Array = katana.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		var bands := {}
		for v in vert:
			_assert(v.y >= .099 and absf(v.z)<.003,"Neon fuori dal filo")
			var span:Vector2 = bands.get(v.y,Vector2(v.x,v.x))
			bands[v.y]=Vector2(minf(span.x,v.x),maxf(span.y,v.x))
		for span in bands.values():
			_assert(span.y-span.x < .007,"Filo troppo largo")
	_assert(luminous==1,"Attesa una sola superficie viola")
	var pool := run.vfx_pool
	_assert(pool.bolt_shapes.size()==8,"Profili elettrici assenti")
	for shape in pool.bolt_shapes:
		var vert:PackedVector3Array=shape.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		_assert(vert.size()==(16+3*4)*6,"Ramificazioni assenti")
		var bends:=0
		for i in range(1,16):
			if absf(vert[i*6].x-vert[(i-1)*6].x)>.12: bends+=1
		_assert(bends>=3,"Fulmine rettilineo")
		_assert(((vert[0]+vert[5])*.5).length()<.001,"Inizio scarica spostato")
		_assert(((vert[91]+vert[92])*.5).distance_to(Vector3.BACK)<.001,"Fine scarica spostata")
	p.scegli("mago",true)
	p.mago_elem=2
	var counts: Array[int]=[]
	for i in 4:
		var first:=pool.bolt_i
		p._attack(Vector3.FORWARD)
		p._run_action(.55)
		var total := posmod(pool.bolt_i-first,pool.bolt.size())
		counts.append(total)
		_assert(total>=1 if i<3 else total>=2,"Scariche combo "+str(i+1))
		var sample := pool.bolt[first]
		var initial := sample.mesh
		pool._process(.080)
		_assert(sample.visible and sample.mesh != initial,"Scarica senza variazione")
		pool._process(.25)
		_assert(not sample.visible,"Scarica rimasta accesa")
	pool.scarica(Vector3.UP*11.0,Vector3.ZERO)
	var sky:=pool.bolt[posmod(pool.bolt_i-1,pool.bolt.size())]
	_assert(sky.global_transform.is_finite() and (sky.global_transform*Vector3.BACK).length()<.001,"Scarica dal cielo")
	pool.clear_all()
	p.mago_elem=0
	print("Filo katana e fulmini, combo: ",counts)

# Prova la presa sul modello del rifugio e due combo senza pause alla
# prima finestra di cancellazione. Controlla la lama anche fra colpo 4 e 1.
func _prova_guardia(rig: Rig,pl: Duellante,pose) -> void:
	var sk:=rig.sk
	var w:MeshInstance3D=rig.weapons.r
	var tip:=Vector3(.098,.98,0)
	var dt:=1./60.
	pl.act={}
	for _frame in 24: pose.aggiorna(dt)
	var initial:Transform3D=sk.get_bone_global_pose(pose.bones.hand_r)*w.transform
	var last:=initial.basis.y
	var max_turn:=.0
	var min_y:=INF
	for n in 8:
		var g:=n%4
		var dur:float=[.31,.30,.37,.48][g]
		var hit:float=dur*[.36,.38,.45,.56][g]
		pl.act={"base_katana":true,"lab":g,"lab_serial":100+n,"t":.0,"hit":hit,"dur":dur}
		var attraversa:=false
		for i in range(ceili(dur*.78/dt)):
			pl.act.t=i*dt
			pose.aggiorna(dt)
			var now:=sk.get_bone_global_pose(pose.bones.hand_r)*w.transform
			_assert(now.is_finite(),"Katana non valida")
			max_turn=maxf(max_turn,rad_to_deg(last.angle_to(now.basis.y)))
			min_y=minf(min_y,(now*tip).y)
			last=now.basis.y
			if absf(pl.act.t-hit)<dt and last.z>.80: attraversa=true
		_assert(attraversa,"Katana fuori bersaglio "+str(n))
	_assert(max_turn<60.,"Inversione improvvisa della katana "+str(max_turn))
	_assert(min_y>.01,"Katana nel terreno "+str(min_y))
	pl.act={}
	for _frame in 25: pose.aggiorna(dt)
	var fine:=sk.get_bone_global_pose(pose.bones.hand_r)*w.transform
	_assert(fine.basis.y.x>.73 and fine.basis.y.y<-.31,"Rientro guardia bassa")
	print("Samurai, 8 fendenti. Rotazione max per fotogramma a 60 Hz ",max_turn," gradi, punta minima ",min_y," m")

func _prova_stati(p: Duellante, e: Enemy) -> void:
	var profili := 0
	for k in Actor.Stati.ARMI:
		var elemento := ["fuoco","ghiaccio","fulmine"].find(k)
		p.scegli("mago" if elemento >= 0 else k,true)
		p.mago_elem = maxi(0,elemento)
		var r := p.profilo_arma()
		p.st.clear()
		e.st.clear()
		p.prova_arma(e,0.99)
		p.prova_arma(e,0.0)
		_assert(p.cd_arma==0 and not p.buffs.has(r.bonus),"Tentativo ripetuto nella raffica "+k)
		p._tick(0.26)
		p.prova_arma(e,0.0)
		_assert(p.buffs.has(r.bonus) and e.st.has(r.malus) and p.cd_arma==r.cd,"Attivazione "+k)
		if k=="pugnali":
			_assert(is_equal_approx(p.speed_mult(),1.18),"Velocità pugnali")
		if k in ["ghiaccio","shuriken"]:
			_assert(is_equal_approx(e.speed_mult(),1.0-r.m),"Rallentamento "+k)
			e.add_status("slow",0.5,{"v":0.45})
			_assert(is_equal_approx(e.speed_mult(),0.55),"Rallentamenti cumulati")
		if k=="shuriken":
			p.cds["shu0"] = 6.0
		var hp0 := e.hp
		for i in 10:
			e._tick_status(0.1)
			p._tick(0.1)
		if k=="shuriken":
			_assert(p.cds.shu0 <= 4.651,"Ricarica accelerata")
		if k in ["pugnali","fuoco"]:
			_assert(e.hp < hp0,"Danni periodici "+k)
		p.prova_arma(e,0.0)
		_assert(is_equal_approx(p.cd_arma,r.cd-1.0),"Ricarica riavviata prematuramente "+k)
		for i in 31:
			e._tick_status(0.1)
			p._tick(0.1)
		_assert(not p.buffs.has(r.bonus) and not e.st.has(r.malus),"Scadenza "+k)
		for i in 50:
			p._tick(0.1)
		_assert(p.cd_arma==0,"Recupero "+k)
		profili += 1
	_assert(profili==7,"Numero profili")
	# Integrazione sui colpi effettivi. I colpi schivati non attivano malus.
	p.control = true
	p.inv = 1.0
	p.dodge_t = 3.0
	var colpo := e.fx_of({})
	colpo.sure = true
	_assert(not p.take(2.0,e.global_position,colpo) and p.cd_malus==0,"Malus durante invulnerabilità")
	p.inv = 0.0
	var hp_inizio := p.hp
	p.take(2.0,e.global_position,{"sure":true})
	var perso := hp_inizio-p.hp
	p.buff("egida",4.0,{"v":0.2})
	hp_inizio = p.hp
	p.take(2.0,e.global_position,{"sure":true})
	_assert(perso>0 and is_equal_approx(hp_inizio-p.hp,perso*0.8),"Egida sui colpi nemici")
	p.scegli("katana",true)
	p.deal(e,1.0,{"src":"kat1"})
	_assert(p.finestra_arma==0.0,"La skill attiva la passiva")
	p.deal(e,1.0,{"src":"atk"})
	_assert(p.finestra_arma>0,"Il colpo base non attiva il tentativo")
	e.st.clear()
	p.scegli("katana",true)
	p.prova_arma(e,0.0)
	var base := {"src":"atk","type":"shadow","crit":false,"kb":0,"back":true,"lv":1,"dir":Vector3.ZERO}
	e.hp = 0.5*e.max_hp+2
	var n := e.hurt(10,base)
	_assert(e.st.has("ira"),"Ira a metà vita")
	e.st.erase("breccia")
	_assert(is_equal_approx(n,e.hurt(10,base)*1.15),"Breccia")
	e.add_status("poison",4,{"dps":2})
	_assert(e.st.poison.stacks==1,"Prima carica di veleno")
	p.prova_debolezza(0.0)
	var m := p.dmg_mult()
	p._tick(0.5)
	p.prova_debolezza(0.0)
	_assert(p.cd_malus==7.5,"Ricarica condivisa")
	p.st.erase("debilita")
	_assert(is_equal_approx(m,p.dmg_mult()*0.85),"Debolezza")
	p.cd_malus = 0
	p.prova_debolezza(0.0)
	e.stun(1.0)
	e.shield = 10
	_assert(Actor.Stati.elenco(e).size()>=4,"Stati mancanti sul nemico")
	for k in Actor.Stati.INFO:
		for bene in [true,false]:
			var ico := Actor.Stati.icona(k,bene)
			_assert(ico!=null and ico.get_width()==96,"Glifo "+k)
	_assert(Actor.Stati.ICONE.cache.size()==36,"Numero varianti icone")
	var pausa: Screen = Game.open("pause")
	var t0 := p.cd_arma
	var t1: float = e.st.ira.t
	for i in [0,1,2,3,4,0,-1]:
		pausa.call("mostra",i)
		for j in 4:
			await get_tree().process_frame
		_assert(get_tree().paused and p.cd_arma==t0 and e.st.ira.t==t1,"Timer in pausa")
		_assert(pausa.body.get_child_count()>=3,"Pannello vuoto")
		var rect := pausa.body.get_global_rect()
		_assert(pausa.get_viewport_rect().encloses(rect),"Dimensioni pausa "+str(rect))
		print("Scheda ",i," ",rect)
	Game.back()
	_assert(not get_tree().paused,"Ripresa")
	print("Stati verificati. 7 profili, 36 icone, 3 schede, pool, scadenze e ricariche.")

func _vie(p:Duellante,mobs:Array) -> void:
	var v=Duellante.Vie
	var prev:=Profile.d.duplicate(true)
	var e:Enemy=mobs[0]
	var count:=0
	for id in LivingDB.disciplines():
		p.scegli(id,true)
		p.via.schiva(p)
		_assert(p.buffs.has(v.DODGE[id][0]),"Schivata "+id)
		var b:Dictionary=v.build_for(id)
		for j in 3:
			var ramo:Array=v.rami(id)[j]
			_assert(ramo[0] in LivingDB.discipline(id).starters,"Radice gratuita")
			for k in v.percorso(id,j):
				_assert(v.prezzo(id,b,k)>=0,"Percorso "+k)
				b.acquisti.append(k)
			for k in ramo:
				_assert(v.prezzo(id,b,k)>=0,"Nodo bloccato "+k)
				_assert(v.SK.has(k) and v.descr(k).length()>10,"Voce assente "+k)
				b.acquisti.append(k)
				count+=1
	_assert(count==61,"Tecniche albero")
	_assert(v.bonus("fuoco",["mag0","mag1","mag2"])==.2 and v.bonus("fuoco",["mag0","mag4","mag7"])==0,"Specializzazione")
	p.scegli("mago",true)
	p.mago_elem=0
	e.st.clear()
	e.set_meta("liv_elem","")
	e.untargetable=false
	p.deal(e,.2,{"src":"atk","back":true})
	p.deal(e,.2,{"src":"mag4","back":true})
	_assert(p.synergies.reactions_count==1 and e.st.has("slow"),"Vapore con attacco base")
	e.st.clear()
	e.elite="swift"
	e.sbilancia(101)
	_assert(e.st.has("rotto") and not p.via.manca(p,e,"atk",false,0),"Guardia e precisione")
	e.st.clear()
	e.nuova_guardia()
	_assert(p.via.manca(p,e,"atk",false,0) and p.via.manca(p,e,"atk",false,0) and not p.via.manca(p,e,"atk",false,0),"Serie di MISS")
	_assert(not p.via.manca(p,e,"mag11",false,0) and not p.via.manca(p,e,"atk",true,0),"Finale e spalle")
	e.elite=""
	p.scegli("shuriken",true)
	for a in mobs: a.untargetable=a!=e
	e.global_position=p.global_position+Vector3.FORWARD
	e.st.clear()
	e.add_status("rotto",3)
	p.act={}
	p.control=true
	p.aim=Vector3.FORWARD
	var old_hp:=e.hp
	_assert(p.skills.use("shu1",Vector3.FORWARD),"Lancio shinobi")
	for i in 45:
		if p.act.size(): p._run_action(1.0/60)
		p.skills.tick(1.0/60)
	_assert(e.hp<old_hp-1.6*p.s.atk,"Danno sul bersaglio singolo")
	for a in mobs: a.untargetable=false
	e.st.clear()
	Profile.d.vie={}
	Profile.d.eclipse_shards=1000
	var sc:=Game.open("spedizione_setup")
	sc.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for id in LivingDB.disciplines():
		sc.size=Vector2(1920,1080)
		sc.call("cambia",id)
		await get_tree().process_frame
		await get_tree().process_frame
		var board:Control=sc.find_child("Albero",true,false)
		_assert(board!=null and board.get_child_count()==(16 if id=="pugnali" else 15),"Numero nodi "+id)
		print("Albero ",id," ",board.get_global_rect())
		_assert(board.size.x>=920 and board.size.y>=740,"Spazio albero "+id)
		for a in board.get_children():
			_assert(board.get_global_rect().encloses(a.get_global_rect()),"Nodo fuori bordo "+a.name)
			for other in board.get_children():
				if a!=other: _assert(not a.get_rect().intersects(other.get_rect()),"Nodi sovrapposti "+a.name)
	sc.call("cambia","mago")
	_assert(v.prezzo("mago",sc.get("b"),"mag2")==-1,"Salto di livello")
	p.scegli("mago",true)
	var cd_base:float=p.skills.cooldown("mag1")
	var base_ult:float=p.skills.val("mag3").mult
	for pair in [["mag1",1],["ritmo0",-1],["mag2",2],["apice",-1]]:
		sc.call("scegli",pair[0])
		sc.call("compra")
		if pair[1]>=0: sc.call("equip",pair[1])
	_assert(is_equal_approx(p.skills.cooldown("mag1"),cd_base*.9),"Ricarica di ramo")
	_assert(is_equal_approx(p.skills.val("mag3").mult,base_ult*1.2),"Apice")
	_assert(Profile.d.eclipse_shards==775,"Costo dei nodi")
	_assert(v.prezzo("mago",{"acquisti":["mag2"]},"mag2")==0,"Acquisto precedente conservato")
	_assert(v.partenza("mago").via_slots==["mag0","mag1","mag2"],"Salvataggio albero")
	sc.call("cambia","katana")
	sc.call("cambia","mago")
	_assert(sc.get("b").slots[2]=="mag2","Cambio arma")
	await get_tree().process_frame
	Game.back()
	Profile.d=prev
	print("VIE OK 61 nodi, 5 schivate, vapore, equilibrio, MISS, Shinobi singolo, albero e configurazioni")
