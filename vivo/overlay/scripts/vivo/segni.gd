extends Control
## Tutto cio' che il giocatore legge durante la discesa: cartelli delle porte, mappa, tecniche, avvisi, pulsante consigliato.
## Usa solo il disegno 2D dell'interfaccia esistente, al massimo 30 volte al secondo su telefono.
const ORO := Color("ffd36a")
const CHIARO := Color("fff4dc")
const PERICOLO := Color("ff594d")
const ACQUA := Color("65e6ed")
const FONDO := Color(0.035, 0.015, 0.07, 0.86)
var run
var orol := 0.0
var consiglio := ""
var consiglio_t := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _process(dt: float) -> void:
	orol += dt
	if not Settings.mobile or orol >= 1.0 / 30.0:
		orol = 0.0
		queue_redraw()

func testo(p: Vector2, s: String, z: int, c: Color, al := 0, w := -1.0) -> float:
	var f := UI.bold()
	z = UI.fs(z)
	var l := f.get_string_size(s, 0, -1, z).x
	if w > 0 and l > w:
		z = int(z * w / l)
		l = w
	var q := p - Vector2(l * 0.5 * al, 0)
	draw_string_outline(f, q, s, 0, -1, z, 6, Color(0, 0, 0, 0.8))
	draw_string(f, q, s, 0, -1, z, c)
	return l
func icona(n: String, p: Vector2, k: float, c := Color.WHITE) -> void:
	draw_texture_rect(UI.tex(n), Rect2(p - Vector2(k, k) * 0.5, Vector2(k, k)), false, c)

func _draw() -> void:
	if not is_instance_valid(run) or not run.player or run.over or not run.player.control:
		return
	_mappa()
	_tecniche()
	_testata()
	if run.lotta < 0 and not run.boss:
		_porte()
	_colpi()
	if Game.hud.touch.visible:
		_suggerisci()

# ---------------------------------------------------------------- porte
func premio(r: int) -> String:
	var s: Dictionary = run.state[r]
	if s.premio == "":
		return "nessuno"
	var m: Array = run.forgia.manca()
	var cosa: String = "un potenziamento" if m.is_empty() else {"f": "una nuova tecnica", "e": "un'essenza", "c": "un comportamento"}[m[1]]
	return cosa + (" e altri %d pezzi" % (s.pezzi - 1) if s.pezzi > 2 else (" e un altro pezzo" if s.pezzi == 2 else "")) + (", più una fiala" if s.premio != "potere" else "")

## Righe del cartello: che cosa c'e' oltre, il premio, la conseguenza
func righe(c: int, r: int) -> Array:
	var T: String = run.tipo(r)
	var s: Dictionary = run.state[r]
	if s.crollata:
		return [["Passaggio crollato", PERICOLO], ["Quello che c'era dentro è perduto", CHIARO]]
	if run.sbarrati.get(c, false):
		return [["Scorciatoia murata", PERICOLO], ["Si sposta quando decidi un sigillo", CHIARO]]
	match T:
		"forgia":
			return [["Qui rivedi le tue tecniche", CHIARO]]
		"fonte":
			return [["Nessun nemico", CHIARO], ["Fonte esaurita" if _usata(r) else "Premio: 35% di vita e allerta -25", ORO]]
		"trono":
			if run.rotti() < 3:
				return [["Chiuso: sigilli %d su 3" % run.rotti(), PERICOLO], _re()]
			return [["Vhorgast ti aspetta. Non si torna indietro.", PERICOLO], _re()]
	if s.cleared:
		return [["Già liberata", CHIARO]]
	var o := [["%s  ·  %d nemici" % [run.TIPI[T].n, int(s.quanti)], [CHIARO, CHIARO, Color("ffb070"), PERICOLO][run.TIPI[T].s]], [run.folla(r), CHIARO]]
	if run.mutazioni.has(r):
		o.append([{"corruzione": "MUTATA: più pericolo, premio extra", "risveglio": "RISORTA: i morti sono tornati", "energia": "POTENZIATA DAL SIGILLO", "passaggio": "PASSAGGIO MUTATO"}.get(run.mutazioni[r], "DUNGEON MUTATO"), PERICOLO])
	if T == "sigillo":
		var id: String = run.layout.rooms[r].sigillo
		o.append([{"lama": "Decide veleno e attacchi ad area del Re", "ossa": "Decide se il Re evoca i morti", "corona": "Decide vita e armatura del Re"}[id], ORO])
		if run.carico.has(id):
			o.append(["Ha assorbito l'energia di un altro sigillo", PERICOLO])
		o.append(["Le grate si chiudono quando lo sfidi", CHIARO])
	else:
		o.append(["Premio: " + premio(r), ORO])
		o.append(["Le grate si chiudono all'ingresso" if T == "elite" else "Si può attraversare senza combattere", CHIARO])
		if run.trappole.any(func(t): return t.stanza == r):
			o.append(["Trappole a terra", PERICOLO])
		o.append(["Se la salti: i suoi morti difendono il Re", Color("9fd8ff")])
	return o
func _re() -> Array:
	var n: int = run.ignorate()
	return ["Guardie per le stanze saltate: %d" % mini(n * 2, 5) if n else "Hai liberato tutto: nessuna guardia in più", Color("9fd8ff")]
func _usata(r: int) -> bool:
	return run.usables.any(func(u): return u.room == r and u.kind == "shrine" and u.used)

func _porte() -> void:
	if run.room < 0 or run.vivi(run.room) > 0:
		return
	var L = run.layout
	var p: Vector3 = run.player.global_position
	var vicino := -1
	var vd := 7.0
	for c in L.rooms[run.room].doors:
		var d: float = L.soglia(c, run.room).distance_to(p)
		if d < vd:
			vd = d
			vicino = c
	for c in L.rooms[run.room].doors:
		if c != vicino:
			_cartello(c, false)
	if vicino >= 0:
		_cartello(vicino, true)

func _cartello(c: int, tutto: bool) -> void:
	var L = run.layout
	var r: int = L.altra(c, run.room)
	var T: Dictionary = run.TIPI[run.tipo(r)]
	var s: Dictionary = run.state[r]
	var muro: bool = run.sbarrati.get(c, false)
	var fatta: bool = s.cleared and not run.tipo(r) in ["forgia", "fonte"] or (run.tipo(r) == "fonte" and _usata(r))
	var col := Color(T.c)
	if muro or fatta:
		col = Color(0.55, 0.52, 0.62)
	var q: Vector2 = run.cam.unproject_position(L.soglia(c, run.room) + Vector3(0, 2.2, 0))
	var nome: String = L.rooms[r].nome
	if not tutto:
		var a := Rect2(Vector2(90, 190), size - Vector2(180, 250))
		var fuori := not a.has_point(q)
		q = q.clamp(a.position, a.end)
		if q.x > size.x - 810 and q.y > size.y - 520:  # non coprire i pulsanti
			q = Vector2(size.x - 810, minf(q.y, size.y - 90)) if q.y > size.y - 300 else Vector2(q.x, size.y - 540)
		if q.y < 400 and q.x < 440:  # ne' ritratto e tecniche, ne' mappa
			q.x = 440
		elif q.y < 340 and q.x > size.x - 350:
			q.x = size.x - 350
		draw_circle(q, 27, FONDO)
		draw_arc(q, 27, 0, TAU, 32, col, 3, true)
		icona("s_lock" if muro or (run.tipo(r) == "trono" and run.rotti() < 3) else ("s_check" if fatta else T.i), q, 30, col)
		if not fatta and not muro:
			for i in int(T.get("s", 0)) if run.tipo(r) != "trono" else 0:
				icona("s_dot", q + Vector2((i - (int(T.s) - 1) * 0.5) * 14, 40), 11, PERICOLO)
			if not fuori:
				testo(q + Vector2(0, -38), nome, 18, col.lightened(0.3), 1)
		return
	var R := righe(c, r)
	var w := 470.0
	for x in R:
		w = maxf(w, UI.bold().get_string_size(x[0], 0, -1, UI.fs(21)).x + 60)
	var h := 66.0 + R.size() * 31
	var b := Rect2(Vector2(clampf(q.x - w * 0.5, 40, size.x - w - 40), clampf(q.y - h - 20, 142 + 44 * run.avvisi.size(), size.y - h - 330)), Vector2(w, h))
	if b.end.y > size.y - 580:  # lascia liberi i pulsanti
		b.position.x = minf(b.position.x, size.x - 830 - w)
	if b.position.y < 370:
		b.position.x = maxf(b.position.x, 390)
	draw_rect(b, FONDO)
	draw_rect(Rect2(b.position, Vector2(w, 4)), col)
	icona("s_lock" if muro else T.i, b.position + Vector2(36, 34), 34, col)
	testo(b.position + Vector2(64, 43), nome, 27, col.lightened(0.35), 0, w - 80)
	for i in R.size():
		testo(b.position + Vector2(28, 80 + i * 31), R[i][0], 21, R[i][1])

# ---------------------------------------------------------------- mappa
func _mappa() -> void:
	var L = run.layout
	var sf := TouchPad.safe()
	var box := Vector2(250, 250)
	var o := Vector2(size.x - box.x - 40 - sf.z, 34 + sf.y)
	draw_rect(Rect2(o, box), Color(0.025, 0.015, 0.05, 0.72))
	var mn := Vector2.INF
	var mx := -Vector2.INF
	for r in L.rooms:
		var v := Vector2(r.c.x, r.c.z).rotated(Hub.CAM_YAW)
		mn = mn.min(v)
		mx = mx.max(v)
	var z := minf((box.x - 56) / maxf(mx.x - mn.x, 1), (box.y - 56) / maxf(mx.y - mn.y, 1))
	var P := func(v: Vector3) -> Vector2: return o + box * 0.5 + (Vector2(v.x, v.z).rotated(Hub.CAM_YAW) - (mn + mx) * 0.5) * z
	for i in L.cors.size():
		var c: Dictionary = L.cors[i]
		var noto: bool = run.state[c.a].seen or run.state[c.b].seen
		if noto:
			var chiuso: bool = run.sbarrati.get(i, false)
			draw_line(P.call(L.rooms[c.a].c), P.call(L.rooms[c.b].c), Color(PERICOLO, 0.45) if chiuso else Color(0.75, 0.7, 0.9, 0.55), 2 if chiuso else 3, true)
	for r in L.rooms:
		var s: Dictionary = run.state[r.id]
		var noto: bool = s.seen or r.tipo == "trono" or r.doors.any(func(c): return run.state[L.altra(c, r.id)].seen)
		var q: Vector2 = P.call(r.c)
		if not noto:
			draw_circle(q, 9, Color(0.2, 0.17, 0.28))
			testo(q + Vector2(0, 5), "?", 13, Color(0.6, 0.55, 0.7), 1)
			continue
		var T: Dictionary = run.TIPI[r.tipo]
		var fatta: bool = s.cleared and not r.tipo in ["forgia", "fonte"]
		if run.mutazioni.has(r.id):
			var col := Color("65e6ed") if run.mutazioni[r.id] == "passaggio" else PERICOLO
			var pulse := clampf(1.0 - (run.stat.t - run.eco_muta) / 5.0, 0.0, 1.0)
			draw_arc(q, 22 + 5 * pulse, 0, TAU, 28, col, 3 + 2 * pulse, true)
		draw_circle(q, 17, Color(0.08, 0.05, 0.13))
		icona("s_x" if s.crollata else ("s_check" if fatta else T.i), q, 25, Color(0.5, 0.48, 0.58) if fatta else Color(T.c))
	var me: Vector2 = P.call(run.player.global_position)
	draw_circle(me, 5, CHIARO)
	draw_arc(me, 8, 0, TAU, 20, ACQUA, 2, true)

# ---------------------------------------------------------------- tecniche
func _tecniche() -> void:
	var F = run.forgia
	var sf := TouchPad.safe()
	var o := Vector2(40 + sf.x, 205 + sf.y)
	var st: Dictionary = run.Discipline.STILI[run.disciplina]
	testo(o + Vector2(0, -8), st.n, 20, Color(st.c), 0, 316)
	for i in F.T.size():
		var t: Dictionary = F.T[i]
		var c: Color = F.colore(i)
		var l := clampf(1.0 - (run.stat.t - t.lampo) * 1.6, 0, 1)
		var piena: bool = F.completa(i)
		draw_rect(Rect2(o, Vector2(316, 78)), Color(c.r * 0.5 * l, c.g * 0.5 * l, c.b * 0.5 * l, 0.64 + 0.3 * l))
		draw_rect(Rect2(o, Vector2(5, 78)), c)
		testo(o + Vector2(16, 27), F.nome(i), 20 if piena else 18, ORO if piena else CHIARO, 0, 290)
		var x := 30.0
		for q in ["f", "e", "c"]:
			var P: Dictionary = F.PEZZI[q][1]
			var m := o + Vector2(x, 54)
			draw_circle(m, 18, FONDO)
			if t[q] != "":
				icona(F.forma(t[q]).i if q == "f" else P[t[q]].i, m, 31)
				draw_arc(m, 18, 0, TAU, 28, Color(P[t[q]].c), 2, true)
			else:
				draw_arc(m, 18, 0, TAU, 28, Color(0.45, 0.4, 0.55), 2, true)
				testo(m + Vector2(0, 7), "?", 18, Color(0.6, 0.55, 0.7), 1)
			x += 44
		o.y += 86
	var tocco: bool = Game.hud.touch.visible
	var pad: TouchPad = Game.hud.touch
	for n in ["skill2", "skill3", "potion2"]:
		pad.btn[n].visible = n == "skill2" and F.T.size() > 1
	pad.btn.ult.visible = false
	for ic in Game.hud.icons:
		ic.visible = ic.id != "" and ic.id != "pot_en"
	if not tocco:
		return
	# sul pulsante: colore dell'essenza, simboli dei pezzi montati
	for i in F.T.size():
		var b := "skill%d" % (i + 1)
		var t: Dictionary = F.T[i]
		var c: Color = F.colore(i)
		var q := pad.pos_of(b)
		var R := pad.rad(b)
		var l := clampf(1.0 - (run.stat.t - t.lampo) * 1.6, 0, 1)
		draw_arc(q, R + 4, 0, TAU, 48, Color(c, 0.9), 5 if F.completa(i) else 3, true)
		if l > 0:
			draw_arc(q, R + 6 + 26 * (1.0 - l), 0, TAU, 48, Color(c, l), 7, true)
		for k in [["e", Vector2(-0.8, -0.66)], ["c", Vector2(0.8, -0.66)]]:
			if t[k[0]] != "":
				var P: Dictionary = F.PEZZI[k[0]][1][t[k[0]]]
				var m: Vector2 = q + k[1] * R
				draw_circle(m, 19, FONDO)
				icona(P.i, m, 32)
				draw_arc(m, 19, 0, TAU, 28, Color(P.c), 3, true)

func _testata() -> void:
	var m := size.x * 0.5
	if not run.boss:
		var w := 460.0
		draw_rect(Rect2(m - w * 0.5, 22, w, 92), FONDO)
		var i := 0
		for id in ["lama", "ossa", "corona"]:
			var x := m - w * 0.5 + 34 + i * 42
			var k = run.sigilli.get(id, "")
			icona(run.SIGILLI[id].i, Vector2(x, 47), 30, {"spezza": Color("62c8ff"), "assorbi": PERICOLO, "lascia": ORO, "": Color(0.4, 0.37, 0.5)}[k])
			i += 1
		testo(Vector2(m + 66, 55), "Il Trono è aperto" if run.rotti() == 3 else "Sigilli  %d / 3" % run.rotti(), 24, ORO, 1)
		var a: float = run.allerta / 100.0
		var b := Rect2(m - w * 0.5 + 170, 84, w - 194, 12)
		var c := Color("ffd36a").lerp(PERICOLO, clampf(a * 1.3, 0, 1))
		var lv: int = run.livello_allerta()
		testo(Vector2(m - w * 0.5 + 20, 97), ["Allerta", "Allerta I", "Allerta II", "Allerta III"][lv], 20, CHIARO if lv == 0 else c)
		draw_rect(b.grow(2), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(b.position, Vector2(b.size.x * a, b.size.y)), c)
		for g in run.ALLERTA:
			var x: float = b.position.x + b.size.x * g[0] / 100.0
			draw_line(Vector2(x, b.position.y - 3), Vector2(x, b.end.y + 3), CHIARO, 2)
	var y := 150.0 if not run.boss else 168.0
	for a in run.avvisi:
		var al := clampf(minf(a.t * 5, 5.0 - a.t), 0, 1)
		var w := UI.bold().get_string_size(a.s, 0, -1, UI.fs(23)).x + 50
		draw_rect(Rect2(m - w * 0.5, y - 27, w, 38), Color(FONDO, 0.8 * al))
		testo(Vector2(m, y), a.s, 23, Color(ACQUA, al), 1)
		y += 44

# ---------------------------------------------------------------- pericoli e pulsante consigliato (da Orda)
func _colpi() -> void:
	var qui: Vector2 = run.cam.unproject_position(run.player.global_position)
	for e in run.tokens:
		if is_instance_valid(e) and not e.dead and e.atk.has("hit") and e.atk.hit > e.atk.t and e.atk.a.has("proj"):
			draw_line(run.cam.unproject_position(e.global_position), qui, Color(PERICOLO, 0.7), 4, true)

	# freccia verso gli ultimi nemici fuori dallo schermo
	if run.boss or run.room < 0 or run.room >= 1000 or run.vivi(run.room) > 4:
		return
	var a := Rect2(Vector2(380, 130), size - Vector2(1200, 330))
	for e in run.enemies:
		if e.dead or e.room != run.room:
			continue
		var q: Vector2 = run.cam.unproject_position(e.center())
		if Rect2(Vector2.ZERO, size).grow(-20).has_point(q):
			continue
		var v := (q - qui).normalized()
		var m := (qui + v * 420).clamp(a.position, a.end)
		draw_colored_polygon(PackedVector2Array([m + v * 26, m + v.orthogonal() * 15 - v * 8, m - v.orthogonal() * 15 - v * 8]), PERICOLO)

func urgente() -> bool:
	for q in run.trappole:
		if q.stanza == run.room and q.minaccia(run.player.global_position):
			return true
	for e in run.tokens:
		if is_instance_valid(e) and not e.dead and e.atk.has("hit"):
			var m: float = e.atk.hit - e.atk.t
			if m > 0 and m < 0.38:
				return true
	for h in run.hz.L:
		if h.t < 0.4:
			var d: Vector3 = run.player.global_position - h.p
			d.y = 0
			if h.k == "c" and d.length() < h.a + 0.2:
				return true
			if h.k == "r" and d.length() > h.a and d.length() < h.b:
				return true
			if h.k == "l":
				var f := Vector3(sin(h.y), 0, cos(h.y))
				if d.dot(f) > -0.2 and d.dot(f) < h.a and absf(d.cross(f).y) < h.b * 0.5 + 0.3:
					return true
	return false

func _suggerisci() -> void:
	var p: Player = run.player
	consiglio_t -= 1.0 / 30.0
	var u := urgente()
	if consiglio_t <= 0 or u:
		consiglio_t = 0.1
		consiglio = ""
		if u and p.dodge_n > 0:
			consiglio = "dodge"
		elif p.hp < p.max_hp * 0.35 and int(Profile.d.pot.hp) > 0 and not p.cds.has("pot_hp"):
			consiglio = "potion1"
		else:
			for i in run.forgia.T.size():
				if p.cds.has("tec%d" % i):
					continue
				var f: Dictionary = run.forgia.forma(run.forgia.T[i].f)
				if run.forgia.vicini(p.global_position, minf(f.rng, 6.0)).size() >= (1 if run.boss else 3):
					consiglio = "skill%d" % (i + 1)
					break
	if consiglio != "":
		var pad: TouchPad = Game.hud.touch
		draw_arc(pad.pos_of(consiglio), pad.rad(consiglio) + 11, 0, TAU, 64, ACQUA, 6 + 2 * sin(Time.get_ticks_msec() * 0.009), true)
