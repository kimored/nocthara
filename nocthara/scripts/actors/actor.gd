class_name Actor extends CharacterBody3D

signal died(a: Actor)
signal damaged(a: Actor, n: float)

var hp:= 1.0
var max_hp:= 1.0
var lv:= 1
var radius:= 0.45
var height:= 1.8
var rig: Rig
const Stati = preload("res://scripts/combat/stati.gd")
var st:= {}
var dead:= false
var yaw:= 0.0
var _flash:= 0.0
var knock:= Vector3.ZERO

func center() -> Vector3:
	return global_position + Vector3(0, height * 0.55, 0)
func fwd() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))
func flat_to(p: Vector3) -> Vector3:
	var d:= p - global_position
	d.y = 0
	return d

func _setup_body(layer: int) -> void:
	collision_layer = layer
	collision_mask = 1
	motion_mode = MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	var c:= CollisionShape3D.new()
	var s:= CapsuleShape3D.new()
	s.radius = minf(radius, 0.7)
	s.height = maxf(height, s.radius * 2 + 0.1)
	c.shape = s
	c.position.y = s.height * 0.5
	add_child(c)

func add_status(k: String, t: float, o:= {}) -> void:
	if dead:
		return
	var s: Dictionary = st.get(k, {})
	s.t = maxf(s.get("t", 0.0), t)
	s.merge(o, true)
	s.max = maxf(s.t,t)
	if k == "poison" and not s.has("stacks"):
		s.stacks = 1
	if k in ["poison", "bleed", "burn", "ferita", "braci"] and not s.has("tick"):
		s.tick = 0.5
	st[k] = s

func has_status(k: String) -> bool:
	return st.has(k)

func _tick_status(dt: float) -> void:
	for k in st.keys():
		var s: Dictionary = st[k]
		var tempo := minf(dt, float(s.t))
		s.t -= dt
		if s.has("tick"):
			s.tick -= tempo
			while s.tick <= 0.00001 and not dead and st.has(k):
				s.tick += 0.5
				_dot(k, s)
		if s.t <= 0.00001 and st.has(k):
			st.erase(k)
			_status_end(k)
	var was_flashing:= _flash > 0
	_flash = maxf(_flash - dt * 9.0, 0)
	if rig and was_flashing:
		rig.param("flash", Color(_flash_col, clampf(_flash, 0, 1) * (0.35 if Settings.v.flash else 0.6) * (0.35 if self is Boss else 1.0)))

var _flash_col:= Color.WHITE
var _flash_ms:= 0
func flash(c:= Color.WHITE) -> void:

	var now:= Time.get_ticks_msec()
	if self is Enemy and now - _flash_ms < 160:
		return
	_flash_ms = now
	_flash = clampf(1.15 - Run.cur.enemies.size() * 0.012, 0.35, 1.0) if self is Enemy and Run.cur else 1.0
	_flash_col = c
	if rig and not self is Boss:
		rig.squash = 1.0
func _dot(_k: String, _s: Dictionary) -> void:
	pass
func _status_end(_k: String) -> void:
	pass
func speed_mult() -> float:
	var m:= 1.0
	# I rallentamenti non si sommano. Alla scadenza torna il più forte rimasto.
	var slow := float(st.slow.v) if st.has("slow") else 0.0
	if st.has("rete"):
		slow = maxf(slow,st.rete.v)
	if st.has("gelo"):
		slow = maxf(slow,st.gelo.v)
	m *= 1.0 - clampf(slow,0.0,1.0)
	if self is Player and (self as Player).buffs.has("haste"):
		m *= 1.18
	return m
