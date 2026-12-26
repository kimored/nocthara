extends Layout
## Pianta del dungeon vivente: forgia al centro, trono collegato alla forgia, tre sigilli e 3-5 stanze facoltative (6-8 in tutto).
## I primi "tronchi" corridoi formano un albero sempre percorribile; quelli dopo sono scorciatoie che il dungeon apre e chiude.
const NOMI := ["Cripta dei Giurati", "Ossario Basso", "Cappella Muta", "Galleria delle Urne", "Sala dei Ceri", "Loculi Sommersi", "Tomba dei Fabbri", "Navata Spezzata"]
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
	_bake()

func _size(kind: String) -> Vector2i:
	match kind:
		"boss":
			return Vector2i(15, 15)
		"shrine":
			return Vector2i(rng.randi_range(6, 7), rng.randi_range(6, 7))
		"event", "elite":
			return Vector2i(rng.randi_range(9, 11), rng.randi_range(9, 11))
	return Vector2i(rng.randi_range(8, 11), rng.randi_range(8, 11))

func _prova(n: int) -> bool:
	_put_room(Rect2i(0, 0, 9, 9), "start", "cut", true)
	rooms[0].merge({"tipo": "forgia", "nome": "La Forgia", "padre": -1, "prof": 0})
	if not _nuova([0], "boss", "trono", "Trono del Re Ossario"):
		return false
	var nomi := _mischia(NOMI)
	var sig := _mischia(["lama", "ossa", "corona"])
	var opz := ["elite"] + (["fonte"] if n > 6 else []) + ["dura"] + (["normale"] if n > 7 else [])
	opz = _mischia(opz)
	# due stanze accanto alla forgia: la prima e' sempre un combattimento normale
	if not _nuova([0], "combat", "normale", nomi.pop_back()):
		return false
	var o: String = opz.pop_back()
	if not _stanza([0], o, nomi):
		return false
	for i in 3:
		if not _nuova([2, 3] if i < 2 else range(2, rooms.size()), "event", "sigillo", {"lama": "Sigillo della Lama", "ossa": "Sigillo delle Ossa", "corona": "Sigillo della Corona"}[sig[i]]):
			return false
		rooms[-1].sigillo = sig[i]
	while opz.size():
		if not _stanza(range(2, rooms.size()), opz.pop_back(), nomi):
			return false
	tronchi = cors.size()
	for a in range(2, rooms.size()):
		for b in range(a + 1, rooms.size()):
			_loop(a, b)
	return rooms.size() == n + 2 and (cors.size() > tronchi or tries > 60)  # meglio se c'e' almeno una scorciatoia

func _stanza(da: Array, tipo: String, nomi: Array) -> bool:
	return _nuova(da, {"fonte": "shrine", "elite": "elite"}.get(tipo, "combat"), tipo, "Fonte Nera" if tipo == "fonte" else nomi.pop_back())

func _nuova(da: Array, kind: String, tipo: String, nome: String) -> bool:
	for t in 60:
		var p: int = da[rng.randi() % da.size()]
		if rooms[p].doors.size() < 4 and _attach(p, rng.randi() % 4, kind, true):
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
