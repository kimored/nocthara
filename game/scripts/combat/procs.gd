class_name Procs extends RefCounted
## Reazioni a eventi guidate dai dati (data/procs.json). Attive se il giocatore possiede la statistica "p_<id>" (albero, oggetti, leggendari).
## Protezioni: profondità massima, coefficiente per fonte, recupero interno, una regola non si alimenta da sola, coda distribuita sui fotogrammi.
var p: Player
var rules := {}  ## evento -> [[id, dati, valore]]
var icd := {}
var q := []
var later_ := []
var now := 0.0
var stat := {"fired": 0, "deep": 0, "over": 0}

func _init(pl: Player) -> void:
	p = pl

func rebuild() -> void:
	rules = {}
	for id in DB.procs:
		var v: float = p.s.get("p_" + id, 0.0)
		if v > 0:
			for ev in DB.procs[id].on:
				if not rules.has(ev):
					rules[ev] = []
				rules[ev].append([id, DB.procs[id], v])

## c: {e, src, d (profondità), via (regole già passate), pc (coefficiente), pos, dir}
func fire(ev: String, c := {}) -> void:
	if not rules.has(ev):
		return
	var B: Dictionary = DB.bal.proc
	var dep: int = c.get("d", 0)
	if dep >= int(B.depth):
		stat.deep += 1
		return
	var e: Enemy = c.get("e")
	for r in rules[ev]:
		var D: Dictionary = r[1]
		if r[0] in c.get("via", []) or icd.get(r[0], 0.0) > now or (D.has("src") and not c.get("src", "") in D.src):
			continue
		if D.has("st") and (e == null or not e.st.has(D.st)):
			continue
		if randf() > (D.ch + D.get("chv", 0.0) * (r[2] - 1)) * c.get("pc", 1.0) * (1.0 + p.s.get("pch", 0.0)):
			continue
		icd[r[0]] = now + D.icd
		stat.fired += 1
		var x := {"id": r[0], "a": D.get("a", {}), "v": r[2], "e": e, "pos": c.get("pos", p.global_position), "dir": c.get("dir", p.aim), "d": dep + 1, "via": c.get("via", []) + [r[0]]}
		if q.size() < int(B.queue):
			q.append([D.do, x])
		else:  # coda piena: il danno resta, l'effetto visivo si riduce al minimo
			stat.over += 1
			_exec(D.do, x, 0)

func later(t: float, f: Callable) -> void:
	later_.append([now + t, f])

func tick(dt: float) -> void:
	now += dt
	for i in mini(q.size(), int(DB.bal.proc.per_tick)):
		var x: Array = q.pop_front()
		_exec(x[0], x[1], 1)
	if later_.size():
		var L := later_
		later_ = []
		for x in L:
			if x[0] <= now:
				x[1].call()
			else:
				later_.append(x)

func _exec(k: String, x: Dictionary, pri: int) -> void:
	var old := VFX.pri
	VFX.pri = mini(old, pri)
	call("_" + k, x, x.a)
	VFX.pri = old

func opts(x: Dictionary, o := {}) -> Dictionary:
	o.merge({"src": "proc", "type": "shadow", "d": x.d, "via": x.via})
	return o
func mul(x: Dictionary) -> float:
	return (x.a.get("mult", 0.0) + x.a.get("mv", 0.0) * (x.v - 1)) * (1.0 + p.s.get("proc", 0.0)) * DB.bal.proc.dmg
func col(x: Dictionary) -> Color:
	return Color(x.a.col) if x.a.has("col") else p.trail_col()
func target(x: Dictionary, r := 7.0) -> Enemy:
	if is_instance_valid(x.e) and not x.e.dead:
		return x.e
	return p.nearest(x.pos, r)

# ---------------------------------------------------------------- effetti
func _daggers(x: Dictionary, a: Dictionary) -> void:
	var n := int(a.n + a.get("nv", 0) * (x.v - 1))
	Run.cur.swarm.volley(p.center() if not a.has("at") else x.pos + Vector3.UP, n, mul(x), opts(x, {"poison": a.get("poison", 0)}), col(x), target(x, 11))
func _echo(x: Dictionary, _a: Dictionary) -> void:
	var e := target(x, 6)
	if e:
		later(.07, func(): p.skills.phantom(e, mul(x), opts(x)))
func _hops(x: Dictionary, a: Dictionary) -> void:
	var hit := []
	for i in int(a.n):
		later(.05 + i * .065, func():
			var e := p.nearest(p.global_position, 9, Vector3.ZERO, 360, hit)
			if not e and hit.size():
				hit.clear()
				e = p.nearest(p.global_position, 9)
			if e:
				hit.append(e)
				p.skills.phantom(e, mul(x), opts(x)))
func _clone(x: Dictionary, a: Dictionary) -> void:
	p.skills.shade(a.t, a.mult * (1.0 + p.s.get("proc", 0.0)), true)
func _blast(x: Dictionary, a: Dictionary) -> void:
	var o := opts(x, {"kb": a.get("kb", 3)})
	if a.has("type"):
		o.type = a.type
	p.skills.blast(x.pos, a.r, mul(x), col(x), "proc", o)
	if a.has("poison"):
		for e in p.area(x.pos, a.r):
			p.poison(e, a.poison)
func _bleed(x: Dictionary, a: Dictionary) -> void:
	VFX.ring(x.pos, a.r, Color(1, .1, .12), .35)
	for e in p.area(x.pos, a.r):
		e.add_status("bleed", 4.0, {"dps": p.s.atk * .28})
func _extra(x: Dictionary, _a: Dictionary) -> void:
	later(.06, func():
		if is_instance_valid(x.e) and not x.e.dead:
			VFX.slash(x.e.center(), randf() * TAU, 1.7, 170, randf_range(-1.2, 1.2), false, p.trail_col(), .18)
			p.deal(x.e, mul(x), opts(x, {"type": "phys"})))
func _wave(x: Dictionary, _a: Dictionary) -> void:
	p.skills.wave(p.aim, mul(x), opts(x))
func _dance(x: Dictionary, a: Dictionary) -> void:
	p.skills.whirl({"n": int(a.n), "every": .1, "r": 3.0, "mult": mul(x), "o": opts(x, {"type": "phys"})})
func _energy(_x: Dictionary, a: Dictionary) -> void:
	p.regen_energy(a.n)
func _heal(x: Dictionary, a: Dictionary) -> void:
	p.heal(p.max_hp * (a.n + a.get("nv", 0.0) * (x.v - 1)))
func _cdr(_x: Dictionary, a: Dictionary) -> void:
	p.reduce_cds(a.t)
func _dash(_x: Dictionary, _a: Dictionary) -> void:
	p.restore_dash()
func _buff(_x: Dictionary, a: Dictionary) -> void:
	p.buff(a.k, a.t)
func _reset(_x: Dictionary, a: Dictionary) -> void:
	var L := p.cds.keys().filter(func(k): return not k.begins_with("pot") and not DB.skills[k].get("ult", false))
	if L.is_empty():
		return
	if not a.get("all", 0):
		L = [L.pick_random()]
	for k in L:
		p.cds.erase(k)
	Audio.ui("ready", -4)
	VFX.ring(p.global_position, 2.4, Color(.8, .7, 1), .3)
