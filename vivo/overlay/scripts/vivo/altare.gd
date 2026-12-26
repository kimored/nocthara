extends Usable
## Altare della forgia: quello fisso nella prima stanza (si riusa) e quelli che appaiono nelle stanze liberate (un componente).
var fisso := false
var pieno := true

static func crea(p: Vector3, rm: int, per_sempre: bool) -> Usable:
	var u: Usable = load("res://scripts/vivo/altare.gd").new()
	u.kind = "ritual"
	u.room = rm
	u.fisso = per_sempre
	u.reach = 2.6
	u.add_child(Mats.prop("altar"))
	u._lamp(Color(1, 0.72, 0.3), 2.4)
	u.position = Vector3(p.x, 0, p.z)
	u.rotation.y = PI / 4
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(1.6, 1.4, 1.0)
	c.shape = s
	c.position.y = 0.7
	b.add_child(c)
	u.add_child(b)
	return u

func label() -> String:
	return "Forgia le tecniche" if fisso else "Prendi il componente"

func use() -> void:
	if used:
		return
	Run.cur.player.rig.action("interact", 1.3)
	Audio.play("shrine", global_position)
	if fisso:
		Run.cur.apri_forgia()
	else:
		Run.cur.premio(self)

func spegni() -> void:
	used = true
	lamp.light_energy = 0.2
