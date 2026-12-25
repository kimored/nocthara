class_name Hazards extends Node
## Aree pericolose temporizzate dei nemici: cerchi, linee, anelli. Prima il segnale a terra, poi il colpo.
var L := []
func add(k: String, pos: Vector3, a: float, b: float, yaw: float, dmg: float, t: float, o: Dictionary) -> void:
	pos.y = 0
	match k:
		"c":
			VFX.tele(0, pos, 0, a, 0, t)
		"l":
			VFX.tele(2, pos, yaw, a, b, t)
		"r":
			VFX.tele(3, pos, 0, b, a / b, t)
	L.append({"k": k, "p": pos, "a": a, "b": b, "y": yaw, "d": dmg, "t": t, "o": o})
func _physics_process(dt: float) -> void:
	var i := 0
	while i < L.size():
		L[i].t -= dt
		if L[i].t <= 0:
			var h: Dictionary = L[i]
			L.remove_at(i)
			_fire(h)
		else:
			i += 1
func _fire(h: Dictionary) -> void:
	VFX.at(3, _go.bind(h))  # i pericoli si vedono sempre
func _go(h: Dictionary) -> void:
	var p := Run.cur.player
	var o: Dictionary = h.o
	var c: Color = o.get("col", Color(.6, .25, 1))
	var d := p.global_position - (h.p as Vector3)
	d.y = 0
	var hit := false
	var kind: String = o.get("vfx", "magic")
	match h.k:
		"c":
			hit = d.length() < h.a + .15
			VFX.burst(kind, h.p + Vector3.UP * .4, Vector3.UP, c if kind == "magic" else null, h.a * .45)
			VFX.ring(h.p, h.a, c, .35)
			if kind in ["stone", "bone"]:
				VFX.burst("dust", h.p, Vector3.UP, null, h.a * .5)
		"l":
			var f := Vector3(sin(h.y), 0, cos(h.y))
			var z := d.dot(f)
			hit = z > -.2 and z < h.a and absf(d.cross(f).y) < h.b * .5 + .2
			VFX.glow(1, h.p + f * h.a * .5 + Vector3(0, .4, 0), Vector3(h.b * .7, 1, h.a * .5), c, .35, Basis(Vector3.UP, h.y))
			for k in int(h.a / 4.0):
				VFX.burst("magic", h.p + f * (2 + k * 4) + Vector3.UP * .3, Vector3.UP, c, .8)
		"r":
			hit = d.length() > h.a - .1 and d.length() < h.b + .1
			VFX.ring(h.p, h.b, c, .4)
			for k in 8:
				VFX.burst("ember", h.p + Vector3(sin(k * PI / 4), 0, cos(k * PI / 4)) * (h.a + h.b) * .5, Vector3.UP, c, .9)
	if p.global_position.distance_to(h.p) < 16:
		Audio.play("blast", h.p, randf_range(.9, 1.1))
		VFX.shake(.18)
		VFX.light(h.p + Vector3.UP, c, 3, 6)
	if hit:
		p.take(h.d, h.p, o)
