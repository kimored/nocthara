extends Screen
## Nuova abilità appresa: args {id}
func _init() -> void:
	modal = true
	width = 560
	key = "skill_new"
func build() -> void:
	var id: String = args.id
	var ic := UI.img("skills/" + id, 150)
	body.add_child(ic)
	for l in [UI.label(DB.tx(DB.skills[id].n), 36, UI.VIO.lightened(.3), true), UI.label(DB.skill_desc(id, 1, Profile.stats().atk), 21, UI.TXT, false, true)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(l)
	body.add_child(UI.button(DB.u("continue"), close))
