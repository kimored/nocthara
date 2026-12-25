extends Node
## Dati di gioco (JSON) + localizzazione + formule condivise.

const LANGS := ["it", "en"]
var skills: Dictionary
var tree: Dictionary
var enemies: Dictionary
var bosses: Dictionary
var dungeons: Dictionary
var bal: Dictionary
var items: Dictionary
var quests: Dictionary
var ui_txt: Dictionary
var anim_meta: Dictionary
var procs: Dictionary
var vfx: Dictionary
var lang := 0

func _enter_tree() -> void:
	skills = _j("skills")
	tree = _j("tree")
	enemies = _j("enemies")
	bosses = _j("bosses")
	dungeons = _j("dungeons")
	bal = _j("balance")
	items = _j("items")
	quests = _j("quests")
	ui_txt = _j("loc/ui")
	anim_meta = _j("anim_meta")
	procs = _j("procs")
	vfx = _j("vfx")

func _j(f: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % f))
	assert(d is Dictionary, "JSON non valido: " + f)
	return d if d is Dictionary else {}

## Testo da coppia [it,en,...]
func tx(a) -> String:
	if a is String:
		return a
	if not a is Array or a.is_empty():
		return ""
	return a[lang] if lang < a.size() else a[0]

## Testo UI per chiave
func u(k: String) -> String:
	return tx(ui_txt[k]) if ui_txt.has(k) else k

func growth(l: float) -> float:
	return pow(bal.growth, l - 1.0)
func xp_need(l: int) -> int:
	return int(bal.xp_base * pow(bal.xp_growth, l - 1) * (1.0 + l * .05))
func xp_enemy(base: float, ml: int) -> int:
	return int(ceil(base * pow(bal.xp_enemy_growth, ml - 1)))

func num(n: float) -> String:
	if n >= 1e6:
		return "%.2fM" % (n / 1e6)
	if n >= 1e5:
		return "%.0fk" % (n / 1e3)
	var s := str(int(round(n)))
	var o := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			o += "." if lang == 0 else ","
		o += s[i]
	return o

const PCT := ["crit", "critd", "aspd", "eva", "cdr", "hpreg", "leech", "res", "dmg", "backstab", "poison_dmg", "bleed", "clone_dmg", "finisher", "execute", "poison_slow", "poison_weak", "poison_burst", "proc", "pch", "frz"]
func fmt(k: String, v: float) -> String:
	if k == "move":
		return "%.1f%%" % (v * 100)
	if k in PCT:
		return ("%.1f%%" % (v * 100)).replace(".0%", "%")
	return num(v) if absf(v) >= 10 else ("%.1f" % v).trim_suffix(".0")

func stat_name(k: String) -> String:
	return tx(items.aff[k].n) if items.aff.has(k) else tx(items.stat_n.get(k, [k]))

func skill_val(id: String, rank: int) -> Dictionary:
	var s: Dictionary = skills[id]
	var r := maxi(rank, 1) - 1
	return {"mult": s.mult + s.mr * r, "dur": s.get("dur", 0.0) + s.get("dr", 0.0) * r, "hits": int(s.get("hits", 1)), "count": int(s.get("count", 1)), "cost": s.cost, "cd": s.cd * (1.0 - .03 * r), "rad": s.get("rad", 3.0), "rng": s.get("rng", 6.0)}

func skill_desc(id: String, rank: int, atk: float) -> String:
	var v := skill_val(id, rank)
	return tx(skills[id].d).format({"dmg": num(atk * v.mult), "dur": "%.1f" % v.dur, "hits": v.hits, "count": v.count, "pct": int(v.mult * 100)})
