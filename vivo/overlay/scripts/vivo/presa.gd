extends RefCounted
## IK analitica delle due braccia, applicata dopo l'AnimationTree solo sul protagonista.
## Modello +Z = fronte, +X = sinistra. Il punto di presa e' nel palmo, non nel perno del pugnale.
var rig: Rig
var player: Player
var stile: String
var sk: Skeleton3D
var ossa := {}
var rest := {}
var palmi := {}
var dita_rest := {"l": [], "r": []}
var posa := 0.0

func _init(r: Rig, p: Player, s: String) -> void:
	rig = r
	player = p
	stile = s
	sk = rig.sk
	for b in ["chest", "uarm_l", "farm_l", "hand_l", "uarm_r", "farm_r", "hand_r", "clav_l", "clav_r"]:
		ossa[b] = sk.find_bone(b)
		if ossa[b] < 0: return
		rest[b] = sk.get_bone_global_rest(ossa[b])
	for side in ["l", "r"]:
		for j in 5:
			for k in 3:
				var id := sk.find_bone("dito%d%d_%s" % [j, k, side])
				if id >= 0:
					dita_rest[side].append([id, sk.get_bone_rest(id).basis.get_rotation_quaternion()])
		var h: Transform3D = rest["hand_" + side]
		var f := Vector3.ZERO
		var dita := []
		for j in range(1, 5):
			var id := sk.find_bone("dito%d0_%s" % [j, side])
			if id >= 0:
				var q := sk.get_bone_global_rest(id).origin
				dita.append(q)
				f += q
		var centro: Vector3 = f / 4.0 if dita.size() == 4 else h.origin + (h.origin - (rest["farm_" + side] as Transform3D).origin).normalized() * 0.08
		var largo: Vector3 = (dita[0] - dita[3]).normalized() if dita.size() == 4 else Vector3.UP
		var avanti := (centro - h.origin).normalized()
		palmi[side] = {"at": h.affine_inverse() * h.origin.lerp(centro, 0.74), "basis": AnimBuilder.frame(largo, avanti), "avanti": avanti}
	var lato := "l" if stile == "arco" else "r"
	if rig.weapons.has(lato):
		var w: MeshInstance3D = rig.weapons[lato]
		var ba := w.get_parent() as BoneAttachment3D
		ba.bone_name = "hand_" + lato
		w.position = palmi[lato].at

func aggiorna(dt: float) -> void:
	if rest.size() != 9 or not is_instance_valid(sk) or player.dead:
		return
	# Durante cadute e colpi subiti conserva la reazione del corpo; il manico resta legato alla mano.
	if rig.act in ["death", "hit", "stun"]:
		return
	var gesto: String = player.act.get("presa", "")
	var t: float = player.act.get("t", 0.0)
	var dur: float = maxf(player.act.get("dur", 0.5), 0.01)
	var u := clampf(t / dur, 0.0, 1.0)
	var want := 1.0 if gesto != "" else 0.0
	posa = move_toward(posa, want, dt * 12.0)
	var centro := (sk.get_bone_global_pose(ossa.uarm_l).origin + sk.get_bone_global_pose(ossa.uarm_r).origin) * 0.5
	var bow := stile == "arco"
	var su := Vector3.UP
	var sinistra := centro + Vector3(0.30, -0.26, 0.24)
	var destra := centro + Vector3(-0.31, -0.30, 0.16)
	if bow:
		# Mano sinistra distesa verso il bersaglio, destra che tende e rilascia la corda.
		var carica := smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(0.62, 0.96, u))
		var elev := 0.29 if gesto == "pioggia" else 0.0
		sinistra = sinistra.lerp(centro + Vector3(0.27, -0.08 + elev, 0.50), posa)
		destra = destra.lerp(centro + Vector3(-0.06 - carica * 0.20, -0.12 + elev, 0.42 - carica * 0.41), posa)
		if gesto == "trappola":
			sinistra.y -= 0.17 * posa
			destra.y -= 0.20 * posa
		su = Vector3(0.0, 1.0, -0.38 if gesto == "pioggia" else 0.0).normalized()
	else:
		var spinta := sin(PI * u) * posa
		# Bastone nella destra, mano libera indica le magie. Niente torsioni da pugnale.
		destra = destra.lerp(centro + Vector3(-0.32, -0.10, 0.29 + 0.12 * spinta), posa)
		sinistra = sinistra.lerp(centro + Vector3(0.25, 0.06 if gesto == "meteora" else -0.10, 0.49), posa)
		su = Vector3(-0.12, 1.0, 0.10 + 0.36 * spinta).normalized()
	var mano_l := _braccio("l", sinistra, su if bow else Vector3.UP, Vector3(0.7, -0.6, -0.25))
	var mano_r := _braccio("r", destra, su if not bow else Vector3.UP, Vector3(-0.85, -0.35, -0.3))
	var lato := "l" if bow else "r"
	if rig.weapons.has(lato):
		var w: MeshInstance3D = rig.weapons[lato]
		# +Z e' la parte anteriore del modello.
		var z := (Vector3.BACK - su * su.dot(Vector3.BACK)).normalized()
		var orient := Basis(su.cross(z).normalized(), su, z)
		w.basis = (mano_l if bow else mano_r).inverse() * orient
		w.position = palmi[lato].at

func _braccio(lato: String, target: Vector3, asse: Vector3, pole: Vector3) -> Basis:
	var u := "uarm_" + lato
	var f := "farm_" + lato
	var h := "hand_" + lato
	var ru: Transform3D = rest[u]
	var rf: Transform3D = rest[f]
	var rh: Transform3D = rest[h]
	var pu := sk.get_bone_global_pose(ossa[u]).origin
	var l1 := ru.origin.distance_to(rf.origin)
	var l2 := rf.origin.distance_to(rh.origin)
	var q := AnimBuilder.ik2(pu, target, l1, l2, pole)
	var a := AnimBuilder.frame(q[0] - pu, pole) * AnimBuilder.frame(rf.origin - ru.origin, Vector3.BACK).inverse() * ru.basis
	var b := AnimBuilder.frame(q[1] - q[0], pole) * AnimBuilder.frame(rh.origin - rf.origin, Vector3.BACK).inverse() * rf.basis
	var av: Vector3 = (q[1] - q[0]).normalized()
	if absf(av.dot(asse)) > 0.96: av = Vector3.BACK
	var c := AnimBuilder.frame(asse, av) * (palmi[lato].basis as Basis).inverse() * rh.basis
	var parent := sk.get_bone_parent(ossa[u])
	var pb := sk.get_bone_global_pose(parent).basis
	sk.set_bone_pose_rotation(ossa[u], (pb.inverse() * a).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(ossa[f], (a.inverse() * b).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(ossa[h], (b.inverse() * c).orthonormalized().get_rotation_quaternion())
	# Il modello ha dita in presa nel rest pose: evita i fotogrammi di apertura/trick del ninja.
	for dito in dita_rest[lato]:
		sk.set_bone_pose_rotation(dito[0], dito[1])
	return c
