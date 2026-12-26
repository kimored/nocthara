class_name Drop extends Node3D
## Bottino a terra. Monete, materiali, pozioni e globi si raccolgono da soli; gli oggetti al contatto se c'è spazio.
static var live: Array[Drop] = []
var d: Dictionary
var t := 0.0
var from: Vector3
var to: Vector3
var mesh: MeshInstance3D
var beam: MeshInstance3D
var col := Color.WHITE
var full_t := 0.0
var gone := false
static func spawn(data: Dictionary, p: Vector3) -> Drop:
	var o := Drop.new()
	o.d = data
	var a := randf() * TAU
	o.from = p + Vector3(0, .6, 0)
	o.to = Run.cur.layout.free_spot(p + Vector3(sin(a), 0, cos(a)) * randf_range(.5, 1.7), p)
	o.position = o.from
	Run.cur.add_child(o)
	live.append(o)
	return o
func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	mesh = MeshInstance3D.new()
	mesh.cast_shadow = 0
	add_child(mesh)
	if d.has("item"):
		var it: Dictionary = d.item
		col = Items.color(it)
		var w: String = "dagger%d" % (int(it.rar) + 1) if it.slot in ["weapon", "offhand"] else ""
		if w != "":
			mesh.mesh = Mats.mesh("weapons", w)
			mesh.material_override = Mats.weapon_mat(w)
			mesh.rotation = Vector3(0, randf() * TAU, 0)
			mesh.scale = Vector3.ONE * 1.5
			mesh.position.y = .12
		else:
			mesh.mesh = _gem()
			mesh.material_override = _mat(col)
			mesh.position.y = .35
			mesh.scale = Vector3.ONE * 1.3
		beam = MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(2, 2)
		beam.mesh = q
		beam.material_override = Mats.shader("glow")
		beam.set_instance_shader_parameter("mode", 1.0)
		beam.set_instance_shader_parameter("col", Color(col, [.25, .4, .6, .8, 1, 1][int(it.rar)]))
		var hh: float = [1.2, 1.6, 2.2, 3.0, 4.0, 4.6][int(it.rar)]
		beam.basis = Basis(Vector3.UP, PI / 4) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(.35, 1, -hh * .5))
		beam.position.y = hh * .5
		beam.visible = false
		add_child(beam)
		if it.rar >= 3:
			var l := OmniLight3D.new()
			l.light_color = col
			l.omni_range = 4
			l.light_energy = 1.6
			l.position.y = .8
			add_child(l)
	elif d.has("gold"):
		col = Color(1, .8, .4)
		mesh.mesh = Mats.mesh("env", "coin")
		mesh.material_override = Mats.pbr("env", "coin", "char", {"bright": 1.2, "fill": .4})
		mesh.scale = Vector3.ONE * 2.6
		mesh.position.y = .15
	elif d.has("orb"):
		col = Color(1, .15, .25)
		var q := QuadMesh.new()
		q.size = Vector2(.75, .75)
		mesh.mesh = q
		mesh.material_override = Mats.shader("orb")
		mesh.position.y = .4
	else:
		col = {"hp": Color(1, .2, .3), "en": Color(.6, .3, 1), "iron": Color(.7, .75, .8), "silk": Color(.5, .45, .8), "essence": Color(.75, .4, 1), "heart": Color(1, .35, .1)}[d.get("pot", d.get("mat"))]
		var q := QuadMesh.new()
		q.size = Vector2(.7, .7)
		mesh.mesh = q
		mesh.material_override = _icon(("pot_" + d.pot) if d.has("pot") else ("mat_" + d.mat))
		mesh.position.y = .45
static func _icon(n: String) -> StandardMaterial3D:
	if not _mm.has(n):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = UI.tex("items/" + n)
		m.albedo_color = Color(1.25, 1.25, 1.25)
		_mm[n] = m
	return _mm[n]
static var _g: ArrayMesh
static var _mm := {}
static func clear_cache() -> void:
	live.clear()
	_mm.clear()
	_g = null
static func _gem() -> Mesh:
	if not _g:  # bipiramide sfaccettata
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 6:
			var a := TAU * i / 6
			var b := TAU * (i + 1) / 6
			var p := Vector3(cos(a) * .12, .02, sin(a) * .12)
			var q := Vector3(cos(b) * .12, .02, sin(b) * .12)
			for v in [Vector3(0, .24, 0), q, p, Vector3(0, -.16, 0), p, q]:
				s.set_smooth_group(-1)
				s.add_vertex(v)
		s.generate_normals()
		_g = s.commit()
	return _g
static func _mat(c: Color) -> StandardMaterial3D:
	if not _mm.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c.darkened(.4)
		m.roughness = .12
		m.metallic = .3
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.1
		m.rim_enabled = true
		m.cull_mode = 2
		_mm[c] = m
	return _mm[c]
func _process(dt: float) -> void:
	t += dt
	var p := Run.cur.player
	full_t -= dt
	if t < .5:
		var k := t / .5
		position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 1.3, 0)
		mesh.rotation.y += dt * 9
		return
	if beam and not beam.visible:
		beam.visible = true
		if d.item.rar >= 3:
			Audio.play("loot_rare", position)
			VFX.ring(position, 1.5, col)
	if not d.has("item") or d.item.slot not in ["weapon", "offhand"]:
		mesh.rotation.y += dt * 1.6
	var v := p.global_position - position
	v.y = 0
	var L := v.length()
	if d.has("item"):
		if L < 1.25 and full_t <= 0 and not p.dead:
			_take_item()
	elif L < (4.5 if t > .6 else 0.0) and not p.dead and _wanted(p):
		position += v.normalized() * minf(dt * (7 + t * 6), L)
		if L < .5:
			_take(p)
func _wanted(p: Player) -> bool:
	if d.has("pot"):
		return Profile.d.pot[d.pot] < DB.bal.potions[d.pot].max
	return p.hp < p.max_hp * .98 if d.has("orb") else true
func _take_item() -> void:
	if not Profile.add_item(d.item):
		full_t = 2.5
		Run.cur.popup(position + Vector3.UP, DB.u("bag_full"), Color(1, .5, .4), .8)
		return
	Run.cur.stat.loot.append(d.item)
	Run.cur.hud_loot(Items.name(d.item), col)
	Audio.ui("loot")
	VFX.fx("loot", position, Vector3.UP)
	bye()
func _take(p: Player) -> void:
	if d.has("gold"):
		Profile.add_gold(d.gold)
		Run.cur.stat.gold += d.gold
		Audio.play("coin", position, randf_range(.9, 1.2))
	elif d.has("orb"):
		p.heal(p.max_hp * .08)
		VFX.burst("heal", p.center(), Vector3.UP, null, .6)
		Audio.play("orb", position)
	elif d.has("pot"):
		Profile.d.pot[d.pot] += 1
		p.changed.emit()
		Run.cur.hud_loot(DB.tx(DB.bal.potions[d.pot].n), col)
		Audio.ui("loot")
	else:
		var n := int(d.get("n", 1))
		Profile.d.mats[d.mat] += n
		Run.cur.stat.mats[d.mat] = Run.cur.stat.mats.get(d.mat, 0) + n
		Run.cur.hud_loot("%s ×%d" % [DB.tx(DB.bal.mats[d.mat].n), n], col)
		Audio.ui("loot")
	bye()
func bye() -> void:
	if gone:
		return
	gone = true
	live.erase(self)
	queue_free()
