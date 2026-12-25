class_name Usable extends Node3D
## Oggetti con cui interagire: forziere, forziere raro, santuario, rituale, portale.
var kind: String
var used := false
var room := -1
var reach := 2.1
var lid: Node3D
var glow: Node3D
var lamp: OmniLight3D
var bless := ""
const BLESS := ["fury", "haste", "ward", "luck", "vigor"]
static func make(k: String, rm: int) -> Usable:
	var u := Usable.new()
	u.kind = k
	u.room = rm
	match k:
		"chest", "chest_rare":
			u.add_child(Mats.prop(k + "_base"))
			u.lid = Mats.prop(k + "_lid")
			u.lid.position = Vector3(0, .5, -.33)
			u.add_child(u.lid)
			if k == "chest_rare":
				u._lamp(Color(.7, .35, 1), 1.0)
		"shrine":
			u.add_child(Mats.prop("shrine"))
			u._lamp(Color(.35, .75, 1), 2.0)
			u.bless = BLESS[Run.cur.layout.rng.randi() % BLESS.size()]
		"ritual":
			u.add_child(Mats.prop("altar"))
			u._lamp(Color(1, .15, .15), 1.6)
		"portal":
			u.add_child(Mats.prop("door_portal"))
			var g := MeshInstance3D.new()
			var q := PlaneMesh.new()
			q.size = Vector2(2.2, 2.9)
			q.orientation = PlaneMesh.FACE_Z
			g.mesh = q
			g.material_override = Mats.shader("glow")
			g.set_instance_shader_parameter("mode", 4.0)
			g.set_instance_shader_parameter("col", Color(.55, .2, 1))
			g.position = Vector3(0, 1.55, 0)
			u.add_child(g)
			u._lamp(Color(.55, .25, 1), 3.0)
			u.reach = 2.6
	return u
func _lamp(c: Color, e: float) -> void:
	lamp = OmniLight3D.new()
	lamp.light_color = c
	lamp.light_energy = e
	lamp.omni_range = 5
	lamp.position.y = 1.6
	add_child(lamp)
func label() -> String:
	return DB.u({"chest": "use_chest", "chest_rare": "use_chest", "shrine": "use_shrine", "ritual": "use_ritual", "portal": "use_portal"}[kind])
func use() -> void:
	if used:
		return
	used = kind != "portal"
	var r := Run.cur
	var p := global_position
	r.player.rig.action("interact", 1.3)
	match kind:
		"chest", "chest_rare":
			var tw := create_tween()
			tw.tween_property(lid, "rotation:x", deg_to_rad(-105), .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Audio.play("chest", p)
			VFX.burst("magic" if kind == "chest_rare" else "dust", p + Vector3.UP * .6)
			Profile.count("chests")
			r.stat.chests += 1
			r.open_chest(self)
		"shrine":
			lamp.light_energy = .2
			r.blessing(bless, p)
		"ritual":
			lamp.light_energy = 5
			r.start_ritual(room)
		"portal":
			r.portal()
func set_open() -> void:
	used = true
	if lid:
		lid.rotation.x = deg_to_rad(-105)
