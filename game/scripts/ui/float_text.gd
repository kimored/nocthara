class_name FloatText extends CanvasLayer
## Numeri di danno, testi brevi, barre vita dei nemici ed etichette del bottino: tutto in un solo disegno.
var L := []
var c: Control
var font: Font
var bold: Font
var nums: Font
func _ready() -> void:
	layer = 2
	c = Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.draw.connect(_draw)
	font = UI.body()
	bold = UI.bold()
	var fv := FontVariation.new()  # numeri inclinati, da fumetto
	fv.base_font = UI.title()
	fv.variation_transform = Transform2D(Vector2(1, 0), Vector2(.22, 1), Vector2.ZERO)
	nums = fv
func add(p: Vector3, t: String, col: Color, sc: float) -> void:
	if L.size() > int(DB.bal.vfx.numbers[int(Settings.v.fx)]):
		L.pop_front()
	L.append({"p": p, "s": t, "c": col, "k": sc, "t": 0.0, "v": Vector2(randf_range(-26, 26), -95)})
## Numeri di danno: i colpi minori ravvicinati sullo stesso nemico si sommano, per restare leggibili
func damage(e: Enemy, n: float, col: Color, sc: float, crit: bool, minor: bool) -> void:
	if minor and not crit:
		var o = e.get_meta("acc") if e.has_meta("acc") else null
		if o is Dictionary and o.t < .32 and o in L:
			o.n += n
			o.s = DB.num(o.n)
			o.t = minf(o.t, .10)
			o.k = minf(o.k * 1.04, 1.1)
			return
	add(e.center() + Vector3(randf_range(-.35, .35), .5, randf_range(-.35, .35)), DB.num(n), col, sc)
	var x: Dictionary = L[-1]
	x.n = n
	x.crit = crit
	if minor and not crit:
		e.set_meta("acc", x)
func _process(dt: float) -> void:
	var r := dt / maxf(Engine.time_scale, .2)
	for e in L:
		e.t += r
	L = L.filter(func(e): return e.t < .85); c.queue_redraw()
func _draw() -> void:
	var run := Run.cur
	if not run or not run.cam:
		return
	var cam := run.cam
	var tx: float = Settings.v.text
	for e in run.enemies:
		if e.dead or e.is_boss or not e.rig.visible:
			continue
		var m: float = e.get_meta("bar", 0.0)
		if m > 0:
			e.set_meta("bar", m - c.get_process_delta_time())
		if (m <= 0 and not e.elite and (e.state in [Enemy.S.SPAWN, Enemy.S.SLEEP, Enemy.S.PATROL] or e.global_position.distance_to(run.player.global_position) > 14)) or cam.is_position_behind(e.global_position):
			continue
		var p := cam.unproject_position(e.global_position + Vector3(0, e.height + .35, 0))
		var w := 64.0 if not e.elite else 120.0
		var f := clampf(e.hp / e.max_hp, 0, 1)
		var r := Rect2(p - Vector2(w * .5, 3), Vector2(w, 5 if not e.elite else 8))
		c.draw_rect(r.grow(2), Color(0, 0, 0, .75))
		c.draw_rect(Rect2(r.position, Vector2(w * f, r.size.y)), Color(.72, .08, .1) if not e.elite else e.aura_col.lerp(Color(.8, .1, .1), .5))
		if e.shield > 0:
			c.draw_rect(Rect2(r.position, Vector2(w * clampf(e.shield / (e.max_hp * .3), 0, 1), 2)), Color(.5, .75, 1))
		if e.elite:
			_t(p - Vector2(0, 10), DB.tx(DB.bal.elite[e.elite].n) + " · " + DB.tx(e.D.n), int(17 * tx), e.aura_col.lerp(Color.WHITE, .35), 1)
		var x := r.position.x
		for s in [["poison", Color(.45, 1, .25)], ["bleed", Color(1, .15, .15)], ["mark", Color(.75, .4, 1)], ["slow", Color(.5, .8, 1)]]:
			if e.st.has(s[0]):
				c.draw_circle(Vector2(x + 4, r.end.y + 7), 4, s[1])
				x += 11
	for d in Drop.live:
		if not d.d.has("item") or d.t < .5 or cam.is_position_behind(d.global_position):
			continue
		var L_ := d.global_position.distance_to(run.player.global_position)
		if L_ > 9:
			continue
		_t(cam.unproject_position(d.global_position + Vector3(0, .75, 0)), Items.name(d.d.item), int(18 * tx), d.col, clampf((9 - L_) * .5, 0, 1), true)
	for e in L:
		if cam.is_position_behind(e.p):
			continue
		var k: float = e.t / .85
		var p: Vector2 = cam.unproject_position(e.p) + e.v * (1 - pow(1 - k, 2.4))
		var pop := minf(k * 9, 1)
		var s: float = e.k * (lerpf(2.1, 1.0, 1 - pow(1 - pop, 3)) if e.get("crit", false) else 1.5 - .5 * pop)
		var al := 1.0 - smoothstep(.65, 1, k)
		if not e.has("n"):
			_t(p, e.s, int(27 * s * tx), (e.c as Color).lerp(Color.WHITE, (1 - pop) * .8), al)
			continue
		var z := int(30 * s * tx)
		var w := nums.get_string_size(e.s, 0, -1, z).x
		var q := p - Vector2(w * .5, 0)
		if e.crit:
			_star(p + Vector2(-w * .5 - z * .30, -z * .34), z * .42, al, k)
		c.draw_string_outline(nums, q, e.s, 0, -1, z, int(z * .30), Color(.05, .02, .08, .92 * al))
		c.draw_string(nums, q, e.s, 0, -1, z, Color((e.c as Color).lerp(Color.WHITE, (1 - pop) * .8), al))
func _star(p: Vector2, r: float, a: float, k: float) -> void:
	for o in [[1.35, Color(.05, .02, .08, .9 * a)], [1.0, Color(1, .80, .25, a)], [.5, Color(1, 1, .9, a)]]:
		var P := PackedVector2Array()
		for i in 8:
			P.append(p + Vector2.from_angle(i * PI / 4 + k * .5) * r * o[0] * (1.0 if i % 2 == 0 else .36))
		c.draw_colored_polygon(P, o[1])
func _t(p: Vector2, s: String, sz: int, col: Color, a: float, box := false) -> void:
	var w := bold.get_string_size(s, 0, -1, sz).x
	var q := p - Vector2(w * .5, 0)
	if box:
		c.draw_rect(Rect2(q - Vector2(8, sz), Vector2(w + 16, sz * 1.35)), Color(.02, .015, .03, .72 * a))
	else:
		c.draw_string_outline(bold, q, s, 0, -1, sz, int(sz * .28), Color(0, 0, 0, .8 * a))
	c.draw_string(bold, q, s, 0, -1, sz, Color(col, a))
