extends Player
const Presa := preload("res://scripts/vivo/presa.gd")
const Discipline := preload("res://scripts/vivo/disciplina.gd")
var disciplina := "lame"
var tiri := 0

func scegli(id: String) -> void:
	if not Discipline.STILI.has(id):
		return
	disciplina = id
	tiri = 0
	_arma()

func refresh(heal := false) -> void:
	super(heal)
	_arma()

func _arma() -> void:
	if not is_instance_valid(rig) or disciplina == "lame":
		return
	# Refresh della campagna equipaggia i pugnali: nel solo prototipo li sostituiamo.
	if disciplina == "arco":
		rig.equip("r", "")
		rig.equip("l", "bow")
	else:
		rig.equip("l", "")
		rig.equip("r", "staff")
	rig.set_meta("vivo_presa", Presa.new(rig, self, disciplina))
	for tr in trails:
		tr.on = 0.0
		tr.pts.clear()
		tr.im.clear_surfaces()

func _attack(dir: Vector3) -> void:
	if disciplina == "lame":
		super(dir)
		return
	var t := acquire(aim, 14.0 if disciplina == "arco" else 10.0)
	var d := flat_to(t.global_position).normalized() if t and flat_to(t.global_position).length() > 0.05 else aim
	if disciplina == "arco":
		var perfora := (tiri + 1) % 3 == 0
		rig.stop_action()
		start({"presa": "tiro", "dir": d, "walk": 0.7, "spd": 1.15, "dur": 0.48, "rilascio": 0.24, "ca": 0.36, "can": 0.46, "ev": [[0.24, func():
			tiri += 1
			var q := bocca_arma(d)
			var c := Color("ffd36a") if perfora else Color("ddd0a0")
			Audio.play("bow", global_position)
			Projectile.fire(self, q, d, {"kind": "arrow", "spd": 28.0, "life": 0.43, "mult": 1.55 if perfora else 1.1, "r": 0.45, "pierce": perfora, "vivo_fx": true, "forte": perfora, "col": c, "src": "atk", "type": "phys", "via": ["vial_%d" % tiri] if tiri % 4 == 0 else []})
			if perfora:
				VFX.scar(global_position + d * 4.0, atan2(d.x, d.z), 8.0, c, 0.28, 0.22)
				VFX.flare(q, 0.75, c, 0.15)
		]]})
	else:
		var potente := (tiri + 1) % 3 == 0
		var c := Color("a99dff") if potente else Color("65e6ed")
		var rilascio := 0.36 if potente else 0.20
		var durata := 0.68 if potente else 0.43
		rig.stop_action()
		start({"presa": "lancio_forte" if potente else "lancio", "dir": d, "walk": 0.40 if potente else 0.8, "spd": 1.0, "dur": durata, "rilascio": rilascio, "ca": durata - 0.07, "can": durata - 0.03, "ev": [[0.05, func():
			VFX.at(2, VFX.flare.bind(bocca_arma(d), 1.1 if potente else 0.68, c, rilascio))
			Audio.play("cast", global_position)
		], [rilascio, func():
			tiri += 1
			var q := bocca_arma(d)
			VFX.at(2, VFX.flare.bind(q, 1.5 if potente else 0.85, c, 0.14))
			Projectile.fire(self, q, d, {"kind": "orb_vivo", "spd": 19.0 if potente else 23.0, "life": 0.53, "mult": 1.65 if potente else 0.85, "r": 0.65 if potente else 0.38, "size": 1.05 if potente else 0.60, "esplodi": 2.25 if potente else 0.90, "forte": potente, "col": c, "src": "atk", "via": ["vial_%d" % tiri] if tiri % 4 == 0 else []})
		]]})

func bocca_arma(d: Vector3) -> Vector3:
	var lato := "l" if disciplina == "arco" else "r"
	if is_instance_valid(rig) and rig.weapons.has(lato):
		var w: MeshInstance3D = rig.weapons[lato]
		if disciplina == "magia":
			# Sfera in cima allo scettro; non dal pavimento.
			return w.global_transform * Vector3(0, 0.94, 0) + d * 0.15
		return w.global_position + d * 0.36
	return center() + d * 0.5
