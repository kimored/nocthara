class_name Actor extends CharacterBody3D
## Base di tutti i combattenti: vita, stati alterati, feedback dei colpi.
signal died(a: Actor)
signal damaged(a: Actor, n: float)

var hp := 1.0
var max_hp := 1.0
var lv := 1
var radius := .45
var height := 1.8
var rig: Rig
var st := {}  ## stato -> {t, ...}
var dead := false
var yaw := 0.0
var _flash := 0.0
var knock := Vector3.ZERO

func center() -> Vector3:
	return global_position + Vector3(0, height * .55, 0)
func fwd() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))
func flat_to(p: Vector3) -> Vector3:
	var d := p - global_position
	d.y = 0
	return d

func _setup_body(layer: int) -> void:
	collision_layer = layer
	collision_mask = 1
	motion_mode = MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0  # col valore predefinito (15°) ci si incolla agli spigoli presi quasi di fronte
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = minf(radius, .7)
	s.height = maxf(height, s.radius * 2 + .1)
	c.shape = s
	c.position.y = s.height * .5
	add_child(c)

func add_status(k: String, t: float, o := {}) -> void:
	if dead:
		return
	var s: Dictionary = st.get(k, {})
	s.t = maxf(s.get("t", 0.0), t)
	s.merge(o, true)
	if k in ["poison", "bleed"] and not s.has("tick"):
		s.tick = .5
	st[k] = s

func has_status(k: String) -> bool:
	return st.has(k)

func _tick_status(dt: float) -> void:
	for k in st.keys():
		var s: Dictionary = st[k]
		s.t -= dt
		if s.has("tick"):
			s.tick -= dt
			if s.tick <= 0:
				s.tick += .5
				_dot(k, s)
		if s.t <= 0 and st.has(k):
			st.erase(k)
			_status_end(k)
	_flash = maxf(_flash - dt * 9.0, 0)
	if rig:
		rig.param("flash", Color(_flash_col, clampf(_flash, 0, 1) * (.35 if Settings.v.flash else .6) * (.35 if self is Boss else 1.0)))

var _flash_col := Color.WHITE
var _flash_ms := 0
func flash(c := Color.WHITE) -> void:
	# folla o raffica di colpi: lampo piu' tenue e distanziato, le sagome restano leggibili
	var now := Time.get_ticks_msec()
	if self is Enemy and now - _flash_ms < 160:
		return
	_flash_ms = now
	_flash = clampf(1.15 - Run.cur.enemies.size() * .012, .35, 1.0) if self is Enemy and Run.cur else 1.0
	_flash_col = c
	if rig and not self is Boss:
		rig.squash = 1.0
func _dot(_k: String, _s: Dictionary) -> void:
	pass
func _status_end(_k: String) -> void:
	pass
func speed_mult() -> float:
	var m := 1.0
	if st.has("slow"):
		m *= 1.0 - st.slow.v
	if self is Player and (self as Player).buffs.has("haste"):
		m *= 1.18
	return m
