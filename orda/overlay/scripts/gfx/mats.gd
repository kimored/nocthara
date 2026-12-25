class_name Mats

static var _m:= {}
static var _s:= {}

static func tex(p: String) -> Texture2D:
	return load(p) if ResourceLoader.exists(p) else null

static func pbr(dir: String, name: String, shader: String, params:= {}) -> ShaderMaterial:
	var key:= "%s/%s/%s/%s" % [dir, name, shader, str(params)]
	if _m.has(key):
		return _m[key]
	var m:= ShaderMaterial.new()
	var shader_file := shader
	if Settings.mobile and shader == "env" and name in ["bones", "candles", "rubble", "roots", "mushrooms", "urn", "barrel", "crate", "crystals", "tomb"]:
		shader_file = "env_solid_fast"
	m.shader = load("res://shaders/%s.gdshader" % shader_file)
	for k in ["col", "orm", "nrm", "emi"]:
		var t:= tex("res://assets/%s/%s_%s.png" % [dir, name, k])
		if t:
			m.set_shader_parameter("t_" + k, t)
	for k in params:
		m.set_shader_parameter(k, params[k])
	if shader == "hero" and not _hull_hero:
		_hull_hero = ShaderMaterial.new()
		_hull_hero.shader = load("res://shaders/outline.gdshader")
		_hull_hero.set_shader_parameter("back", 0.01)
		_hull_hero.set_shader_parameter("brush", 0.55)
		_hull_hero.set_shader_parameter("mul", 1.25)
	m.set_meta("orda_simple_ink", (dir == "chars" and name != "assassin") or (dir == "weapons" and not "dagger" in name))
	if shader in ["char", "hero"]:
		_ink(m, int(Settings.v.get("outline", 1)))
	_m[key] = m
	return m

static func weapon_mat(name: String) -> ShaderMaterial:
	return pbr("weapons", name, "hero", {"emi_mul": 1.7, "fill": 0.62, "moon_str": 0.3}) if "dagger" in name else pbr("weapons", name, "hero", {"emi_mul": 2.2, "moon_str": 0.34, "fill": 0.46, "cap": 0.46})


static var _hull: ShaderMaterial
static var _hull_hero: ShaderMaterial
static func outline(q: int) -> void:
	for k in _m:
		if "/char/" in k or "/hero/" in k:
			_ink(_m[k], q)
static func _ink(m: ShaderMaterial, q: int) -> void:
	if not _hull:
		_hull = ShaderMaterial.new()
		_hull.shader = load("res://shaders/outline.gdshader")
	if Settings.mobile and m.get_meta("orda_simple_ink", false): q = 0
	m.next_pass = (_hull_hero if m.shader.resource_path.ends_with("hero.gdshader") else _hull) if q > 0 else null
	m.set_shader_parameter("ink", 0.0 if q > 0 else 0.75)

static func mesh(dir: String, name: String) -> Mesh:
	var key:= dir + "/" + name
	if _s.has(key):
		return _s[key]
	if Settings.mobile:
		var reduced:= "res://orda_meshes/props_%s_%s.res" % [dir, name]
		if ResourceLoader.exists(reduced):
			_s[key] = load(reduced)
			return _s[key]
	var n: Node = (load("res://assets/%s/%s.glb" % [dir, name]) as PackedScene).instantiate()
	var mi: MeshInstance3D = n if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)[0]
	_s[key] = mi.mesh
	n.free()
	return _s[key]

static func shader(name: String, params:= {}) -> ShaderMaterial:
	var key:= name + str(params)
	if _m.has(key):
		return _m[key]
	var m:= ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % name)
	for k in params:
		m.set_shader_parameter(k, params[k])
	_m[key] = m
	return m

static func prop(name: String, params:= {}) -> MeshInstance3D:
	var mi:= MeshInstance3D.new()
	mi.mesh = mesh("env", name)
	mi.material_override = pbr("env", name, "env", params)
	return mi

static func weapon(name: String) -> MeshInstance3D:
	var mi:= MeshInstance3D.new()
	mi.mesh = mesh("weapons", name)
	mi.material_override = weapon_mat(name)
	return mi
