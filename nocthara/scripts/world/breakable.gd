class_name Breakable extends Node3D
## Oggetto distruttibile (urne, casse, barili, muro segreto).
var kind: String
var secret := false
var cor := -1
var body: StaticBody3D
var half := Vector2(.35, .35)
var gone := false
static func make(k: String, hx := .35, hz := .35) -> Breakable:
	var b := Breakable.new()
	b.kind = k
	b.half = Vector2(hx, hz)
	var m := Mats.prop(k)
	b.add_child(m)
	m.visibility_range_end = 45
	b.body = StaticBody3D.new()
	b.body.collision_layer = 1
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(hx * 2, 1.2, hz * 2)
	c.shape = s
	c.position.y = .6
	b.body.add_child(c)
	b.add_child(b.body)
	return b
func smash() -> void:
	if gone:
		return
	gone = true
	var p := global_position
	var run := Run.cur
	run.breaks.erase(self)
	if secret:
		run.layout.release(p, half.x, half.y)
	else:
		run.layout.vacate(p, .5, .5)
	VFX.burst("stone" if kind in ["urn"] or secret else "bone", p + Vector3.UP * .5, Vector3.UP, null if kind == "urn" else Color(.25, .15, .08), 1.2)
	VFX.burst("dust", p + Vector3.UP * .3)
	Audio.play("break_stone" if kind == "urn" or secret else "break_wood", p)
	if secret:
		run.secret_open(cor)
	elif randf() < .38:
		run.drop_gold(p, 1)
	elif randf() < .06:
		Drop.spawn({"pot": "hp" if randf() < .6 else "en"}, p)
	elif randf() < .1:
		Drop.spawn({"orb": 1}, p)
	queue_free()
