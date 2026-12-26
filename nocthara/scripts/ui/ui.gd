class_name UI
## Stile condiviso: tema, caratteri, colori e piccoli costruttori di controlli.
const GOLD := Color("d6bc8c")
const TXT := Color("d9d3df")
const DIM := Color("8f879c")
const VIO := Color("a77bff")
const RED := Color("e0444a")
const GRN := Color("6fd06a")
static var _b: Font
static var _t: Font
static var _th: Theme
static var _tex := {}
static func clear_cache() -> void:
	_tex.clear()
	_th = null
	_b = null
	_t = null

static func body() -> Font:
	return ThemeDB.fallback_font
static func bold() -> Font:
	if not _b:
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = .7
		_b = f
	return _b
static func title() -> Font:
	if not _t:
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/nocthara.ttf")
		f.spacing_glyph = 2
		f.fallbacks = [ThemeDB.fallback_font]
		_t = f
	return _t
static func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		var p := "res://assets/ui/%s.png" % n
		_tex[n] = load(p) if ResourceLoader.exists(p) else null
	return _tex[n]
static func fs(n: int) -> int:
	return int(n * Settings.v.text)

static func box(n: String, m: int, pad := -1.0, mod := Color.WHITE) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex(n)
	s.set_texture_margin_all(m)
	s.set_content_margin_all(pad if pad >= 0 else m)
	s.modulate_color = mod
	return s
static func flat(c: Color, r := 3, pad := 6.0, b := 0, bc := Color.WHITE) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(pad)
	s.set_border_width_all(b)
	s.border_color = bc
	return s

static func theme(rebuild := false) -> Theme:
	if _th and not rebuild:
		return _th
	var t := Theme.new()
	var hc: bool = Settings.v.contrast
	t.default_font = body()
	t.default_font_size = fs(21)
	for k in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", k, box("btn", 18, 13))
		t.set_stylebox("hover", k, box("btn_h", 18, 13))
		t.set_stylebox("pressed", k, box("btn_p", 18, 13))
		t.set_stylebox("disabled", k, box("btn_d", 18, 13, Color(1, 1, 1, .7)))
		t.set_stylebox("focus", k, flat(Color(0, 0, 0, 0), 6, 13, 2, GOLD))
		t.set_color("font_color", k, Color.WHITE if hc else TXT)
		t.set_color("font_hover_color", k, Color("fff3d6"))
		t.set_color("font_focus_color", k, Color("fff3d6"))
		t.set_color("font_pressed_color", k, VIO.lightened(.4))
		t.set_color("font_disabled_color", k, Color(DIM, .7))
		t.set_font("font", k, title())
		t.set_font_size("font_size", k, fs(24))
	t.set_color("font_color", "Label", Color.WHITE if hc else TXT)
	t.set_color("default_color", "RichTextLabel", Color.WHITE if hc else TXT)
	for k in ["normal", "bold"]:
		t.set_font_size(k + "_font_size", "RichTextLabel", fs(20))
	t.set_font("bold_font", "RichTextLabel", bold())
	t.set_stylebox("panel", "PanelContainer", box("panel", 44, 26))
	t.set_stylebox("panel", "TooltipPanel", box("tip", 14, 14))
	t.set_stylebox("panel", "PopupMenu", box("tip", 14, 14))
	t.set_font_size("font_size", "PopupMenu", fs(21))
	t.set_stylebox("hover", "PopupMenu", flat(Color(.35, .2, .6, .5)))
	t.set_stylebox("focus", "ScrollContainer", StyleBoxEmpty.new())
	var g := flat(Color(GOLD, .55), 4, 0)
	g.content_margin_left = 5
	g.content_margin_right = 5
	for k in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", k, flat(Color(0, 0, 0, .35), 4, 3))
		t.set_stylebox("grabber", k, g)
		t.set_stylebox("grabber_highlight", k, flat(GOLD, 4, 5))
		t.set_stylebox("grabber_pressed", k, flat(VIO, 4, 5))
	t.set_stylebox("slider", "HSlider", flat(Color(.02, .015, .03, .9), 4, 5, 1, Color(GOLD, .5)))
	t.set_stylebox("grabber_area", "HSlider", flat(VIO.darkened(.25), 4, 5))
	t.set_stylebox("grabber_area_highlight", "HSlider", flat(VIO, 4, 5))
	t.set_stylebox("focus", "HSlider", flat(Color(0, 0, 0, 0), 6, 5, 2, GOLD))
	t.set_stylebox("background", "ProgressBar", flat(Color(.02, .015, .03, .9), 4, 3, 1, Color(GOLD, .4)))
	t.set_stylebox("fill", "ProgressBar", flat(VIO.darkened(.2), 3, 3))
	t.set_font_size("font_size", "ProgressBar", fs(16))
	t.set_constant("separation", "HBoxContainer", 12)
	t.set_constant("separation", "VBoxContainer", 10)
	for on in [false, true]:
		var im := Image.create_empty(34, 34, false, Image.FORMAT_RGBA8)
		im.fill(Color(GOLD, .85))
		im.fill_rect(Rect2i(2, 2, 30, 30), Color(.03, .02, .05))
		if on:
			var c: Image = tex("s_check").get_image()
			c.convert(Image.FORMAT_RGBA8)
			c.clear_mipmaps()
			c.resize(26, 26, Image.INTERPOLATE_LANCZOS)
			im.fill_rect(Rect2i(2, 2, 30, 30), VIO.darkened(.35))
			im.blend_rect(c, Rect2i(0, 0, 26, 26), Vector2i(4, 4))
		t.set_icon("checked" if on else "unchecked", "CheckBox", ImageTexture.create_from_image(im))
	t.set_constant("h_separation", "CheckBox", 12)
	t.set_font("font", "CheckBox", body())
	t.set_font_size("font_size", "CheckBox", fs(20))
	for k in ["normal", "hover", "pressed", "hover_pressed"]:
		t.set_stylebox(k, "CheckBox", flat(Color(.3, .2, .5, .16 if "hover" in k else 0.0), 4, 6))
	for k in ["normal", "hover", "pressed", "disabled"]:
		var b := t.get_stylebox(k, "OptionButton").duplicate()
		b.content_margin_left = 20
		b.content_margin_right = 20
		t.set_stylebox(k, "OptionButton", b)
	_th = t
	return t

static func label(s: String, size := 21, col := TXT, ttl := false, wrap := false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", fs(size))
	l.add_theme_color_override("font_color", col)
	if ttl:
		l.add_theme_font_override("font", title())
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
static func rich(s: String, size := 20) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.text = s
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in ["normal", "bold"]:
		l.add_theme_font_size_override(k + "_font_size", fs(size))
	return l
static func button(s: String, cb: Callable, w := 0, size := 24, icon := "") -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(w, 58 if Settings.mobile else 50)
	b.add_theme_font_size_override("font_size", fs(size))
	if icon != "":
		b.icon = tex(icon)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 30)
	b.pressed.connect(func(): Audio.ui("click"); cb.call())
	b.mouse_entered.connect(func(): if not b.disabled: Audio.ui("hover", -8))
	b.focus_entered.connect(func(): if Hub.dev == "pad": Audio.ui("hover", -8))
	return b
static func img(n: String, s: float, mod := Color.WHITE) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(n)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(s, s)
	r.modulate = mod
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
static func hbox(a := [], sep := 12) -> HBoxContainer:
	return _fill(HBoxContainer.new(), a, sep)
static func vbox(a := [], sep := 10) -> VBoxContainer:
	return _fill(VBoxContainer.new(), a, sep)
static func _fill(b: BoxContainer, a: Array, sep: int) -> BoxContainer:
	b.add_theme_constant_override("separation", sep)
	for c in a:
		b.add_child(c)
	return b
static func panel(c: Control, style := "panel", pad := 26.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(style, 44 if style == "panel" else 14, pad))
	p.add_child(c)
	return p
static func scroll(c: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.follow_focus = true
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(c)
	return s
static func grow(c: Control, h := true, v := false, ratio := 1.0) -> Control:
	if h:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if v:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = ratio
	return c
static func sep() -> TextureRect:
	var r := img("sep", 0)
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = Vector2(0, 22)
	return r
static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
static func hexc(c: Color) -> String:
	return c.to_html(false)

## Icona + testo della valuta o di un costo. Rosso se non bastano le risorse.
static func cost(c: Dictionary, check := true) -> HBoxContainer:
	var h := hbox([], 6)
	for k in c:
		var have: int = Profile.d.gold if k == "gold" else Profile.d.mats.get(k, 0)
		h.add_child(img("items/gold" if k == "gold" else "items/mat_" + k, 30))
		h.add_child(label(DB.num(c[k]), 20, RED if check and have < c[k] else TXT))
	return h
static func reward(r: Dictionary) -> HBoxContainer:
	var h := hbox([], 6)
	for k in r:
		h.add_child(img({"gold": "items/gold", "xp": "s_star"}.get(k, "items/mat_" + k), 28))
		h.add_child(label(DB.num(r[k]) + (" XP" if k == "xp" else ""), 19, GOLD))
	return h
static func item_icon(it: Dictionary) -> Texture2D:
	return tex("items/dagger%d" % (int(it.rar) + 1)) if it.slot in ["weapon", "offhand"] else tex("items/" + it.slot)
static func slot_icon(s: String) -> Texture2D:
	return tex("items/dagger1") if s in ["weapon", "offhand"] else tex("items/" + Items.slot_base(s))

## Scheda descrittiva di un oggetto, con confronto rispetto a quello indossato.
static func item_card(it: Dictionary, compare := true) -> VBoxContainer:
	var v := vbox([], 5)
	var c := Items.color(it)
	var n := label(Items.name(it), 27, c, true, true)
	v.add_child(n)
	v.add_child(label("%s · %s · %s %d" % [DB.tx(DB.items.rar[int(it.rar)].n), DB.tx(DB.items.slots[it.slot].n), DB.u("lv"), it.lv], 18, DIM))
	var eq = Profile.d.equip.get(it.slot)
	if it.slot == "ring1" and Profile.d.equip.has("ring2") and (not eq or Items.power(Profile.d.equip.ring2) < Items.power(eq)):
		eq = Profile.d.equip.ring2
	var worn: bool = eq is Dictionary and eq == it
	for k in Profile.d.equip:
		if Profile.d.equip[k].id == it.id:
			worn = true
	var dp := Items.power(it) - (Items.power(eq) if eq else 0.0)
	var h := hbox([label("%s %d" % [DB.u("power"), Items.power(it)], 22, GOLD)], 8)
	if compare and not worn and absf(dp) >= .5:
		h.add_child(label(("▲ +%d" if dp > 0 else "▼ %d") % dp, 21, GRN if dp > 0 else RED))
	if it.lock:
		h.add_child(img("s_lock", 20, GOLD))
	if worn:
		h.add_child(label(DB.u("equipped"), 18, VIO))
	v.add_child(h)
	v.add_child(sep())
	var a := Items.stats(it)
	var b := Items.stats(eq) if eq and compare and not worn else {}
	var keys := a.keys()
	for k in b:
		if not k in keys:
			keys.append(k)
	for k in keys:
		var x: float = a.get(k, 0.0)
		var s := "[color=#%s]+%s[/color]  %s" % [hexc(TXT.lightened(.3)), DB.fmt(k, x), DB.stat_name(k)]
		if compare and not worn and eq:
			var d: float = x - b.get(k, 0.0)
			if absf(d) > .0005:
				s += "   [color=#%s]%s%s[/color]" % [hexc(GRN if d > 0 else RED), "+" if d > 0 else "-", DB.fmt(k, absf(d))]
		if x == 0:
			s = s.replace("+0 ", "— ").replace("+0% ", "— ")
		v.add_child(rich(s, 19))
	if it.leg != "":
		var L: Dictionary = DB.items.leg[it.leg]
		v.add_child(sep())
		v.add_child(rich("[color=#%s]◆ %s[/color]" % [hexc(c), DB.tx(L.d)], 19))
	v.add_child(rich("[i][color=#%s]«%s»[/color][/i]" % [hexc(DIM), DB.tx(DB.items.flavor[int(it.fl)])], 17))
	if Items.req_level(it) > Profile.d.lv:
		v.add_child(label("%s %d" % [DB.u("req_lv"), Items.req_level(it)], 18, RED))
	return v
