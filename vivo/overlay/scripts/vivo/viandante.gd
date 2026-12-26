extends Player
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
	for tr in trails:
		tr.on = 0.0
		tr.pts.clear()
		tr.im.clear_surfaces()

func _attack(dir: Vector3) -> void:
	if disciplina == "lame":
		super(dir)
		return
	var t := acquire(aim, 12.0 if disciplina == "arco" else 8.0)
	var d := flat_to(t.global_position).normalized() if t and flat_to(t.global_position).length() > 0.05 else aim
	if disciplina == "arco":
		var perfora := (tiri + 1) % 3 == 0
		start({"a": "knives", "dir": d, "walk": 0.7, "spd": 1.15, "dur": 0.48, "ca": 0.36, "can": 0.46, "ev": [[0.24, func():
			tiri += 1
			var q := center() + d * 0.5
			var c := Color("ffd36a") if perfora else Color("ddd0a0")
			Audio.play("bow", global_position)
			Projectile.fire(self, q, d, {"kind": "arrow", "spd": 28.0, "life": 0.43, "mult": 1.55 if perfora else 1.1, "r": 0.45, "pierce": perfora, "col": c, "src": "atk", "type": "phys", "via": ["vial_%d" % tiri] if tiri % 4 == 0 else []})
			if perfora:
				VFX.scar(global_position + d * 4.0, atan2(d.x, d.z), 8.0, c, 0.28, 0.22)
				VFX.flare(q, 0.75, c, 0.15)
		]]})
	else:
		var q := global_position + d * minf(flat_to(t.global_position).length() if t else 5.0, 8.0)
		q = Run.cur.ray_floor(global_position, d, global_position.distance_to(q))
		var c := Color("65e6ed")
		start({"a": "smoke", "dir": d, "walk": 0.45, "spd": 1.0, "dur": 0.78, "ca": 0.66, "can": 0.78, "ev": [[0.12, func():
			VFX.ring(q, 2.2, c, 0.47)
			VFX.beam(center(), q + Vector3.UP * 0.4, 0.12, c, 0.15)
			Audio.play("cast", global_position)
		], [0.55, func():
			tiri += 1
			VFX.ring(q, 2.2, c, 0.25)
			VFX.burst("magic", q + Vector3.UP * 0.5, Vector3.UP, c, 1.0)
			for e in area(q, 2.2):
				if not Run.cur.layout.muro(q, e.global_position):
					deal(e, 1.4, {"src": "atk", "type": "shadow", "kb": 1.0, "via": ["vial_%d" % tiri] if tiri % 4 == 0 else []})
		]]})
