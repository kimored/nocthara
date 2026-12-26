class_name Items
## Generazione, statistiche, prezzi e nomi degli oggetti.

static func slot_base(s: String) -> String:
	return "ring1" if s == "ring2" else s

static func roll_rarity(luck: float, minr := 0, rng: RandomNumberGenerator = null) -> int:
	var R: Array = DB.items.rar
	var w := []
	var tot := 0.0
	for i in R.size():
		var x: float = R[i].w * (pow(luck, i * .62) if i > 0 else 1.0)
		if i < minr:
			x = 0.0
		w.append(x)
		tot += x
	var r := (rng.randf() if rng else randf()) * tot
	for i in w.size():
		r -= w[i]
		if r <= 0 and w[i] > 0:
			return i
	return minr

static func make(ilvl: int, rar: int, slot := "", leg := "") -> Dictionary:
	var I: Dictionary = DB.items
	if leg != "" and slot == "":
		slot = (I.leg[leg].s as Array).pick_random()
	if slot == "":
		slot = ["weapon", "offhand", "hood", "armor", "gloves", "pants", "boots", "cloak", "amulet", "ring1", "ring1"].pick_random()
	slot = slot_base(slot)
	var it := {"id": "%x%x" % [Time.get_ticks_usec(), randi() % 65536], "slot": slot, "b": randi() % (I.base[slot] as Array).size(), "sf": randi() % (I.suffix as Array).size(), "fl": randi() % (I.flavor as Array).size(), "rar": rar, "lv": clampi(ilvl, 1, int(DB.bal.max_level) + 10), "aff": {}, "plus": 0, "lock": false, "new": true, "leg": ""}
	if rar >= 4:
		if leg == "":
			var c := []
			for k in I.leg:
				if I.leg[k].r == rar and slot in I.leg[k].s:
					c.append(k)
			if c.is_empty():
				for k in I.leg:
					if I.leg[k].r <= rar and slot in I.leg[k].s:
						c.append(k)
			if c.size():
				leg = c.pick_random()
		it.leg = leg
	var pool: Array = I.aff.keys()
	pool.shuffle()
	var main: String = I.slots[slot].main
	for k in pool:
		if (it.aff as Dictionary).size() >= int(I.rar[rar].aff):
			break
		if k == main:
			continue
		it.aff[k] = snappedf(randf_range(.75, 1.25) * (1.0 + rar * .08), .001)
	return it

static func req_level(it: Dictionary) -> int:
	return clampi(int(it.lv) - 1, 1, int(DB.bal.max_level))

## Statistiche finali {stat:valore}
static func stats(it: Dictionary, plus := -1) -> Dictionary:
	var I: Dictionary = DB.items
	var s: Dictionary = I.slots[it.slot]
	var o := {}
	var g := DB.growth(it.lv)
	var p: float = 1.0 + DB.bal.upgrade.per * (it.plus if plus < 0 else plus)
	var m: float = I.rar[int(it.rar)].m
	o[s.main] = s.v * g * m * p
	if s.has("hp"):
		o["hp"] = s.hp * g * m * p
	for k in it.aff:
		var a: Dictionary = I.aff[k]
		o[k] = o.get(k, 0.0) + a.v * it.aff[k] * ((g * m * p) if a.has("g") else (1.0 + .10 * (p - 1.0) * 5))
	return o

static func name(it: Dictionary) -> String:
	var I: Dictionary = DB.items
	var pl := " +%d" % it.plus if it.plus > 0 else ""
	if it.leg != "":
		return DB.tx(I.leg[it.leg].n) + pl
	return DB.tx(I.base[it.slot][int(it.b)]) + (" " + DB.tx(I.suffix[int(it.sf)]) if it.rar > 0 else "") + pl

static func color(it: Dictionary) -> Color:
	return rar_color(int(it.rar))
static func rar_color(r: int) -> Color:
	if Settings.v.cblind > 0 and r == 1:
		return Color("4fd0d8")
	return Color(DB.items.rar[r].c)

static func power(it: Dictionary) -> float:
	var s := stats(it)
	var g := DB.growth(it.lv)
	var t := 0.0
	for k in s:
		var a = DB.items.aff.get(k)
		t += (s[k] / a.v) * (1.0 if a.has("g") else g) * 2.0 if a else 0.0
	return t * (1.25 if it.leg != "" else 1.0)

static func sell_price(it: Dictionary) -> int:
	return int(6 * pow(1.065, it.lv - 1) * DB.items.rar[int(it.rar)].p * (1 + .25 * it.plus))
static func buy_price(it: Dictionary) -> int:
	return sell_price(it) * 5
static func scrap(it: Dictionary) -> Dictionary:
	var r := int(it.rar)
	var o := {}
	o["iron" if it.slot in ["weapon", "offhand", "armor", "ring1", "amulet"] else "silk"] = 1 + r + int(it.plus / 2)
	if r >= 2:
		o["essence"] = [0, 0, 1, 2, 5, 9][r]
	if r >= 5:
		o["heart"] = 1
	return o

static func upgrade_cost(it: Dictionary) -> Dictionary:
	var p := int(it.plus)
	var U: Dictionary = DB.bal.upgrade
	var o := {"gold": int(U.gold * pow(U.ggrow, p) * pow(1.055, it.lv - 1) * (1 + .3 * it.rar)), ("iron" if it.slot in ["weapon", "offhand", "armor", "ring1", "amulet"] else "silk"): 2 + p}
	if p >= 4:
		o["essence"] = p - 3
	if p >= 8:
		o["heart"] = p - 7
	return o

static func craft_cost(rar: int, lv: int) -> Dictionary:
	var o := {"gold": int(50 * pow(1.06, lv - 1) * [1, 1.5, 3, 7, 18, 45][rar]), "iron": 3 + rar * 2, "silk": 3 + rar * 2}
	if rar >= 2:
		o["essence"] = [0, 0, 2, 6, 14, 26][rar]
	if rar >= 4:
		o["heart"] = [0, 0, 0, 0, 1, 4][rar]
	return o
