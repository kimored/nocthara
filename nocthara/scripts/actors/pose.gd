extends RefCounted
## IK a due mani potenziato: guardia autentica, iaido, salti aerei, rotazioni frenetiche e slam.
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
	if rig.weapons.has("r"):
		var w: MeshInstance3D=rig.weapons.r
		(w.get_parent() as BoneAttachment3D).bone_name="hand_r"
		w.position=palmi.r.at
	if rig.weapons.has("l") and stile in ["shuriken","mago"]:
		var wl: MeshInstance3D=rig.weapons.l
		(wl.get_parent() as BoneAttachment3D).bone_name="hand_l"
		wl.position=palmi.l.at

# Pose [azimut, elevazione, mano x, mano y, mano z, torsione, inclinazione].
# 0..3 combo base; 4..11 tecniche cinematografiche, iaido, parry, zanshin, salti e vortici.
const KAT := [
	# 0: Kesa-giri (taglio diagonale fulmineo da spalla destra a fianco sinistro)
	[[-1.95,.62,-.24,-.08,.14,-.48,.05],[.08,.12,-.06,-.28,.46,.08,.22],[1.78,-.28,.23,-.40,.18,.52,.16]],
	# 1: Gyaku-kesa (taglio diagonale ascendente fluido)
	[[1.72,-.18,.22,-.40,.16,.44,.16],[.06,.34,-.02,-.16,.45,0,.12],[-1.78,.56,-.25,-.06,.16,-.48,.04]],
	# 2: Suihei-giri (fendente orizzontale con torsione piena del busto)
	[[-2.28,.08,-.26,-.36,.10,-.58,.20],[.04,.16,-.04,-.24,.47,.06,.18],[2.05,.18,.24,-.26,.14,.58,.10]],
	# 3: Kabuto-wari (Jodan alto -> spaccatura verticale devastante)
	[[-.12,1.46,-.06,.18,.18,-.10,-.16],[0,.22,-.03,-.22,.48,.02,.32],[.06,-.72,-.02,-.46,.32,.08,.40]],
	# 4: Iaido Batto-jutsu (accovacciato al fianco sinistro -> estrazione lampo orizzontale -> Zanshin)
	[[-2.48,-.12,-.24,-.48,.04,-.64,.36],[.04,.06,-.02,-.32,.48,.10,.30],[2.15,.16,.24,-.22,.16,.58,.10]],
	# 5: Raffica Lunare Sinistra (onda crescente da destra bassa a sinistra alta)
	[[1.85,-.10,.22,-.36,.16,.46,.16],[.04,.32,-.04,-.18,.46,0,.14],[-1.95,.54,-.25,-.06,.16,-.50,.05]],
	# 6: Guardia Kamae / Deflect (lama alta obliqua davanti al volto)
	[[1.08,.56,.06,-.08,.36,.24,-.04],[1.14,.60,.07,-.06,.37,.28,-.06],[1.08,.56,.06,-.08,.36,.24,-.04]],
	# 7: Blitz Dimensionale (tagli incrociati velocissimi in avanti)
	[[-2.15,.36,-.24,-.22,.16,-.54,.18],[.05,.24,-.02,-.22,.47,.05,.22],[2.15,-.14,.22,-.34,.14,.54,.16]],
	# 8: Raffica Lunare Destra (onda crescente da sinistra alta a destra bassa)
	[[-1.95,.58,-.24,-.08,.15,-.50,.06],[.04,.22,-.04,-.24,.47,.04,.18],[1.92,-.18,.23,-.38,.16,.52,.14]],
	# 9: Zanshin / Rinfodero (posa drammatica finale prima dell'esplosione dei tagli)
	[[-2.35,-.06,-.22,-.40,.08,-.42,.08],[-2.45,-.10,-.23,-.43,.06,-.46,.06],[-2.45,-.10,-.23,-.43,.06,-.46,.06]],
	# 10: Iai-Nuki Doppio Incrocio (affondo basso con taglio a croce)
	[[-2.10,-.16,-.24,-.44,.08,-.56,.30],[.06,.26,-.02,-.20,.47,.06,.20],[1.95,.46,.22,-.12,.16,.52,.06]],
	# 11: Spaccatura Aerea (salto con taglio verticale dall'alto)
	[[0,1.48,-.04,.20,.16,0,-.20],[0,.14,-.02,-.24,.48,0,.34],[.05,-.75,-.02,-.46,.30,0,.42]],
	# 12: Iai-Flicker (mano fissa sull'elsa con micro-scatti fulminei per le sfere dimensionali)
	[[-2.42,-.08,-.23,-.44,.05,-.52,.22],[-1.10,.08,-.12,-.36,.32,-.10,.26],[-2.42,-.08,-.23,-.44,.05,-.52,.22]],
	# 13: Comando Celeste / Tenchi (lama alzata al cielo -> gesto imperioso in avanti)
	[[.05,1.50,-.04,.22,.16,0,-.18],[.02,.52,-.02,-.06,.44,.05,.04],[.04,.24,-.02,-.18,.48,.10,.14]],
	# 14: Raffica Mille Tagli (stoccate e tagli rapidissimi in avanti)
	[[-.85,.12,-.16,-.28,.22,-.32,.22],[.15,.22,-.02,-.22,.49,.12,.26],[-.65,.34,-.14,-.20,.26,-.24,.20]],
	# 15: Stoccata del Drago / Tsuki (lama orizzontale dritta in avanti a due mani)
	[[-.35,.04,-.18,-.30,.12,-.42,.26],[.02,.04,-.02,-.24,.50,.05,.32],[.02,.04,-.02,-.24,.50,.05,.32]]
]

const FAL := [
	# 0: Falciata Ampia
	[[-2.45,.46,-.29,-.28,.06,-.64,.08],[0,.10,-.04,-.26,.40,0,.24],[2.30,.14,.24,-.33,.07,.65,.22]],
	# 1: Strappo Ascendente
	[[2.25,.70,.23,-.14,.08,.52,-.08],[0,.24,-.03,-.20,.40,0,.20],[-2.35,-.06,-.26,-.34,.06,-.56,.18]],
	# 2: Spazzata 250 gradi
	[[-2.65,.06,-.26,-.35,.05,-.70,.22],[.03,.12,-.05,-.27,.42,0,.16],[2.82,.30,.23,-.26,.05,.74,.12]],
	# 3: Ghigliottina Verticale
	[[.06,1.46,-.04,.18,.15,0,-.20],[0,.18,-.03,-.22,.46,0,.32],[.10,-.68,-.04,-.44,.28,0,.44]],
	# 4: Furia del Mietitore (fendente elettrico predatorio)
	[[-2.52,.60,-.20,-.08,.09,-.64,-.04],[.06,.18,-.03,-.24,.44,.04,.24],[2.65,-.04,.22,-.36,.05,.68,.26]],
	# 5: Richiamo del Vuoto (proiezione e strappo gravitazionale)
	[[.04,.10,-.05,-.18,.46,0,.28],[.08,.72,-.04,-.10,.26,.10,-.16],[-2.15,.26,-.22,-.30,.12,-.52,.18]],
	# 6: Balzo del Cataclisma (falce alzata in volo -> schianto devastante al suolo)
	[[.04,1.50,-.04,.22,.14,0,-.24],[.02,.20,-.02,-.20,.46,0,.34],[.08,-.72,-.03,-.46,.28,0,.46]],
	# 7: Vortice dell'Abisso (rotazione ciclonica continua con falce distesa)
	[[-2.65,.14,-.24,-.26,.06,-.62,.16],[.02,.14,-.04,-.24,.42,0,.20],[2.65,.22,.22,-.26,.06,.62,.16]],
	# 8: Ruggito del Berserker (falce alzata al cielo che richiama i fulmini)
	[[.15,1.44,-.02,.20,.16,0,-.22],[.10,1.48,-.02,.22,.18,.08,-.24],[.04,-.58,-.03,-.42,.30,0,.36]],
	# 9: Rampage Diagonale 1
	[[-2.55,.55,-.24,-.14,.08,-.66,.04],[.04,.12,-.03,-.26,.43,.04,.26],[2.55,-.16,.22,-.38,.06,.68,.22]],
	# 10: Rampage Diagonale 2
	[[2.50,-.12,.22,-.36,.08,.62,.18],[0,.28,-.03,-.18,.43,0,.18],[-2.50,.56,-.24,-.12,.08,-.64,.02]],
	# 11: Esecuzione Celeste (salto altissimo + schianto apocalittico)
	[[.02,1.52,-.04,.24,.14,0,-.26],[0,.16,-.02,-.22,.46,0,.36],[.06,-.76,-.03,-.48,.26,0,.48]]
]

# Pose asimmetriche a due mani indipendenti: [rx, ry, rz, lx, ly, lz, torso_yaw, torso_pitch]
# Tutti i target restano entro la portata anatomica naturale delle spalle (nessuna torsione innaturale!).
const SHU_D := [
	# 0: Lancio rapido destro
	[[-.28,-.18,.12, .22,-.16,.34, -.32,.14], [-.12,-.14,.44, .26,-.24,.10, .24,.18], [-.18,-.22,.32, .24,-.20,.20, .28,.12]],
	# 1: Lancio rapido sinistro
	[[-.22,-.16,.34, .28,-.18,.12, .32,.14], [-.26,-.24,.10, .12,-.14,.44, -.24,.18], [-.24,-.20,.20, .18,-.22,.32, -.28,.12]],
	# 2: Doppio lancio a ventaglio
	[[-.14,-.18,.30, .14,-.18,.30, 0,.12], [-.32,-.16,.38, .32,-.16,.38, 0,.20], [-.34,-.22,.24, .34,-.22,.24, 0,.14]],
	# 3: Capriola acrobatica in volo
	[[-.20,-.06,.24, .20,-.06,.24, 0,-.10], [-.30,-.22,.40, .30,-.22,.40, 0,.24], [-.32,-.28,.22, .32,-.28,.22, 0,.16]],
	# 4: Lancio Fuma (carica laterale pulita -> rilascio in avanti)
	[[-.36,-.16,.04, .20,-.14,.38, -.46,.12], [-.10,-.14,.46, .28,-.24,.08, .30,.22], [-.16,-.22,.32, .26,-.22,.16, .38,.14]],
	# 5: Mitraglia rapida alternata
	[[-.28,-.18,.18, .14,-.16,.44, -.22,.18], [-.14,-.16,.44, .28,-.18,.18, .22,.18], [-.28,-.18,.18, .14,-.16,.44, -.22,.18]],
	# 6: Tornado 360
	[[-.36,-.18,.18, .36,-.18,.18, -.25,.16], [-.38,-.16,.24, .38,-.16,.24, 0,.20], [-.36,-.18,.18, .36,-.18,.18, .25,.16]],
	# 7: Sigillo / Chiusura Gabbia
	[[-.18,-.06,.34, .18,-.06,.34, 0,-.04], [-.12,-.16,.42, .12,-.16,.42, 0,.16], [-.14,-.18,.38, .14,-.18,.38, 0,.14]]
]

const MAG_D := [
	# 0: Lancio mano destra (sinistra morbida al fianco)
	[[-.28,-.12,.16, .26,-.20,.26, -.26,.04], [-.12,-.10,.46, .28,-.22,.16, .18,.12], [-.18,-.16,.38, .26,-.20,.20, .14,.08]],
	# 1: Lancio mano sinistra (destra morbida al fianco)
	[[-.26,-.20,.26, .28,-.12,.16, .26,.04], [-.28,-.22,.16, .12,-.10,.46, -.18,.12], [-.26,-.20,.20, .18,-.16,.38, -.14,.08]],
	# 2: Spinta a due palmi
	[[-.22,-.16,.22, .22,-.16,.22, 0,-.02], [-.14,-.12,.46, .14,-.12,.46, 0,.16], [-.20,-.16,.40, .20,-.16,.40, 0,.12]],
	# 3: Fascio continuo / Soffio del Drago
	[[-.18,-.14,.28, .20,-.18,.24, -.14,.06], [-.12,-.12,.46, .18,-.16,.38, .08,.18], [-.12,-.12,.46, .18,-.16,.38, .08,.18]],
	# 4: Evocazione Celeste (mano destra alzata, sinistra al petto)
	[[-.20,.14,.22, .24,-.14,.30, -.12,-.12], [-.18,.22,.20, .22,-.10,.34, -.08,-.18], [-.18,.04,.36, .24,-.16,.28, .04,.04]],
	# 5: Nova / Era Glaciale (apertura ampia -> chiusura)
	[[-.38,-.08,.18, .38,-.08,.18, 0,-.10], [-.40,-.04,.22, .40,-.04,.22, 0,-.08], [-.14,-.14,.44, .14,-.14,.44, 0,.18]],
	# 6: Spuntoni dal Suolo (mani alzate -> spinta verso terra)
	[[-.22,.10,.26, .22,.10,.26, 0,-.10], [-.22,-.32,.40, .22,-.32,.40, 0,.28], [-.24,-.34,.34, .24,-.34,.34, 0,.26]],
	# 7: Controllo / Tempesta
	[[-.26,-.04,.36, .26,-.10,.32, -.10,-.02], [-.22,-.10,.40, .26,-.04,.36, .10,.04], [-.26,-.04,.36, .26,-.10,.32, -.10,-.02]]
]

func _mix(a: Array,b: Array,t: float) -> Array:
	var v: Array=[]
	for j in a.size(): v.append(lerpf(a[j],b[j],t))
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
	if not bones.has("hand_r") or p.dead or rig.act in ["death","hit","stun","dash","dash_b"]:
		rig.position.y=move_toward(rig.position.y,0.0,dt*14.0)
		return
	var fal:=stile=="falce"
	var dual:=stile in ["shuriken","mago"]
	var mago:=stile=="mago"
	var active: bool=p.act.has("lab")
	phase+=dt
	var speed:=Vector2(p.velocity.x,p.velocity.z).length()
	locomotion=move_toward(locomotion,clampf(speed/3.2,0.0,1.0),dt*9.0)
	gait=fmod(gait+speed*dt/(1.35 if fal else 1.48),1.0)
	var u:=clampf(float(p.act.get("t",0.0))/maxf(.01,float(p.act.get("dur",.5))),0,1)
	var h:=clampf(float(p.act.get("hit",.24))/maxf(.01,float(p.act.get("dur",.5))),.18,.78)
	if dual:
		_aggiorna_dual(dt,mago,active,u,h)
		return
	var list: Array=FAL if fal else KAT
	var g:=clampi(int(p.act.get("lab",0)),0,list.size()-1)
	var guard: Array=[-.52,.58,-.12,-.24,.35,-.20,.08] if not fal else [1.40,.75,-.10,-.29,.24,.20,.09]
	var carry: Array=[-2.32,.06,-.24,-.40,.08,-.28,.34] if not fal else [1.84,.49,-.13,-.30,.26,.23,.17]
	var idle:=_mix(guard,carry,locomotion)
	idle[3]+=sin(gait*TAU*2.0)*.022*locomotion+sin(phase*2.6)*.008*(1.0-locomotion)
	idle[5]+=sin(gait*TAU)*(.08 if fal else .13)*locomotion
	var current_serial: int=p.act.get("lab_serial",-1)
	if active and current_serial!=serial:
		serial=current_serial
		entry=previous.duplicate() if previous.size()==7 else idle.duplicate()
	var v:=idle.duplicate()
	var jump_y:=0.0
	var spin_angle:=0.0
	if active:
		var seq: Array=list[g]
		var ready:=h*(.56 if fal else .62)
		var end:=minf(.88,h+.18)
		var spin_turns: float=float(p.act.get("spin_turns",0.0))
		var flicker: float=float(p.act.get("flicker",0.0))
		if flicker>0.0:
			var osc:=.5+.5*sin(u*flicker*TAU)
			v=_mix(seq[0],seq[1],osc)
		elif spin_turns>0.0:
			var s0: float=float(p.act.get("spin_start",ready))
			var s1: float=float(p.act.get("spin_end",.88))
			var su:=clampf((u-s0)/maxf(.05,s1-s0),0.0,1.0)
			if u<s0:
				v=_mix(entry if entry.size()==7 else idle,seq[0],smoothstep(0.0,s0,u))
			elif u<=s1:
				v=_mix(seq[1],seq[2],.5+.5*sin(su*spin_turns*TAU))
				spin_angle=su*spin_turns*TAU
				v[0]=0.25*sin(su*spin_turns*TAU)
				v[5]=.42
			else:
				v=_mix(seq[2],idle,smoothstep(s1,1.0,u))
		elif u<ready:
			v=_mix(entry if entry.size()==7 else idle,seq[0],smoothstep(0.0,ready,u))
		elif u<h:
			v=_mix(seq[0],seq[1],smoothstep(ready,h,u))
		elif u<end:
			v=_mix(seq[1],seq[2],smoothstep(h,end,u))
		else:
			v=_mix(seq[2],idle,smoothstep(end,1.0,u))
		var jh: float=float(p.act.get("jump_h",0.0))
		if jh>0.0:
			var j0: float=float(p.act.get("jump_start",.05))
			var j1: float=float(p.act.get("jump_end",h+.03))
			if u>=j0 and u<=j1:
				var ju:=clampf((u-j0)/maxf(.05,j1-j0),0.0,1.0)
				jump_y=sin(PI*ju)*jh
	if p.get("parry")>0.0 and not active:
		v=_mix(v,KAT[6][0],smoothstep(0.0,.08,.48-float(p.get("parry"))))
	if not active and previous.size()==7:
		var old_yaw: float=previous[0]
		v=_mix(previous,v,1.0-exp(-dt*20.0))
		v[0]=lerp_angle(old_yaw,idle[0],1.0-exp(-dt*20.0))
	previous=v.duplicate()
	rig.position.y=jump_y if active and jump_y>0.0 else move_toward(rig.position.y,0.0,dt*18.0)
	if spin_angle!=0.0:
		rig.rotation.y=p.yaw+spin_angle
	var axis:=Vector3(sin(v[0])*cos(v[1]),sin(v[1]),cos(v[0])*cos(v[1])).normalized()
	if feet.has("pelvis"):
		_joint("pelvis",Basis(Vector3.UP,float(v[5])*.44)*Basis(Vector3.RIGHT,float(v[6])*.38))
		_joint("spine",Basis(Vector3.UP,float(v[5])*.48)*Basis(Vector3.RIGHT,float(v[6])*.64))
	_joint("chest",Basis(Vector3.UP,float(v[5]))*Basis(Vector3.RIGHT,float(v[6])))
	if feet.has("foot_l") and feet.has("foot_r") and feet.has("pelvis"):
		var step:=sin(PI*u) if active else 0.0
		var crouch_extra: float=float(p.act.get("crouch",0.0))*sin(PI*clampf(u/.55,0.0,1.0)) if active else 0.0
		var pel_id: int=feet.pelvis
		var lower: float=((.08 if fal else .055)*step+crouch_extra+(.045 if fal else .028)*(1.0-locomotion))*(1.0-clampf(jump_y*.8,0.0,1.0))
		sk.set_bone_pose_position(pel_id,sk.get_bone_pose_position(pel_id)+Vector3.DOWN*lower)
		var walk_dir:=p.velocity.rotated(Vector3.UP,-p.yaw)
		walk_dir.y=0.0
		walk_dir=walk_dir.normalized() if walk_dir.length_squared()>.01 else Vector3.BACK
		var air_tuck:=clampf(jump_y*.45,0.0,.35)
		for side in ["l","r"]:
			var base: Vector3=(rest["foot_"+side] as Transform3D).origin
			var sign_: float=1.0 if side=="l" else -1.0
			var lead: float=1.0 if (side=="l")==(g%2==0) else -1.0
			base.x+=sign_*(.09 if fal else .035)
			if not active: base.z+=sign_*(.08 if fal else .15)*(1.0-locomotion)
			var cycle:=fmod(gait+(.5 if side=="l" else 0.0),1.0)
			var stride: float=.36 if fal else .45
			var along:=lerpf(stride,-stride,cycle/.58) if cycle<.58 else lerpf(-stride,stride,smoothstep(.58,1.0,cycle))
			var lift:=0.0 if cycle<.58 else sin(PI*(cycle-.58)/.42)*(.14 if fal else .22)
			var walk_weight:=locomotion*(1.0-step*.65)*(1.0-clampf(jump_y,0.0,1.0))
			base+=walk_dir*along*walk_weight+Vector3.UP*lift*walk_weight
			base.x+=sign_*step*(.10 if fal else .045)
			base.z+=lead*step*(.15 if fal else .22)
			if air_tuck>0.01:
				base.y+=air_tuck*(1.1 if side=="l" else .75)
				base.z+=-air_tuck*.45 if side=="l" else air_tuck*.35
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

## Aggiornamento dedicato per Shuriken e Mago: pose asimmetriche naturali per mano destra e sinistra!
func _aggiorna_dual(dt: float,mago: bool,active: bool,u: float,h: float) -> void:
	var list: Array=MAG_D if mago else SHU_D
	var g:=clampi(int(p.act.get("lab",0)),0,list.size()-1)
	# Shuriken: guardia shinobi obliqua (mano sx avanti, dx al fianco) -> corsa ninja con braccia indietro!
	# Mago: posa regale asimmetrica (mano dx alta, sx morbida al fianco) -> scivolata arcana fluida!
	var guard: Array=[-.24,-.08,.34, .26,-.20,.26, -.16,-.04] if mago else [-.30,-.26,.16, .22,-.14,.36, -.30,.14]
	var carry: Array=[-.32,-.26,.04, .32,-.26,.04, 0,.18] if mago else [-.32,-.30,-.06, .32,-.30,-.06, 0,.34]
	var idle:=_mix(guard,carry,locomotion)
	var breath:=sin(phase*(2.4 if mago else 3.0))
	idle[1]+=breath*(.024 if mago else .014)*(1.0-locomotion)
	idle[4]-=breath*(.020 if mago else .010)*(1.0-locomotion)
	idle[6]+=sin(gait*TAU)*(.08 if mago else .14)*locomotion
	var current_serial: int=p.act.get("lab_serial",-1)
	if active and current_serial!=serial:
		serial=current_serial
		entry=previous.duplicate() if previous.size()==8 else idle.duplicate()
	var v:=idle.duplicate()
	var jump_y:=0.0
	var spin_angle:=0.0
	if active:
		var seq: Array=list[g]
		var ready:=h*.52
		var end:=minf(.88,h+.18)
		var flicker: float=float(p.act.get("flicker",0.0))
		var spin_turns: float=float(p.act.get("spin_turns",0.0))
		if flicker>0.0:
			v=_mix(seq[0],seq[1],.5+.5*sin(u*flicker*TAU))
		elif spin_turns>0.0:
			var s0: float=float(p.act.get("spin_start",ready))
			var s1: float=float(p.act.get("spin_end",.88))
			var su:=clampf((u-s0)/maxf(.05,s1-s0),0.0,1.0)
			v=_mix(seq[0],seq[1],smoothstep(0.0,s0,u)) if u<s0 else (_mix(seq[1],seq[2],.5+.5*sin(su*spin_turns*TAU)) if u<=s1 else _mix(seq[2],idle,smoothstep(s1,1.0,u)))
			if u>=s0 and u<=s1: spin_angle=su*spin_turns*TAU
		elif u<ready:
			v=_mix(entry if entry.size()==8 else idle,seq[0],smoothstep(0.0,ready,u))
		elif u<h:
			v=_mix(seq[0],seq[1],smoothstep(ready,h,u))
		elif u<end:
			v=_mix(seq[1],seq[2],smoothstep(h,end,u))
		else:
			v=_mix(seq[2],idle,smoothstep(end,1.0,u))
		var jh: float=float(p.act.get("jump_h",0.0))
		if jh>0.0:
			var j0: float=float(p.act.get("jump_start",.05))
			var j1: float=float(p.act.get("jump_end",h+.03))
			if u>=j0 and u<=j1:
				jump_y=sin(PI*clampf((u-j0)/maxf(.05,j1-j0),0.0,1.0))*jh
	if not active and previous.size()==8:
		v=_mix(previous,v,1.0-exp(-dt*18.0))
	previous=v.duplicate()
	var hover_y: float=(.14+sin(phase*2.6)*.05) if mago else 0.0
	rig.position.y=(jump_y+hover_y) if active and jump_y>0.0 else move_toward(rig.position.y,hover_y,dt*16.0)
	if spin_angle!=0.0:
		rig.rotation.y=p.yaw+spin_angle
	if feet.has("pelvis"):
		_joint("pelvis",Basis(Vector3.UP,float(v[6])*.42)*Basis(Vector3.RIGHT,float(v[7])*.36))
		_joint("spine",Basis(Vector3.UP,float(v[6])*.48)*Basis(Vector3.RIGHT,float(v[7])*.62))
	_joint("chest",Basis(Vector3.UP,float(v[6]))*Basis(Vector3.RIGHT,float(v[7])))
	if feet.has("foot_l") and feet.has("foot_r") and feet.has("pelvis"):
		var step:=sin(PI*u) if active else 0.0
		var pel_id: int=feet.pelvis
		var lower: float=((.02 if mago else .065)*step+(.01 if mago else .055)*(1.0-locomotion))*(1.0-clampf(jump_y*.8,0.0,1.0))
		sk.set_bone_pose_position(pel_id,sk.get_bone_pose_position(pel_id)+Vector3.DOWN*lower)
		var walk_dir:=p.velocity.rotated(Vector3.UP,-p.yaw)
		walk_dir.y=0.0
		walk_dir=walk_dir.normalized() if walk_dir.length_squared()>.01 else Vector3.BACK
		var air_tuck:=clampf((jump_y+hover_y*.4)*.45,0.0,.35)
		for side in ["l","r"]:
			var base: Vector3=(rest["foot_"+side] as Transform3D).origin
			var sign_: float=1.0 if side=="l" else -1.0
			base.x+=sign_*(.04 if mago else .08)
			if not active: base.z+=sign_*(.06 if mago else .18)*(1.0-locomotion)
			var cycle:=fmod(gait+(.5 if side=="l" else 0.0),1.0)
			var stride: float=.38 if mago else .46
			var along:=lerpf(stride,-stride,cycle/.58) if cycle<.58 else lerpf(-stride,stride,smoothstep(.58,1.0,cycle))
			var lift:=0.0 if cycle<.58 else sin(PI*(cycle-.58)/.42)*(.12 if mago else .22)
			var walk_weight:=locomotion*(1.0-step*.65)*(1.0-clampf(jump_y,0.0,1.0))
			base+=walk_dir*along*walk_weight+Vector3.UP*lift*walk_weight
			if air_tuck>0.01:
				base.y+=air_tuck*(1.0 if side=="l" else .65)
				base.z+=-air_tuck*.40 if side=="l" else air_tuck*.30
			_leg(side,base,Vector3(sign_*.15,0,1))
	var center: Vector3=(sk.get_bone_global_pose(bones.uarm_l).origin+sk.get_bone_global_pose(bones.uarm_r).origin)*.5
	var sh_r:=sk.get_bone_global_pose(bones.uarm_r).origin
	var sh_l:=sk.get_bone_global_pose(bones.uarm_l).origin
	var reach_r: float=(rest.uarm_r as Transform3D).origin.distance_to((rest.farm_r as Transform3D).origin)+(rest.farm_r as Transform3D).origin.distance_to((rest.hand_r as Transform3D).origin)-.055
	var at_r: Vector3=sh_r+(center+Vector3(v[0],v[1],v[2])-sh_r).limit_length(reach_r)
	var at_l: Vector3=sh_l+(center+Vector3(v[3],v[4],v[5])-sh_l).limit_length(reach_r)
	var dir_r: Vector3=(at_r-sh_r).normalized()
	var dir_l: Vector3=(at_l-sh_l).normalized()
	# L'asse del palmo è perpendicolare all'avambraccio (hint = dir lungo il braccio): polsi e gomiti sempre dritti e naturali!
	var axis_r: Vector3=Vector3.UP if absf(dir_r.dot(Vector3.UP))<.85 else Vector3.BACK
	var axis_l: Vector3=Vector3.UP if absf(dir_l.dot(Vector3.UP))<.85 else Vector3.BACK
	var hr:=_arm("r",at_r,axis_r,Vector3(-.85,-.55,-.30),dir_r)
	hr=_arm("r",at_r-hr*(palmi.r.at as Vector3),axis_r,Vector3(-.85,-.55,-.30),dir_r)
	var hl:=_arm("l",at_l,axis_l,Vector3(.85,-.55,-.30),dir_l)
	hl=_arm("l",at_l-hl*(palmi.l.at as Vector3),axis_l,Vector3(.85,-.55,-.30),dir_l)
	var hold_w:=Basis.IDENTITY if mago else (Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.UP,.4))
	if rig.weapons.has("r"):
		rig.weapons.r.basis=hold_w
		rig.weapons.r.position=palmi.r.at
	if rig.weapons.has("l"):
		rig.weapons.l.basis=hold_w
		rig.weapons.l.position=palmi.l.at
	grip_samples+=1
