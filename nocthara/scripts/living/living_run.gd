class_name LivingRun extends Run
## NOCTHARA — Living Action RPG (Milestone 1: Catacombe Dimenticate).
## Unisce il combattimento definitivo a 5 discipline (61 skill), il Dungeon Vivente (10–14 stanze,
## 11+ tipologie, 3 Sigilli con trasformazioni visibili, Allerta 0–100, Stanza Segreta, Mercante,
## Santuario, Miniboss, Vhorgast dinamico), la Forgia delle Tecniche, Sinergie, 12 Reliquie,
## ottimizzazioni Orda V14 e salvataggio automatico tra le stanze.
const Tecniche := preload("res://scripts/actors/living_skills.gd")
const Ambienti := preload("res://scripts/living/ambienti.gd")
const Re := preload("res://scripts/actors/re.gd")

const VITA_RE := 2.4
const DANNO_RE := 0.62
const VITA_NEMICI := 1.45
const DANNO_NEMICI := 1.12

const QUANTI := {
	"normale": [6, 9],
	"elite": [6, 9],
	"altari": [7, 10],
	"assassinio": [5, 8],
	"difesa": [9, 13],
	"trappole": [5, 7],
	"tesoro": [4, 6],
	"miniboss": [4, 6],
	"sigillo": [6, 10],
}

const TIPI := {
	"forgia":     {"n": "Forgia",             "i": "s_hammer", "c": "ffb050", "s": 0},
	"normale":    {"n": "Combattimento",      "i": "s_sword",  "c": "d8d0e8", "s": 1},
	"elite":      {"n": "Combattimento Élite","i": "s_skull",  "c": "ff5566", "s": 3},
	"altari":     {"n": "Altari Corrotti",    "i": "s_eye",    "c": "ff8a48", "s": 2},
	"assassinio": {"n": "Bersaglio",          "i": "s_excl",   "c": "ffd36a", "s": 2},
	"difesa":     {"n": "Difesa del Sigillo", "i": "s_ring",   "c": "78c8ff", "s": 2},
	"trappole":   {"n": "Stanza Trappole",    "i": "s_x",      "c": "ff6e54", "s": 2},
	"tesoro":     {"n": "Volta del Tesoro",   "i": "s_gift",   "c": "ffd36a", "s": 1},
	"mercante":   {"n": "Mercante",           "i": "s_coin",   "c": "f6d268", "s": 0},
	"santuario":  {"n": "Santuario Muto",     "i": "s_star",   "c": "62c8ff", "s": 0},
	"segreta":    {"n": "Camera Segreta",     "i": "s_moon",   "c": "e48aff", "s": 0},
	"miniboss":   {"n": "Miniboss",           "i": "s_skull",  "c": "ff4070", "s": 3},
	"sigillo":    {"n": "Sigillo",            "i": "s_eye",    "c": "b48cff", "s": 2},
	"trono":      {"n": "Trono del Custode",  "i": "s_moon",   "c": "50b0ff", "s": 3},
}

const SIGILLI := {
	"lama": {
		"n": "Sigillo della Corruzione", "b": "Corruzione", "i": "s_eye",
		"perde": "Vhorgast perde vortice, croce di lame e veleno a terra.",
		"prezzo": "Fai il 6% di danni in meno.",
		"tuo": "Ogni 4° attacco lancia un'onda del Sigillo; apre la Camera Segreta.",
		"suo": "Vhorgast diventa CORROTTO: attacchi ad area velenosi fin dall'inizio.",
	},
	"ossa": {
		"n": "Sigillo della Cripta", "b": "Cripta", "i": "s_skull",
		"perde": "Vhorgast non può più evocare i non morti.",
		"prezzo": "Salute massima ridotta del 5%.",
		"tuo": "+12% salute massima; apre la Camera Segreta.",
		"suo": "Vhorgast diventa EVOCATORE: richiama scheletri continuamente.",
	},
	"corona": {
		"n": "Sigillo dell'Armatura", "b": "Armatura", "i": "s_star",
		"perde": "Vhorgast ha -30% vita e nessuna corazza.",
		"prezzo": "Cooldown abilità +10% più lenti.",
		"tuo": "Cooldown abilità -18% più rapidi; apre la Camera Segreta.",
		"suo": "Vhorgast diventa CORAZZATO: resiste ai colpi tranne dopo i suoi schianti.",
	},
}

const ALLERTA := [
	[30, "Il Custode ti ha sentito", "le trappole dormienti si risvegliano"],
	[60, "Il Custode ti dà la caccia", "un cacciatore élite appare nelle nuove stanze"],
	[90, "Il Custode è furioso", "abisso cremisi, nemici +20% danni e +2 guardie al Trono"],
]

var vfx_pool: CombatVfxPool
var overlay: Control
var disciplina := "pugnali"
var sigilli := {}
var lotta := -1
var sbarrati := {}
var porte := {}
var riserva := {}
var morti_re := 0
var avvisi := []
var somme := {}
var somme_t := 0.0
var pronto := false
var rng_v := RandomNumberGenerator.new()
var storia := []
var allerta := 0.0
var carico := {}
var trappole := []
var vene := []
var coda := []
var mutazioni := {}
var eco_muta := -9.0
var shards := 0
var secret_unlocked := false
var shop_bought := []
var defense_room := -1
var defense_timer := 0.0
var target_elite: Enemy = null

func setup(c: Dictionary) -> void:
	Tecniche.registra()
	super(c)
	disciplina = str(c.get("discipline", "pugnali"))

func build() -> void:
	rng_v.seed = hash(int(cfg.seed) * 31 + 7)
	DB.ui_txt["use_ritual"] = ["Sfida il Sigillo", "Challenge the Seal"]
	layout = DungeonGraph.new()
	layout.genera(int(cfg.seed))
	world = WorldEnv.make(theme)
	add_child(world)
	hz = Hazards.new()
	add_child(hz)
	swarm = Swarm.new()
	add_child(swarm)
	DungeonBuilder.new().build(self)

	for r in layout.rooms:
		var safe_room: bool = r.tipo in ["forgia", "mercante", "santuario", "segreta"]
		state[r.id] = {
			"seen": r.id == 0,
			"spawned": false,
			"cleared": safe_room,
			"sveglia": false,
			"da": [],
			"quanti": 0,
			"premio": "" if safe_room else _tipo_premio(r.tipo),
			"premio_preso": false,
			"santuario_usato": false,
			"segreta_aperta": false,
			"doppio": false,
			"crollata": false,
			"risorta": false,
		}
		_componi(r.id, r.tipo)
		for c in r.doors:
			var g := Gate.make(layout.soglia(c, r.id, 0.5), layout.cors[c].hz)
			add_child(g)
			porte[Vector2i(c, r.id)] = g
	for c in range(layout.tronchi, layout.cors.size()):
		sbarrati[c] = c % 2 == 0

	vfx_pool = CombatVfxPool.new()
	add_child(vfx_pool)

	player = Duellante.new()
	player.armory_mode = false
	add_child(player)
	player.scegli(disciplina, true)
	player.mago_elem = int(cfg.get("mago_elem", 0)) % 3
	player.global_position = layout.free_spot(layout.rooms[0].c + Vector3(1.5, 0, 1.5), layout.rooms[0].c)

	cam = IsoCam.new()
	cam.target = player
	add_child(cam)
	cam.snap()
	float_ = FloatText.new()
	add_child(float_)
	player.died.connect(_on_death)
	player.damaged.connect(func(_a, n): stat.dmg += n)
	player.reset_physics_interpolation()

	# Altare della Forgia permanente nella stanza 0
	var a := LivingInteractables.Altare.crea(layout.free_spot(layout.rooms[0].c + Vector3(-2.0, 0, -2.0), layout.rooms[0].c), 0, "forgia")
	add_child(a)
	usables.append(a)
	layout.occupy(a.position, 0.85, 0.85, 3)

	var bless_forgia := int(Profile.d.get("blessings", {}).get("forgia", 0))
	shards = 15 + bless_forgia * 12
	Profile.d.pot.hp = 3
	Profile.d.pot.en = 0
	room = 0

	if cfg.has("resume_state") and RunState.is_valid_save(cfg.resume_state):
		_restore_state(cfg.resume_state)
	else:
		var s0: String = str(cfg.get("starter_skill", LivingDB.discipline(disciplina).starters[0]))
		var u0: String = str(cfg.get("starter_ult", LivingDB.discipline_ults(disciplina)[0]))
		Profile.d.load = cfg.get("via_slots",[s0, "", ""]).duplicate()
		Profile.d.ult = u0
		player.ult_charge = 25.0
	_poteri(true)

func _tipo_premio(tp: String) -> String:
	match tp:
		"normale", "trappole", "difesa": return "skill_o_mod"
		"altari", "assassinio": return "forgia"
		"tesoro": return "reliquia"
		"elite", "miniboss": return "rara"
		"sigillo": return "sigillo"
	return ""

func _componi(r: int, tp: String) -> void:
	var s: Dictionary = state[r]
	s.da = []
	if not QUANTI.has(tp):
		return
	var n := rng_v.randi_range(QUANTI[tp][0], QUANTI[tp][1])
	if tp == "miniboss":
		s.da.append({"k": "golem", "e": "warded", "priority": true})
		s.da.append({"k": "knight", "e": "blazing"})
	elif tp == "assassinio":
		s.da.append({"k": "corrupted", "e": "swift", "priority": true})
	elif tp == "elite":
		for i in 2:
			s.da.append({"k": ["skeleton", "spider", "archer", "knight"][rng_v.randi() % 4], "e": ["swift", "vampire", "blazing", "warded", "splitting"][rng_v.randi() % 5]})
	elif tp == "altari":
		for i in 3:
			s.da.append({"k": "golem" if i == 0 else "knight", "e": "warded", "altar_guard": true})
	while s.da.size() < n:
		var k := _abitante(r)
		s.da.insert(rng_v.randi_range(0, s.da.size()), {"k": k, "e": ""})
	# Un ruolo speciale prende il posto di un gregario, senza aumentare la folla.
	if tp in ["sigillo","miniboss","elite"]:
		for q in s.da:
			if q.e=="" and not q.get("priority",false):
				q.k={"sigillo":"specter","miniboss":"demon","elite":"mage"}[tp]
				break
	s.quanti = s.da.size()

func _abitante(r: int) -> String:
	var amb_d: Dictionary = layout.rooms[r].get("amb", Ambienti.CASA)
	var g: Dictionary = amb_d.get("gente", {"skeleton": 6, "spider": 3, "archer": 1})
	var tot := 0
	for k in g:
		tot += int(g[k])
	var x := rng_v.randi() % maxi(tot, 1)
	for k in g:
		x -= int(g[k])
		if x < 0:
			return k if state[r].da.filter(func(q): return q.k == k).size() < Ambienti.TETTO.get(k, 99) else ("spider" if g.has("spider") else "skeleton")
	return "skeleton"

func folla(r: int) -> String:
	var n := {}
	for q in state[r].da:
		n[q.k] = int(n.get(q.k, 0)) + 1
	var o := n.keys()
	o.sort_custom(func(a, b): return n[a] > n[b])
	return "" if o.is_empty() else "Nemici: " + Ambienti.FOLLA.get(o[0], o[0]) + (" e " + Ambienti.FOLLA.get(o[1], o[1]) if o.size() > 1 else "")

func assets() -> Array:
	var o := super()
	for k in ["spider", "hound", "corrupted", "knight", "golem"]:
		var p := "res://assets/chars/%s.glb" % k
		if ResourceLoader.exists(p) and not p in o:
			o.append(p)
	return o

func _ospiti() -> Array:
	return ["mage","specter","demon"]+["hound", "corrupted", "knight"].filter(func(k): return layout.rooms.any(func(r): return r.has("amb") and r.amb.has("gente") and r.amb.gente.has(k)))

func warm() -> void:
	super()
	for k in ["spider", "boss_king"] + _ospiti():
		var r := Rig.make(k)
		_warm.add_child(r)
		r.position = player.global_position + Vector3(2, 0, -4 if k == "boss_king" else -2)
		for m in r.meshes:
			m.set_instance_shader_parameter("dissolve", 0.3)

# ---------------------------------------------------------------- pooling & warmup V14 selettivo
func prepare_pool() -> void:
	player.control = false
	var servono := {"skeleton|": 16, "archer|": 5, "spider|": 10, "golem|": 2, "knight|": 4, "corrupted|": 4, "skeleton|swift": 2, "golem|warded": 2, "knight|blazing": 2, "knight|warded": 3, "corrupted|swift": 2}
	for k in _ospiti():
		servono[k + "|"] = maxi(int(servono.get(k + "|", 0)), int(Ambienti.TETTO.get(k, 3)) + 1)
	for special in ["mage","specter","demon"]: servono[special+"|"]=2
	for r in state:
		for q in state[r].da:
			if q.e != "":
				var key: String = q.k + "|" + q.e
				servono[key] = maxi(int(servono.get(key, 0)), 2)
	var i := 0
	for k in servono:
		riserva[k] = []
		for j in servono[k]:
			var e := Enemy.new()
			e.setup(k.get_slice("|", 0), ml, k.get_slice("|", 1))
			e.position = player.position + Vector3(0, 0, -2)
			add_child(e)
			e.set_meta("base", [e.max_hp * VITA_NEMICI, e.dmg * DANNO_NEMICI, e.poise, e.shield])
			e.died.connect(_on_kill)
			if j == 0:
				e.rig.ap.advance(0)
				await get_tree().process_frame
			if Settings.mobile:
				for m in e.rig.meshes:
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			release_enemy(e, true)
			i += 1
			if i % 3 == 0:
				await get_tree().process_frame
	for s in ["hit_bone", "hit_stone", "hit_flesh", "hit_metal", "swing", "crit", "cast", "dodge", "perfect", "smoke", "teleport", "ult", "hurt", "blast", "throw", "shrine", "clear", "gate", "fire", "flash", "charge"]:
		Audio._get_stream(s)
	await VFX.preload_orda_particles(player.center())

func release_enemy(e: Enemy, fresh := false) -> void:
	if not is_instance_valid(e) or e.is_boss:
		return
	var k := e.id + "|" + e.elite
	if not riserva.has(k):
		riserva[k] = []
	if riserva[k].has(e):
		return
	e.dead = true
	e.hide()
	e.collision_layer = 0
	e.collision_mask = 0
	e.process_mode = Node.PROCESS_MODE_DISABLED
	if player.target == e:
		player.target = null
	e.set_meta("pronto", stat.t + (0.0 if fresh else 0.9))
	riserva[k].append(e)

func spawn(k: String, p: Vector3, el := "", summoned := false) -> Enemy:
	var q := k + "|" + el
	if not riserva.has(q):
		return null
	var e: Enemy = null
	for c in riserva[q]:
		if float(c.get_meta("pronto")) <= stat.t:
			e = c
			break
	if e == null:
		return null
	riserva[q].erase(e)
	var b: Array = e.get_meta("base")
	var el_hp: float = player.relics.elite_hp_mult() if el != "" else 1.0
	e.max_hp = b[0] * el_hp
	e.hp = e.max_hp
	e.dmg = b[1] * (1.2 if livello_allerta() >= 3 else 1.0)
	e.poise = b[2]
	e.shield = b[3]
	e.nuova_guardia()
	e.state = Enemy.S.PATROL
	e.st_t = 0.0
	for x in [e.st, e.atk, e.hits, e.tele, e.cds]:
		x.clear()
	e.path = PackedVector3Array()
	for a in e.D.get("atk", []):
		e.cds.append(randf() * float(a.cd) * 0.5)
	e.global_position = Vector3(p.x, 0, p.z)
	e.home = e.global_position
	e.goal = e.home
	e.room = layout.room_at(p)
	e.path_t = 0.0
	e.think = randf() * 0.3
	e.alert = 0.0
	e.los = false
	e.circ = 1.0 if randf() < 0.5 else -1.0
	e.yaw = randf() * TAU
	e.walk = 0.0
	e.untargetable = false
	e.summoned = summoned
	e.knock = Vector3.ZERO
	e.velocity = Vector3.ZERO
	e._flash = 0.0
	e._flash_ms = 0
	for m in ["bar", "acc", "smoked", "back_at", "lontano", "priority", "altar_guard", "liv_elem", "liv_elem_t", "syn_kat_mark", "syn_fal_pull", "syn_shu_web", "syn_mag_ice", "syn_pug_ven"]:
		if e.has_meta(m):
			e.remove_meta(m)
	e.rig._model.show()
	e.rig.scale=Vector3.ONE*e.scale_k
	for mesh in e.rig.meshes: mesh.show()
	e.rig.param("aura",Color(e.aura_col,.9) if el!="" else Color(0,0,0,0))
	e.rig.param("ghost",-.45 if e.D.get("ghost",false) else 0.0)
	e.rig.param("dissolve", 0.0)
	e.rig.param("flash", Color(1, 1, 1, 0))
	e.rig.param("smear", Vector3.ZERO)
	e.rig.position = Vector3.ZERO
	e.rig.rotation.y = e.yaw
	e.rig._model.scale = Vector3.ONE
	e.rig.squash = 0.0
	e.rig.skip = 1
	e.rig.ap.stop()
	e.rig.cur = ""
	e.rig.play("idle", 0.0)
	e.rig.ap.advance(0)
	e.dead = false
	e.process_mode = Node.PROCESS_MODE_INHERIT
	e.collision_layer = 4
	e.collision_mask = 1
	e.rig.set_process(true)
	e.rig.show()
	e.show()
	e.reset_physics_interpolation()
	enemies.append(e)
	if summoned:
		e.rise()
	return e

func prepare_render_warmup() -> void:
	_shadows()
	Settings.v13_thermal()
	# Conserva le mesh animate del GLB e i loro livelli di dettaglio nativi.
	await VFX.preload_orda_effects(player.center())
	# Warmup selettivo solo per la disciplina scelta (non riscaldiamo inutilmente tutte le 61 skill!)
	if disciplina == "mago":
		vfx_pool.fiamma_astra(player.global_position + Vector3(0, 0, -2), 0.5, 0.08)
		vfx_pool.cristallo_astra(player.global_position + Vector3(1, 0, -2), 0.5, 0.08)
		vfx_pool.scarica(player.center(), player.center() + Vector3(0, 0, -2), Color("b848ff"), 0.6, 0.08)
	elif disciplina == "shuriken":
		vfx_pool.lancia_shuriken(player.center(), Vector3.FORWARD, 4.0, 0.08, 0.8, 2.0)
	elif disciplina == "katana":
		vfx_pool.spada_spettrale(player.center(), Vector3.FORWARD, 4.0, 0.08, 1.0)
	elif disciplina == "falce":
		vfx_pool.scarica(player.center(), player.center() + Vector3(0, 0, -2), Color("bc30ff"), 0.8, 0.08)
	for i in 10:
		var t := Projectile.new()
		add_child(t)
		Projectile.pool.append(t)
		t.set_physics_process(false)
		t._go(player, player.center(), Vector3.FORWARD, {"kind": ["blade", "arrow", "void"][i % 3]})
		await get_tree().process_frame
		t.off()
		t.set_physics_process(true)
	VFX.clear()
	vfx_pool.clear_all()

func _compatta(src: ArrayMesh, liv: int) -> ArrayMesh:
	if src.get_blend_shape_count() != 0:
		return null
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var n: int = a[Mesh.ARRAY_VERTEX].size()
		var lods: Array = RenderingServer.mesh_get_surface(src.get_rid(), s).get("lods", [])
		if n == 0 or lods.size() <= liv:
			return null
		var by: PackedByteArray = lods[liv].index_data
		var passo := 2 if n < 65536 else 4
		if by.is_empty() or by.size() % (passo * 3) != 0:
			return null
		var ids := PackedInt32Array()
		ids.resize(by.size() / passo)
		var mappa := PackedInt32Array()
		mappa.resize(n)
		mappa.fill(-1)
		var usati := PackedInt32Array()
		for i in ids.size():
			var v := by.decode_u16(i * passo) if passo == 2 else by.decode_u32(i * passo)
			if v >= n:
				return null
			if mappa[v] < 0:
				mappa[v] = usati.size()
				usati.append(v)
			ids[i] = mappa[v]
		for ch in Mesh.ARRAY_INDEX:
			if a[ch] == null or a[ch].size() == 0:
				continue
			if a[ch].size() % n != 0:
				return null
			var w: int = a[ch].size() / n
			var c = a[ch].duplicate()
			c.resize(usati.size() * w)
			for j in usati.size():
				for q in w:
					c[j * w + q] = a[ch][usati[j] * w + q]
			a[ch] = c
		a[Mesh.ARRAY_INDEX] = ids
		out.add_surface_from_arrays(src.surface_get_primitive_type(s), a, [], {}, src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(s, src.surface_get_material(s))
	return out

# ---------------------------------------------------------------- avvio e ripresa
func begin_trial() -> void:
	overlay = load("res://scripts/ui/living_overlay.gd").new()
	overlay.run = self
	Game.hud.root.add_child(overlay)
	Game.hud.refresh()
	VFX.time_reset()
	if OS.has_feature("android"):
		Settings.v10_surface_hint(float(Settings.v.fps))
	_porte()
	player.control = true
	pronto = true
	if storia.is_empty():
		storia.append("Catacombe Dimenticate · %d stanze · %s" % [layout.rooms.size(), LivingDB.discipline(disciplina).name])
	checkpoint()
	avviso("Trova i 3 Sigilli e sfida Vhorgast")
	if not Profile.d.get("guida_vael",false) and not "--test-suite" in OS.get_cmdline_user_args():
		Game.open("pause",{"guida":true})

func _restore_state(d: Dictionary) -> void:
	player.mago_elem = int(d.get("mago_elem", 0)) % 3
	Profile.d.load = (d.get("load", [LivingDB.discipline(disciplina).starters[0], "", ""]) as Array).duplicate()
	while Profile.d.load.size() < 3:
		Profile.d.load.append("")
	Profile.d.ult = str(d.get("ult", LivingDB.discipline_ults(disciplina)[0]))
	player.ult_charge = float(d.get("ult_charge", 0.0))
	shards = int(d.get("shards", 35))
	Profile.d.pot.hp = int(d.get("pot_hp", 3))
	allerta = float(d.get("allerta", 0.0))
	sigilli = (d.get("sigilli", {}) as Dictionary).duplicate(true)
	secret_unlocked = bool(d.get("secret_unlocked", false))
	shop_bought = (d.get("shop_bought", []) as Array).duplicate()
	stat = (d.get("stat", stat) as Dictionary).duplicate(true)
	storia = (d.get("storia", []) as Array).duplicate()
	player.modifiers.deserialize(d.get("modifiers", {}))
	player.relics.deserialize(d.get("relics", []))
	sbarrati.clear()
	for c in d.get("blocked_cors", []):
		sbarrati[int(c)] = true
	mutazioni.clear()
	for k in d.get("mutazioni", {}):
		mutazioni[int(k)] = str(d.mutazioni[k])
	var rdata: Dictionary = d.get("rooms", {})
	for k in rdata:
		var r_id := int(k)
		if state.has(r_id):
			var rd: Dictionary = rdata[k]
			state[r_id].seen = bool(rd.get("seen", false))
			state[r_id].cleared = bool(rd.get("cleared", false))
			state[r_id].crollata = bool(rd.get("crollata", false))
			state[r_id].doppio = bool(rd.get("doppio", false))
			state[r_id].risorta = bool(rd.get("risorta", false))
			state[r_id].premio_preso = bool(rd.get("premio_preso", false))
			state[r_id].santuario_usato = bool(rd.get("santuario_usato", false))
			state[r_id].segreta_aperta = bool(rd.get("segreta_aperta", false))
			if rd.has("tipo"):
				layout.rooms[r_id].tipo = str(rd.tipo)
	# Vecchie discese potevano perdere il percorso per la Camera dopo un crollo.
	_ripristina_accesso()
	var saved_room := clampi(int(d.get("room", 0)), 0, layout.rooms.size() - 1)
	if state[saved_room].crollata or tipo(saved_room) == "trono":
		saved_room = 0
	room = saved_room
	player.global_position = layout.free_spot(layout.rooms[room].c + Vector3(1.2, 0, 1.2), layout.rooms[room].c)
	player.reset_physics_interpolation()
	cam.snap()
	_poteri(false)
	player.hp = clampf(player.max_hp * float(d.get("hp_ratio", 1.0)), 1.0, player.max_hp)
	_aggiorna_vene()

func checkpoint() -> void:
	if over or not pronto or not is_instance_valid(player) or player.dead:
		return
	Profile.d["living_run"] = RunState.pack(self)
	Profile.save_game()

# ---------------------------------------------------------------- statistiche, allerta e sigilli
func _poteri(heal_full := false) -> void:
	if not is_instance_valid(player):
		return
	var b := Profile.stats()
	player.s = b.duplicate(true)
	var bless_hp := 1.0 + 0.08 * float(int(Profile.d.get("blessings", {}).get("vitalita", 0)))
	var sig_hp: float = {"spezza": 0.95, "assorbi": 1.12}.get(sigilli.get("ossa", ""), 1.0)
	player.s.hp = b.hp * bless_hp * sig_hp * player.relics.max_hp_mult()
	player.s.dmg = b.dmg - (0.06 if sigilli.get("lama") == "spezza" else 0.0)
	var ratio := 1.0 if heal_full else (player.hp / maxf(player.max_hp, 1.0))
	player.applica_via(player.s.hp)
	player.max_hp = player.s.hp
	player.hp = clampf(player.max_hp * ratio, 1.0, player.max_hp)

func ricarica() -> float:
	return {"spezza": 1.10, "assorbi": 0.82}.get(sigilli.get("corona", ""), 1.0)

func livello_allerta() -> int:
	return int(allerta >= 30) + int(allerta >= 60) + int(allerta >= 90)

func allarma(n: float) -> void:
	var era := livello_allerta()
	allerta = clampf(allerta + n, 0.0, 100.0)
	stat["allerta"] = maxf(allerta, float(stat.get("allerta", 0)))
	var ora := livello_allerta()
	if ora > era:
		avviso("%s: %s" % [ALLERTA[ora - 1][1], ALLERTA[ora - 1][2]])
		storia.append(ALLERTA[ora - 1][1])
		Audio.creature("bone", "roar", player.global_position)
		VFX.shake(0.65)
	elif ora < era:
		avviso("Il Custode si placa: l'Allerta scende")
	_aggiorna_vene()

func _aggiorna_vene() -> void:
	var cor := 1.0 if sigilli.get("lama", "") == "assorbi" else 0.0
	var target := Color(0.95, 0.08, 0.06) if allerta >= 60.0 else Color(0.65, 0.14, 0.95)
	var t := clampf(allerta / 100.0 + cor * 0.28, 0.0, 1.0)
	for q in vene:
		if is_instance_valid(q[0]):
			q[0].set_shader_parameter(q[1], Color(q[2]).lerp(target, t))

func _ripristina_accesso() -> void:
	for r in layout.rooms:
		if r.tipo!="segreta": continue
		var idx:int=r.id
		while idx>0:
			var parent:=-1
			for c in layout.rooms[idx].doors:
				if c<layout.tronchi and layout.cors[c].b==idx:
					parent=layout.cors[c].a
					sbarrati.erase(c)
					break
			if parent<0 or parent>=idx: break
			if state[parent].crollata:
				state[parent].crollata=false
				mutazioni.erase(parent)
				for edge in layout.rooms[parent].doors:
					if edge<layout.tronchi and not state[layout.altra(edge,parent)].crollata:
						sbarrati.erase(edge)
			idx=parent

func rivelare_segreta() -> void:
	if secret_unlocked:
		return
	secret_unlocked = true
	_ripristina_accesso()
	for r in layout.rooms:
		if r.tipo == "segreta":
			mutazioni[r.id] = "segreta"
			eco_muta = stat.t
	_porte()
	avviso("Una Camera Segreta si è aperta nel dungeon!")
	storia.append("Rivelata la Camera Segreta")

# ---------------------------------------------------------------- stanze e obiettivi
func tipo(r: int) -> String:
	return layout.rooms[r].tipo

func combattimento(r: int) -> bool:
	return tipo(r) in ["normale", "elite", "altari", "assassinio", "difesa", "trappole", "tesoro", "miniboss"]

func rotti() -> int:
	return sigilli.size()

func vivi(r: int) -> int:
	var n := 0
	for e in enemies:
		if not e.dead and e.room == r:
			n += 1
	return n

func _enter(r: int) -> void:
	if r < 0 or r >= layout.rooms.size() or not pronto:
		return
	room = r
	var s: Dictionary = state[r]
	player.relics.on_room_enter()
	if not s.seen:
		s.seen = true
		stat["stanze"] = int(stat.get("stanze", 0)) + 1
	room_changed.emit(layout.rooms[r])
	if s.cleared:
		checkpoint()
		return
	match tipo(r):
		"normale", "trappole", "tesoro":
			_sveglia(r)
		"altari":
			avviso("Distruggi i 3 Guardiani d'Altare corrotti!")
			_chiudi(r)
		"assassinio":
			avviso("Elimina il Bersaglio Prioritario!")
			_chiudi(r)
		"difesa":
			defense_room = r
			defense_timer = 16.0
			avviso("Difendi il Sigillo per 16 secondi!")
			_chiudi(r)
		"elite":
			avviso("Stanza Élite: le grate si chiudono!")
			_chiudi(r)
		"miniboss":
			avviso("Campione dell'Eclissi: sconfiggi il Miniboss!")
			_chiudi(r)
		"trono":
			if not s.spawned:
				s.spawned = true
				_boss_intro(layout.rooms[r])

func _chiudi(r: int) -> void:
	if lotta >= 0 or state[r].cleared:
		return
	lotta = r
	if layout.distanza(r, player.global_position) > 0 or layout.room_at(player.global_position) != r:
		player.global_position = layout.free_spot(player.global_position, layout.rooms[r].c)
	_in = layout.free_spot(player.global_position + player.flat_to(layout.rooms[r].c).limit_length(2.0), layout.rooms[r].c)
	player.global_position = _in
	seal = r
	_porte()
	Audio.combat(true)
	_sveglia(r)

func start_ritual(r: int) -> void:
	_chiudi(r)

func _sveglia(r: int) -> void:
	var s: Dictionary = state[r]
	if s.sveglia or s.cleared or s.da.is_empty():
		return
	s.sveglia = true
	s.spawned = true
	if livello_allerta() >= 2 and not s.get("caccia", false) and tipo(r) in ["normale", "altari", "difesa", "trappole"]:
		s.caccia = true
		s.da.push_front({"k": "skeleton", "e": "swift"})
		s.quanti += 1
	_manda(r, 8 if tipo(r) in ["elite", "miniboss", "sigillo"] else 10)

func _manda(r: int, n: int) -> void:
	var s: Dictionary = state[r]
	for i in mini(n, s.da.size()):
		queue.append({"k": s.da[0].k, "e": s.da[0].e, "r": r, "priority": s.da[0].get("priority", false), "altar_guard": s.da[0].get("altar_guard", false)})
		s.da.pop_front()

func _spawn_now(q: Dictionary) -> void:
	var r: Dictionary = layout.rooms[q.r]
	var p := layout.rand_spot(r)
	var c := Vector2i(int(r.c.x), int(r.c.z))
	for t in 14:
		if p.distance_to(player.global_position) >= 5.5 and layout.nav.get_id_path(Vector2i(int(p.x), int(p.z)), c).size() and enemies.all(func(e): return e.global_position.distance_squared_to(p) > 1.4):
			break
		p = layout.rand_spot(r)
	var e := spawn(q.k, p, q.e, lotta == q.r or room == q.r)
	if e == null:
		state[q.r].da.append({"k": q.k, "e": q.e, "priority": q.get("priority", false), "altar_guard": q.get("altar_guard", false)})
		return
	e.room = q.r
	e.summoned=false # La comparsa animata non è un’evocazione.
	e.assegna_affisso(absi(hash([int(cfg.seed),int(q.r),str(q.e),str(q.k)])))
	if q.get("priority", false):
		e.set_meta("priority", true)
		e.mini = tipo(q.r)=="miniboss"
		e.max_hp *= 1.85 if tipo(q.r) == "miniboss" else 1.45
		e.hp = e.max_hp
		e.rig.scale = Vector3.ONE * (1.28 if tipo(q.r) == "miniboss" else 1.15)
		e.rig.param("aura", Color(1.0, 0.72, 0.2, 0.45))
		target_elite = e
	elif q.get("altar_guard", false):
		e.set_meta("altar_guard", true)
		e.rig.param("aura", Color(1.0, 0.42, 0.15, 0.40))

func _dormi(r: int) -> void:
	var s: Dictionary = state[r]
	s.sveglia = false
	for q in queue.duplicate():
		if q.r == r:
			queue.erase(q)
			s.da.append({"k": q.k, "e": q.e})
	for e in enemies.duplicate():
		if e.room == r and not e.dead and not e.is_boss:
			s.da.append({"k": e.id, "e": e.elite, "priority": e.get_meta("priority", false), "altar_guard": e.get_meta("altar_guard", false)})
			e.interrupt()
			enemies.erase(e)
			release_enemy(e, true)

func _preload_rooms() -> void:
	if not pronto or over or boss:
		return
	var p := player.global_position
	for r in state:
		var s: Dictionary = state[r]
		if s.cleared or not QUANTI.has(tipo(r)):
			continue
		var d: float = layout.distanza(r, p)
		if s.sveglia:
			if queue.any(func(q): return q.r == r):
				continue
			var n := vivi(r)
			if room == r and d <= 0 and s.da.is_empty() and n <= 4:
				_ultimi(r)
			if s.da.size() and n <= 3 and room == r and d <= 0:
				_manda(r, 6)
			elif d > 14 and lotta != r and enemies.all(func(e): return e.room != r or e.flat_to(p).length() > 14):
				_dormi(r)
			elif n == 0 and s.da.is_empty():
				_libera(r)
		elif lotta < 0 and tipo(r) in ["normale", "trappole", "tesoro"] and d < 7 and enemies.size() < 14 and _collegata(r):
			_sveglia(r)

func _ultimi(r: int) -> void:
	for e in enemies:
		if e.room != r or e.dead or e.is_boss:
			continue
		var l := player.flat_to(e.global_position).length()
		if e.state in [Enemy.S.PATROL, Enemy.S.SEARCH, Enemy.S.SLEEP] and not player.hidden():
			e.alert = 5.0
			e.set_state(Enemy.S.CHASE)
		if l < 6 or not e.has_meta("lontano"):
			e.set_meta("lontano", stat.t)
		elif stat.t - float(e.get_meta("lontano")) > 9.0:
			e.set_meta("lontano", stat.t)
			e.interrupt()
			e.global_position = layout.free_spot(player.global_position + Vector3(4, 0, 0).rotated(Vector3.UP, randf() * TAU), player.global_position)
			e.reset_physics_interpolation()
			e.rise()

func _collegata(r: int) -> bool:
	for c in layout.rooms[r].doors:
		if not sbarrati.get(c, false) and layout.altra(c, r) == room:
			return true
	return room == r

func _libera(r: int) -> void:
	var s: Dictionary = state[r]
	if s.cleared:
		return
	s.cleared = true
	s.sveglia = false
	if defense_room == r:
		defense_room = -1
		defense_timer = 0.0
	if lotta == r:
		lotta = -1
		seal = -1
		Audio.combat(false)
	# Sgombera eventuali nemici rimasti nella stanza (es. dopo Assassinio o Difesa)
	for e in enemies.duplicate():
		if e.room == r and not e.dead and not e.is_boss:
			enemies.erase(e)
			release_enemy(e, true)
	_porte()
	Audio.play("clear", player.global_position)
	stat["liberate"] = int(stat.get("liberate", 0)) + 1

	var gain_shards := 12 if tipo(r) == "normale" else (25 if tipo(r) in ["elite", "miniboss"] else 16)
	if s.doppio:
		gain_shards += 12
	shards += gain_shards

	if tipo(r) == "sigillo":
		avviso("Il Sigillo è esposto: decidi il suo destino!")
		await _wait(0.8)
		if is_inside_tree() and not over and not player.dead:
			decidi(r)
		return

	if tipo(r) != "tesoro":
		allarma(4 if tipo(r) == "normale" else 7)

	# Genera l'Altare Ricompensa al centro stanza
	var c: Vector3 = layout.rooms[r].c
	var p := layout.free_spot(c, c)
	for i in 10:
		if player.flat_to(p).length() > 2.4:
			break
		p = layout.free_spot(c + Vector3(3.2, 0, 0).rotated(Vector3.UP, i * 0.8), c)
	var a := LivingInteractables.Altare.crea(p, r, "premio")
	add_child(a)
	usables.append(a)
	layout.occupy(a.position, 0.8, 0.8, 3)
	VFX.ring(p, 3.4, Color(0.85, 0.60, 1.0), 0.6)
	VFX.burst("magic", p + Vector3.UP, Vector3.UP, Color(0.85, 0.60, 1.0), 1.4)
	if tipo(r) in ["elite", "miniboss", "difesa"]:
		Drop.spawn({"pot": "hp"}, p + Vector3(1.0, 0, 0.5))
	avviso("Stanza liberata! +%d Frammenti · Altare pronto" % gain_shards)
	checkpoint()

# ---------------------------------------------------------------- ricompense (3 carte), Forgia, Mercante, Santuario, Segreta
func _equipped_skills() -> Array:
	return Profile.d.load.filter(func(id): return id != "")

func _mischia(a: Array) -> Array:
	var o := a.duplicate()
	for i in range(o.size() - 1, 0, -1):
		var j := rng_v.randi() % (i + 1)
		var x = o[i]
		o[i] = o[j]
		o[j] = x
	return o

func premio(a: Usable) -> void:
	var s: Dictionary = state[a.room]
	if s.get("premio_preso", false):
		a.spegni()
		return
	var tp := tipo(a.room)
	var cards := _genera_carte_ricompensa(tp, s.get("doppio", false))
	_apri_scelta_ricompensa("Ricompensa · %s" % layout.rooms[a.room].nome, "Scegli una carta per plasmare la tua build.", cards, func():
		s.premio_preso = true
		a.spegni()
		checkpoint())

func _genera_carte_ricompensa(tp: String, bonus := false) -> Array:
	var eq := _equipped_skills()
	var pool_skills := LivingDB.discipline_skills(disciplina).filter(func(id): return not id in eq)
	var cards := []

	# 1. Nuova abilità della disciplina se ci sono slot liberi (priorità forte nelle prime stanze!)
	if eq.size() < 3 and pool_skills.size() > 0 and tp != "tesoro":
		for sid in _mischia(pool_skills).slice(0, 3):
			var syn: Dictionary = (player as Duellante).synergies.synergy_hint_for_skill(sid, eq)
			var desc := Duellante.Vie.SK[sid][5] as String
			if not syn.is_empty():
				desc += "\nSINERGIA: %s" % syn.name
			cards.append({
				"t": Tecniche.skill_name(sid),
				"r": desc,
				"i": "skills/" + sid,
				"c": LivingDB.discipline(disciplina).color,
				"b": "Equipaggia",
				"act": func(): _equip_new_skill(sid),
			})
		return cards

	# 2. Mutazione Leggendaria dedicata per una skill equipaggiata (in stanze élite/miniboss/segreta/corrotte)
	if tp in ["elite", "miniboss", "segreta"] or bonus:
		var mut_cands := []
		for sid in eq + [Profile.d.ult]:
			for mid in LivingDB.mutations_for_skill(sid):
				if player.modifiers.get_mod(sid).mutation == "":
					mut_cands.append([sid, mid])
		if mut_cands.size() > 0:
			var pick: Array = _mischia(mut_cands)[0]
			var md: Dictionary = LivingDB.mutations()[pick[1]]
			cards.append({
				"t": "MUTAZIONE: " + md.name,
				"r": "%s → %s" % [Tecniche.skill_name(pick[0]), md.desc],
				"i": md.icon,
				"c": md.color,
				"b": "Trasforma",
				"act": func():
					player.modifiers.set_mutation(pick[0], pick[1])
					_registra_grimorio("mutations", pick[1])
					avviso("Mutazione forgiata: %s!" % md.name),
			})

	# 3. Reliquia (sempre presente in tesoro/miniboss/segreta o come 1 delle 3 scelte)
	var rel_cands := LivingDB.reliquie_per(disciplina).filter(func(id): return not player.relics.has_relic(id))
	if rel_cands.size() > 0 and (tp in ["tesoro", "miniboss", "segreta"] or cards.size() < 2):
		var rid: String = _mischia(rel_cands)[0]
		var rd: Dictionary = LivingDB.relics()[rid]
		cards.append({
			"t": rd.name,
			"r": "[Reliquia %s] %s" % [rd.rarity.capitalize(), rd.desc],
			"i": rd.icon,
			"c": rd.color,
			"b": "Prendi",
			"act": func():
				player.relics.add_relic(rid, self)
				_registra_grimorio("relics", rid)
				avviso("Reliquia: %s" % rd.name),
		})

	# 4. Modificatore Forgia (Essenza o Comportamento compatibile per una skill equipaggiata)
	if eq.size() > 0:
		var sid: String = _mischia(eq)[0]
		var m: Dictionary = (player as Duellante).modifiers.get_mod(sid)
		if m.essence == "":
			var eid: String = _mischia(LivingDB.INFUSIONI[disciplina])[0]
			var ed: Dictionary = LivingDB.essences()[eid]
			cards.append({
				"t": "%s · %s" % [Tecniche.skill_name(sid), ed.name],
				"r": "[Essenza] %s" % ed.desc,
				"i": "skills/" + sid,
				"c": ed.color,
				"b": "Infondi",
				"act": func():
					player.modifiers.set_essence(sid, eid)
					avviso("%s infusa con %s" % [Tecniche.skill_name(sid), ed.name]),
			})
		elif m.behavior == "":
			var bid: String = _mischia(LivingDB.compatible_behaviors(sid))[0]
			var bd: Dictionary = LivingDB.behaviors()[bid]
			cards.append({
				"t": "%s · %s" % [Tecniche.skill_name(sid), bd.name],
				"r": "[Comportamento] %s" % bd.desc,
				"i": "skills/" + sid,
				"c": bd.color,
				"b": "Forgia",
				"act": func():
					player.modifiers.set_behavior(sid, bid)
					avviso("%s forgiata: %s" % [Tecniche.skill_name(sid), bd.name]),
			})

	# 5. Scambio Ultimate / nuova abilità o potenziamento fino a 3 carte totali
	while cards.size() < 3:
		if pool_skills.size() > 0 and cards.size() == 1:
			var sid: String = _mischia(pool_skills)[0]
			pool_skills.erase(sid)
			var slot_idx := rng_v.randi() % 3
			var syn: Dictionary = (player as Duellante).synergies.synergy_hint_for_skill(sid, eq)
			var txt := "Sostituisce %s (Slot %d)." % [Tecniche.skill_name(Profile.d.load[slot_idx]), slot_idx + 1]
			if not syn.is_empty():
				txt += "\nSINERGIA: %s" % syn.name
			cards.append({
				"t": Tecniche.skill_name(sid),
				"r": txt,
				"i": "skills/" + sid,
				"c": LivingDB.discipline(disciplina).color,
				"b": "Sostituisci",
				"act": func():
					Profile.d.load[slot_idx] = sid
					Game.hud.refresh()
					avviso("Nuova abilità: %s" % Tecniche.skill_name(sid)),
			})
		elif cards.size() == 2 and LivingDB.discipline_ults(disciplina).size() > 1 and rng_v.randf() < 0.35:
			var alts := LivingDB.discipline_ults(disciplina).filter(func(u): return u != Profile.d.ult)
			var uid: String = _mischia(alts)[0]
			cards.append({
				"t": "ULTIMATE: " + Tecniche.skill_name(uid),
				"r": "Sostituisce la tua Ultimate attuale e ricarica +50% barra Ultimate.",
				"i": "skills/" + uid,
				"c": "ffd36a",
				"b": "Cambia Ult",
				"act": func():
					Profile.d.ult = uid
					player.add_ult_charge(50.0)
					Game.hud.refresh()
					avviso("Nuova Ultimate: %s" % Tecniche.skill_name(uid)),
			})
		else:
			var sid: String = eq[rng_v.randi() % eq.size()] if eq.size() > 0 else Profile.d.ult
			cards.append({
				"t": "Tempra: " + Tecniche.skill_name(sid),
				"r": "+14% danni, -5% cooldown per %s e +10 Frammenti." % Tecniche.skill_name(sid),
				"i": "skills/" + sid,
				"c": "ffb850",
				"b": "Potenzia",
				"act": func():
					player.modifiers.upgrade_level(sid)
					shards += 10
					avviso("%s potenziata!" % Tecniche.skill_name(sid)),
			})
	return cards.slice(0, 3)

func _equip_new_skill(sid: String) -> void:
	for i in 3:
		if Profile.d.load[i] == "":
			Profile.d.load[i] = sid
			break
	Game.hud.refresh()
	avviso("Appresa: %s" % Tecniche.skill_name(sid))
	var syns: Array = (player as Duellante).synergies.active_synergies(_equipped_skills())
	if syns.size() > 0:
		avviso("SINERGIA ATTIVA: %s!" % syns[-1].name)

func _apri_scelta_ricompensa(titolo: String, sotto: String, cards: Array, on_done: Callable) -> void:
	var ui_cards := []
	for c in cards:
		ui_cards.append({"t": c.t, "r": c.r, "i": c.i, "c": c.c, "b": c.get("b", "Prendi")})
	if titolo.begins_with("Mercante") and ui_cards.size()<3:
		ui_cards.append({"t":"Conserva i frammenti","r":"Torna quando vuoi durante questa spedizione.","i":"s_arrow","c":"decba3","b":"Esci"})
	Game.open("scelta", {
		"titolo": titolo, "sotto": sotto, "carte": ui_cards, "indietro": titolo.begins_with("Mercante"),
		"cb": func(idx: int):
			if idx >= 0 and idx < cards.size():
				(cards[idx].act as Callable).call()
			if on_done.is_valid():
				on_done.call()
	})

func apri_forgia() -> void:
	Game.open("forgia_living", {"run": self})

const COSTO_SILENZIO:=75
func offri_silenzio() -> bool:
	if shards<COSTO_SILENZIO or allerta<15 or "silenzio" in shop_bought: return false
	shards-=COSTO_SILENZIO
	shop_bought.append("silenzio")
	allarma(-15.0)
	checkpoint()
	return true

func apri_mercante() -> void:
	var rel_cands := LivingDB.reliquie_per(disciplina).filter(func(id): return not player.relics.has_relic(id) and not id in shop_bought)
	var cards := []
	if rel_cands.size() > 0:
		var rid: String = rel_cands[0]
		var rd: Dictionary = LivingDB.relics()[rid]
		var price := int(rd.price)
		cards.append({
			"t": "%s (%d Fr.)" % [rd.name, price],
			"r": rd.desc,
			"i": rd.icon,
			"c": rd.color,
			"b": "Compra" if shards >= price else "Servono %d" % price,
			"act": func():
				if shards < price:
					avviso("Frammenti insufficienti (%d / %d)" % [shards, price])
					return
				shards -= price
				shop_bought.append(rid)
				player.relics.add_relic(rid, self)
				_registra_grimorio("relics", rid)
				avviso("Acquistata: %s" % rd.name)
				checkpoint(),
		})
	cards.append({
		"t": "Fiala Cremisi (40 Fr.)",
		"r": "Aggiunge +1 Pozione Salute e cura subito il 30% degli HP.",
		"i": "s_dot",
		"c": "ff5878",
		"b": "Compra" if shards >= 40 else "Servono 40",
		"act": func():
			if shards < 40:
				avviso("Frammenti insufficienti")
				return
			shards -= 40
			Profile.d.pot.hp = int(Profile.d.pot.hp) + 1
			player.heal(player.max_hp * 0.30)
			avviso("+1 Pozione Salute!")
			checkpoint(),
	})
	if "silenzio" not in shop_bought:
		cards.append({
			"t":"Offerta di Silenzio · %d Fr."%COSTO_SILENZIO,
			"r":"Allerta −15. Una sola volta per spedizione. Richiede almeno 15 punti di Allerta.",
			"i":"s_moon","c":"62c8ff",
			"b":"Allerta bassa" if allerta<15 else ("Offri" if shards>=COSTO_SILENZIO else "Servono 75"),
			"act":func():
				if not offri_silenzio(): avviso("Servono 75 frammenti e almeno 15 di Allerta."),
		})
	_apri_scelta_ricompensa("Mercante di Vael · %d Frammenti" % shards, "Scambia i frammenti della discesa o torna indietro per conservarli.", cards, Callable())

func apri_santuario(u: Usable) -> void:
	if state[u.room].get("santuario_usato", false):
		u.spegni()
		return
	var rel_cands := LivingDB.reliquie_per(disciplina).filter(func(id): return not player.relics.has_relic(id))
	var rid: String = _mischia(rel_cands)[0] if rel_cands.size() > 0 else ""
	var cards := [
		{
			"t": "Preghiera del Silenzio",
			"r": "Recuperi il 50% della salute massima e l'Allerta scende di 10 punti.",
			"i": "s_star", "c": "62c8ff", "b": "Riposa",
			"act": func():
				player.heal(player.max_hp * 0.50)
				allarma(-10.0)
				state[u.room].santuario_usato = true
				u.spegni()
				checkpoint(),
		},
		{
			"t": "Dono del Santuario",
			"r": "Ottieni una Reliquia gratuita (%s), ma l'Allerta sale di +20." % (LivingDB.relics()[rid].name if rid != "" else "+28 Frammenti"),
			"i": "s_eye", "c": "c868ff", "b": "Accetta",
			"act": func():
				if rid != "":
					player.relics.add_relic(rid, self)
					_registra_grimorio("relics", rid)
					avviso("Reliquia del Patto: %s" % LivingDB.relics()[rid].name)
				else:
					shards += 28
				allarma(20.0)
				state[u.room].santuario_usato = true
				u.spegni()
				checkpoint(),
		},
		{
			"t": "Tributo di Sangue",
			"r": "Sacrifichi il 18% della salute attuale per +35 Frammenti e +45% carica Ultimate.",
			"i": "s_skull", "c": "ff5566", "b": "Sacrifica",
			"act": func():
				player.hp = maxf(10.0, player.hp - player.max_hp * 0.18)
				shards += 35
				player.add_ult_charge(45.0)
				state[u.room].santuario_usato = true
				u.spegni()
				checkpoint(),
		},
	]
	_apri_scelta_ricompensa("Santuario Muto", "Un'eco dell'Ordine ti offre una scelta.", cards, Callable())

func apri_segreta(u: Usable) -> void:
	if not secret_unlocked: return
	if state[u.room].get("segreta_aperta", false):
		u.spegni()
		return
	shards += 25
	var cards := _genera_carte_ricompensa("segreta", true)
	_apri_scelta_ricompensa("Reliquiario Segreto (+25 Frammenti)", "Hai scoperto una Camera Segreta dell'Ordine Muto!", cards, func():
		state[u.room].segreta_aperta = true
		u.spegni()
		checkpoint())

# ---------------------------------------------------------------- Sigilli & Trasformazioni Visibili del Dungeon
func decidi(r: int) -> void:
	var id: String = layout.rooms[r].sigillo
	var S: Dictionary = SIGILLI[id]
	var si := Color("7fe08a")
	var no := Color("ff8a80")
	var ultimo: bool = sigilli.values().count("spezza") == 2
	var a := {
		"t": "SPEZZA",
		"righe": [[S.perde, si], ["Vhorgast fa il 10% di danni in meno.", si], [S.prezzo, no], ["Allerta +20. Una stanza può crollare e le guardie passano a un altro sigillo.", no]],
		"i": "s_x", "c": "62c8ff", "b": "Spezza",
	}
	if ultimo:
		a = {
			"t": "LASCIA",
			"righe": [["Ha l'energia degli altri due: non si può spezzare.", UI.TXT], ["Allerta +10.", no], ["Vhorgast mantiene questo potere: diventa %s." % Re.FORME[id].n, no]],
			"i": "s_lock", "c": "d8d0e8", "b": "Lascia",
		}
	Game.open("scelta", {
		"titolo": S.n, "sotto": "Ogni scelta trasforma visibilmente il dungeon e il Boss finale.", "largo": 560,
		"carte": [
			a,
			{
				"t": "ASSORBI",
				"righe": [[S.tuo, si], ["Ricompensa immediata + Mutazione/Reliquia.", si], [S.suo, no], ["Allerta +30, una stanza si corrompe con premio doppio, Vhorgast +10% HP.", no]],
				"i": S.i, "c": "ff5566", "b": "Assorbi",
			},
		],
		"cb": func(i): sigillo(id, "assorbi" if i else ("lascia" if ultimo else "spezza")),
	})

func sigillo(id: String, scelta: String) -> void:
	sigilli[id] = scelta
	storia.append({"spezza": "Spezzato: ", "assorbi": "Assorbito: ", "lascia": "Lasciato: "}[scelta] + SIGILLI[id].b)
	_poteri(false)

	# Effetto visivo immediato e inconfondibile sul pavimento e sull'ambiente
	var wave_col := Color("d040ff") if scelta == "assorbi" else Color("62c8ff")
	VFX.ring(player.global_position, 11.0, wave_col, 1.0)
	VFX.fx("frenzy", player.global_position)
	VFX.shake(0.65)
	Audio.play("ult", player.global_position, 0.85)

	if scelta == "assorbi":
		rivelare_segreta()
		var cards := _genera_carte_ricompensa("elite", true)
		coda.append(func(): _apri_scelta_ricompensa("Potere Rubato: " + SIGILLI[id].b, "Il dungeon reagisce mentre assorbi il Sigillo.", cards, func(): checkpoint()))
	if scelta != "lascia":
		_muta(scelta)
	allarma({"spezza": 20.0, "assorbi": 30.0, "lascia": 10.0}[scelta])
	if scelta == "spezza":
		_trasferisci()
	if rotti() == 3:
		avviso("Tutti e 3 i Sigilli sono decisi: il Trono di Vhorgast è aperto!")
	_porte()
	checkpoint()

func _trasferisci() -> void:
	var L: Array = layout.rooms.filter(func(q): return q.tipo == "sigillo" and not sigilli.has(q.sigillo))
	if L.is_empty():
		return
	var q: Dictionary = _mischia(L)[0]
	var s: Dictionary = state[q.id]
	carico[q.sigillo] = int(carico.get(q.sigillo, 0)) + 1
	mutazioni[q.id] = "energia"
	for i in 2:
		s.da.push_front({"k": "skeleton", "e": "swift" if i == 0 else ""})
	s.quanti += 2
	avviso("L'energia del sigillo potenzia %s" % SIGILLI[q.sigillo].n)

func _muta(scelta: String) -> void:
	eco_muta = stat.t
	# Sposta le scorciatoie garantendo sempre la raggiungibilità critica
	var mosse := false
	for c in range(layout.tronchi, layout.cors.size()):
		if state[layout.cors[c].a].crollata or state[layout.cors[c].b].crollata:
			continue
		sbarrati[c] = not sbarrati[c]
		mutazioni[layout.cors[c].a] = "passaggio"
		mutazioni[layout.cors[c].b] = "passaggio"
		mosse = true
	if mosse:
		avviso("Le pareti delle Catacombe si spostano: scorciatoie mutate!")

	var collapsed_map := {}
	for rid in state:
		if state[rid].crollata:
			collapsed_map[rid] = true

	var ignote: Array = state.keys().filter(func(r): return combattimento(r) and not state[r].seen and not state[r].cleared and r != room)
	ignote = _mischia(ignote)

	if scelta == "spezza":
		for r in ignote:
			if (layout as DungeonGraph).can_collapse(r, room, sbarrati, collapsed_map):
				_dormi(r)
				state[r].crollata = true
				state[r].cleared = true
				mutazioni[r] = "crollo"
				for c in layout.rooms[r].doors:
					sbarrati[c] = true
				storia.append("%s è crollata" % layout.rooms[r].nome)
				avviso("%s crolla nell'abisso: il suo premio è perduto!" % layout.rooms[r].nome)
				return
		avviso("Il dungeon trema violentemente, ma i passaggi reggono")
		return

	# Assorbi: corrompe una stanza non visitata aumentando pericolo e ricompensa
	var cand := ignote.filter(func(r): return not state[r].doppio)
	if cand.size() > 0:
		var r: int = cand[0]
		var s: Dictionary = state[r]
		_dormi(r)
		s.da.append({"k": "knight", "e": "blazing"})
		s.quanti = s.da.size()
		s.doppio = true
		mutazioni[r] = "corruzione"
		storia.append("%s è stata corrotta" % layout.rooms[r].nome)
		avviso("%s si corrompe: nemici potenziati e ricompensa rara!" % layout.rooms[r].nome)

func ignorate() -> int:
	var n := morti_re
	for r in state:
		if combattimento(r) and not state[r].cleared and not state[r].crollata:
			n += 1
	return n

func _porte() -> void:
	for k: Vector2i in porte:
		var t := tipo(k.y)
		var giu: bool = lotta == k.y or sbarrati.get(k.x, false) or state[k.y].crollata
		if t == "trono":
			giu = rotti() < 3 or seal == k.y
		elif layout.cors[k.x].secret:
			giu = not secret_unlocked or lotta==k.y
		if porte[k].shut != giu:
			porte[k].set_shut(giu)

# ---------------------------------------------------------------- Vhorgast dinamico
func forma_re() -> String:
	var f := ""
	for id in sigilli:
		if sigilli[id] == "assorbi":
			f = id
	if f == "" and rotti() == 3:
		for id in sigilli:
			if sigilli[id] == "lascia":
				f = id
	return f if f != "" else "lama"

func scheda() -> Array:
	var f := forma_re()
	var F: Dictionary = Re.FORME[f]
	var righe := []
	for id in SIGILLI:
		var k: String = sigilli.get(id, "lascia")
		righe.append([
			{"lama": "Area e Veleno", "ossa": "Evocazione Morti", "corona": "Armatura"}[id] + {"spezza": ": rimossi", "assorbi": ": POTENZIATI", "lascia": ": attivi"}[k],
			{"spezza": Color("7fe08a"), "assorbi": Color("ff8a80"), "lascia": Color("ffd36a")}[k],
		])
	var g := ignorate() + (2 if livello_allerta() >= 3 else 0)
	righe.append(["Guardie del Trono: %d" % mini(g, 5) if g else "Nessuna guardia extra", UI.TXT])
	var build_lines := []
	for sid in _equipped_skills():
		build_lines.append([player.modifiers.display_title(sid, Tecniche.skill_name(sid)), Color("e6c8ff")])
	build_lines.append(["Ult: " + Tecniche.skill_name(Profile.d.ult), Color("ffd36a")])
	return [
		{"t": "Vhorgast " + F.n, "r": F.d, "i": SIGILLI[f].i, "c": F.c},
		{"t": "I Suoi Poteri", "righe": righe, "i": "s_skull", "c": "50b0ff"},
		{"t": "La Tua Build", "righe": build_lines, "i": "s_hammer", "c": "ffb050"},
	]

func _boss_intro(R: Dictionary) -> void:
	for r in state:
		_dormi(r)
	player.control = false
	player.act = {}
	avvisi.clear()
	var letta := [false]
	Game.open("scelta", {"titolo": "Il Custode che hai plasmato", "sotto": Re.FORME[forma_re()].d, "carte": scheda(), "bottone": "Affronta Vhorgast", "cb": func(_i): letta[0] = true})
	while not letta[0]:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var from := player.global_position
	var dr := (R.c - from as Vector3).normalized()
	boss = Re.new()
	boss.sig = {"lama": "", "ossa": "", "corona": ""}.merged(sigilli, true)
	boss.guardie = ignorate() + (2 if livello_allerta() >= 3 else 0)
	boss.forma = forma_re()
	boss.setup("boss_king", ml + 1)
	boss.position = R.c
	add_child(boss)
	enemies.append(boss)
	boss.died.connect(_on_boss_dead)
	_registra_grimorio("boss_forms", boss.forma)
	Audio.boss(true)
	_in = layout.free_spot(from + dr * 3.0, from)
	var tw := create_tween()
	tw.tween_property(player, "global_position", _in, 0.45)
	seal = R.id
	_porte()
	cam.pan(R.c + Vector3(0, 1.0, 0))
	var ow := cam.want
	cam.want = 20.0
	Game.hud.boss_card(boss)
	await _wait(0.8)
	if over or not is_inside_tree():
		return
	boss.intro()
	await _wait(1.8)
	if over or not is_inside_tree():
		return
	cam.release()
	cam.want = minf(ow + 2.5, IsoCam.FAR)
	player.control = true
	stat["duello"] = stat.t
	boss.engage()
	Game.hud.boss_bar(boss)

func _on_boss_dead(b: Actor) -> void:
	enemies.erase(b)
	for e in enemies.duplicate():
		if not e.dead:
			e.hp = 0
			e.die({"type": "shadow", "dir": Vector3.FORWARD, "kb": 0.0, "back": false, "crit": false, "src": "boss"})
	hz.L.clear()
	for p in Projectile.pool:
		if is_instance_valid(p):
			p.off()
	Audio.boss(false)
	slowmo(1.5, 0.3)
	VFX.shake(1.0)
	player.inv = 9.0
	Game.hud.boss_bar(null)
	await _wait(2.4)
	if is_inside_tree() and not over:
		_finish(true)

func _on_death(_a: Actor) -> void:
	if over:
		return
	over = true
	player.control = false
	Audio.boss(false)
	await _wait(1.6)
	if is_inside_tree():
		_finish(false)

func _finish(win: bool) -> void:
	over = true
	if stat.has("duello"):
		stat["duello"] = stat.t - float(stat.duello)
	player.control = false
	Hub.clear()
	VFX.time_reset()

	# Progressione permanente: Frammenti d'Eclissi + Maestria Disciplina + Lore!
	var perm_shards := 18 + int(stat.get("liberate", 0)) * 6 + rotti() * 14 + (65 if win else 0)
	var mastery_xp := 20 + int(stat.kills) * 2 + (80 if win else 0)
	Profile.d["eclipse_shards"] = int(Profile.d.get("eclipse_shards", 0)) + perm_shards
	var mast: Dictionary = Profile.d.get("mastery", {})
	mast[disciplina] = int(mast.get(disciplina, 0)) + mastery_xp
	Profile.d["mastery"] = mast
	Profile.d["living_runs"] = int(Profile.d.get("living_runs", 0)) + 1
	if win:
		Profile.d["living_wins"] = int(Profile.d.get("living_wins", 0)) + 1
	# Sblocca un nuovo frammento di storia nel Grimorio
	var lore_list := LivingDB.lore()
	for lf in lore_list:
		var g_lore: Array = Profile.d.get("grimorio", {}).get("lore", [])
		if not lf.id in g_lore:
			_registra_grimorio("lore", lf.id)
			break
	Profile.d["living_run"] = {}
	Profile.save_game()
	Game.open("esito_living", {"win": win, "run": self, "perm_shards": perm_shards, "mastery_xp": mastery_xp})

func _registra_grimorio(cat: String, id: String) -> void:
	if not Profile.d.has("grimorio") or not (Profile.d.grimorio is Dictionary):
		Profile.d["grimorio"] = {"relics": [], "mutations": [], "boss_forms": [], "lore": []}
	var arr: Array = Profile.d.grimorio.get(cat, [])
	if not id in arr:
		arr.append(id)
		Profile.d.grimorio[cat] = arr

# ---------------------------------------------------------------- uccisioni, obiettivi e leggibilità
func _on_kill(e: Enemy) -> void:
	enemies.erase(e)
	if player.target == e:
		player.target = null
	if over:
		return
	stat.kills += 1
	var gain := 0 if e.summoned else (1 if e.elite == "" else int(5 * player.relics.elite_shard_mult()))
	shards += gain
	if e.elite != "":
		stat.elites += 1
	if not boss and randf() < (0.85 if e.elite != "" else 0.08):
		Drop.spawn({"orb": 1}, e.global_position)
	elif boss and randf() < 0.30:
		Drop.spawn({"orb": 1}, e.global_position)

	# Controllo obiettivi speciali stanza!
	if e.room >= 0 and not state[e.room].cleared:
		var tp := tipo(e.room)
		if tp == "assassinio" and e.get_meta("priority", false):
			avviso("Bersaglio eliminato! Le guardie si disperdono!")
			_libera(e.room)
		elif tp == "miniboss" and e.get_meta("priority", false):
			avviso("Campione dell'Eclissi sconfitto!")
			_libera(e.room)
		elif tp == "altari" and e.get_meta("altar_guard", false):
			var rem := enemies.filter(func(x): return x.room == e.room and not x.dead and x.get_meta("altar_guard", false)).size()
			var rem_q: int = (state[e.room].da as Array).filter(func(x): return x.get("altar_guard", false)).size()
			if rem + rem_q == 0:
				avviso("Tutti gli Altari Corrotti sono stati purificati!")
				_libera(e.room)

func open_chest(u: Usable) -> void:
	shards += 12
	Drop.spawn({"pot": "hp"}, u.global_position + Vector3(0.5, 0, 0.5))
	Drop.spawn({"orb": 1}, u.global_position + Vector3(-0.5, 0, 0.5))
	u.set_meta("opened", true)
	avviso("Forziere aperto: +12 Frammenti e Fiala!")

func drop_gold(_p: Vector3, _k: int) -> void:
	pass
func drop_loot(_p: Vector3, _l: float, _m: int, _n: int) -> void:
	pass

func ask_token(e: Enemy, ranged: bool) -> bool:
	if ranged and not Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).grow(-25).has_point(cam.unproject_position(e.center())):
		return false
	if token_cd > 0 or tokens.size() >= (2 if boss else 3) or (ranged and tokens.values().has(true)) or (not ranged and tokens.values().count(false) >= 2):
		return false
	tokens[e] = ranged
	token_cd = 0.42
	return true
func strike(_e: Enemy, _a: Dictionary, _hp: float) -> void:
	pass
func denied() -> void:
	pass
func wire(_q: Vector3) -> void:
	pass
func perfect() -> void:
	pass
func vial(_q: Vector3) -> void:
	if sigilli.get("lama") == "assorbi":
		player.skills.wave(player.aim, 0.9, {"d": 1, "via": ["sigillo"]})

func contact(e: Enemy, src: String, back: bool) -> void:
	if not src in ["atk", "dash_atk"]:
		return
	if stat.t - float(get_meta("premio_t", -5.0)) < 0.4:
		return
	var carica: bool = e.state == Enemy.S.ATTACK and e.atk.has("hit") and e.atk.t < e.atk.hit
	if (back and stat.t - float(e.get_meta("back_at", -5.0)) >= 3.0) or (carica and not e.is_boss):
		e.set_meta("back_at", stat.t)
		set_meta("premio_t", stat.t)
		player.frenzy("precision", 6.25)

func priority_target(rng_: float) -> Enemy:
	if is_instance_valid(target_elite) and not target_elite.dead and player.flat_to(target_elite.global_position).length() <= rng_:
		return target_elite
	var best: Enemy = null
	var best_sc := -1e9
	for e in near_enemies(player.global_position, rng_):
		if e.dead or e.untargetable or layout.muro(player.global_position, e.global_position):
			continue
		var d := player.flat_to(e.global_position).length()
		var sc := (20.0 if e.elite != "" else 0.0) + (12.0 if e.id in ["archer", "mage"] else 0.0) - d
		if sc > best_sc:
			best_sc = sc
			best = e
	return best

func dmg_number(e: Enemy, n: float, _o: Dictionary) -> void:
	e.set_meta("bar", 3.0)
	var id := e.get_instance_id()
	if not somme.has(id):
		somme[id] = [e.center(), 0.0]
	somme[id][1] += n

func avviso(s: String) -> void:
	avvisi.append({"s": s, "t": 0.0})
	if avvisi.size() > 3:
		avvisi.pop_front()

func _process(dt: float) -> void:
	super(dt)
	if not pronto:
		return
	if defense_room >= 0 and not over and not state[defense_room].cleared:
		defense_timer -= dt
		if defense_timer <= 0.0:
			avviso("Sigillo difeso con successo!")
			_libera(defense_room)
	if coda.size() and Game.stack.is_empty() and not over and not player.dead:
		(coda.pop_front() as Callable).call()
	for a in avvisi.duplicate():
		a.t += dt
		if a.t > 4.6:
			avvisi.erase(a)
	if stat.t >= somme_t:
		somme_t = stat.t + 0.35
		var n := 0
		for id in somme:
			popup(somme[id][0], str(roundi(somme[id][1])), Color.WHITE, 0.8)
			n += 1
			if n == 3:
				break
		somme.clear()

func _physics_process(dt: float) -> void:
	if not pronto:
		return
	super(dt)

# Bridge VFX chiamati dalle 61 skill di living_skills.gd e duellante.gd
func scarica(a: Vector3, b: Vector3, col := Color("c454ff"), width := 0.72, dur := 0.16) -> void:
	vfx_pool.scarica(a, b, col, width, dur)
func spada_spettrale(origin: Vector3, dir: Vector3, dist := 7.0, dur := 0.28, scale_v := 1.2) -> void:
	vfx_pool.spada_spettrale(origin, dir, dist, dur, scale_v)
func lancia_shuriken(origin: Vector3, dir: Vector3, dist := 10.0, dur := 0.45, scale_v := 1.0, spin_turns := 4.0) -> void:
	vfx_pool.lancia_shuriken(origin, dir, dist, dur, scale_v, spin_turns)
func fiamma_astra(pos: Vector3, scale_v := 1.0, dur := 0.55) -> void:
	vfx_pool.fiamma_astra(pos, scale_v, dur)
func onda_fuoco_astra(origin: Vector3, dir: Vector3, dist := 10.0, dur := 0.42, scale_v := 0.9) -> void:
	vfx_pool.onda_fuoco_astra(origin, dir, dist, dur, scale_v)
func cristallo_astra(pos: Vector3, scale_v := 1.0, dur := 0.85) -> void:
	vfx_pool.cristallo_astra(pos, scale_v, dur)
func lancia_ghiaccio_astra(origin: Vector3, dir: Vector3, dist := 11.0, dur := 0.36, scale_v := 0.85) -> void:
	vfx_pool.lancia_ghiaccio_astra(origin, dir, dist, dur, scale_v)
