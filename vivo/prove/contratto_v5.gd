extends Node3D
## Test di dati, icone e geometria della presa su rig autentico; non e' un test visivo o di gameplay.
const Vivo := preload("res://vivo.gd")
const Discipline := preload("res://scripts/vivo/disciplina.gd")
const Tecniche := preload("res://scripts/vivo/tecniche.gd")
const Presa := preload("res://scripts/vivo/presa.gd")
var errori := 0
func _ready() -> void:
	var r := Vivo.new()
	var f := Tecniche.new(r)
	var nomi := {}
	var icone := {}
	var cnt := 0
	for stile in Discipline.STILI:
		r.disciplina = stile
		for id in Tecniche.FORME:
			var forma := f.forma(id)
			if nomi.has(forma.n) or icone.has(forma.i) or not forma.has("rng") or not forma.has("cd") or not forma.has("aim"):
				errori += 1
			nomi[forma.n] = true
			icone[forma.i] = true
			if stile != "lame" and UI.tex(forma.i) == null: errori += 1
			for e in Tecniche.ESSENZE:
				for c in Tecniche.COMP:
					f.T = [{"f": id, "e": e, "c": c, "k": 1.0, "cd": 1.0}]
					var carta := f.carta({"tipo": "f", "i": 0, "id": id})
					if not f.completa(0) or not f.nome(0).begins_with(forma.n) or f.frase(0).is_empty() or carta.t != forma.n or carta.i != forma.i or f.raggio(0) <= 0 or f.potenza(0) <= 0:
						errori += 1
					cnt += 1
	print("V6 CONTRATTO: ", nomi.size(), " forme, ", icone.size(), " icone, ", cnt, " combinazioni, ", errori, " errori")
	r.free()
	var hero_path := "res://assets/chars/assassin.glb"
	if not ResourceLoader.exists(hero_path): hero_path = "res://assets/chars/assassin_lite.glb"
	for stile in ["arco", "magia"]:
		_test_presa(hero_path, stile)
	print("V6 FINE: ", errori, " errori")
	get_tree().quit(1 if errori or cnt != 240 or nomi.size() != 12 or icone.size() != 12 else 0)

func _test_presa(path: String, stile: String) -> void:
	var rig := Rig.new()
	add_child(rig)
	rig.set_process(false)
	rig.set_physics_process(false)
	var hero := (load(path) as PackedScene).instantiate()
	rig.add_child(hero)
	rig.sk = hero.find_children("*", "Skeleton3D", true, false)[0]
	var lato := "l" if stile == "arco" else "r"
	var asset := "bow" if stile == "arco" else "staff"
	var a := BoneAttachment3D.new()
	a.bone_name = "weapon_" + lato
	rig.sk.add_child(a)
	var model := (load("res://assets/weapons/%s.glb" % asset) as PackedScene).instantiate()
	var mesh := MeshInstance3D.new()
	var mi: MeshInstance3D = model if model is MeshInstance3D else model.find_children("*", "MeshInstance3D", true, false)[0]
	mesh.mesh = mi.mesh
	model.free()
	a.add_child(mesh)
	rig.weapons[lato] = mesh
	var p := Player.new()
	var presa := Presa.new(rig, p, stile)
	for gesto in (["tiro", "mira", "trappola", "pioggia"] if stile == "arco" else ["lancio", "lancio_forte", "sfera", "orbite", "meteora", "fulcro"]):
		for t in [0.0, 0.18, 0.32, 0.35, 0.4, 0.65]:
			p.act = {"presa": gesto, "t": t, "dur": 0.7}
			presa.aggiorna(0.1)
			rig.sk.force_update_all_bone_transforms()
			var h := rig.sk.get_bone_global_pose(rig.sk.find_bone("hand_" + lato))
			var f := rig.sk.get_bone_global_pose(rig.sk.find_bone("farm_" + lato))
			var u := rig.sk.get_bone_global_pose(rig.sk.find_bone("uarm_" + lato))
			var hr := rig.sk.get_bone_global_rest(rig.sk.find_bone("hand_" + lato))
			var fr := rig.sk.get_bone_global_rest(rig.sk.find_bone("farm_" + lato))
			var ur := rig.sk.get_bone_global_rest(rig.sk.find_bone("uarm_" + lato))
			if not h.is_finite() or not mesh.basis.is_finite() or absf(h.origin.distance_to(f.origin) - hr.origin.distance_to(fr.origin)) > 0.015 or absf(f.origin.distance_to(u.origin) - fr.origin.distance_to(ur.origin)) > 0.015:
				errori += 1
			if (h.basis * mesh.basis).y.dot(Vector3.UP) < (0.50 if stile == "magia" else 0.8) or mesh.position.length() > 0.16 or a.bone_name != "hand_" + lato:
				errori += 1
	print("PRESA ", stile, " punto ", mesh.position, " asse ", (rig.sk.get_bone_global_pose(rig.sk.find_bone("hand_" + lato)).basis * mesh.basis).y)
	p.free()
	rig.free()
