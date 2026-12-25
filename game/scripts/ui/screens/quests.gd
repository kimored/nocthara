extends Screen
## Missioni, sfide, obiettivi e riepilogo dei premi da riscuotere.
const T := ["rewards", "main", "side", "challenge", "ach"]
var tab := "main"
func _init() -> void:
	key = "quests"
func _pick_tab(t: String) -> void:
	tab = t
	_mark()
func _unhandled_input(e: InputEvent) -> void:
	super(e)
	_shortcut(T, tab, e, _pick_tab)
func _pend(c: String) -> int:
	var n := 0
	for q in DB.quests[c]:
		if Profile.quest_done(q) and not q.id in Profile.d.claimed:
			n += 1
	return n
func build() -> void:
	if args.has("tab"):
		tab = args.tab
		args = {}
	var no := {"rewards": Profile.claimable()}
	for c in DB.quests:
		no[c] = _pend(c)
	body.add_child(tabs(T, tab, _pick_tab, no))
	var v := UI.vbox([], 9)
	var any := false
	for c in DB.quests:
		if tab != "rewards" and c != tab:
			continue
		for q in DB.quests[c]:
			var done := Profile.quest_done(q)
			var got: bool = q.id in Profile.d.claimed
			if tab == "rewards" and (got or not done):
				continue
			any = true
			v.add_child(_row(q, done, got))
	if not any:
		v.add_child(UI.label(DB.u("no_rewards"), 24, UI.DIM, true))
	body.add_child(UI.scroll(v))
	if Profile.claimable() > 1:
		body.add_child(UI.button(DB.u("claim_all"), func():
			for c in DB.quests: for q in DB.quests[c]: Profile.claim(q)
			Audio.ui("claim")))
func _row(q: Dictionary, done: bool, got: bool) -> Control:
	var cur := minf(Profile.d.cnt.get(q.k, 0), q.v)
	var p := ProgressBar.new()
	p.max_value = q.v
	p.value = cur
	p.show_percentage = false
	p.custom_minimum_size = Vector2(200, 12)
	var l := UI.vbox([UI.label(DB.tx(q.n), 25, UI.DIM if got else UI.GOLD, true), UI.label(DB.tx(q.d), 19, UI.DIM if got else UI.TXT), UI.hbox([UI.grow(p), UI.label("%d / %d" % [cur, q.v], 17, UI.DIM)])], 3)
	var r: Control
	if got:
		r = UI.img("s_check", 40, UI.GRN)
	else:
		r = UI.button(DB.u("claim"), func(): if Profile.claim(q): Audio.ui("claim"), 170, 21)
		r.disabled = not done
	r.size_flags_vertical = SIZE_SHRINK_CENTER
	return UI.panel(UI.hbox([UI.grow(l), UI.reward(q.r), r], 22), "panel_flat", 14)
