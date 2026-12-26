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
var phase := 0.0
var feet := {}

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
	for n in ["pelvis","spine","thigh_l","shin_l","foot_l","thigh_r","shin_r","foot_r"]:
		var id:=sk.find_bone(n)
		if id>=0:
			feet[n]=id
			rest[n]=sk.get_bone_global_rest(id)
	var w: MeshInstance3D=rig.weapons.r
	(w.get_parent() as BoneAttachment3D).bone_name="hand_r"
	w.position=palmi.r.at

# Pose originali: [azimut, elevazione, mano x, mano y, mano z, torsione, inclinazione].
# Ogni gesto ha carica, passaggio al bersaglio, chiusura e recupero; non è lo stesso arco invertito.
const KAT := [
	[[-1.88,.30,-.24,-.25,.12,-.38,.08],[.05,.14,-.07,-.29,.43,.06,.19],[1.68,-.10,.20,-.35,.20,.43,.12]],
	[[1.65,.45,.17,-.23,.16,.35,.08],[.08,.32,-.02,-.16,.43,0,.13],[-1.65,.15,-.25,-.24,.17,-.40,.10]],
	[[-.96,-.62,-.25,-.48,.21,-.28,.22],[.06,.64,-.05,-.16,.36,0,-.02],[.95,1.30,.12,-.04,.18,.27,-.11]],
	[[-.14,1.40,-.08,.13,.19,-.12,-.12],[0,.20,-.04,-.24,.46,.02,.28],[.04,-.62,-.03,-.43,.34,.06,.34]],
	[[-2.25,.06,-.22,-.48,.06,-.45,.24],[0,.05,-.02,-.35,.47,.02,.30],[1.87,.05,.22,-.30,.14,.46,.13]],
	[[1.45,.74,.18,-.02,.16,.31,-.04],[0,.35,-.06,-.22,.44,0,.15],[-1.75,-.22,-.24,-.39,.18,-.4,.22]],
	[[1.18,.32,.05,-.12,.34,.16,.05],[1.18,.32,.05,-.12,.34,.16,.05],[1.18,.32,.05,-.12,.34,.16,.05]],
	[[-1.96,.28,-.24,-.26,.15,-.4,.14],[.04,.33,-.03,-.23,.44,0,.14],[1.96,.28,.19,-.26,.12,.4,.14]]
]
const FAL := [
	[[-2.40,.48,-.29,-.29,.06,-.62,.08],[0,.10,-.04,-.26,.39,0,.24],[2.25,.15,.23,-.33,.07,.63,.22]],
	[[2.20,.72,.23,-.13,.08,.51,-.08],[0,.24,-.03,-.20,.39,0,.20],[-2.30,-.05,-.26,-.33,.06,-.54,.18]],
	[[-2.60,.07,-.26,-.35,.05,-.68,.22],[.03,.12,-.05,-.27,.41,0,.15],[2.80,.30,.22,-.26,.05,.73,.11]],
	[[.06,1.44,-.04,.15,.15,0,-.18],[0,.18,-.03,-.22,.45,0,.30],[.10,-.65,-.04,-.42,.28,0,.42]],
	[[-2.45,.65,-.18,-.06,.09,-.58,-.06],[.06,.20,-.03,-.24,.43,0,.22],[2.60,.02,.20,-.35,.05,.65,.25]],
	[[.04,.08,-.06,-.19,.45,0,.25],[.10,.60,-.04,-.14,.28,.08,-.13],[-2.05,.28,-.21,-.29,.12,-.48,.16]],
	[[-2.60,.08,-.25,-.36,.06,-.55,.30],[.12,.22,-.03,-.22,.37,0,.34],[1.80,.22,.21,-.29,.16,.44,.17]],
	[[-2.60,.20,-.23,-.24,.05,-.60,.10],[.02,.15,-.05,-.24,.40,0,.19],[2.60,.28,.20,-.24,.05,.60,.13]]
]
func _mix(a: Array,b: Array,t: float) -> Array:
	var v: Array=[]
	for j in 7: v.append(lerpf(a[j],b[j],t))
	return v

func _joint(n: String,rot: Basis) -> void:
	var id: int=feet[n] if feet.has(n) else bones[n]
	var parent:=sk.get_bone_global_pose(sk.get_bone_parent(id)).basis.orthonormalized()
	var base:=sk.get_bone_rest(id).basis.orthonormalized()
	sk.set_bone_pose_rotation(id,(parent.inverse()*rot*parent*base).orthonormalized().get_rotation_quaternion())

func _leg(side: String,target: Vector3,pole: Vector3) -> void:
	var u: String="thigh_"+side
	var f: String="shin_"+side
	var h: String="foot_"+side
	var ru: Transform3D=rest[u]
	var rf: Transform3D=rest[f]
	var rh: Transform3D=rest[h]
	var pu:=sk.get_bone_global_pose(feet[u]).origin
	var q:=AnimBuilder.ik2(pu,target,ru.origin.distance_to(rf.origin),rf.origin.distance_to(rh.origin),pole)
	var a:=AnimBuilder.frame(q[0]-pu,pole)*AnimBuilder.frame(rf.origin-ru.origin,Vector3.BACK).inverse()*ru.basis
	var b:=AnimBuilder.frame(q[1]-q[0],pole)*AnimBuilder.frame(rh.origin-rf.origin,Vector3.BACK).inverse()*rf.basis
	var parent:=sk.get_bone_global_pose(sk.get_bone_parent(feet[u])).basis
	sk.set_bone_pose_rotation(feet[u],(parent.inverse()*a).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(feet[f],(a.inverse()*b).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(feet[h],(b.inverse()*rh.basis).orthonormalized().get_rotation_quaternion())

func aggiorna(dt: float) -> void:
	if not bones.has("hand_r") or p.dead or rig.act in ["death","hit","stun","dash","dash_b"]: return
	var fal:=stile=="falce"
	var active: bool=p.act.has("lab")
	var run:=rig.moving>.2
	phase+=dt
	var u:=clampf(float(p.act.get("t",0.0))/maxf(.01,float(p.act.get("dur",.5))),0,1)
	var h:=clampf(float(p.act.get("hit",.24))/maxf(.01,float(p.act.get("dur",.5))),.23,.7)
	var g:=clampi(int(p.act.get("lab",0)),0,7)
	var idle: Array=[-.65,.24,-.15,-.34,.31,-.18,.05] if not fal else [1.32,.68,-.10,-.28,.29,.17,.10]
	if run:
		idle=[-2.25,.10,-.23,-.38,.12,-.20,.27] if not fal else [-1.80,.65,-.23,-.27,.12,-.20,.22]
		idle[3]+=sin(phase*(13.0 if not fal else 10.0))*.022
	var v:=idle
	if active:
		var seq: Array=(FAL if fal else KAT)[g]
		var ready:=h*(.58 if fal else .64)
		var end:=minf(.86,h+.17)
		if g==7:
			# Quattro rotazioni successive accompagnano i quattro impulsi della finale.
			var turns:=clampf((u-h)/maxf(.05,.87-h),0,1)
			v=_mix(seq[0],seq[1],smoothstep(0.0,h,u)) if u<h else _mix(seq[1],seq[2],.5+.5*sin(turns*TAU))
			if u>=h:
				v[0]=turns*TAU
				v[5]=.45*sin(turns*TAU)
			if u>.88:
				var yaw_: float=v[0]
				v=_mix(v,idle,smoothstep(.88,1.0,u))
				v[0]=lerp_angle(yaw_,idle[0],smoothstep(.88,1.0,u))
		elif u<ready: v=_mix(idle,seq[0],smoothstep(0.0,ready,u))
		elif u<h: v=_mix(seq[0],seq[1],smoothstep(ready,h,u))
		elif u<end: v=_mix(seq[1],seq[2],smoothstep(h,end,u))
		else: v=_mix(seq[2],idle,smoothstep(end,1.0,u))
	if p.get("parry")>0.0: v=KAT[6][0]
	var axis:=Vector3(sin(v[0])*cos(v[1]),sin(v[1]),cos(v[0])*cos(v[1])).normalized()
	if feet.has("pelvis"):
		_joint("pelvis",Basis(Vector3.UP,float(v[5])*.44)*Basis(Vector3.RIGHT,float(v[6])*.38))
		_joint("spine",Basis(Vector3.UP,float(v[5])*.48)*Basis(Vector3.RIGHT,float(v[6])*.64))
	_joint("chest",Basis(Vector3.UP,float(v[5]))*Basis(Vector3.RIGHT,float(v[6])))
	if active and not run and feet.has("foot_l"):
		# Affondi e appoggi diversi: la falce apre le gambe, la katana avanza sul piede guida.
		var step:=sin(PI*u)
		var pel_id: int=feet.pelvis
		sk.set_bone_pose_position(pel_id,sk.get_bone_pose_position(pel_id)+Vector3.DOWN*step*(.07 if fal else .045))
		for side in ["l","r"]:
			var base: Vector3=(rest["foot_"+side] as Transform3D).origin
			var sign_: float=1.0 if side=="l" else -1.0
			var lead: float=1.0 if (side=="l")== (g%2==0) else -1.0
			base.x+=sign_*step*(.11 if fal else .035)
			base.z+=lead*step*(.15 if fal else .21)
			_leg(side,base,Vector3(sign_*.12,0,1))
	var center: Vector3=(sk.get_bone_global_pose(bones.uarm_l).origin+sk.get_bone_global_pose(bones.uarm_r).origin)*.5
	var at:=center+Vector3(v[2],v[3],v[4])
	var pole:=Vector3(-.85,-.45,-.18)
	var h_r:=_arm("r",at,axis,pole)
	h_r=_arm("r",at-h_r*(palmi.r.at as Vector3),axis,pole)
	var x:=Vector3.UP.cross(axis)
	if x.length_squared()<.02: x=Vector3.RIGHT
	x=x.normalized()
	var orient:=Basis(x,axis,x.cross(axis).normalized())
	var w: MeshInstance3D=rig.weapons.r
	w.basis=h_r.inverse()*orient
	w.position=palmi.r.at
	var right:=sk.get_bone_global_pose(bones.hand_r)*w.position
	var grip: Vector3=right-axis*(.34 if fal else .20)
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
