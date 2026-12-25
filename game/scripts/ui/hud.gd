class_name Hud extends CanvasLayer
## HUD di spedizione. Il layout cambia fra PC/gamepad e touch.
var root: Control
var top: Control
var bar: HBoxContainer
var touch: TouchPad
var map: MiniMap
var feed: VBoxContainer
var post: ColorRect
var pbtn: HBoxContainer
var run: Run
var hurt := 0.0
var hp_lag := 1.0
var bossv: Boss = null
var boss_lag := 1.0
var boss_a := 0.0
var card := {}
var ban := {}
var lv_t := 0.0
var icons := []
var plate: TextureRect
var tut: Tutorial
var last_streak := 0
var streak_k := 0.0

func _init(r: Run) -> void:
	run = r
func _ready() -> void:
	layer = 3
	process_mode = PROCESS_MODE_ALWAYS
	var pl := CanvasLayer.new()
	pl.layer = 1
	add_child(pl)
	post = ColorRect.new()
	post.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/post.gdshader")
	post.material = m
	pl.add_child(post)
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UI.theme()
	add_child(root)
	top = Control.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	top.draw.connect(_draw)
	map = MiniMap.new()
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(map)
	plate = UI.img("hud_bar", 0)
	plate.stretch_mode = TextureRect.STRETCH_SCALE
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(plate)
	bar = UI.hbox([], 13)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)
	for a in ["potion1", "potion2", "attack", "skill1", "skill2", "skill3", "ult", "dodge"]:
		var s := SkillIcon.new(a, 74 if a != "ult" else 82)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_child(s)
		icons.append(s)
	touch = TouchPad.new()
	root.add_child(touch)
	feed = UI.vbox([], 6)
	feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(feed)
	pbtn = UI.hbox([], 10)
	for q in [["s_map", func(): Game.open("map")], ["s_bag", func(): Game.open("inventory")], ["s_tree", func(): Game.open("tree")], ["s_pause", func(): Game.open("pause")]]:
		var b := UI.button("", q[1], 64, 24, q[0])
		b.custom_minimum_size = Vector2(66, 66)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.focus_mode = Control.FOCUS_NONE
		pbtn.add_child(b)
	root.add_child(pbtn)
	refresh()
	Profile.updated.connect(refresh)
	Profile.leveled.connect(func(_l): lv_t = 3.2; Audio.ui("levelup"); VFX.burst("level", run.player.center()); VFX.ring(run.player.global_position, 5, Color(1, .8, .4), .8); run.player.heal(1e9))
	Profile.quest_ready.connect(func(q): loot(DB.u("quest_done") + ": " + DB.tx(q.n), UI.GOLD, "s_star"))
	run.player.damaged.connect(func(_a, n): hurt = minf(hurt + n / run.player.max_hp * 3.5 + .2, 1.0))
	Hub.device_changed.connect(func(_d): layout())
	Settings.changed.connect(layout)
	get_viewport().size_changed.connect(layout)
	layout()
	if not Profile.d.tut:
		tut = Tutorial.new(self)
		root.add_child(tut)

func refresh() -> void:
	var L: Array = Profile.d.load
	var ids := ["pot_hp", "pot_en", "attack", L[0], L[1], L[2], Profile.d.ult, "dodge"]
	for i in icons.size():
		icons[i].set_id(ids[i])

func layout() -> void:
	if not is_inside_tree():
		return
	root.theme = UI.theme(true)
	var S := root.get_viewport_rect().size
	var t := Hub.dev == "touch"
	var sf := TouchPad.safe()
	bar.visible = not t
	touch.visible = t
	pbtn.visible = t
	bar.reset_size()
	var bs := bar.get_combined_minimum_size()
	bar.position = Vector2((S.x - bs.x) * .5, S.y - 172)
	plate.visible = not t
	plate.size = Vector2(bs.x + 260, 152)
	plate.position = bar.position + bs * .5 - plate.size * .5
	var ms := 190.0 if t else 230.0
	map.size = Vector2(ms, ms)
	map.position = Vector2(S.x - ms - 58 - sf.z, 52 + sf.y)
	pbtn.reset_size()
	pbtn.position = Vector2(S.x - ms - 122 - sf.z - pbtn.get_combined_minimum_size().x, 18 + sf.y)
	feed.position = Vector2(S.x - 470 - sf.z, 455) if not t else Vector2(sf.x + 20, 230)
	feed.size = Vector2(430, 10)
	var m := post.material as ShaderMaterial
	m.set_shader_parameter("cb", int(Settings.v.cblind))
	m.set_shader_parameter("contrast", 1.18 if Settings.v.contrast else 1.0)

func _process(dt: float) -> void:
	if not is_instance_valid(run) or not run.player:
		return
	var p := run.player
	hurt = move_toward(hurt, 0, dt * 1.6)
	lv_t -= dt
	hp_lag = move_toward(hp_lag, p.hp / p.max_hp, dt * .35) if hp_lag > p.hp / p.max_hp else p.hp / p.max_hp
	boss_a = move_toward(boss_a, 1.0 if is_instance_valid(bossv) and bossv else 0.0, dt * 2)
	for d in [card, ban]:
		if d.size():
			d.t += dt
	var cv := 0.0 if card.size() and card.t < 3.6 else 1.0
	for c in [bar, plate, map, pbtn, touch, feed]:
		c.modulate.a = move_toward(c.modulate.a, cv, dt * 3)
	var m := post.material as ShaderMaterial
	m.set_shader_parameter("hurt", hurt * (.5 if Settings.v.flash else 1.0))
	m.set_shader_parameter("low", (1.0 - smoothstep(.12, .35, p.hp / p.max_hp)) * (.4 if Settings.v.flash else 1.0) if not p.dead else 0.0)
	m.set_shader_parameter("stealth", move_toward(m.get_shader_parameter("stealth") if m.get_shader_parameter("stealth") else 0.0, 1.0 if p.hidden() else 0.0, dt * 4))
	var bl := Vector2.ZERO
	if Settings.v.mblur and p.velocity.length() > 12:
		bl = Vector2(p.velocity.x, p.velocity.z).rotated(Hub.CAM_YAW) * .0007
	m.set_shader_parameter("blur", bl)
	if p.streak > last_streak:
		streak_k = 1.0
	last_streak = p.streak
	streak_k = move_toward(streak_k, 0, dt * 5)
	top.queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if get_tree().paused or run.over:
		return
	for q in [["pause", "pause"], ["map", "map"], ["inventory", "inventory"], ["character", "inventory"], ["tree", "tree"]]:
		if e.is_action_pressed(q[0]) and run.player.control:
			Game.open(q[1])
			get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed("minimap"):
		map.visible = not map.visible

# ---------------------------------------------------------------- disegno
func tx(p: Vector2, s: String, z: int, c: Color, al := 0, f: Font = null, ol := 5) -> float:
	if not f:
		f = UI.bold()
	z = UI.fs(z)
	var w := f.get_string_size(s, 0, -1, z).x
	var q := p - Vector2(w * .5 * al, 0)
	top.draw_string_outline(f, q, s, 0, -1, z, ol, Color(0, 0, 0, .75 * c.a))
	top.draw_string(f, q, s, 0, -1, z, c)
	return w
func gauge(r: Rect2, k: float, lag: float, a: Color, b: Color, al := 1.0) -> void:
	# lama appuntita: china, filo d'argento, incavo scuro, riempimento a due toni
	var sh := func(q: Rect2, x: float) -> PackedVector2Array:
		var c := q.size.y * .62
		var w := q.size.x * clampf(x, 0, 1)
		var e := q.position + Vector2(maxf(w, c + 1), 0)
		return PackedVector2Array([q.position, e + Vector2(-c, 0), e + Vector2(0, q.size.y * .5), e + Vector2(-c, q.size.y), q.position + Vector2(0, q.size.y)])
	top.draw_colored_polygon(sh.call(r.grow_individual(8, 7, 14, 7), 1), Color(.03, .015, .055, .95 * al))
	top.draw_colored_polygon(sh.call(r.grow_individual(6, 5, 10, 5), 1), Color(.60, .58, .74, al))
	top.draw_colored_polygon(sh.call(Rect2(r.position + Vector2(-6, r.size.y * .5), Vector2(r.size.x + 9, r.size.y * .5 + 5)), 1), Color(.30, .27, .42, al))
	top.draw_colored_polygon(sh.call(r.grow_individual(2, 2, 4, 2), 1), Color(.05, .03, .08, al))
	if lag > k + .002:
		top.draw_colored_polygon(sh.call(r, lag), Color(1, .85, .6, .6 * al))
	if k > .008:
		var q: PackedVector2Array = sh.call(r, k)
		top.draw_colored_polygon(q, Color(a, al))
		var hb := sh.call(Rect2(r.position + Vector2(0, r.size.y * .58), Vector2(r.size.x * k - r.size.y * .1, r.size.y * .42)), 1) as PackedVector2Array
		if r.size.x * k > r.size.y * 1.2:
			top.draw_colored_polygon(hb, Color(b.darkened(.25), .55 * al))
			top.draw_line(q[0] + Vector2(3, r.size.y * .22), q[1] + Vector2(-2, r.size.y * .22), Color(1, 1, 1, .42 * al), maxf(r.size.y * .12, 1.5))

func _draw() -> void:
	if not is_instance_valid(run) or not run.player:
		return
	var S := top.size
	var p := run.player
	var t := Hub.dev == "touch"
	var sf := TouchPad.safe()
	var o := Vector2(34 + sf.x, 30 + sf.y)
	var cine: float = clampf(card.t * 2.5, 0, 1) if card.size() and card.t < 3.4 else (clampf(1 - (card.t - 3.4) * 2.5, 0, 1) if card.size() else 0.0)
	# ritratto, vita, energia
	var w := 330.0 if not t else 300.0
	gauge(Rect2(o + Vector2(112, 22), Vector2(w, 27)), p.hp / p.max_hp, hp_lag, Color(.90, .12, .16), Color(.45, .03, .09))
	gauge(Rect2(o + Vector2(116, 66), Vector2(w * .84, 17)), p.energy / p.s.energy, 0, Color(.60, .26, 1), Color(.28, .08, .62))
	top.draw_circle(o + Vector2(58, 58), 50, Color(.09, .06, .15))
	top.draw_texture_rect(UI.tex("portrait"), Rect2(o + Vector2(8, 8), Vector2(100, 100)), false, Color.WHITE.lerp(Color(1, .35, .35), hurt * .8))
	top.draw_texture_rect(UI.tex("hud_portrait"), Rect2(o + Vector2(58, 58) - Vector2(78, 78), Vector2(156, 156)), false)
	top.draw_texture_rect(UI.tex("hud_level"), Rect2(o + Vector2(58 - 37, 94), Vector2(74, 46)), false)
	tx(o + Vector2(58, 124), str(p.lv), 21, UI.GOLD.lightened(.3), 1, UI.title(), 4)
	tx(o + Vector2(112 + w * .5, 43), "%s / %s" % [DB.num(maxf(p.hp, 0)), DB.num(p.max_hp)], 18, Color.WHITE, 1, null, 5)
	tx(o + Vector2(116 + w * .42, 80), "%d / %d" % [int(p.energy), int(p.s.energy)], 14, Color(.95, .9, 1), 1, null, 4)
	var x := o.x + 122
	for i in p.dodge_n:
		top.draw_texture_rect(UI.tex("s_moon"), Rect2(x + i * 20, o.y + 94, 16, 16), false, Color(.7, .8, 1))
	x += 20 * p.max_dash() + 8
	for k in p.buffs:
		var b: Dictionary = p.buffs[k]
		var c: Color = {"fury": UI.RED, "haste": Color(.4, .9, 1), "ward": Color(.95, .8, .4), "luck": UI.GRN, "vigor": UI.VIO}.get(k, UI.VIO)
		top.draw_rect(Rect2(x, o.y + 94, 6, 18), Color(c, .3))
		top.draw_rect(Rect2(x, o.y + 112 - 18 * b.t / b.max, 6, 18 * b.t / b.max), c)
		x += 14 + tx(Vector2(x + 10, o.y + 109), DB.u("buff_" + k), 15, c, 0, null, 3)
	for k in p.st:
		x += 14 + tx(Vector2(x, o.y + 109), DB.u("st_" + k), 15, Color(1, .5, .4), 0, null, 3)
	if cine > .02:
		_cine(S, cine)
		return
	# colonna destra
	var ms := map.size.x
	var rx := map.position.x + ms * .5
	var y := map.position.y + (ms + 40 if map.visible else 10.0)
	top.draw_texture_rect(UI.tex("hud_title"), Rect2(rx - 178, y - 6, 356, 52), false)
	tx(Vector2(rx, y + 27), DB.tx(DB.dungeons[run.theme].n) + ((" · " + DB.u("floor") + " %d" % run.cfg.floor) if run.cfg.get("endless", false) else ""), 19, UI.GOLD.lightened(.2), 1, UI.title())
	tx(Vector2(rx, y + 62), DB.u(run.objective), 17, UI.TXT, 1)
	y += 32
	var gs := DB.num(Profile.d.gold)
	var gw := UI.bold().get_string_size(gs, 0, -1, UI.fs(19)).x
	top.draw_texture_rect(UI.tex("items/gold"), Rect2(rx - gw * .5 - 32, y + 38, 28, 28), false)
	tx(Vector2(rx - gw * .5 + 2, y + 59), gs, 19, UI.GOLD)
	# esperienza
	var need := float(DB.xp_need(p.lv))
	var xw := minf(S.x * (.44 if not t else .24), 860)
	var xr := Rect2(S.x * .5 - xw * .5, S.y - 27 - sf.w, xw, 24)
	top.draw_texture_rect(UI.tex("hud_xp"), xr, false)
	var xi := Rect2(xr.position + Vector2(xw * .022, 8.5), Vector2(xw * .956 * clampf(Profile.d.xp / need, 0, 1), 7))
	top.draw_rect(xi, Color(.72, .40, 1))
	top.draw_rect(Rect2(xi.position + Vector2(0, 1), Vector2(xi.size.x, 2)), Color(1, .9, 1, .55))
	var lt := DB.u("lv_short") % p.lv
	top.draw_texture_rect(UI.tex("hud_level"), Rect2(xr.position.x - 66, xr.position.y - 11, 78, 46), false)
	tx(Vector2(xr.position.x - 27, xr.position.y + 18), lt, 15, UI.GOLD.lightened(.3), 1, null, 4)
	if not t:
		tx(Vector2(S.x * .5, xr.position.y + 18), "%s / %s XP" % [DB.num(Profile.d.xp), DB.num(need)], 14, Color(.95, .92, 1), 1, null, 5)
	if Profile.d.sp > 0:
		tx(Vector2(S.x * .5, S.y - 208) if not t else Vector2(S.x * .5, S.y - 34), DB.u("sp_avail") % [Profile.d.sp, Hub.label("tree")] if not t else DB.u("sp_avail_t") % Profile.d.sp, 17, UI.VIO.lightened(.2), 1)
	# serie di colpi
	if p.streak >= 5:
		var sx := S.x * .5 + (560.0 if not t else -430.0)
		var sy := S.y * .30 if t else S.y - 200.0
		tx(Vector2(sx, sy), "%d" % p.streak, 34 + int(streak_k * 14), Color(1, .85, .5, clampf(p.streak_t, 0, 1)), 1, UI.title())
		tx(Vector2(sx, sy + 20), DB.u("streak"), 15, Color(1, .9, .75, clampf(p.streak_t, 0, 1)), 1)
	# frenesia: quattro tacche che si accendono con il ritmo dello scontro
	if p.fz > 1:
		var fx := S.x * .5 + (560.0 if not t else -430.0)
		var fy := (S.y * .30 if t else S.y - 200.0) + 32
		var fa := clampf(p.fz / 8.0, 0, 1)
		var pul := .75 + .25 * sin(Time.get_ticks_msec() * .012) if p.tier == 4 else 1.0
		var T: Array = DB.bal.frenzy.tiers
		for i in 4:
			var a0: float = T[i - 1] if i else 0.0
			var r := Rect2(fx - 86 + i * 44, fy, 40, 7)
			top.draw_rect(r.grow(2), Color(0, 0, 0, .7 * fa))
			top.draw_rect(Rect2(r.position, Vector2(40 * clampf((p.fz - a0) / (T[i] - a0), 0, 1), 7)), Color(.45, .2, .85).lerp(Color(.95, .8, 1), i / 3.0) * Color(pul, pul, pul, fa))
		if p.tier > 0:
			tx(Vector2(fx, fy + 27), DB.u("frenzy") if p.tier == 4 else DB.u("tier_%d" % p.tier), 16 + p.tier, Color(.85, .65, 1, fa), 1, UI.title())
	# interazione
	if run.near and p.control and p.act.is_empty():
		var q := run.cam.unproject_position(run.near.global_position + Vector3(0, 1.9, 0))
		var s := run.near.label()
		if not t:
			s = "[%s]  %s" % [Hub.label("interact"), s]
		var iw := UI.bold().get_string_size(s, 0, -1, UI.fs(21)).x
		top.draw_texture_rect(UI.tex("ribbon"), Rect2(q - Vector2(iw * .5 + 70, 26), Vector2(iw + 140, 42)), false)
		tx(q + Vector2(0, 3), s, 21, UI.GOLD.lightened(.3), 1)
	_danger(S)
	# boss
	if boss_a > 0 and is_instance_valid(bossv):
		var bw := minf(S.x * .44, 860)
		var bx := S.x * .5 - bw * .5
		var k := clampf(bossv.hp / bossv.max_hp, 0, 1)
		boss_lag = move_toward(boss_lag, k, get_process_delta_time() * .2) if boss_lag > k else k
		var by := 72.0 + sf.y
		gauge(Rect2(bx, by, bw, 20), k, boss_lag, bossv.col.lerp(Color(.8, .1, .1), .55), Color(.25, .02, .06), boss_a)
		for f in bossv.D.phases:
			if f < 1:
				top.draw_line(Vector2(bx + bw * f, by - 3), Vector2(bx + bw * f, by + 23), Color(UI.GOLD, boss_a), 2)
		tx(Vector2(S.x * .5, by - 14), DB.tx(bossv.D.n), 30, Color(UI.GOLD, boss_a), 1, UI.title())
	# striscione
	if ban.size() and ban.t < 2.6:
		var a := smoothstep(0, .25, ban.t) * (1 - smoothstep(2.1, 2.6, ban.t))
		var by := S.y * (.24 if tut == null else .31)
		top.draw_texture_rect(UI.tex("ribbon"), Rect2(S.x * .5 - 520, by - 46, 1040, 78), false, Color(1, 1, 1, a))
		tx(Vector2(S.x * .5, by + 6), ban.s, 36, Color((ban.c as Color).lightened(.35), a), 1, UI.title())
	if lv_t > 0:
		var a := clampf(lv_t, 0, 1) * smoothstep(3.2, 2.9, lv_t)
		var by := S.y * .36
		top.draw_texture_rect(UI.tex("ribbon"), Rect2(S.x * .5 - 420, by - 62, 840, 118), false, Color(1, 1, 1, a))
		tx(Vector2(S.x * .5, by - 2), DB.u("level_up") % p.lv, 52, Color(UI.GOLD.lightened(.2), a), 1, UI.title())
		tx(Vector2(S.x * .5, by + 34), DB.u("level_up2"), 20, Color(UI.TXT, a), 1)

func _cine(S: Vector2, cine: float) -> void:  ## presentazione del boss
	if true:
		var hh := S.y * .12 * smoothstep(0, 1, cine)
		top.draw_rect(Rect2(0, 0, S.x, hh), Color.BLACK)
		top.draw_rect(Rect2(0, S.y - hh, S.x, hh), Color.BLACK)
		var a := smoothstep(.9, 1.5, card.t) * cine
		tx(Vector2(S.x * .5, S.y * .72), DB.tx(card.b.n), 66, Color(UI.GOLD.lightened(.15), a), 1, UI.title(), 12)
		tx(Vector2(S.x * .5, S.y * .72 + 38), DB.tx(card.b.t), 24, Color(UI.TXT, a), 1)
		tx(Vector2(S.x * .5, S.y * .72 + 84), "«%s»" % DB.tx(card.b.say), 22, Color(.8, .7, .95, a), 1)

func _danger(S: Vector2) -> void:  ## frecce rosse per gli attacchi in arrivo da fuori schermo
	for e in run.enemies:
		if e.dead or e.state != Enemy.S.ATTACK:
			continue
		var q := run.cam.unproject_position(e.global_position + Vector3.UP)
		if Rect2(Vector2.ZERO, S).grow(-10).has_point(q):
			continue
		var d := (q - S * .5).normalized()
		var k := minf((S.x * .5 - 60) / maxf(absf(d.x), .001), (S.y * .5 - 60) / maxf(absf(d.y), .001))
		top.draw_set_transform(S * .5 + d * k, d.angle() + PI / 2)
		top.draw_texture_rect(UI.tex("s_up"), Rect2(-17, -17, 34, 34), false, Color(1, .2, .1, .6 + .4 * sin(Time.get_ticks_msec() * .02)))
	top.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- chiamate dalla spedizione
func loot(s: String, c: Color, ic := "") -> void:
	var l := UI.label(s, 20, c)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, .8))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if Hub.dev == "touch" else HORIZONTAL_ALIGNMENT_RIGHT
	feed.add_child(l)
	if feed.get_child_count() > 7:
		feed.get_child(0).free()
	var tw := l.create_tween()
	l.modulate.a = 0
	tw.tween_property(l, "modulate:a", 1.0, .15)
	tw.tween_interval(3.2 if ic == "" else 5.0)
	tw.tween_property(l, "modulate:a", 0.0, .5)
	tw.tween_callback(l.queue_free)
	if ic != "":
		Audio.ui("claim")
func banner(s: String, c: Color) -> void:
	ban = {"s": s, "c": c, "t": 0.0}
func boss_card(b: Boss) -> void:
	card = {"b": b.D, "t": 0.0}
func boss_bar(b: Boss) -> void:
	bossv = b
	boss_lag = 1.0
