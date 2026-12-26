extends RefCounted
## IK a due mani: entrambe seguono lo stesso manico. Carica, taglio e recupero procedurali.
var rig: Rig
var p: Player
var stile: String
var sk: Skeleton3D
var bones := {}
var rest := {}
var palmi := {}
var dita := {"l": [], "r": []}
var peso := 0.0

func _init(r: Rig, player: Player, s: String) -> void:
	rig=r; p=player; stile=s; sk=r.sk
	for b in ["chest","uarm_l","farm_l","hand_l","uarm_r","farm_r","hand_r"]:
		var id := sk.find_bone(b)
		if id < 0: return
		bones[b]=id
		rest[b]=sk.get_bone_global_rest(id)
	for side in ["l","r"]:
		var h: Transform3D=rest["hand_"+side]
		var points: Array[Vector3]=[]
		for j in 5:
			for k in 3:
				var id := sk.find_bone("dito%d%d_%s"%[j,k,side])
				if id >= 0:
					dita[side].append([id,sk.get_bone_rest(id).basis.get_rotation_quaternion()])
					if j>0 and k==0: points.append(sk.get_bone_global_rest(id).origin)
		var center:= h.origin
		if points.size()==4:
			center=(points[0]+points[1]+points[2]+points[3])/4.0
		else:
			center=h.origin+(h.origin-(rest["farm_"+side] as Transform3D).origin).normalized()*.08
		var largo:= (points[0]-points[3]).normalized() if points.size()==4 else Vector3.UP
		palmi[side]={"at":h.affine_inverse()*h.origin.lerp(center,.74),"basis":AnimBuilder.frame(largo,(center-h.origin).normalized())}
	var w: MeshInstance3D=rig.weapons.r
	(w.get_parent() as BoneAttachment3D).bone_name="hand_r"
	w.position=palmi.r.at

static func curva(gesto: int, u: float, hit: float) -> Vector2:
	# azimuth ed elevazione dell'asse del manico, in radianti.
	var a: float= [-1.6,1.55,-2.05,0.12,-1.3,1.5,0.12,-2.5][gesto]
	var b: float= [1.35,-1.45,2.1,0.05,1.7,-1.8,0.1,2.5][gesto]
	var e0: float= [.22,.48,.0,1.48,.2,.3,1.2,.24][gesto]
	var e1: float= [.12,.0,.10,-.62,.08,.08,-.2,.08][gesto]
	var carica:= smoothstep(0.0,hit*.65,u)
	var taglio:= smoothstep(hit*.68,minf(.94,hit+.17),u)
	var torna:= smoothstep(minf(.95,hit+.19),1.0,u)
	return Vector2(lerpf(lerpf(.16,float(a),carica),float(b),taglio),lerpf(lerpf(.72,float(e0),carica),float(e1),taglio)).lerp(Vector2(.16,.72),torna)

func aggiorna(dt: float) -> void:
	if rest.size()!=7 or p.dead or rig.act in ["death","hit","stun"]: return
	var in_azione: bool=p.act.has("lab")
	peso=move_toward(peso,1.0 if in_azione else 0.0,dt*15.0)
	var u:=clampf(float(p.act.get("t",0.0))/maxf(.01,float(p.act.get("dur",.5))),0,1)
	var h:=clampf(float(p.act.get("hit",.24))/maxf(.01,float(p.act.get("dur",.5))),.23,.7)
	var gesto:=clampi(int(p.act.get("lab",0)),0,7)
	var ang:=curva(gesto,u,h) if in_azione else Vector2(.16,.72)
	if not in_azione and rig.moving>.2: ang=Vector2(-.6,.33)
	if p.get("parry")>0.0: ang=Vector2(1.05,.48)
	var axis:=Vector3(sin(ang.x)*cos(ang.y),sin(ang.y),cos(ang.x)*cos(ang.y)).normalized()
	if in_azione:
		var id: int=bones.chest
		var parent:=sk.get_bone_global_pose(sk.get_bone_parent(id)).basis.orthonormalized()
		var base:=sk.get_bone_rest(id).basis.orthonormalized()
		var rot:=Basis(Vector3.UP,ang.x*.22)*Basis(Vector3.RIGHT,.12*sin(u*PI))
		sk.set_bone_pose_rotation(id,(parent.inverse()*rot*parent*base).get_rotation_quaternion())
	var center: Vector3=(sk.get_bone_global_pose(bones.uarm_l).origin+sk.get_bone_global_pose(bones.uarm_r).origin)*.5
	var at:=center+Vector3(-.045,-.26,.32)+Vector3(axis.x*.16,axis.y*.14,axis.z*.12)*peso
	var pole:=Vector3(-.85,-.45,-.18)
	var h_r:=_arm("r",at,axis,pole)
	var x:=Vector3.UP.cross(axis)
	if x.length_squared()<.02: x=Vector3.RIGHT
	x=x.normalized()
	var orient:=Basis(x,axis,x.cross(axis).normalized())
	var w: MeshInstance3D=rig.weapons.r
	w.basis=h_r.inverse()*orient
	w.position=palmi.r.at
	# La seconda mano impugna lo stesso manico, appena sotto la prima.
	var right:=sk.get_bone_global_pose(bones.hand_r)*w.position
	var grip: Vector3=right-axis*(.34 if stile=="falce" else .23)
	var l:=_arm("l",grip,axis,Vector3(.85,-.36,-.15))
	_arm("l",grip-l*(palmi.l.at as Vector3),axis,Vector3(.85,-.36,-.15))

func _arm(side: String, target: Vector3, axis: Vector3, pole: Vector3) -> Basis:
	var u: String="uarm_"+side
	var f: String="farm_"+side
	var h: String="hand_"+side
	var ru: Transform3D=rest[u]
	var rf: Transform3D=rest[f]
	var rh: Transform3D=rest[h]
	var pu:=sk.get_bone_global_pose(bones[u]).origin
	var q:=AnimBuilder.ik2(pu,target,ru.origin.distance_to(rf.origin),rf.origin.distance_to(rh.origin),pole)
	var a:=AnimBuilder.frame(q[0]-pu,pole)*AnimBuilder.frame(rf.origin-ru.origin,Vector3.BACK).inverse()*ru.basis
	var b:=AnimBuilder.frame(q[1]-q[0],pole)*AnimBuilder.frame(rh.origin-rf.origin,Vector3.BACK).inverse()*rf.basis
	var av: Vector3=(q[1]-q[0]).normalized()
	if absf(av.dot(axis))>.96: av=Vector3.RIGHT if absf(axis.dot(Vector3.RIGHT))<.8 else Vector3.BACK
	var c:=AnimBuilder.frame(axis,av)*(palmi[side].basis as Basis).inverse()*rh.basis
	var pb:=sk.get_bone_global_pose(sk.get_bone_parent(bones[u])).basis
	sk.set_bone_pose_rotation(bones[u],(pb.inverse()*a).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(bones[f],(a.inverse()*b).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(bones[h],(b.inverse()*c).orthonormalized().get_rotation_quaternion())
	for d in dita[side]: sk.set_bone_pose_rotation(d[0],d[1])
	return c
