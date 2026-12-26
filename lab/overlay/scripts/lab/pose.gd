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
var gait := 0.0
var locomotion := 0.0
var previous: Array=[]
var entry: Array=[]
var serial := -1
var grip_error := 0.0
var grip_samples := 0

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
	phase+=dt
	var speed:=Vector2(p.velocity.x,p.velocity.z).length()
	locomotion=move_toward(locomotion,clampf(speed/3.2,0.0,1.0),dt*8.0)
	gait=fmod(gait+speed*dt/(1.35 if fal else 1.52),1.0)
	var u:=clampf(float(p.act.get("t",0.0))/maxf(.01,float(p.act.get("dur",.5))),0,1)
	var h:=clampf(float(p.act.get("hit",.24))/maxf(.01,float(p.act.get("dur",.5))),.23,.7)
	var g:=clampi(int(p.act.get("lab",0)),0,7)
	var guard: Array=[-.75,.51,-.14,-.27,.32,-.17,.06] if not fal else [1.40,.75,-.10,-.29,.24,.20,.09]
	var carry: Array=[-2.20,.12,-.24,-.38,.11,-.22,.30] if not fal else [1.84,.49,-.13,-.30,.26,.23,.17]
	var idle:=_mix(guard,carry,locomotion)
	idle[3]+=sin(gait*TAU*2.0)*.021*locomotion
	idle[5]+=sin(gait*TAU)*(.08 if fal else .12)*locomotion
	var current_serial: int=p.act.get("lab_serial",-1)
	if active and current_serial!=serial:
		serial=current_serial
		entry=previous.duplicate() if previous.size()==7 else idle.duplicate()
	var v:=idle.duplicate()
	if active:
		var seq: Array=(FAL if fal else KAT)[g]
		var ready:=h*(.58 if fal else .64)
		var end:=minf(.86,h+.17)
		if g==7:
			# Quattro rotazioni successive accompagnano i quattro impulsi della finale.
			var turns:=clampf((float(p.act.get("t",0.0))-float(p.act.get("hit",.20)))/maxf(.05,float(p.act.get("pulse_gap",.18))*4.0),0,1)
			v=_mix(entry if entry.size()==7 else idle,seq[0],smoothstep(0.0,ready,u)) if u<ready else (_mix(seq[0],seq[1],smoothstep(ready,h,u)) if u<h else _mix(seq[1],seq[2],.5+.5*sin(turns*TAU)))
			if u>=h:
				v[0]=turns*TAU
				v[5]=.45*sin(turns*TAU)
			if u>.88:
				var yaw_: float=v[0]
				v=_mix(v,idle,smoothstep(.88,1.0,u))
				v[0]=lerp_angle(yaw_,idle[0],smoothstep(.88,1.0,u))
		elif u<ready: v=_mix(entry if entry.size()==7 else idle,seq[0],smoothstep(0.0,ready,u))
		elif u<h: v=_mix(seq[0],seq[1],smoothstep(ready,h,u))
		elif u<end: v=_mix(seq[1],seq[2],smoothstep(h,end,u))
		else: v=_mix(seq[2],idle,smoothstep(end,1.0,u))
	if p.get("parry")>0.0: v=_mix(v,KAT[6][0],smoothstep(0.0,.10,.48-float(p.get("parry"))))
	if not active and previous.size()==7:
		var old_yaw: float=previous[0]
		v=_mix(previous,v,1.0-exp(-dt*18.0))
		v[0]=lerp_angle(old_yaw,idle[0],1.0-exp(-dt*18.0))
	previous=v.duplicate()
	var axis:=Vector3(sin(v[0])*cos(v[1]),sin(v[1]),cos(v[0])*cos(v[1])).normalized()
	if feet.has("pelvis"):
		_joint("pelvis",Basis(Vector3.UP,float(v[5])*.44)*Basis(Vector3.RIGHT,float(v[6])*.38))
		_joint("spine",Basis(Vector3.UP,float(v[5])*.48)*Basis(Vector3.RIGHT,float(v[6])*.64))
	_joint("chest",Basis(Vector3.UP,float(v[5]))*Basis(Vector3.RIGHT,float(v[6])))
	# Il passo dipende dai metri percorsi, non dalla frequenza dei fotogrammi.
	# La katana è raccolta e rapida; la falce ha appoggi più larghi e pesanti.
	if feet.has("foot_l") and feet.has("foot_r") and feet.has("pelvis"):
		var step:=sin(PI*u) if active else 0.0
		var pel_id: int=feet.pelvis
		var lower: float=(.075 if fal else .043)*step+(.043 if fal else .018)*(1.0-locomotion)
		sk.set_bone_pose_position(pel_id,sk.get_bone_pose_position(pel_id)+Vector3.DOWN*lower)
		var walk_dir:=p.velocity.rotated(Vector3.UP,-p.yaw)
		walk_dir.y=0.0
		walk_dir=walk_dir.normalized() if walk_dir.length_squared()>.01 else Vector3.BACK
		for side in ["l","r"]:
			var base: Vector3=(rest["foot_"+side] as Transform3D).origin
			var sign_: float=1.0 if side=="l" else -1.0
			var lead: float=1.0 if (side=="l")== (g%2==0) else -1.0
			base.x+=sign_*(.09 if fal else .025)
			if not active: base.z+=sign_*(.075 if fal else .13)*(1.0-locomotion)
			var cycle:=fmod(gait+(.5 if side=="l" else 0.0),1.0)
			var stride: float=.36 if fal else .43
			var along:=lerpf(stride,-stride,cycle/.58) if cycle<.58 else lerpf(-stride,stride,smoothstep(.58,1.0,cycle))
			var lift:=0.0 if cycle<.58 else sin(PI*(cycle-.58)/.42)*(.14 if fal else .20)
			var walk_weight:=locomotion*(1.0-step*.65)
			base+=walk_dir*along*walk_weight+Vector3.UP*lift*walk_weight
			base.x+=sign_*step*(.09 if fal else .035)
			base.z+=lead*step*(.14 if fal else .19)
			_leg(side,base,Vector3(sign_*.15,0,1))
	var center: Vector3=(sk.get_bone_global_pose(bones.uarm_l).origin+sk.get_bone_global_pose(bones.uarm_r).origin)*.5
	var at:=center+Vector3(v[2],v[3],v[4])
	# Prima della IK limita la presa all’intersezione delle due portate.
	var spacing:=.34 if fal else .20
	for pass_ in 3:
		for side in ["r","l"]:
			var shoulder:=sk.get_bone_global_pose(bones["uarm_"+side]).origin
			var ru: Transform3D=rest["uarm_"+side]
			var rf: Transform3D=rest["farm_"+side]
			var rh: Transform3D=rest["hand_"+side]
			var reach:=ru.origin.distance_to(rf.origin)+rf.origin.distance_to(rh.origin)-.055
			var delta:=at-(axis*spacing if side=="l" else Vector3.ZERO)-shoulder
			if delta.length()>reach: at-=delta-delta.limit_length(reach)
	var pole:=Vector3(-.85,-.45,-.18)
	var hint_r: Vector3=(at-sk.get_bone_global_pose(bones.uarm_r).origin).normalized()
	var h_r:=_arm("r",at,axis,pole,hint_r)
	h_r=_arm("r",at-h_r*(palmi.r.at as Vector3),axis,pole,hint_r)
	var x:=Vector3(cos(v[0]),0,-sin(v[0])).normalized()
	# Il filo resta orientato anche nel fendente verticale, senza flip di 180 gradi.
	var roll: float=(.16 if fal else -.09)*sin(PI*u) if active else (.12 if fal else .0)
	x=x.rotated(axis,roll)
	var orient:=Basis(x,axis,x.cross(axis).normalized())
	var w: MeshInstance3D=rig.weapons.r
	w.basis=h_r.inverse()*orient
	w.position=palmi.r.at
	var right:=sk.get_bone_global_pose(bones.hand_r)*w.position
	var grip: Vector3=right-axis*spacing
	var lp:=Vector3(.85,-.36,-.15)
	var hint_l: Vector3=(grip-sk.get_bone_global_pose(bones.uarm_l).origin).normalized()
	var l:=_arm("l",grip,axis,lp,hint_l)
	_arm("l",grip-l*(palmi.l.at as Vector3),axis,lp,hint_l)
	var actual: Vector3=sk.get_bone_global_pose(bones.hand_l)*(palmi.l.at as Vector3)
	grip_error=maxf(grip_error,actual.distance_to(grip))
	grip_samples+=1

func _arm(side: String, target: Vector3, axis: Vector3, pole: Vector3,hint: Vector3=Vector3.ZERO) -> Basis:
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
	var av: Vector3=hint if hint.length_squared()>.1 else (q[1]-q[0]).normalized()
	if absf(av.dot(axis))>.96: av=Vector3.RIGHT if absf(axis.dot(Vector3.RIGHT))<.8 else Vector3.BACK
	var c:=AnimBuilder.frame(axis,av)*(palmi[side].basis as Basis).inverse()*rh.basis
	var pb:=sk.get_bone_global_pose(sk.get_bone_parent(bones[u])).basis
	sk.set_bone_pose_rotation(bones[u],(pb.inverse()*a).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(bones[f],(a.inverse()*b).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(bones[h],(b.inverse()*c).orthonormalized().get_rotation_quaternion())
	for d in dita[side]: sk.set_bone_pose_rotation(d[0],d[1])
	return c

