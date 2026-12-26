extends RefCounted
## Forgia: un potere per ogni pulsante. Tre azioni che il giocatore fa gia' (attacco, schivata, abilita') x sei poteri, che salgono fino al livello 3.
const AZIONI := {
	"attacco": {"n": "Attacco", "d": "Ogni 4º colpo di fila", "b": ["attack"], "i": "skills/attack", "k": 1.0, "cd": 0.0},
	"schivata": {"n": "Schivata", "d": "Ogni schivata (all'ultimo istante vale doppio)", "b": ["dodge"], "i": "skills/dodge", "k": 0.9, "cd": 2.5},
	"abilita": {"n": "Abilità", "d": "Ogni volta che usi un'abilità", "b": ["skill1", "skill2", "skill3"], "i": "skills/bladedance", "k": 1.3, "cd": 0.5}}
const POTERI := {
	"scoppio": {"n": "Scoppio", "d": "un'esplosione ferisce e respinge chi è vicino", "i": "skills/b_crit", "c": "ff7ad0"},
	"lame": {"n": "Lame d'ombra", "d": "5 pugnali inseguono i nemici", "i": "skills/s_keen", "c": "b48cff"},
	"veleno": {"n": "Veleno", "d": "lasci una nube che avvelena", "i": "skills/v_cloud", "c": "66e05a"},
	"eco": {"n": "Eco", "d": "un tuo riflesso combatte per 3 secondi", "i": "skills/clone", "c": "7a8cff"},
	"sangue": {"n": "Sangue", "d": "recuperi un po' di vita", "i": "skills/b_bleed", "c": "ff5566"},
	"cenere": {"n": "Cenere", "d": "stordisci i nemici vicini (il Re subisce danni extra)", "i": "skills/smoke", "c": "d8cfe6"}}
const FORZA := [0.0, 1.0, 1.5, 2.1]
const ROMANI := ["", "I", "II", "III"]

var run: Run
var livelli := {}
var posti := {"attacco": "", "schivata": "", "abilita": ""}
var tempra := 1.0
var pausa := {}
var lampo := {"attacco": -9.0, "schivata": -9.0, "abilita": -9.0}
var usi := {}
var scritta_t := -9.0

func _init(r: Run) -> void:
	run = r

static func colore(id: String) -> Color:
	return Color(POTERI[id].c) if POTERI.has(id) else Color(0.6, 0.56, 0.68)
func ha(id: String) -> bool:
	return livelli.has(id)
func prendi(id: String, n := 1) -> void:
	livelli[id] = mini(int(livelli.get(id, 0)) + n, 3)
func dove(id: String) -> String:
	for a in posti:
		if posti[a] == id:
			return a
	return ""
## Se il potere era su un altro pulsante, i due si scambiano
func metti(a: String, id: String) -> void:
	var b := dove(id)
	if b == a:
		return
	if b != "":
		posti[b] = posti[a]
	posti[a] = id
func titolo(id: String) -> String:
	return "%s %s" % [POTERI[id].n, ROMANI[int(livelli.get(id, 1))]]
func nome(a: String) -> String:
	return "%s: %s" % [AZIONI[a].n, titolo(posti[a]) if posti[a] != "" else "vuoto"]
static func frase(a: String, id: String) -> String:
	return "%s: %s." % [AZIONI[a].d, POTERI[id].d]
## Poteri che si possono ancora prendere o migliorare
func offerti() -> Array:
	return POTERI.keys().filter(func(id): return int(livelli.get(id, 0)) < 3)

func evento(a: String, pos: Vector3, dir: Vector3, e: Enemy = null, doppio := false) -> void:
	var id: String = posti[a]
	var k := a + ("!" if doppio else "")
	if run.over or id == "" or float(pausa.get(k, -9.0)) > run.stat.t:
		return
	pausa[k] = run.stat.t + (0.5 if doppio else float(AZIONI[a].cd))
	lampo[a] = run.stat.t
	usi[a] = int(usi.get(a, 0)) + 1
	if run.stat.t - scritta_t > 1.2:
		scritta_t = run.stat.t
		run.popup(run.player.center() + Vector3(0, 1.3, 0), POTERI[id].n + ("  x2" if doppio else ""), colore(id).lightened(0.25), 0.9)
	_fai(id, AZIONI[a].k * FORZA[int(livelli.get(id, 1))] * tempra * (2.0 if doppio else 1.0), pos, dir, e)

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
					p.deal(x, 0.2 * k, o.duplicate())})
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
				p.deal(x, (1.3 if x.is_boss else 0.5) * k, o.duplicate())
				if not x.dead:
					x.stun(0.9)
