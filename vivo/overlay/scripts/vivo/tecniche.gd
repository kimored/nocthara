extends RefCounted
## Forgia delle tecniche: 6 inneschi (QUANDO) x 6 essenze (COSA). Una tecnica = un innesco + un'essenza, al massimo tre insieme.
## Nessun tasto nuovo: gli inneschi sono cose che il giocatore gia' fa con i pulsanti esistenti.
const INNESCHI := {
	"quarto": {"n": "Quarto colpo", "d": "Quando il 4º colpo di fila va a segno", "i": "skills/b_combo", "k": 1.0, "cd": 0.0},
	"scatto": {"n": "Scatto", "d": "Quando schivi, nel punto che lasci", "i": "skills/dodge", "k": 0.8, "cd": 2.5},
	"perfetta": {"n": "Schivata perfetta", "d": "Quando schivi un attacco all'ultimo istante", "i": "skills/s_perfect", "k": 2.0, "cd": 0.5},
	"spalle": {"n": "Alle spalle", "d": "Quando colpisci un nemico da dietro", "i": "skills/b_back", "k": 1.0, "cd": 2.5},
	"abilita": {"n": "Abilità", "d": "Quando usi un'abilità", "i": "skills/s_cdr", "k": 1.3, "cd": 0.5},
	"contro": {"n": "Contrattacco", "d": "Quando colpisci un nemico che sta per attaccare", "i": "skills/b_exec", "k": 1.3, "cd": 2.0}}
const ESSENZE := {
	"lame": {"n": "Lame d'ombra", "d": "5 pugnali cercano i nemici vicini", "i": "skills/b_rain", "c": "b48cff"},
	"veleno": {"n": "Veleno", "d": "una nube avvelena chi la attraversa", "i": "skills/v_cloud", "c": "66e05a"},
	"eco": {"n": "Eco", "d": "un riflesso copia i tuoi colpi per 3 secondi", "i": "skills/clone", "c": "7a5cff"},
	"scoppio": {"n": "Scoppio", "d": "un'esplosione respinge e ferisce chi è vicino", "i": "skills/v_burst", "c": "ff7ad0"},
	"sangue": {"n": "Sangue", "d": "recuperi un po' di vita", "i": "skills/v_leech", "c": "ff5566"},
	"cenere": {"n": "Cenere", "d": "i nemici vicini restano storditi (il Re subisce più danni)", "i": "skills/smoke", "c": "c9c2d6"}}
const POSTI := 3

var run: Run
var avute := []
var posti := []
var tempra := 1.0
var pausa := {}
var lampo := [-9.0, -9.0, -9.0]
var usi := {}

func _init(r: Run) -> void:
	run = r
	for i in POSTI:
		posti.append({"t": "", "e": ""})

static func dati(id: String) -> Dictionary:
	return INNESCHI[id] if INNESCHI.has(id) else ESSENZE[id]
static func innesco(id: String) -> bool:
	return INNESCHI.has(id)
static func colore(id: String) -> Color:
	return Color(ESSENZE[id].c) if ESSENZE.has(id) else Color("ffd36a")

func prendi(id: String) -> void:
	if not id in avute:
		avute.append(id)
	completa()

## Mette da solo i componenti liberi nei posti incompleti: chi non vuole pensarci puo' premere subito "Fatto"
func completa() -> void:
	for id in avute:
		if posto_di(id) >= 0:
			continue
		var k := "t" if innesco(id) else "e"
		var o := "e" if k == "t" else "t"
		var meglio := -1
		for i in POSTI:
			if posti[i][k] == "" and (meglio < 0 or (posti[i][o] != "" and posti[meglio][o] == "")):
				meglio = i
		if meglio >= 0:
			posti[meglio][k] = id
func posto_di(id: String) -> int:
	var k := "t" if innesco(id) else "e"
	for i in POSTI:
		if posti[i][k] == id:
			return i
	return -1
## Mette un componente in un posto; se era gia' usato altrove i due posti si scambiano
func metti(i: int, id: String) -> void:
	var k := "t" if innesco(id) else "e"
	var j := posto_di(id)
	if j == i:
		return
	if j >= 0:
		posti[j][k] = posti[i][k]
	posti[i][k] = id
func intera(i: int) -> bool:
	return posti[i].t != "" and posti[i].e != ""
func nome(i: int) -> String:
	var q: Dictionary = posti[i]
	return "%s  >  %s" % [INNESCHI[q.t].n if q.t != "" else "?", ESSENZE[q.e].n if q.e != "" else "?"]
func frase(i: int) -> String:
	if not intera(i):
		return "Tecnica incompleta: serve un innesco e un'essenza."
	return "%s, %s." % [INNESCHI[posti[i].t].d, ESSENZE[posti[i].e].d]
func mancanti(innesc) -> Array:
	var o := []
	for id in (INNESCHI.keys() + ESSENZE.keys() if innesc == null else (INNESCHI.keys() if innesc else ESSENZE.keys())):
		if not id in avute:
			o.append(id)
	return o

func evento(k: String, pos: Vector3, dir: Vector3, e: Enemy = null) -> void:
	if run.over or float(pausa.get(k, -9.0)) > run.stat.t:
		return
	for i in POSTI:
		if posti[i].t == k and intera(i):
			pausa[k] = run.stat.t + INNESCHI[k].cd
			lampo[i] = run.stat.t
			var n := nome(i)
			usi[n] = int(usi.get(n, 0)) + 1
			_fai(posti[i].e, INNESCHI[k].k * tempra, pos, dir, e)
			return

func _fai(id: String, k: float, pos: Vector3, _dir: Vector3, e: Enemy) -> void:
	var p := run.player
	var c := colore(id)
	var o := {"src": "proc", "type": "shadow", "d": 1, "via": ["forgia"]}
	match id:
		"lame":
			run.swarm.volley(pos + Vector3.UP, 5, 0.42 * k, o, c, e if is_instance_valid(e) and not e.dead else null)
		"veleno":
			VFX.field(pos, 2.6, Color(0.13, 0.5, 0.32), 3.0)
			p.skills.fields.append({"pos": pos, "r": 2.6, "t": 3.0, "tick": 0.05, "every": 0.6, "fn": func(_f):
				for x in p.area(pos, 2.6):
					p.poison(x, 1)
					p.deal(x, 0.16 * k, o.duplicate())})
		"eco":
			p.skills.shade(3.0, 0.5 * k, true)
		"scoppio":
			o.kb = 5
			p.skills.blast(pos, 3.0, 1.15 * k, c, "proc", o)
		"sangue":
			p.heal(p.max_hp * 0.022 * k)
			VFX.burst("heal", p.center(), Vector3.UP, null, 0.8)
		"cenere":
			VFX.burst("smoke", pos + Vector3(0, 0.4, 0), Vector3.UP, null, 2.0)
			VFX.ring(pos, 3.2, c)
			for x in p.area(pos, 3.2):
				p.deal(x, (1.3 if x.is_boss else 0.4) * k, o.duplicate())
				if not x.dead:
					x.stun(0.9)
