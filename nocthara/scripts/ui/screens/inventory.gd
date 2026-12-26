extends Screen
## Inventario ed equipaggiamento: anteprima 3D, statistiche, confronto, ordinamento, filtri, vendita, smontaggio.
const SORTS := ["power", "rar", "level", "slot", "new"]
const L_SLOTS := ["hood", "armor", "gloves", "pants", "boots"]
const R_SLOTS := ["cloak", "amulet", "ring1", "ring2"]
static var sort := "power"
static var filt := "all"
var sel := {}
var sel_eq := ""
var view: SubViewportContainer
var rig: Rig
var tab := "stats"
func _init() -> void:
	key = "inventory"
func build() -> void:
	var row := UI.grow(UI.hbox([], 18), true, true)
	body.add_child(row)
	row.add_child(UI.grow(_left(), true, true, 1.0))
	row.add_child(UI.grow(_mid(), true, true, 1.15))
	row.add_child(UI.grow(_right(), true, true, .85))
	for it in Profile.d.inv:
		it.new = false

func _left() -> Control:
	var v := UI.vbox([], 8)
	var h := UI.grow(UI.hbox([], 8), true, true)
	var a := UI.vbox([], 6)
	var b := UI.vbox([], 6)
	for s in L_SLOTS:
		a.add_child(_eq(s))
	for s in R_SLOTS:
		b.add_child(_eq(s))
	h.add_child(a)
	if not is_instance_valid(view):
		_make_view()
	if view.get_parent():
		view.get_parent().remove_child(view)
	h.add_child(UI.grow(view, true, true))
	h.add_child(b)
	Player.look_from_equip(rig)
	v.add_child(h)
	var w := UI.hbox([_eq("weapon"), _eq("offhand")], 14)
	w.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(w)
	v.add_child(UI.label("%s %d   ·   %s %s" % [DB.u("lv"), Profile.d.lv, DB.u("power"), DB.num(Profile.power())], 25, UI.GOLD, true))
	(v.get_child(-1) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return UI.panel(v, "panel_flat", 14)

func _eq(s: String) -> ItemSlot:
	var c := ItemSlot.new(Profile.d.equip.get(s, {}), s, 92)
	c.sel = sel_eq == s
	c.picked.connect(func(it): sel = it; sel_eq = s; filt = Items.slot_base(s) if it.is_empty() else filt; _mark())
	c.quick.connect(func(_i): if Profile.unequip(s): Audio.ui("equip"))
	return c

func _make_view() -> void:
	view = SubViewportContainer.new()
	view.stretch = true
	view.mouse_filter = MOUSE_FILTER_PASS
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	view.add_child(vp)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0, 0, 0, 0)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(.45, .42, .6)
	e.environment.ambient_light_energy = .9
	e.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	vp.add_child(e)
	for q in [[Vector3(-32, 28, 0), Color(1, .85, .7), 2.0], [Vector3(-18, 165, 0), Color(.55, .35, 1), 2.6], [Vector3(-10, -60, 0), Color(.5, .6, .9), .7]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_color = q[1]
		l.light_energy = q[2]
		vp.add_child(l)
	rig = Rig.make("assassin")
	rig.process_mode = PROCESS_MODE_ALWAYS
	rig.play("menu", 0)
	rig.aria = Vector3(.8, .1, -.2)
	vp.add_child(rig)
	var c := Camera3D.new()
	c.fov = 24
	c.position = Vector3(.02, 1.0, 5.45)
	vp.add_child(c)
	view.gui_input.connect(func(ev): if ev is InputEventMouseMotion and ev.button_mask & 1: rig.rotation.y += ev.relative.x * .012)

func _mid() -> Control:
	var v := UI.vbox([], 8)
	var f := OptionButton.new()
	var opts := ["all"] + ["weapon", "offhand", "hood", "armor", "gloves", "pants", "boots", "cloak", "amulet", "ring1"]
	for o in opts:
		f.add_item(DB.u("f_all") if o == "all" else DB.tx(DB.items.slots[o].n))
	f.selected = opts.find(filt)
	f.item_selected.connect(func(i): filt = opts[i]; _mark())
	var s := OptionButton.new()
	for o in SORTS:
		s.add_item(DB.u("sort_" + o))
	s.selected = SORTS.find(sort)
	s.item_selected.connect(func(i): sort = SORTS[i]; _mark())
	v.add_child(UI.hbox([UI.grow(f), UI.grow(s), UI.label("%d/%d" % [Profile.d.inv.size(), Profile.INV_MAX], 20, UI.DIM)], 8))
	var g := HFlowContainer.new()
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	var L: Array = Profile.d.inv.filter(func(i): return filt == "all" or i.slot == filt)
	var ord: Array = Profile.d.inv.duplicate()
	L.sort_custom(func(a, b):
		match sort:
			"power": return Items.power(a) > Items.power(b)
			"rar": return a.rar > b.rar if a.rar != b.rar else Items.power(a) > Items.power(b)
			"level": return a.lv > b.lv
			"slot": return a.slot < b.slot if a.slot != b.slot else a.rar > b.rar
		return ord.find(a) > ord.find(b))
	for it in L:
		var c := ItemSlot.new(it, "", 86)
		c.sel = not sel.is_empty() and sel.id == it.id
		c.picked.connect(func(i): sel = i; sel_eq = ""; _mark())
		c.quick.connect(func(i): _equip(i))
		g.add_child(c)
	for i in maxi(0, 24 - L.size()):
		g.add_child(ItemSlot.new({}, "", 86))
	v.add_child(UI.scroll(g))
	var bulk := UI.hbox([UI.grow(UI.button(DB.u("sell_low"), _bulk.bind(false), 0, 19)), UI.grow(UI.button(DB.u("scrap_low"), _bulk.bind(true), 0, 19))], 8)
	v.add_child(bulk)
	return UI.panel(v, "panel_flat", 14)

func _bulk(scr: bool) -> void:
	var L: Array = Profile.d.inv.filter(func(i): return i.rar <= 1 and not i.lock)
	if L.is_empty():
		Audio.ui("deny")
		return
	var tot := {}
	for i in L:
		var c := Items.scrap(i) if scr else {"gold": Items.sell_price(i)}
		for k in c:
			tot[k] = tot.get(k, 0) + c[k]
	Game.open("confirm", {"title": DB.u("scrap_low" if scr else "sell_low"), "text": DB.u("bulk_q") % L.size(), "node": UI.reward(tot), "cb": func():
		for i in L:
			if scr: Profile.scrap(i)
			else: Profile.sell(i)
		Audio.ui("scrap" if scr else "buy")
		sel = {}
		Profile.save_game()})

func _equip(it: Dictionary) -> void:
	if Profile.equip(it):
		Audio.ui("equip")
		sel = {}
		Profile.save_game()
	else:
		Audio.ui("deny")

func _right() -> Control:
	var v := UI.vbox([], 8)
	if sel.is_empty() or (sel_eq == "" and not sel in Profile.d.inv):
		sel = {}
		v.add_child(UI.label(DB.u("stats"), 28, UI.GOLD, true))
		v.add_child(UI.sep())
		var st := Profile.stats()
		var g := UI.vbox([], 5)
		for k in ["atk", "hp", "def", "energy", "crit", "critd", "aspd", "move", "eva", "cdr", "dmg", "backstab", "leech", "hpreg", "enreg", "res", "bleed", "poison_dmg", "gold"]:
			if not st.has(k) or (st[k] is float and st[k] == 0 and k in ["bleed", "poison_dmg", "gold", "leech", "res", "dmg"]):
				continue
			var val: String = DB.fmt(k, st[k]) if k not in ["aspd", "move"] else "%d%%" % roundi(st[k] * 100)
			g.add_child(UI.hbox([UI.grow(UI.label(DB.stat_name(k), 20, UI.TXT)), UI.label(val, 20, UI.GOLD)]))
		v.add_child(UI.scroll(g))
		return UI.panel(v, "panel_flat", 18)
	v.add_child(UI.scroll(UI.item_card(sel)))
	var it := sel
	if sel_eq != "":
		v.add_child(UI.button(DB.u("unequip"), func(): if Profile.unequip(sel_eq): Audio.ui("equip"); sel = {}))
	else:
		var b := UI.button(DB.u("equip"), _equip.bind(it))
		b.disabled = Items.req_level(it) > Profile.d.lv
		v.add_child(b)
	v.add_child(UI.hbox([UI.grow(UI.button(DB.u("upgrade"), func(): Game.open("forge", {"tab": "upgrade", "id": it.id}), 0, 20)), UI.grow(UI.button(DB.u("unlock") if it.lock else DB.u("lock"), func(): it.lock = not it.lock; Profile.touch(), 0, 20))], 8))
	if sel_eq == "":
		var q := func(t: String, r: Dictionary, f: Callable) -> void:
			if it.lock:
				Audio.ui("deny")
				return
			if it.rar >= 2:
				Game.open("confirm", {"title": t, "text": Items.name(it), "node": UI.reward(r), "cb": f})
			else:
				f.call()
		v.add_child(UI.hbox([UI.grow(UI.button("%s  %s" % [DB.u("sell"), DB.num(Items.sell_price(it))], func(): q.call(DB.u("sell"), {"gold": Items.sell_price(it)}, func(): Profile.sell(it); Audio.ui("buy")), 0, 20)), UI.grow(UI.button(DB.u("scrap"), func(): q.call(DB.u("scrap"), Items.scrap(it), func(): Profile.scrap(it); Audio.ui("scrap")), 0, 20))], 8))
	return UI.panel(v, "panel_flat", 18)
