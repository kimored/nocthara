class_name Gate extends Node3D
## Grata che sigilla un corridoio durante agguati, rituali e boss.
var shut := false
var bars: Node3D
var body: StaticBody3D
var hx := 2.0
var hz := .4
static func make(pos: Vector3, along_x: bool) -> Gate:
	var g := Gate.new()
	g.position = pos
	g.rotation.y = PI / 2 if along_x else 0.0
	g.hx = .4 if along_x else 2.0
	g.hz = 2.0 if along_x else .4
	g.bars = Node3D.new()
	g.add_child(g.bars)
	for s in [-1, 1]:
		var m := Mats.prop("gate")
		m.position.x = s
		m.scale = Vector3(.88, .8, 1)
		g.bars.add_child(m)
	g.bars.position.y = -3.4
	g.bars.visible = false
	g.body = StaticBody3D.new()
	g.body.collision_layer = 0
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(4, 4, .6)
	c.shape = b
	c.position.y = 2
	g.body.add_child(c)
	g.add_child(g.body)
	return g
func set_shut(v: bool) -> void:
	if v == shut:
		return
	shut = v
	body.collision_layer = 1 if v else 0
	var L := Run.cur.layout
	for y in range(floori(position.z - hz), ceili(position.z + hz)):
		for x in range(floori(position.x - hx), ceili(position.x + hx)):
			if L.cell(x / 2, y / 2) >= 0:
				L.set_block(x, y, 1 if v else 0)
	bars.visible = true
	var tw := create_tween()
	tw.tween_property(bars, "position:y", 0.0 if v else -3.4, .35 if v else .8).set_trans(Tween.TRANS_BOUNCE if v else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not v:
		tw.tween_callback(func(): bars.visible = false)
	Audio.play("gate", global_position)
	VFX.burst("dust", global_position, Vector3.UP, null, 1.6)
