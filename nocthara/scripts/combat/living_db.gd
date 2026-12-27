class_name LivingDB
## Accesso centralizzato ai contenuti data-driven del Dungeon Vivente (discipline, Forgia, sinergie, reliquie, benedizioni, lore).
static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var txt := FileAccess.get_file_as_string("res://data/living_content.json")
		var parsed = JSON.parse_string(txt)
		_data = parsed if parsed is Dictionary else {}
	return _data

static func clear_cache() -> void:
	_data.clear()

static func disciplines() -> Dictionary:
	return data().get("disciplines", {})

static func discipline(id: String) -> Dictionary:
	return disciplines().get(id, disciplines().get("pugnali", {}))

static func essences() -> Dictionary:
	return data().get("essences", {})

static func behaviors() -> Dictionary:
	return data().get("behaviors", {})

static func mutations() -> Dictionary:
	return data().get("mutations", {})

static func synergies() -> Array:
	return data().get("synergies", [])

static func relics() -> Dictionary:
	return data().get("relics", {})

static func blessings() -> Dictionary:
	return data().get("blessings", {})

static func lore() -> Array:
	return data().get("lore_fragments", [])

static func discipline_skills(disc: String) -> Array:
	return discipline(disc).get("skills", [])

static func discipline_ults(disc: String) -> Array:
	return discipline(disc).get("ults", [])

static func mutations_for_skill(skill_id: String) -> Array:
	var out := []
	for mid in mutations():
		var m: Dictionary = mutations()[mid]
		if m.get("skill", "") == skill_id:
			out.append(mid)
	return out

static func mutations_for_discipline(disc: String) -> Array:
	var out := []
	for mid in mutations():
		var m: Dictionary = mutations()[mid]
		if m.get("discipline", "") == disc:
			out.append(mid)
	return out

## Compatibilità reale dei comportamenti in base alla natura dell'abilità (evita combinazioni senza senso)
const INFUSIONI := {
	"pugnali":["ombra","veleno","vuoto"], "katana":["acciaio","vento"],
	"falce":["sangue","tempesta"], "shuriken":["spine","filo"],
	"mago":["fuoco","ghiaccio","fulmine"]
}
const STILI := {
	"pugnali":["duplicazione","risucchio","detonazione"],
	"katana":["ritorno","catena","detonazione"],
	"falce":["catena","risucchio","persistenza","ritorno","detonazione"],
	"shuriken":["divisione","ritorno","rimbalzo","inseguimento","detonazione","risucchio"],
	"mago":["persistenza","catena","rimbalzo","detonazione"]
}
static func arma_di(sid:String) -> String:
	for id in disciplines():
		if sid in discipline_skills(id) or sid in discipline_ults(id): return id
	return ""

static func reliquie_per(id:String) -> Array:
	var esclusive:={"specchio_ordine":"pugnali","sigillo_riflesso":"pugnali","velo_sicario":"pugnali","anello_ritorno":"shuriken","cuore_tempesta":"falce","braciere_eclissi":"mago"}
	return relics().keys().filter(func(k): return esclusive.get(k,id)==id)

static func compatible_behaviors(skill_id: String) -> Array:
	var proj_skills := ["knives", "kat1", "kat10", "fal8", "shu0", "shu1", "shu2", "shu4", "shu6", "shu7", "shu10", "mag0", "mag1", "mag4", "mag8"]
	var dash_skills := ["shadowstep", "flashcut", "chain", "kat0", "kat5", "kat7", "kat11", "fal2", "fal6", "fal11", "shu5", "mag2"]
	var area_skills := ["smoke", "bladedance", "eclipse", "dominion", "judgement", "kat3", "kat4", "kat6", "kat9", "fal0", "fal1", "fal3", "fal5", "fal9", "fal10", "shu3", "shu8", "shu9", "shu11", "mag3", "mag5", "mag6", "mag9", "mag10", "mag11"]
	var out := ["duplicazione", "detonazione", "catena"]
	if skill_id in proj_skills:
		out.append_array(["inseguimento", "rimbalzo", "ritorno", "divisione"])
	if skill_id in dash_skills:
		out.append_array(["persistenza", "risucchio", "ritorno"])
	if skill_id in area_skills:
		out.append_array(["persistenza", "risucchio", "inseguimento"])
	var uniq := []
	for b in out:
		if not b in uniq:
			uniq.append(b)
	var filtri:Array=STILI.get(arma_di(skill_id),uniq)
	return uniq.filter(func(k): return k in filtri)

static func skill_element(skill_id: String) -> String:
	if skill_id in ["mag0", "mag1", "mag2", "mag3"]:
		return "fuoco"
	if skill_id in ["mag4", "mag5", "mag6", "mag10"]:
		return "ghiaccio"
	if skill_id in ["mag7", "mag8", "mag9", "mag11", "fal4", "fal5", "fal10"]:
		return "fulmine"
	if skill_id in ["venom", "mark", "judgement"]:
		return "veleno"
	return ""
