class_name Shade extends Node3D
## Riflesso d'ombra: segue il protagonista e ne replica gli attacchi.
var p: Player
var t := 8.0
var mult := .4
var rig: Rig
var yaw := 0.0
var off: Vector3
var q := []
var tr: Trail
static var pool: Array[Shade] = []

## Prende un riflesso dal deposito (modello leggero) o ne crea uno
static func make(pl: Player, dur: float, m: float) -> void:
	var c: Shade = null
	while pool.size() and not c:
		c = pool.pop_back()
		if not is_instance_valid(c):
			c = null
	var fresh := c == null
	if fresh:
		c = Shade.new()
	c.p = pl
	c.t = dur
	c.mult = m
	c.q = []
	if fresh:
		Run.cur.add_child(c)
	c._wake()

func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	rig = Rig.make("assassin", true, true)
	add_child(rig)
	for s in ["r", "l"]:
		rig.equip(s, "dagger4")
	for m in rig.meshes:
		m.material_override = Mats.shader("ghost")
		m.cast_shadow = 0
		m.set_instance_shader_parameter("col", Color(.42, .16, 1, 1))
		m.set_instance_shader_parameter("body", .8)
	tr = Trail.new(rig, "r")
	add_child(tr)

func _wake() -> void:
	off = Vector3(1.7, 0, 0).rotated(Vector3.UP, p.shades.size() * 2.4 + randf())
	p.shades.append(self)
	global_position = p.global_position
	yaw = p.yaw
	visible = true
	set_process(true)
	rig.set_process(true)
	if not p.attacked.is_connected(_mirror):
		p.attacked.connect(_mirror)
	VFX.burst("smoke", p.center())

func _sleep() -> void:
	p.shades.erase(self)
	if p.attacked.is_connected(_mirror):
		p.attacked.disconnect(_mirror)
	VFX.burst("smoke", global_position + Vector3.UP)
	visible = false
	set_process(false)
	rig.set_process(false)
	pool.append(self)

func _mirror(a: String, spd: float, hits: Array) -> void:
	rig.action(a, spd, a in ["bladedance", "crit", "flashcut"])
	tr.go(.3)
	for h in hits:
		q.append([h[0] / spd, h])

func _process(dt: float) -> void:
	t -= dt
	if t <= 0 or p.dead:
		_sleep()
		return
	var e := p.nearest(global_position, 6.0)
	var goal := p.global_position + off
	if e and rig.act != "":
		goal = e.global_position + (global_position - e.global_position).normalized() * (e.radius + 1.2)
	var v := (goal - global_position)
	v.y = 0
	var mv := v.limit_length(11 * dt) if v.length() > .25 else Vector3.ZERO
	global_position += mv
	var f := (e.global_position - global_position) if e else (mv if mv.length() > .01 else p.fwd())
	yaw = lerp_angle(yaw, atan2(f.x, f.z), 1 - exp(-14 * dt))
	rig.rotation.y = yaw
	var l := (mv / maxf(dt, .001)).rotated(Vector3.UP, -yaw) / 6.4
	rig.set_loco(Vector2(l.x, l.z).limit_length(1.4), 0, dt)
	for h in q.duplicate():
		h[0] -= dt
		if h[0] <= 0:
			q.erase(h)
			_hit(h[1])

func _hit(h: Array) -> void:
	var d := Vector3(sin(yaw), 0, cos(yaw))
	if h[2] <= 0:
		Projectile.fire(p, global_position + Vector3.UP, d, {"kind": "blade", "spd": 22, "life": .5, "mult": h[1] * mult, "pierce": true, "r": .35, "col": Color(.4, .15, 1), "src": "shade"})
		return
	VFX.slash(global_position + Vector3.UP, yaw, h[2], maxf(h[3], 120), .1, false, Color(.3, .1, .8), .22)
	for e in p.area(global_position, h[2], d, h[3]):
		p.deal(e, h[1] * mult, {"src": "shade", "type": "shadow"})

func _exit_tree() -> void:
	if is_instance_valid(p):
		p.shades.erase(self)
