extends Screen
## Conferma generica: args {title, text, yes, cb, node}
func _init() -> void:
	modal = true
	width = 640
func build() -> void:
	var t := UI.label(args.get("title", DB.u("confirm")), 34, UI.GOLD, true, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(t)
	body.add_child(UI.sep())
	if args.has("text"):
		var l := UI.label(args.text, 22, UI.TXT, false, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(l)
	if args.has("node"):
		body.add_child(args.node)
	var y := UI.button(args.get("yes", DB.u("yes")), func(): Game.back(); args.cb.call())
	var n := UI.button(DB.u("no"), close)
	body.add_child(UI.hbox([UI.grow(n), UI.grow(y)], 16))
