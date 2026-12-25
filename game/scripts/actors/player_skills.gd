class_name PlayerSkills extends RefCounted
## Logica delle abilità. I valori stanno in data/skills.json; qui solo il comportamento.
const V := Color(.5, .22, 1)
var p: Player
var fields := []  ## aree attive: {pos,r,t,tick,every,fn}
var whirls := []  ## vortici in corso {n, t, every, r, mult, o}: proseguono anche se il giocatore fa altro

func _init(pl: Player) -> void:
	p = pl
func val(id: String) -> Dictionary:
	return DB.skill_val(id, maxi(Profile.rank(id), 1))
func cooldown(id: String) -> float:
	var c: float = val(id).cd * (1.0 - p.s.cdr)
	return c * .7 if DB.skills[id].get("ult", false) and p.s.leg.has("l_ult") else c

func use(id: String, dir: Vector3) -> bool:
	if p.cds.has(id):
		return false
	var v := val(id)
	if p.energy < v.cost:
		Audio.ui("deny")
		Run.cur.popup(p.center() + Vector3(0, .8, 0), DB.u("no_energy"), Color(.6, .5, .9), .7)
		Hub.consume("ult")
		for i in 3:
			Hub.consume("skill%d" % (i + 1))
			return false
	var ta = Hub.t_aim.get(id, null)
	Hub.t_aim.erase(id)
	var d := p.aim
	var pos := p.aim_pos
	if ta is Vector2 and ta.length() > .25:
		d = Vector3(ta.x, 0, ta.y).normalized()
		pos = p.global_position + Vector3(ta.x, 0, ta.y) * v.rng
	if not call("_" + id, v, d, pos, dir):
		return false
	p.energy -= v.cost
	if not (p.s.leg.has("m_free") and randf() < .2):
		p.cds[id] = cooldown(id)
	if p.s.get("f_faceless", 0) > 0 and DB.skills[id].br == "shadow" and id != "veil":
		p.buff("blink", 1.0)
		p.buff("faceless", 6.0)
	# concatenazione: abilità diverse in rapida successione aumentano i danni
	p.chain.erase(id)
	p.chain.append(id)
	if p.chain.size() > int(p.C.chain.max):
		p.chain.pop_front()
	p.chain_t = p.C.chain.window
	p.frenzy("skill")
	p.procs.fire("skill", {"src": id, "pos": p.global_position, "dir": d})
	p.changed.emit()
	return true

func tick(dt: float) -> void:
	for f in fields.duplicate():
		f.t -= dt
		f.tick -= dt
		if f.tick <= 0:
			f.tick += f.every
			f.fn.call(f)
		if f.t <= 0:
			fields.erase(f)
	for w in whirls.duplicate():
		w.t -= dt
		while w.t <= 0 and w.n > 0:
			w.t += w.every
			w.n -= 1
			_spin_hit(w)
		if w.n <= 0:
			whirls.erase(w)

func buff_end(k: String) -> void:
	if k == "veil":
		VFX.burst("smoke", p.center(), Vector3.UP, null, .8)
		if p.s.leg.has("l_veil"):
			VFX.ring(p.global_position, 4.5, Color(.35, 1, .25))
			for e in p.area(p.global_position, 4.5):
				p.poison(e, 3)

func delayed_blast(pos: Vector3, r: float, mult: float, t: float, col := V) -> void:
	VFX.field(pos, r * .7, col, t)
	fields.append({"pos": pos, "r": r, "t": t + .01, "tick": t, "every": 99.0, "fn": func(_f): blast(pos, r, mult, col)})

func blast(pos: Vector3, r: float, mult: float, col := V, src := "blast", o := {}) -> void:
	VFX.ring(pos, r, col)
	VFX.fx("blast", pos, Vector3.FORWARD, r / 3.0)
	VFX.burst("magic", pos + Vector3(0, .6, 0), Vector3.UP, col, 1.2)
	VFX.light(pos + Vector3(0, 1, 0), col, 5, r * 2)
	Audio.play("blast", pos)
	var q := {"src": src, "type": "shadow", "kb": 4}
	q.merge(o, true)
	for e in p.area(pos, r):
		if q.kb < 0:
			q.kb = 0.0
			e.knock = (pos - e.global_position).limit_length(1.0) * 9.0 * float(not e.is_boss and e.poise < 50)
		p.deal(e, mult, q.duplicate())

func wave(d: Vector3, mult: float, o := {}) -> void:
	for i in 3:
		var q := {"kind": "blade", "spd": 22, "life": .5, "mult": mult * .6, "pierce": true, "r": .6, "col": p.trail_col(), "src": "wave"}
		q.merge(o, true)
		Projectile.fire(p, p.center() - Vector3(0, .2, 0), d.rotated(Vector3.UP, (i - 1) * .22), q)

## Ombra istantanea: appare accanto al bersaglio in posa d'attacco, colpisce e svanisce
func phantom(e: Enemy, mult: float, o: Dictionary) -> void:
	if not is_instance_valid(e) or e.dead:
		return
	var a := randf() * TAU
	var q := e.global_position + Vector3(sin(a), 0, cos(a)) * (e.radius + 1.15)
	var yaw := a + PI
	var k: int = randi() % 3
	VFX.ghost(p.rig, Color(.42, .16, 1), .34, Transform3D(Basis(Vector3.UP, yaw), q), VFX.pose(p.rig, p.C.combo[k].a, p.C.combo[k].hit + .02), .7)
	VFX.slash(e.center(), yaw, 2.0, 165, randf_range(-1.1, 1.1), k == 1, V, .22)
	Audio.play("swing", q, 1.35)
	p.deal(e, mult, o)

func shade(t: float, mult: float, minor := false) -> void:
	mult *= 1 + p.s.get("clone_dmg", 0.0)
	if minor and p.shades.size() >= int(DB.bal.proc.shades):
		p.shades[0].t = maxf(p.shades[0].t, t)  # limite cloni: si prolunga il più vecchio
		return
	Shade.make(p, t, mult)

func _shadowstep(v: Dictionary, d: Vector3, pos: Vector3, _dir: Vector3) -> bool:
	var e := p.nearest(pos, 3.5) if Hub.dev == "kbm" else null
	if e and (p.flat_to(e.global_position).length() > v.rng or Run.cur.layout.muro(p.global_position, e.global_position)):
		e = null
	if not e:
		e = p.nearest(p.global_position, v.rng, d, 110)
	if not e:
		e = p.nearest(p.global_position, v.rng)
	if not e:
		Audio.ui("deny")
		Hub.clear()
		return false
	VFX.pri = 2
	VFX.ghost(p.rig, Color(.5, .2, 1), .6)
	VFX.fx("step_out", p.global_position)
	var from := p.global_position
	if p.s.leg.has("l_step_clone"):
		shade(4.0, DB.skill_val("clone", 3).mult)
	var to: Vector3 = Run.cur.free_spot(e.global_position - e.fwd() * (e.radius + 1.1), e.global_position)
	p.global_position = to
	p.reset_physics_interpolation()
	var fd := p.flat_to(e.global_position).normalized()
	p.yaw = atan2(fd.x, fd.z)
	VFX.fx("step_in", to)
	VFX.beam(from + Vector3(0, 1, 0), to + Vector3(0, 1, 0), .5, V, .3)
	VFX.scar((from + to) * .5, atan2((to - from).x, (to - from).z), from.distance_to(to), Color(.3, .1, .8), .8)
	VFX.pri = 1
	Audio.play("teleport", to)
	for t in p.trails:
		t.go(.5)
	p.target = e
	p.target_t = 1.0
	p.start({"a": "shadowstep", "dir": fd, "full": true, "spd": 1.7, "can": .26, "inv": .3, "ev": [[.16, func():
		VFX.at(2, VFX.fx.bind("step_hit", p.global_position, fd))
		if not e.dead: p.deal(e, v.mult * (1.3 if e.st.has("mark") else 1.0), {"crit": true, "back": true, "src": "shadowstep", "kb": 3}); VFX.hitstop(p.C.hitstop.fin, true); VFX.shake(.3)]]})
	p.attacked.emit("crit", 1.1, [[.18, v.mult * .5, 2.6, 120]])
	return true

func _bladedance(v: Dictionary, _d: Vector3, _p: Vector3, _dir: Vector3) -> bool:
	var L: bool = p.s.leg.has("l_dance")
	var n: int = v.hits + (4 if L else 0)
	var dur := .7
	for t in p.trails:
		t.go(dur + .05)
	whirl({"n": n, "every": dur / n, "r": v.rad, "mult": v.mult, "pull": L})
	VFX.at(2, VFX.fx.bind("dance", p.global_position))
	p.start({"a": "bladedance", "full": true, "walk": .95, "spd": 1.25, "ca": .14, "can": .30, "dur": .9})
	p.attacked.emit("bladedance", 1.0, [[.1, v.mult, v.rad, 360], [.3, v.mult, v.rad, 360], [.5, v.mult, v.rad, 360], [.7, v.mult, v.rad, 360]])
	return true

func whirl(o: Dictionary) -> void:
	if whirls.size() > 3:
		return
	o.merge({"t": .05, "o": {}})
	whirls.append(o)

func _spin_hit(o: Dictionary) -> void:
	var i: int = o.n
	VFX.slash(p.global_position + Vector3(0, .7 + .25 * (i % 3), 0), i * 2.2, o.r, 300, .16 * (1 if i % 2 else -1), false, p.trail_col().lerp(Color(.75, .6, 1), .35), .22)
	Audio.play("swing", p.global_position, 1.1 + i * .03)
	var q := {"src": "bladedance", "kb": -3.0 if o.get("pull", false) else .6}
	q.merge(o.o, true)
	var hs := p.area(p.global_position, o.r)
	for e in hs:
		p.deal(e, o.mult, q.duplicate())
	if hs.size():
		VFX.shake(.07)
		VFX.hitstop(14)

func free_dance() -> void:
	whirl({"n": 4, "every": .12, "r": 3.2, "mult": .6})

func _veil(v: Dictionary, _d: Vector3, _p: Vector3, _dir: Vector3) -> bool:
	p.start({"a": "veil", "walk": .6, "spd": 1.8, "can": .2, "inv": .3, "ev": [[.12, func(): p.buff("veil", v.dur); VFX.at(2, VFX.fx.bind("veil", p.global_position)); VFX.ghost(p.rig, Color(.35, .3, .7), .7); Run.cur.lose_target()]]}); Audio.play("stealth", p.global_position); return true

func _knives(v: Dictionary, d: Vector3, _p: Vector3, _dir: Vector3) -> bool:
	var n: int = v.count + (4 if p.s.leg.has("l_knives") else 0)
	p.start({"a": "knives", "dir": d, "walk": .8, "spd": 1.7, "can": .24, "ev": [[.15, func():
		for i in n: Projectile.fire(p, p.center() + d * .4, d.rotated(Vector3.UP, (i - (n - 1) * .5) * .15), {"kind": "blade", "spd": 23, "life": v.rng / 23.0, "mult": v.mult, "pierce": true, "r": .35, "col": p.trail_col(), "src": "knives"})
		Audio.play("throw", p.global_position); VFX.at(2, VFX.fx.bind("knives", p.global_position + d * .5, d))]]}); p.attacked.emit("knives", 1.2, [[.17, v.mult, 0, 0]]); return true

func _flashcut(v: Dictionary, d: Vector3, _p: Vector3, _dir: Vector3) -> bool:
	var from := p.global_position
	var to: Vector3 = Run.cur.ray_floor(from, d, v.rng)
	for t in p.trails:
		t.go(.4)
	p.start({"a": "flashcut", "dir": d, "full": true, "spd": 1.8, "can": .30, "inv": .35, "ev": [[.10, func():
		VFX.pri = 2; VFX.fx("flash_in", from, d); VFX.scar((from + to) * .5, atan2(d.x, d.z), from.distance_to(to), Color(.5, .5, 1), 1.1, .7)
		for i in 4: VFX.ghost(p.rig, Color(.5, .45, 1), .4); p.global_position = from.lerp(to, (i + 1) / 4.0); p.rig.global_position = p.global_position
		p.rig.position = Vector3.ZERO; p.reset_physics_interpolation(); Audio.play("flash", to); var L := from.distance_to(to)
		VFX.glow(1, (from + to) * .5 + Vector3(0, .95, 0), Vector3(.8, 1, L * .5 + .5), Color(.6, .6, 1), .38, Basis(Vector3.UP, atan2(d.x, d.z))); VFX.fx("flash_out", to, d); VFX.pri = 1; VFX.shake(.2); var k := false
		for e in Run.cur.enemies.duplicate():
			if e.dead: continue
			var c := Geometry3D.get_closest_point_to_segment(e.global_position, from, to)
			if c.distance_to(e.global_position) < 1.25 + e.radius:
				p.deal(e, v.mult * (1.25 if e.st.has("poison") else 1.0), {"src": "flashcut", "kb": 1}); VFX.fx("flash_hit", e.center(), Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)); k = k or e.dead
		for b in Run.cur.breakables_line(from, to, 1.2): b.smash()
		if k and p.s.leg.has("l_flash"): p.cds.erase.call_deferred("flashcut")]]}); p.attacked.emit("flashcut", 1.2, [[.17, v.mult, 3.0, 120]]); return true

func _smoke(v: Dictionary, _d: Vector3, pos: Vector3, _dir: Vector3) -> bool:
	var q := p.flat_to(pos).limit_length(v.rng) + p.global_position
	p.start({"a": "smoke", "dir": p.flat_to(q).normalized(), "walk": .7, "spd": 1.8, "can": .26, "ev": [[.18, func():
		Audio.play("smoke", q); VFX.field(q, v.rad, Color(.22, .14, .4), v.dur); VFX.at(2, VFX.fx.bind("smoke", q))
		for e in p.area(q, v.rad): p.deal(e, v.mult, {"src": "smoke", "type": "shadow"}); e.stun(1.0)
		fields.append({"pos": q, "r": v.rad, "t": v.dur, "tick": .1, "every": .4, "fn": func(_f):
			VFX.burst("smoke", q + Vector3(randf_range(-1, 1), .4, randf_range(-1, 1)) * v.rad * .5, Vector3.UP, null, 1.8)
			for e in p.area(q, v.rad): e.add_status("slow", .8, {"v": .5}); if p.s.get("f_toxic", 0) > 0: p.poison(e, 1)
			if p.global_position.distance_to(q) < v.rad:
				p.in_smoke = .6
				if p.s.leg.has("l_smoke"): p.heal(p.max_hp * .016)})]]}); return true

func _mark(v: Dictionary, d: Vector3, pos: Vector3, _dir: Vector3) -> bool:
	var e := p.nearest(pos, 3.0)
	if not e or p.flat_to(e.global_position).length() > v.rng:
		e = p.nearest(p.global_position, v.rng, d, 120)
	if not e:
		e = p.nearest(p.global_position, v.rng)
	if not e:
		Audio.ui("deny")
		Hub.clear()
		return false
	p.start({"a": "mark", "dir": p.flat_to(e.global_position).normalized(), "walk": .8, "spd": 1.9, "can": .24, "ev": [[.18, func(): do_mark(e, v, p.s.leg.has("l_mark"))]]}); return true

func do_mark(e: Enemy, v: Dictionary, jump: bool) -> void:
	if e.dead:
		return
	e.add_status("mark", v.dur, {"mult": v.mult, "jump": jump})
	VFX.fx("mark", e.global_position)
	Audio.play("mark", e.global_position)
	p.procs.fire("marked", {"e": e, "src": "mark", "pos": e.global_position})

func mark_death(e: Enemy) -> void:
	VFX.fx("mark_boom", e.global_position)
	blast(e.global_position, 3.6, e.st.mark.mult, Color(1, .15, .3), "mark")
	if e.st.has("poison"):
		for x in p.area(e.global_position, 3.6):
			p.poison(x, 2)
	if e.st.mark.get("jump", false):
		var sk := [e]
		for i in 2:
			var n := p.nearest(e.global_position, 9, Vector3.ZERO, 360, sk)
			if n:
				sk.append(n)
				do_mark(n, val("mark"), false)

func _venom(v: Dictionary, _d: Vector3, _p: Vector3, _dir: Vector3) -> bool:
	p.start({"a": "venom", "walk": .85, "spd": 2.2, "can": .34, "ev": [[.30, func(): p.buff("venom", v.dur); VFX.at(2, VFX.fx.bind("venom", p.global_position)); Audio.play("venom", p.global_position)]]}); return true

func _clone(v: Dictionary, _d: Vector3, _p: Vector3, _dir: Vector3) -> bool:
	p.start({"a": "clone", "walk": .8, "spd": 2.0, "can": .34, "ev": [[.28, func(): VFX.at(2, VFX.fx.bind("clone", p.global_position)); for i in 2 if p.s.leg.has("m_twin") else 1: shade(v.dur, v.mult); Audio.play("stealth", p.global_position, .8)]]}); return true

func _chain(v: Dictionary, _d: Vector3, pos: Vector3, _dir: Vector3) -> bool:
	var e := p.nearest(p.global_position, v.rng + 2)
	if not e:
		Audio.ui("deny")
		Hub.clear()
		return false
	var n: int = v.hits + (4 if p.s.leg.has("l_chain") else 0)
	_hop(n, v, .10, "chain", [])
	return true

func _hop(n: int, v: Dictionary, step: float, src: String, hit: Array, prolong := 0) -> void:
	var e := p.nearest(p.global_position, v.rng + 2, Vector3.ZERO, 360, hit)
	if not e:
		hit = hit.slice(-1)
		e = p.nearest(p.global_position, v.rng + 2, Vector3.ZERO, 360, hit)
	if not e:
		e = p.nearest(p.global_position, v.rng + 2)
	if n <= 0 or not e or p.dead:
		p.act = {}
		p.rig.action("atk4", 1.9, true)
		p.inv = maxf(p.inv, .25)
		if src == "eclipse":
			VFX.at(2, VFX.fx.bind("eclipse_end", p.global_position))
			VFX.hitstop(p.C.hitstop.fin, true)
		return
	hit.append(e)
	var from := p.global_position
	var side := Vector3(1, 0, 0).rotated(Vector3.UP, randf() * TAU)
	var to: Vector3 = Run.cur.free_spot(e.global_position + side * (e.radius + 1.0), e.global_position)
	VFX.ghost(p.rig)
	p.global_position = to
	p.reset_physics_interpolation()
	var d := p.flat_to(e.global_position).normalized()
	p.yaw = atan2(d.x, d.z)
	for t in p.trails:
		t.go(step + .1)
	VFX.beam(from + Vector3(0, 1, 0), to + Vector3(0, 1, 0), .4, Color(.85, .3, 1) if src == "chain" else Color(.75, .7, 1), .28)
	Audio.play("swing", to, 1.25)
	p.start({"a": "chain", "dir": d, "full": true, "can": 9, "ca": 9, "inv": step + .25, "spd": .1 / (step * .6), "dur": .1 / .6, "blend": .02, "ev": [[.06, func():
		VFX.slash(e.center(), randf() * TAU, 2.1, 170, randf_range(-1.2, 1.2), false, Color(.8, .25, 1) if src == "chain" else Color(.85, .8, 1), .26); VFX.fx("chain_hit", e.center() if src == "chain" else e.global_position + Vector3.UP, d); if not e.dead: p.deal(e, v.mult, {"src": src, "kb": 1}); VFX.hitstop(p.C.hitstop.hit); VFX.shake(.1)]],
		"end": func(): _hop(n - 1 + (1 if e.dead and prolong > 0 else 0), v, step, src, hit, prolong - 1)})

func _eclipse(v: Dictionary, _d: Vector3, _p: Vector3, _dir: Vector3) -> bool:
	if not p.nearest(p.global_position, v.rad + 2):
		Audio.ui("deny")
		Hub.clear()
		return false
	var w := {"rng": v.rad, "mult": v.mult}
	VFX.field(p.global_position, v.rad, Color(.3, .1, .7), 1.8)
	Audio.play("ult", p.global_position)
	Run.cur.darken(2.4)
	p.start({"a": "eclipse", "full": true, "can": 9, "ca": 9, "nododge": true, "inv": 1.0, "spd": 1.5, "dur": .42, "ev": [[.2, func(): VFX.at(2, VFX.fx.bind("eclipse", p.global_position, Vector3.FORWARD, v.rad / 10.0))]], "end": func(): _hop(v.hits, w, .075, "eclipse", [], 4)}); return true

func _dominion(v: Dictionary, _d: Vector3, _p: Vector3, _dir: Vector3) -> bool:
	p.start({"a": "dominion", "full": true, "can": .40, "inv": .6, "spd": 1.5, "ev": [[.26, func():
		var q := p.global_position; Audio.play("ult", q, .85); VFX.field(q, v.rad, Color(.4, .15, 1), v.dur); VFX.at(2, VFX.fx.bind("dominion", q, Vector3.FORWARD, v.rad / 6.5)); Run.cur.darken(v.dur * .5); for i in 2: shade(v.dur, .5)
		fields.append({"pos": q, "r": v.rad, "t": v.dur, "tick": .0, "every": .5, "fn": func(_f):
			for e in p.area(q, v.rad): p.deal(e, v.mult * .5, {"src": "dominion", "type": "shadow", "nocrit": true})
			if p.global_position.distance_to(q) < v.rad: p.buff("dominion", .8)})]]}); return true

func _judgement(v: Dictionary, d: Vector3, _p: Vector3, _dir: Vector3) -> bool:
	var tl := VFX.tele(2, p.global_position, atan2(d.x, d.z), v.rng, 3.6, .52, Color(.5, .2, 1))
	Audio.play("charge", p.global_position)
	for t in p.trails:
		t.go(1.0)
	p.start({"a": "judgement", "dir": d, "full": true, "can": .90, "inv": .8, "spd": 1.5, "ev": [[.1, func(): VFX.at(2, VFX.fx.bind("judge_charge", p.global_position))], [.4, func(): VFX.burst("magic", p.center()); VFX.light(p.center(), V, 6, 9, .5)], [.78, func():
		VFX.cancel(tl); var a := p.global_position; var b: Vector3 = a + d * v.rng; Audio.play("ult", a, 1.2); VFX.hitstop(p.C.hitstop.fin, true); Hub.rumble(1, .3); VFX.pri = 2; VFX.fx("judge", a + d, d); VFX.scar((a + b) * .5, atan2(d.x, d.z), v.rng, Color(.6, .35, 1), 1.8, 1.3)
		for i in 5: VFX.slash(a + d * (1 + i * v.rng / 5.0) + Vector3(0, 1.1, 0), atan2(d.x, d.z), 3.2, 170, .5 * (1 if i % 2 else -1), i % 2 == 0, V, .3 + i * .05); VFX.burst("magic", a + d * (1.5 + i * v.rng / 5.0) + Vector3(0, .7, 0))
		VFX.glow(1, (a + b) * .5 + Vector3(0, .3, 0), Vector3(2.0, 1, v.rng * .5), V, .6, Basis(Vector3.UP, atan2(d.x, d.z))); VFX.pri = 1
		for e in Run.cur.enemies.duplicate():
			if not e.dead and Geometry3D.get_closest_point_to_segment(e.global_position, a, b).distance_to(e.global_position) < 1.8 + e.radius:
				var m := 1.0; if e.st.has("poison"): m += .08 * e.st.poison.stacks; e.st.erase("poison")
				p.deal(e, v.mult * m, {"src": "judgement", "type": "shadow", "kb": 6})
		for x in Run.cur.breakables_line(a, b, 1.8): x.smash()]]}); return true
