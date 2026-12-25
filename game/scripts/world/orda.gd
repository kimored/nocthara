class_name Orda extends Node
## Prova di carico sul telefono: 40, 60 e 100 nemici sempre vivi nell'arena del custode, con misura dei fotogrammi.
## Esiste solo nella versione di prova (caratteristica "orda" del preset di esportazione, oppure --orda sul PC).
const TAPPE := [40, 60, 100]
const ATTESA := 4.0  ## secondi scartati dopo aver raggiunto il numero voluto
const DURATA := 25.0
var run: Run
var stanza := -1
var tappa := 0
var t := 0.0
var piena := false
var ris := []
var _ft := PackedFloat32Array()
var _cpu := 0.0
var _gpu := 0.0
var _nem := 0.0
var _last := 0
var _rec := PackedFloat32Array()  ## fotogrammi dell'ultimo mezzo secondo, per il contatore
var _lab: Label
var _sub: Label
var _fps := 0.0

static func attiva() -> bool:
	return OS.has_feature("orda") or "--orda" in OS.get_cmdline_user_args()

## Personaggio di livello 20 già equipaggiato: la prova deve comprendere abilità ed effetti
static func avvia() -> void:
	var d: Dictionary = Profile.d
	d.tut = true
	if int(d.lv) < 20:
		d.lv = 20
		for s in ["weapon", "offhand", "hood", "armor", "gloves", "pants", "boots", "cloak", "amulet", "ring1"]:
			var it := Items.make(20, 3, s)
			it.new = false
			d.equip[s] = it
		for k in ["shadowstep", "knives", "bladedance", "eclipse", "venom", "dominion"]:
			d.tree[k] = 3
		d.load = ["shadowstep", "knives", "eclipse"]
		d.ult = "dominion"
		Profile.touch()
	Game.start({"dungeon": "cata", "diff": 0, "mods": [], "seed": 7, "orda": true})

func _init(r: Run) -> void:
	run = r

func _ready() -> void:
	for r in run.layout.rooms:
		run.state[r.id].spawned = true
		if r.kind == "boss":
			stanza = r.id
	var c: Vector3 = run.layout.rooms[stanza].c
	run.player.global_position = run.layout.free_spot(c, c)
	run.player.reset_physics_interpolation()
	run._in = run.player.global_position
	run.seal = stanza
	for g in run.gates.get(stanza, []):
		g.set_shut(true)
	run.cam.snap()
	run.set_obj("obj_ambush")
	var l := CanvasLayer.new()
	l.layer = 4
	add_child(l)
	var v := VBoxContainer.new()
	v.theme = UI.theme()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	v.offset_top = 10 + TouchPad.safe().y
	l.add_child(v)
	_lab = UI.label("", 40, UI.GOLD, true)
	_sub = UI.label("", 20, UI.TXT)
	for q in [_lab, _sub]:
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		q.add_theme_constant_override("outline_size", 7)
		q.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85))
		v.add_child(q)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

func _notification(w: int) -> void:
	if w == NOTIFICATION_UNPAUSED:
		_last = 0  # la pausa non è un fotogramma lento

func _physics_process(_dt: float) -> void:
	if run.over or Game.busy:
		return
	run.player.hp = run.player.max_hp  # i colpi si vedono e si sentono, ma non si muore
	run.player.energy = run.player.s.energy
	if run.enemies.size() < TAPPE[tappa]:
		var R: Dictionary = run.layout.rooms[stanza]
		var p := run.layout.rand_spot(R)
		for i in 6:
			if p.distance_to(run.player.global_position) < 5:
				p = run.layout.rand_spot(R)
		var e := run.spawn(run._pick(), p, "", true)
		e.alert = 999
	else:
		piena = true

func _process(_dt: float) -> void:
	if run.over or Game.busy:
		_last = 0
		return
	var now := Time.get_ticks_usec()
	if _last == 0:
		_last = now
		return
	var ft := (now - _last) * .000001  # tempo reale: non risente dei rallentamenti del gioco
	_last = now
	_rec.append(ft)
	var s := 0.0
	for x in _rec:
		s += x
	if s >= .5:
		_fps = _rec.size() / s
		_rec.clear()
	if piena:
		t += ft
		if t > ATTESA:
			_ft.append(ft)
			var vp := get_viewport().get_viewport_rid()
			_cpu += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000  # movimento e intelligenza dei nemici
			_gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			_nem += run.enemies.size()
	_lab.text = "%d FPS" % roundi(_fps)
	_sub.text = "Prova %d di %d  ·  %d nemici  ·  %s" % [tappa + 1, TAPPE.size(), run.enemies.size(), "preparazione" if t <= ATTESA else "ancora %d s: muoviti e attacca" % ceili(ATTESA + DURATA - t)]
	if t >= ATTESA + DURATA:
		_chiudi()

func _chiudi() -> void:
	ris.append(misura(TAPPE[tappa], _ft, _cpu, _gpu, _nem))
	print("ORDA ", JSON.stringify(ris[-1]))
	_ft.clear()
	_cpu = 0
	_gpu = 0
	_nem = 0
	t = 0
	piena = false
	tappa += 1
	if tappa < TAPPE.size():
		return
	tappa = TAPPE.size() - 1
	run.over = true
	run.player.control = false
	Hub.clear()
	VFX.time_reset()
	Game.open("orda", {"ris": ris})

## fps = media; low = media dell'1% di fotogrammi più lenti; fluidi = quota di fotogrammi sotto i 34 ms
static func misura(n: int, ft: PackedFloat32Array, cpu: float, gpu: float, nem: float) -> Dictionary:
	var a := ft.duplicate()
	a.sort()
	var tot := 0.0
	var ok := 0
	for x in a:
		tot += x
		ok += int(x < .034)
	var k := maxi(a.size() / 100, 1)
	var w := 0.0
	for i in k:
		w += a[a.size() - 1 - i]
	var z := float(a.size())
	return {"n": n, "vivi": nem / z, "fps": z / tot, "low": k / w, "peggio": a[-1] * 1000, "fluidi": ok / z * 100, "gpu": gpu / z, "cpu": cpu / z}
