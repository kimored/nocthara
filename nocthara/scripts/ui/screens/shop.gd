extends Screen
## Mercante: fiale, materiali e offerte legate ai progressi (si rinnovano a ogni spedizione completata).
var tab := "goods"
func _init() -> void:
	key = "shop"
func _pick_tab(t: String) -> void:
	tab = t
	_mark()
func _unhandled_input(e: InputEvent) -> void:
	super(e)
	_shortcut(["goods", "offers", "services"], tab, e, _pick_tab)
static func stock() -> Dictionary:
	var tot := 0
	for k in Profile.d.clears:
		tot += int(Profile.d.clears[k])
	var tag := "%d_%d" % [tot, int(Profile.d.lv) / 2]
	if Profile.d.shop.get("tag", "") != tag:
		var L := []
		for i in 8:
			L.append(Items.make(int(Profile.d.lv) + randi() % 2, Items.roll_rarity(1.6 + tot * .03, 1 if i < 5 else 2)))
		Profile.d.shop = {"tag": tag, "items": L}
	return Profile.d.shop
func build() -> void:
	if args.has("tab"):
		tab = args.tab
		args = {}
	body.add_child(tabs(["goods", "offers", "services"], tab, _pick_tab))
	if tab == "goods":
		var g := UI.vbox([], 10)
		for k in DB.bal.potions:
			var P: Dictionary = DB.bal.potions[k]
			g.add_child(_line("items/pot_" + k, DB.tx(P.n), DB.tx(P.d) + "   (%d/%d)" % [Profile.d.pot[k], P.max], {"gold": int(P.p * pow(1.045, Profile.d.lv - 1))}, Profile.d.pot[k] < P.max, func(): Profile.d.pot[k] += 1))
		for k in ["iron", "silk", "essence"]:
			g.add_child(_line("items/mat_" + k, DB.tx(DB.bal.mats[k].n), DB.u("mat_" + k), {"gold": int(DB.bal.mats[k].p * pow(1.04, Profile.d.lv - 1))}, true, func(): Profile.d.mats[k] += 1))
		body.add_child(UI.scroll(g))
	elif tab == "offers":
		body.add_child(UI.label(DB.u("offers_note"), 19, UI.DIM))
		var g := HFlowContainer.new()
		for q in ["h_separation", "v_separation"]:
			g.add_theme_constant_override(q, 14)
		for it in stock().items:
			var v := UI.vbox([UI.item_card(it)], 8)
			v.custom_minimum_size.x = 390
			var c := {"gold": Items.buy_price(it)}
			var b := UI.button(DB.u("buy"), func():
				if Profile.d.inv.size() >= Profile.INV_MAX: Game.note(DB.u("bag_full"), UI.RED); Audio.ui("deny")
				else: Game.open("confirm", {"title": DB.u("buy"), "text": Items.name(it), "node": UI.cost(c), "cb": func(): if Profile.pay(c): Profile.d.shop.items.erase(it); Profile.add_item(it); Audio.ui("buy"); Profile.save_game()}), 0, 21)
			b.disabled = not Profile.can_pay(c)
			v.add_child(UI.cost(c))
			v.add_child(b)
			g.add_child(UI.panel(v, "panel_flat", 18))
		body.add_child(UI.scroll(g))
	else:
		var g := UI.vbox([], 10)
		g.add_child(_line("s_tree", DB.u("reset_tree"), DB.u("reset_tree_q"), {"gold": Profile.reset_cost()}, Profile.branch_points(0) + Profile.branch_points(1) + Profile.branch_points(2) > 3, func(): Profile.d.gold += Profile.reset_cost(); Profile.reset_tree()))
		g.add_child(_line("s_scroll", DB.u("restock"), DB.u("restock_d"), {"gold": int(120 * pow(1.06, Profile.d.lv - 1))}, true, func(): Profile.d.shop = {}; stock()))
		g.add_child(UI.button(DB.u("forge"), func(): Game.open("forge"), 300))
		g.add_child(UI.button(DB.u("sell_items"), func(): Game.open("inventory"), 300))
		body.add_child(UI.scroll(g))
func _line(ic: String, n: String, d: String, c: Dictionary, ok: bool, f: Callable) -> Control:
	var b := UI.button(DB.u("buy"), func():
		if Profile.pay(c): f.call(); Audio.ui("buy"); Profile.touch(); Profile.save_game()
		else: Audio.ui("deny"), 170, 21)
	b.disabled = not ok or not Profile.can_pay(c)
	return UI.panel(UI.hbox([UI.img(ic, 66), UI.grow(UI.vbox([UI.label(n, 25, UI.GOLD, true), UI.label(d, 19, UI.TXT, false, true)], 2)), UI.cost(c), b], 18), "panel_flat", 14)
