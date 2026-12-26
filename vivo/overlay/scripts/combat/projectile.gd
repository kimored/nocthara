class_name Projectile extends Node3D
## Proiettili in pool con collisione sferica manuale (niente Area3D). team: Player lancia sui nemici e viceversa.
const Sfera := preload("res://scripts/vivo/sfera.gd")
static var pool: Array[Projectile] = []
var o: Dictionary
var src: Node
var dir: Vector3
var life := 1.0
var hit := []
var mesh: MeshInstance3D
var lt: OmniLight3D
var coda: MeshInstance3D
var primo := false
var on := false
var foe := false
var trail_t := 0.0
var _esplosa := false

static func fire(source: Node, pos: Vector3, d: Vector3, opt: Dictionary) -> Projectile:
	var p: Projectile = null
	for q in pool:
		if is_instance_valid(q) and not q.on:
			p = q
			break
	if not p:
		p = Projectile.new()
		pool.append(p)
		Run.cur.add_child(p)
	p._go(source, pos, d.normalized(), opt)
	return p

func _init() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	mesh = MeshInstance3D.new()
	mesh.cast_shadow = 0
	add_child(mesh)
	coda = MeshInstance3D.new()
	coda.mesh = Sfera.mesh()
	coda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	coda.hide()
	add_child(coda)
	lt = OmniLight3D.new()
	lt.omni_range = 3.5
	lt.light_energy = 1.6
	add_child(lt)

func _go(source: Node, pos: Vector3, d: Vector3, opt: Dictionary) -> void:
	src = source
	dir = d
	o = opt
	life = o.get("life", 3.0)
	hit = []
	on = true
	visible = true
	foe = not source is Player
	global_position = pos
	rotation = Vector3(0, atan2(d.x, d.z), 0)
	if opt.get("solo_visivo", false):
		var up := Vector3.RIGHT if absf(d.dot(Vector3.UP)) > 0.95 else Vector3.UP
		basis = Basis.looking_at(d, up, true)
	scale = Vector3.ONE
	var col: Color = o.get("col", Color(.5, .22, 1))
	lt.light_color = col
	lt.visible = int(Settings.v.fx) == 2 and randi() % 3 == 0 and not Settings.mobile
	mesh.basis = Basis()
	mesh.scale = Vector3.ONE
	trail_t = 0.0
	_esplosa = false
	primo = true
	coda.visible = not foe and (o.kind == "orb_vivo" or o.get("vivo_fx", false))
	if coda.visible:
		var grosso: bool = o.get("forte", false)
		coda.material_override = Mats.shader("vivo_orb")
		coda.set_instance_shader_parameter("col", col.lightened(0.35))
		var larghezza := float(o.get("size", 0.8)) * 0.5 if o.kind == "orb_vivo" else (0.17 if grosso else 0.07)
		var lunghezza := 1.8 if grosso else 0.95
		coda.scale = Vector3(larghezza, larghezza, lunghezza)
		coda.position = Vector3(0, 0, -lunghezza * 0.45)
	match o.kind:
		"blade":
			mesh.mesh = VFX.arc_mesh(.62, .42, 150)
			mesh.material_override = Mats.shader("slash")
			mesh.set_instance_shader_parameter("prog", .62)
			mesh.set_instance_shader_parameter("col", Color(col, 1))
			mesh.position = Vector3(0, 0, -.4)
		"arrow":
			mesh.mesh = Mats.mesh("weapons", "arrow")
			mesh.material_override = Mats.weapon_mat("arrow")
			lt.visible = false
			mesh.position = Vector3.ZERO
		"orb_vivo":
			mesh.mesh = Sfera.mesh()
			mesh.material_override = Mats.shader("vivo_orb")
			mesh.set_instance_shader_parameter("col", col)
			mesh.position = Vector3.ZERO
			mesh.scale = Vector3.ONE * o.get("size", 0.8)
			lt.visible = false
		_:
			if not _orb:
				_orb = SphereMesh.new()
				_orb.radius = .28
				_orb.height = .56
				_orb.radial_segments = 16
				_orb.rings = 8
			mesh.mesh = _orb
			mesh.material_override = Mats.shader("glow")
			mesh.set_instance_shader_parameter("mode", 3.0)
			mesh.set_instance_shader_parameter("prog", 0.0)
			mesh.set_instance_shader_parameter("col", Color(col, 1))
			mesh.position = Vector3.ZERO
			lt.visible = int(Settings.v.fx) > (1 if Settings.mobile else 0)
			mesh.scale = Vector3.ONE * o.get("size", 1.0)
static var _orb: SphereMesh

func _physics_process(dt: float) -> void:
	if not on:
		return
	life -= dt
	if not is_instance_valid(src) or not Run.cur:
		off()
		return
	if o.has("home") and Run.cur.player and not Run.cur.player.hidden():
		var w: Vector3 = Run.cur.player.global_position - global_position
		w.y = 0
		dir = dir.slerp(w.normalized(), clampf(o.home * dt, 0, 1)).normalized()
		rotation.y = atan2(dir.x, dir.z)
	global_position += dir * o.spd * dt
	if o.get("solo_visivo", false):
		if life <= 0.0: off()
		return
	if o.kind == "orb_vivo":
		global_position.y = move_toward(global_position.y, 1.05, 7.0 * dt)
	trail_t -= dt
	if trail_t <= 0 and o.kind not in ["arrow", "blade"]:
		trail_t = .07
		VFX.burst({"fire": "ember", "web": "dust", "void": "wisp"}.get(o.kind, "wisp"), global_position, -dir, null, .5)
	if life <= 0 or Run.cur.layout.solid(global_position):
		_boom()
		return
	if foe:
		var p: Player = Run.cur.player
		var d := p.global_position - global_position
		d.y = 0
		if d.length() < o.get("r", .3) + p.radius:
			if p.inv > 0:
				p.take(0, global_position, {})
				if o.kind != "arrow":
					return
			p.take(o.dmg, global_position - dir, o)
			_boom()
	else:
		for e in Run.cur.near_enemies(global_position, maxf(1.0, float(o.get("r", 0.4)) + 0.5)):
			if e.dead or e.untargetable or e in hit:
				continue
			var d: Vector3 = e.global_position - global_position
			d.y = 0
			if d.length() < o.get("r", .4) + e.radius:
				if o.has("marchio"):
					e.add_status("mark", float(o.marchio), {"mult": 0.65, "jump": false, "vivo_sniper": true})
				if o.has("esplodi"):
					_boom()
					return
				hit.append(e)
				(src as Player).deal(e, o.mult, {"src": o.get("src", "proj"), "type": o.get("type", "shadow"), "kb": o.get("kb", 1.5), "d": o.get("d", 0), "via": o.get("via", [])})
				if o.get("vivo_fx", false):
					var c: Color = o.get("col", Color("ffd36a"))
					VFX.at(2, VFX.flare.bind(e.center(), 0.95 if o.get("forte", false) else 0.5, c, 0.13))
					if primo and o.get("forte", false):
						VFX.shake(0.14)
						VFX.at(2, VFX.burst.bind("magic", e.center(), dir, c, 1.1))
					primo = false
				else:
					VFX.burst("magic", e.center(), dir, o.get("col"), .6)
				if not o.get("pierce", false):
					off()
					return
		for b in Run.cur.breakables(global_position, .5):
			b.smash()

func _boom() -> void:
	if not foe and o.has("esplodi") and not _esplosa and is_instance_valid(src):
		_esplosa = true
		var q := Vector3(global_position.x, 0, global_position.z)
		var r: float = o.esplodi
		var c: Color = o.get("col", Color("65e6ed"))
		VFX.ring(q, r, c, 0.38)
		VFX.burst("magic", q + Vector3.UP * 0.8, Vector3.UP, c, 1.2)
		VFX.flare(q + Vector3.UP, r * 0.65, c, 0.25)
		if o.get("forte", false):
			VFX.at(2, VFX.glow.bind(3, q + Vector3.UP, Vector3.ONE * r * 0.75, c, 0.28))
			VFX.at(2, VFX.burst.bind("magic", q + Vector3.UP, Vector3.UP, c, 1.6))
			VFX.shake(0.21)
		for e in Run.cur.near_enemies(q, r + 0.5):
			if not e.dead and not e.untargetable and e.flat_to(q).length() < r + e.radius and not Run.cur.layout.muro(q, e.global_position):
				(src as Player).deal(e, o.mult, {"src": o.get("src", "proj"), "type": "shadow", "kb": 2.5, "d": o.get("d", 0), "via": o.get("via", [])})
		for b in Run.cur.breakables(q, r):
			b.smash()
	VFX.burst({"fire": "fire", "arrow": "dust", "web": "dust"}.get(o.kind, "magic"), global_position, -dir, null if o.kind != "blade" else o.get("col"), .6)
	if foe and o.has("blast"):
		Run.cur.hazard_blast(global_position, o.blast, o.dmg, o)
	off()
func off() -> void:
	on = false
	visible = false
	life = 0
