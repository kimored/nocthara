extends RefCounted
## Forgia delle tecniche. Una tecnica nasce con la sola FORMA, poi riceve un'ESSENZA e infine un COMPORTAMENTO: completa, diventa una super skill.
## Il giocatore ne porta al massimo due. Qui stanno i dati e che cosa succede ai nemici colpiti; i gesti sono in arti.gd.
const FORME := {
	"scatto": {"n": "Scatto", "d": "Attraversi i nemici con un taglio. Durante lo scatto non ti possono colpire.", "i": "skills/flashcut", "c": "8f8cff", "aim": "dir", "rng": 7.5, "rad": 1.5, "cd": 4.0, "k": 2.5},
	"pugnali": {"n": "Pugnali", "d": "Un ventaglio di 5 lame che trapassano i nemici, anche da lontano.", "i": "skills/knives", "c": "b48cff", "aim": "dir", "rng": 12.0, "rad": 0.4, "cd": 3.6, "k": 1.25},
	"esplosione": {"n": "Esplosione", "d": "Lanci una carica che scoppia e respinge tutto il gruppo.", "i": "skills/smoke", "c": "ff9ad8", "aim": "ground", "rng": 7.0, "rad": 3.1, "cd": 4.6, "k": 2.3},
	"danza": {"n": "Danza", "d": "Un vortice di 5 fendenti tutto intorno a te, mentre ti muovi.", "i": "skills/bladedance", "c": "d9baff", "aim": "self", "rng": 3.2, "rad": 3.2, "cd": 5.4, "k": 0.85}}
const ESSENZE := {
	"veleno": {"n": "Veleno", "di": "del Veleno", "d": "avvelena chi colpisce; a tecnica completa lascia una nube", "i": "skills/v_cloud", "c": "66e05a"},
	"ombra": {"n": "Ombra", "di": "d'Ombra", "d": "un riflesso colpisce; a tecnica completa lascia un taglio incrociato", "i": "skills/clone", "c": "8a5cff"},
	"fulmine": {"n": "Fulmine", "di": "della Folgore", "d": "stordisce e salta sui nemici; a tecnica completa genera una croce di saette", "i": "skills/b_crit", "c": "62d8ff"},
	"sangue": {"n": "Sangue", "di": "di Sangue", "d": "fa sanguinare e ti cura; a tecnica completa attira i nemici vicini", "i": "skills/b_bleed", "c": "ff5566"}}
const COMP := {
	"insegue": {"n": "Inseguimento", "s": "Caccia", "d": "dai nemici colpiti partono lame che inseguono gli altri", "i": "skills/s_keen", "c": "ffd36a"},
	"duplica": {"n": "Duplicazione", "s": "Eco", "d": "un attimo dopo la tecnica si ripete da sola", "i": "skills/b_twin", "c": "9fd8ff"},
	"detona": {"n": "Detonazione", "s": "Rovina", "d": "i nemici colpiti esplodono poco dopo", "i": "skills/v_burst", "c": "ff9a4a"},
	"persiste": {"n": "Persistenza", "s": "Dominio", "d": "il terreno colpito resta pericoloso per 4 secondi", "i": "skills/dominion", "c": "c08cff"},
	"catena": {"n": "Reazione a catena", "s": "Contagio", "d": "chi muore esplode e contagia i vicini", "i": "skills/v_spread", "c": "ff5cc8", "raro": true}}
## Due essenze diverse sullo stesso nemico entro 5 secondi
const REAZIONI := {"fulmine+veleno": "Tossina instabile", "ombra+veleno": "Peste nera", "sangue+veleno": "Sangue marcio", "fulmine+ombra": "Tempesta oscura", "fulmine+sangue": "Cuore in tumulto", "ombra+sangue": "Patto di sangue"}
const PEZZI := {"f": ["Forma", FORME], "e": ["Essenza", ESSENZE], "c": ["Comportamento", COMP]}

const Discipline := preload("res://scripts/vivo/disciplina.gd")

var run: Run
var T := []  ## al massimo due: {f, e, c, k, cd, usi, colpiti, lampo}
var lancio := [{}, {}]  ## che cosa ha gia' fatto l'ultimo uso di ogni tecnica
var reazioni := 0
var popup_t := -9.0

func _init(r: Run) -> void:
	run = r

# ---------------------------------------------------------------- composizione
func aggiungi(forma: String) -> void:
	T.append({"f": forma, "e": "", "c": "", "k": 1.0, "cd": 1.0, "usi": 0, "colpiti": 0, "lampo": -9.0})
	aggiorna()
func completa(i: int) -> bool:
	return i < T.size() and T[i].e != "" and T[i].c != ""
func forma(id: String) -> Dictionary:
	return Discipline.forma(run.disciplina, id, FORME[id])

func nome(i: int) -> String:
	var t: Dictionary = T[i]
	if completa(i):
		return "%s %s" % [forma(t.f).n, ESSENZE[t.e].di]
	return forma(t.f).n + (" " + ESSENZE[t.e].di if t.e != "" else "") + (" + " + COMP[t.c].n if t.c != "" else "")
func colore(i: int) -> Color:
	return Color(ESSENZE[T[i].e].c if T[i].e != "" else forma(T[i].f).c)
func frase(i: int) -> String:
	var t: Dictionary = T[i]
	var s: String = forma(t.f).d
	if t.e != "":
		s += " %s: %s." % [ESSENZE[t.e].n, ESSENZE[t.e].d]
	if t.c != "":
		s += " %s: %s." % [COMP[t.c].n, COMP[t.c].d]
	return s
## Primo pezzo che manca: [tecnica, "e"/"c"/"f"], oppure [] se non manca niente
func manca() -> Array:
	for i in T.size():
		for q in ["e", "c"]:
			if T[i][q] == "":
				return [i, q]
	return [T.size(), "f"] if T.size() < 2 else []
func monta(i: int, q: String, id: String) -> void:
	if q == "f":
		aggiungi(id)
	else:
		T[i][q] = id
		aggiorna()
func scambia(q: String) -> void:
	var x = T[0][q]
	T[0][q] = T[1][q]
	T[1][q] = x
	aggiorna()
## Pulsanti: compaiono solo quelli che servono
func aggiorna() -> void:
	var L := ["", "", ""]
	for i in T.size():
		L[i] = "tec%d" % i
		DB.skills["tec%d" % i].aim = forma(T[i].f).aim
	Profile.d.load = L
	Profile.d.ult = ""
	if is_instance_valid(Game.hud) and Game.hud.touch:
		Game.hud.refresh()
		Game.hud.touch.refresh()
		for g in [Game.hud.icons, Game.hud.touch.btn.values()]:
			for ic in g:
				if ic.id.begins_with("tec"):
					ic.ic.texture = UI.tex(forma(T[int(ic.id.substr(3))].f).i)
				elif ic.id == "attack" and run.disciplina != "lame":
					ic.ic.texture = UI.tex(Discipline.STILI[run.disciplina].i)
func potenza(i: int) -> float:
	return float(T[i].k) * (1.35 if completa(i) else 1.0)
func raggio(i: int) -> float:
	return float(forma(T[i].f).rad) * (1.15 if completa(i) else 1.0)
func attesa(i: int) -> float:
	return float(forma(T[i].f).cd) * float(T[i].cd) * run.ricarica()

# ---------------------------------------------------------------- effetti
func via(i: int) -> Dictionary:
	return {"via": ["tec%d" % i], "d": 1}
const DOPO := {"src": "proc", "type": "shadow", "d": 1, "via": ["forgia"], "nocrit": true}

func inizia(i: int) -> void:
	T[i].usi += 1
	T[i].lampo = run.stat.t
	lancio[i] = {"visti": {}, "saette": 0, "ombre": 0, "cura": 0, "detona": 0, "insegue": false, "reaz": 0, "firma": false}
	if completa(i):
		var p := run.player
		VFX.ring(p.global_position, 2.6, colore(i), 0.35)
		run.popup(p.center() + Vector3(0, 1.3, 0), nome(i), colore(i).lightened(0.3), 1.05)

## La copia della duplicazione puo' colpire di nuovo gli stessi nemici con l'essenza
func inizia_eco(i: int) -> void:
	lancio[i].visti = {}
	lancio[i].saette = 2
	lancio[i].ombre = 2
	if T[i].f == "scatto" or T[i].f == "danza":
		VFX.ghost(run.player.rig, colore(i), 0.5)

## Un nemico colpito direttamente dalla tecnica i (arriva da arti.gd attraverso gli eventi del giocatore)
func colpo(i: int, e: Enemy) -> void:
	if i >= T.size() or not lancio[i].has("visti"):
		return
	var L: Dictionary = lancio[i]
	if L.visti.has(e.get_instance_id()):
		return
	L.visti[e.get_instance_id()] = true
	var t: Dictionary = T[i]
	t.colpiti += 1
	var c := colore(i)
	var k := potenza(i)
	var q := e.global_position
	if t.e != "":
		segna(e, t.e, L, k)
		essenza(e, t.e, L, k)
	if completa(i) and not L.firma:
		L.firma = true
		firma(i, e, q, k)
	match t.c:
		"insegue":
			if not L.insegue:
				L.insegue = true
				run.swarm.volley(e.center(), 5, 0.5 * k, DOPO.merged({"via": ["forgia", "ess_" + t.e]}, true), c)
		"detona":
			if L.detona < 3:
				L.detona += 1
				VFX.ring(q, 1.3, c, 0.7)
				dopo(0.7, func():
					var x := e.global_position if is_instance_valid(e) and not e.dead else q
					scoppio(x, 2.3, 1.0 * k, c, t.e, L))
		"catena":
			e.set_meta("catena", [i, run.stat.t + 6.0])
	if e.dead:
		morto(e)

## Una firma elementale per lancio: effetti diversi, non un semplice cambio colore.
func firma(i: int, e: Enemy, q: Vector3, k: float) -> void:
	var c := colore(i)
	match T[i].e:
		"veleno":
			# Nube che resta nell'area: due pulsazioni, anche quando ti allontani.
			VFX.field(q, 2.6, Color(c, 0.4), 2.1)
			run.player.skills.fields.append({"pos": q, "r": 2.6, "t": 2.05, "tick": 0.65, "every": 0.7, "fn": func(_f):
				VFX.burst("poison", q + Vector3.UP * 0.4, Vector3.UP, c, 0.8)
				for x in vicini(q, 2.6):
					if not run.layout.muro(q, x.global_position):
						run.player.poison(x, 1)})
		"ombra":
			# Il riflesso torna sul punto del primo impatto con un taglio incrociato.
			VFX.ghost(run.player.rig, c, 0.38)
			dopo(0.35, func():
				VFX.slash(q + Vector3.UP * 0.8, 0.7, 2.5, 180, 0.4, false, c, 0.3)
				VFX.slash(q + Vector3.UP * 0.8, 2.3, 2.5, 180, -0.4, true, c, 0.3)
				for x in vicini(q, 2.5):
					if not run.layout.muro(q, x.global_position):
						run.player.deal(x, 0.55 * k, DOPO.duplicate()))
		"fulmine":
			# Una croce di saette in quattro direzioni, colpisce chi si allinea.
			var punti := []
			for j in 4:
				var d := Vector3.FORWARD.rotated(Vector3.UP, j * PI * 0.5)
				var a: Vector3 = run.ray_floor(q, d, 4.5)
				punti.append(a)
				VFX.beam(q + Vector3.UP * 0.6, a + Vector3.UP * 0.6, 0.23, c, 0.3)
			for x in vicini(q, 4.5):
				if punti.any(func(a): return Geometry3D.get_closest_point_to_segment(x.global_position, q, a).distance_to(x.global_position) < 0.55 + x.radius) and not run.layout.muro(q, x.global_position):
					run.player.deal(x, 0.4 * k, DOPO.duplicate())
		"sangue":
			# Filamenti verso il centro: comprime i gruppi, senza spostare i boss.
			VFX.ring(q, 3.2, c, 0.5)
			var n := 0
			for x in vicini(q, 3.2):
				if n >= 5 or x == e or x.is_boss or run.layout.muro(q, x.global_position):
					continue
				n += 1
				VFX.beam(x.center(), q + Vector3.UP * 0.5, 0.12, c, 0.28)
				x.knock = (q - x.global_position).limit_length(1.0) * 7.0
				x.add_status("bleed", 3.0, {"dps": run.player.s.atk * 0.16 * k})

## La morte di un contagiato (qualunque sia la causa) esplode e passa il contagio
func morto(e: Enemy) -> void:
	if not e.has_meta("catena"):
		return
	var m: Array = e.get_meta("catena")
	e.remove_meta("catena")
	if m[1] < run.stat.t or m[0] >= T.size() or run.stat.t - float(run.get_meta("catena_t", -9.0)) < 0.09:
		return
	run.set_meta("catena_t", run.stat.t)
	var q := e.global_position
	var i: int = m[0]
	dopo(0.12, func():
		scoppio(q, 2.8, 1.1 * potenza(i), Color(COMP.catena.c), T[i].e, lancio[i])
		for x in vicini(q, 2.8):
			x.set_meta("catena", [i, run.stat.t + 6.0]))

func dopo(t: float, f: Callable) -> void:
	run.player.skills.fields.append({"pos": run.player.global_position, "r": 0.0, "t": t + 0.02, "tick": t, "every": 99.0, "fn": func(_f): f.call()})

## Come Player.area, ma non rompe casse e urne: quelle si rompono solo se le colpisci tu.
func vicini(q: Vector3, r: float) -> Array:
	return run.near_enemies(q, r).filter(func(e): return not e.dead and not e.untargetable and e.flat_to(q).length() < r + e.radius)

func scoppio(q: Vector3, r: float, k: float, c: Color, ess: String, L: Dictionary) -> void:
	VFX.ring(q, r, c)
	VFX.fx("blast", q, Vector3.FORWARD, r / 3.0)
	VFX.burst("magic", q + Vector3(0, 0.6, 0), Vector3.UP, c, 1.2)
	Audio.play("blast", q, randf_range(0.95, 1.2))
	for e in vicini(q, r):
		run.player.deal(e, k, DOPO.merged({"kb": 3.0}))
		if ess != "" and not e.dead:
			essenza(e, ess, L, k * 0.6)

func segna(e: Enemy, ess: String, L: Dictionary, k: float) -> void:
	var m: Array = e.get_meta("segno", ["", -9.0])
	if m[0] == "" or m[0] == ess or run.stat.t - m[1] > 5.0:
		e.set_meta("segno", [ess, run.stat.t])
		return
	e.remove_meta("segno")
	if L.reaz >= 3:
		return
	L.reaz += 1
	reazioni += 1
	var ab := [m[0], ess]
	ab.sort()
	var q := e.global_position
	var c := Color(ESSENZE[m[0]].c).lerp(Color(ESSENZE[ess].c), 0.5).lightened(0.2)
	if run.stat.t - popup_t > 0.8:
		popup_t = run.stat.t
		run.popup(e.center() + Vector3(0, 1.0, 0), REAZIONI["+".join(ab)] + "!", c, 1.2)
		VFX.hitstop(50, true)
	dopo(0.1, func():
		scoppio(q, 2.8, 1.5 * k, c, ab[0], L)
		for x in vicini(q, 2.8):
			essenza(x, ab[1], L, k * 0.5))

func essenza(e: Enemy, ess: String, L: Dictionary, k: float) -> void:
	var p := run.player
	if not ESSENZE.has(ess) or not is_instance_valid(e) or e.dead:
		return
	var c := Color(ESSENZE[ess].c)
	match ess:
		"veleno":
			p.poison(e, 3)
			VFX.burst("poison", e.center(), Vector3.UP, null, 0.8)
		"ombra":
			if L.ombre < 5:
				L.ombre += 1
				dopo(0.22 + 0.06 * L.ombre, func(): p.skills.phantom(e, 0.75 * k, DOPO.duplicate()))
		"fulmine":
			e.stun(0.5)
			if L.saette < 4:
				L.saette += 1
				var n := 0
				for x in vicini(e.global_position, 4.5):
					if x != e and n < 2:
						n += 1
						VFX.beam(e.center(), x.center(), 0.3, c, 0.22)
						p.deal(x, 0.45 * k, DOPO.duplicate())
						x.stun(0.25)
				if n == 0:
					p.deal(e, 0.5 * k, DOPO.duplicate())
					VFX.flare(e.center(), 1.1, c, 0.14)
		"sangue":
			e.add_status("bleed", 4.0, {"dps": p.s.atk * 0.22 * k})
			if L.cura < 5:
				L.cura += 1
				p.heal(p.max_hp * 0.011)
				if L.cura == 1:
					VFX.burst("heal", p.center(), Vector3.UP, null, 0.7)

## Terreno che resta pericoloso: un cerchio o una striscia di cerchi
func terreno(i: int, punti: Array) -> void:
	var c := colore(i)
	var k := potenza(i)
	var ess: String = T[i].e
	var L: Dictionary = lancio[i]
	for q: Vector3 in punti:
		VFX.field(q, 2.2, Color(c.r * 0.5, c.g * 0.5, c.b * 0.5), 4.0)
	run.player.skills.fields.append({"pos": punti[0], "r": 2.2, "t": 4.0, "tick": 0.3, "every": 0.6, "fn": func(_f):
		var gia := {}
		for q: Vector3 in punti:
			for e in vicini(q, 2.2):
				if gia.has(e):
					continue
				gia[e] = true
				run.player.deal(e, 0.3 * k, DOPO.duplicate())
				if ess != "" and randf() < 0.4:
					L.saette = mini(L.saette, 3)
					L.ombre = mini(L.ombre, 4)
					essenza(e, ess, L, k * 0.4)})

# ---------------------------------------------------------------- che cosa puo' uscire
const MIGLIORIE := {
	"forza": {"n": "Affilata", "i": "skills/b_dmg", "c": "ffb050"},
	"fretta": {"n": "Rapida", "i": "skills/s_cdr", "c": "62c8ff"},
	"vita": {"n": "Tempra", "d": "La tua vita massima sale del 15% e recuperi quella quantità.", "i": "s_star", "c": "7fe08a"}}
## Fino a tre proposte: {tipo, i, id}
func offerta(rng: RandomNumberGenerator) -> Array:
	var m := manca()
	var o := []
	if m.is_empty():
		for i in T.size():
			o.append({"tipo": "forza", "i": i})
			o.append({"tipo": "fretta", "i": i})
		o.append({"tipo": "vita", "i": 0})
	else:
		for id in PEZZI[m[1]][1]:
			if T.any(func(t): return t[m[1]] == id) or (id == "catena" and rng.randf() < 0.45):
				continue
			o.append({"tipo": m[1], "i": m[0], "id": id})
	for i in range(o.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var x = o[i]
		o[i] = o[j]
		o[j] = x
	return o.slice(0, 3)
## Vero se con questa scelta la tecnica e' diventata completa
func prendi(q: Dictionary) -> bool:
	match q.tipo:
		"forza":
			T[q.i].k *= 1.25
		"fretta":
			T[q.i].cd *= 0.8
		"vita":
			run.tempra += 0.15
			run._poteri()
			run.player.heal(run.player.max_hp * 0.15)
		_:
			var prima := completa(q.i)
			monta(q.i, q.tipo, q.id)
			return completa(q.i) and not prima
	return false
func carta(q: Dictionary) -> Dictionary:
	if MIGLIORIE.has(q.tipo):
		var M: Dictionary = MIGLIORIE[q.tipo]
		var d: String = M.get("d", "%s fa il 25%% di danni in più." % nome(q.i) if q.tipo == "forza" else "%s si ricarica il 20%% più in fretta." % nome(q.i))
		return {"t": M.n, "r": d, "i": M.i, "c": M.c}
	var P: Dictionary = forma(q.id) if q.tipo == "f" else PEZZI[q.tipo][1][q.id]
	var alto: Callable = func(s: String): return s.substr(0, 1).to_upper() + s.substr(1)
	if q.tipo == "f":
		return {"t": P.n, "righe": [[P.d, UI.TXT], ["Pulsante nuovo, ricarica %d secondi" % roundi(P.cd), Color("65e6ed")]], "i": P.i, "c": P.c}
	var righe := [[alto.call(P.d) + ".", UI.TXT]]
	var prova: Dictionary = T[q.i].duplicate()
	prova[q.tipo] = q.id
	if prova.e != "" and prova.c != "":
		righe.append(["Nasce la super skill:\n%s %s" % [forma(prova.f).n, ESSENZE[prova.e].di], Color("ffd36a")])
	else:
		righe.append(["Diventa: %s %s" % [forma(prova.f).n, ESSENZE[prova.e].di if prova.e != "" else "+ " + COMP[prova.c].n], Color("65e6ed")])
	if q.tipo == "e" and T.size() == 2 and T[1 - q.i].e != "":
		var ab := [q.id, T[1 - q.i].e]
		ab.sort()
		righe.append(["Reagisce con %s:\n%s" % [ESSENZE[T[1 - q.i].e].n, REAZIONI["+".join(ab)]], Color("ff9ad8")])
	return {"t": P.n + ("  (raro)" if P.get("raro", false) else ""), "righe": righe, "i": P.i, "c": P.c}
