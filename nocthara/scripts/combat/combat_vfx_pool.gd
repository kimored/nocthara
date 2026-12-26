class_name CombatVfxPool extends Node3D
## Pool 3D condiviso per gli effetti delle 5 discipline e delle mutazioni della Forgia:
## fulmini, katane spettrali, shuriken rotanti, fiamme/cristalli Hades e nuclei persistenti.
## Zero allocazioni a runtime, rilascio pulito in _exit_tree().
const Armi := preload("res://scripts/actors/armi.gd")

var bolt: Array[MeshInstance3D] = []
var bolt_i := 0
var spettri: Array[MeshInstance3D] = []
var spettro_i := 0
var shurikens: Array[MeshInstance3D] = []
var shuriken_i := 0
var hades_fire: Array[MeshInstance3D] = []
var hades_fire_i := 0
var hades_ice: Array[MeshInstance3D] = []
var hades_ice_i := 0
var bolt_tick := 0.0
var zones: Array[Dictionary] = []

func _ready() -> void:
	_crea_bolt()
	_crea_spettri()
	_crea_shurikens()
	_crea_hades_fx()

func _exit_tree() -> void:
	zones.clear()
	bolt.clear()
	spettri.clear()
	shurikens.clear()
	hades_fire.clear()
	hades_ice.clear()

func clear_all() -> void:
	zones.clear()
	for pool in [bolt, spettri, shurikens, hades_fire, hades_ice]:
		for item in pool:
			if is_instance_valid(item):
				item.visible = false
				item.set_meta("t", 0.0)

func _crea_bolt() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in [Vector3.RIGHT, Vector3.UP]:
		for item in [[-axis, 0.0, 0.0], [axis, 0.0, 1.0], [axis + Vector3.BACK, 1.0, 1.0], [-axis, 0.0, 0.0], [axis + Vector3.BACK, 1.0, 1.0], [-axis + Vector3.BACK, 1.0, 0.0]]:
			st.set_uv(Vector2(item[1], item[2]))
			st.add_vertex(item[0])
	var mesh := st.commit()
	var mat := Mats.shader("lab_bolt")
	var count := 20 if Settings.mobile else 28
	for i in count:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		m.set_meta("t", 0.0)
		add_child(m)
		bolt.append(m)

func _crea_spettri() -> void:
	var mesh := Armi.mesh("katana")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("d88eff")
	mat.emission_enabled = true
	mat.emission = Color("c858ff")
	mat.emission_energy_multiplier = 3.2
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in (12 if Settings.mobile else 16):
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		m.set_meta("t", 0.0)
		add_child(m)
		spettri.append(m)

func _crea_shurikens() -> void:
	var mesh := Armi.mesh("shuriken")
	for i in (20 if Settings.mobile else 28):
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		m.set_meta("t", 0.0)
		add_child(m)
		shurikens.append(m)

func _crea_hades_fx() -> void:
	var build_card := func(mat: Material, half_w: float, h: float) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mat)
		for ang in [0.0, PI / 3.0, 2.0 * PI / 3.0]:
			var ax := Vector3(cos(ang), 0.0, sin(ang)) * half_w
			var pts := [[-ax, Vector2(0, 1)], [ax, Vector2(1, 1)], [ax + Vector3.UP * h, Vector2(1, 0)], [-ax, Vector2(0, 1)], [ax + Vector3.UP * h, Vector2(1, 0)], [-ax + Vector3.UP * h, Vector2(0, 0)]]
			for item in pts:
				st.set_uv(item[1])
				st.add_vertex(item[0])
		return st.commit()
	var fire_mesh: ArrayMesh = build_card.call(Mats.shader("lab_hades_fire"), 0.85, 2.25)
	var ice_mesh: ArrayMesh = build_card.call(Mats.shader("lab_hades_ice"), 0.65, 2.10)
	var n := 20 if Settings.mobile else 28
	for i in n:
		var mf := MeshInstance3D.new()
		mf.mesh = fire_mesh
		mf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mf.visible = false
		mf.set_meta("t", 0.0)
		add_child(mf)
		hades_fire.append(mf)
		var mi := MeshInstance3D.new()
		mi.mesh = ice_mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		mi.set_meta("t", 0.0)
		add_child(mi)
		hades_ice.append(mi)

func fiamma_hades(pos: Vector3, scale_v := 1.0, dur := 0.55) -> void:
	if hades_fire.is_empty():
		return
	var m := hades_fire[hades_fire_i]
	hades_fire_i = (hades_fire_i + 1) % hades_fire.size()
	m.position = Vector3(pos.x, 0.02, pos.z)
	m.rotation = Vector3(0.0, randf() * TAU, 0.0)
	m.scale = Vector3.ONE * scale_v
	m.set_meta("t", dur)
	m.set_meta("d", dur)
	m.set_meta("base_s", scale_v)
	m.set_meta("vel", Vector3.ZERO)
	m.set_instance_shader_parameter("seed", randf() * 10.0)
	m.set_instance_shader_parameter("prog", 0.0)
	m.visible = true

func onda_fuoco_hades(origin: Vector3, dir: Vector3, dist := 10.0, dur := 0.42, scale_v := 0.9) -> void:
	if hades_fire.is_empty():
		return
	var m := hades_fire[hades_fire_i]
	hades_fire_i = (hades_fire_i + 1) % hades_fire.size()
	m.position = Vector3(origin.x, 0.05, origin.z)
	m.rotation = Vector3(0.0, atan2(dir.x, dir.z), 0.0)
	m.scale = Vector3.ONE * scale_v
	m.set_meta("t", dur)
	m.set_meta("d", dur)
	m.set_meta("base_s", scale_v)
	m.set_meta("vel", Vector3(dir.x, 0.0, dir.z).normalized() * (dist / maxf(0.05, dur)))
	m.set_instance_shader_parameter("seed", randf() * 10.0)
	m.set_instance_shader_parameter("prog", 0.0)
	m.visible = true

func cristallo_hades(pos: Vector3, scale_v := 1.0, dur := 0.85) -> void:
	if hades_ice.is_empty():
		return
	var m := hades_ice[hades_ice_i]
	hades_ice_i = (hades_ice_i + 1) % hades_ice.size()
	m.position = Vector3(pos.x, 0.02, pos.z)
	m.rotation = Vector3(randf_range(-0.14, 0.14), randf() * TAU, randf_range(-0.14, 0.14))
	m.scale = Vector3(scale_v, 0.1, scale_v)
	m.set_meta("t", dur)
	m.set_meta("d", dur)
	m.set_meta("base_s", scale_v)
	m.set_meta("vel", Vector3.ZERO)
	m.set_instance_shader_parameter("seed", randf() * 10.0)
	m.set_instance_shader_parameter("prog", 0.0)
	m.visible = true

func lancia_ghiaccio_hades(origin: Vector3, dir: Vector3, dist := 11.0, dur := 0.36, scale_v := 0.85) -> void:
	if hades_ice.is_empty():
		return
	var m := hades_ice[hades_ice_i]
	hades_ice_i = (hades_ice_i + 1) % hades_ice.size()
	var dn := Vector3(dir.x, 0.0, dir.z).normalized()
	m.position = origin
	m.basis = Basis.looking_at(dn, Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5)
	m.scale = Vector3(scale_v * 0.55, scale_v * 1.15, scale_v * 0.55)
	m.set_meta("t", dur)
	m.set_meta("d", dur)
	m.set_meta("base_s", scale_v)
	m.set_meta("vel", dn * (dist / maxf(0.05, dur)))
	m.set_instance_shader_parameter("seed", randf() * 10.0)
	m.set_instance_shader_parameter("prog", 0.0)
	m.visible = true

func lancia_shuriken(origin: Vector3, dir: Vector3, dist := 10.0, dur := 0.45, scale_v := 1.0, spin_turns := 4.0) -> void:
	if shurikens.is_empty():
		return
	var sc := clampf(scale_v * 0.62, 0.42, 1.15)
	var m := shurikens[shuriken_i]
	shuriken_i = (shuriken_i + 1) % shurikens.size()
	var d := dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	m.position = origin
	m.rotation = Vector3(PI * 0.5, atan2(d.x, d.z), 0.0)
	m.scale = Vector3.ONE * sc
	m.set_meta("t", dur)
	m.set_meta("d", dur)
	m.set_meta("vel", d * (dist / maxf(0.05, dur)))
	m.set_meta("spin", spin_turns * TAU / maxf(0.05, dur))
	m.set_meta("base_s", sc)
	m.visible = true

func spada_spettrale(origin: Vector3, dir: Vector3, dist := 7.0, dur := 0.28, scale_v := 1.2) -> void:
	if spettri.is_empty():
		return
	var m := spettri[spettro_i]
	spettro_i = (spettro_i + 1) % spettri.size()
	var d := dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var up := Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT
	var side := up.cross(d).normalized()
	m.basis = Basis(side, d, side.cross(d)) * Basis.from_scale(Vector3.ONE * scale_v)
	m.position = origin
	m.set_meta("t", dur)
	m.set_meta("d", dur)
	m.set_meta("vel", d * (dist / maxf(0.05, dur)))
	m.visible = true

func scarica(a: Vector3, b: Vector3, col := Color("c454ff"), width := 0.72, dur := 0.16) -> void:
	if bolt.is_empty():
		return
	var d := b - a
	var l := d.length()
	if l < 0.12:
		return
	var m := bolt[bolt_i]
	bolt_i = (bolt_i + 1) % bolt.size()
	var up := Vector3.UP if absf(d.y / l) < 0.92 else Vector3.RIGHT
	var x := up.cross(d / l).normalized() * width
	var y := (d / l).cross(x).normalized() * width
	m.global_transform = Transform3D(Basis(x, y, d), a)
	m.set_instance_shader_parameter("col", col)
	m.set_instance_shader_parameter("seed", randf() * 10.0)
	m.set_instance_shader_parameter("prog", 0.0)
	m.set_meta("t", dur)
	m.set_meta("d", dur)
	m.visible = true

## Zona persistente creata da mutazioni/comportamenti Forgia (Sole Prigioniero, Maelstrom Cremisi, Sagoma Tossica)
func add_zone(pos: Vector3, rad: float, dur: float, tick_cd: float, col: Color, kind: String, on_tick: Callable) -> void:
	zones.append({
		"p": Vector3(pos.x, 0.05, pos.z),
		"r": rad,
		"t": dur,
		"cd": tick_cd,
		"acc": 0.0,
		"col": col,
		"kind": kind,
		"fn": on_tick,
	})
	VFX.field(Vector3(pos.x, 0.04, pos.z), rad, col, dur)

func _process(dt: float) -> void:
	for m in bolt:
		var t: float = m.get_meta("t", 0.0)
		if t <= 0.0:
			continue
		t -= dt
		m.set_meta("t", t)
		if t <= 0.0:
			m.visible = false
		else:
			m.set_instance_shader_parameter("prog", 1.0 - t / float(m.get_meta("d", 0.16)))
	for m in spettri:
		var t: float = m.get_meta("t", 0.0)
		if t <= 0.0:
			continue
		t -= dt
		m.set_meta("t", t)
		if t <= 0.0:
			m.visible = false
		else:
			m.position += (m.get_meta("vel") as Vector3) * dt
	for m in shurikens:
		var t: float = m.get_meta("t", 0.0)
		if t <= 0.0:
			continue
		t -= dt
		m.set_meta("t", t)
		if t <= 0.0:
			m.visible = false
		else:
			m.position += (m.get_meta("vel") as Vector3) * dt
			m.rotation.z += float(m.get_meta("spin", 16.0)) * dt
			var u := t / maxf(0.01, float(m.get_meta("d", 0.4)))
			var sc: float = float(m.get_meta("base_s", 1.0)) * clampf(u * 3.0, 0.3, 1.0)
			m.scale = Vector3.ONE * sc
	for m in hades_fire:
		var t: float = m.get_meta("t", 0.0)
		if t <= 0.0:
			continue
		t -= dt
		m.set_meta("t", t)
		if t <= 0.0:
			m.visible = false
		else:
			var vel: Vector3 = m.get_meta("vel", Vector3.ZERO)
			if vel.length_squared() > 0.01:
				m.position += vel * dt
			var p := 1.0 - t / maxf(0.01, float(m.get_meta("d", 0.5)))
			m.set_instance_shader_parameter("prog", p)
			var bs: float = float(m.get_meta("base_s", 1.0))
			var grow := clampf(p * 4.5, 0.25, 1.0)
			m.scale = Vector3(bs * grow, bs * (0.4 + 0.85 * grow), bs * grow)
	for m in hades_ice:
		var t: float = m.get_meta("t", 0.0)
		if t <= 0.0:
			continue
		t -= dt
		m.set_meta("t", t)
		if t <= 0.0:
			m.visible = false
		else:
			var vel: Vector3 = m.get_meta("vel", Vector3.ZERO)
			var p := 1.0 - t / maxf(0.01, float(m.get_meta("d", 0.7)))
			m.set_instance_shader_parameter("prog", p)
			if vel.length_squared() > 0.01:
				m.position += vel * dt
			else:
				var bs: float = float(m.get_meta("base_s", 1.0))
				var pop := clampf(p * 7.5, 0.12, 1.0)
				m.scale = Vector3(bs * (0.85 + 0.15 * pop), bs * pop, bs * (0.85 + 0.15 * pop))
	# Aggiornamento zone persistenti (Sole Prigioniero, Maelstrom Cremisi, ecc.)
	for z in zones.duplicate():
		z.t -= dt
		z.acc -= dt
		if z.acc <= 0.0:
			z.acc = z.cd
			if (z.fn as Callable).is_valid():
				(z.fn as Callable).call(z.p, z.r)
			if z.kind == "sun":
				fiamma_hades(z.p, 1.15, 0.45)
			elif z.kind == "ice":
				cristallo_hades(z.p + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2)), 0.85, 0.55)
		if z.t <= 0.0:
			zones.erase(z)
