extends Control
## Overlay di spedizione del Dungeon Vivente: cartelli porte informativi, minimappa dinamica,
## Sigilli + barra Allerta, meccanica esclusiva di disciplina, Frammenti, Reliquie e timer Difesa.
const ORO := Color("ffd36a")
const CHIARO := Color("fff4dc")
const PERICOLO := Color("ff594d")
const ACQUA := Color("65e6ed")
const FONDO := Color(0.035, 0.015, 0.07, 0.86)

var run: LivingRun
var orol := 0.0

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
	draw_string_outline(f, q, s, 0, -1, z, 6, Color(0, 0, 0, 0.82))
	draw_string(f, q, s, 0, -1, z, c)
	return l

func icona(n: String, p: Vector2, k: float, c := Color.WHITE) -> void:
	var t := UI.tex(n)
	if t:
		draw_texture_rect(t, Rect2(p - Vector2(k, k) * 0.5, Vector2(k, k)), false, c)

func _draw() -> void:
	if not is_instance_valid(run) or not is_instance_valid(run.player) or run.over or not run.player.control:
		return
	_mappa()
	_pannello_disciplina()
	_testata()
	if run.lotta < 0 and not run.boss:
		_porte()
	_pericoli_e_frecce()
	_sincronizza_tasti_touch()

func _sincronizza_tasti_touch() -> void:
	var pad: TouchPad = Game.hud.touch
	if pad and pad.btn.has("potion2"):
		pad.btn["potion2"].visible = false
	for i in 3:
		var bn := "skill%d" % (i + 1)
		if pad and pad.btn.has(bn):
			pad.btn[bn].visible = Profile.d.load[i] != ""
	if pad and pad.btn.has("ult"):
		pad.btn["ult"].visible = Profile.d.ult != ""
	for ic in Game.hud.icons:
		ic.visible = ic.id != "" and ic.id != "pot_en"

func _pannello_disciplina() -> void:
	var p: Duellante = run.player
	var sf := TouchPad.safe()
	var o := Vector2(36 + sf.x, 168 + sf.y)
	var disc := LivingDB.discipline(run.disciplina)
	var col := Color(disc.color)
	draw_rect(Rect2(o, Vector2(300, 68)), FONDO)
	draw_rect(Rect2(o, Vector2(5, 68)), col)
	testo(o + Vector2(16, 25), "%s  ·  %d Frammenti" % [disc.name, run.shards], 19, ORO, 0, 274)

	# Meccanica esclusiva (una sola riga compatta, niente clutter!)
	var mech_txt := ""
	var mech_ratio := -1.0
	match run.disciplina:
		"katana":
			mech_txt = "Concentrazione %d%%" % int(p.focus)
			mech_ratio = p.focus / 100.0
		"falce":
			mech_txt = "Furia %d%%" % int(p.fury)
			mech_ratio = p.fury / 100.0
		"shuriken":
			mech_txt = "Cinetica %d%%" % int(p.kinetic)
			mech_ratio = p.kinetic / 100.0
		"mago":
			mech_txt = "Elemento base: %s" % ["Fuoco", "Ghiaccio", "Fulmine"][p.mago_elem % 3]
		_:
			mech_txt = "Frenesia %d · Sinergie %d" % [p.tier, p.synergies.synergies_count]
	testo(o + Vector2(16, 51), mech_txt, 16, col.lightened(0.35), 0, 274)
	if mech_ratio >= 0.0:
		var br := Rect2(o + Vector2(16, 58), Vector2(268, 5))
		draw_rect(br, Color(0, 0, 0, 0.7))
		draw_rect(Rect2(br.position, Vector2(br.size.x * clampf(mech_ratio, 0, 1), 5)), col.lightened(0.25))

	# Reliquie possedute (icone compatte sotto al pannello)
	if p.relics.owned.size() > 0:
		var rx := o.x + 18.0
		var ry := o.y + 88.0
		for rid in p.relics.owned:
			var rd: Dictionary = LivingDB.relics().get(rid, {})
			if rd.is_empty():
				continue
			draw_circle(Vector2(rx, ry), 16, FONDO)
			icona(rd.icon, Vector2(rx, ry), 22, Color(rd.color))
			draw_arc(Vector2(rx, ry), 16, 0, TAU, 24, Color(rd.color), 2, true)
			rx += 38.0
			if rx > o.x + 280.0:
				rx = o.x + 18.0
				ry += 38.0

func _testata() -> void:
	var m := size.x * 0.5
	if not run.boss:
		var w := 470.0
		draw_rect(Rect2(m - w * 0.5, 18, w, 88), FONDO)
		var i := 0
		for id in ["lama", "ossa", "corona"]:
			var x := m - w * 0.5 + 34 + i * 42
			var k: String = run.sigilli.get(id, "")
			icona(run.SIGILLI[id].i, Vector2(x, 42), 28, {"spezza": Color("62c8ff"), "assorbi": PERICOLO, "lascia": ORO, "": Color(0.4, 0.37, 0.5)}[k])
			i += 1
		var hdr := "Il Trono è aperto!" if run.rotti() == 3 else "Sigilli  %d / 3" % run.rotti()
		if run.defense_room >= 0 and run.defense_timer > 0.0:
			hdr = "DIFENDI IL SIGILLO  %.1fs" % run.defense_timer
		testo(Vector2(m + 66, 50), hdr, 23, ACQUA if run.defense_room >= 0 else ORO, 1)
		var a: float = run.allerta / 100.0
		var b := Rect2(m - w * 0.5 + 170, 78, w - 194, 12)
		var c := Color("ffd36a").lerp(PERICOLO, clampf(a * 1.3, 0, 1))
		var lv: int = run.livello_allerta()
		testo(Vector2(m - w * 0.5 + 18, 91), ["Allerta", "Allerta I", "Allerta II", "Allerta III"][lv], 19, CHIARO if lv == 0 else c)
		draw_rect(b.grow(2), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(b.position, Vector2(b.size.x * a, b.size.y)), c)
		for g in run.ALLERTA:
			var gx: float = b.position.x + b.size.x * g[0] / 100.0
			draw_line(Vector2(gx, b.position.y - 3), Vector2(gx, b.end.y + 3), CHIARO, 2)
	var y := 142.0 if not run.boss else 164.0
	for av in run.avvisi:
		var al := clampf(minf(av.t * 5.0, 4.6 - av.t), 0.0, 1.0)
		var aw := UI.bold().get_string_size(av.s, 0, -1, UI.fs(22)).x + 48
		draw_rect(Rect2(m - aw * 0.5, y - 26, aw, 36), Color(FONDO, 0.82 * al))
		testo(Vector2(m, y), av.s, 22, Color(ACQUA, al), 1)
		y += 42

func _mappa() -> void:
	var L = run.layout
	var sf := TouchPad.safe()
	var box := Vector2(246, 246)
	var o := Vector2(size.x - box.x - 36 - sf.z, 30 + sf.y)
	draw_rect(Rect2(o, box), Color(0.025, 0.015, 0.05, 0.76))
	var mn := Vector2.INF
	var mx := -Vector2.INF
	for r in L.rooms:
		var v := Vector2(r.c.x, r.c.z).rotated(Hub.CAM_YAW)
		mn = mn.min(v)
		mx = mx.max(v)
	var z := minf((box.x - 54) / maxf(mx.x - mn.x, 1), (box.y - 54) / maxf(mx.y - mn.y, 1))
	var P := func(v: Vector3) -> Vector2: return o + box * 0.5 + (Vector2(v.x, v.z).rotated(Hub.CAM_YAW) - (mn + mx) * 0.5) * z
	for i in L.cors.size():
		var c: Dictionary = L.cors[i]
		var noto: bool = run.state[c.a].seen or run.state[c.b].seen
		if noto:
			var chiuso: bool = run.sbarrati.get(i, false) or run.state[c.a].crollata or run.state[c.b].crollata
			draw_line(P.call(L.rooms[c.a].c), P.call(L.rooms[c.b].c), Color(PERICOLO, 0.45) if chiuso else Color(0.75, 0.7, 0.9, 0.55), 2 if chiuso else 3, true)
	for r in L.rooms:
		var s: Dictionary = run.state[r.id]
		if r.tipo == "segreta" and not run.secret_unlocked:
			continue
		var noto: bool = s.seen or r.tipo in ["trono", "segreta"] or r.doors.any(func(c): return run.state[L.altra(c, r.id)].seen)
		var q: Vector2 = P.call(r.c)
		if not noto:
			draw_circle(q, 8, Color(0.2, 0.17, 0.28))
			testo(q + Vector2(0, 5), "?", 12, Color(0.6, 0.55, 0.7), 1)
			continue
		var T: Dictionary = run.TIPI.get(r.tipo, run.TIPI.normale)
		var fatta: bool = s.cleared and not r.tipo in ["forgia", "mercante", "santuario", "segreta"]
		if run.mutazioni.has(r.id):
			var col := Color("e48aff") if run.mutazioni[r.id] == "segreta" else (ACQUA if run.mutazioni[r.id] == "passaggio" else PERICOLO)
			var pulse := clampf(1.0 - (run.stat.t - run.eco_muta) / 5.0, 0.0, 1.0)
			draw_arc(q, 18 + 5 * pulse, 0, TAU, 24, col, 2.5 + 2.0 * pulse, true)
		draw_circle(q, 14, Color(0.08, 0.05, 0.13))
		icona("s_x" if s.crollata else ("s_check" if fatta else T.i), q, 21, Color(0.5, 0.48, 0.58) if fatta else Color(T.c))
	var me: Vector2 = P.call(run.player.global_position)
	draw_circle(me, 5, CHIARO)
	draw_arc(me, 8, 0, TAU, 20, ACQUA, 2, true)

func _righe_porta(c: int, r: int) -> Array:
	var tp: String = run.tipo(r)
	var s: Dictionary = run.state[r]
	if s.crollata:
		return [["Passaggio crollato", PERICOLO], ["Ciò che custodiva è perduto", CHIARO]]
	if tp == "segreta" and not run.secret_unlocked:
		return [["Porta sigillata dall'Eclissi", Color("e48aff")], ["Assorbi un Sigillo o usa l'Occhio dell'Eclissi", CHIARO]]
	if run.sbarrati.get(c, false):
		return [["Scorciatoia murata", PERICOLO], ["Può riaprirsi decidendo un Sigillo", CHIARO]]
	match tp:
		"forgia": return [["Forgia delle Tecniche", ORO], ["Potenzia skill, modifica elementi e sinergie", CHIARO]]
		"mercante": return [["Mercante dell'Ombra", ORO], ["Spendi Frammenti per reliquie e fiale", CHIARO]]
		"santuario": return [["Santuario Muto", ACQUA], ["Esaurito" if s.santuario_usato else "Evento narrativo · Cura, Reliquia o Tributo", ORO]]
		"segreta": return [["Camera Segreta aperta!", Color("e48aff")], ["Già svuotata" if s.segreta_aperta else "Premio: Mutazione Leggendaria + Reliquia", ORO]]
		"trono":
			if run.rotti() < 3:
				return [["Chiuso: Sigilli %d su 3" % run.rotti(), PERICOLO], ["Decidi tutti i Sigilli per sfidare Vhorgast", CHIARO]]
			return [["Vhorgast ti attende oltre la soglia", PERICOLO], ["Forma attuale: %s" % run.Re.FORME[run.forma_re()].n, ORO]]
	if s.cleared:
		return [["Stanza già liberata", CHIARO]]
	var T: Dictionary = run.TIPI.get(tp, run.TIPI.normale)
	var o := [["%s  ·  %d nemici" % [T.n, int(s.quanti)], PERICOLO if int(T.s) >= 3 else CHIARO]]
	var f_txt := run.folla(r)
	if f_txt != "":
		o.append([f_txt, CHIARO])
	if run.mutazioni.has(r):
		o.append(["MUTATA: pericolo elevato, premio raro!", PERICOLO])
	match tp:
		"sigillo":
			o.append(["Trasforma il dungeon e il Boss finale", ORO])
		"elite", "miniboss":
			o.append(["Ricompensa: Mutazione / Abilità rara + Fiala", ORO])
		"tesoro":
			o.append(["Ricompensa: Reliquia + Frammenti", ORO])
		"altari":
			o.append(["Obiettivo: purifica i 3 Guardiani d'Altare", ORO])
		"assassinio":
			o.append(["Obiettivo: elimina il Bersaglio Prioritario", ORO])
		"difesa":
			o.append(["Obiettivo: resisti 16s e ottieni ricompensa", ORO])
		_:
			o.append(["Ricompensa: Scelta tra 3 carte + Frammenti", ORO])
	return o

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
	var tp: String = run.tipo(r)
	var T: Dictionary = run.TIPI.get(tp, run.TIPI.normale)
	var s: Dictionary = run.state[r]
	var muro: bool = run.sbarrati.get(c, false) or s.crollata or (tp == "segreta" and not run.secret_unlocked)
	var fatta: bool = s.cleared and not tp in ["forgia", "mercante", "santuario", "segreta"]
	var col := Color(0.55, 0.52, 0.62) if (muro or fatta) else Color(T.c)
	var q: Vector2 = run.cam.unproject_position(L.soglia(c, run.room) + Vector3(0, 2.2, 0))
	var nome: String = L.rooms[r].nome
	if not tutto:
		var a := Rect2(Vector2(90, 190), size - Vector2(180, 250))
		q = q.clamp(a.position, a.end)
		if q.x > size.x - 810 and q.y > size.y - 520:
			q = Vector2(size.x - 810, minf(q.y, size.y - 90))
		draw_circle(q, 24, FONDO)
		draw_arc(q, 24, 0, TAU, 28, col, 2.5, true)
		icona("s_lock" if muro or (tp == "trono" and run.rotti() < 3) else ("s_check" if fatta else T.i), q, 26, col)
		if not fatta and not muro:
			for i in int(T.get("s", 0)) if tp != "trono" else 0:
				icona("s_dot", q + Vector2((i - (int(T.s) - 1) * 0.5) * 13, 36), 10, PERICOLO)
		return
	var R := _righe_porta(c, r)
	var w := 460.0
	for x in R:
		w = maxf(w, UI.bold().get_string_size(x[0], 0, -1, UI.fs(20)).x + 56)
	var h := 62.0 + R.size() * 30
	var b := Rect2(Vector2(clampf(q.x - w * 0.5, 40, size.x - w - 40), clampf(q.y - h - 20, 140, size.y - h - 320)), Vector2(w, h))
	draw_rect(b, FONDO)
	draw_rect(Rect2(b.position, Vector2(w, 4)), col)
	icona("s_lock" if muro else T.i, b.position + Vector2(34, 32), 32, col)
	testo(b.position + Vector2(62, 41), nome, 25, col.lightened(0.35), 0, w - 76)
	for i in R.size():
		testo(b.position + Vector2(26, 76 + i * 30), R[i][0], 20, R[i][1])

func _pericoli_e_frecce() -> void:
	var qui: Vector2 = run.cam.unproject_position(run.player.global_position)
	for e in run.tokens:
		if is_instance_valid(e) and not e.dead and e.atk.has("hit") and e.atk.hit > e.atk.t and e.atk.a.has("proj"):
			draw_line(run.cam.unproject_position(e.global_position), qui, Color(PERICOLO, 0.7), 4, true)
	if run.boss or run.room < 0 or run.room >= run.layout.rooms.size() or run.vivi(run.room) > 4:
		return
	var a := Rect2(Vector2(380, 130), size - Vector2(1180, 330))
	for e in run.enemies:
		if e.dead or e.room != run.room:
			continue
		var q: Vector2 = run.cam.unproject_position(e.center())
		if Rect2(Vector2.ZERO, size).grow(-20).has_point(q):
			continue
		var v := (q - qui).normalized()
		var m := (qui + v * 410).clamp(a.position, a.end)
		draw_colored_polygon(PackedVector2Array([m + v * 24, m + v.orthogonal() * 14 - v * 8, m - v.orthogonal() * 14 - v * 8]), PERICOLO)
