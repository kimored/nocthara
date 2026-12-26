extends Node
## Regia principale di NOCTHARA — Living Action RPG: Rifugio 3D, spedizioni Dungeon Vivente,
## modalità Armeria separata, pila schermate, salvataggio e pulizia risorse.
const Armi := preload("res://scripts/actors/armi.gd")
const Tecniche := preload("res://scripts/actors/living_skills.gd")

var run: Run
var hud: Hud
var menu_: Node3D
var stack: Array[Screen] = []
var ui_layer: CanvasLayer
var over: CanvasLayer
var fade: ColorRect
var notes: VBoxContainer
var loading: Control
var busy := false

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Tecniche.registra()
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	over = CanvasLayer.new()
	over.layer = 20
	add_child(over)
	fade = ColorRect.new()
	fade.color = Color(0.008, 0.005, 0.014)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.add_child(fade)
	notes = UI.vbox([], 8)
	notes.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	notes.position.y = 90
	notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(notes)
	Profile.toast.connect(note)
	if "--test-suite" in OS.get_cmdline_user_args():
		add_child.call_deferred(load("res://tests/test_suite.gd").new())
		return
	_boot.call_deferred()

func _exit_tree() -> void:
	Armi.clear_cache()
	Mats.clear_cache()
	VFX.clear_cache()
	LivingDB.clear_cache()
	UI.clear_cache()
	Projectile.clear_cache()
	Drop.clear_cache()
	Shade.pool.clear()

func _boot() -> void:
	var l := UI.label("NOCTHARA", 110, UI.GOLD, true)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	l.position -= Vector2(l.get_minimum_size().x * 0.5, 80)
	l.modulate.a = 0
	over.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.4)
	await get_tree().process_frame
	await get_tree().process_frame
	await _load_menu()
	if tw.is_running():
		await tw.finished
	var o := create_tween()
	o.tween_property(l, "modulate:a", 0.0, 0.3)
	await o.finished
	l.queue_free()
	await _fade(0.0)
	if Profile.recovered:
		note(DB.u("save_recovered"), UI.GOLD)

func _fade(a: float, t := 0.30) -> void:
	fade.mouse_filter = Control.MOUSE_FILTER_STOP if a > 0 else Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(fade, "color:a", a, t)
	await tw.finished

func _notification(w: int) -> void:
	if is_inside_tree() and get_tree().paused and stack.is_empty():
		return
	if busy or not w in [NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_APPLICATION_RESUMED]:
		return
	if stack.is_empty():
		if run and not run.over:
			open("pause")
	elif w == NOTIFICATION_APPLICATION_RESUMED:
		return
	elif stack.size() == 1 and stack[0].name == "menu":
		get_tree().quit()
	elif stack[-1].can_back:
		stack[-1].close()

func open(n: String, a := {}) -> Screen:
	var s: Screen = load("res://scripts/ui/screens/%s.gd" % n).new()
	s.args = a
	s.name = n
	if stack.size() and not s.modal:
		stack[-1].visible = false
	stack.append(s)
	ui_layer.add_child(s)
	_state()
	if n != "confirm" and n != "menu":
		Audio.ui("open", -6)
	return s

func back() -> void:
	if stack.is_empty() or (stack.size() == 1 and stack[0].name == "menu"):
		return
	var s: Screen = stack.pop_back()
	s.queue_free()
	if stack.size():
		stack[-1].visible = true
		stack[-1].dirty = not stack[-1].modal
		stack[-1].focus_first.call_deferred()
	_state()
	if run == null:
		Profile.save_game()

func close_all() -> void:
	for s in stack:
		s.queue_free()
	stack.clear()
	_state()

func is_top(s: Screen) -> bool:
	return stack.size() > 0 and stack[-1] == s

func _state() -> void:
	var o := stack.size() > 0
	Hub.enabled = not o
	if o:
		Hub.clear()
	get_tree().paused = o and run != null
	if Hub.dev != "pad":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func note(s: String, c := UI.TXT) -> void:
	var l := UI.label(s, 22, c, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var p := UI.panel(l, "tip", 14)
	notes.add_child(p)
	notes.position.x = fade.size.x * 0.5 - 220
	p.custom_minimum_size.x = 440
	if notes.get_child_count() > 3:
		notes.get_child(0).free()
	var tw := p.create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.35)
	tw.tween_callback(p.queue_free)

func _load_menu() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if run and is_instance_valid(run):
		run.queue_free()
	if hud and is_instance_valid(hud):
		hud.queue_free()
	run = null
	hud = null
	close_all()
	await get_tree().process_frame
	menu_ = load("res://scripts/ui/menu_scene.gd").new()
	get_tree().root.add_child(menu_)
	open("menu")
	Audio.menu()
	await get_tree().process_frame

func to_menu() -> void:
	if busy:
		return
	busy = true
	checkpoint()
	await _fade(1.0)
	await _load_menu()
	await _fade(0.0)
	busy = false

func start_living(cfg: Dictionary) -> void:
	var c := {"dungeon": "cata", "diff": 0, "mods": ["thirst"], "seed": randi() % 1000000}
	c.merge(cfg, true)
	await _launch_run(LivingRun.new(), c, "Catacombe Dimenticate", "Generazione del Dungeon Vivente...")

func resume_living() -> void:
	var saved: Dictionary = Profile.d.get("living_run", {})
	if not RunState.is_valid_save(saved):
		return
	var c := {
		"dungeon": "cata",
		"diff": 0,
		"mods": ["thirst"],
		"seed": int(saved.seed),
		"discipline": str(saved.discipline),
		"mago_elem": int(saved.get("mago_elem", 0)),
		"resume_state": saved,
	}
	await _launch_run(LivingRun.new(), c, "Ripresa Spedizione", "Ripristino delle Catacombe Dimenticate...")

func start_armory(discipline := "pugnali") -> void:
	var c := {"dungeon": "cata", "diff": 0, "mods": [], "seed": 741, "discipline": discipline}
	await _launch_run(ArmoryRun.new(), c, "Armeria dell'Ordine", "Allenamento libero · 5 Discipline · 61 Abilità")

func _launch_run(new_run: Run, cfg: Dictionary, title_s: String, sub_s: String) -> void:
	if busy:
		return
	busy = true
	await _fade(1.0, 0.25)
	_loading_ui(title_s, sub_s)
	Hub.clear()
	close_all()
	if menu_ and is_instance_valid(menu_):
		menu_.queue_free()
	if run and is_instance_valid(run):
		run.queue_free()
	if hud and is_instance_valid(hud):
		hud.queue_free()
	hud = null
	await get_tree().process_frame
	await get_tree().process_frame
	run = new_run
	run.setup(cfg)
	for p in run.assets():
		ResourceLoader.load_threaded_request(p)
	for p in run.assets():
		while ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		await get_tree().process_frame
	get_tree().root.add_child(run)
	run.build()
	hud = Hud.new(run)
	run.ui = hud
	get_tree().root.add_child(hud)
	await run.call("prepare_pool")
	run.warm()
	await run.call("prepare_render_warmup")
	Audio.dungeon(run.theme)
	for i in 4:
		await get_tree().process_frame
	if loading:
		loading.queue_free()
	loading = null
	await _fade(0.0)
	run.unwarm()
	busy = false
	run.call("begin_trial")

func _loading_ui(title_s: String, sub_s: String) -> void:
	loading = Control.new()
	loading.theme = UI.theme()
	loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.add_child(loading)
	var v := UI.vbox([
		UI.label("NOCTHARA", 62, UI.GOLD, true),
		UI.label(title_s, 30, UI.TXT, true),
		UI.sep(),
		UI.label(sub_s, 21, UI.DIM, false, true),
	], 16)
	for l in v.get_children():
		if l is Label:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.offset_left = 240
	v.offset_right = -240
	loading.add_child(v)

func abandon() -> void:
	Profile.d["living_run"] = {}
	Profile.save_game()
	to_menu()

func quit() -> void:
	checkpoint()
	Profile.save_game()
	get_tree().quit()

func checkpoint() -> void:
	if run and is_instance_valid(run) and run.player and run.has_method("checkpoint"):
		run.checkpoint()
