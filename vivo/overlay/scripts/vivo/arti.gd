extends PlayerSkills
## I quattro gesti delle tecniche. Riusano le animazioni che il protagonista ha gia'; colore, scie e suoni vengono dall'essenza.
const TEC := ["tec0", "tec1"]
var run

static func registra() -> void:
	for id in TEC:
		DB.skills[id] = {"n": ["Tecnica", "Technique"], "br": "blade", "cost": 0, "cd": 4, "mult": 1.0, "mr": 0.0, "aim": "dir", "rng": 7, "rad": 2, "d": ["", ""], "syn": ["", ""]}

func val(id: String) -> Dictionary:
	if not id in TEC:
		return super(id)
	var i := int(id.substr(3))
	var F = run.forgia
	if i >= F.T.size():
		return {"mult": 0.0, "dur": 0.0, "hits": 1, "count": 1, "cost": 0, "cd": 1.0, "rad": 2.0, "rng": 6.0}
	var f: Dictionary = F.forma(F.T[i].f)
	return {"mult": f.k * F.potenza(i), "dur": 0.0, "hits": 1, "count": 5, "cost": 0, "cd": F.attesa(i), "rad": F.raggio(i), "rng": f.rng}

func _tec0(v: Dictionary, d: Vector3, pos: Vector3, _dir: Vector3) -> bool:
	return _gesto(0, v, d, pos)
func _tec1(v: Dictionary, d: Vector3, pos: Vector3, _dir: Vector3) -> bool:
	return _gesto(1, v, d, pos)

func _gesto(i: int, v: Dictionary, d: Vector3, pos: Vector3) -> bool:
	var F = run.forgia
	if i >= F.T.size():
		return false
	var t: Dictionary = F.T[i]
	var c: Color = F.colore(i)
	F.inizia(i)
	if run.disciplina == "lame":
		for tr in p.trails:
			tr.go(0.6)
	var bis: bool = t.c == "duplica"
	var resta: bool = t.c == "persiste"
	match t.f:
		"scatto":
			var da := p.global_position
			var a: Vector3 = run.ray_floor(da, d, v.rng)
			p.start({"a": "flashcut", "dir": d, "full": true, "spd": 1.8, "can": 0.3, "inv": 0.35, "ev": [[0.1, func():
				VFX.pri = 2
				VFX.fx("flash_in", da, d)
				for j in 4:
					VFX.ghost(p.rig, c, 0.4)
					p.global_position = da.lerp(a, (j + 1) / 4.0)
					p.rig.global_position = p.global_position
				p.rig.position = Vector3.ZERO
				p.reset_physics_interpolation()
				VFX.fx("flash_out", a, d)
				VFX.pri = 1
				VFX.shake(0.2)
				taglio(i, da, a, v)
				if run.disciplina == "arco":
					lame(i, p.center(), -d, v, 0.45)
				elif run.disciplina == "magia":
					F.dopo(0.28, func(): bomba(i, da, v, 0.45))
				if resta:
					F.terreno(i, [da.lerp(a, 0.15), da.lerp(a, 0.55), a])
				if bis:
					F.dopo(0.4, func(): F.inizia_eco(i); taglio(i, a, da, v, 0.6))]]})
		"pugnali":
			p.start({"a": "knives", "dir": d, "walk": 0.8, "spd": 1.7, "can": 0.24, "ev": [[0.15, func():
				lame(i, p.center() + d * 0.4, d, v)
				if run.disciplina == "lame":
					VFX.at(2, VFX.fx.bind("knives", p.global_position + d * 0.5, d))
				if resta:
					var e := p.nearest(p.global_position, v.rng, d, 70)
					var q: Vector3 = run.ray_floor(p.global_position, d, p.flat_to(e.global_position).length() if e else 5.0)
					F.terreno(i, [q])
				if bis:
					F.dopo(0.35, func(): F.inizia_eco(i); lame(i, p.center() + p.aim * 0.4, p.aim, v, 0.6))]]})
		"esplosione":
			var q: Vector3 = p.global_position + p.flat_to(pos).limit_length(v.rng)
			var dq := p.flat_to(q)
			p.start({"a": "smoke", "dir": dq.normalized() if dq.length() > 0.1 else d, "walk": 0.7, "spd": 1.9, "can": 0.26, "ev": [[0.18, func():
				esplodi(i, q, v)
				if resta:
					F.terreno(i, [q])
				if bis:
					F.dopo(0.45, func(): F.inizia_eco(i); esplodi(i, q, v, 0.6))]]})
		"danza":
			p.start({"a": "bladedance", "full": true, "walk": 0.95, "spd": 1.25, "ca": 0.14, "can": 0.3, "dur": 0.9})
			if run.disciplina == "lame":
				VFX.at(2, VFX.fx.bind("dance", p.global_position))
			vortice(i, v)
			if resta:
				F.terreno(i, [p.global_position])
			if bis:
				F.dopo(0.75, func(): F.inizia_eco(i); vortice(i, v, 0.6))
	return true

func _o(i: int, x := {}) -> Dictionary:
	return {"type": "phys", "src": "tecnica"}.merged(run.forgia.via(i)).merged(x, true)

func taglio(i: int, a: Vector3, b: Vector3, v: Dictionary, k := 1.0) -> void:
	var c: Color = run.forgia.colore(i)
	var d := (b - a).normalized()
	var L := a.distance_to(b)
	Audio.play("flash", b, 1.0 if k == 1.0 else 1.25)
	VFX.scar((a + b) * 0.5, atan2(d.x, d.z), L, c, 1.1, 0.7)
	VFX.glow(1, (a + b) * 0.5 + Vector3(0, 0.95, 0), Vector3(0.9, 1, L * 0.5 + 0.5), c, 0.38, Basis(Vector3.UP, atan2(d.x, d.z)))
	for e in run.enemies.duplicate():
		if not e.dead and not e.untargetable and Geometry3D.get_closest_point_to_segment(e.global_position, a, b).distance_to(e.global_position) < v.rad + e.radius:
			p.deal(e, v.mult * k, _o(i, {"kb": 1.0}))
			VFX.at(1, VFX.fx.bind("flash_hit", e.center(), Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)))
	for x in run.breakables_line(a, b, 1.2):
		x.smash()

func lame(i: int, q: Vector3, d: Vector3, v: Dictionary, k := 1.0) -> void:
	var stile: String = run.disciplina
	Audio.play("bow" if stile == "arco" else ("cast" if stile == "magia" else "throw"), q)
	if stile == "magia":
		for j in 3:
			Projectile.fire(p, q, d.rotated(Vector3.UP, (j - 1) * 0.2), {"kind": "void", "spd": 14.0, "life": v.rng / 14.0, "mult": v.mult * k * 1.4, "pierce": true, "r": 0.6, "size": 1.35, "col": run.forgia.colore(i), "src": "tecnica", "d": 1, "via": ["tec%d" % i]})
		return
	if stile == "arco":
		for j in 5:
			Projectile.fire(p, q, d.rotated(Vector3.UP, (j - 2) * 0.2), {"kind": "arrow", "spd": 27.0, "life": v.rng / 27.0, "mult": v.mult * k, "pierce": true, "r": v.rad, "col": run.forgia.colore(i), "src": "tecnica", "d": 1, "via": ["tec%d" % i]})
		return
	for j in 5:
		Projectile.fire(p, q, d.rotated(Vector3.UP, (j - 2) * 0.15), {"kind": "blade", "spd": 23, "life": v.rng / 23.0, "mult": v.mult * k, "pierce": true, "r": v.rad, "col": run.forgia.colore(i), "src": "tecnica", "d": 1, "via": ["tec%d" % i]})

func esplodi(i: int, q: Vector3, v: Dictionary, k := 1.0) -> void:
	var F = run.forgia
	if run.disciplina == "arco":
		VFX.ring(q, v.rad, F.colore(i), 0.9)
		for j in 3:
			F.dopo(0.12 + j * 0.28, func():
				for a in 4:
					var at: Vector3 = q + Vector3.FORWARD.rotated(Vector3.UP, a * TAU / 4.0 + j * 0.6) * v.rad * 0.65
					VFX.beam(at + Vector3.UP * 4.0, at + Vector3.UP * 0.15, 0.12, F.colore(i), 0.18)
				for e in F.vicini(q, v.rad):
					if not run.layout.muro(q, e.global_position):
						p.deal(e, v.mult * k * 0.42, _o(i)))
	elif run.disciplina == "magia":
		VFX.field(q, v.rad, Color(F.colore(i), 0.4), 0.65)
		VFX.ring(q, v.rad, F.colore(i), 0.65)
		F.dopo(0.6, func(): bomba(i, q, v, k * 1.2))
	else:
		bomba(i, q, v, k)

func bomba(i: int, q: Vector3, v: Dictionary, k := 1.0) -> void:
	var c: Color = run.forgia.colore(i)
	VFX.beam(p.center(), q + Vector3(0, 0.4, 0), 0.25, c, 0.16)
	blast(q, v.rad, v.mult * k, c, "tecnica", _o(i, {"kb": 5.0}))
	VFX.shake(0.25)

func vortice(i: int, v: Dictionary, k := 1.0) -> void:
	var F = run.forgia
	if run.disciplina == "arco":
		VFX.ring(p.global_position, 2.2, F.colore(i), 0.25)
		Audio.play("bow", p.global_position)
		for j in 8:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * j / 8.0)
			Projectile.fire(p, p.center() + d * 0.4, d, {"kind": "arrow", "spd": 24.0, "life": 0.35, "mult": v.mult * k * 2.0, "pierce": true, "r": 0.45, "col": F.colore(i), "src": "tecnica", "d": 1, "via": ["tec%d" % i]})
		return
	if run.disciplina == "magia":
		var q := p.global_position
		VFX.field(q, v.rad, Color(F.colore(i), 0.4), 1.3)
		for j in 5:
			F.dopo(0.1 + j * 0.24, func():
				VFX.ring(q, v.rad, F.colore(i), 0.22)
				for e in F.vicini(q, v.rad):
					if not run.layout.muro(q, e.global_position):
						p.deal(e, v.mult * k, _o(i)))
		return
	for tr in p.trails:
		tr.go(0.75)
	whirl({"n": 5, "every": 0.13, "r": v.rad, "mult": v.mult * k, "pull": false, "o": _o(i), "c": run.forgia.colore(i)})

## Come l'originale, ma il vortice prende il colore dell'essenza
func _spin_hit(o: Dictionary) -> void:
	if o.has("c"):
		VFX.slash(p.global_position + Vector3(0, 0.95, 0), o.n * 2.2 + 1.0, o.r * 0.8, 260, 0.1, false, o.c, 0.24)
	super(o)
