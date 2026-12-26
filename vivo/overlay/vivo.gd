extends Run
## NOCTHARA — Dungeon vivente (prototipo). Una discesa: forgia, 6-8 stanze a scelta, tre sigilli, Vhorgast.
## Tiene le ottimizzazioni di Orda V14: riserva di nemici, preriscaldamento degli effetti, pochi attacchi per volta, danni sommati.
const Discipline := preload("res://scripts/vivo/disciplina.gd")
const Viandante := preload("res://scripts/vivo/viandante.gd")
const Pianta := preload("res://scripts/vivo/pianta.gd")
const Tecniche := preload("res://scripts/vivo/tecniche.gd")
const Eventi := preload("res://scripts/vivo/eventi.gd")
const Arti := preload("res://scripts/vivo/arti.gd")
const Re := preload("res://scripts/vivo/re.gd")
const Altare := preload("res://scripts/vivo/altare.gd")
const Costruttore := preload("res://scripts/vivo/costruttore.gd")
const Ambienti := preload("res://scripts/vivo/ambienti.gd")
const Segni := preload("res://scripts/vivo/segni.gd")

const VITA_RE := 2.5
const DANNO_RE := 0.6
const VITA_NEMICI := 1.8
const DANNO_NEMICI := 1.25
const QUANTI := {"normale": [8, 12], "dura": [12, 16], "elite": [5, 10], "sigillo": [6, 12]}
const TIPI := {
	"forgia": {"n": "Forgia", "i": "s_hammer", "c": "ffb050"},
	"normale": {"n": "Combattimento", "i": "s_sword", "c": "d8d0e8", "s": 1},
	"dura": {"n": "Combattimento difficile", "i": "s_sword", "c": "ff9a4a", "s": 2},
	"elite": {"n": "Stanza élite", "i": "s_skull", "c": "ff5566", "s": 3},
	"fonte": {"n": "Riposo", "i": "s_star", "c": "62c8ff"},
	"sigillo": {"n": "Sigillo", "i": "s_eye", "c": "b48cff", "s": 2},
	"trono": {"n": "Boss", "i": "s_moon", "c": "50b0ff", "s": 3}}
## Ogni scelta costa: spezzare indebolisce il Re ma toglie qualcosa a te; assorbire ti da' un pezzo di tecnica e un potere, ma il Re prende quella forma.
const SIGILLI := {
	"lama": {"n": "Sigillo della Corruzione", "b": "Corruzione", "i": "s_eye",
		"perde": "Il Re perde il vortice, la croce di lame e il veleno a terra.", "prezzo": "Tu fai il 6% di danni in meno.",
		"tuo": "Il tuo 4º colpo di fila lancia un'onda di lame.", "suo": "Vhorgast diventa CORROTTO: usa subito tutti gli attacchi ad area e avvelena il terreno."},
	"ossa": {"n": "Sigillo della Cripta", "b": "Cripta", "i": "s_skull",
		"perde": "Il Re non può più evocare i morti.", "prezzo": "La tua vita massima scende del 5%.",
		"tuo": "La tua vita massima sale del 10%.", "suo": "Vhorgast diventa EVOCATORE: richiama i morti fin dall'inizio."},
	"corona": {"n": "Sigillo dell'Armatura", "b": "Armatura", "i": "s_star",
		"perde": "Il Re ha il 30% di vita in meno e nessuna armatura.", "prezzo": "Le tue tecniche si ricaricano il 12% più lente.",
		"tuo": "Le tue tecniche si ricaricano il 20% più in fretta.", "suo": "Vhorgast diventa CORAZZATO: subisce molti meno danni, tranne dopo i colpi pesanti."}}
const ALLERTA := [[30, "Il Custode ti ha sentito", "le trappole dormienti si svegliano"], [60, "Il Custode ti cerca", "un cacciatore élite in ogni nuova stanza"], [90, "Il Custode è furioso", "i nemici fanno più male e il Re ha due guardie in più"]]

var forgia: Tecniche
var segni: Control
var sigilli := {}
var lotta := -1
var sbarrati := {}
var porte := {}
var riserva := {}
var basi := {}
var morti_re := 0
var avvisi := []
var somme := {}
var somme_t := 0.0
var suggerito := ""
var pronto := false
var rng_v := RandomNumberGenerator.new()
var storia := []
var lod := []
var tempra := 0.0
var allerta := 0.0
var carico := {}
var trappole := []
var vene := []
var coda := []
var disciplina := "lame"
var mutazioni := {}
var eco_muta := -9.0

func build() -> void:
	rng_v.seed = hash(int(cfg.seed) * 31 + 7)
	DB.ui_txt["use_ritual"] = ["Sfida il sigillo", "Challenge the seal"]  # spezzarlo o assorbirlo si decide dopo
	layout = Pianta.new()
	layout.genera(int(cfg.seed))
	world = WorldEnv.make(theme)
	add_child(world)
	hz = Hazards.new()
	add_child(hz)
	swarm = Swarm.new()
	add_child(swarm)
	Costruttore.new().build(self)
	for r in layout.rooms:
		state[r.id] = {"seen": r.id == 0, "spawned": false, "cleared": r.tipo in ["forgia", "fonte"], "sveglia": false, "da": [], "premio": "", "doppio": false, "crollata": false, "pezzi": 0}
		_componi(r.id, r.tipo)
		for c in r.doors:
			var g := Gate.make(layout.soglia(c, r.id, 0.5), layout.cors[c].hz)
			add_child(g)
			porte[Vector2i(c, r.id)] = g
	for c in range(layout.tronchi, layout.cors.size()):
		sbarrati[c] = c % 2 == 0
	player = Viandante.new()
	add_child(player)
	player.procs = Eventi.new(player)
	player.procs.rebuild()
	Arti.registra()
	player.skills = Arti.new(player)
	player.skills.run = self
	forgia = Tecniche.new(self)
	forgia.aggiorna()
	player.global_position = layout.free_spot(layout.rooms[0].c + Vector3(1.5, 0, 1.5), layout.rooms[0].c)
	cam = IsoCam.new()
	cam.target = player
	add_child(cam)
	cam.snap()
	float_ = FloatText.new()
	add_child(float_)
	player.died.connect(_on_death)
	player.damaged.connect(func(_a, n): stat.dmg += n)
	Profile.updated.connect(_poteri)
	player.reset_physics_interpolation()
	var a: Usable = Altare.crea(layout.free_spot(layout.rooms[0].c + Vector3(-2, 0, -2), layout.rooms[0].c), 0, true)
	add_child(a)
	usables.append(a)
	layout.occupy(a.position, 0.8, 0.8, 3)
	room = 0

## Chi abita la stanza, e che cosa lascia
func _componi(r: int, tipo: String) -> void:
	var s: Dictionary = state[r]
	s.da = []
	if not QUANTI.has(tipo):
		return
	var n := rng_v.randi_range(QUANTI[tipo][0], QUANTI[tipo][1])
	if tipo == "elite":
		for i in 1 + int(n >= 8):
			s.da.append({"k": ["skeleton", "spider", "archer"][rng_v.randi() % 3], "e": ["swift", "vampire", "blazing", "warded", "splitting", "shade"][rng_v.randi() % 6]})
	elif tipo == "dura":
		s.da.append({"k": "golem", "e": ""})
	while s.da.size() < n:
		var k := _abitante(r)
		s.da.insert(rng_v.randi_range(0, s.da.size()), {"k": k, "e": ""})
	s.quanti = n
	s.premio = {"normale": "potere", "dura": "scelta", "elite": "tempra", "sigillo": "sigillo"}[tipo]
	s.pezzi = 2 if tipo == "elite" else 1

## Un nemico pescato fra gli abitanti di quell'ambiente
func _abitante(r: int) -> String:
	var g: Dictionary = layout.rooms[r].amb.gente
	var tot := 0
	for k in g:
		tot += g[k]
	var x := rng_v.randi() % tot
	for k in g:
		x -= g[k]
		if x < 0:
			return k if state[r].da.filter(func(q): return q.k == k).size() < Ambienti.TETTO.get(k, 99) else ("spider" if g.has("spider") else "skeleton")
	return "skeleton"
## Per il cartello: chi e' piu' numeroso nella stanza
func folla(r: int) -> String:
	var n := {}
	for q in state[r].da:
		n[q.k] = int(n.get(q.k, 0)) + 1
	var o := n.keys()
	o.sort_custom(func(a, b): return n[a] > n[b])
	return "" if o.is_empty() else "Abitata da " + Ambienti.FOLLA[o[0]] + (" e " + Ambienti.FOLLA[o[1]] if o.size() > 1 else "")

func assets() -> Array:
	var o := super()
	for arma in ["bow", "staff", "arrow"]:
		o.append("res://assets/weapons/%s.glb" % arma)
	for k in ["spider", "hound", "corrupted", "knight"]:
		o.append("res://assets/chars/%s.glb" % k)
	return o
## Nemici che compaiono solo in alcune discese
func _ospiti() -> Array:
	return ["hound", "corrupted", "knight"].filter(func(k): return layout.rooms.any(func(r): return r.amb.has("gente") and r.amb.gente.has(k)))
func warm() -> void:
	super()
	preload("res://scripts/vivo/sfera.gd").crea(_warm, player.global_position + Vector3(1, 1, -2), Color("65e6ed"), 0.8)
	for arma in ["bow", "staff"]:
		var w := Mats.weapon(arma)
		_warm.add_child(w)
		w.global_position = player.global_position + Vector3(1, 1, -2)
	for k in ["spider", "boss_king"] + _ospiti():
		var r := Rig.make(k)
		_warm.add_child(r)
		r.position = player.global_position + Vector3(2, 0, -4 if k == "boss_king" else -2)
		for m in r.meshes:
			m.set_instance_shader_parameter("dissolve", 0.3)

# ---------------------------------------------------------------- riserva (da Orda)
func prepare_pool() -> void:
	player.control = false
	var servono := {"skeleton|": 20, "archer|": 6, "spider|": 12, "golem|": 2, "skeleton|swift": 2}
	for k in _ospiti():
		servono[k + "|"] = int(Ambienti.TETTO[k]) + 1
	for r in state:
		for q in state[r].da:
			if q.e != "":
				var k: String = q.k + "|" + q.e
				servono[k] = maxi(int(servono.get(k, 0)), state[r].da.filter(func(x): return x.k == q.k and x.e == q.e).size())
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
			if i % 2 == 0:
				await get_tree().process_frame
	for k in ["skeleton", "archer", "spider", "golem"] + _ospiti():
		for a in ["alert", "attack", "death"]:
			Audio._get_stream("%s_%s" % [DB.enemies[k].sfx, a])
	for s in ["hit_bone", "hit_stone", "hit_flesh", "hit_metal", "swing", "crit", "bow", "cast", "dodge", "perfect", "smoke", "teleport", "ult", "hurt", "blast", "throw", "shrine", "clear", "gate"]:
		Audio._get_stream(s)
	await VFX.preload_orda_particles(player.center())
	VFX.pri = 3
	for j in VFX.lim("ghosts"):
		VFX.ghost(player.rig)
		await get_tree().process_frame
	VFX.pri = 1

func release_enemy(e: Enemy, fresh := false) -> void:
	if not is_instance_valid(e) or e.is_boss:
		return
	var k := e.id + "|" + e.elite
	if riserva[k].has(e):
		return
	e.dead = true
	e.hide()
	e.collision_layer = 0
	e.collision_mask = 0
	e.process_mode = Node.PROCESS_MODE_DISABLED
	if player.target == e:
		player.target = null
	e.set_meta("pronto", stat.t + (0.0 if fresh else 1.0))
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
	e.max_hp = b[0]
	e.hp = b[0]
	e.dmg = b[1] * (1.2 if livello_allerta() >= 3 else 1.0)
	e.poise = b[2]
	e.shield = b[3]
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
	for m in ["bar", "acc", "smoked", "back_at", "lontano", "segno", "catena"]:
		if e.has_meta(m):
			e.remove_meta(m)
	e.rig.param("dissolve", 0.0)
	e.rig.param("flash", Color(1, 1, 1, 0))
	e.rig.param("smear", Vector3.ZERO)
	e.rig.position = Vector3.ZERO
	e.rig.rotation.y = e.yaw
	e.rig._model.scale = Vector3.ONE
	e.rig.squash = 0.0
	e.rig._lp = Vector3.INF
	e.rig._sm = Vector3.ZERO
	e.rig._vel = Vector3.ZERO
	e.rig._acc = 0.0
	e.rig.skip = 1
	e.rig.v5_pose_clock = float(e.get_instance_id() % 17) / 17.0 / 30.0
	e.v5_separation = Vector3.ZERO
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
	_lod_v14()
	var a: Enemy = riserva["skeleton|"][0]
	a.global_position = player.global_position + Vector3(0, 0, -2)
	a.show()
	for i in 6:
		await get_tree().process_frame
	a.hide()
	await VFX.preload_orda_effects(player.center())
	for i in 12:
		var t := Projectile.new()
		add_child(t)
		Projectile.pool.append(t)
		t.set_physics_process(false)
		t._go(player, player.center(), Vector3.FORWARD, {"kind": ["blade", "arrow", "void"][i % 3]})
		await get_tree().process_frame
		t.off()
		t.set_physics_process(true)
	for tr in player.trails:
		tr.im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for j in 4:
			tr.im.surface_set_uv(Vector2(float(j % 2), float(j / 2)))
			tr.im.surface_add_vertex(player.center() + Vector3(float(j % 2) * 0.1, float(j / 2) * 0.1, 0.0))
		tr.im.surface_end()
	await get_tree().process_frame
	for tr in player.trails:
		tr.im.clear_surfaces()
	VFX.clear()

## Modelli compatti della V14, per scheletri, segugi, corrotti e cavalieri, solo su telefono: il protagonista resta quello di prima.
func _lod_v14() -> void:
	if not Settings.mobile or DisplayServer.get_name() == "headless":
		return
	for k in ["skeleton"] + _ospiti():
		_lod_di(k)
func _lod_di(chi: String) -> void:
	var fatte := {}
	var scena := (load("res://assets/chars/%s.glb" % chi) as PackedScene).instantiate()
	for m in scena.find_children("*", "MeshInstance3D", true, false):
		if m.mesh is ArrayMesh:
			var c := _compatta(m.mesh, 3)
			if c:
				fatte[str(m.name)] = c
	scena.free()
	for k in riserva:
		if k.begins_with(chi + "|"):
			for e in riserva[k]:
				for m in e.rig.meshes:
					if fatte.has(str(m.name)) and _triangoli(fatte[str(m.name)]) < _triangoli(m.mesh):
						m.mesh = fatte[str(m.name)]

func _triangoli(m: Mesh) -> int:
	var n := 0
	for i in m.get_surface_count():
		n += maxi(m.surface_get_array_index_len(i), 0) if m is ArrayMesh else 1 << 30
	return n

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

# ---------------------------------------------------------------- avvio
func begin_trial() -> void:
	segni = Segni.new()
	segni.run = self
	Game.hud.root.add_child(segni)
	VFX.time_reset()
	if OS.has_feature("android"):
		Settings.v10_surface_hint(float(Settings.v.fps))
	_porte()
	player.control = true
	pronto = true
	storia.append("%d stanze attorno alla forgia" % (layout.rooms.size() - 2))
	print("VIVO pronto seme ", cfg.seed, " stanze ", layout.rooms.size() - 2, " tentativi ", layout.tries)
	if not Game.has_meta("vivo_intro"):
		Game.set_meta("vivo_intro", true)
		Game.open("scelta", {"titolo": "Il dungeon è vivo", "sotto": "Trova i tre sigilli, decidi quale Re affrontare, poi sconfiggilo.", "carte": [
			{"t": "Crea la tua tecnica", "r": "Parti con una sola forma. Nelle stanze trovi un'essenza e poi un comportamento: insieme diventano una super skill.", "i": "s_hammer", "c": "ffb050"},
			{"t": "Occhio al Custode", "r": "Ogni tua mossa alza l'allerta: più sale, più il dungeon è pericoloso. Attento alle trappole a terra.", "i": "s_excl", "c": "ff594d"},
			{"t": "Costruisci il Re", "r": "Spezzi un sigillo: il Re perde un potere, ma tu paghi. Lo assorbi: rubi il potere, ma lui cambia forma.", "i": "s_eye", "c": "b48cff"}], "bottone": "Scendi", "cb": func(_i): _scegli_disciplina()})
	else:
		_scegli_disciplina()

func _scegli_disciplina() -> void:
	var ids := Discipline.STILI.keys()
	var carte := []
	for id in ids:
		var st: Dictionary = Discipline.STILI[id]
		carte.append({"t": st.n, "r": st.r, "i": st.i, "c": st.c, "b": "Impugna"})
	Game.open("scelta", {"titolo": "Scegli la tua disciplina", "sotto": "Un solo guerriero, tre stili. L’arma resta con te fino al Re.", "carte": carte, "cb": func(i):
		disciplina = ids[i]
		(player as Viandante).scegli(disciplina)
		storia.append(Discipline.STILI[disciplina].n)
		_primo()})

## Si parte con attacco, schivata e una sola forma
func _primo() -> void:
	var p := _mischia(Tecniche.FORME.keys()).slice(0, 3)
	pesca(p.map(func(id): return {"tipo": "f", "i": 0, "id": id}), "Scegli la tua tecnica", "Attacco e schivata li hai già. Questa è la tua unica abilità: la farai crescere tu.", Callable(), false)

## Carte con i pezzi. Alla fine, se la tecnica e' completa, la presenta con il suo nuovo nome.
func pesca(o: Array, titolo: String, sotto: String, dopo: Callable, indietro: bool) -> void:
	Game.open("scelta", {"titolo": titolo, "sotto": sotto, "carte": o.map(forgia.carta), "indietro": indietro, "cb": func(i):
		if forgia.prendi(o[i]):
			_nata(o[i].i)
		elif o[i].tipo in ["f", "e", "c"]:
			avviso("Tecnica: %s" % forgia.nome(o[i].i))
		if dopo.is_valid():
			dopo.call()})
func _nata(i: int) -> void:
	storia.append("Creata: %s" % forgia.nome(i))
	Audio.play("ult", player.global_position, 1.2)
	VFX.fx("frenzy", player.global_position)
	VFX.ring(player.global_position, 6, forgia.colore(i), 0.8)
	var t: Dictionary = forgia.T[i]
	var F: Dictionary = forgia.forma(t.f)
	coda.append(func(): Game.open("scelta", {"titolo": forgia.nome(i), "sotto": "La tecnica è completa: ora ha una firma elementale, oltre al comportamento scelto.", "carte": [
		{"t": F.n, "r": F.d, "i": F.i, "c": F.c},
		{"t": forgia.ESSENZE[t.e].n, "r": _alto(forgia.ESSENZE[t.e].d) + ".", "i": forgia.ESSENZE[t.e].i, "c": forgia.ESSENZE[t.e].c},
		{"t": forgia.COMP[t.c].n, "r": _alto(forgia.COMP[t.c].d) + ".", "i": forgia.COMP[t.c].i, "c": forgia.COMP[t.c].c}], "bottone": "Provala", "cb": func(_i): pass}))
func _alto(x: String) -> String:
	return x.substr(0, 1).to_upper() + x.substr(1)
func ricarica() -> float:
	return {"spezza": 1.12, "assorbi": 0.8}.get(sigilli.get("corona", ""), 1.0)

# ---------------------------------------------------------------- allerta del Custode
func livello_allerta() -> int:
	return int(allerta >= 30) + int(allerta >= 60) + int(allerta >= 90)
func allarma(n: float) -> void:
	var era := livello_allerta()
	allerta = clampf(allerta + n, 0, 100)
	stat["allerta"] = maxf(allerta, float(stat.get("allerta", 0)))
	var ora := livello_allerta()
	if ora > era:
		avviso("%s: %s" % [ALLERTA[ora - 1][1], ALLERTA[ora - 1][2]])
		storia.append(ALLERTA[ora - 1][1])
		Audio.creature("bone", "roar", player.global_position)
		VFX.shake(0.7)
	elif ora < era:
		avviso("Il Custode si calma: l'allerta scende")
	for q in vene:  # le vene dell'abisso diventano rosse
		q[0].set_shader_parameter(q[1], Color(q[2]).lerp(Color(0.95, 0.06, 0.04), allerta / 100.0))
func blessing(b: String, p: Vector3) -> void:
	super("fury" if b == "vigor" else b, p)
	allarma(-25)

func _mischia(a: Array) -> Array:
	for i in range(a.size() - 1, 0, -1):
		var j := rng_v.randi() % (i + 1)
		var x = a[i]
		a[i] = a[j]
		a[j] = x
	return a

func apri_forgia() -> void:
	Game.open("forgia", {"run": self})

# ---------------------------------------------------------------- stanze
func tipo(r: int) -> String:
	return layout.rooms[r].tipo
func combattimento(r: int) -> bool:
	return tipo(r) in ["normale", "dura", "elite"]
func rotti() -> int:
	return sigilli.size()
func vivi(r: int) -> int:
	var n := 0
	for e in enemies:
		if not e.dead and e.room == r:
			n += 1
	return n

func _enter(r: int) -> void:
	if r < 0 or r >= 1000 or not pronto:
		return
	room = r
	var s: Dictionary = state[r]
	if not s.seen:
		s.seen = true
		stat["stanze"] = int(stat.get("stanze", 0)) + 1
	room_changed.emit(layout.rooms[r])
	if s.cleared:
		return
	match tipo(r):
		"normale", "dura":
			_sveglia(r)
		"elite":
			_chiudi(r)
		"trono":
			if not s.spawned:
				s.spawned = true
				_boss_intro(layout.rooms[r])

## Nelle stanze élite e dei sigilli le grate si chiudono; nelle altre si puo' anche passare oltre.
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
	if livello_allerta() >= 2 and not s.get("caccia", false):
		s.caccia = true
		s.da.push_front({"k": "skeleton", "e": "swift"})
		s.quanti += 1
	_manda(r, {"normale": 12, "dura": 9, "elite": 10, "sigillo": 7}[tipo(r)])

func _manda(r: int, n: int) -> void:
	var s: Dictionary = state[r]
	for i in mini(n, s.da.size()):
		queue.append({"k": s.da[0].k, "e": s.da[0].e, "r": r})
		s.da.pop_front()

func _spawn_now(q: Dictionary) -> void:
	var r: Dictionary = layout.rooms[q.r]
	var p := layout.rand_spot(r)
	var c := Vector2i(int(r.c.x), int(r.c.z))
	for t in 14:
		if p.distance_to(player.global_position) >= 6 and layout.nav.get_id_path(Vector2i(int(p.x), int(p.z)), c).size() and enemies.all(func(e): return e.global_position.distance_squared_to(p) > 1.4):
			break
		p = layout.rand_spot(r)
	var e := spawn(q.k, p, q.e, lotta == q.r or room == q.r)
	if e == null:
		state[q.r].da.append({"k": q.k, "e": q.e})
		return
	e.room = q.r

## Le stanze lontane tornano a dormire: restano svegli solo i nemici che contano.
func _dormi(r: int) -> void:
	var s: Dictionary = state[r]
	s.sveglia = false
	for q in queue.duplicate():
		if q.r == r:
			queue.erase(q)
			s.da.append({"k": q.k, "e": q.e})
	for e in enemies.duplicate():
		if e.room == r and not e.dead and not e.is_boss:
			s.da.append({"k": e.id, "e": e.elite})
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
				_manda(r, 7)
			elif d > 14 and lotta != r and enemies.all(func(e): return e.room != r or e.flat_to(p).length() > 14):
				_dormi(r)
			elif n == 0 and s.da.is_empty():
				_libera(r)
		elif lotta < 0 and tipo(r) in ["normale", "dura"] and d < 7 and enemies.size() < 14 and _collegata(r):
			_sveglia(r)

## Gli ultimi nemici vengono a cercarti: nessuna caccia all'ultimo nascosto. Chi resta lontano troppo a lungo riappare vicino.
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
		elif stat.t - float(e.get_meta("lontano")) > 9:
			e.set_meta("lontano", stat.t)
			e.interrupt()
			e.global_position = layout.free_spot(player.global_position + Vector3(4, 0, 0).rotated(Vector3.UP, randf() * TAU), player.global_position)
			e.reset_physics_interpolation()
			e.rise()

## Vicina e raggiungibile senza passare da un'altra stanza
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
	if lotta == r:
		lotta = -1
		seal = -1
		Audio.combat(false)
	_porte()
	Audio.play("clear", player.global_position)
	if s.premio == "":
		return
	stat["liberate"] = int(stat.get("liberate", 0)) + 1
	if tipo(r) != "sigillo":
		allarma(5 if tipo(r) == "normale" else 8)
	if tipo(r) == "sigillo":
		avviso("Il sigillo è esposto: decidi il suo destino")
		await _wait(0.9)
		if is_inside_tree() and not over and not player.dead:
			decidi(r)
		return
	var c: Vector3 = layout.rooms[r].c
	var p := layout.free_spot(c, c)
	for i in 12:
		if player.flat_to(p).length() > 2.6:
			break
		p = layout.free_spot(c + Vector3(3.4, 0, 0).rotated(Vector3.UP, i * 0.8), c)
	var a: Usable = Altare.crea(p, r, false)
	add_child(a)
	usables.append(a)
	layout.occupy(a.position, 0.8, 0.8, 3)
	VFX.ring(p, 3, Color(1, 0.75, 0.35), 0.6)
	VFX.burst("magic", p + Vector3.UP, Vector3.UP, Color(1, 0.75, 0.35), 1.4)
	if tipo(r) != "normale":
		Drop.spawn({"pot": "hp"}, p)
	avviso("Stanza libera: l'altare ha un pezzo per te")

func premio(a: Usable) -> void:
	var s: Dictionary = state[a.room]
	var o: Array = s.get("offerta", [])
	var m: Array = forgia.manca()
	if o.is_empty() or s.get("per") != m:  # se rimandi, ritrovi le stesse carte
		o = forgia.offerta(rng_v)
		s.offerta = o
		s.per = m
	pesca(o, _titolo(o), "Poi ne prenderai un altro." if s.pezzi > 1 else "Gli altri restano nel dungeon.", func():
		s.pezzi -= 1
		s.offerta = []
		if s.pezzi <= 0:
			a.spegni(), true)
func _titolo(o: Array) -> String:
	match o[0].tipo:
		"f":
			return "Scegli la tua seconda tecnica"
		"e":
			return "Scegli un'essenza per %s" % forgia.forma(forgia.T[o[0].i].f).n
		"c":
			return "Scegli un comportamento per %s" % forgia.forma(forgia.T[o[0].i].f).n
	return "Scegli un potenziamento"

# ---------------------------------------------------------------- sigilli: la build e il boss si decidono insieme
func decidi(r: int) -> void:
	var id: String = layout.rooms[r].sigillo
	var S: Dictionary = SIGILLI[id]
	var si := Color("7fe08a")
	var no := Color("ff8a80")
	var ultimo: bool = sigilli.values().count("spezza") == 2
	var a := {"t": "SPEZZA", "righe": [[S.perde, si], ["Tutti i suoi colpi fanno il 10% di danni in meno.", si], [S.prezzo, no], ["Una stanza che non hai ancora visto crolla. L'energia passa a un altro sigillo.", no]], "i": "s_x", "c": "62c8ff", "b": "Spezza"}
	if ultimo:
		a = {"t": "LASCIA", "righe": [["Ha l'energia degli altri due: non si può spezzare.", UI.TXT], ["Tu non perdi niente.", si], ["Il Re tiene questo potere: diventa %s." % Re.FORME[id].n, no]], "i": "s_lock", "c": "d8d0e8", "b": "Lascia"}
	Game.open("scelta", {"titolo": S.n, "sotto": "Non si può annullare. Verde: ti aiuta. Rosso: ti costa.", "largo": 560, "carte": [a,
		{"t": "ASSORBI", "righe": [[S.tuo, si], ["Rubi un pezzo per le tue tecniche.", si], [S.suo, no], ["Allerta +30, e il Re guadagna il 10% di vita.", no]], "i": S.i, "c": "ff5566", "b": "Assorbi"}], "cb": func(i): sigillo(id, "assorbi" if i else ("lascia" if ultimo else "spezza"))})

func sigillo(id: String, scelta: String) -> void:
	sigilli[id] = scelta
	storia.append({"spezza": "Spezzato: ", "assorbi": "Assorbito: ", "lascia": "Lasciato: "}[scelta] + SIGILLI[id].b)
	_poteri()
	if scelta == "assorbi":
		VFX.fx("frenzy", player.global_position)
		coda.append(func():
			var o: Array = forgia.offerta(rng_v)
			pesca(o, "Potere rubato: " + SIGILLI[id].b, _titolo(o) + ".", Callable(), false))
	VFX.ring(player.global_position, 9, Color("ff5566") if scelta == "assorbi" else Color("62c8ff"), 0.9)
	VFX.shake(0.6)
	Audio.play("ult", player.global_position, 0.8)
	if scelta != "lascia":
		_muta(scelta)
	allarma({"spezza": 20, "assorbi": 30, "lascia": 10}[scelta])
	if scelta == "spezza":
		_trasferisci()
	if rotti() == 2:
		coda.append(func():
			if forgia.T.size() < 2:
				var o: Array = _mischia(Tecniche.FORME.keys().filter(func(f): return f != forgia.T[0].f)).slice(0, 3).map(func(f): return {"tipo": "f", "i": 1, "id": f})
				pesca(o, "La tua seconda tecnica", "Due sigilli decisi. Due essenze diverse sullo stesso nemico provocano una reazione.", Callable(), false))
	if rotti() == 3:
		avviso("I tre sigilli sono decisi: il Trono è aperto")
	_porte()

## L'energia di un sigillo spezzato rafforza le guardie di uno ancora intatto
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
	avviso("L'energia passa al %s: più guardie" % SIGILLI[q.sigillo].n)

## La forma di Vhorgast: l'ultimo potere assorbito, altrimenti quello che gli hai lasciato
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
## Scheda prima del duello: che cosa gli hai tolto e che cosa ha
func scheda() -> Array:
	var f := forma_re()
	var F: Dictionary = Re.FORME[f]
	var righe := []
	for id in SIGILLI:
		var k: String = sigilli.get(id, "lascia")
		righe.append([{"lama": "Attacchi ad area e veleno", "ossa": "Evocazione dei morti", "corona": "Armatura"}[id] + {"spezza": ":  tolti" if id == "lama" else ":  tolta", "assorbi": ":  POTENZIATI" if id == "lama" else ":  POTENZIATA", "lascia": ":  attivi" if id == "lama" else ":  attiva"}[k], {"spezza": Color("7fe08a"), "assorbi": Color("ff8a80"), "lascia": Color("ffd36a")}[k]])
	var g := ignorate() + (2 if livello_allerta() >= 3 else 0)
	righe.append(["Guardie: %d" % mini(g * 2, 5) if g else "Nessuna guardia", UI.TXT])
	var o := [{"t": "Vhorgast " + F.n, "r": F.d, "i": SIGILLI[f].i, "c": F.c}, {"t": "I suoi poteri", "righe": righe, "i": "s_skull", "c": "50b0ff"}]
	var mie := []
	for i in forgia.T.size():
		mie.append([forgia.nome(i), forgia.colore(i).lightened(0.3)])
	o.append({"t": "Le tue tecniche", "righe": mie, "i": "s_hammer", "c": "ffb050"})
	return o

## I poteri rubati al Re. Si riapplicano se le statistiche vengono ricalcolate.
func _poteri() -> void:
	if not player or not forgia:
		return
	var b := Profile.stats()
	player.s = b.duplicate(true)
	player.s.hp = b.hp * ({"spezza": 0.95, "assorbi": 1.1}.get(sigilli.get("ossa", ""), 1.0) + tempra)
	player.s.dmg = b.dmg - (0.06 if sigilli.get("lama") == "spezza" else 0.0)
	var k := player.hp / maxf(player.max_hp, 1)
	player.max_hp = player.s.hp
	player.hp = player.max_hp * k

## Il dungeon risponde. Spezzare lo fa crollare (meno premi), assorbire lo rende piu' feroce.
func _muta(scelta: String) -> void:
	eco_muta = stat.t
	var mosse := false
	for c in range(layout.tronchi, layout.cors.size()):
		if state[layout.cors[c].a].crollata or state[layout.cors[c].b].crollata:
			continue
		sbarrati[c] = not sbarrati[c]
		mutazioni[layout.cors[c].a] = "passaggio"
		mutazioni[layout.cors[c].b] = "passaggio"
		mosse = true
	if mosse:
		avviso("Le mura si spostano: alcune scorciatoie si aprono, altre si chiudono")
	var ignote: Array = state.keys().filter(func(r): return combattimento(r) and not state[r].seen and not state[r].cleared and r != room)
	_mischia(ignote)
	if scelta == "spezza":
		for r in ignote:
			if layout.foglia(r):
				_dormi(r)
				state[r].crollata = true
				mutazioni[r] = "crollo"
				state[r].cleared = true
				for c in layout.rooms[r].doors:
					sbarrati[c] = true
				storia.append("%s è stata inghiottita" % layout.rooms[r].nome)
				avviso("%s crolla: il suo premio è perduto" % layout.rooms[r].nome)
				return
		avviso("Il dungeon trema, ma nessuna stanza crolla")
		return
	ignote = ignote.filter(func(r): return not state[r].doppio)
	if ignote.size():
		var r: int = ignote[0]
		var s: Dictionary = state[r]
		_dormi(r)
		if tipo(r) == "normale":
			layout.rooms[r].tipo = "dura"
			_componi(r, "dura")
		else:
			s.da.append({"k": "skeleton", "e": "swift"})
			s.quanti = int(s.quanti) + 1
		s.doppio = true
		mutazioni[r] = "corruzione"
		s.pezzi += 1
		storia.append("%s si è indurita" % layout.rooms[r].nome)
		avviso("%s si indurisce: più pericolo, un pezzo in più" % layout.rooms[r].nome)
		return
	var libere: Array = state.keys().filter(func(r): return tipo(r) in ["normale", "dura"] and state[r].cleared and not state[r].crollata and r != room and not state[r].get("risorta", false))
	if libere.size():
		var r: int = _mischia(libere)[0]
		var s: Dictionary = state[r]
		s.risorta = true
		mutazioni[r] = "risveglio"
		s.cleared = false
		s.sveglia = false
		for i in 6:
			s.da.append({"k": "spider" if i % 3 == 2 else "skeleton", "e": ""})
		s.quanti = 6
		s.premio = ""
		storia.append("%s si è risvegliata" % layout.rooms[r].nome)
		avviso("I morti si rialzano: %s" % layout.rooms[r].nome)

## Stanze di combattimento lasciate vive: i loro morti difenderanno il Re
func ignorate() -> int:
	var n := morti_re
	for r in state:
		if combattimento(r) and not state[r].cleared:
			n += 1
	return n

func _porte() -> void:
	for k: Vector2i in porte:
		var t := tipo(k.y)
		var giu: bool = lotta == k.y or sbarrati.get(k.x, false)
		if t == "trono":
			giu = rotti() < 3 or seal == k.y
		if porte[k].shut != giu:
			porte[k].set_shut(giu)

# ---------------------------------------------------------------- il Re
func _boss_intro(R: Dictionary) -> void:
	for r in state:
		_dormi(r)
	player.control = false
	player.act = {}
	avvisi.clear()
	var letta := [false]
	Game.open("scelta", {"titolo": "Il Re che hai creato", "sotto": Re.FORME[forma_re()].d, "carte": scheda(), "bottone": "Combatti", "cb": func(_i): letta[0] = true})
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
	Audio.boss(true)
	_in = layout.free_spot(from + dr * 3.0, from)
	var tw := create_tween()
	tw.tween_property(player, "global_position", _in, 0.5)
	player.rig.set_loco(Vector2(0, 1), 0, 1)
	seal = R.id
	_porte()
	cam.pan(R.c + Vector3(0, 1.0, 0))
	var ow := cam.want
	cam.want = 20.0
	Game.hud.boss_card(boss)
	await _wait(0.9)
	if over or not is_inside_tree():
		return
	boss.intro()
	var t := 0.0
	while t < 2.6 and not Hub.bot.has("skip") and not Input.is_action_just_pressed("dodge") and not Hub.t_held.get("skip", false):
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += get_process_delta_time()
	cam.release()
	cam.want = minf(ow + 2.5, IsoCam.FAR)
	await _wait(0.5)
	if not is_inside_tree():
		return
	player.control = true
	stat["duello"] = stat.t
	boss.engage()
	Game.hud.boss_bar(boss)
	if boss.guardie:
		avviso("I morti del dungeon difendono il Re")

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
	slowmo(1.6, 0.3)
	VFX.shake(1.0)
	player.inv = 9
	Game.hud.boss_bar(null)
	await _wait(2.6)
	if is_inside_tree() and not over:
		_finish(true)

func _finish(win: bool) -> void:
	over = true
	if stat.has("duello"):
		stat["duello"] = stat.t - float(stat.duello)
	player.control = false
	Hub.clear()
	VFX.time_reset()
	print("VIVO fine ", "vittoria" if win else "sconfitta", " t ", roundi(stat.t), " stanze ", stat.get("stanze", 0), " liberate ", stat.get("liberate", 0), " uccisi ", stat.kills, " sigilli ", sigilli, " tecniche ", range(forgia.T.size()).map(func(i): return "%s[%s] x%d" % [forgia.nome(i), forgia.T[i].f, forgia.T[i].usi]), " reazioni ", forgia.reazioni, " allerta ", roundi(allerta), " forma ", forma_re())
	Game.open("esito", {"win": win, "run": self})

func _on_kill(e: Enemy) -> void:
	enemies.erase(e)
	if player.target == e:
		player.target = null
	if over:
		return
	forgia.morto(e)
	stat.kills += 1
	if e.elite != "":
		stat.elites += 1
	if not boss and randf() < (1.0 if e.elite != "" else 0.08):
		Drop.spawn({"orb": 1}, e.global_position)
	elif boss and randf() < 0.3:
		Drop.spawn({"orb": 1}, e.global_position)

func open_chest(u: Usable) -> void:
	Drop.spawn({"pot": "hp"}, u.global_position + Vector3(0.5, 0, 0.5))
	for i in 2:
		Drop.spawn({"orb": 1}, u.global_position + Vector3(0.5, 0, 0.5))
	u.set_meta("opened", true)
func drop_gold(_p: Vector3, _k: int) -> void:
	pass
func drop_loot(_p: Vector3, _l: float, _m: int, _n: int) -> void:
	pass
func checkpoint() -> void:
	pass

# ---------------------------------------------------------------- leggibilita' (da Orda)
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
		player.skills.wave(player.aim, 0.9, {"d": 1, "via": ["forgia"]})

## Colpire con i pugnali accorcia l'attesa delle tecniche
func contact(e: Enemy, src: String, back: bool) -> void:
	if not src in ["atk", "dash_atk"]:
		return
	for i in forgia.T.size():
		if player.cds.has("tec%d" % i):
			player.cds["tec%d" % i] -= 0.12
	if stat.t - float(get_meta("premio_t", -5.0)) < 0.4:
		return
	var carica: bool = e.state == Enemy.S.ATTACK and e.atk.has("hit") and e.atk.t < e.atk.hit
	if (back and stat.t - float(e.get_meta("back_at", -5.0)) >= 3) or (carica and not e.is_boss):
		e.set_meta("back_at", stat.t)
		set_meta("premio_t", stat.t)
		player.frenzy("precision", 6.25)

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
	print("VIVO ", roundi(stat.t), "s ", s)

func _process(dt: float) -> void:
	super(dt)
	if not pronto:
		return
	if coda.size() and Game.stack.is_empty() and not over and not player.dead:
		(coda.pop_front() as Callable).call()
	for a in avvisi.duplicate():
		a.t += dt
		if a.t > 5.0:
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
