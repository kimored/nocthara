class_name ArmoryRun extends Run
## Modalità Armeria di Allenamento separata dal gioco definitivo (accessibile dal Rifugio).
## Qui (e SOLO qui) sono disponibili cambio arma libero, banchi, finali, conteggio mob e azzera cooldown.
const Tecniche := preload("res://scripts/actors/living_skills.gd")
const BANCHI := {
	"pugnali": [["shadowstep", "smoke", "bladedance"], ["veil", "knives", "flashcut"], ["clone", "venom", "chain"], ["mark", "shadowstep", "bladedance"]],
	"katana": [["kat0", "kat1", "kat2"], ["kat4", "kat5", "kat6"], ["kat7", "kat8", "kat9"]],
	"falce": [["fal0", "fal1", "fal2"], ["fal4", "fal5", "fal6"], ["fal7", "fal8", "fal9"]],
	"shuriken": [["shu0", "shu1", "shu2"], ["shu4", "shu5", "shu6"], ["shu7", "shu8", "shu9"]],
	"mago": [["mag0", "mag1", "mag2"], ["mag4", "mag5", "mag6"], ["mag7", "mag8", "mag9"]],
}
const FINALI := {
	"pugnali": ["eclipse", "dominion", "judgement"],
	"katana": ["kat3", "kat10", "kat11"],
	"falce": ["fal3", "fal10", "fal11"],
	"shuriken": ["shu3", "shu10", "shu11"],
	"mago": ["mag3", "mag10", "mag11"],
}
const ARMI_LIST := ["pugnali", "katana", "falce", "shuriken", "mago"]

var vfx_pool: CombatVfxPool
var banco := 0
var finale := 0
var quanti := 12
var barra: VBoxContainer
var testo: Label
var bank_btn: Button
var ult_btn: Button
var mob_btn: Button
var arma_btn := {}

func setup(c: Dictionary) -> void:
	Tecniche.registra()
	super(c)

func build() -> void:
	# Costruisce l'arena con Duellante invece di Player base
	layout = Layout.new()
	layout.generate(int(cfg.seed), 6, 4)
	world = WorldEnv.make(theme)
	add_child(world)
	hz = Hazards.new()
	add_child(hz)
	swarm = Swarm.new()
	add_child(swarm)
	Builder.new().build(self)
	for r in layout.rooms:
		state[r.id] = {"seen": true, "spawned": true, "cleared": true}
	vfx_pool = CombatVfxPool.new()
	add_child(vfx_pool)
	player = Duellante.new()
	player.armory_mode = true
	add_child(player)
	cam = IsoCam.new()
	cam.target = player
	add_child(cam)
	float_ = FloatText.new()
	add_child(float_)
	var arena: Dictionary = layout.rooms[0]
	for q in layout.rooms:
		if q.kind == "boss":
			arena = q
	room = arena.id
	seal = room
	_in = arena.c
	player.global_position = _in
	player.reset_physics_interpolation()
	cam.snap()
	hz.process_mode = Node.PROCESS_MODE_DISABLED
	player.max_hp *= 3.0
	player.hp = player.max_hp
	player.control = true

func prepare_pool() -> void:
	await get_tree().process_frame

func prepare_render_warmup() -> void:
	await VFX.preload_orda_effects(player.center())
	VFX.clear()

func begin_trial() -> void:
	_ui_lab()
	scegli(cfg.get("discipline", "pugnali"))
	VFX.time_reset()
	if OS.has_feature("android"):
		Settings.v10_surface_hint(float(Settings.v.fps))

func _ui_lab() -> void:
	barra = VBoxContainer.new()
	barra.add_theme_constant_override("separation", 4)
	barra.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	barra.offset_left = -430
	barra.offset_right = 430
	barra.offset_top = 16
	Game.hud.root.add_child(barra)
	var row1 := HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	barra.add_child(row1)
	for id in ARMI_LIST:
		var b := UI.button(id.capitalize(), scegli.bind(id), 112, 19)
		row1.add_child(b)
		arma_btn[id] = b
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	barra.add_child(row2)
	bank_btn = UI.button("Banco 1", cambia_banco, 118, 18)
	ult_btn = UI.button("Finale 1", cambia_finale, 110, 18)
	mob_btn = UI.button("Mob 12", cambia_mob, 100, 18)
	row2.add_child(bank_btn)
	row2.add_child(ult_btn)
	row2.add_child(mob_btn)
	row2.add_child(UI.button("Azzera CD", azzera, 110, 18))
	row2.add_child(UI.button("Rifugio", func(): Game.to_menu(), 106, 18))
	testo = UI.label("", 19, UI.TXT, false, true)
	testo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	barra.add_child(testo)

func scegli(id: String) -> void:
	if not id in ARMI_LIST:
		return
	Hub.clear()
	player.procs.later_.clear()
	player.procs.q.clear()
	player.procs.rebuild()
	for shot in Projectile.pool:
		if is_instance_valid(shot) and shot.on:
			shot.off()
	vfx_pool.clear_all()
	VFX.clear()
	player.scegli(id, true)
	banco = 0
	finale = 0
	player.mago_elem = 0
	_applica_load()
	_aggiorna_ui()
	_popola()

func cambia_banco() -> void:
	banco = (banco + 1) % BANCHI[player.stile].size()
	if player.stile == "mago":
		player.mago_elem = banco % 3
	_applica_load()
	_aggiorna_ui()

func cambia_finale() -> void:
	finale = (finale + 1) % FINALI[player.stile].size()
	_applica_load()
	_aggiorna_ui()

func cambia_mob() -> void:
	var choices := [0, 6, 12, 20]
	quanti = choices[(choices.find(quanti) + 1) % choices.size()]
	mob_btn.text = "Mob %d" % quanti
	_popola()

func azzera() -> void:
	player.cd_arma = 0.0
	player.cd_malus = 0.0
	player.finestra_arma = 0.0
	player.cds.clear()
	player.hp = player.max_hp
	player.ult_charge = 100.0
	player.focus = 100.0
	player.fury = 100.0

func _applica_load() -> void:
	Profile.d.load = BANCHI[player.stile][banco].duplicate()
	Profile.d.ult = FINALI[player.stile][finale]
	if Game.hud:
		Game.hud.refresh()

func _aggiorna_ui() -> void:
	for id in arma_btn:
		arma_btn[id].modulate = Color("f0c4ff") if id == player.stile else Color(0.75, 0.72, 0.85)
	bank_btn.text = "Banco %d" % (banco + 1)
	ult_btn.text = "Finale %d" % (finale + 1)
	var names := []
	for sid in Profile.d.load:
		names.append(Tecniche.skill_name(sid))
	testo.text = "%s  ·  %s  |  Ult: %s" % [LivingDB.discipline(player.stile).name, " · ".join(names), Tecniche.skill_name(Profile.d.ult)]

func _popola() -> void:
	for e in enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	var kinds := ["skeleton", "spider", "archer", "knight"]
	for i in quanti:
		var ang := TAU * float(i) / maxf(1.0, float(quanti))
		var pos := _in + Vector3(cos(ang), 0, sin(ang)) * randf_range(4.5, 8.5)
		var e := Enemy.new()
		e.setup(kinds[i % kinds.size()], 2, "")
		e.position = Vector3(pos.x, 0, pos.z)
		add_child(e)
		e.room = room
		enemies.append(e)

func _physics_process(dt: float) -> void:
	super(dt)
	if player and not player.dead and player.hp < player.max_hp * 0.45:
		player.hp = player.max_hp

func contact(_e: Enemy, _src: String, _back: bool) -> void:
	pass

func priority_target(rng_: float) -> Enemy:
	return player.nearest(player.global_position, rng_) if player else null

# Bridge VFX chiamati dalle 61 skill di living_skills.gd e duellante.gd
func scarica(a: Vector3, b: Vector3, col := Color("c454ff"), width := 0.72, dur := 0.16) -> void:
	vfx_pool.scarica(a, b, col, width, dur)
func spada_spettrale(origin: Vector3, dir: Vector3, dist := 7.0, dur := 0.28, scale_v := 1.2) -> void:
	vfx_pool.spada_spettrale(origin, dir, dist, dur, scale_v)
func lancia_shuriken(origin: Vector3, dir: Vector3, dist := 10.0, dur := 0.45, scale_v := 1.0, spin_turns := 4.0) -> void:
	vfx_pool.lancia_shuriken(origin, dir, dist, dur, scale_v, spin_turns)
func fiamma_hades(pos: Vector3, scale_v := 1.0, dur := 0.55) -> void:
	vfx_pool.fiamma_hades(pos, scale_v, dur)
func onda_fuoco_hades(origin: Vector3, dir: Vector3, dist := 10.0, dur := 0.42, scale_v := 0.9) -> void:
	vfx_pool.onda_fuoco_hades(origin, dir, dist, dur, scale_v)
func cristallo_hades(pos: Vector3, scale_v := 1.0, dur := 0.85) -> void:
	vfx_pool.cristallo_hades(pos, scale_v, dur)
func lancia_ghiaccio_hades(origin: Vector3, dir: Vector3, dist := 11.0, dur := 0.36, scale_v := 0.85) -> void:
	vfx_pool.lancia_ghiaccio_hades(origin, dir, dist, dur, scale_v)
