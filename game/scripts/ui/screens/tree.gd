extends Screen
## Albero delle abilità: tre rami, zoom e trascinamento, dettagli con anteprima del livello successivo, assegnazione degli slot.
const COL := [Color("8b5cff"), Color("ff5048"), Color("6fe04a")]
const SP := 112.0
static var pan := Vector2.ZERO
static var zoom := .74
var sel := "shadowstep"
var cv: Control
var side: PanelContainer
var pos := {}
var moved := 0.0
var touches := {}
var pinch := 0.0
func _init() -> void:
	key = "tree"
func build() -> void:
	for n in DB.tree:
		var t: Dictionary = DB.tree[n]
		pos[n] = Vector2(((int(t.br) - 1) * 5.6 + t.x) * .91, -t.y + 3.2) * SP
	var row := UI.grow(UI.hbox([], 16), true, true)
	body.add_child(row)
	cv = Control.new()
	cv.clip_contents = true
	cv.focus_mode = FOCUS_ALL
	cv.draw.connect(_draw_tree)
	cv.gui_input.connect(_tree_input)
	row.add_child(UI.grow(cv, true, true, 2.5))
	side = UI.panel(Control.new(), "panel_flat", 20)
	row.add_child(UI.grow(side, true, true, .9))
	_side()
	body.add_child(_load())
func refresh() -> void:
	_head()
	_side()
	body.remove_child(body.get_child(1))
	body.add_child(_load())
	cv.queue_redraw()
func _to(p: Vector2) -> Vector2:
	return cv.size * .5 + pan + p * zoom
func icon_of(n: String) -> Texture2D:
	return UI.tex("skills/" + n)
func _process(d: float) -> void:
	super(d)
	cv.queue_redraw()

func _draw_tree() -> void:
	var tm := Time.get_ticks_msec() * .001
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color(.02, .014, .035, .75))
	for b in 3:
		var c := _to(Vector2((b - 1) * 5.6, 0) * SP)
		for k in 5:
			cv.draw_circle(c, (420 - k * 70) * zoom, Color(COL[b], .018))
		var nm := DB.u(["br_shadow", "br_blade", "br_venom"][b])
		var w := UI.title().get_string_size(nm, 0, -1, int(34 * zoom)).x
		cv.draw_string(UI.title(), _to(Vector2((b - 1) * 5.1 * SP, 4.4 * SP)) - Vector2(w * .5, 0), nm, 0, -1, int(34 * zoom), COL[b].lightened(.2))
		var bp := str(Profile.branch_points(b))
		cv.draw_string(UI.bold(), _to(Vector2((b - 1) * 5.1 * SP, 4.72 * SP)) - Vector2(10, 0), bp, 0, -1, int(22 * zoom), UI.DIM)
	for n in DB.tree:
		for q in DB.tree[n].req:
			var on := Profile.rank(q) > 0
			var full := on and Profile.rank(n) > 0
			var c: Color = COL[int(DB.tree[n].br)]
			var a := _to(pos[q])
			var e := _to(pos[n])
			cv.draw_line(a, e, Color(0, 0, 0, .6), 8 * zoom, true)
			cv.draw_line(a, e, Color(c, 1) if full else (Color(c, .55) if on else Color(.3, .28, .36, .7)), (4 if full else 2.5) * zoom, true)
			if on and not full:
				var k := fmod(tm * .7, 1.0)
				cv.draw_circle(a.lerp(e, k), 4 * zoom, Color(c.lightened(.5), 1 - k))
	for n in DB.tree:
		var t: Dictionary = DB.tree[n]
		var s := Profile.node_state(n)
		var c: Color = COL[int(t.br)]
		var p := _to(pos[n])
		var r := (44.0 if t.get("t", "") in ["skill", "cap"] else 33.0) * zoom
		var big: bool = t.get("t", "") in ["skill", "cap"]
		if s == 1 and Profile.d.sp > 0:
			cv.draw_circle(p, r * (1.22 + .08 * sin(tm * 4)), Color(c, .28))
		if s >= 2:
			cv.draw_circle(p, r * 1.2, Color(c, .22))
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		var sides := 4 if big else 24
		for i in sides:
			var a := TAU * i / sides
			var v := Vector2(cos(a), sin(a))
			pts.append(p + v * r * (1.18 if big else 1.0))
			uv.append(Vector2(.5, .5) + v * (.62 if big else .5))
		cv.draw_colored_polygon(PackedVector2Array(Array(pts).map(func(q): return p + (q - p) * 1.13)), UI.GOLD if s == 3 else (c if s == 2 else (c.darkened(.35) if s == 1 else Color(.2, .19, .24))))
		cv.draw_colored_polygon(PackedVector2Array(Array(pts).map(func(q): return p + (q - p) * 1.04)), Color(.02, .015, .03))
		var m: Color = [Color(.26, .25, .32), Color(.6, .58, .66), Color.WHITE, Color.WHITE][s]
		cv.draw_colored_polygon(pts, m, uv, icon_of(n))
		if n == sel:
			var o := PackedVector2Array(Array(pts).map(func(q): return p + (q - p) * 1.26))
			o.append(o[0])
			cv.draw_polyline(o, Color.WHITE, 2.5, true)
		var txt := "%d/%d" % [Profile.rank(n), t.max]
		if s == 0:
			cv.draw_texture_rect(UI.tex("s_lock"), Rect2(p + Vector2(r * .45, r * .45), Vector2(22, 22) * zoom), false, Color(.7, .68, .75))
		var z := int(17 * zoom + 2)
		var w := UI.bold().get_string_size(txt, 0, -1, z).x
		cv.draw_string_outline(UI.bold(), p + Vector2(-w * .5, r * 1.18 + z), txt, 0, -1, z, 5, Color.BLACK)
		cv.draw_string(UI.bold(), p + Vector2(-w * .5, r * 1.18 + z), txt, 0, -1, z, UI.GOLD if s == 3 else (Color.WHITE if s == 2 else UI.DIM))

func _tree_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			_zoom(1.1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else .909, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				moved = 0
			elif moved < 12:
				var h := _hit(e.position)
				if h != "":
					if h == sel and e.double_click:
						pass
					sel = h
					Audio.ui("click")
					_side()
	elif e is InputEventMouseMotion and e.button_mask & 5 and touches.size() < 2:
		pan += e.relative
		moved += e.relative.length()
		_clamp()
	elif e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = e.position
		else:
			touches.erase(e.index)
		pinch = 0
	elif e is InputEventScreenDrag:
		touches[e.index] = e.position
		if touches.size() == 2:
			var v := touches.values()
			var d: float = v[0].distance_to(v[1])
			if pinch > 0:
				_zoom(d / pinch, (v[0] + v[1]) * .5)
			pinch = d
			moved = 99
	elif cv.has_focus():
		for q in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
			if e.is_action_pressed(q[0], true):
				var b := ""
				var bs := 1e9
				for n in pos:
					var d: Vector2 = pos[n] - pos[sel]
					if n == sel or d.normalized().dot(q[1]) < .45:
						continue
					var k: float = d.length() * (2 - d.normalized().dot(q[1]))
					if k < bs:
						bs = k
						b = n
				if b != "":
					sel = b
					pan = -pos[b] * zoom
					_clamp()
					Audio.ui("hover")
					_side()
					cv.accept_event()
				return
		if e.is_action_pressed("ui_accept"):
			_buy()
			cv.accept_event()
func _hit(p: Vector2) -> String:
	for n in pos:
		if _to(pos[n]).distance_to(p) < 50 * zoom:
			return n
	return ""
func _zoom(k: float, at: Vector2) -> void:
	var z := clampf(zoom * k, .45, 1.7)
	var o := at - cv.size * .5
	pan = o - (o - pan) * (z / zoom)
	zoom = z
	_clamp()
func _clamp() -> void:
	pan = pan.clamp(Vector2(-900, -560) * zoom, Vector2(900, 560) * zoom)
func focus_first() -> void:
	if Hub.dev == "pad":
		cv.grab_focus()

func _val(t: Dictionary, r: int) -> String:
	var k: String = t.fx.keys()[0]
	var v: float = t.fx[k] * r
	return DB.fmt(k, v) if k in DB.PCT else (("%.1f" % v).trim_suffix(".0"))
func _side() -> void:
	UI.clear(side)
	var t: Dictionary = DB.tree[sel]
	var r := Profile.rank(sel)
	var s := Profile.node_state(sel)
	var sk: bool = t.get("t", "") == "skill"
	var c: Color = COL[int(t.br)].lightened(.25)
	var v := UI.vbox([], 9)
	var atk: float = Profile.stats().atk
	v.add_child(UI.hbox([UI.img("skills/" + sel, 84), UI.vbox([UI.label(DB.tx(DB.skills[sel].n if sk else t.n), 28, c, true, true), UI.label("%s %d/%d%s" % [DB.u("rank"), r, t.max, "  ·  " + DB.u("ultimate") if sk and DB.skills[sel].get("ult", false) else ""], 19, UI.DIM)], 2)], 14))
	(v.get_child(0).get_child(1) as Control).size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_child(UI.sep())
	if sk:
		var q := DB.skill_val(sel, maxi(r, 1))
		v.add_child(UI.label(DB.skill_desc(sel, maxi(r, 1), atk), 20, UI.TXT, false, true))
		v.add_child(UI.label("%s %d   ·   %s %.1fs" % [DB.u("cost"), q.cost, DB.u("cooldown"), q.cd * (1 - Profile.stats().cdr)], 19, UI.VIO.lightened(.2)))
		v.add_child(UI.label("%s %d%%" % [DB.u("scaling"), int(q.mult * 100)], 18, UI.DIM))
		for y in DB.skills[sel].get("syn", []).slice(DB.lang, DB.lang + 1):
			v.add_child(UI.label("◆ " + y, 18, UI.GOLD, false, true))
	else:
		v.add_child(UI.label(DB.tx(t.d).format({"v": _val(t, maxi(r, 1))}), 20, UI.TXT, false, true))
	if r > 0 and r < t.max:
		v.add_child(UI.label(DB.u("next_rank"), 20, UI.GOLD, true))
		v.add_child(UI.label(DB.skill_desc(sel, r + 1, atk) if sk else DB.tx(t.d).format({"v": _val(t, r + 1)}), 19, UI.GRN, false, true))
	if s == 0:
		if Profile.d.lv < t.lv:
			v.add_child(UI.label("%s %d" % [DB.u("req_lv"), t.lv], 19, UI.RED))
		if not (t.req as Array).any(func(x): return Profile.rank(x) > 0) and t.req.size():
			v.add_child(UI.label(DB.u("req_node") % " / ".join(t.req.map(func(x): return DB.tx(DB.skills[x].n if DB.skills.has(x) else DB.tree[x].n))), 19, UI.RED, false, true))
	var w := UI.vbox([UI.scroll(v)], 10)
	if s != 3:
		var b := UI.button(DB.u("learn") if r == 0 else DB.u("raise"), _buy)
		b.disabled = s == 0 or Profile.d.sp < 1
		w.add_child(b)
	if sk and r > 0:
		if DB.skills[sel].get("ult", false):
			var b := UI.button(DB.u("equipped") if Profile.d.ult == sel else DB.u("set_ult"), func(): Profile.d.ult = sel; Audio.ui("equip"); Profile.touch(), 0, 21)
			b.disabled = Profile.d.ult == sel
			w.add_child(b)
		else:
			var h := UI.hbox([UI.label(DB.u("assign"), 19, UI.DIM)], 8)
			for i in 3:
				var b := UI.button(Hub.label("skill%d" % (i + 1)) if Hub.dev != "touch" else str(i + 1), _assign.bind(i), 0, 20)
				b.toggle_mode = true
				b.button_pressed = Profile.d.load[i] == sel
				h.add_child(UI.grow(b))
			w.add_child(h)
	w.add_child(UI.hbox([UI.grow(UI.label("%s: %d" % [DB.u("points"), Profile.d.sp], 24, UI.GOLD if Profile.d.sp else UI.DIM, true)), UI.button(DB.u("reset"), _reset, 120, 19)]))
	side.add_child(w)
func _assign(i: int) -> void:
	var L: Array = Profile.d.load
	var o := L.find(sel)
	if o >= 0:
		L[o] = L[i]
	L[i] = sel
	Audio.ui("equip")
	Profile.touch()
	Profile.save_game()
func _buy() -> void:
	var was := Profile.rank(sel)
	if Profile.buy_node(sel):
		Audio.ui("unlock" if was == 0 else "claim")
		Profile.save_game()
		if was == 0 and DB.tree[sel].get("t", "") == "skill":
			Game.open("unlock", {"id": sel})
	else:
		Audio.ui("deny")
func _reset() -> void:
	Game.open("confirm", {"title": DB.u("reset_tree"), "text": DB.u("reset_tree_q"), "node": UI.cost({"gold": Profile.reset_cost()}), "cb": func(): Audio.ui("upgrade" if Profile.reset_tree() else "deny"); Profile.save_game()})
func _load() -> Control:
	var h := UI.hbox([UI.label(DB.u("loadout"), 22, UI.GOLD, true)], 14)
	for a in ["attack", "skill1", "skill2", "skill3", "ult", "dodge"]:
		var id: String = {"attack": "attack", "dodge": "dodge", "ult": Profile.d.ult}.get(a, "")
		if a.begins_with("skill"):
			id = Profile.d.load[int(a[5]) - 1]
		var n := DB.u("base_" + id) if id in ["attack", "dodge"] else (DB.tx(DB.skills[id].n) if id != "" else DB.u("empty"))
		h.add_child(UI.hbox([UI.img("skills/" + id if id != "" else "slot", 50), UI.vbox([UI.label(Hub.label(a) if Hub.dev != "touch" else "", 15, UI.DIM), UI.label(n, 17, UI.TXT)], 0)], 7))
	return h
