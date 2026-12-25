extends Node
## Stato persistente del giocatore: progressione, inventario, missioni. Salvataggio con backup, versione e checksum.
signal updated
signal leveled(lv: int)
signal quest_ready(q: Dictionary)
signal toast(text: String, col: Color)

static var PATH := "user://%ssave.dat" % ("dev_" if "--dev" in OS.get_cmdline_user_args() else "")
const VERSION := 1
const INV_MAX := 60
var d: Dictionary
var has_save := false
var recovered := false
var _stats := {}
var _dirty := true

static func fresh() -> Dictionary:
	return {"ver": VERSION, "lv": 1, "xp": 0, "gold": 80, "sp": 0, "mats": {"iron": 2, "silk": 2, "essence": 0, "heart": 0}, "pot": {"hp": 3, "en": 2},
		"tree": {"shadowstep": 1, "knives": 1, "bladedance": 1}, "load": ["shadowstep", "knives", "bladedance"], "ult": "", "equip": {}, "inv": [], "cnt": {}, "claimed": [], "seen": [],
		"clears": {}, "rec": {}, "run": {}, "tut": false, "shop": {}, "time": 0.0}

func _ready() -> void:
	get_tree().auto_accept_quit = false
	d = fresh()
	load_game()
	if d.equip.is_empty():
		_starter()

func _starter() -> void:
	for s in ["weapon", "offhand", "armor", "boots"]:
		var it := Items.make(1, 0, s)
		it.new = false
		d.equip[s] = it
	_dirty = true

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST:
		Game.checkpoint()
		save_game()
		get_tree().quit()
	elif w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_GO_BACK_REQUEST:
		Game.checkpoint()
		save_game()

# ---------------------------------------------------------------- file
func save_game() -> void:
	if "--nosave" in OS.get_cmdline_user_args():
		return
	var body := JSON.stringify(d)
	var txt := body.sha256_text() + "\n" + body
	var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if not f:
		push_warning("salvataggio non riuscito")
		return
	f.store_string(txt)
	f.close()
	if _read(PATH + ".tmp").is_empty():
		return
	if FileAccess.file_exists(PATH) and not _read(PATH).is_empty():
		DirAccess.copy_absolute(PATH, PATH + ".bak")
	DirAccess.rename_absolute(PATH + ".tmp", PATH)
	has_save = true

func _read(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var t := FileAccess.get_file_as_string(p)
	var i := t.find("\n")
	if i < 0 or t.substr(i + 1).sha256_text() != t.substr(0, i):
		return {}
	var j = JSON.parse_string(t.substr(i + 1))
	return j if j is Dictionary and j.has("ver") else {}

func load_game() -> void:
	if "--nosave" in OS.get_cmdline_user_args():
		return
	var r := _read(PATH)
	if r.is_empty() and FileAccess.file_exists(PATH):
		DirAccess.copy_absolute(PATH, PATH + ".corrupt")
		r = _read(PATH + ".bak")
		recovered = not r.is_empty()
	if r.is_empty():
		return
	d = migrate(r)
	has_save = true
	_dirty = true

func migrate(r: Dictionary) -> Dictionary:
	var b := fresh()
	for k in b:
		if not r.has(k):
			r[k] = b[k]
	r.ver = VERSION
	return r

func reset_all() -> void:
	d = fresh()
	_starter()
	has_save = false
	save_game()
	updated.emit()

func touch() -> void:
	_dirty = true
	updated.emit()

# ---------------------------------------------------------------- statistiche
func stats() -> Dictionary:
	if not _dirty:
		return _stats
	var B: Dictionary = DB.bal.base
	var g := DB.growth(d.lv)
	var s := B.duplicate()
	s.hp = B.hp * g
	s.atk = B.atk * g
	s.def = B.def * g
	var L := {}
	for sl in d.equip:
		var it: Dictionary = d.equip[sl]
		var o := Items.stats(it)
		for k in o:
			s[k] = s.get(k, 0.0) + o[k]
		if it.leg != "":
			L[it.leg] = true
			for k in DB.items.leg[it.leg].get("pr", {}):
				s["p_" + k] = s.get("p_" + k, 0.0) + DB.items.leg[it.leg].pr[k]
	for n in d.tree:
		var t: Dictionary = DB.tree.get(n, {})
		if t.has("fx"):
			for k in t.fx:
				s[k] = s.get(k, 0.0) + t.fx[k] * d.tree[n]
	for k in DB.bal.caps:
		s[k] = minf(s.get(k, 0.0), DB.bal.caps[k])
	s["leg"] = L
	_stats = s
	_dirty = false
	return s

func power() -> int:
	var s := stats()
	return int(s.atk * (1 + s.crit * s.critd) * (1 + s.dmg) * s.aspd * 6 + s.hp * .6 + s.def * 4)

# ---------------------------------------------------------------- progressione
func add_xp(n: int) -> void:
	if d.lv >= DB.bal.max_level:
		return
	d.xp += n
	var up := false
	while d.lv < DB.bal.max_level and d.xp >= DB.xp_need(d.lv):
		d.xp -= DB.xp_need(d.lv)
		d.lv += 1
		d.sp += 2 if int(d.lv) % 5 == 0 else 1
		up = true
	if up:
		_dirty = true
		set_max("level", d.lv)
		leveled.emit(int(d.lv))
	updated.emit()

func add_gold(n: int) -> void:
	d.gold += n
	updated.emit()

func can_pay(c: Dictionary) -> bool:
	for k in c:
		if (d.gold if k == "gold" else d.mats[k]) < c[k]:
			return false
	return true

func pay(c: Dictionary) -> bool:
	if not can_pay(c):
		return false
	for k in c:
		if k == "gold":
			d.gold -= c[k]
		else:
			d.mats[k] -= c[k]
	touch()
	return true

func gain(c: Dictionary) -> void:
	for k in c:
		if k == "gold":
			d.gold += int(c[k])
		elif k == "xp":
			add_xp(int(c[k]))
		else:
			d.mats[k] += int(c[k])
	updated.emit()

# ---------------------------------------------------------------- albero
func rank(n: String) -> int:
	return int(d.tree.get(n, 0))
func node_state(n: String) -> int:
	## 0 bloccato, 1 disponibile, 2 sbloccato, 3 massimo
	var t: Dictionary = DB.tree[n]
	var r := rank(n)
	if r >= t.max:
		return 3
	if r > 0:
		return 2
	if d.lv < t.lv:
		return 0
	if (t.req as Array).is_empty():
		return 1
	for q in t.req:
		if rank(q) > 0:
			return 1
	return 0

func buy_node(n: String) -> bool:
	if d.sp < 1 or node_state(n) in [0, 3] or d.lv < DB.tree[n].lv:
		return false
	d.sp -= 1
	d.tree[n] = rank(n) + 1
	if rank(n) == 1 and DB.tree[n].get("t", "") == "skill":
		if DB.skills[n].get("ult", false):
			if d.ult == "":
				d.ult = n
		elif "" in d.load:
			d.load[d.load.find("")] = n
	set_max("br%d" % DB.tree[n].br, branch_points(int(DB.tree[n].br)))
	touch()
	return true

func branch_points(b: int) -> int:
	var t := 0
	for n in d.tree:
		if DB.tree[n].br == b:
			t += rank(n)
	return t

func reset_cost() -> int:
	return int(DB.bal.reset_gold * pow(1.07, d.lv - 1))
func reset_tree() -> bool:
	if not pay({"gold": reset_cost()}):
		return false
	var t := 0
	for n in d.tree:
		t += rank(n)
	d.sp += t - 3
	d.tree = {"shadowstep": 1, "knives": 1, "bladedance": 1}
	d.load = ["shadowstep", "knives", "bladedance"]
	d.ult = ""
	touch()
	return true

# ---------------------------------------------------------------- inventario
func add_item(it: Dictionary) -> bool:
	if d.inv.size() >= INV_MAX:
		return false
	d.inv.append(it)
	if it.rar >= 4:
		count("legend")
	updated.emit()
	return true

func equip(it: Dictionary, slot := "") -> bool:
	if Items.req_level(it) > d.lv:
		return false
	if slot == "" or Items.slot_base(slot) != it.slot:
		slot = it.slot
		if slot == "ring1" and d.equip.has("ring1") and (not d.equip.has("ring2") or Items.power(d.equip.ring2) < Items.power(d.equip.ring1)):
			slot = "ring2"
	var old = d.equip.get(slot)
	var i: int = d.inv.find(it)
	if i >= 0:
		d.inv.remove_at(i)
	if old:
		d.inv.append(old)
	d.equip[slot] = it
	it.new = false
	touch()
	return true

func unequip(slot: String) -> bool:
	if not d.equip.has(slot) or d.inv.size() >= INV_MAX:
		return false
	d.inv.append(d.equip[slot])
	d.equip.erase(slot)
	touch()
	return true

func sell(it: Dictionary) -> void:
	if it.lock or not it in d.inv:
		return
	d.inv.erase(it)
	d.gold += Items.sell_price(it)
	touch()

func scrap(it: Dictionary) -> void:
	if it.lock or not it in d.inv:
		return
	d.inv.erase(it)
	gain(Items.scrap(it))
	touch()

func upgrade(it: Dictionary) -> bool:
	if it.plus >= DB.bal.upgrade.max or not pay(Items.upgrade_cost(it)):
		return false
	it.plus += 1
	set_max("plus", it.plus)
	touch()
	return true

# ---------------------------------------------------------------- missioni e contatori
func count(k: String, n := 1) -> void:
	_cnt(k, d.cnt.get(k, 0) + n)
func set_max(k: String, val) -> void:
	if val > d.cnt.get(k, 0):
		_cnt(k, val)
func _cnt(k: String, val) -> void:
	var old = d.cnt.get(k, 0)
	d.cnt[k] = val
	for c in DB.quests:
		for q in DB.quests[c]:
			if q.k == k and old < q.v and val >= q.v and not q.id in d.claimed:
				quest_ready.emit(q)

func quest_done(q: Dictionary) -> bool:
	return d.cnt.get(q.k, 0) >= q.v
func claimable() -> int:
	var n := 0
	for c in DB.quests:
		for q in DB.quests[c]:
			if quest_done(q) and not q.id in d.claimed:
				n += 1
	return n
func claim(q: Dictionary) -> bool:
	if not quest_done(q) or q.id in d.claimed:
		return false
	d.claimed.append(q.id)
	gain(q.r)
	save_game()
	return true

# ---------------------------------------------------------------- dungeon
func dungeon_open(id: String) -> bool:
	var r = DB.dungeons[id].req
	return r == null or d.cnt.get(r, 0) > 0
func diff_open(id: String, i: int) -> bool:
	return i == 0 or d.clears.get("%s_%d" % [id, i - 1], 0) > 0
func endless_open() -> bool:
	return d.cnt.get("boss_king", 0) > 0
