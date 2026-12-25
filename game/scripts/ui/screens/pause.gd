extends Screen
func _init() -> void:
	modal = true
	width = 460
	key = "pause"
func build() -> void:
	for q in [["resume", close], ["map", func(): Game.open("map")], ["m_inventory", func(): Game.open("inventory")], ["m_tree", func(): Game.open("tree")], ["m_quests", func(): Game.open("quests")], ["m_settings", func(): Game.open("settings")], ["save_exit", _exit], ["abandon", func(): Game.open("confirm", {"title": DB.u("abandon"), "text": DB.u("abandon_q"), "cb": Game.abandon})]]:
		body.add_child(UI.button(DB.u(q[0]), q[1]))
	if not Profile.d.tut:
		body.add_child(UI.button(DB.u("skip_tut"), func(): if Game.hud and Game.hud.tut: Game.hud.tut.finish(); close()))
func _exit() -> void:
	Game.checkpoint()
	Profile.save_game()
	Game.to_menu()
