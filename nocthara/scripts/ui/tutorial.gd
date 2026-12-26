class_name Tutorial extends PanelContainer
## Tutorial breve: ogni passo si completa facendo l'azione; i tasti mostrati seguono il dispositivo in uso. Sempre saltabile.
var hud: Hud
var i := -1
var t := 0.0
var acc := 0.0
var lab: RichTextLabel
var prog: ProgressBar
var skip: Button
var seen := {}
const STEPS := [["move", 2.0], ["attack", 4.0], ["dodge", 2.0], ["skill", 2.0], ["sprint", 1.2], ["goal", 6.0]]
func _init(h: Hud) -> void:
	hud = h
func _ready() -> void:
	add_theme_stylebox_override("panel", UI.box("panel", 44, 22))
	lab = UI.rich("", 22)
	lab.custom_minimum_size.x = 560
	prog = ProgressBar.new()
	prog.show_percentage = false
	prog.custom_minimum_size.y = 8
	prog.max_value = 1
	prog.step = .01
	skip = UI.button(DB.u("skip"), finish, 130, 18)
	skip.focus_mode = FOCUS_NONE
	skip.custom_minimum_size.y = 38
	var h := UI.hbox([UI.grow(lab), skip], 16)
	add_child(UI.vbox([h, prog], 10))
	mouse_filter = MOUSE_FILTER_IGNORE
	var p := hud.run.player
	p.attacked.connect(func(_a, _s, _h): _hit("attack", 1))
	_next()
func _hit(k: String, n: float) -> void:
	if i < STEPS.size() and STEPS[i][0] == k:
		acc += n
func _next() -> void:
	i += 1
	acc = 0
	if i >= STEPS.size():
		finish()
		return
	if i > 0:
		Audio.ui("ready")
	_text()
func _key(a: String) -> String:
	return "[color=#%s][b]%s[/b][/color]" % [UI.hexc(UI.GOLD), Hub.label(a)]
func _text() -> void:
	var d := Hub.dev
	var k: String = STEPS[i][0]
	var s := DB.u("tut_%s_%s" % [k, d])
	if s == "tut_%s_%s" % [k, d]:
		s = DB.u("tut_" + k)
	lab.text = s.format({"attack": _key("attack"), "dodge": _key("dodge"), "sprint": _key("sprint"), "s1": _key("skill1"), "s2": _key("skill2"), "s3": _key("skill3"), "interact": _key("interact"), "wasd": "[color=#%s][b]%s %s %s %s[/b][/color]" % [UI.hexc(UI.GOLD), Hub.label("up"), Hub.label("left"), Hub.label("down"), Hub.label("right")]})
func _process(dt: float) -> void:
	if get_tree().paused:
		return
	var p := hud.run.player
	var k: String = STEPS[i][0] if i < STEPS.size() else ""
	if k == "move" and p.velocity.length() > 2:
		acc += dt
	elif k == "sprint" and p.sprinting:
		acc += dt
	elif k == "dodge" and p.dodge_t < dt * 1.5:
		acc += 1
	elif k == "skill" and p.act.has("a") and not p.act.has("cnt") and p.cds.size() > 0 and not str(p.act.a).begins_with("atk"):
		p.act.cnt = true
		if p.act.a != "dodge":
			acc += 1
	elif k == "goal":
		acc += dt
	t += dt
	if t > .4:
		t = 0
		_text()
	if i < STEPS.size():
		prog.value = acc / STEPS[i][1]
		if acc >= STEPS[i][1]:
			_next()
	reset_size()
	var S := get_viewport_rect().size
	position = Vector2((S.x - size.x) * .5, 118 + TouchPad.safe().y)
	visible = p.control
func finish() -> void:
	Profile.d.tut = true
	Profile.save_game()
	hud.tut = null
	queue_free()
