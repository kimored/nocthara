class_name AnimBuilder
## Genera animazioni da pose dichiarative + IK analitico. Spazio modello: +Z fronte, +X sinistra del personaggio.
## Usato offline da tools/build_anims.gd: il gioco carica solo i .res risultanti.

var fps := 30.0
const DEF := {
	"p": Vector3.ZERO, "pr": Vector3.ZERO, "c": Vector3.ZERO, "h": Vector3.ZERO,
	"lh": Vector3(.34, -.45, .10), "rh": Vector3(-.34, -.45, .10), "lb": Vector3(0, -.3, 1), "rb": Vector3(0, -.3, 1),
	"lf": Vector3.ZERO, "rf": Vector3.ZERO, "lfr": Vector3.ZERO, "rfr": Vector3.ZERO,
	"le": Vector3(.5, -.5, -.8), "re": Vector3(-.5, -.5, -.8),
	# secondo paio di braccia: avambracci in avanti, palmi in su
	"lh2": Vector3(.36, -.34, .42), "rh2": Vector3(-.36, -.34, .42), "lb2": Vector3(1, .1, .25), "rb2": Vector3(-1, .1, .25),
	"sp": Vector3.ZERO,  # spalle: gradi di alzata sinistra, destra
}
## Solo con le mani vere: ld/rd apertura di (indice, tre dita, pollice), 0 presa e 1 mano aperta; lw/rw gradi di giro della lama attorno all'indice; lp/rp polso (gradi verso il dorso)
const DITA := {"ld": Vector3.ZERO, "rd": Vector3.ZERO, "lw": Vector3.ZERO, "rw": Vector3.ZERO, "lp": Vector3.ZERO, "rp": Vector3.ZERO}
## Giri del pugnale attorno all'indice, da t0 per dur secondi. La mano lavora davvero: tre dita e pollice si aprono, l'indice si stende nell'anello mentre la
## lama esce davanti alle nocche, le tre dita si raccolgono finche' gira, si riaprono per riceverla, l'indice la riporta nel palmo e il pugno si chiude.
## Ritorna {w: giro in gradi, d: aperture, p: polso, o: orbita della mano (x, y nel piano del disco)}
static func giro(t: float, t0: float, n: int, dur: float) -> Dictionary:
	var u := clampf((t - t0) / dur, 0, 1)
	var a := .16 if n > 1 else .30  # avvio e arrivo morbidi, in mezzo velocita' costante
	var v := 1.0 / (1.0 - a)
	var w := v * u * u / (2 * a) if u < a else (1.0 - v * (1 - u) * (1 - u) / (2 * a) if u > 1 - a else v * (u - a / 2))
	var g := w * 360.0 * n  # gradi percorsi
	var m := 360.0 * n - g  # gradi mancanti
	var ap := smoothstep(t0 - .16, t0 + .02, t)
	var fine := t0 + dur
	var ch := smoothstep(fine - .05, fine + .13, t)
	var tre: float
	var ind: float
	if n > 1:
		ind = smoothstep(30, 165, g) * smoothstep(12, 165, m)
		tre = ap * (1.0 - 1.12 * smoothstep(150, 300, g) * smoothstep(215, 330, m)) * (1.0 - ch)
	else:  # un giro solo: l'indice si stende a meta' e le dita restano aperte
		ind = .72 * smoothstep(30, 150, g) * smoothstep(12, 150, m)
		tre = ap * (1.0 - ch)
	var st := smoothstep(t0 - .05, t0 + .10, t) * (1.0 - smoothstep(fine - .10, fine + .05, t))
	var stretta := smoothstep(fine + .08, fine + .16, t) * (1.0 - smoothstep(fine + .20, fine + .50, t))
	return {"w": Vector3(g, 0, 0), "d": Vector3(ind - .03 * stretta, tre - .07 * stretta, .92 * ap * (1.0 - smoothstep(fine + .0, fine + .18, t)) - .05 * stretta),
		"p": Vector3(-13.0 * smoothstep(t0 - .42, t0 - .12, t) * (1.0 - smoothstep(t0 - .08, t0 + .10, t)) + 12.0 * smoothstep(t0 - .06, t0 + .12, t) * (1.0 - smoothstep(fine - .2, fine + .15, t)) - 9.0 * stretta, 0, 0),
		"o": Vector3(sin(deg_to_rad(g + 60)), -cos(deg_to_rad(g + 60)), 0) * st}

## Movimento vivo: [frequenza Hz, smorzamento] con cui ogni parte insegue la posa voluta
const MOLLE := {"p": [1.5, 1.0], "pr": [1.5, 1.0], "c": [1.25, .9], "h": [2.6, .9], "sp": [2.0, 1.0], "le": [1.2, 1.0], "re": [1.2, 1.0], "mano": [1.25, .68], "lama": [1.15, .58], "ld": [7.0, .9], "rd": [7.0, .9], "lp": [2.2, .7], "rp": [2.2, .7]}

var sk: Skeleton3D
var rest := {}  # nome -> Transform3D globale
var par := {}  # nome -> nome genitore
var names: PackedStringArray
var k := 1.0  # scala gambe/bacino
var ka := 1.0  # scala braccia
var two_h := 0.0  # se >0 la mano sinistra impugna la stessa arma a questa distanza
var arms2 := false
var mani := {}  ## rotazioni che aprono le dita, se il modello ha mani vere
var scarti := {"l": Vector2.ZERO, "r": Vector2.ZERO}  ## ultima animazione: scarto medio e massimo fra lama voluta e lama possibile
var _ax := {}

func _init(s: Skeleton3D) -> void:
	sk = s
	for i in s.get_bone_count():
		var n := s.get_bone_name(i)
		names.append(n)
		rest[n] = s.get_bone_global_rest(i)
		par[n] = "" if s.get_bone_parent(i) < 0 else s.get_bone_name(s.get_bone_parent(i))
	if rest.has("thigh_l"):
		k = rest["thigh_l"].origin.y / .97
		ka = (pos("uarm_l").distance_to(pos("farm_l")) + pos("farm_l").distance_to(pos("hand_l"))) / .55
	arms2 = rest.has("uarm2_l")
	if rest.has("dito10_l"):
		var q: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/mano.json"))
		for b in q:
			var v := Quaternion(q[b][0], q[b][1], q[b][2], q[b][3])
			mani[b + "_l"] = v
			mani[b + "_r"] = Quaternion(v.x, -v.y, -v.z, v.w)
		for c in ["l", "r"]:
			var B: Basis = rest["weapon_" + c].basis.orthonormalized()
			_ax[c] = B.y.cross(B.z).normalized()  # asse dell'anello: positivo = la lama parte in avanti, fuori dal pugno

func pos(n: String) -> Vector3:
	return rest[n].origin

static func eul(v: Vector3) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(v.x)) * Basis(Vector3.RIGHT, deg_to_rad(v.y)) * Basis(Vector3.BACK, deg_to_rad(v.z))

static func frame(d: Vector3, pole: Vector3) -> Basis:
	d = d.normalized()
	var n := d.cross(pole)
	if n.length_squared() < 1e-6:
		n = d.cross(Vector3(.3, .9, .1))
	n = n.normalized()
	return Basis(d, n, d.cross(n))

static func ik2(a: Vector3, t: Vector3, l1: float, l2: float, pole: Vector3) -> Array:
	var d := t - a
	var L := clampf(d.length(), absf(l1 - l2) + .01, (l1 + l2) * .9985)
	var u := d.normalized()
	var x := (l1 * l1 - l2 * l2 + L * L) / (2.0 * L)
	var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var pp := (pole - u * pole.dot(u))
	pp = pp.normalized() if pp.length() > .001 else Vector3.UP
	return [a + u * x + pp * h, a + u * L]

## Calcola le rotazioni globali "delta" e le posizioni; ritorna {osso: Basis globale}, e scrive il bacino.
func solve(P: Dictionary) -> Dictionary:
	var R := _tronco(P)
	var D: Dictionary = R[0]  # delta rotazione modello
	var G: Dictionary = R[1]  # posizioni
	var pel: Basis = D["pelvis"]
	var ch: Basis = D["chest"]
	var mid: Vector3 = R[2]
	var ht := {"l": mid + ch * (P.lh * ka), "r": mid + ch * (P.rh * ka)}
	var bl := {"l": (ch * P.lb).normalized(), "r": (ch * P.rb).normalized()}
	if two_h > 0.0:
		ht["l"] = ht["r"] - bl["r"] * two_h * ka
		bl["l"] = bl["r"]
	for s in ["l", "r"]:
		var e: Vector3 = ch * (P.le if s == "l" else P.re)
		if mani.is_empty():
			_arm(D, G, ch, s, "", ht[s], bl[s], e, P.sp.x if s == "l" else -P.sp.y)
		else:
			_braccio(D, G, s, P)
		if arms2:
			_arm(D, G, ch, s, "2", mid + ch * (P[s + "h2"] * ka), (ch * P[s + "b2"]).normalized(), ch * Vector3(.7 if s == "l" else -.7, -.7, -.3))
	for s in ["l", "r"]:
		if not rest.has("thigh_" + s):
			continue
		var f: Vector3 = P.lf if s == "l" else P.rf
		var r: Vector3 = P.lfr if s == "l" else P.rfr
		var ty: Vector3 = G["pelvis"] + pel * (pos("thigh_" + s) - pos("pelvis"))
		var ank: Vector3 = pos("foot_" + s) + f * k
		var fb := eul(r)
		var pole := (eul(Vector3(r.x * .6 + P.pr.x * .4, 0, 0)) * Vector3(.12 if s == "l" else -.12, 0, 1)).normalized()
		var l1 := pos("thigh_" + s).distance_to(pos("shin_" + s))
		var l2 := pos("shin_" + s).distance_to(pos("foot_" + s))
		var q := ik2(ty, ank, l1, l2, pole)
		D["thigh_" + s] = frame(q[0] - ty, pole) * frame(pos("shin_" + s) - pos("thigh_" + s), Vector3.BACK).inverse()
		D["shin_" + s] = frame(q[1] - q[0], pole) * frame(pos("foot_" + s) - pos("shin_" + s), Vector3.BACK).inverse()
		D["foot_" + s] = fb
	return {"D": D, "pel": G["pelvis"]}

## Bacino, busto e testa: [rotazioni, posizioni, centro delle spalle]
func _tronco(P: Dictionary) -> Array:
	var D := {}
	var G := {}
	var pel := eul(P.pr)
	D["root"] = Basis()
	G["root"] = Vector3.ZERO
	D["pelvis"] = pel
	G["pelvis"] = pos("pelvis") + P.p * k
	var sp := pel * eul(P.c * .4)
	var ch := pel * eul(P.c)
	_fk(D, G, "spine", sp, "pelvis")
	_fk(D, G, "chest", ch, "spine")
	var hd := eul(P.h)
	_fk(D, G, "neck", Basis(ch.get_rotation_quaternion().slerp(hd.get_rotation_quaternion(), .5)), "chest")
	_fk(D, G, "head", hd, "neck")
	return [D, G, G["chest"] + ch * ((pos("uarm_l") + pos("uarm_r")) * .5 - pos("chest"))]

## La clavicola segue la mano che sale; ritorna la posizione della spalla
func _clav(D: Dictionary, G: Dictionary, s: String, t: Vector3, su: float) -> Vector3:
	var ch: Basis = D["chest"]
	var up := clampf((t - (G["chest"] as Vector3)).y - .15 * ka, -.1, .5) / ka
	var cl := ch * Basis(Vector3.BACK, (up if s == "l" else -up) * .7 + deg_to_rad(su))
	D["clav_" + s] = cl
	return G["chest"] + ch * (pos("clav_" + s) - pos("chest")) + cl * (pos("uarm_" + s) - pos("clav_" + s))

func _fk(D: Dictionary, G: Dictionary, n: String, b: Basis, p: String) -> void:
	D[n] = b
	G[n] = G[p] + D[p] * (pos(n) - pos(p))

func _arm(D: Dictionary, G: Dictionary, ch: Basis, s: String, x: String, t: Vector3, b: Vector3, pole: Vector3, su := 0.0) -> void:
	var ua := "uarm" + x + "_" + s
	var fa := "farm" + x + "_" + s
	var hn := "hand" + x + "_" + s
	var sh: Vector3
	if x == "":
		sh = _clav(D, G, s, t, su)
	else:
		sh = G["chest"] + ch * (pos(ua) - pos("chest"))
	var q := ik2(sh, t, pos(ua).distance_to(pos(fa)), pos(fa).distance_to(pos(hn)), pole)
	var rp := Vector3(0, -.2, -1)
	D[ua] = frame(q[0] - sh, pole) * frame(pos(fa) - pos(ua), rp).inverse()
	D[fa] = frame(q[1] - q[0], pole) * frame(pos(hn) - pos(fa), rp).inverse()
	var f0 := (pos(hn) - pos(fa)).normalized()
	var fd: Vector3 = (q[1] - q[0]).normalized()
	D[hn] = frame(b, fd) * frame(Vector3.BACK, f0).inverse()

# ------------------------------------------------------------------ braccia e mani vere
## Presa rovescia: la lama esce dal lato del mignolo. La direzione chiesta e' un desiderio: il braccio la raggiunge ruotando il gomito attorno alla linea
## spalla-polso, torcendo l'avambraccio fra supinazione e pronazione e inclinando il polso. Oltre i limiti di un braccio vero ci si ferma alla posa piu' vicina.
const TORS := [-82.0, 78.0]  # supinazione, pronazione (gradi; 0 = pollice verso la spalla)
const INCL := [-14.0, 50.0]  # quanto la lama si ripiega verso l'avambraccio (0 = perpendicolare)
const INCL0 := 12.0  # inclinazione del manico nel pugno a polso dritto
const PASSO := 7.5

## Dati del braccio in una posa: spalla, polso, lama voluta, gomito voluto, petto
func _dati(P: Dictionary, s: String) -> Dictionary:
	var R := _tronco(P)
	var ch: Basis = R[0]["chest"]
	var t: Vector3 = R[2] + ch * (P[s + "h"] * ka)
	var sh := _clav(R[0], R[1], s, t, P.sp.x if s == "l" else -P.sp.y)
	return {"sh": sh, "t": t, "b": (ch * P[s + "b"]).normalized(), "e": ch * P[s + "e"], "ch": ch, "mid": R[2], "m": 1.0 if s == "l" else -1.0, "l1": pos("uarm_" + s).distance_to(pos("farm_" + s)), "l2": pos("farm_" + s).distance_to(pos("hand_" + s))}

## Geometria con il gomito ruotato di f gradi: [gomito, polso, avambraccio, pollice neutro, verso del gomito]
func _gomito(q: Dictionary, f: float) -> Array:
	var u: Vector3 = (q.t - q.sh).normalized()
	var pp: Vector3 = q.e - u * u.dot(q.e)
	pp = (pp.normalized() if pp.length() > .001 else u.cross(Vector3.RIGHT).normalized()).rotated(u, deg_to_rad(f) * q.m)
	var a := ik2(q.sh, q.t, q.l1, q.l2, pp)
	var fd: Vector3 = (a[1] - a[0]).normalized()
	return [a[0], a[1], fd, -(pp - fd * pp.dot(fd)).normalized(), pp]

static func _lama(fd: Vector3, tn: Vector3, m: float, tors: float, incl: float) -> Vector3:
	return -(fd * sin(deg_to_rad(incl)) + tn.rotated(fd, deg_to_rad(tors) * m) * cos(deg_to_rad(incl)))

## Pose possibili per un gomito: due terne (costo, torsione, inclinazione); la seconda serve solo se la torsione voluta sta a meta' fra i due estremi
func _stati(q: Dictionary, f: float) -> PackedVector3Array:
	var g := _gomito(q, f)
	var fd: Vector3 = g[2]
	var tn: Vector3 = g[3]
	var b: Vector3 = q.b
	var m: float = q.m
	var inc := clampf(rad_to_deg(asin(clampf(-b.dot(fd), -1, 1))), INCL[0], INCL[1])
	var tw := rad_to_deg(tn.signed_angle_to(-(b - fd * b.dot(fd)), fd)) * m
	var el: Vector3 = (q.ch as Basis).inverse() * (g[0] - q.mid) / ka
	var x := el.x * m
	var base := .5 * f * f + 40000.0 * pow(maxf(0, .19 - x), 2) * (1.0 - smoothstep(.10, .24, absf(el.z))) + 9000.0 * pow(maxf(0, el.y - .06), 2) + .10 * pow(inc - INCL0, 2)
	var o := PackedVector3Array()
	for t: float in [clampf(tw, TORS[0], TORS[1]), TORS[0] if tw > TORS[1] + 20 else (TORS[1] if tw < TORS[0] - 20 else INF)]:
		if t == INF:
			o.append(Vector3(1e9, 0, 0))
		else:
			o.append(Vector3(base + 25.0 * rad_to_deg(_lama(fd, tn, m, t, inc).angle_to(b)) + .14 * pow(maxf(0, absf(t) - 40), 2), t, inc))
	return o

## Sceglie per ogni fotogramma gomito, torsione e polso: il percorso piu' comodo di tutta l'animazione, senza strappi
func _braccia(PS: Array, loop: bool) -> void:
	for s in ["l", "r"]:
		_percorso(PS, loop, s)

func _percorso(PS: Array, loop: bool, s: String) -> void:
	var N := PS.size() - (1 if loop else 0)
	var K := int(75.0 / PASSO)
	var M := 2 * K + 1
	# nei movimenti lunghi basta decidere quindici volte al secondo: fra una scelta e l'altra si interpola
	var salto := maxi(1, int(round(fps / 15.0))) if N > 100 else 1
	var fr := PackedInt32Array(range(0, N, salto))
	if not loop and fr[-1] != N - 1:
		fr.append(N - 1)
	var F := fr.size()
	var S := PackedVector3Array()
	for f in fr:
		var q := _dati(PS[f], s)
		for i in M:
			S.append_array(_stati(q, (i - K) * PASSO))
	var W2 := M * 2
	var giri := 3 if loop else 1
	var Z := F * giri
	var acc := PackedFloat32Array()
	for a in W2:
		acc.append(S[a].x)
	var prev := PackedInt32Array()
	prev.resize(Z * W2)
	var pd := .6 * PASSO * PASSO / salto
	var pt := .10 / salto
	for z in range(1, Z):
		var A := (z - 1) % F * W2
		var C := z % F * W2
		var na := PackedFloat32Array()
		na.resize(W2)
		for c in W2:
			var v := S[C + c]
			var best := 1e12
			var bi := 0
			if v.x < 1e8:
				var ic := c >> 1
				for j in range(maxi(0, ic - 2) * 2, mini(M - 1, ic + 2) * 2 + 2):
					var d := ic - (j >> 1)
					var dt := S[A + j].y - v.y
					var w := acc[j] + pd * d * d + pt * dt * dt
					if w < best:
						best = w
						bi = j
				best += v.x
			na[c] = best
			prev[z * W2 + c] = bi
		acc = na
	var cur := 0
	for j in W2:
		if acc[j] < acc[cur]:
			cur = j
	var V := PackedVector3Array()
	V.resize(F)
	for z in range(Z - 1, -1, -1):
		if not loop or (z >= F and z < 2 * F):
			var c := S[(z % F) * W2 + cur]
			V[z % F] = Vector3(((cur >> 1) - K) * PASSO, c.y, c.z)
		cur = prev[z * W2 + cur]
	# a tutti i fotogrammi, poi lisciatura: piu' larga nei movimenti lenti
	var T := PackedVector3Array()
	for f in N:
		var a := mini(f / salto, F - 1)
		var b := (a + 1) % F if loop else mini(a + 1, F - 1)
		var fa := fr[a]
		var fb := fr[b] if b > a else (N if loop else fa + 1)
		T.append(V[a].lerp(V[b], clampf(float(f - fa) / maxf(1, fb - fa), 0, 1)))
	var sg := (2.6 if loop or N > 55 else .8) * fps / 30.0
	var R := int(ceil(sg * 2.5))
	var pesi := PackedFloat32Array()
	for d in range(-R, R + 1):
		pesi.append(exp(-d * d / (2 * sg * sg)))
	var me := 0.0
	var ma := 0.0
	for f in PS.size():
		var o := Vector3.ZERO
		var n := 0.0
		for d in range(-R, R + 1):
			o += T[posmod(f + d, N) if loop else clampi(f + d, 0, N - 1)] * pesi[d + R]
			n += pesi[d + R]
		o /= n
		PS[f]["a" + s] = o
		var q := _dati(PS[f], s)
		var g := _gomito(q, o.x)
		var sc := rad_to_deg(_lama(g[2], g[3], q.m, o.y, o.z).angle_to(q.b))
		me += sc / PS.size()
		ma = maxf(ma, sc)
	scarti[s] = Vector2(me, ma)

func _braccio(D: Dictionary, G: Dictionary, s: String, P: Dictionary) -> void:
	var q := _dati(P, s)
	var a: Vector3 = P["a" + s]
	var g := _gomito(q, a.x)
	var fd: Vector3 = g[2]
	var ua := "uarm_" + s
	var fa := "farm_" + s
	var hn := "hand_" + s
	_clav(D, G, s, q.t, P.sp.x if s == "l" else -P.sp.y)
	var rp := Vector3(0, -.2, -1)
	D[ua] = frame(g[0] - q.sh, g[4]) * frame(pos(fa) - pos(ua), rp).inverse()
	# mezza torsione la prende l'avambraccio (con il bracciale), mezza il polso
	D[fa] = Basis(fd, deg_to_rad(a.y * .5) * q.m) * frame(fd, g[4]) * frame(pos(hn) - pos(fa), rp).inverse()
	var tt: Vector3 = (g[3] as Vector3).rotated(fd, deg_to_rad(a.y) * q.m)
	var dv := deg_to_rad(a.z - INCL0)
	var T := tt * cos(dv) + fd * sin(dv)
	var F := fd * cos(dv) - tt * sin(dv)
	var N := F.cross(T)
	var ps: float = deg_to_rad(9.0 + P.get(s + "p", Vector3.ZERO).x) * q.m  # il pugno sta un po' verso il dorso
	F = F.rotated(T, ps)
	N = N.rotated(T, ps)
	var f0 := (pos(hn) - pos(fa)).normalized()
	var t0 := (Vector3.BACK - f0 * f0.z).normalized()
	D[hn] = Basis(F, T, N) * Basis(f0, t0, f0.cross(t0)).inverse()
	if P.has(s + "d"):
		var v: Vector3 = P[s + "d"]
		for i in 5:
			var r := "hand_" + s
			# le tre dita non si aprono insieme: guida il mignolo, il medio arriva ultimo
			var am := v.z if i == 0 else (v.x if i == 1 else (v.y if v.y <= 0 or v.y >= 1 else clampf(v.y * 1.24 - .08 * (4 - i), 0, 1)))
			for j in 3:
				var n := "dito%d%d_%s" % [i, j, s]
				D[n] = D[r] * Basis(_pot(mani[n], am))
				r = n
	if P.has(s + "w"):
		if not D.has("dito10_" + s):
			D["dito10_" + s] = D[hn]
		D["weapon_" + s] = D["dito10_" + s] * Basis(_ax[s], deg_to_rad(P[s + "w"].x))

## Frazione di una rotazione (anche oltre 1 o negativa)
static func _pot(q: Quaternion, f: float) -> Quaternion:
	var a := q.get_angle()
	return Quaternion(q.get_axis(), a * f) if a > .0001 else Quaternion.IDENTITY

static func _pch(v0, v1, v2, v3, t0: float, t1: float, t2: float, t3: float, t: float):
	# Hermite con tangenti limitate: niente overshoot sui tempi stretti
	var h := t2 - t1
	var s := (t - t1) / h
	var o: Vector3
	for i in 3:
		var d1: float = (v2[i] - v1[i]) / h
		var d0: float = (v1[i] - v0[i]) / (t1 - t0) if t1 > t0 else 0.0
		var d2: float = (v3[i] - v2[i]) / (t3 - t2) if t3 > t2 else 0.0
		var m1 := 0.0 if d0 * d1 <= 0 else 2.0 * d0 * d1 / (d0 + d1)
		var m2 := 0.0 if d1 * d2 <= 0 else 2.0 * d1 * d2 / (d1 + d2)
		var s2 := s * s
		var s3 := s2 * s
		o[i] = (2 * s3 - 3 * s2 + 1) * v1[i] + (s3 - 2 * s2 + s) * h * m1 + (3 * s2 - 2 * s3) * v2[i] + (s3 - s2) * h * m2
	return o

## keys: [[t, {prop: Vector3}], ...] con ereditarietà dalla chiave precedente.
func from_keys(keys: Array, loop := false, base := {}) -> Animation:
	var ks := []
	var cur := DEF.duplicate()
	cur.merge(base, true)
	for e in keys:
		for p in e[1]:
			if DITA.has(p) and not cur.has(p):
				cur[p] = DITA[p]
	for e in keys:
		cur = cur.duplicate()
		cur.merge(e[1], true)
		ks.append([float(e[0]), cur])
	var T: float = ks[-1][0]
	if not loop and T < 1.6:  # pose spinte: torsione di busto e bacino amplificata rispetto alla posa di partenza
		var b0: Dictionary = DEF.duplicate()
		b0.merge(base, true)
		for k in ks:
			for p in ["c", "pr"]:
				var dv: Vector3 = k[1][p] - b0[p]
				if dv.length() < 75:
					k[1][p] = b0[p] + dv * 1.24
	return bake(T, loop, func(t: float) -> Dictionary:
		var i := 0
		while i < ks.size() - 2 and t > ks[i + 1][0]: i += 1
		var a = ks[maxi(i - 1, 0)]; var b = ks[i]; var c = ks[i + 1]; var d = ks[mini(i + 2, ks.size() - 1)]
		var o := {}
		for p in a[1]: o[p] = _pch(a[1][p], b[1][p], c[1][p], d[1][p], a[0], b[0], c[0], d[0], t)
		return o)

func bake(T: float, loop: bool, fn: Callable, capi := {}) -> Animation:
	var an := Animation.new()
	an.length = T
	an.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var n := maxi(2, int(round(T * fps)) + 1)
	var tr := {}
	var last := {}
	var PS := range(n).map(func(f): return fn.call(T * f / (n - 1)))
	if not mani.is_empty() and not PS[0].has("D"):
		_braccia(PS, loop)
		for c in ["al", "ar"]:  # anche gomiti e polsi partono e finiscono come nel riposo
			if capi.has(c):
				for f in n:
					var t := T * f / (n - 1)
					PS[f][c] = (PS[f][c] as Vector3).lerp(capi[c], maxf(1.0 - sm(t / .5), sm((t - T + .5) / .5)))
		an.set_meta("scarti", scarti.duplicate())
	for f in n:
		var t := T * f / (n - 1)
		var S: Dictionary = PS[f]
		if not S.has("D"):
			S = solve(S)
		var g := {}
		for b in names:
			var pb: String = par[b]
			g[b] = (S.D[b] * rest[b].basis) if S.D.has(b) else ((g[pb] * (rest[pb].basis.inverse() * rest[b].basis)) if pb != "" else rest[b].basis)
			if not S.D.has(b):
				continue
			var l := (g[b] if pb == "" else g[pb].inverse() * g[b]) as Basis
			var q := l.orthonormalized().get_rotation_quaternion()
			if last.has(b) and last[b].dot(q) < 0:
				q = -q
			last[b] = q
			if not tr.has(b):
				tr[b] = an.add_track(Animation.TYPE_ROTATION_3D)
				an.track_set_path(tr[b], "Skeleton3D:" + b)
			an.rotation_track_insert_key(tr[b], t, q)
		var hip: String = S.get("hip", "pelvis")
		if not tr.has("_p"):
			tr["_p"] = an.add_track(Animation.TYPE_POSITION_3D)
			an.track_set_path(tr["_p"], "Skeleton3D:" + hip)
		an.position_track_insert_key(tr["_p"], t, (rest[par[hip]] as Transform3D).affine_inverse() * (S.pel as Vector3))
	return an

## Ciclo di locomozione: c = {v:velocità m/s, T:periodo, dir:Vector3, duty, lift, lean, crouch, bounce, arm:0..1, base:{pose braccia}, twist}
func loco(c: Dictionary) -> Animation:
	var T: float = c.T
	var dir: Vector3 = c.get("dir", Vector3.BACK)
	var duty: float = c.get("duty", .4)
	var stance: float = c.v / k * T * duty
	var lift: float = c.get("lift", .18)
	var base: Dictionary = c.get("base", {})
	var tw: float = c.get("twist", 12.0)
	var arm: float = c.get("arm", 1.0)
	var wd: float = c.get("width", .0)
	var foot := func(ph: float) -> Array:
		ph = fposmod(ph, 1.0)
		if ph < duty:
			var s := ph / duty
			return [dir * stance * (.5 - s), Vector3(0, lerpf(-14.0, 0, minf(s * 4, 1)) + (24.0 * smoothstep(.65, 1.0, s)), 0)]
		var u := (ph - duty) / (1.0 - duty)
		var e := u * u * (3 - 2 * u)
		var y := lift * sin(PI * pow(u, .8))
		return [dir * stance * (-.5 + e) + Vector3(0, y, 0), Vector3(0, lerpf(24 + 46.0 * minf(lift * 3, 1) * sin(PI * minf(u * 1.5, 1)), -14, smoothstep(.35, 1, u)), 0)]
	return bake(T, true, func(t: float) -> Dictionary:
		var ph := t / T; var P := DEF.duplicate(); P.merge(base, true)
		var a := TAU * ph; var L: Array = foot.call(ph + duty * .5); var R: Array = foot.call(ph + duty * .5 + .5)
		var back := 1.0 if dir.z >= -.1 else -1.0
		P.lf = L[0] + Vector3(wd, 0, 0); P.rf = R[0] - Vector3(wd, 0, 0)
		P.lfr = Vector3(0, L[1].y * back, 0); P.rfr = Vector3(0, R[1].y * back, 0)
		var bo: float = c.get("bounce", .035)
		P.p += Vector3(0, -c.get("crouch", .08) + bo * -cos(2 * a), 0)
		P.pr += Vector3(-tw * cos(a) * dir.z, c.get("lean", 10.0) * dir.z * .5, 2.5 * sin(a) - c.get("lean", 10.0) * dir.x * .5)
		P.c += Vector3(tw * 2.0 * cos(a) * dir.z, c.get("lean", 10.0) * dir.z * .7, -2.0 * sin(a) - c.get("lean", 10.0) * dir.x * .4)
		P.h += Vector3(0, c.get("lean", 10.0) * .35, 0)
		P.lh += Vector3(0, .05 * absf(cos(a)), -.20 * cos(a)) * arm
		P.rh += Vector3(0, .05 * absf(cos(a)), .20 * cos(a)) * arm
		return P)

func idle(T: float, base: Dictionary, amt := 1.0) -> Animation:
	return bake(T, true, func(t: float) -> Dictionary:
		var P := DEF.duplicate(); P.merge(base, true); var s := sin(TAU * t / T); var c2 := cos(TAU * t / T)
		P.p += Vector3(.008 * c2, .010 * s, 0) * amt; P.c += Vector3(1.0 * c2, -1.6 * s, 0) * amt; P.h += Vector3(2.0 * c2, .6 * s, 0) * amt
		P.lh += Vector3(.004, .014 * s, .004 * c2) * amt; P.rh += Vector3(-.004, .014 * c2, .004 * s) * amt; P.lh2 += Vector3(.006 * c2, .012 * c2, 0) * amt; P.rh2 += Vector3(-.006 * s, .012 * s, 0) * amt
		return P)

# ------------------------------------------------------------------ movimento vivo
## Curva morbida a velocità e accelerazione continue
static func sm(x: float) -> float:
	x = clampf(x, 0, 1)
	return x * x * x * (x * (x * 6 - 15) + 10)
## Valore che passa per tappe: [[inizio, durata, valore], ...]; tra una tappa e l'altra resta fermo
static func via(t: float, v, L: Array):
	for q in L:
		v = lerp(v, q[2], sm((t - q[0]) / q[1]))
	return v
## Come `via` ma per direzioni: ruota da una all'altra ad arco, senza passare dal centro
static func verso(t: float, v: Vector3, L: Array) -> Vector3:
	v = v.normalized()
	for q in L:
		v = v.slerp((q[2] as Vector3).normalized(), sm((t - q[0]) / q[1]))
	return v
## Respiro di 4 s: inspira svelto, espira lento, breve pausa. A = ampiezza di ogni respiro
static func respiro(t: float, A: Array, d := 4.0) -> float:
	t = fposmod(t, d * A.size())
	var u := fmod(t, d) / d
	return A[int(t / d)] * sm(u / .40) * (1.0 - sm((u - .43) / .50))
## Oscillazione irregolare che si richiude su T: armoniche lente con fasi sparse
static func deriva(t: float, T: float, seme: int, a := 3, b := 8) -> float:
	var o := 0.0
	var n := 0.0
	for i in range(a, b):
		o += sin(TAU * i * t / T + fposmod(sin(i * 127.1 + seme * 311.7) * 43758.5453, TAU)) / i
		n += 1.0 / i
	return o / n
## Piede piantato sulla punta: alza il tallone di `a` gradi e ruota di `yaw` senza far scivolare l'avampiede. Ritorna [spostamento, rotazione]
func tallone(yaw0: float, yaw: float, a: float) -> Array:
	var q := Vector3(0, .012 - pos("foot_l").y, .125 * k)
	return [(eul(Vector3(yaw0, 0, 0)) * q - eul(Vector3(yaw, a, 0)) * q) / k, Vector3(yaw, a, 0)]
func _busto(P: Dictionary) -> Array:
	var pel := eul(P.pr)
	var ch := pel * eul(P.c)
	var g: Vector3 = pos("pelvis") + P.p * k + pel * (pos("spine") - pos("pelvis")) + pel * eul(P.c * .4) * (pos("chest") - pos("spine"))
	return [ch, g + ch * ((pos("uarm_l") + pos("uarm_r")) * .5 - pos("chest"))]

var quiete := {}  ## posa del primo fotogramma dell'ultimo movimento: i gesti partono e finiscono esattamente qui

## fn(t) dà la posa voluta. Ogni parte la insegue con la propria inerzia: il gesto nasce dal bacino, passa per busto e spalle e arriva tardi a mani e lame,
## che oltrepassano di poco e si assestano. Mani e lame inseguono nello spazio del modello: quando il busto ruota restano indietro, come braccia vere.
func viva(T: float, loop: bool, fn: Callable) -> Animation:
	var n := int(round(T * fps)) + 1
	var sub := 8 if fps < 45 else 4
	var dt := T / (n - 1) / sub
	var out := []
	var X := {}
	var W := {}
	var N := (n - 1) * sub
	for i in range(N * (3 if loop else 1) + 1):
		var P := DEF.duplicate()
		P.merge(fn.call(fmod(i * dt, T) if loop else i * dt), true)
		var h: float = (dt if i else 0.0)
		var z: float = P.get("brio", 1.0)  # >1: gesti scattanti
		P.erase("brio")
		for c in MOLLE:
			if P.has(c):
				_molla(X, W, c, P[c], MOLLE[c], h, z)
				P[c] = X[c]
		var B := _busto(P)
		var ch: Basis = B[0]
		for s in ["l", "r"]:
			_molla(X, W, "m" + s, B[1] + ch * (P[s + "h"] * ka), MOLLE.mano, h, z)
			_molla(X, W, "b" + s, ch * (P[s + "b"] as Vector3).normalized(), MOLLE.lama, h, z)
			X["b" + s] = X["b" + s].normalized()
			W["b" + s] -= X["b" + s] * X["b" + s].dot(W["b" + s])
			P[s + "h"] = ch.inverse() * (X["m" + s] - B[1]) / ka + P.get(s + "o", Vector3.ZERO)
			P.erase(s + "o")
			P[s + "b"] = (ch.inverse() * X["b" + s]).normalized()
		if i >= N * (2 if loop else 0) and i % sub == 0:
			for c in ["lw", "rw"]:  # i giri completi non si riavvolgono
				if P.has(c):
					P[c] = P[c].posmod(360.0)
					for q in 3:
						if P[c][q] > 180:
							P[c][q] -= 360
			out.append(P)
	if loop:
		out[-1] = out[0]
	else:  # chiude esattamente sulla posa di partenza
		for f in out.size():
			var u := sm((f / fps - (T - .5)) / .5)
			if u > 0:
				for c in out[f]:
					out[f][c] = (out[f][c] as Vector3).lerp(out[0][c], u)
	var capi := {} if loop else quiete
	var an := bake(T, loop, func(t: float) -> Dictionary: return out[clampi(int(round(t * fps)), 0, out.size() - 1)], capi)
	if loop:
		quiete = out[0]
	for i in an.get_track_count():  # curve tra le chiavi: moto liscio anche sugli schermi a 90 e 120 Hz
		an.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
	return an

static func _molla(X: Dictionary, W: Dictionary, c: String, tg: Vector3, m: Array, dt: float, z: float) -> void:
	if not X.has(c):
		X[c] = tg
		W[c] = Vector3.ZERO
		return
	var w: float = TAU * m[0] * z
	W[c] += ((tg - X[c]) * w * w - W[c] * 2.0 * m[1] * w) * dt
	X[c] += W[c] * dt

# ------------------------------------------------------------------ creature a catena (ragno, segugio)
func chain(D: Dictionary, bones: Array, a: Vector3, t: Vector3, body: Basis, end: Vector3) -> void:
	var pts := [a]
	var L := []
	for i in bones.size():
		var p1: Vector3 = end if i == bones.size() - 1 else pos(bones[i + 1])
		L.append(pos(bones[i]).distance_to(p1))
		pts.append(a + body * (p1 - pos(bones[0])))
	for it in 8:
		pts[-1] = t
		for i in range(pts.size() - 2, 0, -1):
			pts[i] = pts[i + 1] + (pts[i] - pts[i + 1]).normalized() * L[i]
		for i in range(1, pts.size()):
			pts[i] = pts[i - 1] + (pts[i] - pts[i - 1]).normalized() * L[i - 1]
	for i in bones.size():
		var p1: Vector3 = end if i == bones.size() - 1 else pos(bones[i + 1])
		D[bones[i]] = Basis(Quaternion((body * (p1 - pos(bones[i]))).normalized(), (pts[i + 1] - pts[i]).normalized())) * body

## fn(t)-> {p, r, parts:{osso:euler relativo}, feet:[Vector3 offset]}. legs: [[ossa, punta]]
func creature(T: float, loop: bool, hip: String, legs: Array, fn: Callable) -> Animation:
	return bake(T, loop, func(t: float) -> Dictionary:
		var P: Dictionary = fn.call(t); var D := {"root": Basis()}; var G := {"root": Vector3.ZERO}
		D[hip] = eul(P.r); G[hip] = pos(hip) + P.p
		for b in names:
			if b == "root" or b == hip or not P.parts.has(b): continue
			_fk(D, G, b, D[par[b]] * eul(P.parts[b]), par[b])
		for i in legs.size():
			var bs: Array = legs[i][0]; var pb: String = par[bs[0]]
			chain(D, bs, G[pb] + D[pb] * (pos(bs[0]) - pos(pb)), legs[i][1] + P.feet[i], D[pb], legs[i][1])
		return {"D": D, "pel": G[hip], "hip": hip})
