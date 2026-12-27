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
	var mani := AnimBuilder.new(sk).mani if stile in ["mago","shuriken"] else {}
	for b in ["clav_l","clav_r","neck","head","chest","uarm_l","farm_l","hand_l","uarm_r","farm_r","hand_r"]:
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
					var chiusa := sk.get_bone_rest(id).basis.get_rotation_quaternion()
					var nome := sk.get_bone_name(id)
					var fattore := .86 if stile == "mago" else (.46 if j < 2 else .16)
					var aperta := chiusa
					if mani.has(nome):
						var base := sk.get_bone_global_rest(id).basis
						var parent := sk.get_bone_global_rest(sk.get_bone_parent(id)).basis
						aperta = (parent.inverse() * Basis(AnimBuilder._pot(mani[nome], fattore)) * base).orthonormalized().get_rotation_quaternion()
					dita[side].append([id, chiusa, aperta])
					if j>0 and k==0: points.append(sk.get_bone_global_rest(id).origin)
		var center:= h.origin
		if points.size()==4:
			center=(points[0]+points[1]+points[2]+points[3])/4.0
		else:
			center=h.origin+(h.origin-(rest["farm_"+side] as Transform3D).origin).normalized()*.08
		var largo:= (points[0]-points[3]).normalized() if points.size()==4 else Vector3.UP
		var nocche := h.origin.lerp(center, .74)
		var perno := sk.find_bone("weapon_" + side)
		if perno >= 0 and points.size() == 4 and stile in ["katana", "falce"]:
			nocche = sk.get_bone_global_rest(perno).origin - largo * .031
		palmi[side]={"at":h.affine_inverse()*nocche,"basis":AnimBuilder.frame(largo,(center-h.origin).normalized())}
	for n in ["pelvis","spine","thigh_l","shin_l","foot_l","thigh_r","shin_r","foot_r"]:
		var id:=sk.find_bone(n)
		if id>=0:
			feet[n]=id
			rest[n]=sk.get_bone_global_rest(id)
	if stile == "pugnali":
		return
	for side in rig.weapons:
		var w: MeshInstance3D = rig.weapons[side]
		(w.get_parent() as BoneAttachment3D).bone_name = "hand_" + side
		w.position = palmi[side].at
		if stile == "shuriken":
			# Piano della stella fra pollice e indice, solidale al polso anche nel lancio.
			_apri_dita()
			var pollice := sk.find_bone("dito02_" + side)
			var indice := sk.find_bone("dito12_" + side)
			if pollice < 0 or indice < 0:
				continue
			var inv := sk.get_bone_global_pose(bones["hand_" + side]).affine_inverse()
			var a := inv * sk.get_bone_global_pose(pollice).origin
			var b := inv * sk.get_bone_global_pose(indice).origin
			var pinza := (a + b) * .5
			var normale := (b - a).normalized()
			var x := pinza.cross(normale).normalized()
			var y := normale.cross(x)
			w.basis = Basis(x, y, normale)
			w.position = pinza + y * .065
		elif stile == "mago":
			w.basis = Basis.IDENTITY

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

# Per ogni disciplina: metri per ciclo, altezza del recupero, busto in
# corsa, larghezza aggiuntiva per piede, piede avanzato, torsione a riposo.
const PASSI := {
	"katana":   [2.78, .29, .30, .038, .132, -.30],
	"falce":    [3.05, .34, .34, .104, .082, .19],
	"shuriken": [2.44, .31, .46, .044, -.145, .38],
	"mago":     [2.68, .21, .16, .025, .085, -.14],
	"pugnali":  [2.60, .26, .27, .046, -.080, .18],
}

func _passo(spec: Array, rifugio: bool, respiro: float) -> void:
	var a := gait * TAU
	var peso := sin(a) * locomotion
	var spinta := sin(2.0 * a - .38) * locomotion
	var fal := stile == "falce"
	var t := locomotion
	var avanti := Vector3.BACK
	if not rifugio and p.velocity.length_squared() > .01:
		var v := p.velocity.rotated(Vector3.UP, -p.yaw)
		avanti = Vector3(v.x, 0, v.z).normalized()
	var ampiezza: float = spec[3]
	var lato := .025 * sin(phase * .81) if rifugio else 0.0
	var piega := .015 + ampiezza * .12 if rifugio else .046 + ampiezza * .32
	var calo := lerpf(piega, .09 if fal else .075, t) + spinta * (.035 if fal else .024)
	var centro := Vector3(lato - peso * .028, -calo + respiro * .003, -.012)
	var id: int = feet.pelvis
	sk.set_bone_pose_position(id, sk.get_bone_rest(id).origin + sk.get_bone_global_pose(sk.get_bone_parent(id)).basis.inverse() * centro)
	var giro := lerpf(spec[5], -.23 if stile == "katana" else .0, t)
	var china := lerpf(.015 if rifugio else .105, spec[2], t) + .014 * spinta
	_joint("pelvis", Basis(Vector3.UP, giro * .32 - peso * .12) * Basis(Vector3.RIGHT, china * .23))
	for side in ["r", "l"]:
		var dx := 1.0 if side == "l" else -1.0
		var piede: Vector3 = rest["foot_" + side].origin
		piede.x += dx * lerpf(ampiezza, .015 if fal else -.024, t)
		piede.z += dx * float(spec[4]) * (1.0 - t)
		# Appoggio a velocità costante, tallone che sale prima del ginocchio.
		var f := fmod(gait + (.5 if side == "l" else 0.0), 1.0)
		var contatto := .86 / float(spec[0])
		var volo := clampf((f - contatto) / (1.0 - contatto), 0.0, 1.0)
		var z := .43 - f * float(spec[0]) if f < contatto else lerpf(-.43, .43, smoothstep(.08, .91, volo))
		var alza := sin(PI * volo) * (1.0 + .38 * cos(PI * volo))
		piede += (avanti * z + Vector3.UP * alza * float(spec[1])) * t
		_leg(side, piede, Vector3(dx * .16, 0, 1))
		var caviglia: int = feet["foot_" + side]
		var punta := .65 * alza * (1.0 - volo) - .12 * sin(PI * volo)
		var rot := Basis(Vector3.UP, dx * .14 * (1.0 - t)) * Basis(Vector3.RIGHT, punta * t)
		var parent := sk.get_bone_global_pose(feet["shin_" + side]).basis
		var suola: Basis = rot * rest["foot_" + side].basis
		sk.set_bone_pose_rotation(caviglia, (parent.inverse() * suola).orthonormalized().get_rotation_quaternion())
	# Il giro originale ha la precedenza su busto, polso e dita.
	if stile == "pugnali":
		_pugnali(giro, respiro)
		return
	var torsione := peso * (.10 if fal else .16)
	_joint("spine", Basis(Vector3.UP, giro * .35 + torsione) * Basis(Vector3.RIGHT, china * .42))
	_joint("chest", Basis(Vector3.UP, giro * .33 + torsione) * Basis(Vector3.RIGHT, china * .35 - .013 * respiro))
	_joint("neck", Basis(Vector3.UP, -.36 * giro) * Basis(Vector3.RIGHT, -.40 * china))
	_joint("head", Basis(Vector3.UP, -.45 * giro - torsione + .045 * sin(phase)) * Basis(Vector3.RIGHT, -.40 * china))
	for side in ["l", "r"]:
		_joint("clav_" + side, Basis.IDENTITY)

func _pugnali(giro: float, respiro: float) -> void:
	var peso := 1.0
	if rig.cur != "menu" and rig.ap != null:
		var pos := rig.ap.current_animation_position
		peso = 1.0 - smoothstep(.0, .32, minf(pos, rig.ap.current_animation_length - pos))
	if peso <= .001:
		return
	# Tieni il petto alto e le braccia sciolte. Ai bordi del gesto
	# raccorda queste rotazioni alle chiavi animate del giocoliere.
	var originali := {}
	if peso < 1.0:
		for id in bones.values():
			originali[id] = sk.get_bone_pose_rotation(id)
		for side in dita:
			for d in dita[side]:
				originali[d[0]] = sk.get_bone_pose_rotation(d[0])
		originali[feet.spine] = sk.get_bone_pose_rotation(feet.spine)
	_joint("spine", Basis(Vector3.UP, giro * .4))
	_joint("chest", Basis(Vector3.UP, giro * .3) * Basis(Vector3.RIGHT, -.018 * respiro))
	_joint("neck", Basis(Vector3.UP, -giro * .5))
	_joint("head", Basis(Vector3.UP, -giro * .28 + .07 * respiro))
	for side in ["r", "l"]:
		var dx := 1.0 if side == "l" else -1.0
		_joint("clav_" + side, Basis.IDENTITY)
		var spalla := sk.get_bone_global_pose(bones["uarm_" + side]).origin
		var offset := Vector3(.10, -.51, .045) if side == "l" else Vector3(-.085, -.37, .25 + .018 * respiro)
		_arm(side, spalla + offset, Vector3(0, .38 if side == "r" else .13, 1).normalized(), Vector3(dx * .6, -.78, -.55))
	for id in originali:
		var rot: Quaternion = originali[id]
		sk.set_bone_pose_rotation(id, rot.slerp(sk.get_bone_pose_rotation(id), peso))

func _mani_libere(rifugio: bool, respiro: float) -> void:
	var mago := stile == "mago"
	for side in ["r", "l"]:
		var dx := 1.0 if side == "l" else -1.0
		var swing := dx * cos(gait * TAU - .62)
		var spalla := sk.get_bone_global_pose(bones["uarm_" + side]).origin
		var offset: Vector3
		var asse: Vector3
		if mago:
			# Una mano sorregge l'elemento, l'altra lo modella. In corsa si
			# alternano, senza traslare il personaggio sopra il terreno.
			if rifugio:
				offset = Vector3(.085, -.43, .20) if side == "l" else Vector3(.055, -.12 + .037 * respiro, .37)
			else:
				offset = Vector3(dx * .085, -.20, .34).lerp(Vector3(dx * .081, -.31 + .10 * swing, .14 + .26 * swing), locomotion)
			asse = Vector3(dx, .28 + .2 * respiro, .09).normalized()
		else:
			# Stella pronta al lancio sul lato destro, seconda mano in equilibrio.
			if rifugio:
				offset = Vector3(.08,-.48,.085) if side == "l" else Vector3(.095,-.10,.27 + respiro * .02)
			else:
				var guardia := Vector3(.055,-.23,.38) if side == "l" else Vector3(.046,-.12,.25)
				var scatto := Vector3(.10,-.31,-.27 + .15 * swing) if side == "l" else Vector3(.10,-.15 + .07 * swing,.26 + .10 * swing)
				offset = guardia.lerp(scatto, locomotion)
			asse = Vector3(dx * .74, .55, .28).normalized()
		var gomito := Vector3(dx * .84, -.83, -.55)
		_arm(side, spalla + offset, asse, gomito)
	_apri_dita()

func _apri_dita() -> void:
	for side in ["r", "l"]:
		for d in dita[side]:
			sk.set_bone_pose_rotation(d[0], d[2])

func _riposo(dt: float, rifugio: bool) -> void:
	var spec: Array = PASSI[stile]
	var respiro := sin(phase * (1.62 if rifugio else 2.4))
	_passo(spec, rifugio, respiro)
	if stile == "pugnali":
		return
	if stile in ["mago","shuriken"]:
		_mani_libere(rifugio, respiro)
		return
	var fal := stile == "falce"
	var v: Array
	if rifugio:
		# Filo della katana basso, fuori dalla gamba. Falce alta, taglio all'esterno.
		v = [-1.21,1.06,-.17,-.19,.28,.19,.015] if fal else [-1.10,-.58,-.12,-.41,.29,-.30,.015]
		v[1] += .023 * respiro
	else:
		var passo := cos(gait * TAU - .6)
		var ferma := [-1.25,.84,-.14,-.17,.31,.19,.10] if fal else [-.42,.51,-.08,-.24,.39,-.30,.10]
		var corsa := [-1.98,.51,-.20,-.22,.19,.0,.34] if fal else [-2.30,.08,-.22,-.35,.105,-.23,.30]
		v = _mix(ferma, corsa, locomotion)
		v[0] += passo * locomotion * (.14 if fal else .065)
		v[1] += sin(gait * TAU * 2.0 - .65) * locomotion * (.075 if fal else .032)
		if previous.size() == 7:
			var alpha := 1.0 - exp(-dt * 22.0)
			v[0] = lerp_angle(previous[0], v[0], alpha)
			for i in range(1,5):
				v[i] = lerpf(previous[i], v[i], alpha)
	v[3] += .008 * respiro * (1.0 - locomotion)
	previous = v.duplicate()
	_presa(v, -.96 if fal and rifugio else (-.30 if fal else -.09))

func aggiorna(dt: float) -> void:
	if not feet.has("foot_r") or not feet.has("foot_l"):
		return
	phase += dt
	if p == null:
		_riposo(dt, true)
		return
	if p.dead or rig.act in ["death","hit","stun","dash","dash_b"]:
		rig.position.y=move_toward(rig.position.y,0.0,dt*14.0)
		return
	var fal:=stile=="falce"
	var dual:=stile in ["shuriken","mago"]
	var active: bool=p.act.has("lab")
	var speed:=Vector2(p.velocity.x,p.velocity.z).length()
	locomotion=move_toward(locomotion,clampf(speed/3.2,0.0,1.0),dt*9.0)
	gait = fmod(gait + minf(speed, 9.0) * dt / float(PASSI[stile][0]), 1.0)
	if p.act.is_empty() and (dual or p.get("parry") <= 0.0):
		rig.position.y = move_toward(rig.position.y, 0.0, dt * 18.0)
		_riposo(dt, false)
		return
	if dual:
		# Durante il lancio l'AnimationTree governa il corpo e il polso.
		_apri_dita()
		return
	var u:=clampf(float(p.act.get("t",0.0))/maxf(.01,float(p.act.get("dur",.5))),0,1)
	var h:=clampf(float(p.act.get("hit",.24))/maxf(.01,float(p.act.get("dur",.5))),.18,.78)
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
	var roll: float=(.16 if fal else -.09)*sin(PI*u) if active else (.12 if fal else .0)
	_presa(v, roll)

func _presa(v: Array, roll: float) -> void:
	var fal := stile == "falce"
	var axis:=Vector3(sin(v[0])*cos(v[1]),sin(v[1]),cos(v[0])*cos(v[1])).normalized()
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
	var pole:=Vector3(-.66,-.81,-.29) if p == null else Vector3(-.85,-.45,-.18)
	var hint_r: Vector3=(at-sk.get_bone_global_pose(bones.uarm_r).origin).normalized()
	var h_r:=_arm("r",at,axis,pole,hint_r)
	h_r=_arm("r",at-h_r*(palmi.r.at as Vector3),axis,pole,hint_r)
	var x:=Vector3(cos(v[0]),0,-sin(v[0])).normalized()
	x=x.rotated(axis,roll)
	var orient:=Basis(x,axis,x.cross(axis).normalized())
	var w: MeshInstance3D=rig.weapons.r
	w.basis=h_r.inverse()*orient
	w.position=palmi.r.at
	var right:=sk.get_bone_global_pose(bones.hand_r)*w.position
	var grip: Vector3=right-axis*spacing
	var lp:=Vector3(.72,-.65,-.28) if p == null else Vector3(.85,-.36,-.15)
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
	if stile in ["mago","shuriken"]:
		# Allinea le dita all'avambraccio senza far scattare il polso
		# quando il gomito raggiunge la massima flessione.
		axis = (axis - av * axis.dot(av)).normalized()
	if absf(av.dot(axis))>.96: av=Vector3.RIGHT if absf(axis.dot(Vector3.RIGHT))<.8 else Vector3.BACK
	var c:=AnimBuilder.frame(axis,av)*(palmi[side].basis as Basis).inverse()*rh.basis
	var pb:=sk.get_bone_global_pose(sk.get_bone_parent(bones[u])).basis
	sk.set_bone_pose_rotation(bones[u],(pb.inverse()*a).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(bones[f],(a.inverse()*b).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(bones[h],(b.inverse()*c).orthonormalized().get_rotation_quaternion())
	for d in dita[side]: sk.set_bone_pose_rotation(d[0],d[1])
	return c
