extends PlayerSkills
## I quattro gesti delle tecniche. Riusano le animazioni che il protagonista ha gia'; colore, scie e suoni vengono dall'essenza.
const Sfera := preload("res://scripts/vivo/sfera.gd")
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
	if run.disciplina != "lame":
		return _distanza(i, v, d, pos)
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
	Audio.play("throw", q)
	for j in 5:
		Projectile.fire(p, q, d.rotated(Vector3.UP, (j - 2) * 0.15), {"kind": "blade", "spd": 23, "life": v.rng / 23.0, "mult": v.mult * k, "pierce": true, "r": v.rad, "col": run.forgia.colore(i), "src": "tecnica", "d": 1, "via": ["tec%d" % i]})

func esplodi(i: int, q: Vector3, v: Dictionary, k := 1.0) -> void:
	bomba(i, q, v, k)

func bomba(i: int, q: Vector3, v: Dictionary, k := 1.0) -> void:
	var c: Color = run.forgia.colore(i)
	VFX.beam(p.center(), q + Vector3(0, 0.4, 0), 0.25, c, 0.16)
	blast(q, v.rad, v.mult * k, c, "tecnica", _o(i, {"kb": 5.0}))
	VFX.shake(0.25)

func vortice(i: int, v: Dictionary, k := 1.0) -> void:
	for tr in p.trails:
		tr.go(0.75)
	whirl({"n": 5, "every": 0.13, "r": v.rad, "mult": v.mult * k, "pull": false, "o": _o(i), "c": run.forgia.colore(i)})

## Come l'originale, ma il vortice prende il colore dell'essenza
func _spin_hit(o: Dictionary) -> void:
	if o.has("c"):
		VFX.slash(p.global_position + Vector3(0, 0.95, 0), o.n * 2.2 + 1.0, o.r * 0.8, 260, 0.1, false, o.c, 0.24)
	super(o)

# ---------------------------------------------------------------- repertori esclusivi di arco e magia
func _distanza(i: int, v: Dictionary, d: Vector3, pos: Vector3) -> bool:
	var F = run.forgia
	var t: Dictionary = F.T[i]
	var stile: String = run.disciplina
	var q: Vector3 = p.global_position + p.flat_to(pos).limit_length(v.rng)
	var delta := p.flat_to(q)
	if delta.length() > 0.05:
		q = run.ray_floor(p.global_position, delta.normalized(), delta.length())
	if t.f == "pugnali" and stile == "magia": q = p.global_position
	var gesto: String = ( {"scatto":"mira", "pugnali":"trappola", "esplosione":"pioggia", "danza":"mira"} if stile == "arco" else {"scatto":"sfera", "pugnali":"orbite", "esplosione":"meteora", "danza":"fulcro"})[t.f]
	var attesa := 0.40 if stile == "arco" else (0.44 if t.f == "esplosione" else 0.32)
	var r: int = run.room
	var f: String = t.f
	var bis: bool = t.c == "duplica"
	var resta: bool = t.c == "persiste"
	p.rig.stop_action()
	p.start({"presa": gesto, "dir": d, "walk": 0.35 if stile == "arco" else 0.6, "spd": 1.0, "dur": 0.75, "rilascio": attesa, "can": 0.68, "ev": [[0.08, func():
		var c: Color = F.colore(i)
		VFX.at(2, VFX.flare.bind(p.bocca_arma(d), 1.2, c, attesa))
		if stile == "arco" and f in ["scatto", "danza"]:
			var da: Vector3 = p.bocca_arma(d)
			VFX.at(2, VFX.beam.bind(da, da + d * v.rng, 0.10, Color(c, 0.5), 0.24))
	], [attesa, func():
		if run.room != r or run.over: return
		_esegui_stile(stile, f, i, v, d, q, 1.0, r)
		if resta:
			var punto: Vector3 = q if F.forma(f).aim != "dir" else run.ray_floor(p.global_position, d, minf(v.rng, p.flat_to(q).length()))
			F.terreno(i, [punto])
		if bis:
			F.dopo(0.55, func():
				if not run.over and run.room == r and not p.dead:
					F.inizia_eco(i)
					_esegui_stile(stile, f, i, v, d, q, 0.6, r))
	]]})
	return true

func _esegui_stile(stile: String, f: String, i: int, v: Dictionary, d: Vector3, q: Vector3, k: float, r: int) -> void:
	var F = run.forgia
	var c: Color = F.colore(i)
	if stile == "arco":
		Audio.play("bow", p.global_position)
		match f:
			"scatto", "danza":
				var opt := {"kind": "arrow", "spd": 32.0, "life": v.rng / 32.0, "mult": v.mult * k, "r": v.rad, "pierce": f == "scatto", "vivo_fx": true, "forte": true, "col": c, "src": "tecnica", "d": 1, "type": "phys", "via": ["tec%d" % i]}
				if f == "danza": opt.marchio = 5.0
				Projectile.fire(p, p.bocca_arma(d), d, opt)
				VFX.scar(p.global_position + d * v.rng * 0.4, atan2(d.x, d.z), v.rng * 0.8, c, 0.34, 0.25)
			"pugnali":
				_trappola(i, q, v, k, r)
			"esplosione":
				_pioggia(i, q, v, k, r)
		return
	Audio.play("cast", p.global_position)
	match f:
		"scatto":
			Projectile.fire(p, p.bocca_arma(d), d, {"kind": "orb_vivo", "spd": 13.0, "life": v.rng / 13.0, "mult": v.mult * k, "r": 0.75, "size": 1.65, "esplodi": v.rad, "forte": true, "col": c, "src": "tecnica", "d": 1, "via": ["tec%d" % i]})
		"pugnali":
			_orbite(i, v, k, r)
		"esplosione":
			_meteora(i, q, v, k, r)
		"danza":
			_fulcro(i, q, v, k, r)

func _danno_zona(i: int, q: Vector3, rad: float, mult: float, kb := 0.0, magia := true) -> void:
	for e in run.forgia.vicini(q, rad):
		if not run.layout.muro(q, e.global_position):
			p.deal(e, mult, _o(i, {"type": "shadow" if magia else "phys", "kb": kb}))

func _trappola(i: int, q: Vector3, v: Dictionary, k: float, r: int) -> void:
	var F = run.forgia
	var c: Color = F.colore(i)
	VFX.field(q, v.rad, Color(c, 0.36), 3.0)
	var scattata := [false]
	# Una sola trappola per lancio; controlli a 5 Hz. Non segue il giocatore.
	for j in 15:
		F.dopo(0.2 * (j + 1), func():
			if scattata[0] or run.room != r or run.over or p.dead: return
			if F.vicini(q, v.rad).any(func(e): return not run.layout.muro(q, e.global_position)):
				scattata[0] = true
				VFX.ring(q, v.rad, c, 0.35)
				VFX.at(2, VFX.flare.bind(q + Vector3.UP * 0.5, 1.1, c, 0.18))
				VFX.shake(0.12)
				Audio.play("bow", q)
				_danno_zona(i, q, v.rad, v.mult * k, 0.5, false)
				for a in 8:
					var dir := Vector3.BACK.rotated(Vector3.UP, a * TAU / 8.0)
					Projectile.fire(p, q + Vector3.UP * 0.45 + dir * 0.2, dir, {"kind": "arrow", "spd": 19.0, "life": 0.25, "mult": v.mult * k * 0.65, "r": 0.45, "pierce": true, "vivo_fx": true, "col": c, "src": "tecnica", "d": 1, "type": "phys", "via": ["tec%d" % i]}) )

func _pioggia(i: int, q: Vector3, v: Dictionary, k: float, r: int) -> void:
	var F = run.forgia
	var c: Color = F.colore(i)
	VFX.ring(q, v.rad, c, 0.8)
	for j in 3:
		F.dopo(0.2 + j * 0.26, func():
			if run.room != r or run.over or p.dead: return
			for a in 5:
				var at: Vector3 = q + Vector3.BACK.rotated(Vector3.UP, a * TAU / 5.0 + j * 0.5) * v.rad * 0.66
				var da := at + Vector3(0.7, 4.0, 0)
				var verso := (at - da).normalized()
				Projectile.fire(p, da, verso, {"kind": "arrow", "solo_visivo": true, "vivo_fx": true, "spd": da.distance_to(at) / 0.18, "life": 0.18, "col": c})
			F.dopo(0.18, func():
				if run.room != r or run.over or p.dead: return
				VFX.at(2, VFX.burst.bind("magic", q + Vector3.UP * 0.5, Vector3.UP, c, 1.25))
				VFX.ring(q, v.rad, c, 0.22)
				_danno_zona(i, q, v.rad, v.mult * k * 0.42, 0.3, false)))

func _orbite(i: int, v: Dictionary, k: float, r: int) -> void:
	var F = run.forgia
	var c: Color = F.colore(i)
	var sfere := []
	for j in 3:
		sfere.append(Sfera.crea(run, p.center(), c, 0.8))
	var tw: Tween = run.create_tween()
	tw.tween_method(func(t: float):
		if run.room != r or run.over or p.dead:
			for m in sfere:
				if is_instance_valid(m): m.hide()
			return
		for j in 3:
			var m: MeshInstance3D = sfere[j]
			m.global_position = p.global_position + Vector3.UP * 1.05 + Vector3.BACK.rotated(Vector3.UP, t * TAU * 1.25 + j * TAU / 3.0) * v.rng * 0.65, 0.0, 1.0, 3.0)
	tw.tween_callback(func():
		for m in sfere:
			if is_instance_valid(m): m.queue_free())
	for j in 15:
		F.dopo(0.18 + j * 0.19, func():
			if run.room != r or run.over or p.dead: return
			var visti := {}
			for m in sfere:
				if not is_instance_valid(m): continue
				var at: Vector3 = m.global_position
				at.y = 0
				for e in F.vicini(at, v.rad):
					if not visti.has(e) and not run.layout.muro(p.global_position, e.global_position):
						visti[e] = true
						p.deal(e, v.mult * k * 0.62, _o(i, {"type": "shadow"}))
						if visti.size() <= 2:
							VFX.at(2, VFX.flare.bind(e.center(), 0.7, c, 0.15)))

func _meteora(i: int, q: Vector3, v: Dictionary, k: float, r: int) -> void:
	var c: Color = run.forgia.colore(i)
	VFX.ring(q, v.rad, c, 0.65)
	var m := Sfera.crea(run, q + Vector3(1.5, 6, 0), c, 1.9)
	# Cometa: le due scie solide sono figlie della meteora, non particelle aggiunte ogni frame.
	Sfera.coda(m, Vector3(0.25, 1.0, 0), c, Vector3(0.45, 1.85, 0.45))
	Sfera.coda(m, Vector3(0.42, 1.8, 0), c.lightened(0.45), Vector3(0.19, 1.4, 0.19))
	var tw: Tween = run.create_tween()
	tw.tween_property(m, "global_position", q + Vector3.UP * 0.55, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		m.queue_free()
		if run.room != r or run.over or p.dead: return
		VFX.ring(q, v.rad, c, 0.5)
		VFX.flare(q + Vector3.UP, 2.4, c, 0.3)
		VFX.burst("magic", q + Vector3.UP, Vector3.UP, c, 1.5)
		VFX.at(2, VFX.glow.bind(3, q + Vector3.UP, Vector3.ONE * v.rad * 0.85, c, 0.35))
		for a in 5:
			var dir := Vector3.BACK.rotated(Vector3.UP, a * TAU / 5.0)
			VFX.at(2, VFX.scar.bind(q + dir * v.rad * 0.48, atan2(dir.x, dir.z), v.rad * 0.92, c, 0.45, 0.19))
		_danno_zona(i, q, v.rad, v.mult * k, 5.0)
		VFX.shake(0.3))

func _fulcro(i: int, q: Vector3, v: Dictionary, k: float, r: int) -> void:
	var F = run.forgia
	var c: Color = F.colore(i)
	var m := Sfera.crea(run, q + Vector3.UP * 1.25, c, 1.1)
	VFX.field(q, v.rad, Color(c, 0.32), 1.9)
	var frammenti := []
	for j in 3:
		frammenti.append(Sfera.crea(run, q + Vector3.UP, c.lightened(0.25), 0.42))
	var tw: Tween = run.create_tween()
	tw.tween_method(func(t: float):
		m.scale = Vector3.ONE * lerpf(1.1, 2.1, t)
		for j in 3:
			var a := j * TAU / 3.0 + t * TAU * 2.0
			frammenti[j].global_position = q + Vector3.UP * (1.15 + 0.35 * sin(a * 2.0)) + Vector3.BACK.rotated(Vector3.UP, a) * lerpf(v.rad * 0.78, 0.1, t), 0.0, 1.0, 1.8)
	tw.tween_callback(func():
		m.queue_free()
		for fr in frammenti: fr.queue_free()
		if run.room != r or run.over or p.dead: return
		VFX.at(2, VFX.glow.bind(3, q + Vector3.UP, Vector3.ONE * v.rad * 0.75, c, 0.28))
		VFX.shake(0.22)
		VFX.flare(q + Vector3.UP, 2.0, c, 0.3)
		VFX.ring(q, v.rad, c, 0.4)
		_danno_zona(i, q, v.rad, v.mult * k * 1.3, 3.0))
	for j in 4:
		F.dopo(0.2 + j * 0.4, func():
			if run.room != r or run.over or p.dead: return
			var n := 0
			for e in F.vicini(q, v.rad):
				if run.layout.muro(q, e.global_position): continue
				if not e.is_boss:
					e.knock = (q - e.global_position).limit_length(1.0) * 5.5
				if n < 4: VFX.beam(e.center(), q + Vector3.UP * 1.25, 0.1, c, 0.18)
				n += 1
				p.deal(e, v.mult * k * 0.55, _o(i, {"type": "shadow"})))

# Marchio del cecchino: la morte produce un piccolo scoppio dorato, non il marchio rosso del ninja.
func mark_death(e: Enemy) -> void:
	if not e.st.has("mark") or not e.st.mark.get("vivo_sniper", false):
		if e.st.has("mark"): super(e)
		return
	var q := e.global_position
	var c := Color("ffd36a")
	VFX.at(2, VFX.flare.bind(q + Vector3.UP, 1.15, c, 0.2))
	VFX.ring(q, 2.1, c, 0.26)
	for x in run.forgia.vicini(q, 2.1):
		if x != e and not run.layout.muro(q, x.global_position):
			p.deal(x, 0.65, {"src": "proc", "type": "phys", "nocrit": true, "kb": 1.0})
