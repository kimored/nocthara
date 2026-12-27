extends RefCounted
## Pose per disciplina, appoggi e prese a una e due mani.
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
	var mani := AnimBuilder.new(sk).mani if stile != "pugnali" else {}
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
					var fattore := (.46 if j < 2 else .16) if stile == "shuriken" else .91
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
	# I quattro tagli restano tra cintura e spalla. Nessuna carica sopra la testa.
	[[-1.28,.49,-.148,-.247,.28,-.35,.055],[-.04,.04,-.048,-.288,.461,.08,.173],[1.16,-.32,.154,-.364,.33,.51,.159]],
	[[1.27,-.28,.146,-.376,.28,.46,.154],[.03,.115,-.031,-.287,.477,.02,.168],[-1.27,.53,-.147,-.239,.30,-.46,.079]],
	[[-1.48,.10,-.17,-.347,.241,-.49,.18],[-.025,.07,-.04,-.302,.48,.015,.19],[1.39,.025,.173,-.318,.245,.58,.15]],
	[[1.37,-.31,.148,-.401,.261,.57,.205],[.028,.138,-.036,-.289,.486,.01,.219],[-1.23,.585,-.162,-.216,.314,-.53,.057]],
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
	[[-.84,1.24,-.154,.095,.203,-.41,-.09],[.0,.07,-.04,-.27,.476,.07,.29],[.46,-.57,.091,-.408,.325,.28,.40]],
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

func _leg(side: String,target: Vector3,pole: Vector3,rot: Basis) -> void:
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
	sk.set_bone_pose_rotation(feet[h],(b.inverse()*rot*rh.basis).orthonormalized().get_rotation_quaternion())

const STRIDE := [0.34, 0.29605, 0.24881, 0.19967, 0.15, 0.10093, 0.05256, 0.00472, -0.04274, -0.09, -0.13722, -0.18461, -0.2324, -0.28079, -0.33, -0.37949, -0.42562, -0.46402, -0.49027, -0.5, -0.49992, -0.49936, -0.49784, -0.49488, -0.49, -0.47547, -0.44562, -0.40303, -0.3503, -0.29, -0.22449, -0.15512, -0.08301, -0.00926, 0.065, 0.13847, 0.20902, 0.27434, 0.3321, 0.38, 0.41623, 0.44109, 0.45541, 0.46, 0.45421, 0.43784, 0.41237, 0.37926]
const HEEL := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.00092, 0.00421, 0.01064, 0.021, 0.03587, 0.05508, 0.07825, 0.105, 0.13475, 0.16607, 0.19731, 0.22681, 0.25292, 0.274, 0.28875, 0.29726, 0.3, 0.29596, 0.28497, 0.2687, 0.24884, 0.22704, 0.205, 0.18412, 0.16477, 0.14702, 0.13098, 0.11674, 0.10438, 0.094, 0.08547, 0.07781, 0.06982, 0.06028, 0.048, 0.0326, 0.01697, 0.00487]
const PITCH := [-0.045, -0.02739, -0.0151, -0.0071, -0.00241, 0.0, 0.00126, 0.00307, 0.00725, 0.01562, 0.03, 0.06402, 0.12605, 0.21006, 0.31, 0.41996, 0.5345, 0.64831, 0.75608, 0.85249, 0.93224, 0.99, 1.02469, 1.0425, 1.04906, 1.05, 1.0311, 0.97925, 0.9017, 0.80574, 0.69862, 0.58762, 0.48, 0.38167, 0.29315, 0.21357, 0.14208, 0.07784, 0.02, -0.0318, -0.07587, -0.11005, -0.13215, -0.14, -0.13342, -0.11645, -0.09327, -0.06806]
const COMPRESSION := [0.05, 0.05546, 0.06073, 0.06575, 0.07047, 0.07484, 0.07881, 0.08231, 0.08529, 0.08771, 0.0895, 0.09062, 0.091, 0.09076, 0.09005, 0.08889, 0.08731, 0.08532, 0.08294, 0.0802, 0.07712, 0.07371, 0.07, 0.06602, 0.06183, 0.0575, 0.0531, 0.0487, 0.04438, 0.04021, 0.03625, 0.03258, 0.02926, 0.02638, 0.024, 0.02217, 0.02083, 0.01992, 0.01936, 0.01908, 0.019, 0.01973, 0.02177, 0.02492, 0.02896, 0.0337, 0.03893, 0.04443]
const HIPS := [1.0, 0.9905, 0.96301, 0.91901, 0.86, 0.78748, 0.70298, 0.60803, 0.50415, 0.39288, 0.27574, 0.15427, 0.03, -0.09548, -0.22027, -0.34241, -0.45995, -0.57093, -0.67338, -0.76535, -0.84487, -0.91, -0.95879, -0.98939, -1.0, -0.98991, -0.9606, -0.91348, -0.85, -0.77167, -0.68036, -0.57804, -0.46667, -0.34821, -0.22464, -0.09792, 0.03, 0.15717, 0.28176, 0.40196, 0.51598, 0.622, 0.71821, 0.80282, 0.87402, 0.93, 0.96938, 0.99247]
const ARMS := [0.9, 0.95413, 0.98818, 1.0, 0.99257, 0.97046, 0.93398, 0.8834, 0.81902, 0.74112, 0.65, 0.54627, 0.43189, 0.30914, 0.18029, 0.04763, -0.08656, -0.22, -0.35037, -0.47523, -0.59209, -0.69848, -0.79192, -0.86992, -0.93, -0.9705, -0.99303, -1.0, -0.98968, -0.96015, -0.91358, -0.85212, -0.77793, -0.69317, -0.6, -0.50036, -0.39534, -0.28577, -0.17254, -0.05648, 0.06153, 0.18064, 0.3, 0.4184, 0.53329, 0.64179, 0.741, 0.82803]
const SHIFT := [-0.22, -0.33051, -0.45502, -0.58465, -0.71057, -0.82392, -0.91584, -0.97748, -1.0, -0.98665, -0.94912, -0.89121, -0.81672, -0.72944, -0.63318, -0.53174, -0.42889, -0.32846, -0.23423, -0.15, -0.07771, -0.0119, 0.05477, 0.12963, 0.22, 0.33051, 0.45502, 0.58465, 0.71057, 0.82392, 0.91584, 0.97748, 1.0, 0.98665, 0.94912, 0.89121, 0.81672, 0.72944, 0.63318, 0.53174, 0.42889, 0.32846, 0.23423, 0.15, 0.07771, 0.0119, -0.05477, -0.12963]
const BREATH := [-1.0, -0.99889, -0.99417, -0.98375, -0.96552, -0.93739, -0.89727, -0.84306, -0.77266, -0.68398, -0.57524, -0.44821, -0.307, -0.15575, 0.00141, 0.16034, 0.31691, 0.46698, 0.60642, 0.73108, 0.83683, 0.91954, 0.97507, 0.99928, 0.99703, 0.98485, 0.96309, 0.93153, 0.89, 0.83849, 0.77782, 0.70901, 0.63307, 0.55104, 0.46393, 0.37276, 0.27854, 0.1823, 0.08507, -0.01215, -0.10833, -0.20245, -0.2935, -0.38044, -0.46227, -0.53796, -0.6065, -0.66753, -0.72147, -0.76882, -0.81005, -0.84567, -0.87615, -0.90199, -0.92367, -0.94168, -0.95652, -0.96865, -0.97839, -0.98598, -0.99166, -0.99566, -0.99823, -0.9996]
const BALANCE := [-0.9, -0.91285, -0.93154, -0.95279, -0.97332, -0.98985, -0.99908, -0.99996, -0.9993, -0.99698, -0.99199, -0.98329, -0.96985, -0.95065, -0.92464, -0.89081, -0.84812, -0.79555, -0.73205, -0.65661, -0.56187, -0.43813, -0.29202, -0.13061, 0.03901, 0.20978, 0.37461, 0.52643, 0.65816, 0.76272, 0.83304, 0.86877, 0.89392, 0.91232, 0.92503, 0.93309, 0.93757, 0.93952, 0.93999, 0.93896, 0.93215, 0.9181, 0.89578, 0.86414, 0.82215, 0.76878, 0.70299, 0.62374, 0.53, 0.42146, 0.30074, 0.17119, 0.03617, -0.10096, -0.23686, -0.36817, -0.49154, -0.60362, -0.70105, -0.78048, -0.83855, -0.87275, -0.8882, -0.89419]
const FOCUS := [0.0, 7e-05, 0.00053, 0.0018, 0.00427, 0.00833, 0.0144, 0.02287, 0.03414, 0.04861, 0.06667, 0.15786, 0.48615, 0.80769, 0.87999, 0.87954, 0.87767, 0.87337, 0.86563, 0.85343, 0.83577, 0.81163, 0.78, 0.68034, 0.4983, 0.3021, 0.16, 0.08431, 0.03729, 0.01212, 0.00197, 1e-05, -2e-05, -0.00018, -0.00066, -0.00165, -0.00333, -0.00588, -0.00947, -0.01429, -0.02052, -0.02834, -0.03793, -0.04947, -0.06315, -0.07913, -0.10037, -0.2831, -0.60171, -0.89381, -0.99999, -0.99686, -0.97903, -0.93355, -0.84547, -0.71048, -0.54701, -0.37461, -0.21283, -0.08122, 0.00068, 0.0175, 0.01166, 0.00389]
const FINGERS := [0.0, 0.0, 1e-05, 3e-05, 8e-05, 0.00016, 0.00027, 0.00044, 0.00065, 0.00093, 0.00127, 0.00169, 0.00219, 0.00279, 0.00348, 0.00429, 0.0052, 0.00624, 0.00741, 0.00871, 0.01016, 0.01176, 0.01352, 0.01545, 0.01755, 0.01984, 0.08377, 0.25321, 0.47157, 0.68191, 0.82729, 0.85576, 0.80734, 0.74524, 0.72046, 0.74907, 0.808, 0.87748, 0.93773, 0.96897, 0.96267, 0.93455, 0.88825, 0.82685, 0.75344, 0.67109, 0.58289, 0.49193, 0.40127, 0.31402, 0.23325, 0.16204, 0.10347, 0.06064, 0.03662, 0.02656, 0.01866, 0.0125, 0.00787, 0.00455, 0.00233, 0.00098, 0.00029, 4e-05]
# Curve di guida cicliche, campionate da Blender. Un ciclo comprende due passi.
func _curve(keys: Array, t: float) -> float:
	var frame := fposmod(t, 1.0) * keys.size()
	var k := int(frame)
	return lerpf(keys[k], keys[(k+1)%keys.size()], frame-k)

# Lunghezza del ciclo, recupero, inclinazione, base di appoggio, anticipo piede sinistro, busto.
const PASSI := {
	"katana": [3.15,.96,.29,.061,.14,-.38],
	"falce": [3.40,1.04,.28,.102,.105,.27],
	"shuriken": [2.96,1.02,.405,.045,-.142,.42],
	"mago": [3.08,.82,.16,.038,.09,-.24],
	"pugnali": [3.1,.95,.27,.065,-.106,.26],
}
var movimento := Vector3.BACK
var respiro := 0.0
var peso := 0.0
var sguardo := 0.0
var gesto := 0.0
var swing := 0.0
var passo := 0.0
var frenata := 0.0
var ultima_vel := 0.0
var _ultimo_stato := ""
var _ultime_rot := {}
var _ultimo_bacino := Vector3.ZERO
var _raccordo := 0.0
var _assi := {}
var _tempo_frame := 0.0
var _piede := -1
var richiamo := 0.0
var anticipo := 0.0

# Due tempi indipendenti. Lo sguardo parte prima del gesto, poi la
# spalla segue e il polso si rilassa per ultimo.
func _intenzione(t:float) -> float:
	var x := fposmod(t, 7.72)
	return smoothstep(1.12,2.18,x)*(1.0-smoothstep(3.21,4.76,x))

func _tempo(dt: float) -> void:
	_tempo_frame = dt
	phase += dt
	var spec: Array = PASSI[stile]
	var tempo := phase * (1.0 if p == null else 1.25)
	richiamo = _intenzione(tempo)
	anticipo = _intenzione(tempo+.39)
	respiro = _curve(BREATH,(tempo+.097*sin(1.44*tempo))/4.15)
	peso = _curve(BALANCE,tempo/10.25)
	sguardo = _curve(FOCUS,tempo/8.37)
	gesto = _curve(FINGERS,tempo/5.73)
	if p != null:
		var v := p.velocity.rotated(Vector3.UP,-p.yaw)
		v.y = 0.0
		var speed := v.length()
		if speed > .1:
			# Non incrociare le ginocchia durante un cambio di verso del joystick.
			var dir := Vector3(clampf(v.x/speed,-.59,.59),0,maxf(v.z/speed,.55)).normalized()
			movimento = movimento.lerp(dir,1.0-exp(-dt*17.0)).normalized()
		var target := smoothstep(.10, 4.65, speed)
		frenata = lerpf(frenata,clampf((ultima_vel-speed)/maxf(dt*65.0,.01),-1,1),1.0-exp(-dt*13.0))
		ultima_vel = speed
		locomotion = lerpf(locomotion,target,1.0-exp(-dt*(17.0 if target > locomotion else 13.0)))
		gait = fposmod(gait + dt * minf(speed,8.65) / float(spec[0]), 1.0)
		var appoggio := int(gait * 2.0)
		if _piede != appoggio and speed > 2.5 and p.act.is_empty() and p.is_inside_tree() and not p.dead:
			Audio.step(Run.cur.theme if Run.cur else "cata", p.hidden())
			if p.sprinting:
				VFX.burst("dust",p.global_position+Vector3.UP*.1,Vector3.UP,null,.6)
		_piede = appoggio if speed > 2.5 else -1
	swing = _curve(ARMS, gait) * locomotion
	passo = _curve(HIPS, gait) * locomotion

# Passi della combo. Le coordinate del piede portante sono memorizzate nella
# stanza. Lo spostamento misurato dopo le collisioni guida l'altro piede.
var impronte := {}
var sollevato := ""
var ultimo_lato := "r"
var avanzamento := 0.0
var da_piede := Transform3D.IDENTITY
var ultima_radice := Vector3.ZERO
var andatura := Vector3.ZERO

func _appoggi(dt:float) -> void:
	if not stile in ["katana","falce"] or p==null or not rig.is_inside_tree():
		return
	var base := p.act.has("base_falce") or p.act.has("base_katana")
	if p.dead or (not base and (not p.act.is_empty() or sollevato.is_empty())) or rig.act in ["dash","dash_b","hit","death","stun"]:
		impronte.clear()
		sollevato=""
		return
	var radice := rig.global_transform
	var delta := radice.origin-ultima_radice
	delta.y = .0
	ultima_radice = radice.origin
	var spec:Array = PASSI[stile]
	var dist := .0
	var lato := ""
	var obiettivo := {}
	var inizio := impronte.is_empty() or delta.length()>.47
	if inizio:
		andatura = Vector3.ZERO
		sollevato = ""
	else:
		andatura = andatura.lerp(delta/maxf(dt,.001),1.0-exp(-dt*30.0))
	for id in ["l","r"]:
		var s := 1.0 if id=="l" else -1.0
		var pos:Vector3 = rest["foot_"+id].origin
		pos += Vector3(s*float(spec[3]),0,s*float(spec[4]))
		var rot := Basis(Vector3.UP,s*(.13 if s>0 else .30)+float(spec[5])*.09)
		var meta := radice*Transform3D(rot,pos)
		obiettivo[id]=meta
		if inizio: impronte[id]=meta
		var errore := meta.origin.distance_to(impronte[id].origin)
		if errore>dist:
			dist=errore
			lato=id
	if sollevato=="" and dist>.052:
		var opposto := "l" if ultimo_lato=="r" else "r"
		if obiettivo[opposto].origin.distance_to(impronte[opposto].origin) > dist*.80:
			lato=opposto
		sollevato=lato
		da_piede=impronte[lato]
		avanzamento=.0
	if sollevato=="":
		if not base: impronte.clear()
		return
	var altro := "l" if sollevato=="r" else "r"
	var geo:Transform3D = obiettivo[sollevato]
	# Quando si cammina durante l'attacco il piede supera il baricentro.
	# In frenata l'anticipo si riduce a zero.
	var passo_m := .39 if stile=="falce" else .45
	geo.origin += (andatura*.073).limit_length(passo_m*.53)
	var ritardo:float = obiettivo[altro].origin.distance_to(impronte[altro].origin)
	avanzamento = minf(1.0,avanzamento+maxf(dt/.168,delta.length()/passo_m))
	if ritardo>.236: avanzamento=1.0
	var f := smoothstep(.0,1.0,avanzamento)
	var punto := da_piede.interpolate_with(geo,f)
	var arco := sin(avanzamento*PI)
	punto.origin.y += arco*clampf(da_piede.origin.distance_to(geo.origin)*.22,.034,.15)
	punto.basis *= Basis(Vector3.RIGHT,arco*(.26-.32*f))
	impronte[sollevato] = punto
	if avanzamento >= 1.0:
		ultimo_lato=sollevato
		sollevato=""

func _abbassa_anche(pel:int,inv:Transform3D) -> void:
	# La caviglia resta ancorata anche quando ci si gira per prendere
	# un nuovo bersaglio. Cede il bacino, entro la lunghezza della gamba.
	var cedi:=.0
	for lato in ["l","r"]:
		var anca := sk.get_bone_global_pose(feet["thigh_"+lato]).origin
		var gin:Vector3=rest["shin_"+lato].origin
		var reach:float=gin.distance_to(rest["thigh_"+lato].origin)+gin.distance_to(rest["foot_"+lato].origin)
		var suola:Vector3=inv*(impronte[lato] as Transform3D).origin
		var dif:=anca-suola
		var quota:=sqrt(maxf(.0,reach*reach*.992-dif.x*dif.x-dif.z*dif.z))
		cedi=maxf(cedi,dif.y-quota)
	if cedi>.0:
		var locale:=sk.get_bone_global_pose(sk.get_bone_parent(pel)).basis.inverse()
		sk.set_bone_pose_position(pel,sk.get_bone_pose_position(pel)+locale*Vector3.DOWN*minf(cedi,.133))


func _corpo(turn: float, lean: float, forza := 0.0, aria := 0.0, carico := 0.0) -> void:
	var casa := p == null
	var spec: Array = PASSI[stile]
	var lancia := not casa and (p.act.has("lancio_base") or p.act.has("incanto_base"))
	var r := locomotion * (1.0 - forza * (.0 if lancia else .78))
	var quiete := (1.0 - locomotion) * (1.0 - forza)
	var dx := 1.0 if stile in ["falce","katana","mago"] else -1.0
	var sposta := (dx * .069 + .034 * peso - dx*.046*richiamo) * quiete * (1.0 if casa else .44)
	var side := sposta + .033 * _curve(SHIFT,gait) * r - turn * .045 * forza
	var calo := .031 if casa else .048
	if casa:
		if stile == "katana": calo = .053+.006*richiamo
		if stile == "pugnali": calo = .119+.013*richiamo
	if stile == "falce": calo += .008
	# Ruota prima le anche, sposta il peso dietro nel caricamento e sul
	# piede guida al contatto. La torsione continua dopo l'impatto.
	var carica := 0.0
	var impatto := 0.0
	if not casa and (p.act.has("base_falce") or p.act.has("base_katana")):
		var u:float = p.act.t/p.act.dur
		var h:float = p.act.hit/p.act.dur
		carica = smoothstep(.0,h*.41,u)*(1.0-smoothstep(h*.44,h,u))
		impatto = smoothstep(h*.48,h+.027,u)*(1.0-smoothstep(h+.071,1.0,u))
		var amp := 1.0 if stile=="falce" else .68
		side += amp*(impatto*.050-carica*.043)
		calo += amp*(carica*.031+impatto*.014)
	var appoggio := _curve(COMPRESSION,gait)
	calo = lerpf(calo,appoggio * (1.14 if stile == "falce" else 1.0),r)
	calo += (carico + forza * .062) * (1.0 - aria) + .038 * absf(frenata)
	var base := Vector3(side,-calo+.003*respiro*quiete,-.018 + .042*frenata + .045*forza)
	base.z += .038*impatto-.047*carica
	var pel: int = feet.pelvis
	sk.set_bone_pose_position(pel,sk.get_bone_rest(pel).origin + sk.get_bone_global_pose(sk.get_bone_parent(pel)).basis.inverse()*base)
	var twist := .128 * passo * (1.0 - forza)
	var inclination := lean + .058*frenata
	if casa:
		inclination += .036*_intenzione(phase-.19) - .014*respiro
	var tilt := sposta * .77 + r * .043 * _curve(SHIFT,gait-.08)
	_joint("pelvis",Basis(Vector3.UP,turn*.38 + twist)*Basis(Vector3.BACK,tilt)*Basis(Vector3.RIGHT,inclination*.26))
	var inv := Transform3D.IDENTITY
	if not impronte.is_empty():
		inv = rig.global_transform.affine_inverse()
		_abbassa_anche(pel,inv)
	for side_id in ["r","l"]:
		var sign_ := 1.0 if side_id == "l" else -1.0
		if not impronte.is_empty():
			var locale:Transform3D=inv*impronte[side_id]
			_leg(side_id,locale.origin,Vector3(sign_*.31,0,1),locale.basis)
			continue
		var foot := "foot_" + str(side_id)
		var pos: Vector3 = rest[foot].origin
		var cycle := gait + (.5 if side_id=="l" else 0.0)
		var lift := _curve(HEEL,cycle)
		var along := _curve(STRIDE,cycle)
		# La caviglia sale sullo stacco. Le dita raggiungono il suolo prima del tallone.
		# Le anche caricano il colpo senza far scivolare le suole.
		var fisso := casa or p.act.has("base_katana") or p.act.has("base_falce") or p.act.has("lancio_base") or p.act.has("incanto_base")
		var apertura := 0.0 if fisso else forza
		pos.x += sign_ * lerpf(float(spec[3]) + apertura*.046,-.036,r)
		pos.z += sign_ * float(spec[4]) * (1.0 - r) * (1.0 + .48 * apertura)
		if casa:
			if stile == "katana":
				pos += Vector3(sign_*.106,0,-sign_*.182)
			elif stile == "pugnali":
				pos += Vector3(sign_*.096,0,-sign_*.146)
			elif stile == "mago":
				pos += Vector3(sign_*.035,0,-sign_*.032)
		pos += movimento * along * r * (float(spec[0])/3.22)
		pos.y += lift * float(spec[1]) * r
		if aria > 0.0:
			pos += Vector3(0, .20 + sign_*.07, -.15 * sign_) * aria
		var punta := _curve(PITCH,cycle) * r
		var toe := .13 if sign_ * dx > .0 else .30
		var rot := Basis(Vector3.UP, sign_ * lerpf(toe,.045,r) + (float(spec[5]) if fisso else turn)*.09) * Basis(Vector3.RIGHT,punta)
		if casa and stile in ["katana","pugnali"]:
			rot = Basis(Vector3.UP, sign_*.32 if stile=="katana" else sign_*.48-.085)
		_leg(side_id, pos, Vector3(sign_*(.58 if casa and stile in ["katana","pugnali"] else .19),0,1.0), rot)
	if stile=="pugnali":
		_pugnali(turn,respiro)
		return
	# Il petto controbilancia le anche. La testa segue in ritardo, gli occhi
	# restano diretti verso il bersaglio anche nel ritorno dal colpo.
	var costole := _curve(BREATH,phase/4.15-.045)
	var spalle := _curve(ARMS,gait-.038) * r
	# La testa smorza la torsione del bacino durante l'accelerazione.
	var ritardo := .038*_curve(ARMS,gait-.11)*r
	var onda := (.052-appoggio)*r
	var attesa := sguardo * quiete * (1.0 if casa else .23)
	_joint("spine",Basis(Vector3.UP,turn*.31-twist*.96)*Basis(Vector3.RIGHT,inclination*.43-.018*respiro)*Basis(Vector3.BACK,-tilt*.78))
	_joint("chest",Basis(Vector3.UP,turn*.31-.137*spalle+attesa*.085)*Basis(Vector3.RIGHT,inclination*.31 + onda*.36 - costole*.018)*Basis(Vector3.BACK,-tilt*.79))
	_joint("neck",Basis(Vector3.UP,-turn*.37 + .06*spalle)*Basis(Vector3.RIGHT,-inclination*.40+.034))
	var guarda_mano := anticipo * .19 if casa and stile == "shuriken" else 0.0
	_joint("head",Basis(Vector3.UP,-turn*.42+.076*spalle+ritardo+.135*attesa-guarda_mano)*Basis(Vector3.RIGHT,-inclination*.51+guarda_mano-.005*respiro)*Basis(Vector3.BACK,.028*peso))
	for side_id in ["r","l"]:
		var s := 1.0 if side_id == "l" else -1.0
		_joint("clav_"+side_id,Basis(Vector3.UP,-s*.088-.09*spalle)*Basis(Vector3.BACK,s*(-.074+.045*costole-.024*spalle*s+(.064*richiamo if casa and s<0.0 else .0))))

func _libero(lato: String, delta: Vector3, asse: Vector3, piega:=.0) -> void:
	var sign_ := 1.0 if lato=="l" else -1.0
	var spalla := sk.get_bone_global_pose(bones["uarm_"+lato]).origin
	var gomito := Vector3(sign_*(.39+piega),-.87,-.59)
	if stile=="katana" and lato=="l":
		gomito=Vector3(.88,-.25,-.68)
	if stile=="shuriken" and lato=="l":
		gomito=gomito.lerp(Vector3(.85,.21,-.78),locomotion)
	_arm(lato,spalla+delta.limit_length(.535),asse.normalized(),gomito)

func _mano_riposo(lato: String) -> void:
	var sign_ := 1.0 if lato=="l" else -1.0
	_libero(lato,Vector3(sign_*(.060+.017*peso),-.530,.064+.023*respiro+.025*richiamo),Vector3(-sign_*.18,.18,1))
	for d in dita[lato]:
		sk.set_bone_pose_rotation(d[0],d[1].slerp(d[2],.54+.12*gesto))

func _rifugio_arma() -> void:
	var w: MeshInstance3D=rig.weapons.r
	var axis: Vector3
	var at: Vector3
	var x: Vector3
	if stile=="falce":
		# Pomolo fermo a terra. La mano scorre lungo l'asta, la lama guarda fuori.
		var fulcro:=Vector3(-.425,.004,.232)
		var presa:=Vector3(-.416+.018*peso,1.147+.014*respiro,.254+.025*gesto)
		axis=(presa-fulcro).normalized()
		at=presa
		x=Vector3(-.74,.0,-.67).slide(axis).normalized()
	else:
		return
		return
	var orient:=Basis(x,axis,x.cross(axis).normalized())
	var h:=_impugna("r",at,axis)
	w.basis=h.inverse()*orient
	w.position=palmi.r.at-w.basis.y*(at.distance_to(Vector3(-.425,.004,.232))-.55)
	_mano_riposo("l")

func _mani_libere(casa: bool) -> void:
	var mago := stile == "mago"
	for side in ["r","l"]:
		var s := 1.0 if side=="l" else -1.0
		var impulso := swing*s
		if casa and mago:
			# Gomiti sotto le mani, raggi aperti e palmi rivolti in alto.
			var onda := sin(phase*1.74+s*.36)
			var spalla:=sk.get_bone_global_pose(bones["uarm_"+side]).origin
			var delta:=Vector3(s*(.381+.013*peso),-.131+.024*onda+.057*richiamo,.258+.017*respiro)
			var asse:=Vector3(s*.53,.018,-.86).normalized()
			_arm(side,spalla+delta,asse,Vector3(-s*.18,-1,-.28))
			continue
		var a: Vector3
		var b: Vector3
		var asse: Vector3
		if mago:
			a=Vector3(.071,-.492+.060*richiamo,.130+.078*richiamo) if side=="l" else Vector3(-.139+.044*richiamo,-.239+.144*richiamo+.021*respiro,.368+.029*gesto)
			if not casa: a=Vector3(.068,-.293,.302) if side=="l" else Vector3(-.044,-.172,.387)
			b=Vector3(s*.056,-.322+.113*impulso,.158+.266*impulso)
			asse=Vector3(s,.20+.16*gesto,.10).lerp(Vector3(s*.84,.51,.22),locomotion)
			if casa and side=="l": asse=Vector3(-.31,.24,1)
		else:
			a=Vector3(.055,-.508,.046+.032*respiro) if side=="l" else Vector3(-.092+.021*richiamo,-.264+.133*richiamo,.413-.041*richiamo+.015*respiro)
			if not casa: a=Vector3(.039,-.237,.378) if side=="l" else Vector3(.105,-.166,.275)
			b=Vector3(.116,-.363+.034*impulso,-.25+.085*impulso) if side=="l" else Vector3(.118,-.175+.064*impulso,.275+.098*impulso)
			asse=Vector3(s*.86,.64+.2*gesto,.22).rotated(Vector3.BACK, (.53*richiamo if casa and s<0 else 0.0))
			if casa and side=="r": asse=Vector3(-.68,.64,.27+.38*richiamo)
			if side=="l": asse=asse.lerp(Vector3(.98,.08,.19),locomotion)
		_libero(side,a.lerp(b,locomotion),asse,.12)
	_apri_dita()
	if mago:
		for side in ["l","r"]:
			var n:=0
			for d in dita[side]:
				var apri := (.81 if casa else .92) + .064*sin(phase*2.35 - n*.17)
				sk.set_bone_pose_rotation(d[0],d[1].slerp(d[2],apri))
				n+=1

func _apri_dita() -> void:
	for side in ["r", "l"]:
		for d in dita[side]:
			sk.set_bone_pose_rotation(d[0], d[2])

# La mano destra guida il taglio. Le chiavi sono relative alle spalle:
# azimut, elevazione, x/y/z della guardia, torsione, inclinazione, rollio.
const TAGLI := [
	# Dalla guardia al fianco opposto, uscita orizzontale alla spalla.
	[[1.46,-.31,-.27,-.38,.33,.32,.16,1.10],
	 [.05,.11,-.16,-.125,.563,-.05,.31,.08],
	 [-1.40,.25,-.61,-.052,.32,-.74,.13,-.37]],
	# Fendente diagonale discendente, frenata a lato del ginocchio.
	[[-1.27,.90,-.43,.04,.30,-.47,.038,-1.04],
	 [-.025,-.055,-.19,-.165,.54,.07,.31,-.87],
	 [1.16,-.79,.105,-.395,.398,.76,.36,-.48]],
	# Risalita dal basso. Il gomito si apre dopo l'impatto.
	[[1.41,-.75,-.015,-.407,.37,.55,.235,-.47],
	 [.01,.018,-.19,-.24,.535,.02,.165,-.99],
	 [-1.24,1.14,-.49,.112,.337,-.64,.018,-1.32]],
	# Doppio arco: discesa, raccolta, rovescio conclusivo.
	[[1.22,-.74,.07,-.41,.382,.66,.35,-.45],
	 [.0,.014,-.15,-.165,.559,-.09,.358,-.56],
	 [-1.62,.31,-.63,-.08,.29,-.84,.113,-.21]]
]

func _bassa() -> Array:
	var v := [1.388+.038*peso,-.456+.016*respiro-.027*richiamo,
		-.365-.015*peso,-.502+.01*respiro,.269+.022*richiamo,.07,.028,1.33]
	if p!=null:
		var corsa := [.87+.12*swing,-.59,-.426,-.36+.043*swing,.31+.063*swing,-.19,.249,1.09]
		return _mix(v,corsa,locomotion)
	return v

func _una_mano(v:Array, forza:float) -> void:
	var axis := Vector3(sin(v[0])*cos(v[1]),sin(v[1]),cos(v[0])*cos(v[1]))
	var spalla := sk.get_bone_global_pose(bones.uarm_r).origin
	var centro := spalla.lerp(sk.get_bone_global_pose(bones.uarm_l).origin,.5)
	var at := spalla+(centro+Vector3(v[2],v[3],v[4])-spalla).limit_length(.598)
	var h := _presa_dinamica("r",at,axis,Vector3(-.69,-.67,-.75))
	var x := Vector3(cos(v[0]),0,-sin(v[0])).rotated(axis,v[7])
	var w:MeshInstance3D=rig.weapons.r
	w.basis=h.inverse()*Basis(x,axis,x.cross(axis))
	w.position=palmi.r.at
	var mano := sk.get_bone_global_pose(bones.hand_r)
	grip_error=maxf(grip_error,(mano*w.position).distance_to(at))
	grip_samples+=1
	# Braccio libero in contrappeso, morbido al fianco durante il respiro.
	var libero := Vector3(.138+.012*peso,-.505,.094+.018*respiro)
	var corsa := Vector3(.118,-.327+.113*passo,.107+.31*passo)
	var bilancia := Vector3(.18,-.32+.09*absf(v[5]),.025-.27*v[5])
	var target := libero.lerp(corsa,locomotion).lerp(bilancia,forza)
	_libero("l",target,Vector3(-.16,.19,1),.18)
	for dito in dita.l:
		sk.set_bone_pose_rotation(dito[0],dito[1].slerp(dito[2],.24+.12*gesto+.085*forza))

var ultima_lama: Array=[]
var entrata_lama: Array=[]
var serie_lama: int=-1
var inizio_tecnica:Array=[]
var recupero := 0.0
var contrappeso := 0.0
var entrata_peso := 0.0
var ultima_uscita: Array=[]
var sequenza: Array=[]
var seguito: Array=[]

# Il rientro può essere interrotto per attaccare di nuovo.
# Parti dal lato su cui si trova il filo, anche dopo la quarta stoccata.
func inverso_katana(g:int) -> bool:
	var lato:float = ultima_lama[0] if not ultima_lama.is_empty() else 1.0
	return (lato<0.0) != (g==1 or g==3)

func _opposto(v:Array) -> Array:
	# La lama cambia lato, la presa resta nella destra.
	return [-v[0],v[1],clampf(-.46-v[2],-.60,.128),v[3],v[4],-v[5],v[6],-v[7]]

func _taglio_base() -> void:
	var g := clampi(int(p.act.lab),0,3)
	var u := clampf(float(p.act.t)/p.act.dur,0,1)
	var h := float(p.act.hit)/float(p.act.dur)
	var idle := _bassa()
	if serie_lama!=p.act.lab_serial:
		var inverti:bool=p.act.get("inverso_katana",inverso_katana(g))
		sequenza=TAGLI[g]
		seguito=TAGLI[g+1][0] if g<2 else [-1.27,.99,-.48,.065,.30,-.61,.045,-1.19] if g==2 else [-.48,-.29,-.46,-.31,.375,-.24,.11,.41]
		if inverti:
			sequenza=[_opposto(sequenza[0]),_opposto(sequenza[1]),_opposto(sequenza[2])]
			seguito=_opposto(seguito)
		serie_lama=p.act.lab_serial
		entrata_peso=contrappeso
		entrata_lama=idle if ultima_lama.is_empty() else ultima_lama
	var seq:Array=sequenza
	var preparazione := h*(.60 if g==3 else .42)
	var uscita := h+.18
	var v:Array
	if u<preparazione:
		v=_mix(entrata_lama,seq[0],smoothstep(.0,preparazione,u))
	elif u<uscita:
		var a:Array=seq[0]
		var b:Array=seq[1]
		var c:Array=seq[2]
		# Hermite: velocità continua al contatto e arresto dolce in estensione.
		var dopo := u>=h
		var durata := uscita-h if dopo else h-preparazione
		var t := (u-(h if dopo else preparazione))/durata
		v=_mix(b if dopo else a,c if dopo else b,smoothstep(.0,1.,t))
		var scala := durata/(uscita-preparazione)
		var k := (t*(1.-t)*(1.-t) if dopo else t*t*(t-1.))*scala
		for j in 8: v[j]+=(c[j]-a[j])*k
	else:
		# La coda prepara il colpo successivo. Il ritorno a riposo
		# parte solo quando il giocatore interrompe la combo.
		var rilascio:=smoothstep(uscita,1.,u)
		v=_mix(seq[2],seguito,rilascio*.72)
	var spinta:=lerpf(entrata_peso,1.,smoothstep(.0,h*.95,u))*(1.-.52*smoothstep(uscita,1.,u))
	_corpo(v[5],v[6],spinta*.87)
	_una_mano(v,spinta)
	recupero=.0
	contrappeso=spinta
	ultima_uscita=v
	ultima_lama=v

func _kamae() -> Array:
	return [-1.12+.043*peso,.482+.021*respiro+.036*richiamo,
		-.106-.008*peso,-.261+.012*respiro,.331+.013*richiamo,-.16,.071]

func _guardia() -> Array:
	var fal:=stile=="falce"
	var ferma := [-1.34,.81,-.155,-.195,.336,.27,.10] if fal else _kamae()
	var corsa := [-1.63,.32,-.185,-.264,.315,.16,.245] if fal else [-1.39,.14,-.132,-.326,.332,-.24,.23]
	var v:=_mix(ferma,corsa,locomotion)
	v[0]+=swing*(.117 if fal else .085)
	v[1]+=_curve(HIPS,gait-.06)*locomotion*(.06 if fal else .027) + .015*respiro
	v[2]+=.032*swing
	v[3]+=.012*respiro*(1.0-locomotion) + .025*locomotion*_curve(ARMS,gait*2.0-.12)
	v[4]+=.023*swing
	return v

func _riposo() -> void:
	if stile=="katana":
		var bassa:=_bassa()
		if not ultima_uscita.is_empty():
			recupero+=_tempo_frame
			var t:=smoothstep(.0,.215,recupero)
			bassa=_mix(ultima_uscita,bassa,t)
			bassa[4]+=.12*sin(PI*t)
			bassa[1]-=.27*sin(PI*t)
			if t>=1.: ultima_uscita=[]
		contrappeso=move_toward(contrappeso,.0,_tempo_frame*5.7)
		_corpo(bassa[5]+.022*peso,bassa[6],contrappeso*.87)
		_una_mano(bassa,contrappeso)
		ultima_lama=bassa
		return
	var casa:=p==null
	var spec: Array=PASSI[stile]
	if casa or stile in ["shuriken","mago"]:
		var giro:=lerpf(spec[5],.15 if stile=="shuriken" else .0,locomotion)
		if casa:
			giro = float({"pugnali":-.24,"katana":-.16,"mago":.0,"shuriken":.68,"falce":.29}[stile])
			giro += .034*peso - .045*richiamo
		var riposo := .131 if stile=="pugnali" else (.067 if stile=="katana" else .013)
		_corpo(giro,lerpf(riposo if casa else .11,spec[2],locomotion))
		if stile in ["shuriken","mago"]:
			_mani_libere(casa)
		elif stile!="pugnali":
			_rifugio_arma()
	else:
		var v:=_guardia()
		_corpo(v[5],v[6])
		previous=v
		_presa(v,-.62 if stile=="falce" else -.12)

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
	_joint("spine", Basis(Vector3.UP, giro * .36)*Basis(Vector3.BACK,.05-.03*self.peso))
	_joint("chest", Basis(Vector3.UP, giro * .3) * Basis(Vector3.RIGHT, -.018 * respiro))
	_joint("neck", Basis(Vector3.UP, -giro * .5))
	_joint("head", Basis(Vector3.UP, -giro * .35 + .12 * sguardo)*Basis(Vector3.RIGHT,.038+.085*anticipo)*Basis(Vector3.BACK,-.044))
	for side in ["r", "l"]:
		var dx := 1.0 if side == "l" else -1.0
		_joint("clav_" + side, Basis.IDENTITY)
		var spalla := sk.get_bone_global_pose(bones["uarm_" + side]).origin
		# L'anello del pugnale sporge dal lato del pollice. Avambraccio
		# vicino al viso, seconda mano più bassa e in avanti.
		var alta:bool = side == "r"
		var delta := Vector3(.007+.018*richiamo,.077+.019*respiro,.368) if alta else Vector3(-.064,-.323+.011*respiro,.325)
		var asse := Vector3(.23,.99,-.17) if alta else Vector3(-.58,.82,.16)
		var gomito := Vector3(-1.0,-.23,-.22) if alta else Vector3(.56,-.92,-.27)
		_arm(side,spalla+delta,asse.normalized(),gomito)
	for id in originali:
		var rot: Quaternion = originali[id]
		sk.set_bone_pose_rotation(id, rot.slerp(sk.get_bone_pose_rotation(id), peso))

func aggiorna(dt: float) -> void:
	if not feet.has("foot_r") or not feet.has("foot_l"):
		return
	_tempo(dt)
	_appoggi(dt)
	if p == null:
		_riposo()
		if stile == "mago": _magia()
		return
	var dual:=stile in ["shuriken","mago"]
	var reazione := p.dead or rig.act in ["death","hit","stun","dash","dash_b"]
	var lancio := dual and (p.act.has("lancio_base") or p.act.has("incanto_base"))
	var native := reazione or (dual and not lancio and not p.act.is_empty())
	if native:
		ultima_uscita=[]
		ultima_lama=[]
		contrappeso=.0
		if reazione: rig.position.y=move_toward(rig.position.y,0.0,dt*14.0)
		if dual: _apri_dita()
	elif stile=="katana" and p.act.has("base_katana"):
		rig.position.y=move_toward(rig.position.y,.0,dt*18.)
		_taglio_base()
	elif lancio:
		rig.position.y = move_toward(rig.position.y,0.0,dt*18.0)
		_lancio()
	elif dual or (p.act.is_empty() and p.get("parry") <= 0.0):
		rig.position.y = move_toward(rig.position.y, 0.0, dt * 18.0)
		_riposo()
	else:
		_attacco(dt)
	# Raccorda il passaggio dai gesti nativi alle pose calcolate, senza
	# rallentare né spostare il momento dell'impatto.
	if dual:
		_transizione(dt, "azione" if native else str(p.act.lab_serial) if lancio else "passo")
		if stile == "mago": _magia()
		else:
			# La stella lascia la mano nel fotogramma del proiettile.
			for lato in ["l","r"]:
				var mostra := 1.0
				if lancio and not native:
					var i := int(p.act.lab)
					if i == 3 or (lato == "l") == (i == 1):
						var rilascio:float = (float(p.act.t)-p.act.hit)/float(p.act.dur)
						mostra = 1.0 - smoothstep(-.044,.034,rilascio)*(1.0-smoothstep(.22,.47,rilascio))
				rig.weapons[lato].scale = Vector3.ONE*maxf(.001,mostra)

# Un solo appoggio per lancio. La spalla apre il gesto, il polso attraversa
# il bersaglio all'evento del proiettile e frena oltre la linea di tiro.
func _lancio() -> void:
	var mago := stile == "mago"
	var idx := int(p.act.get("incanto_base",p.act.lab))
	var dur := maxf(.01,p.act.dur)
	var u := clampf(p.act.t/dur,0,1)
	var h := float(p.act.hit)/dur
	var doppio := idx == 3 or (mago and idx == 2)
	var sx := idx == 1
	var sign_ := 1.0 if sx else -1.0
	var prepara := smoothstep(.0,h*.45,u)
	var esce := smoothstep(h*.37,h+.08,u)
	var segue := smoothstep(h,h+.29,u)
	var torna := smoothstep(h+.18,1.0,u)
	var forza := sin(PI*u)
	var spinta := prepara*(1.0-torna)
	var giro := sign_*(.49-.92*esce+.08*segue) if not doppio else .13*(1.0-esce)
	var neutro := lerpf(float(PASSI[stile][5]),.0 if mago else .15,locomotion)
	_corpo(lerpf(neutro,giro,spinta),lerpf(lerpf(.11,PASSI[stile][2],locomotion),.13+.16*esce,spinta),forza*.37)
	for lato in ["l","r"]:
		var s := 1.0 if lato=="l" else -1.0
		var attiva := s==sign_ or doppio
		var a := Vector3(.068,-.293,.302) if mago else Vector3(.039,-.237,.378)
		if lato=="r": a=Vector3(-.044,-.172,.387) if mago else Vector3(.105,-.166,.275)
		var carica := Vector3(.142*s,.005 if idx!=2 else -.318,.099)
		var tiro := Vector3(-.085*s,-.067,.508)
		var fine := Vector3(-.277*s,-.188,.288)
		if doppio:
			carica = Vector3(-.145*s,-.135,.24)
			tiro = Vector3(.085*s,-.046,.493)
			fine = Vector3(.323*s,-.19,.252)
		if mago:
			# Il mago raccoglie l'energia davanti al petto e spinge col palmo.
			carica = Vector3(-s*.103,-.211 if idx<3 else .018,.217)
			tiro = Vector3(s*.056 if doppio else -.066*s,-.084,.517)
			fine = Vector3(s*(.226 if doppio else .046),-.198,.371)
		if not attiva:
			carica = Vector3(-s*.082,-.212,.327)
			tiro = Vector3(s*.122,-.35,-.091)
			fine = Vector3(s*.070,-.401,.037)
		# Ritorna all'oscillazione del passo senza spezzare la corsa.
		var impulso := swing*s
		var corsa := Vector3(s*.056,-.322+.113*impulso,.158+.266*impulso)
		if not mago:
			corsa = Vector3(.116,-.363+.034*impulso,-.25+.085*impulso) if lato=="l" else Vector3(.118,-.175+.064*impulso,.275+.098*impulso)
		a = a.lerp(corsa,locomotion)
		var target := carica.lerp(tiro,esce).lerp(fine,segue)
		var asse := Vector3(s,.46+.38*esce,.16).rotated(Vector3.BACK,s*(.42-.9*esce)*spinta)
		if mago and attiva: asse = Vector3(s,.16+.15*esce,.19)
		_libero(lato,a.lerp(target,spinta),asse,.24)
	_apri_dita()
	if mago:
		for side in dita:
			for d in dita[side]:
				var aperta := 1.0-.54*prepara*(1.0-esce)
				sk.set_bone_pose_rotation(d[0],d[1].slerp(d[2],aperta))

func _magia() -> void:
	var carica := 0.0
	if p!=null and p.act.has("hit"):
		var t := float(p.act.t)-float(p.act.hit)
		carica = smoothstep(-.18,0,t)*(1.0-smoothstep(.0,.13,t))
	for side in ["r","l"]:
		var w:MeshInstance3D=rig.weapons[side]
		var hand:=sk.get_bone_global_pose(bones["hand_"+side])
		var amp := 1.0+.055*respiro+.33*carica
		# Il centro segue la superficie della mano, oltre le nocche.
		# Le due mani hanno lo stesso trattamento, anche cambiando elemento.
		var dita_base := Vector3.ZERO
		for j in [3,6,9,12]:
			dita_base += sk.get_bone_global_pose(dita[side][j][0]).origin * .25
		var verso := (dita_base-hand.origin).normalized()
		var centro := dita_base + verso*.029
		var quota := .077 + .009*sin(phase*2.2+(.18 if side=="r" else -.18))
		if p==null:
			amp *= .94+.12*richiamo
			centro += Vector3.UP*quota
		else:
			centro += Vector3.UP*.049+verso*.034
		w.position = hand.affine_inverse()*centro
		w.scale = Vector3.ONE*amp

func _transizione(dt: float, stato: String) -> void:
	if _ultimo_stato != "" and _ultimo_stato != stato:
		_raccordo = .085 if stato in ["azione","passo"] or _ultimo_stato=="azione" else .042
	_ultimo_stato = stato
	var alpha := 1.0 if _raccordo <= dt else 1.0 - pow(1.0 - dt/_raccordo,2.0)
	_raccordo = maxf(0.0,_raccordo-dt)
	for insieme in [feet,bones]:
		for nome in insieme:
			var id:int=insieme[nome]
			var q:=sk.get_bone_pose_rotation(id)
			if alpha<1.0 and _ultime_rot.has(id):
				q=(_ultime_rot[id] as Quaternion).slerp(q,alpha)
				sk.set_bone_pose_rotation(id,q)
			_ultime_rot[id]=q
	var pel:int=feet.pelvis
	_ultimo_bacino=_ultimo_bacino.lerp(sk.get_bone_pose_position(pel),alpha)
	if alpha<1.0: sk.set_bone_pose_position(pel,_ultimo_bacino)

func _attacco(dt: float) -> void:
	if not ultima_lama.is_empty(): inizio_tecnica=ultima_lama
	ultima_lama=[]
	ultima_uscita=[]
	contrappeso=.0
	var fal:=stile=="falce"
	var active:bool=p.act.has("lab")
	var u:=clampf(float(p.act.get("t",0.0))/maxf(.01,float(p.act.get("dur",.5))),0,1)
	var h:=clampf(float(p.act.get("hit",.24))/maxf(.01,float(p.act.get("dur",.5))),.18,.78)
	var list: Array=FAL if fal else KAT
	var g:=clampi(int(p.act.get("lab",0)),0,list.size()-1)
	var idle:=_guardia()
	var current_serial: int=p.act.get("lab_serial",-1)
	if active and current_serial!=serial:
		serial=current_serial
		entry=previous.duplicate() if previous.size()==7 else idle.duplicate()
	var v:=idle.duplicate()
	var jump_y:=0.0
	var spin_angle:=0.0
	if active:
		var seq: Array=list[g]
		var base_melee := p.act.has("base_falce") or p.act.has("base_katana")
		var ready:=h*(.42 if base_melee else .56 if fal else .62)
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
		elif base_melee and u<end:
			# Tangente continua all'impatto. La lama non si ferma sul nemico.
			var uscita := u>=h
			var x := (u-h)/(end-h) if uscita else (u-ready)/(h-ready)
			var a:Array=seq[1] if uscita else seq[0]
			var b:Array=seq[2] if uscita else seq[1]
			var tempo := (end-h if uscita else h-ready)/(end-ready)
			var tangente := (x*(1.0-x)*(1.0-x) if uscita else x*x*(x-1.0))*tempo
			v=_mix(a,b,smoothstep(.0,1.0,x))
			for j in 7: v[j]+=(seq[2][j]-seq[0][j])*tangente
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
	var step:=sin(PI*u) if active else .0
	var carico:=float(p.act.get("crouch",0.0))*sin(PI*clampf(u/.55,0.0,1.0))
	if p.act.has("base_falce"):
		# Spinta delle anche e assorbimento del peso da parte delle gambe.
		var peso_lama := smoothstep(h*.45,h+.06,u)*(1.0-smoothstep(h+.09,1.0,u))
		carico += (.058 if g==3 else .018)*peso_lama
		step *= .79
	var roll:=lerpf(-.62 if fal else -.12,.16 if fal else -.09,step)
	var presa := 1.0
	if not fal and active and spin_angle==.0:
		# Il palmo sinistro raggiunge il pomo durante l'anticipo e
		# lo lascia dopo l'impatto. La traiettoria della skill resta invariata.
		var raccogli := smoothstep(.0,minf(.18,h*.55),u)
		var rilascia := smoothstep(maxf(.79,h+.05),1.,u)
		presa=raccogli*(1.-rilascia)
		if presa<1.0:
			var da := inizio_tecnica if raccogli<1.0 and inizio_tecnica.size()==8 else _bassa()
			v=_mix(da.slice(0,7),v,presa)
			roll=lerpf(da[7],roll,presa)
	_corpo(v[5],v[6],step,clampf(jump_y*1.6,.0,1.0),carico)
	_presa(v,roll,presa)

# La presa è nel palmo, dietro le nocche. Risolvi il polso rispetto al
# gomito in due passaggi, mantenendo i pollici sullo stesso asse.
# Il segmento finale va dal gomito alla presa. La mano ruota insieme
# all'avambraccio. Il polso può flettere, ma non inseguire da solo il filo.
func _presa_dinamica(side:String, at:Vector3, axis:Vector3, pole:Vector3) -> Basis:
	var u := "uarm_"+side
	var f := "farm_"+side
	var h := "hand_"+side
	var ru:Transform3D = rest[u]
	var rf:Transform3D = rest[f]
	var rh:Transform3D = rest[h]
	var a := sk.get_bone_global_pose(bones[u]).origin
	var o:Vector3 = palmi[side].at
	var l1 := ru.origin.distance_to(rf.origin)
	var l2 := rf.origin.distance_to(rh.origin)
	var stima := AnimBuilder.ik2(a,at,l1,l2+.079,pole)
	var avanti:Vector3 = (at-stima[0]).normalized()
	var limite:=.355 if p==null else .48
	var amp := clampf(asin(clampf(avanti.dot(axis),-1,1)),-limite,limite)
	var proiezione := axis.slide(avanti)
	var segno := 1.0 if side=="l" else -1.0
	var guida := Vector3(-segno*.48,.86,.04).slide(avanti)
	var largo := (proiezione+guida*(.025+.15*(1.0-smoothstep(.03,.46,proiezione.length())))).normalized()
	if largo.length_squared()<.5: largo=Vector3.RIGHT.slide(avanti).normalized()
	var rot := Basis(avanti.cross(largo).normalized(),-amp)
	var frame := rot*AnimBuilder.frame(largo,avanti)
	var mano := _orienta(h,avanti,frame*(palmi[side].basis as Basis).inverse()*rh.basis)
	# Una correzione rigida dell'intero segmento preserva l'angolo del
	# polso e fa coincidere la presa con l'elsa anche dopo il cambio di lato.
	var catena := avanti*l2+mano*o
	var q := AnimBuilder.ik2(a,at,l1,catena.length(),pole)
	var correggi := Basis(Quaternion(catena.normalized(),(q[1]-q[0]).normalized()))
	mano=correggi*mano
	var braccio:Vector3 = (q[0]-a).normalized()
	var avambraccio := correggi*avanti
	var upper := Basis(Quaternion((rf.origin-ru.origin).normalized(),braccio))*ru.basis
	var lower := Basis(Quaternion((rh.origin-rf.origin).normalized(),avambraccio))*rf.basis
	upper=_orienta(u,braccio,upper)
	lower=_orienta(f,avambraccio,lower)
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(bones[u])).basis
	sk.set_bone_pose_rotation(bones[u],(parent.inverse()*upper).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(bones[f],(upper.inverse()*lower).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(bones[h],(lower.inverse()*mano).orthonormalized().get_rotation_quaternion())
	for dito in dita[side]: sk.set_bone_pose_rotation(dito[0],dito[1])
	return mano

func _impugna(side:String, at:Vector3, axis:Vector3) -> Basis:
	var sign_ := 1.0 if side=="l" else -1.0
	var spalla:=sk.get_bone_global_pose(bones["uarm_"+side]).origin
	var pole:=Vector3(sign_*.55,-.84,-.46)
	if stile=="katana":
		pole = Vector3(.48,-.185,.79) if side=="l" else Vector3(-.64,-.83,-.35)
	if p!=null:
		if stile=="katana" and side=="l":
			pole=pole.lerp(Vector3(.58,-.78,-.31),smoothstep(-.86,-.18,axis.x))
		return _presa_dinamica(side,at,axis,pole)
	var dir:=(at-spalla).normalized()
	var wrist:=at-dir*.076
	var hint:=(dir + Vector3(-sign_*.18,.13,.52)).normalized()
	var h:=_arm(side,wrist,axis,pole,hint,true)
	_arm(side,at-h*(palmi[side].at as Vector3),axis,pole,hint)
	# Fissa la rotazione stimata dal primo passaggio: il secondo risolve
	# solo la posizione e non deve spostare di nuovo il centro della presa.
	var wrist_id: int = bones["hand_"+side]
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(wrist_id)).basis
	sk.set_bone_pose_rotation(wrist_id,(parent.inverse()*h).orthonormalized().get_rotation_quaternion())
	return h

func _presa(v: Array, roll: float, supporto:=1.0) -> void:
	var fal := stile == "falce"
	var axis:=Vector3(sin(v[0])*cos(v[1]),sin(v[1]),cos(v[0])*cos(v[1])).normalized()
	var center: Vector3=(sk.get_bone_global_pose(bones.uarm_l).origin+sk.get_bone_global_pose(bones.uarm_r).origin)*.5
	var at:=center+Vector3(v[2],v[3],v[4])
	# Prima della IK limita la presa all’intersezione delle due portate.
	var spacing:=.34 if fal else .182
	if fal and p!=null:
		spacing-=.082*smoothstep(.45,.97,axis.z)
	for pass_ in 3:
		for side in ["r","l"]:
			var shoulder:=sk.get_bone_global_pose(bones["uarm_"+side]).origin
			var ru: Transform3D=rest["uarm_"+side]
			var rf: Transform3D=rest["farm_"+side]
			var rh: Transform3D=rest["hand_"+side]
			var reach:=ru.origin.distance_to(rf.origin)+rf.origin.distance_to(rh.origin)-.055
			var delta:=at-(axis*spacing if side=="l" else Vector3.ZERO)-shoulder
			if side=="l" and supporto<1.0:
				reach+=.95*(1.-supporto)
			if delta.length()>reach: at-=delta-delta.limit_length(reach)
	var h_r:=_impugna("r",at,axis)
	var x:=Vector3(cos(v[0]),0,-sin(v[0])).normalized()
	x=x.rotated(axis,roll)
	var orient:=Basis(x,axis,x.cross(axis).normalized())
	var w: MeshInstance3D=rig.weapons.r
	w.basis=h_r.inverse()*orient
	w.position=palmi.r.at
	var right:=sk.get_bone_global_pose(bones.hand_r)*w.position
	var grip: Vector3=right-axis*spacing
	if supporto<1.0:
		var libera:=sk.get_bone_global_pose(bones.uarm_l).origin+Vector3(.138,-.55,.105)
		var verso:=Vector3(-.16,.19,1).normalized().slerp(axis,supporto)
		_presa_dinamica("l",libera.lerp(grip,supporto),verso,Vector3(.88,-.25,-.68).lerp(Vector3(.58,-.78,-.31),supporto))
		return
	_impugna("l",grip,axis)
	var actual: Vector3=sk.get_bone_global_pose(bones.hand_l)*(palmi.l.at as Vector3)
	grip_error=maxf(grip_error,actual.distance_to(grip))
	grip_samples+=1

# Trasporto parallelo. Conserva l'asse della presa o del segmento e
# limita soltanto il rollio intorno a quell'asse, senza ritardare la lama.
func _orienta(id: String, asse: Vector3, voluta: Basis) -> Basis:
	var out:=voluta
	if _assi.has(id):
		var last: Array=_assi[id]
		var moved:=Basis(Quaternion(last[0],asse))*(last[1] as Basis)
		var a:=moved.x if absf(moved.x.dot(asse))<.8 else moved.y
		var b:=voluta.x if absf(moved.x.dot(asse))<.8 else voluta.y
		var angle:=a.slide(asse).signed_angle_to(b.slide(asse),asse)
		var limite:=_tempo_frame*(14.0 if p!=null and not p.act.is_empty() else 8.0)
		out=Basis(asse,clampf(angle,-limite,limite)-angle)*voluta
		out=out.orthonormalized()
	_assi[id]=[asse,out]
	return out

func _arm(side: String, target: Vector3, axis: Vector3, pole: Vector3,hint: Vector3=Vector3.ZERO, stima:=false) -> Basis:
	var u: String="uarm_"+side
	var f: String="farm_"+side
	var h: String="hand_"+side
	var ru: Transform3D=rest[u]
	var rf: Transform3D=rest[f]
	var rh: Transform3D=rest[h]
	var pu:=sk.get_bone_global_pose(bones[u]).origin
	var q:=AnimBuilder.ik2(pu,target,ru.origin.distance_to(rf.origin),rf.origin.distance_to(rh.origin),pole)
	# Il vettore del gomito può diventare parallelo al braccio. Ricava
	# la rotazione dall'asse del segmento per evitare capovolgimenti di 180°.
	var upper:Vector3=(q[0]-pu).normalized()
	var fore:Vector3=(q[1]-q[0]).normalized()
	var a:=Basis(Quaternion((rf.origin-ru.origin).normalized(),upper))*ru.basis
	var b:=Basis(Quaternion((rh.origin-rf.origin).normalized(),fore))*rf.basis
	var av:=fore
	if hint.length_squared()>.1:
		av=fore.lerp(hint,.34).normalized()
		var tangente:=av.slide(axis)
		var aiuto:=Vector3.BACK.slide(axis)
		if aiuto.length_squared()<.04: aiuto=Vector3.DOWN.slide(axis)
		av=(tangente+aiuto*.19).normalized()
	else:
		axis=axis.slide(av).normalized()
	if axis.length_squared()<.1: axis=Vector3.RIGHT.slide(av).normalized()
	var c:=AnimBuilder.frame(axis,av)*(palmi[side].basis as Basis).inverse()*rh.basis
	if stima: return _orienta(h,axis,c)
	a=_orienta(u,upper,a)
	b=_orienta(f,fore,b)
	if hint==Vector3.ZERO: c=_orienta(h,fore,c)
	var pb:=sk.get_bone_global_pose(sk.get_bone_parent(bones[u])).basis
	sk.set_bone_pose_rotation(bones[u],(pb.inverse()*a).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(bones[f],(a.inverse()*b).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_rotation(bones[h],(b.inverse()*c).orthonormalized().get_rotation_quaternion())
	for d in dita[side]: sk.set_bone_pose_rotation(d[0],d[1])
	return c
