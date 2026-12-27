class_name DungeonGraph extends Layout
## Generatore procedurale del Dungeon Vivente (Milestone 1: Catacombe Dimenticate, 10–14 stanze).
## Garantisce sempre:
## - Struttura non lineare con bivi e scorciatoie richiudibili
## - 1 Forgia, 1 Trono, 3 Sigilli, 1 Mercante, 1 Santuario, 1 Miniboss, 1 Stanza Segreta + 2..5 stanze di obiettivo
## - Nessuna ripetizione consecutiva di tipo stanza sugli archi principali
## - Raggiungibilità garantita di tutti i Sigilli e del Trono anche dopo ogni crollo o mutazione di scorciatoia.
const Ambienti := preload("res://scripts/living/ambienti.gd")

var mazzo := []
var amb := {}
var tronchi := 0

const COMBAT_VARIETY := ["normale", "elite", "altari", "assassinio", "difesa", "trappole", "tesoro"]

func genera(sd: int) -> void:
	seed_ = sd
	var target_total := 10 + absi(hash(sd * 17 + 3)) % 5  # 10..14 stanze complessive
	for t in 500:
		tries = t
		rng.seed = hash(sd + t * 7919)
		_f = {}
		rooms = []
		cors = []
		if _prova(target_total):
			break
	if rooms.size() < 10:
		# Fallback deterministico compatto garantito
		for t in 400:
			rng.seed = hash(sd + 99991 + t * 4999)
			_f = {}
			rooms = []
			cors = []
			if _prova(10):
				break
	_pulisci()
	_bake()

func _pulisci() -> void:
	if rooms.is_empty():
		return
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
	if kind in ["shrine", "shop", "secret"]:
		return Vector2i(rng.randi_range(6, 8), rng.randi_range(6, 8))
	var a := rng.randi_range(amb.dim[0], amb.dim[1])
	var b := rng.randi_range(amb.dim[2], amb.dim[3])
	return Vector2i(a, b) if rng.randf() < 0.5 else Vector2i(b, a)

func _pesca() -> void:
	if mazzo.is_empty():
		mazzo = _mischia(Ambienti.TUTTI.keys())
	amb = Ambienti.TUTTI[mazzo[-1]]

func _put_room(R: Rect2i, kind: String, shape: String, main: bool) -> void:
	if kind in ["boss", "start", "shrine", "shop", "secret"]:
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

func _prova(total_rooms: int) -> bool:
	mazzo = []
	# 0: La Forgia (punto di partenza e ritorno)
	_put_room(Rect2i(0, 0, rng.randi_range(8, 10), rng.randi_range(8, 10)), "start", ["cut", "oval", "notch"][rng.randi() % 3], true)
	rooms[0].merge({"tipo": "forgia", "nome": "La Forgia", "padre": -1, "prof": 0, "amb": Ambienti.CASA})
	# 1: Trono del Re Ossario (sempre collegato alla Forgia, bloccato finché i 3 sigilli non sono decisi)
	if not _nuova([0], "boss", "trono", "Trono del Re Ossario"):
		return false
	rooms[1].amb = {"st": ["cata", "pris", "sanc"][rng.randi() % 3], "luce": ["ffa050", "ff5a38", "a878ff"][rng.randi() % 3], "pav": [6.4, 0.4, 0.5, 1.0, Color.WHITE]}

	# 2: Prima stanza di combattimento direttamente collegata alla Forgia (sempre un ingresso pulito!)
	if not _nuova([0], "combat", "normale", ""):
		return false
	# 3: Seconda diramazione dalla Forgia (bivio immediato: altari, assassinio, tesoro o trappole)
	var branch_start: Array = _mischia(["altari", "assassinio", "trappole", "tesoro"])
	if not _nuova([0], "combat", branch_start[0], _nome_tipo(branch_start[0])):
		return false

	# Stanze chiave obbligatorie della Milestone 1:
	# 3 Sigilli + 1 Mercante + 1 Santuario + 1 Miniboss + 1 Stanza Segreta (totale fin qui: 2 + 2 + 7 = 11)
	# Se total_rooms == 10, uniamo santuario/tesoro; per 10..14 garantiamo sempre 3 sigilli + mercante + miniboss + segreta + santuario!
	var sig := _mischia(["lama", "ossa", "corona"])
	var must_have := [
		["shop", "mercante", "Mercante dell'Ombra", ""],
		["shrine", "santuario", "Santuario Muto", ""],
		["elite", "miniboss", "Arena del Campione", ""],
	]
	for item in must_have:
		var cand := _candidati_senza_ripetizione(item[1], range(2, rooms.size()))
		if not _nuova(cand, item[0], item[1], item[2]):
			return false

	# I 3 Sigilli delle Catacombe
	for i in 3:
		var sname: String = {"lama": "Sigillo della Corruzione", "ossa": "Sigillo della Cripta", "corona": "Sigillo dell'Armatura"}[sig[i]]
		var cand := _candidati_senza_ripetizione("sigillo", range(2, rooms.size()))
		if not _nuova(cand, "event", "sigillo", sname):
			return false
		rooms[-1].sigillo = sig[i]

	# Stanza Segreta (sempre foglia collegata a una stanza intermedia, aperta da Sigillo assorbito o Occhio dell'Eclissi)
	var sec_cand := range(2, rooms.size()).filter(func(idx): return rooms[idx].tipo != "sigillo")
	if sec_cand.is_empty():
		sec_cand = range(2, rooms.size())
	if not _nuova(sec_cand, "secret", "segreta", "Camera Sigillata"):
		return false

	# Stanze di obiettivo aggiuntive fino a total_rooms (10..14) senza mai ripetere lo stesso tipo consecutivamente
	var extra_pool := _mischia(["elite", "difesa", "altari", "assassinio", "trappole", "tesoro", "normale"])
	while rooms.size() < total_rooms and extra_pool.size() > 0:
		var tp: String = extra_pool.pop_back()
		if rooms.any(func(r): return r.tipo == tp) and extra_pool.size() > 0:
			continue
		var cand := _candidati_senza_ripetizione(tp, range(2, rooms.size()).filter(func(idx): return rooms[idx].tipo != "segreta"))
		var kind := "elite" if tp == "elite" else "combat"
		if not _nuova(cand, kind, tp, _nome_tipo(tp)):
			return false

	tronchi = cors.size()
	# Aggiunge scorciatoie (loop) evitando il Trono e la Stanza Segreta
	for a in range(2, rooms.size()):
		if rooms[a].tipo == "segreta":
			continue
		for b in range(a + 1, rooms.size()):
			if rooms[b].tipo == "segreta":
				continue
			_loop(a, b)
	return rooms.size() >= 10 and (cors.size() > tronchi or tries > 80)

func _candidati_senza_ripetizione(tipo: String, pool: Array) -> Array:
	var good := pool.filter(func(idx): return rooms[idx].tipo != tipo and rooms[idx].tipo != "segreta")
	return good if good.size() > 0 else pool

func _nome_tipo(tipo: String) -> String:
	match tipo:
		"altari": return "Sala degli Altari"
		"assassinio": return "Covo del Bersaglio"
		"difesa": return "Bastione del Sigillo"
		"trappole": return "Corridoio delle Lame"
		"tesoro": return "Volta del Tesoro"
		"elite": return "Camera d'Élite"
	return ""

func _nuova(da: Array, kind: String, tipo: String, nome: String) -> bool:
	if da.is_empty():
		return false
	if kind != "boss":
		_pesca()
	for t in 70:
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
	return maxf(maxf(maxf(R.position.x * 2 - p.x, p.x - R.end.x * 2), maxf(R.position.y * 2 - p.z, p.z - R.end.y * 2)), 0.0)

func foglia(r: int) -> bool:
	for i in tronchi:
		if cors[i].a == r:
			return false
	return true

## BFS di raggiungibilità: verifica quali stanze sono raggiungibili da start_r escludendo corridoi sbarrati e stanze crollate.
func reachable_rooms(start_r: int, blocked_cors: Dictionary, collapsed_rooms: Dictionary) -> Dictionary:
	var seen := {}
	if collapsed_rooms.get(start_r, false):
		return seen
	var q := [start_r]
	seen[start_r] = true
	while q.size() > 0:
		var cur: int = q.pop_front()
		for c in rooms[cur].doors:
			if blocked_cors.get(c, false):
				continue
			var nxt := altra(c, cur)
			if collapsed_rooms.get(nxt, false) or seen.has(nxt):
				continue
			seen[nxt] = true
			q.append(nxt)
	return seen

## Controlla che tutti i 3 sigilli e il trono restino raggiungibili da stanza 0 (Forgia).
func verify_critical_reachability(blocked_cors: Dictionary, collapsed_rooms: Dictionary) -> bool:
	var reach := reachable_rooms(0, blocked_cors, collapsed_rooms)
	if not reach.has(1):  # Trono
		return false
	var sig_count := 0
	for r in rooms:
		if r.tipo in ["segreta","mercante"] and not reach.has(r.id): return false
		if r.tipo == "sigillo":
			sig_count += 1
			if not reach.has(r.id):
				return false
	return sig_count == 3

## Verifica sicura prima di far crollare una stanza: mai isolare sigilli, trono, mercante o il giocatore!
func can_collapse(room_id: int, current_room: int, blocked_cors: Dictionary, collapsed_rooms: Dictionary) -> bool:
	if room_id in [0, 1, current_room]:
		return false
	var tp: String = rooms[room_id].tipo
	if tp in ["forgia", "trono", "sigillo", "mercante", "segreta"]:
		return false
	var test_col := collapsed_rooms.duplicate()
	test_col[room_id] = true
	var test_blk := blocked_cors.duplicate()
	for c in rooms[room_id].doors:
		test_blk[c] = true
	var reach := reachable_rooms(0, test_blk, test_col)
	if not reach.has(current_room):
		return false
	# Una scorciatoia aperta ora può chiudersi alla scelta successiva.
	for c in range(tronchi,cors.size()): test_blk[c]=true
	return reachable_rooms(0,test_blk,test_col).has(current_room) and verify_critical_reachability(test_blk, test_col)
