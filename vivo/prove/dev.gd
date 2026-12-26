extends Node
## Giocatore automatico per provare le discese senza telefono. Solo con: -- --dev [--seme=N] [--giri=N] [--stile=tutto|sigilli] [--sigilli=spezza|assorbi|misto] [--foto=cartella] [--scene=cartella: solo le foto delle schermate principali]
## Non gioca come una persona: serve a trovare blocchi, errori e squilibri grossi.
var o := {"giri": "1", "stile": "tutto", "sigilli": "misto", "foto": "", "schiva": "0.6", "scene": ""}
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
	match str(s.name).rstrip("0123456789@"):
		"scelta":
			var i := 0
			if not s.args.has("bottone") and s.args.carte[0].t != "SPEZZA":
				i = randi() % s.args.carte.size()
			if s.args.carte[0].t == "SPEZZA":
				i = {"spezza": 0, "assorbi": 1}.get(o.sigilli, randi() % 2)
			s.close()
			s.args.cb.call(i)
		"forgia":
			var F = s.args.run.forgia
			if s.args.get("nuovo", "") != "":
				var v: Array = F.posti.keys().filter(func(a): return F.posti[a] == "")
				F.metti(v[0] if v.size() else F.posti.keys()[randi() % 3], s.args.nuovo)
			s.close()
		"esito":
			giro += 1
			print("GIRO ", giro, " seme ", r.cfg.seed, " vince ", s.args.win, " tempo ", roundi(r.stat.t), " duello ", roundi(r.stat.get("duello", 0)), " liberate ", r.stat.get("liberate", 0), " danni ", roundi(r.player.dmg_taken), "/", roundi(r.player.max_hp), " fiale ", Profile.d.pot.hp, " max nemici ", massimo, " re ", roundi(r.boss.hp) if r.boss and is_instance_valid(r.boss) else -1, " fuori ", r.stat.get("fuori", 0))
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
		Hub.bot.attack = bd < 4.5
		Hub.bot.aim = p.flat_to(e.global_position)
		if bd < 5:
			for q in ["ult", "skill3", "skill2", "skill1"]:
				if randf() < 0.01:
					Hub.press(q)
		if bd < 2.0 + e.radius:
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
func _scene(r) -> void:
	var L = r.layout
	var trova := func(T: String) -> int: return L.rooms.filter(func(q): return q.tipo == T)[0].id
	await _f("1_intro")
	_via()
	r._primo()
	await _f("1b_primo")
	_via()
	r.forgia.prendi("scoppio")
	r.forgia.metti("attacco", "scoppio")
	await _f("2_forgia_stanza")
	r.player.inv = 999
	_la(r, L.soglia(0, 0, -2.0))
	await _f("3_porta_trono")
	r.forgia.prendi("veleno", 2)
	r.apri_forgia("veleno")
	await _f("4_dove")
	Game.stack[-1].close()
	r.forgia.metti("schivata", "veleno")
	r.apri_forgia()
	await _f("4_forgia")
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
	r.sigillo("lama", "assorbi")
	r.sigillo("ossa", "assorbi")
	r.sigillo("corona", "spezza")
	await _f("7_muta", 10)
	_la(r, L.soglia(0, 0, -2.0))
	await _f("8_trono_aperto")
	_la(r, L.soglia(0, 1, -3.0))
	Hub.bot = {"skip": true}
	await get_tree().create_timer(6.0, true, false, true).timeout
	_la(r, L.rooms[1].c + Vector3(3, 0, 3))
	await _f("9_duello", 60)
	r._finish(true)
	await _f("a_esito")
	get_tree().quit()
