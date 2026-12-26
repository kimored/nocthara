class_name Swarm extends Node3D
## Pugnali automatici: simulazione senza nodi e un solo disegno (MultiMesh). Oltre il limite visivo il colpo va a segno comunque.
var L := []
var mm := MultiMesh.new()
var cap := 100

func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	cap = VFX.lim("swarm")
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _mesh()
	mm.instance_count = cap
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-500, -5, -500), Vector3(1000, 20, 1000))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = Mats.shader("swarm")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func _mesh() -> Mesh:  # due piani incrociati: punta a +Z, scia dietro
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ax in [Vector3.RIGHT, Vector3.UP]:
		for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			st.set_uv(Vector2(q[0], q[1]))
			st.add_vertex(ax * (q[0] - .5) * .26 + Vector3(0, 0, lerpf(-1.05, .35, q[1])))
	return st.commit()

func volley(from: Vector3, n: int, mult: float, o: Dictionary, col: Color, first: Enemy = null) -> void:
	var p := Run.cur.player
	var T := Run.cur.near_enemies(from, 11).filter(func(e): return not e.dead and not e.untargetable)
	if first and not first in T:
		T.push_front(first)
	if T.is_empty():
		return
	T.sort_custom(func(a, b): return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
	if first and is_instance_valid(first) and not first.dead:
		T.erase(first)
		T.push_front(first)
	Audio.play("throw", from, randf_range(1.1, 1.35))
	for i in n:
		var e: Enemy = T[i % T.size()]
		if L.size() >= cap:
			_hit(e, mult, o, col, false)
			continue
		var a := TAU * (i + randf() * .4) / n
		var up := Vector3(cos(a), .55 + .5 * randf(), sin(a)).normalized()
		L.append({"p": from + up * .5, "v": up * randf_range(7, 10), "e": e, "t": 0.0, "w": .07 + .022 * i, "m": mult, "o": o, "c": col})

func _hit(e: Enemy, mult: float, o: Dictionary, col: Color, fx := true) -> void:
	var p := Run.cur.player
	if not is_instance_valid(e) or e.dead:
		return
	var old := VFX.pri
	VFX.pri = 0
	if fx:
		VFX.flare(e.center(), .9, col, .14)
	if o.get("poison", 0) > 0:
		p.poison(e, o.poison)
	p.deal(e, mult, o.duplicate())
	VFX.pri = old

func _physics_process(dt: float) -> void:
	var i := 0
	while i < L.size():
		var b: Dictionary = L[i]
		b.t += dt
		var alive: bool = is_instance_valid(b.e) and not b.e.dead
		if not alive and b.t < 1.4:
			var o := Run.cur.player.nearest(b.p, 8)
			if o:
				b.e = o
				alive = true
		if b.t < b.w or not alive:
			b.v *= exp(-3.5 * dt)
		else:
			var d: Vector3 = b.e.center() - b.p
			var k := clampf((b.t - b.w) * 9.0, 0, 1)
			b.v = (b.v as Vector3).lerp(d.normalized() * 30.0, clampf(dt * (10 + 40 * k), 0, 1))
			if d.length() < b.e.radius + .35 + b.v.length() * dt:
				L.remove_at(i)
				_hit(b.e, b.m, b.o, b.c)
				continue
		b.p += b.v * dt
		if b.t > 1.8:
			L.remove_at(i)
			continue
		i += 1

func _process(_dt: float) -> void:
	var n := mini(L.size(), cap)
	mm.visible_instance_count = n
	for i in n:
		var b: Dictionary = L[i]
		var z: Vector3 = (b.v as Vector3).normalized() if b.v.length() > .1 else Vector3.FORWARD
		var x := Vector3.UP.cross(z).normalized() if absf(z.y) < .98 else Vector3.RIGHT
		mm.set_instance_transform(i, Transform3D(Basis(x, z.cross(x), z * clampf(b.v.length() / 22.0, .55, 1.3)), b.p))
		mm.set_instance_color(i, b.c)
