extends Layout
## Pianta del dungeon vivente: forgia al centro, trono collegato alla forgia, tre sigilli e 3-5 stanze facoltative (6-8 in tutto).
## I primi "tronchi" corridoi formano un albero sempre percorribile; quelli dopo sono scorciatoie che il dungeon apre e chiude.
const Ambienti := preload("res://scripts/vivo/ambienti.gd")
var mazzo := []  # ambienti ancora da usare: nessuna stanza si ripete nella stessa discesa
var amb := {}
var tronchi := 0

func genera(sd: int) -> void:
	seed_ = sd
	for t in 400:
		tries = t
		rng.seed = hash(sd + t * 7919)
		_f = {}
		rooms = []
		cors = []
		if _prova(6 + absi(hash(sd)) % 3):
			break
	_pulisci()
	_bake()

## Toglie gli angoli di pavimento staccati dal resto: niente nemici irraggiungibili
func _pulisci() -> void:
	var fila := [Vector2i(rooms[0].r.position + rooms[0].r.size / 2)]
	var visti := {fila[0]: true}
	while fila.size():
		var q: Vector2i = fila.pop_back()
		for d in DIRS:
			if _f.has(q + d) and not visti.has(q + d):
				visti[q + d] = true
				fila.append(q + d)
	for q in _f.keys():
		if not visti.has(q):
			_f.erase(q)

func _size(kind: String) -> Vector2i:
	if kind == "boss":
		return Vector2i(15, 15)
	if kind == "shrine":
		return Vector2i(rng.randi_range(6, 8), rng.randi_range(6, 8))
	var a := rng.randi_range(amb.dim[0], amb.dim[1])
	var b := rng.randi_range(amb.dim[2], amb.dim[3])
	return Vector2i(a, b) if rng.randf() < 0.5 else Vector2i(b, a)

func _pesca() -> void:
	if mazzo.is_empty():
		mazzo = _mischia(Ambienti.TUTTI.keys())
	amb = Ambienti.TUTTI[mazzo[-1]]

## Forme in piu' rispetto a quelle di Nocthara: pozzi nel pavimento, due camere con strettoia, taglio diagonale
func _put_room(R: Rect2i, kind: String, shape: String, main: bool) -> void:
	if kind in ["boss", "start", "shrine"]:
		super(R, kind, shape, main)
		return
	var f: String = amb.forme[rng.randi() % amb.forme.size()]
	super(R, kind, f, main)
	var s := R.size
	var c := Vector2i((s.x - 1) / 2, (s.y - 1) / 2)
	for y in s.y:
		for x in s.x:
			if x in [c.x, c.x + 1] or y in [c.y, c.y + 1]:
				continue
			var via := false
			match f:
				"pozzi":
					via = mini(x, s.x - 1 - x) in [2, 3] and mini(y, s.y - 1 - y) in [2, 3]
				"doppia":
					via = absi(x - c.x) <= 1 or x == c.x + 2 if s.x > s.y else absi(y - c.y) <= 1 or y == c.y + 2
				"diagonale":
					via = absf((x + 0.5) / s.x - (y + 0.5) / s.y) > 0.56
			if via:
				_f.erase(R.position + Vector2i(x, y))

func _prova(n: int) -> bool:
	mazzo = []
	_put_room(Rect2i(0, 0, rng.randi_range(8, 10), rng.randi_range(8, 10)), "start", ["cut", "oval", "notch"][rng.randi() % 3], true)
	rooms[0].merge({"tipo": "forgia", "nome": "La Forgia", "padre": -1, "prof": 0, "amb": Ambienti.CASA})
	if not _nuova([0], "boss", "trono", "Trono del Re Ossario"):
		return false
	rooms[1].amb = {"st": ["cata", "pris", "sanc"][rng.randi() % 3], "luce": ["ffa050", "ff5a38", "a878ff"][rng.randi() % 3], "pav": [6.4, 0.4, 0.5, 1.0, Color.WHITE]}
	var sig := _mischia(["lama", "ossa", "corona"])
	var opz := ["elite"] + (["fonte"] if n > 6 else []) + ["dura"] + (["normale"] if n > 7 else [])
	opz = _mischia(opz)
	# due stanze accanto alla forgia: la prima e' sempre un combattimento normale
	if not _nuova([0], "combat", "normale", ""):
		return false
	for i in 1 + rng.randi() % 2:
		if not _stanza([0], opz.pop_back()):
			return false
	for i in 3:
		if not _nuova(range(2, rooms.size()) if i < 2 else range(2, rooms.size()), "event", "sigillo", {"lama": "Sigillo della Corruzione", "ossa": "Sigillo della Cripta", "corona": "Sigillo dell'Armatura"}[sig[i]]):
			return false
		rooms[-1].sigillo = sig[i]
	while opz.size():
		if not _stanza(range(2, rooms.size()), opz.pop_back()):
			return false
	tronchi = cors.size()
	for a in range(2, rooms.size()):
		for b in range(a + 1, rooms.size()):
			_loop(a, b)
	return rooms.size() == n + 2 and (cors.size() > tronchi or tries > 60)  # meglio se c'e' almeno una scorciatoia

func _stanza(da: Array, tipo: String) -> bool:
	return _nuova(da, {"fonte": "shrine", "elite": "elite"}.get(tipo, "combat"), tipo, "Fonte Nera" if tipo == "fonte" else "")

func _nuova(da: Array, kind: String, tipo: String, nome: String) -> bool:
	if kind != "boss":
		_pesca()
	for t in 60:
		var p: int = da[rng.randi() % da.size()]
		if rooms[p].doors.size() < 4 and _attach(p, rng.randi() % 4, kind, true):
			if kind != "boss":
				mazzo.pop_back()
				rooms[-1].amb = amb
				if nome == "":
					nome = amb.nomi[rng.randi() % 3]
			rooms[-1].merge({"tipo": tipo, "nome": nome, "padre": p, "prof": int(rooms[p].prof) + 1})
			return true
	return false

func _mischia(a: Array) -> Array:
	var o := a.duplicate()
	for i in range(o.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var x = o[i]
		o[i] = o[j]
		o[j] = x
	return o

func altra(c: int, r: int) -> int:
	return cors[c].b if cors[c].a == r else cors[c].a

## Punto in cui il corridoio tocca la stanza
func soglia(c: int, r: int, off := 0.0) -> Vector3:
	var q: Rect2i = cors[c].rect
	var R: Rect2i = rooms[r].r
	if cors[c].hz:
		var dx := R.position.x >= q.end.x
		return Vector3((q.end.x if dx else q.position.x) * 2 + (-off if dx else off), 0, q.position.y * 2 + 2)
	var giu := R.position.y >= q.end.y
	return Vector3(q.position.x * 2 + 2, 0, (q.end.y if giu else q.position.y) * 2 + (-off if giu else off))

func distanza(r: int, p: Vector3) -> float:
	var R: Rect2i = rooms[r].r
	return maxf(maxf(maxf(R.position.x * 2 - p.x, p.x - R.end.x * 2), maxf(R.position.y * 2 - p.z, p.z - R.end.y * 2)), 0)

func foglia(r: int) -> bool:
	for i in tronchi:
		if cors[i].a == r:
			return false
	return true
