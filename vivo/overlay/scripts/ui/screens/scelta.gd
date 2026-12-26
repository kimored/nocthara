extends Screen
## Scelta tra due o tre carte. args: titolo, sotto, carte [{t, r, i, c}], cb(indice), indietro (si puo' rimandare), bottone (carte solo da leggere).
func _init() -> void:
	modal = true
	width = 1640
func _ready() -> void:
	can_back = args.get("indietro", false)
	super()
func build() -> void:
	for q in [[args.titolo, 46, UI.GOLD, true], [args.sotto, 23, UI.TXT, false]]:
		var l := UI.label(q[0], q[1], q[2], q[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(l)
	var h := UI.hbox([], 24)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(h)
	for i in args.carte.size():
		h.add_child(_carta(i, args.carte[i]))
	if args.has("bottone"):
		var b := UI.button(args.bottone, func(): close(); args.cb.call(0), 380, 30)
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		body.add_child(b)
func _carta(i: int, c: Dictionary) -> Control:
	var v := UI.vbox([], 14)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.custom_minimum_size = Vector2(450, 0)
	var ic := UI.img(c.i, 84, Color(c.c) if c.i.begins_with("s_") else Color.WHITE)
	v.add_child(ic)
	var t := UI.label(c.t, 32, Color(c.c).lightened(0.3), true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var r := UI.label(c.r, 22, UI.TXT, false, true)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r.custom_minimum_size = Vector2(430, 130)
	v.add_child(r)
	if not args.has("bottone"):
		var b := UI.button({"SPEZZA": "Spezza", "ASSORBI": "Assorbi"}.get(c.t, "Prendi"), func(): close(); args.cb.call(i), 300, 28)
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		v.add_child(b)
	return UI.panel(v, "tip", 24)
func refresh() -> void:
	UI.clear(body)
	build()
