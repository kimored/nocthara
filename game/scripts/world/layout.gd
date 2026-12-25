class_name Layout extends RefCounted
## Pianta procedurale con seme: stanze di forma varia unite da corridoi rettilinei, connesse per costruzione.
## Ogni stanza ha sempre libera la croce centrale; ogni corridoio arriva a quella croce: nessuna stanza è irraggiungibile.
const C := 2.0  ## lato cella in metri
const DIRS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
var rng := RandomNumberGenerator.new()
var W := 0
var H := 0
var cells: PackedInt32Array  ## -1 pieno, 0..999 stanza, 1000+ corridoio
var rooms: Array[Dictionary] = []  ## {id, kind, r:Rect2i, c:Vector3, doors:[idx], main, shape}
var cors: Array[Dictionary] = []  ## {a,b,rect,dir,lane,pa,pb,secret}
var block: PackedByteArray  ## griglia da 1 m: 0 libero, 1 muro, 2 ostacolo alto, 3 ostacolo basso
var cover := PackedByteArray()  ## quanti ostacoli coprono ogni casella
var nav := AStarGrid2D.new()
var seed_ := 0
var tries := 0
var _f := {}

func generate(n: int, sd: int, boss := true) -> void:
	seed_ = sd
	for t in 60:
		tries = t
		rng.seed = hash(sd + t * 7919)
		_f = {}
		rooms = []
		cors = []
		if _try(n, boss):
			break
	_bake()

func _try(n: int, boss: bool) -> bool:
	_put_room(Rect2i(0, 0, 7, 7), "start", "cut", true)
	var nm := maxi(int(ceil(n * .62)), 4)
	var elite_at := nm / 2
	var ambush_at := nm - 2 if nm > 4 else -1
	var last := 0
	var ld := -1
	for i in range(1, nm):
		var kind := "boss" if i == nm - 1 and boss else ("exit" if i == nm - 1 else ("elite" if i == elite_at else ("ambush" if i == ambush_at else "combat")))
		var ok := false
		for t in 40:
			var d := rng.randi() % 4
			if ld >= 0 and (d == (ld + 2) % 4 or (d == ld and rng.randf() < .35)):
				continue
			if _attach(last, d, kind, true):
				ld = d
				ok = true
				break
		if not ok:
			return false
		last = rooms.size() - 1
	var side := ["treasure", "shrine", "secret", "event", "combat", "combat", "secret", "treasure"]
	var k := 0
	while rooms.size() < n and k < side.size():
		for t in 40:
			if _attach(rng.randi() % (nm - 1), rng.randi() % 4, side[k], false):
				break
		k += 1
	for a in rooms.size():
		for b in range(a + 1, rooms.size()):
			_loop(a, b)
	return rooms.size() >= n - 1

func _size(kind: String) -> Vector2i:
	match kind:
		"boss":
			return Vector2i(15, 15)
		"secret":
			return Vector2i(rng.randi_range(4, 5), rng.randi_range(4, 5))
		"treasure", "shrine":
			return Vector2i(rng.randi_range(5, 6), rng.randi_range(5, 6))
		"ambush", "elite", "event", "exit":
			return Vector2i(rng.randi_range(8, 10), rng.randi_range(8, 10))
	return Vector2i(rng.randi_range(6, 11), rng.randi_range(6, 11)) if rng.randf() < .7 else (Vector2i(rng.randi_range(5, 6), rng.randi_range(11, 14)) if rng.randf() < .5 else Vector2i(rng.randi_range(11, 14), rng.randi_range(5, 6)))

func _attach(ia: int, d: int, kind: String, main: bool) -> bool:
	var A: Rect2i = rooms[ia].r
	var s := _size(kind)
	var dv: Vector2i = DIRS[d]
	var L := rng.randi_range(2, 6) if kind != "secret" else 2
	var hz := dv.x != 0
	var la := _lane(A, hz)
	var lb := rng.randi_range(1, (s.y if hz else s.x) - 3) if kind != "boss" else (s.x / 2 - 1)
	var p := Vector2i.ZERO
	if hz:
		p = Vector2i(A.end.x + L if dv.x > 0 else A.position.x - L - s.x, la - lb)
	else:
		p = Vector2i(la - lb, A.end.y + L if dv.y > 0 else A.position.y - L - s.y)
	var B := Rect2i(p, s)
	if not _free(B.grow(2), -1):
		return false
	var cr := Rect2i(Vector2i(A.end.x if dv.x > 0 else B.end.x, la), Vector2i(L, 2)) if hz else Rect2i(Vector2i(la, A.end.y if dv.y > 0 else B.end.y), Vector2i(2, L))
	if not _free(cr.grow_individual(0 if hz else 1, 1 if hz else 0, 0 if hz else 1, 1 if hz else 0), -1):
		return false
	_put_room(B, kind, "", main)
	_corridor(ia, rooms.size() - 1, cr, d)
	return true

func _lane(R: Rect2i, hz: bool) -> int:
	return rng.randi_range(R.position.y + 1, R.end.y - 3) if hz else rng.randi_range(R.position.x + 1, R.end.x - 3)

func _free(R: Rect2i, _skip: int) -> bool:
	for y in range(R.position.y, R.end.y):
		for x in range(R.position.x, R.end.x):
			if _f.has(Vector2i(x, y)):
				return false
	return true

func _put_room(R: Rect2i, kind: String, shape: String, main: bool) -> void:
	var id := rooms.size()
	var s := R.size
	if shape == "":
		shape = "cut" if kind == "boss" else ("rect" if mini(s.x, s.y) < 6 else ["rect", "cut", "cut", "oval", "cross", "notch", "ell", "bays"][rng.randi() % 8])
	var cut := rng.randi_range(1, 2) if kind != "boss" else 4
	var q := Vector2i(rng.randi_range(2, maxi(2, s.x / 2 - 1)), rng.randi_range(2, maxi(2, s.y / 2 - 1)))
	var qc := rng.randi() % 4
	var ca := (s.x - 1) / 2
	var cb := (s.y - 1) / 2
	for y in s.y:
		for x in s.x:
			var dx := mini(x, s.x - 1 - x)
			var dy := mini(y, s.y - 1 - y)
			var on := true
			match shape:
				"cut":
					on = dx + dy >= cut
				"oval":
					on = pow((x + .5 - s.x * .5) / (s.x * .5), 2) + pow((y + .5 - s.y * .5) / (s.y * .5), 2) <= 1.08
				"cross":
					on = dx >= s.x / 4 or dy >= s.y / 4
				"notch":
					on = not (dx < 2 and dy < 2)
				"ell":
					on = not ((x < q.x if qc % 2 == 0 else x >= s.x - q.x) and (y < q.y if qc < 2 else y >= s.y - q.y))
				"bays":
					on = not ((dx == 0 and y % 3 == 1) or (dy == 0 and x % 3 == 1))
			if x in [ca, ca + 1] or y in [cb, cb + 1]:
				on = true
			if on:
				_f[R.position + Vector2i(x, y)] = id
	rooms.append({"id": id, "kind": kind, "r": R, "c": Vector3(R.position.x + ca + 1, 0, R.position.y + cb + 1) * C, "doors": [], "main": main, "shape": shape})

func _corridor(a: int, b: int, cr: Rect2i, d: int) -> void:
	var hz: bool = DIRS[d].x != 0
	var id := cors.size()
	for y in range(cr.position.y, cr.end.y):
		for x in range(cr.position.x, cr.end.x):
			_f[Vector2i(x, y)] = 1000 + id
	for ri in [a, b]:  # scava la corsia fino alla croce centrale
		var R: Rect2i = rooms[ri].r
		var pos: bool = (hz and cr.position.x >= R.end.x) or (not hz and cr.position.y >= R.end.y)
		for k in 2:
			if hz:
				for x in range(R.position.x + (R.size.x - 1) / 2 if pos else R.position.x, R.end.x if pos else R.position.x + (R.size.x - 1) / 2 + 1):
					_f[Vector2i(x, cr.position.y + k)] = ri
			else:
				for y in range(R.position.y + (R.size.y - 1) / 2 if pos else R.position.y, R.end.y if pos else R.position.y + (R.size.y - 1) / 2 + 1):
					_f[Vector2i(cr.position.x + k, y)] = ri
		rooms[ri].doors.append(id)
	cors.append({"id": id, "a": a, "b": b, "rect": cr, "hz": hz, "secret": rooms[b].kind == "secret"})

func _loop(a: int, b: int) -> void:
	var A: Dictionary = rooms[a]
	var B: Dictionary = rooms[b]
	var no := ["boss", "secret", "ambush", "start"]
	if A.kind in no or B.kind in no or rng.randf() < .35:
		return
	for c in cors:
		if (c.a == a and c.b == b) or (c.a == b and c.b == a):
			return
	for hz in [true, false]:
		var P: Rect2i = A.r
		var Q: Rect2i = B.r
		var swap := false
		if (hz and P.position.x > Q.position.x) or (not hz and P.position.y > Q.position.y):
			var t := P
			P = Q
			Q = t
			swap = true
		var gap := (Q.position.x - P.end.x) if hz else (Q.position.y - P.end.y)
		if gap < 2 or gap > 8:
			continue
		var lo := maxi(P.position.y, Q.position.y) + 1 if hz else maxi(P.position.x, Q.position.x) + 1
		var hi := mini(P.end.y, Q.end.y) - 3 if hz else mini(P.end.x, Q.end.x) - 3
		if hi < lo:
			continue
		var l := rng.randi_range(lo, hi)
		var cr := Rect2i(P.end.x, l, gap, 2) if hz else Rect2i(l, P.end.y, 2, gap)
		if not _free(cr.grow_individual(0 if hz else 1, 1 if hz else 0, 0 if hz else 1, 1 if hz else 0), -1):
			continue
		_corridor(b if swap else a, a if swap else b, cr, 0 if hz else 1)
		return

func _bake() -> void:
	var mn := Vector2i(9999, 9999)
	var mx := -mn
	for k in _f:
		mn = mn.min(k)
		mx = mx.max(k)
	mn -= Vector2i(2, 2)
	mx += Vector2i(3, 3)
	W = mx.x - mn.x
	H = mx.y - mn.y
	cells.resize(W * H)
	cells.fill(-1)
	for k in _f:
		cells[(k.y - mn.y) * W + k.x - mn.x] = _f[k]
	for r in rooms:
		r.r.position -= mn
		r.c -= Vector3(mn.x, 0, mn.y) * C
	for c in cors:
		c.rect.position -= mn
	block.resize(W * H * 4)
	block.fill(1)
	cover.resize(W * H * 4)
	cover.fill(0)
	nav.region = Rect2i(0, 0, W * 2, H * 2)
	nav.cell_size = Vector2.ONE
	nav.offset = Vector2(.5, .5)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	for y in H * 2:
		for x in W * 2:
			set_block(x, y, 0 if cells[(y / 2) * W + x / 2] >= 0 else 1)
	_f = {}

func set_block(x: int, y: int, v: int) -> void:
	block[y * W * 2 + x] = v
	nav.set_point_solid(Vector2i(x, y), v > 0)
## Occupa i metri coperti da un ostacolo
func occupy(p: Vector3, hx: float, hz: float, v: int) -> void:
	for y in range(floori(p.z - hz + .3), ceili(p.z + hz - .3)):
		for x in range(floori(p.x - hx + .3), ceili(p.x + hx - .3)):
			var b := at(x, y)
			if b != 1:
				cover[y * W * 2 + x] += 1
				if b == 0:
					set_block(x, y, v)
## Sagoma vera di un ostacolo, anche ruotato: chiude le caselle col centro dentro, sconsiglia quelle dove si passa a fatica
func stamp(p: Vector3, hx: float, hz: float, yaw: float, v: int) -> void:
	var r := Vector2(hx, hz).length() + .5
	for y in range(floori(p.z - r), ceili(p.z + r)):
		for x in range(floori(p.x - r), ceili(p.x + r)):
			if at(x, y) == 1:
				continue
			var q := Vector3(x + .5 - p.x, 0, y + .5 - p.z).rotated(Vector3.UP, -yaw)
			var g := Vector2(maxf(absf(q.x) - hx, 0), maxf(absf(q.z) - hz, 0)).length()
			if g < .05 and v:
				cover[y * W * 2 + x] += 1
				if at(x, y) == 0:
					set_block(x, y, v)
			elif g < .5:
				nav.set_point_weight_scale(Vector2i(x, y), 5.0)
## Toglie un oggetto rotto (stesse misure usate in occupy): la casella resta chiusa se la copre anche altro
func vacate(p: Vector3, hx: float, hz: float) -> void:
	for y in range(floori(p.z - hz + .3), ceili(p.z + hz - .3)):
		for x in range(floori(p.x - hx + .3), ceili(p.x + hx - .3)):
			if at(x, y) > 1:
				var i := y * W * 2 + x
				cover[i] = maxi(cover[i] - 1, 0)
				if cover[i] == 0:
					set_block(x, y, 0)
func release(p: Vector3, hx: float, hz: float) -> void:
	for y in range(floori(p.z - hz), ceili(p.z + hz)):
		for x in range(floori(p.x - hx), ceili(p.x + hx)):
			if at(x, y) > 1 or (at(x, y) == 1 and cell(x / 2, y / 2) >= 0):
				set_block(x, y, 0)
func at(x: int, y: int) -> int:
	return block[y * W * 2 + x] if x >= 0 and y >= 0 and x < W * 2 and y < H * 2 else 1
func cell(x: int, y: int) -> int:
	return cells[y * W + x] if x >= 0 and y >= 0 and x < W and y < H else -1
func room_at(p: Vector3) -> int:
	return cell(floori(p.x / C), floori(p.z / C))

func solid(p: Vector3) -> bool:
	var v := at(floori(p.x), floori(p.z))
	return v == 1 or v == 2
func walkable(p: Vector3) -> bool:
	return at(floori(p.x), floori(p.z)) == 0
func blocked(a: Vector3, b: Vector3) -> bool:
	var d := b - a
	d.y = 0
	var n := ceili(d.length() / .45)
	for i in range(1, n):
		if solid(a + d * (float(i) / n)):
			return true
	return false
## Pareti e cancelli chiusi in mezzo (pilastri e arredi non contano): nessuna abilità deve scegliere un bersaglio al di là
func muro(a: Vector3, b: Vector3) -> bool:
	var d := b - a
	d.y = 0
	var n := ceili(d.length() / .45)
	for i in range(1, n):
		var q := a + d * (float(i) / n)
		if at(floori(q.x), floori(q.z)) == 1:
			return true
	return false
func ray(from: Vector3, dir: Vector3, dist: float) -> Vector3:
	var best := from
	var t := .25
	while t <= dist:
		var q := from + dir * t
		if solid(q):
			break
		if walkable(q):
			best = q
		t += .25
	return best
func find_path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var o := PackedVector3Array()
	var p := _near(a)
	var q := _near(b)
	if p.x < 0 or q.x < 0:
		return o
	for v in nav.get_point_path(p, q, true):
		o.append(Vector3(v.x, 0, v.y))
	if o.size() > 1:
		o.remove_at(0)
	return o
func _near(p: Vector3) -> Vector2i:
	var c := Vector2i(floori(p.x), floori(p.z))
	for r in 4:
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) == r and at(c.x + x, c.y + y) == 0:
					return c + Vector2i(x, y)
	return Vector2i(-1, -1)
func free_spot(p: Vector3, fb: Vector3) -> Vector3:
	if walkable(p) and not blocked(fb, p):
		return Vector3(p.x, 0, p.z)
	for r in range(1, 6):
		for k in 8 * r:
			var a := TAU * k / (8 * r)
			var q := p + Vector3(sin(a), 0, cos(a)) * r
			if walkable(q) and not blocked(fb, q):
				return Vector3(q.x, 0, q.z)
	return fb
func rand_spot(room: Dictionary, margin := 1.2) -> Vector3:
	var R: Rect2i = room.r
	for t in 40:
		var p := Vector3(rng.randf_range(R.position.x, R.end.x), 0, rng.randf_range(R.position.y, R.end.y)) * C
		if room_at(p) == room.id and walkable(p) and walkable(p + Vector3(margin, 0, 0)) and walkable(p - Vector3(margin, 0, 0)) and walkable(p + Vector3(0, 0, margin)) and walkable(p - Vector3(0, 0, margin)):
			return p
	return room.c
## Verifica di completabilità: numero di stanze non raggiungibili a piedi dalla partenza
func unreachable() -> int:
	var seen := {}
	var s := _near(rooms[0].c)
	var q := [s]
	seen[s] = true
	while q.size():
		var p: Vector2i = q.pop_back()
		for d in DIRS:
			var n: Vector2i = p + d
			if not seen.has(n) and at(n.x, n.y) == 0:
				seen[n] = true
				q.append(n)
	var bad := 0
	for r in rooms:
		if not seen.has(_near(r.c)):
			bad += 1
	return bad
