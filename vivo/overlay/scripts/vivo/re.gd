extends Boss
## Vhorgast plasmato dalla discesa. Ogni sigillo decide una parte di lui:
## spezzato = perde quel potere; assorbito = il giocatore lo ruba, ma il Re lo usa subito e in forma piena.
var sig := {}
var guardie := 0
var ritmo := 1.0

func _ready() -> void:
	super()
	max_hp *= Run.cur.VITA_RE * (0.75 if sig.corona == "spezza" else 1.0) * (1.0 + 0.05 * guardie)
	hp = max_hp
	dmg *= Run.cur.DANNO_RE
	ritmo = 1.15 if sig.corona == "assorbi" else 1.0
	var n: int = sig.values().count("assorbi")
	if n:
		rig.param("aura", Color(col.lerp(Color(1, 0.2, 0.25), n / 3.0), 0.2 + 0.15 * n))

func w(t: float) -> bool:
	return await super(t / ritmo)
func T(t: float) -> float:
	return super(t) / ritmo
func anim(a: String, s := 1.0) -> void:
	super(a, s * ritmo)

func engage() -> void:
	super()
	rinforzi()
func _phase_up() -> void:
	await super()
	if is_inside_tree() and not dead:
		rig.param("aura", Color(col, 0.35 * phase))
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

func k_sweep() -> void:
	if sig.lama == "spezza":
		await melee("atk1", .6, .94, 5.2, 170, 1.0, 1.6)
		return
	await super()
	if sig.lama == "assorbi" and not dead and is_inside_tree():
		shots(5, 1.3, 9.0, .6, "void")
		await w(.4)
