extends Node
## Giocatore automatico per provare le discese senza telefono. Solo con: -- --dev [--seme=N] [--giri=N] [--stile=tutto|sigilli] [--sigilli=spezza|assorbi|misto] [--foto=cartella] [--scene=cartella: solo le foto delle schermate principali]
## Non gioca come una persona: serve a trovare blocchi, errori e squilibri grossi.
var o := {"giri": "1", "stile": "tutto", "sigilli": "misto", "foto": "", "schiva": "0.6", "scene": "", "forma": "", "prova": "", "disciplina": "lame"}
var giro := 0
var path := PackedVector3Array()
var pt := 0.0
var t := 0.0
var fermo := 0.0
var ultimo := Vector3.ZERO
var massimo := 0
var decisi := {}
var foto := {}
var schiva_ok := true
var era_urg := false
var occupato := false

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		for k in o:
			if a.begins_with("--%s=" % k):
				o[k] = a.get_slice("=", 1)
	if o.foto == "" and o.scene == "":
		Game.set_meta("vivo_intro", true)
	else:
		RenderingServer.render_loop_enabled = false

func scatta(n: String) -> void:
	if o.foto == "" or foto.has(n) or occupato:
		return
	occupato = true
	foto[n] = true
	for i in 3:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [o.foto, foto.size(), n])
	RenderingServer.render_loop_enabled = false
	occupato = false

func _process(dt: float) -> void:
	var r = Game.run
	if Game.busy or not is_instance_valid(r) or not r.get("pronto"):
		return
	if o.prova != "":
		if not occupato:
			occupato = true
			_prova(r)
		return
	if o.scene != "":
		if not occupato:
			occupato = true
			_scene(r)
		return
	t += dt
	if Game.stack.size():
		if t > (1.2 if o.foto != "" else 0.2):
			t = 0
			_schermo(Game.stack[-1], r)
		return

func _schermo(s, r) -> void:
	scatta(str(s.name).rstrip("0123456789@") + ("_%d" % s.args.carte.size() if s.args.has("carte") else ""))
	if occupato:
		return
	if o.foto != "" and not s.has_meta("visto"):
		s.set_meta("visto", true)
		return
	match ("scelta" if s.args.has("carte") else str(s.name).rstrip("0123456789@")):
		"scelta":
			var i := 0
			var s0: bool = s.args.carte[0].t in ["SPEZZA", "LASCIA"]
			if s0:
				i = {"spezza": 0, "assorbi": 1}.get(o.sigilli, randi() % 2)
			elif s.args.titolo == "Scegli la tua disciplina":
				i = maxi(0, r.Discipline.STILI.keys().find(o.disciplina))
			elif not s.args.has("bottone"):
				i = randi() % s.args.carte.size()
				if o.forma != "" and s.args.titolo.contains("tecnica"):
					for j in s.args.carte.size():
						if r.forgia.forma(o.forma).n == s.args.carte[j].t:
							i = j
			s.close()
			s.args.cb.call(i)
		"forgia":
			s.close()
		"esito":
			giro += 1
			print("GIRO ", giro, " seme ", r.cfg.seed, " vince ", s.args.win, " tempo ", roundi(r.stat.t), " duello ", roundi(r.stat.get("duello", 0)), " liberate ", r.stat.get("liberate", 0), " danni ", roundi(r.player.dmg_taken), "/", roundi(r.player.max_hp), " fiale ", Profile.d.pot.hp, " max nemici ", massimo, " re ", roundi(r.boss.hp) if r.boss and is_instance_valid(r.boss) else -1, " trappole ", r.stat.get("trappole", 0), "/", r.stat.get("trappole_nemici", 0), " tec ", r.forgia.T.map(func(t): return "%s/%s/%s" % [t.f, t.e, t.c]), " forma ", r.forma_re(), " allerta ", roundi(r.stat.get("allerta", 0)))
			massimo = 0
			if giro >= int(o.giri):
				get_tree().quit()
			else:
				Game.orda_start()

func _physics_process(dt: float) -> void:
	var r = Game.run
	Hub.bot = {"skip": true}
	if o.scene != "" or Game.busy or not is_instance_valid(r) or not r.get("pronto") or Game.stack.size() or r.over or not r.player.control:
		return
	var p: Player = r.player
	massimo = maxi(massimo, r.enemies.size())
	pt -= dt
	if p.hp < p.max_hp * 0.4:
		Hub.press("potion1")
	var u: bool = r.segni.urgente()
	if u and not era_urg:
		schiva_ok = randf() < float(o.schiva)
	era_urg = u
	if u and schiva_ok and p.dodge_n > 0:
		Hub.press("dodge")
	var e: Enemy = null
	var bd := 13.0
	for x in r.enemies:
		var d: float = p.flat_to(x.global_position).length()
		if not x.dead and not x.untargetable and d < bd and not r.layout.muro(p.global_position, x.global_position):
			bd = d
			e = x
	var meta: Vector3 = p.global_position
	if e and (o.stile == "tutto" or r.lotta >= 0 or r.boss):
		scatta("lotta_" + r.tipo(r.room) if r.enemies.size() > 4 or r.boss else "x")
		meta = e.global_position
		Hub.bot.attack = bd < (4.5 if r.disciplina == "lame" else (11.0 if r.disciplina == "arco" else 7.5))
		Hub.bot.aim = p.flat_to(e.global_position)
		if bd < (5 if r.disciplina == "lame" else 7.0):
			for q in ["skill2", "skill1"]:
				if randf() < 0.05:
					Hub.press(q)
		if bd < (2.0 if r.disciplina == "lame" else 5.5) + e.radius:
			meta = p.global_position
	else:
		var g = _meta(r)
		if g == null:
			return
		meta = g
		if r.near and r.near.global_position.distance_to(g) < 0.5:
			Hub.press("interact")
	if pt <= 0:
		pt = 0.3
		path = r.layout.find_path(p.global_position, meta)
	while path.size() and p.flat_to(path[0]).length() < 0.6:
		path.remove_at(0)
	var d: Vector3 = p.flat_to(path[0]) if path.size() else p.flat_to(meta)
	if d.length() > 0.3 and meta != p.global_position:
		d = d.normalized()
		Hub.bot.move = Vector2(d.x, d.z)
	fermo = fermo + dt if p.global_position.distance_to(ultimo) < 0.05 and e == null else 0.0
	ultimo = p.global_position
	if fermo > 12:
		fermo = 0
		push_error("BLOCCATO stanza %d (%s) meta %s io %s lotta %d vivi %d da %s" % [r.room, r.tipo(r.room), meta, p.global_position, r.lotta, r.vivi(r.room), r.state[r.room].da])

## Dove andare adesso: altari, poi stanze, poi trono
func _meta(r):
	for u in r.usables:
		if not u.used and u.get("fisso") == false:
			return u.global_position
	var L = r.layout
	var best := -1
	var bd := 1e9
	for k in r.state:
		var T: String = r.tipo(k)
		var s: Dictionary = r.state[k]
		if s.crollata or T in ["forgia", "trono"]:
			continue
		if T == "fonte":
			if o.stile != "tutto" or r.segni._usata(k) or r.player.hp > r.player.max_hp * 0.6:
				continue
		elif s.cleared or (o.stile == "sigilli" and T != "sigillo"):
			continue
		var d: float = r.player.global_position.distance_to(L.rooms[k].c) + (40 if T == "sigillo" and o.stile == "tutto" else 0)
		if d < bd:
			bd = d
			best = k
	if best < 0:
		if r.rotti() < 3:
			return null
		for q in L.rooms:
			if q.tipo == "trono":
				if o.foto != "" and r.room == 0:
					scatta("trono_porta")
				return q.c
	if L.room_at(r.player.global_position) == best or r.room == best:
		for u in r.usables:
			if u.room == best and not u.used and u.kind in ["ritual", "shrine"]:
				return u.global_position
	if r.enemies.is_empty():
		scatta("porte_%d" % r.room)
	return L.rooms[best].c

func _f(n: String, attesa := 4) -> void:
	for i in attesa:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [o.scene, n])
	RenderingServer.render_loop_enabled = false
	print("SCENA ", n)
func _la(r, p: Vector3) -> void:
	r.player.global_position = r.layout.free_spot(p, p)
	r.player.reset_physics_interpolation()
	r.cam.snap()
func _via() -> void:
	while Game.stack.size():
		Game.back()
func _aspetta(s: float) -> void:
	for i in int(s * 60):
		await get_tree().physics_frame
## --prova=scatto|pugnali|esplosione|danza: tutte le essenze e i comportamenti di quella forma, piu' casse e forme del Re
func _prova(r) -> void:
	_via()
	r.disciplina = o.disciplina
	r.player.scegli(o.disciplina)
	r.coda.clear()
	r.player.inv = 9999
	var F = r.forgia
	var B: Array = r.breaks.filter(func(b): return not b.secret and r.layout.room_at(b.global_position) > 1)
	if B.size():
		_la(r, B[0].global_position + Vector3(0.9, 0, 0))
		var n: int = r.breaks.size()
		await _aspetta(1.5)
		print("PROVA casse vicino ", n, " -> ", r.breaks.size())
	F.aggiungi(o.prova)
	F.aggiungi("danza" if o.prova != "danza" else "scatto")
	var male := 0
	var stanza: Dictionary = r.layout.rooms.filter(func(q): return r.combattimento(q.id))[0]
	for e in F.ESSENZE:
		for c in F.COMP:
			F.T[0].e = e
			F.T[0].c = c
			F.T[1].e = "ombra" if e != "ombra" else "sangue"
			F.T[1].c = ""
			F.aggiorna()
			var s: Dictionary = r.state[stanza.id]
			s.cleared = false
			_la(r, stanza.c)
			for i in 5:
				if s.da.size() < 8:
					s.da.append({"k": "skeleton", "e": ""})
			await _aspetta(0.6)
			var vivi: Array = r.enemies.filter(func(x): return not x.dead)
			for i in vivi.size():
				vivi[i].global_position = r.layout.free_spot(r.player.global_position + Vector3(1.6, 0, 0).rotated(Vector3.UP, i * 0.5), r.player.global_position)
				vivi[i].max_hp = 3000.0
				vivi[i].hp = 3000.0 if i % 2 else 5.0
			var u: int = F.T[0].usi
			var h: int = F.T[0].colpiti
			var rz: int = F.reazioni
			for b in ["skill1", "skill2"]:
				r.player.cds.clear()
				r.player.aim = Vector3.RIGHT
				Hub.press(b)
				await _aspetta(1.4 if b == "skill1" else 1.0)
			var danno := 0.0
			for x in vivi:
				if is_instance_valid(x) and x.hp < x.max_hp:
					danno += x.max_hp - x.hp
			var ok: bool = F.T[0].usi > u and F.T[0].colpiti > h and danno > 0
			male += int(not ok)
			print("PROVA ", "ok " if ok else "MALE ", o.prova, "/", e, "/", c, " nemici ", vivi.size(), " colpiti ", F.T[0].colpiti - h, " danno ", roundi(danno), " reazioni ", F.reazioni - rz, " fps ", Engine.get_frames_per_second())
	print("PROVA fine ", o.prova, " combinazioni ", F.ESSENZE.size() * F.COMP.size(), " male ", male)
	get_tree().quit(male)
## --scene=cartella --forma=lama|ossa|corona: solo quella forma del Re (e una trappola)
func _solo_re(r) -> void:
	_via()
	r.coda.clear()
	r.player.inv = 9999
	r.forgia.aggiungi("danza")
	if r.trappole.size() and o.forma == "lama":
		var t = r.trappole[0]
		_la(r, t.global_position + Vector3(1.8, 0, 1.8))
		for q in 400:
			await get_tree().physics_frame
			if t.hot > 0:
				break
		await _f("trappola", 1)
	for id in ["lama", "ossa", "corona"]:
		if id != o.forma:
			r.sigillo(id, "spezza")
	r.sigillo(o.forma, "assorbi")
	r.coda.clear()
	_la(r, r.layout.rooms[1].c)
	await _aspetta(1.0)
	await _f("re_scheda_" + o.forma)
	if Game.stack.size():
		var s = Game.stack[-1]
		_via()
		s.args.cb.call(0)
	await _aspetta(4.5)
	r.boss.set_physics_process(false)
	for f in ["lama", "ossa", "corona"]:  # stesso Re, tre vesti
		r.boss.forma = f
		r.boss.veste = Color(r.boss.FORME[f].c)
		r.boss.rig.scale = Vector3.ONE * (1.14 if f == "corona" else 1.0)
		r.boss.vesti()
		if f == "lama":
			r.boss.pozza(r.player.global_position)
		_la(r, r.boss.global_position + Vector3(2.6, 0, 2.6))
		await _f("re_" + f, 2)
	get_tree().quit()
func _scene(r) -> void:
	if o.forma != "":
		_solo_re(r)
		return
	var L = r.layout
	var trova := func(T: String) -> int: return L.rooms.filter(func(q): return q.tipo == T)[0].id
	await _f("1_intro")
	_via()
	r._primo()
	await _f("1b_primo")
	_via()
	r.forgia.T.clear()
	r.forgia.aggiungi("scatto")
	await _f("2_forgia_stanza")
	r.player.inv = 999
	_la(r, L.soglia(0, 0, -2.0))
	await _f("3_porta_trono")
	r.pesca(r.forgia.offerta(r.rng_v), "Scegli un'essenza per Scatto", "Gli altri restano nel dungeon.", Callable(), true)
	await _f("4_essenza")
	_via()
	r.forgia.monta(0, "e", "veleno")
	r.pesca(r.forgia.offerta(r.rng_v), "Scegli un comportamento per Scatto", "Gli altri restano nel dungeon.", Callable(), true)
	await _f("4b_comportamento")
	_via()
	r.forgia.monta(0, "c", "detona")
	r._nata(0)
	await _f("4c_nata", 12)
	_via()
	r.forgia.aggiungi("danza")
	r.forgia.monta(1, "e", "fulmine")
	r.apri_forgia()
	await _f("4d_forgia")
	_via()
	for f in r.forgia.FORME:  # una foto di ogni tecnica in azione
		var q: Dictionary = L.rooms.filter(func(x): return r.combattimento(x.id))[0]
		_la(r, q.c)
		await get_tree().create_timer(1.6, true, false, true).timeout
		var ess: String = ["veleno", "ombra", "fulmine", "sangue"][r.forgia.FORME.keys().find(f)]
		r.forgia.T[0].f = f
		r.forgia.T[0].e = ess
		r.forgia.T[0].c = ["detona", "insegue", "persiste", "duplica"][r.forgia.FORME.keys().find(f)]
		r.forgia.aggiorna()
		r.player.cds.clear()
		Hub.press("skill1")
		await get_tree().create_timer(0.35, true, false, true).timeout
		await _f("t_%s_%s" % [f, ess], 1)
	_via()
	for q in L.rooms:
		if q.id > 1:
			r.lotta = -1
			r.seal = -1
			_la(r, q.c + Vector3(2, 0, 2))
			await _f("stanza_%d_%s_%s" % [q.id, q.amb.st, q.nome.replace(" ", "")], 25)
			for e in r.enemies.duplicate():
				r._dormi(e.room)
	r.lotta = -1
	r.seal = -1
	r._porte()
	var s: int = trova.call("sigillo")
	_la(r, L.rooms[s].c + Vector3(3, 0, 3))
	await _f("5_sigillo", 30)
	r.decidi(s)
	await _f("6_decidi")
	_via()
	r.sigillo("ossa", "spezza")
	r.sigillo("corona", "assorbi")
	r.coda.clear()
	r.sigillo("lama", "spezza")
	r.coda.clear()
	await _f("7_muta", 10)
	_la(r, L.soglia(0, 0, -2.0))
	await _f("8_trono_aperto")
	_la(r, L.soglia(0, 1, -3.0))
	Hub.bot = {"skip": true}
	await get_tree().create_timer(1.5, true, false, true).timeout
	await _f("8b_scheda")
	_schermo(Game.stack[-1], r)
	await get_tree().create_timer(6.0, true, false, true).timeout
	_la(r, L.rooms[1].c + Vector3(3, 0, 3))
	await _f("9_duello", 60)
	r._finish(true)
	await _f("a_esito")
	get_tree().quit()
