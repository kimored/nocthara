class_name IsoCam extends Camera3D
## Telecamera isometrica: segue con anticipo sulla mira, zoom limitato, tremolio disattivabile, panoramiche per i boss.
var target: Node3D
const NEAR := 15.0
const FAR := 29.0
var dist := 21.0
var want := 21.0
var ink: MeshInstance3D
var pos := Vector3.ZERO
var focus = null
var focus_w := 0.0
var pitch := deg_to_rad(50)
var look := Vector3.ZERO
var t := 0.0
func _ready() -> void:
	fov = 28
	near = 2.0
	far = 90
	current = true
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	want = 20.0 if Settings.mobile else 21.0
	dist = want
	if not Settings.mobile and RenderingServer.get_current_rendering_method() == "forward_plus":  # china a schermo
		ink = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		ink.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ink.gdshader")
		m.render_priority = -128
		ink.material_override = m
		ink.custom_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000)
		ink.cast_shadow = 0
		add_child(ink)
		_ink()
		Settings.changed.connect(_ink)
func _ink() -> void:
	ink.visible = int(Settings.v.outline) > 1
func snap() -> void:
	if target:
		pos = target.global_position
		look = Vector3.ZERO
		_place()
func pan(p: Vector3) -> void:
	focus = p
func release() -> void:
	focus = null
func _unhandled_input(e: InputEvent) -> void:
	if not Hub.enabled:
		return
	if e.is_action_pressed("zoom_in"):
		want = maxf(want - 1.6, NEAR)
	elif e.is_action_pressed("zoom_out"):
		want = minf(want + 1.6, FAR)
func _process(dt: float) -> void:
	if not target:
		return
	var rt := dt / maxf(Engine.time_scale, .05)
	t += rt
	dist = lerpf(dist, want, 1 - exp(-6 * rt))
	focus_w = move_toward(focus_w, 1.0 if focus != null else 0.0, rt * 1.4)
	var tp := target.get_global_transform_interpolated().origin
	pos = pos.lerp(tp, 1 - exp(-11 * dt))
	if pos.distance_to(tp) > 14:
		pos = tp
	var a: Vector3 = target.get("aim_pos") if target is Player else tp
	look = look.lerp((a - tp).limit_length(6) * (.22 if Hub.dev == "kbm" else .10) * (0.0 if Settings.v.cam_calm else 1.0), 1 - exp(-3 * dt))
	_place()
func _place() -> void:
	var p := pos + look
	if focus != null or focus_w > 0:
		p = p.lerp(focus if focus != null else p, smoothstep(0, 1, focus_w))
	var b := Basis(Vector3.UP, Hub.CAM_YAW) * Basis(Vector3.RIGHT, -pitch)
	var s := VFX.cam_shake
	s *= s
	var sh := (b.x * sin(t * 61.0) + b.y * sin(t * 47.0 + 1.3)) * s * .55
	global_transform = Transform3D(b, p + Vector3(0, .9, 0) + b.z * dist + sh)
