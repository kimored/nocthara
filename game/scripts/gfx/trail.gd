class_name Trail extends MeshInstance3D
## Scia della lama: nastro costruito dalla storia di base/punta. Dura un tempo fisso: stessa lunghezza a 30, 60 o 120 fotogrammi al secondo.
const DUR := .19
const SALTO := 2.4  ## metri in un fotogramma: oltre e' un teletrasporto, la scia ricomincia
const PASSO := .0140  ## distanza minima fra due campioni; piu' fitto di cosi' si sposta solo la testa
var rig: Rig
var side: String
var on := 0.0
var stretta := 0.0  ## 0 = larga quanto la lama (fendenti), verso 1 = solo un filo dalla punta (scatti)
var _s := 0.0
var pts: Array = []  ## [base, punta, eta']
var im := ImmediateMesh.new()

func _init(r: Rig, s: String, col := Color(.5, .22, 1)) -> void:
	rig = r
	side = s
	mesh = im
	material_override = Mats.shader("trail", {"col": col})
	top_level = true
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func go(t: float, st := 0.0) -> void:
	on = t
	stretta = st
	if pts.is_empty():
		_s = st

func _process(dt: float) -> void:
	on = maxf(on - dt, 0)
	im.clear_surfaces()
	for p in pts:
		p[2] += dt
	if on > 0 and rig.weapons.has(side):
		_s = move_toward(_s, stretta, dt * 9)
		var b := rig.tip(side)
		var p := [rig.base(side).lerp(b, _s), b, 0.0]
		if pts.size() and b.distance_to(pts[0][1]) > SALTO:
			pts.clear()
		if pts.size() > 1 and pts[1][2] < PASSO:
			pts[0] = p
		else:
			pts.push_front(p)
	while pts.size() and pts[-1][2] > DUR:
		pts.pop_back()
	if pts.size() < 3:
		return
	global_transform = Transform3D.IDENTITY
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var m := (pts.size() - 1) * 3
	for i in m + 1:
		var f := float(i) / 3.0
		var a := mini(int(f), pts.size() - 2)
		var t := f - a
		var p0 = pts[maxi(a - 1, 0)]
		var p1 = pts[a]
		var p2 = pts[a + 1]
		var p3 = pts[mini(a + 2, pts.size() - 1)]
		im.surface_set_uv(Vector2(float(i) / m, 0))
		im.surface_add_vertex((p1[0] as Vector3).cubic_interpolate(p2[0], p0[0], p3[0], t))
		im.surface_set_uv(Vector2(float(i) / m, 1))
		im.surface_add_vertex((p1[1] as Vector3).cubic_interpolate(p2[1], p0[1], p3[1], t))
	im.surface_end()
