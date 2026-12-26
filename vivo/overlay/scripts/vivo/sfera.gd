extends RefCounted
## Mesh condivisa tra proiettili ed evocazioni; nessuna OmniLight, collisione manuale.
static var _mesh: SphereMesh
static func mesh() -> SphereMesh:
	if _mesh == null:
		_mesh = SphereMesh.new()
		_mesh.radius = 0.5
		_mesh.height = 1.0
		_mesh.radial_segments = 16
		_mesh.rings = 8
	return _mesh
static func crea(parent: Node3D, q: Vector3, c: Color, diameter: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh()
	m.material_override = Mats.shader("vivo_orb")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.global_position = q
	m.scale = Vector3.ONE * diameter
	m.set_instance_shader_parameter("col", c)
	return m

# Scia solida a basso costo, nello spazio locale della sfera.
static func coda(parent: MeshInstance3D, at: Vector3, c: Color, dimensioni: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh()
	m.material_override = Mats.shader("vivo_orb")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.position = at
	m.scale = dimensioni
	m.set_instance_shader_parameter("col", c)
	return m
