extends Boss
## Vhorgast plasmato dalla discesa. Ogni sigillo decide una parte di lui: spezzato = la perde; lasciato = la tiene; assorbito = la usa subito e in forma piena.
## Il sigillo assorbito per ultimo (o quello rimasto) gli da' la forma: Corazzato, Evocatore o Corrotto.
const FORME := {
	"corona": {"n": "Corazzato", "c": "ffa040", "d": "Lento e quasi impenetrabile. Dopo ogni colpo pesante l'armatura si apre: colpiscilo lì."},
	"ossa": {"n": "Evocatore", "c": "5a8cff", "d": "Richiama i morti di continuo. Usa le tecniche che colpiscono in gruppo."},
	"lama": {"n": "Corrotto", "c": "5cff6a", "d": "Attacca in ampie zone e lascia veleno a terra. Continua a muoverti."}}
var sig := {}
var guardie := 0
var ritmo := 1.0
var forma := ""
var aperto := 0.0
var chiuso_era := true
var pozze := []
var morso := 0.0
var veste := Color.WHITE

func _ready() -> void:
	super()
	max_hp *= Run.cur.VITA_RE * (0.7 if sig.corona == "spezza" else 1.0) * (1.0 + 0.05 * guardie + 0.1 * sig.values().count("assorbi"))
	hp = max_hp
	dmg *= Run.cur.DANNO_RE * (1.0 - 0.1 * sig.values().count("spezza"))
	ritmo = 0.9 if forma == "corona" else (1.08 if forma == "lama" else 1.0)
	if forma != "":
		veste = Color(FORME[forma].c)
		D = D.duplicate()
		D.n = ["Vhorgast " + FORME[forma].n, "Vhorgast " + FORME[forma].n]
		col = col.lerp(veste, 0.75)
		for l in get_children():
			if l is OmniLight3D:
				l.light_color = col
		if forma == "corona":
			rig.scale = Vector3.ONE * 1.14
		vesti()

## Colore del corpo e alone: la forma si riconosce anche da lontano
func vesti() -> void:
	if forma == "":
		return
	var scoperto := forma == "corona" and aperto > 0
	rig.param("tint", Color(veste.lerp(Color.WHITE, 0.08), 0.1 if scoperto else 0.5))
	rig.param("aura", Color(veste, 0.12 if scoperto else 0.42 + 0.12 * phase))

func w(t: float) -> bool:
	return await super(t / ritmo)
func T(t: float) -> float:
	return super(t) / ritmo
func anim(a: String, s := 1.0) -> void:
	super(a, s * ritmo)

func engage() -> void:
	super()
	rinforzi()
	if forma == "ossa":
		summon("skeleton", 2)
func _phase_up() -> void:
	await super()
	if is_inside_tree() and not dead:
		vesti()
		rinforzi()
## I morti lasciati nelle stanze saltate difendono il trono
func rinforzi() -> void:
	if guardie:
		summon("skeleton", mini(guardie * 2, 5))

func _pool_boss_king(L: float) -> Array:
	var o := ["k_sweep", "k_slam"] if L < 5.5 else ["k_charge", "k_slam"]
	if sig.lama != "spezza":
		var a := 1 if sig.lama == "assorbi" else 0
		if phase + a >= 1:
			o.append("k_spin")
		if phase + a >= 2:
			o.append("k_cross")
	if sig.ossa != "spezza":
		var a := 1 if sig.ossa == "assorbi" else 0
		if L >= 5.5 or a:
			o.append("k_bones")
		if phase + a >= 1:
			o.append("k_grave")
	return o

# ---------------------------------------------------------------- Corazzato
func corazza() -> bool:
	return sig.corona != "spezza" and (sig.corona == "assorbi" or forma == "corona")
func hurt(n: float, o: Dictionary) -> float:
	if corazza() and aperto <= 0:
		n *= 0.62 if sig.corona == "assorbi" else 0.75
	return super(n, o)
func apri(t: float) -> void:
	if not corazza() or dead or not is_inside_tree():
		return
	aperto = t
	vesti()
	Run.cur.popup(center() + Vector3(0, 1.6, 0), "ARMATURA APERTA", Color("ffd36a"), 1.2)

func _physics_process(dt: float) -> void:
	super(dt)
	if dead or not active:
		return
	if aperto > 0:
		aperto -= dt
		if aperto <= 0:
			vesti()
	morso -= dt
	var p := player()
	for q in pozze.duplicate():
		q.t -= dt
		if q.t <= 0:
			pozze.erase(q)
		elif q.t < 5.4 and morso <= 0 and p.flat_to(q.p).length() < q.r:
			morso = 0.6
			p.take(out_dmg(0.28), q.p, {"lv": lv, "ground": true, "sure": true, "fx": {"poison": 1}})

# ---------------------------------------------------------------- Corrotto
func pozza(q: Vector3, r := 2.2) -> void:
	if sig.lama != "assorbi" and forma != "lama" or dead or not is_inside_tree():
		return
	q = Run.cur.free_spot(q, center_pos)
	pozze.append({"p": q, "r": r, "t": 6.0})
	if pozze.size() > 5:
		pozze.pop_front()
	VFX.tele(0, q, 0, r, 0, 0.6, Color("5cff6a"))
	VFX.field(q, r, Color(0.12, 0.55, 0.14), 6.0)

func k_sweep() -> void:
	if sig.lama == "spezza":
		await melee("atk1", .6, .94, 5.2, 170, 1.0, 1.6)
	else:
		await super()
	pozza(global_position + fwd() * 2.5)
func k_slam() -> void:
	var q := global_position + flat_to(player().global_position).limit_length(4.2)
	await super()
	pozza(q, 2.8)
	apri(2.8)
func k_charge() -> void:
	await super()
	apri(2.2)
func k_spin() -> void:
	await super()
	pozza(global_position, 2.8)
	apri(1.8)
