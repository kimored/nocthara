extends Node
## Suono: effetti posizionali in pool, interfaccia, passi, musica a livelli con dissolvenze.
const VARS := {}
var _sfx: Array[AudioStreamPlayer3D] = []
var _ui: Array[AudioStreamPlayer] = []
var _i := 0
var _j := 0
var _c := {}
var _last := {}
var _mus := {}  ## nome -> AudioStreamPlayer
var _want := {}  ## nome -> volume lineare desiderato
var _boss := false
var _heat := 0.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for b in ["Music", "SFX", "UI"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	var rv := AudioEffectReverb.new()
	rv.room_size = .55
	rv.damping = .6
	rv.wet = .16
	rv.dry = .95
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), rv)
	for i in 28:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = 14
		p.max_distance = 40
		p.attenuation_filter_cutoff_hz = 9000
		add_child(p)
		_sfx.append(p)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "UI"
		add_child(p)
		_ui.append(p)
	Settings.changed.connect(_vol)
	_vol()

func _vol() -> void:
	var v: Dictionary = Settings.v
	for b in [["Master", v.v_master], ["Music", v.v_music], ["SFX", v.v_sfx], ["UI", v.v_ui]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b[0]), linear_to_db(maxf(b[1], .0001)))
	AudioServer.set_bus_mute(0, v.mute)

func _get_stream(n: String) -> AudioStream:
	if not _c.has(n):
		var a := []
		for s in ["", "_1", "_2", "_3"]:
			var p := "res://assets/audio/%s%s.wav" % [n, s]
			if ResourceLoader.exists(p):
				a.append(load(p))
		_c[n] = a
	return (_c[n] as Array).pick_random() if _c[n].size() else null

func play(n: String, pos: Vector3, pitch := 1.0, db := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if now - _last.get(n, -999) < 35:
		return
	_last[n] = now
	var s := _get_stream(n)
	if not s:
		return
	var p := _sfx[_i]
	_i = (_i + 1) % _sfx.size()
	p.stream = s
	p.global_position = pos + Vector3(0, 1, 0)
	p.pitch_scale = maxf(pitch * randf_range(.95, 1.06), .1)
	p.volume_db = db
	p.play()

func ui(n: String, db := 0.0) -> void:
	var s := _get_stream("ui_" + n)
	if not s:
		return
	var p := _ui[_j]
	_j = (_j + 1) % _ui.size()
	p.stream = s
	p.volume_db = db
	p.play()

func step(theme: String, hidden: bool) -> void:
	if Run.cur:
		play("step_" + theme, Run.cur.player.global_position, randf_range(.92, 1.1), -20.0 if hidden else -11.0)

func creature(kind: String, what: String, pos: Vector3) -> void:
	play("%s_%s" % [kind, what], pos, 1.0, -4.0 if what == "attack" else 0.0)

func hit(mat: String, pos: Vector3, crit: bool) -> void:
	_heat = 4.0
	play("hit_" + {"bone": "bone", "stone": "stone", "armor": "metal", "ghost": "ghost"}.get(mat, "flesh"), pos, .92 if crit else 1.0, 2.0 if crit else -1.0)
	if crit:
		play("crit", pos)

# ---------------------------------------------------------------- musica
func music(set_: Dictionary) -> void:  ## {nome: volume}; ciò che manca sfuma
	_want = set_
	for n in set_:
		if not _mus.has(n):
			var s := _get_stream("mus_" + n)
			if not s:
				continue
			var p := AudioStreamPlayer.new()
			p.stream = s
			p.bus = "Music"
			p.volume_db = -60
			add_child(p)
			_mus[n] = p
	for n in set_:
		if _mus.has(n) and not _mus[n].playing:
			_mus[n].play(_sync(n))

func _sync(n: String) -> float:  ## i livelli dello stesso brano partono allineati
	for m in _mus:
		if m != n and m.get_slice("_", 0) == n.get_slice("_", 0) and _mus[m].playing:
			return _mus[m].get_playback_position()
	return 0.0

func menu() -> void:
	_boss = false
	music({"menu": 1.0})
func dungeon(theme: String) -> void:
	_boss = false
	_heat = 0
	music({theme + "_a": 1.0, theme + "_b": 0.0})
func combat(on: bool) -> void:
	_heat = 8.0 if on else 0.0
func boss(on: bool) -> void:
	_boss = on
	if on:
		music({"boss": 1.0})
	elif Run.cur:
		dungeon(Run.cur.theme)

func _process(dt: float) -> void:
	_heat -= dt
	if Run.cur and is_instance_valid(Run.cur) and not _boss:
		var n := 0
		for e in Run.cur.enemies:
			if not e.dead and e.alert > 0 and e.state != Enemy.S.PATROL:
				n += 1
		if n > 0:
			_heat = maxf(_heat, 3.0)
		var k: String = Run.cur.theme + "_b"
		if _want.has(k):
			_want[k] = 1.0 if _heat > 0 else 0.0
	for n in _mus:
		var p: AudioStreamPlayer = _mus[n]
		var cur := db_to_linear(p.volume_db)
		cur = move_toward(cur, _want.get(n, 0.0), dt * (.9 if _want.get(n, 0.0) > cur else .5))
		p.volume_db = linear_to_db(maxf(cur, .0008))
		if cur <= .001 and p.playing and not _want.has(n):
			p.stop()
