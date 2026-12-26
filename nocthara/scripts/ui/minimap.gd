class_name MiniMap extends Control
## Mappa disegnata dalla pianta: solo le stanze scoperte. big = mappa a tutto schermo.
var big := false
var z := 5.2
var drag := Vector2.ZERO
func _process(_d: float) -> void:
	queue_redraw()
func _draw() -> void:
	var r := Run.cur
	if not r or not r.player:
		return
	var L := r.layout
	var c := size * .5
	var R := minf(size.x, size.y) * .5
	if not big:
		draw_circle(c, R, Color(.025, .02, .05, .86))
	var o := r.player.global_position
	var P := func(v: Vector3) -> Vector2: return c + drag + Vector2(v.x - o.x, v.z - o.z).rotated(Hub.CAM_YAW) * z
	var s := z * 2.0
	var seen := {}
	for i in r.state:
		if r.state[i].seen:
			seen[i] = true
	for y in L.H:
		for x in L.W:
			var v := L.cell(x, y)
			if v < 0:
				continue
			var on := false
			var col := Color(.20, .36, .40)
			if v < 1000:
				on = seen.has(v)
				if on:
					var k: String = L.rooms[v].kind
					col = Color(.50, .16, .18) if k == "boss" else (Color(.24, .46, .50) if r.state[v].cleared else Color(.17, .30, .36))
			else:
				var q: Dictionary = L.cors[v - 1000]
				on = (seen.has(q.a) or seen.has(q.b)) and not (q.secret and not r.state[q.b].get("found", false))
				col = Color(.16, .24, .32)
			if not on:
				continue
			var p: Vector2 = P.call(Vector3(x * 2 + 1, 0, y * 2 + 1))
			if not big and p.distance_to(c) > R - s * .5:
				continue
			draw_set_transform(p, Hub.CAM_YAW)
			draw_rect(Rect2(-s * .5 - .4, -s * .5 - .4, s + .8, s + .8), Color(col, .92))
	draw_set_transform(Vector2.ZERO)
	var mark := func(v: Vector3, t: String, k: float, col: Color) -> void:
		var p: Vector2 = P.call(v)
		if not big:
			if p.distance_to(c) > R - 8:
				if t != "s_skull" and t != "s_moon":
					return
				p = c + (p - c).normalized() * (R - 10)
		draw_texture_rect(UI.tex(t), Rect2(p - Vector2(k, k) * .5, Vector2(k, k)), false, col)
	var k := 26.0 if big else 17.0
	for u in r.usables:
		if u.kind == "portal":
			mark.call(u.global_position, "s_moon", k * 1.25, UI.VIO)
		elif seen.has(u.room):
			mark.call(u.global_position, {"chest": "s_bag", "chest_rare": "s_bag", "shrine": "s_star", "ritual": "s_eye"}[u.kind], k, Color(DIMC, .5) if u.used else {"chest_rare": UI.VIO, "shrine": Color(.45, .8, 1), "ritual": UI.RED}.get(u.kind, UI.GOLD))
	for q in L.rooms:
		if q.kind == "boss" and not r.state[q.id].cleared:
			mark.call(q.c, "s_skull", k * 1.4, Color(1, .35, .35))
	for e in r.enemies:
		if e.dead or not e.rig.visible:
			continue
		var p: Vector2 = P.call(e.global_position)
		if (big or p.distance_to(c) < R - 4) and seen.has(L.room_at(e.global_position)) and e.global_position.distance_to(o) < 22:
			draw_circle(p, 5.0 if e.elite else 3.0, Color(1, .3, .25))
	draw_set_transform(c + drag, -r.player.yaw + PI + Hub.CAM_YAW)
	draw_texture_rect(UI.tex("s_arrow"), Rect2(-11, -11, 22, 22), false, Color(.85, .75, 1))
	draw_set_transform(Vector2.ZERO)
	if not big:
		draw_texture_rect(UI.tex("hud_map"), Rect2(c - Vector2(R, R) * 1.27, Vector2(R, R) * 2.54), false)
const DIMC := Color(.5, .5, .55)
