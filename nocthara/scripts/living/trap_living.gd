extends Trap
## Trappola di stanza: scatta solo mentre la stanza e' viva e il giocatore e' dentro, e ferisce anche i nemici.
## "pigre": dormono finche' l'allerta del Custode non sale.
const PER := {"spikes": 2.8, "fire": 3.1, "void": 3.4}
var stanza := -1
var pigra := false
var presi := {}

static func crea(k: String, r: int, off: float, dorme: bool) -> Trap:
	var n: Trap = load("res://scripts/living/trap_living.gd").new()
	n.kind = k
	n.t = 1.4 + off
	n.per = PER[k]
	n.stanza = r
	n.pigra = dorme
	n.add_child(Mats.prop("spikebase", {"bright": 1.0 if k == "spikes" else 0.55}))
	if k == "spikes":
		n.sp = Mats.prop("spikes", {"occlude": 0.0})
		n.sp.position.y = -0.85
		n.add_child(n.sp)
	return n

func viva() -> bool:
	var r = Run.cur
	return r.room == stanza and not r.state[stanza].cleared and (r.lotta == stanza or r.state[stanza].sveglia) and (not pigra or r.livello_allerta() >= 1)
## Per il pulsante consigliato: sta per colpire chi ci sta sopra
func minaccia(q: Vector3) -> bool:
	return phase == 1 and t < 0.38 and maxf(absf(q.x - global_position.x), absf(q.z - global_position.z)) < 1.3

func _physics_process(dt: float) -> void:
	if phase == 0 and not viva():
		return
	var era := phase
	var h0 := hot
	var p := Run.cur.player
	var danni := p.dmg_taken
	super(dt)
	if p.dmg_taken > danni:
		Run.cur.stat["trappole"] = int(Run.cur.stat.get("trappole", 0)) + 1
	if era == 0 and phase == 1:
		presi.clear()
	if phase == 0 and era == 2:
		t /= [1.0, 1.0, 1.25, 1.5][Run.cur.livello_allerta()]
	if hot > 0 or (h0 > 0 and phase == 2):
		for e in Run.cur.near_enemies(global_position, 1.5):
			if e.dead or e.is_boss or e.untargetable or presi.has(e.get_instance_id()):
				continue
			var d: Vector3 = e.global_position - global_position
			if maxf(absf(d.x), absf(d.z)) < 1.25:
				presi[e.get_instance_id()] = true
				Run.cur.stat["trappole_nemici"] = int(Run.cur.stat.get("trappole_nemici", 0)) + 1
				p.deal(e, 0, {"flat": e.max_hp * 0.3, "src": "burst", "type": "shadow", "nocrit": true, "d": 1, "via": ["trappola"], "kb": 2.0})
				if kind == "fire" and not e.dead:
					e.add_status("bleed", 2.0, {"dps": p.s.atk * 0.3})
				elif kind == "void" and not e.dead:
					e.stun(0.6)
