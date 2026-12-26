extends Screen
## Scelta tra due o tre carte (ricompense, Sigilli, Mercante, Santuario, riepilogo Boss).
func _init() -> void:
	modal = true
	width = 1640

func _ready() -> void:
	can_back = args.get("indietro", false)
	super()

func build() -> void:
	for q in [[args.titolo, 44, UI.GOLD, true], [args.sotto, 22, UI.TXT, false]]:
		var l := UI.label(q[0], q[1], q[2], q[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(l)
	var h := UI.hbox([], 22)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(h)
	for i in args.carte.size():
		h.add_child(_carta(i, args.carte[i]))
	if args.has("bottone"):
		var b := UI.button(args.bottone, func(): close(); args.cb.call(0), 380, 28)
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		body.add_child(b)

func _carta(i: int, c: Dictionary) -> Control:
	var v := UI.vbox([], 12)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.custom_minimum_size = Vector2(440, 0)
	var ic := UI.img(c.i, 82, Color(c.c) if c.i.begins_with("s_") else Color.WHITE)
	v.add_child(ic)
	var t := UI.label(c.t, 28, Color(c.c).lightened(0.3), true, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	for q in c.get("righe", [[c.get("r", ""), UI.TXT]]):
		var r := UI.label(q[0], 20, q[1], false, true)
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r.custom_minimum_size = Vector2(args.get("largo", 420), 115 if not c.has("righe") else 0)
		v.add_child(r)
	if not args.has("bottone"):
		var b := UI.button(c.get("b", "Prendi"), func(): close(); args.cb.call(i), 290, 26)
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		v.add_child(b)
	return UI.panel(v, "tip", 22)

func refresh() -> void:
	UI.clear(body)
	build()
