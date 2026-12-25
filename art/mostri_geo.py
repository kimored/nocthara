"""Mostri e custodi di Nocthara: sculture a forme grandi. Uso: mostri_geo.py nome [pezzo...] [--fast] -> art/cache/<nome>_geo.pkl (python di sistema)."""
import sys, os, time, pickle
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, 'lib'))
from multiprocessing import Pool
from mostridef import *
import mostridef
from forma import *
M = {}   # mostro -> (pezzi, opzioni)


def gonna(n, z0, z1, r0, r1, w, nf=9, amp=.030, hem=None, arc=(-180, 180), nu=65, nv=15, th=.009, c=(0, 0), pw=.8, sd=0, uvk=1., fit=None, grp='body', cv=(0, 0), pf=None):
    """Stoffa che scende attorno al corpo: r0/r1 = semiassi (x, y) in alto e in basso; hem(u) lunghezza relativa; cv = scarto del centro in basso. attr = (u -1..1, metri dall'orlo, v, rovescio)."""
    u, s = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv), indexing='ij'); ln = (hem(u[:, :1]) if hem else np.ones((nu, 1))); v = s * (1 + (ln - 1) * s ** 1.3); a = np.radians(arc[0] + (arc[1] - arc[0]) * u); k = np.clip(v, 0, 1.3) ** pw if pf is None else np.interp(v, *pf)
    rx, ry = r0[0] + (r1[0] - r0[0]) * k, r0[1] + (r1[1] - r0[1]) * k; h, f, st_, _ = falde(u, np.clip(v, 0, 1), nf, sd); d = amp * h * st_ * (.35 + .65 * np.clip(v, 0, 1)); p = np.stack([c[0] + cv[0] * v + np.sin(a) * (rx + d), c[1] + cv[1] * v - np.cos(a) * (ry + d), z0 + (z1 - z0) * v], -1)
    if fit is not None: p = fit(p)
    e = np.cumsum(np.linalg.norm(np.diff(p, axis=1, prepend=p[:, :1]), axis=-1), 1); e = e[:, -1:] - e; O_ = np.stack([np.sin(a), -np.cos(a), 0 * a + .15], -1); v_, q, at, uu = slab(p, th, np.stack([(u * 2 - 1).ravel(), e.ravel(), v.ravel()], 1), O_); return part(n, grp, v_, q, w, at, uvk, uvc=uu, ow=.45 + .55 * np.clip(at[:, 1] / .05, 0, 1))


def fuori(campo, off=.006, it=8, mx=.03):
    """Spinge una stoffa fuori dal corpo: campo(x, y, z) -> distanza."""
    def fn(p):
        for _ in range(it): d = campo(*np.moveaxis(p, -1, 0)); g_ = nz(np.stack([campo(*np.moveaxis(p + np.eye(3)[c] * 1e-3, -1, 0)) - d for c in range(3)], -1)); p = p + g_ * np.clip(off - d, 0, mx)[..., None]
        return p
    return fn


def pendi(p, B, giu=.75, apre=.55, largo=.17):
    """Pesi di un pannello che pende davanti (o dietro) alle gambe: le segue insieme, senza aprirsi a ventaglio."""
    x, z = p['v'][:, 0], p['v'][:, 2]; Z = B.Z; s_ = lambda a, b: np.clip((z - Z(a)) / (Z(b) - Z(a)), 0, 1); c, m, k = s_(1.16, 1.36), s_(.98, 1.12), giu * (1 - s_(.62, 1.02)) ** .8; l = .5 + .5 * apre * np.clip(x / largo, -1, 1)
    p['wb'] = ['chest', 'spine', 'pelvis', 'thigh_l', 'thigh_r']; p['w'] = np.stack([c, (1 - c) * m, (1 - c) * (1 - m) * (1 - k), (1 - c) * (1 - m) * k * l, (1 - c) * (1 - m) * k * (1 - l)], 1).astype(F); return p


def lati(L, w=None):
    """Come both(), con pesi clavicola/braccio se w e' una coppia."""
    o = both(L)
    if w:
        for p in o: c = p['n'][-1]; p['wb'] = [f'{b}_{c}' for b in w[0]]; p['w'] = np.tile(np.array([w[1]], F), (len(p['v']), 1))
    return o


# ================================================================ OSSA: guardia, arciere (e base del re)
def ossa_busto(B, g, nr=5, r=.0150, W=1.0):
    """Colonna, gabbia a cinque costole larghe, sterno, clavicole, bacino a farfalla."""
    m = g.mirror(); Z = B.Z; hy = B.J['neck'][1] - .015; k = B.KZ; d = None; pts = [(0, .045, Z(.97)), (0, .028, Z(1.08)), (0, .040, Z(1.20)), (0, .062 + hy * .5, Z(1.36)), (0, .045 + hy, Z(1.50)), (0, .018 + hy * 1.1, Z(1.61))]; c = curve(pts, 13); T = nz(np.gradient(c, axis=0))
    for i, (p, t) in enumerate(zip(c, T)): R_ = look(t, (0, -1, 0)); s = (1.36 - .030 * i) * k; q = smin(ell(g, p, (.033 * s, .029 * s, .0235 * s), R_), cone(g, p + (0, .016 * s, 0), p + (0, .056 * s, -.018 * s), .0105 * s, .0055 * s), .008); d = q if d is None else np.minimum(d, q)
    for i in range(nr):
        t = i / (nr - 1); z = Z(1.445 - .235 * t); w = np.interp(t, [0, .3, .65, 1], [.098, .134, .142, .118]) * W * (k * .5 + .5); y = np.interp(t, [0, .4, 1], [.072, .104, .094]) * (k * .5 + .5); q = g.xf((0, .010 + hy * .6, z), rot(20)); e = np.sqrt((q.x / w) ** 2 + (q.y / y) ** 2); rr = r * k * (1.20 - .25 * t); s = np.sqrt(((e - 1) * min(w, y)) ** 2 + (q.z * .60) ** 2) - rr
        if i >= nr - 2: s = smax(s, -(q.y + y * (.62 if i == nr - 1 else .92)), .008)   # fluttuanti: non arrivano allo sterno
        d = smin(d, s, .006)
    d = smin(d, box(g, (0, -.088 * (k * .5 + .5) + hy * .6, Z(1.375)), (.021 * k, .0105 * k, .080 * k), .008, rot(-9)), .008); d = np.minimum(d, osso(m, (.020, -.080 + hy * .7, Z(1.468)), B.S + (-.012, -.004, .020), .0135 * k, 1.2, 1.35))
    d = np.minimum(d, smax(ell(m, (.092 * W, .078 + hy * .7, Z(1.395)), (.052 * k, .017 * k, .082 * k), rot(10, 0, 18)), -ell(m, (.092 * W, .098 + hy * .7, Z(1.392)), (.038 * k, .014 * k, .064 * k), rot(10, 0, 18)), .006))
    return d


def ossa_braccio(B, g, r=1.0):
    """Lato sinistro: omero, doppio avambraccio."""
    k = B.KZ * r; e = nz(np.cross(B.R - B.E, a_(0, 1, 0))); d = osso(g, B.S, B.E, .0240 * k, 1.9, 1.6); d = np.minimum(d, osso(g, B.E + (0, -.014 * k, 0), B.R + (0, -.016 * k, 0), .0175 * k, 1.35, 1.40, .15, (0, 1, 0))); return np.minimum(d, osso(g, B.E + (0, .015 * k, 0), B.R + (0, .017 * k, 0), .0150 * k, 1.55, 1.35, .15, (0, 1, 0)))


def ossa_mano(B, g, s=1.42):
    """Pugno d'ossa: dita a falangi separate, nocche grosse, spazio per l'impugnatura."""
    W, N = B.R, B.N; ax = nz(N - W); up = B.OUT; g0 = a_(*B.H.grip()); k = B.KZ * s; d = smin(ell(g, W + ax * .012 * k, (.022 * k, .028 * k, .018 * k), look(ax)), cone(g, W + ax * .01 * k, W + ax * .05 * k, .016 * k, .026 * k, (up, .55)), .010)
    for i in range(4):
        y = (-.036 + .0245 * i) * k; L = (1, 1.08, 1.02, .88)[i]; P = [W + ax * .030 * k + up * .006 * k + (0, y * .5, 0), W + ax * .078 * k + up * .020 * k + (0, y, 0), g0 + ax * .040 * k * L + up * .012 * k + (0, y, 0), g0 + ax * .030 * k * L - up * .026 * k + (0, y, 0), g0 - ax * .010 * k - up * .030 * k + (0, y, 0)]
        for a, b, r in zip(P[:-1], P[1:], (.0090, .0110, .0100, .0088)): d = np.minimum(d, osso(g, a, b, r * k, 1.15, 1.25, .30, (0, 1, 0)))
    t = [W + ax * .022 * k + (0, -.026 * k, 0), g0 - ax * .022 * k + (0, -.056 * k, 0), g0 + ax * .018 * k - up * .028 * k + (0, -.050 * k, 0)]
    for a, b in zip(t[:-1], t[1:]): d = np.minimum(d, osso(g, a, b, .0105 * k, 1.2, 1.2, .28, (0, 1, 0)))
    return d


def ossa_gamba(B, g, r=1.0):
    k = B.KZ * r; d = osso(g, B.Q + (.012, .004, .004), B.G + (0, .004, .010), .0275 * k, 1.7, 1.6); d = np.minimum(d, osso(g, B.G + (-.006, .006, -.018), B.A + (-.006, .004, .012), .0235 * k, 1.65, 1.40)); d = np.minimum(d, osso(g, B.G + (.030, .018, -.040), B.A + (.026, .012, .010), .0110 * k, 1.3, 1.5, .1)); d = np.minimum(d, ell(g, B.G + (0, -.026, .004), (.024 * k, .015 * k, .027 * k)))
    A, T = B.A, B.T; q = smin(ell(g, A + (0, .024, -.050), (.033 * k, .046 * k, .034 * k)), ell(g, A + (0, -.018, -.022), (.036 * k, .042 * k, .029 * k)), .012); d = np.minimum(d, q)
    for i, x in enumerate((-.030, 0, .030)):
        p0 = A + (x * .5, -.032, -.030); p1 = T + (x * 1.15, .030, .014); p2 = T + (x * 1.50, -.052 + .010 * i, .003); d = np.minimum(d, osso(g, p0, p1, .0170 * k, 1.0, 1.15, .2, (1, 0, 0))); d = np.minimum(d, osso(g, p1, p2, .0155 * k, 1.1, .9, .2, (1, 0, 0)))
    return smax(d, -(g.z - .002), .003)


def testa_ossa(B, apri=.006, tr=(2600, 1100, 120)):
    g = G(B.W(-.105, -.130, -.150), B.W(.105, .135, .145), .0030 * B.K / 1.28); q = B.loc(g); T = teschio(q); o = [sdf('teschio', 'body', T * B.K, g, 'head', tr[0], 1.9), sdf('mandibola', 'body', mandibola(q, apri) * B.K, g, 'head', tr[1], 1.6)]
    m = q.mirror(); o.append(sdf('occhi', 'body', sphere(m, (.0315, -.066, .0015), .0088) * B.K, g, 'head', tr[2], .8)); return o


def torso_ossa(R, W=1.0):
    B = R['B']; g = G((-.27, -.18, B.Z(.86)), (.27, .19, B.Z(1.66)), .0042); return [sdf('busto', 'body', ossa_busto(B, g, W=W), g, ['pelvis', 'spine', 'chest', 'neck', 'clav_l', 'clav_r'], 4200, 1.35, 1), sdf('buio', 'body', smin(ell(g, (0, .016, B.Z(1.350)), (.088, .062, .118)), ell(g, (0, .014, B.Z(1.25)), (.070, .048, .06)), .03), g, ['spine', 'chest'], 260, .4)]
def arti_ossa(R):
    B = R['B']; ga = G((.15, -.08, B.Z(1.00)), (.62, .10, B.Z(1.54)), .0036); gm = G(B.R + (-.055, -.085, -.17), B.R + (.150, .085, .055), .0027); gl = G((.03, -.23, -.01), (.20, .13, B.Q[2] + .06), .0040)
    return both([('braccio', 'body', ossa_braccio(B, ga), ga, ['clav_l', 'uarm_l', 'farm_l'], 1100, 1.2, 1), ('mano', 'body', ossa_mano(B, gm), gm, 'hand_l', 1400, 1.4, 1), ('gamba', 'body', ossa_gamba(B, gl), gl, ['thigh_l', 'shin_l', 'foot_l'], 1700, 1.2, 1)])


def guardia_testa(R):
    B = R['B']; o = testa_ossa(B); K = B.K; g = G(B.W(-.12, -.135, -.09), B.W(.12, .135, .215), .0030); q = B.loc(g)   # calotta di cera con tre mozziconi
    w = colata(q, cranio(q), .072, [(-.62, .058, .20), (-.18, .024, .16), (.30, .040, .17), (.98, .088, .24), (1.65, .050, .20), (2.35, .100, .26), (3.05, .060, .22), (-2.45, .092, .25), (-1.75, .048, .20), (-1.18, .074, .21)], .0085); C_ = [((.006, .018, .122), .0235, .070), ((-.046, -.002, .102), .0170, .040), ((.052, .004, .098), .0145, .022)]
    for i, (p, r, h) in enumerate(C_): w = smin(w, candela(q, p, r, h, i * 2.3 + 1), .008)
    o.append(sdf('cera', 'body', w * K, g, 'head', 3000, 1.7)); g = G(B.W(-.08, -.05, .10), B.W(.09, .07, .33), .0028); q = B.loc(g)
    o.append(sdf('fiamme', 'body', U(*[fiamma(q, a_(*p) + (0, 0, h - .002), h2, r2, i) for i, ((p, r, h), h2, r2) in enumerate(zip(C_, (.078, .058, .042), (.0170, .0128, .0098)))]) * K, g, 'head', 900, 1.0)); return o


def guardia_abiti(R):
    B = R['B']; Z = B.Z; H = B.H; o = []; g = G((-.27, -.25, Z(1.36)), (.27, .27, Z(1.58)), .0042); b = H.body(g, False); m = g.mirror()
    # gorgiera di ferro: collare largo a due falde
    x, y = g.x / 1.16, g.y - .012 + .10 * (g.z - Z(1.46)); r = np.hypot(x, y); co = np.abs(np.cos(np.arctan2(x, -y))); R1 = .150 + .062 * co ** 3 - .012 * np.sin(np.arctan2(x, -y) * 2) ** 2; sl = Z(1.520) - .10 * (r - .07) - 3.1 * np.clip(r - .07, 0, 1) ** 2 - g.z; f1 = np.abs(sl) * .78 - .0068; c1 = smax(smax(f1, (r - R1) * .9, .004), .076 - r, .004); c1 = np.minimum(c1, np.sqrt(((r - R1) * .9) ** 2 + (sl * .8) ** 2) - .0118)
    n = np.minimum(np.sqrt((r - .080) ** 2 + ((g.z - Z(1.535) - .10 * g.y)) ** 2) - .0135, np.sqrt((r - .083) ** 2 + ((g.z - Z(1.511) - .10 * g.y)) ** 2) - .0150); o.append(sdf('gorgiera', 'body', np.minimum(c1, n), g, (['chest', 'clav_l', 'clav_r', 'neck'], .05), 2600, 1.5, 1))
    # spallaccio a coppa, solo a sinistra (lato scudo)
    g = G((.10, -.20, Z(1.22)), (.47, .22, Z(1.70)), .0046); c = B.S + (.030, 0, .006); al = (g.x - c[0]) * B.AX[0] + (g.y - c[1]) * B.AX[1] + (g.z - c[2]) * B.AX[2]; d = None
    for i, (a0, s_) in enumerate(((.040, 1.0), (.092, .90))): e = ell(g, c + B.AX * (.030 * i), (.134 * s_, .136 * s_, .116 * s_), rot(0, 38)); x = smax(shell(e, -.004, .0070), np.maximum(al - a0, -al + (.0 if i else -9)), .004); x = np.minimum(x, smax(shell(e, -.003, .0135), np.abs(al - a0 + .010) - .0105, .003)); d = x if d is None else np.minimum(d, x)
    d = smax(d, .135 - g.x, .004); ph = np.arctan2(-(g.y - c[1]), (g.x - c[0]) * B.OUT[0] + (g.z - c[2]) * B.OUT[2]); e = ell(g, c, (.134, .136, .116), rot(0, 38)); d = np.minimum(d, np.sqrt(np.maximum(e - .006, 0) ** 2 + (al - .008) ** 2 + (((ph + .30) % .60 - .30) * .13) ** 2) - .0125); p = sdf('spallaccio', 'body', smax(d, .135 - g.x, .004), g, ['clav_l', 'uarm_l'], 2000, 1.5, 1); p['wb'] = ['clav_l', 'uarm_l']; p['w'] = np.tile(np.array([[.5, .5]], F), (len(p['v']), 1)); o.append(p)
    # cintura larga con borchia a disco d'eclissi
    g = G((-.22, -.20, Z(.90)), (.22, .18, Z(1.08)), .0040); b = H.body(g, False); z = g.z - Z(.992) - .05 * g.x; o.append(sdf('cintura', 'body', smax(shell(b, .004, .0185 + .003 * (np.abs(np.abs(z) - .022) < .005)), np.abs(z) - .031, .004), g, 'pelvis', 1100, 1.2, 1)); c = a_(0, -.128, Z(.990)); e = g.xf(c, rot(-6)); r = np.hypot(e.x, e.z); o.append(sdf('fibbia', 'body', smax(np.minimum(np.abs(r - .034) - .0085, np.abs(r) - .022 + .004), np.abs(e.y) - .010 + .006 * (r < .026), .003), g, 'pelvis', 500, 1.4, 1))
    g = G((-.19, -.16, Z(.93)), (.19, .16, Z(1.13)), .0045); an = np.arctan2(g.x, -g.y); q = np.abs(((g.z - Z(1.0)) * 22 + .35 * np.sin(an * 2 + 1)) % 1 - .5); o.append(sdf('vita', 'body', smax(smax(cone(g, (0, .004, Z(.975)), (0, .016, Z(1.085)), .160, .088, ((0, 1, 0), .78)), g.z - Z(1.10), .02) + .007 * np.clip(1 - q / .16, 0, 1), Z(.955) - g.z, .004), g, ['pelvis', 'spine'], 900, 1.1))
    # tabarro: telo davanti e dietro, brandelli ai fianchi
    w = (['pelvis', 'thigh_l', 'thigh_r'], .07); o.append(gonna('tabarro', Z(.985), .47, (.152, .118), (.205, .205), w, 4, .030, lambda u: punte(u, 3, 1, .82, 1.06), (-52, 52), 33, 16, sd=1, uvk=1.35)); o.append(gonna('tabarrod', Z(.985), .43, (.152, .118), (.225, .225), w, 5, .034, lambda u: punte(u, 4, 5, .74, 1.06), (118, 242), 41, 16, sd=4, uvk=1.1))
    for i, (a0, a1, z1) in enumerate(((58, 112, .62), (248, 302, .66))): o.append(gonna(f'fianco{i}', Z(.985), z1, (.156, .122), (.215, .200), w, 3, .024, lambda u: punte(u, 2, 7 + i, .66, 1.05), (a0, a1), 19, 11, sd=6 + i, uvk=1.0))
    return o


def guardia_gambe(R):   # uno schiniere solo, a sinistra; benda alla gamba destra
    B = R['B']; g = G((.01, -.14, .08), (.23, .14, .60), .0042); t, r, an = B.leg(g); rr = np.interp(np.asarray(g.z).ravel(), [.12, .20, .42, .54], [.050, .054, .072, .080]).reshape(np.shape(g.z)); d = np.minimum(np.abs(r - rr) - .0062, np.maximum(np.abs(r - rr - .008) - .006, np.minimum(np.abs(g.z - .166), np.abs(g.z - .440 - .085 * np.clip(np.cos(an), 0, 1) ** 2)) - .012)); d = smax(d, smax(np.maximum(g.z - .455 - .085 * np.clip(np.cos(an), 0, 1) ** 2, .150 - g.z), np.abs(an) - 1.9, .01), .004); 
    L = [('schiniere>', 'body', d, g, 'shin_l', 1500, 1.4, 1)]; o = both(L); return o


M['skeleton'] = ([guardia_testa, torso_ossa, arti_ossa, guardia_abiti, guardia_gambe], {})


# ================================================================ ARCIERE: ucciso da una freccia, mira ancora con l'altro occhio
def arciere_testa(R):
    B = R['B']; o = testa_ossa(B, .010); K = B.K; o[2] = both([('occhio>', 'body', sphere(q := B.loc(g := G(B.W(.005, -.10, -.03), B.W(.06, -.03, .035), .0026)), (.0315, -.066, .0015), .0105) * K, g, 'head', 160, .8)])[0]
    g = G(B.W(-.165, -.165, -.250), B.W(.165, .300, .270), .0042); q = B.loc(g); o.append(sdf('cappuccio', 'body', cappuccio(q, **CAP['archer']) * K, g, (['head', 'neck'], .03), 3400, 1.4))
    T = [Bn['capeT_0'][1]] + [Bn[b][2] for b in C['capeT']]; T = [B.W(0, .235, .150)] + T[1:]; o.append(pezzi('coda', 'body', [tubo(T, [.024, .021, .016, .012], 7, 13, piatto=.75), tubo([a_(*T[-1]) + (0, 0, .012), a_(*T[-1]) + (0, .006, -.020), a_(*T[-1]) + (0, .010, -.095)], [.010, .023, .003], 7, 5, k=1)], chain(C['capeT'], 'head', .3), 1.0))
    o.append(pezzi('freccia', 'body', freccia(B.W(-.0325, -.045, .003), (-.30, -.88, .42), .30, .0070, .10, .032), 'head', 1.2)); return o


def arciere_abiti(R):
    B = R['B']; Z = B.Z; H = B.H; o = []; W_ = ['chest', 'neck', 'clav_l', 'clav_r', 'uarm_l', 'uarm_r']
    b = lambda x, y, z: smin(H.body(cp(gq, x=x, y=y, z=z), False), ell(cp(gq, x=np.abs(x), y=y, z=z), B.S + (.01, 0, .012), (.070, .070, .062)), .03); gq = G((0, 0, 0), (.1, .1, .1), .05)
    def omero(u): a = np.radians(-180 + 360 * u); return punte(u, 9, 3, .72, 1.05) * (.86 + .24 * np.abs(np.cos(a)))   # mantellina a denti, piu' lunga davanti e dietro
    o.append(gonna('mantellina', Z(1.600), Z(1.255), (.098, .104), (.292, .222), (W_, .05), 9, .026, omero, nu=73, nv=17, sd=3, c=(0, -.006), uvk=1.25, fit=fuori(b, .010, 10, .02), pf=([0, .10, .20, .32, .48, 1.0, 1.1], [0, .16, .46, .74, .88, 1.0, 1.02])))
    c = a_(0, -.150, Z(1.500)); g = G(c - .05, c + .05, .0026); q = g.xf(c, rot(-24)); e = np.hypot(q.x, q.z); o.append(sdf('spilla', 'body', smax(np.minimum(np.abs(e - .0265) - .0070, e - .0230 + .004), np.abs(q.y) - .0085 + .005 * (e < .021), .002), g, 'chest', 420, 1.8))
    w = (['pelvis', 'thigh_l', 'thigh_r'], .07); o.append(gonna('gonnella', Z(1.005), .60, (.135, .108), (.235, .215), w, 7, .046, lambda u: punte(u, 7, 9, .62, 1.06), nu=65, nv=14, sd=9, uvk=1.0))
    g = G((-.19, -.17, Z(.94)), (.19, .16, Z(1.09)), .0038); bb = cone(g, (0, .004, Z(.90)), (0, .012, Z(1.12)), .146, .118, ((0, 1, 0), .80)); z = g.z - Z(1.005) + .06 * g.x; o.append(sdf('cintura', 'body', np.minimum(smax(shell(bb, -.004, .012), np.abs(z) - .024, .004), smax(shell(bb, -.004, .019), np.abs(np.abs(z) - .020) - .0045, .003)), g, 'pelvis', 1000, 1.1))
    o.append(sdf('fianchi', 'body', smax(smax(bb + .003, g.z - Z(1.045), .015), Z(.96) - g.z, .004), g, ['pelvis', 'spine'], 300, .8))
    # faretra di costole sulla schiena, con le frecce che sporgono dalla spalla destra
    a, e = a_(.085, .175, Z(1.00)), a_(-.120, .235, Z(1.475)); ax = nz(e - a); g = G((-.23, .08, Z(.93)), (.18, .33, Z(1.56)), .0040); t = np.clip(((g.x - a[0]) * ax[0] + (g.y - a[1]) * ax[1] + (g.z - a[2]) * ax[2]) / np.linalg.norm(e - a), -.2, 1.2); d = cone(g, a, e, .046, .060); d = smax(np.maximum(d, -(d + .010)), (t - 1) * .5, .004); rg = np.abs((t * 5 + .5) % 1 - .5) / 5 * np.linalg.norm(e - a)
    d = np.minimum(d, smax(np.sqrt((cone(g, a, e, .046, .060) - .003) ** 2 + rg ** 2) - .0095, (t - 1.02) * .5, .003)); o.append(sdf('faretra', 'body', d, g, 'chest', 2200, 1.2)); L = []
    for i, (dx, dy, l) in enumerate(((.022, .010, .20), (-.024, -.012, .165), (-.004, .026, .23), (.004, -.026, .185), (-.028, .020, .15))): R_ = look(ax); p = e + R_[:, 0] * dx + R_[:, 1] * dy; L += freccia(p - ax * .06, ax + R_[:, 0] * dx * 2.2 + R_[:, 1] * dy * 2.2, l + .06, .0058, .085, .025, i * .7)
    o.append(pezzi('frecce', 'body', L, 'chest', 1.0)); s_ = [a_(-.105, .205, Z(1.44)), a_(-.150, .060, Z(1.545)), a_(-.105, -.095, Z(1.46)), a_(.0, -.142, Z(1.30)), a_(.110, -.105, Z(1.12)), a_(.150, .02, Z(1.05)), a_(.095, .165, Z(1.04))]
    o.append(pezzi('tracolla', 'body', [tubo(s_, [.017, .017], 6, 22, piatto=.36, su=(0, 0, 1))], ['chest', 'spine', 'pelvis'], 1.0)); return o


def arciere_arti(R):   # bracciale dell'arco e stivale a sinistra, fasce a destra
    B = R['B']; k = nz(B.R - B.E); g = G((.24, -.10, Z0 := B.Z(.98)), (.62, .10, B.Z(1.30)), .0036); t, r, an = B.arm(g); d = smax(np.abs(r - np.interp(np.asarray(t), [0, .5, 1], [.052, .046, .040]) - .0035 * (np.abs(np.abs(t - .54) - .34) < .035)) - .0065, np.abs(t - .54) - .37 + .06 * np.cos(an), .005); L = [('bracciale>', 'body', d, g, 'farm_l', 1100, 1.2, 1)]
    g = G((.02, -.26, -.01), (.22, .16, .46), .0042); m = g; f = smin(cone(m, B.A + (0, .030, -.040), B.T + (0, -.010, .012), .050, .036), ell(m, B.T + (0, -.035, .012), (.046, .070, .030)), .02); f = smin(f, cone(m, B.A + (0, .010, -.03), a_(B.G[0], .004, .40), .049, .070), .03); f = smax(f, -(g.z - .002), .006); top = .385 + .030 * np.cos(np.arctan2(g.x - .105, -g.y)); f = smax(f, g.z - top, .004); f = np.minimum(f, smax(np.sqrt((smax(f, -f - .02, .001) * 0 + (cone(m, B.A + (0, .010, -.03), a_(B.G[0], .004, .40), .049, .070) - .004)) ** 2 + (g.z - top + .016) ** 2) - .0165, -9, .001)); f = smax(f, -smax(cone(m, a_(B.A[0], .01, .20), a_(B.G[0], .004, .42), .045, .058), .22 - g.z, .01), .004)
    for z in (.135, .215, .300): f = np.minimum(f, smax(np.abs(cone(m, B.A + (0, .010, -.03), a_(B.G[0], .004, .40), .049, .070) - .003) - .0055, np.abs(g.z - z - .10 * (g.y)) - .0125, .003))
    L.append(('stivale>', 'body', f, g, (['shin_l', 'foot_l'], .02), 1900, 1.1, 1)); o = both(L); P = []; A, G_ = B.A * (-1, 1, 1), B.G * (-1, 1, 1)
    for i in range(4): t = .16 + .17 * i; c = A + (G_ - A) * t; a = np.linspace(0, 2 * np.pi, 13); P.append(tubo(np.stack([c[0] - .010 + .040 * np.cos(a), c[1] + .008 + .036 * np.sin(a), c[2] + .016 * np.sin(a + i * 1.9)], 1), [.013, .013], 5, None, k=i, piatto=1., chiuso=True))
    o.append(pezzi('fasce', 'body', P, 'shin_r', .9)); return o


M['archer'] = ([arciere_testa, torso_ossa, arti_ossa, arciere_abiti, arciere_arti], {})


# ================================================================ TESSITRICE: ragno pallido, maschera di porcellana, addome come un gomitolo
def ragno_zampe(R):
    B = R['B']; L = []
    for i in range(4):
        p = B.zampa(i); lo = np.min(p, 0) - .07; hi = np.max(p, 0) + .07; lo[0] = max(lo[0], .0); g = G(lo, hi, .0058); u = [nz(p[k + 1] - p[k]) for k in range(3)]
        d = path(g, [p[0], p[0] * .72 + p[1] * .28, p[1]], [.040, .058, .034], .02); d = smin(d, path(g, [p[1], p[1] * .78 + p[2] * .22, p[2]], [.030, .047, .024], .015), .004); d = smin(d, path(g, [p[2], p[2] * .82 + p[3] * .18, p[3]], [.021, .035, .0035], .012), .004)
        for q, r_ in ((p[1], .053), (p[2], .042)): d = smin(d, sphere(g, q, r_), .004)
        for q, t, r_ in ((p[1] - u[0] * .060, u[0], .042), (p[1] + u[1] * .064, u[1], .041), (p[2] - u[1] * .054, u[1], .034), (p[2] + u[2] * .052, u[2], .034)): d = np.minimum(d, cyl(g, q, r_ + .007, .008, .005, look(t)))
        for t in (.36, .62): q = p[1] * (1 - t) + p[2] * t; d = smin(d, cone(g, q, q + a_(u[1][0] * .5, u[1][1] * .5, .9) * .075, .013, .002), .008)   # spine
        L.append((f'leg{i}', 'body', smax(d, -g.z - .002, .003), g, ([f'leg{i}_{k}_l' for k in range(3)], .012), 1300, 1.0, 1))
    return both(L)


def ragno_corpo(R):
    B = R['B']; o = []; g = G((-.27, -.36, .36), (.27, .22, .76), .0062); m = g.mirror(); d = smin(ell(g, (0, -.085, .555), (.180, .215, .120)), ell(m, (.075, -.04, .615), (.085, .125, .062)), .04)
    for i in range(4): d = smin(d, sphere(m, B.zampa(i)[0] + (.012, 0, 0), .062), .020)
    d = d - .010 * np.clip(1 - np.abs(np.sin(g.y * 20 + 1.5 * np.abs(g.x) * 6)) / .5, 0, 1) * (g.z > .54); o.append(sdf('corpo', 'body', d, g, 'body', 1500, 1.0))
    c, ax = B.AB, B.AR; g = G(c - ax * 1.22, c + ax * 1.22, .0066); P = np.stack(np.broadcast_arrays(g.x, g.y, g.z), -1); H_, I, S_, E = bande(P, c, ax, 11, 4); o.append(sdf('gomitolo', 'body', ell(g, c, tuple(ax)) - .034 * H_ - .010 * np.sqrt(np.clip(E / .09, 0, 1)), g, 'abd', 4200, 1.0, 1))
    g = G((-.10, .02, .46), (.10, .26, .68), .006); o.append(sdf('vita', 'body', cone(g, (0, .06, .555), (0, .22, .62), .055, .070), g, ['body', 'abd'], 260, .8))
    # ferri da maglia piantati nel gomitolo e filo che pende
    L = []
    for i, (a, d) in enumerate((((.10, .50, .86), (.42, .42, .80)), ((-.07, .40, .90), (-.55, .10, .82)), ((-.02, .62, .86), (-.10, .72, .69)))): a, d = a_(*a), nz(a_(*d)); L += [tubo([a - d * .12, a + d * .25], [.0105, .0095], 6, 3, k=0), tubo([a + d * .245, a + d * .262, a + d * .285, a + d * .305], [.004, .024, .024, .004], 8, 4, k=1)]
    o.append(pezzi('ferri', 'body', L, 'abd', 1.2)); L = [tubo([a_(.05, .70, .60), a_(.07, .80, .50), a_(.03, .84, .36), a_(.06, .82, .22), a_(.03, .86, .12)], [.013, .012, .011, .010, .004], 6, 12), tubo([a_(-.09, .69, .56), a_(-.12, .76, .47), a_(-.10, .79, .35)], [.012, .011, .004], 6, 8)]; o.append(pezzi('filo', 'body', L, 'abd', 1.0)); return o


RS = 1.55
def ragno_testa(R):
    B = R['B']; o = []; W = B.W; lo = np.minimum.reduce([W(x, y, z) for x in (-.15, .15) for y in (-.17, .10) for z in (-.22, .20)]); hi = np.maximum.reduce([W(x, y, z) for x in (-.15, .15) for y in (-.17, .10) for z in (-.22, .20)]); g = G(lo, hi, .0038); q = B.loc(g); s_ = RS; k = cp(q, x=q.x / s_, y=q.y / s_, z=q.z / s_)
    f = maschera(k, .080, .118, mento=.006, labbra=.9, occhi=(.0335, .0060, .0265, .0095, 17)) * s_; o.append(sdf('maschera', 'body', smax(f, q.y - .006, .008), g, 'head', 2600, 1.8)); m = q.mirror(); o.append(sdf('nuca', 'body', smin(ell(q, (0, .036, .020), (.114, .110, .150)), cone(q, (0, .05, -.02), (0, .16, -.08), .090, .070), .03), g, 'head', 500, .7))
    o.append(sdf('occhi', 'body', U(ell(m, (.0520, -.110, .0093), (.0345, .028, .0125), rot(0, 17, 0)), *[sphere(m, (x, y, z), r) for x, y, z, r in ((.026, -.1165, .100, .0112), (.056, -.098, .090, .0092), (.018, -.108, .132, .0082))]), g, 'head', 420, .9))
    K8 = [W(x, y, z) for x in (-.12, .12) for y in (-.16, .04) for z in (-.29, -.11)]; g2 = G(np.min(K8, 0), np.max(K8, 0), .0044); m2 = B.loc(g2).mirror(); o.append(sdf('zanne', 'body', path(m2, [(.048, -.010, -.150), (.075, -.070, -.182), (.026, -.110, -.262)], [.030, .027, .003], .012), g2, 'head', 500, 1.0))
    # capelli d'inchiostro: riga in mezzo, due bande larghe e lunghe, ciuffi dietro
    L = []; ce = a_(0, .02, .01)
    def L_(pts, w, t, prof='cap', kind=0): L.append(dict(P=[W(*p) for p in pts], w=w, t=t, out=('c', W(*ce)), prof=prof, nr=11, kind=kind))
    for sg in (1, -1):
        for i, (x0, y0, x1, y1, z1, x2, y2, z2, w) in enumerate(((.010, -.075, .098, -.100, .070, .150, -.090, -.215, .050), (.010, -.030, .122, -.045, .085, .176, -.040, -.265, .056), (.008, .020, .134, .020, .085, .188, .030, -.250, .058), (.006, .070, .122, .085, .075, .160, .125, -.215, .060), (.004, .110, .066, .130, .055, .090, .185, -.190, .060))): L_([(sg * x0, y0, .184 - .010 * i), (sg * x1 * .72, y1 * .98, z1 * 1.75), (sg * x1 * 1.20, y1, z1 * .30), (sg * x2, y2, z2 * .55), (sg * x2 * .90, y2 - .014, z2)], w, .021, 'cap', i)
    L_([(0, .02, .178), (0, .11, .145), (0, .168, .02), (0, .200, -.12), (0, .21, -.20)], .066, .024); o.append(locks('capelli', L, 'head', 1.0, 3)); T = []
    for sg, a in ((1, .5), (-1, .3)): p = W(sg * .070, .04, .155); d = nz(a_(sg * .80, .45, .62)); T += [tubo([p - d * .03, p + d * .17], [.0076, .0062], 6, 3, k=0), tubo([p + d * .165, p + d * .182, p + d * .202], [.002, .021, .002], 7, 3, k=1)]
    o.append(pezzi('spilloni', 'body', T, 'head', 1.2)); return o


M['spider'] = ([ragno_zampe, ragno_corpo, ragno_testa], {})


# ================================================================ armature e mantelli
def mantello(n, B, y, L, w, k=3, wide=1.55, nf=6, amp=.045, sd=7, lo=.72, hi=1.05, su=.075, uvk=.75, th=.011, nu=49, nv=21, fit=None, np_=6, stringe=.60, q=.13):
    """Mantello appeso alle tre catene cape0..2. attr = (u, metri dall'orlo, v, rovescio)."""
    z0 = B.J['chest'][2] + q * B.KZ; LT = L * k * 1.12; u, s = np.meshgrid(np.linspace(-1, 1, nu), np.linspace(0, 1, nv), indexing='ij'); ln = punte((u[:, :1] + 1) / 2, np_, sd, lo, hi); v = s * (1 + (ln - 1) * s ** 1.4); h, f, q_, _ = falde((u + 1) / 2, np.clip(v, 0, 1), nf, sd); a = np.abs(u)
    x = u * w * wide * (stringe + (1 - stringe) * np.clip(v * 3.2, 0, 1) ** .8) * (1 + .34 * v); yy = y - .015 + .10 * v - (.115 * a ** 2.2) * np.clip(1 - v * 1.3, 0, 1) + amp * h * q_ * (.18 + v); p = np.stack([x, yy, z0 + su - LT * v - .050 * a ** 1.7 * np.clip(1 - v, 0, 1)], -1)
    if fit is not None: p = fit(p)
    e = np.cumsum(np.linalg.norm(np.diff(p, axis=1, prepend=p[:, :1]), axis=-1), 1); e = e[:, -1:] - e; v_, q2, at, uu = slab(p, th, np.stack([u.ravel(), e.ravel(), v.ravel()], 1), a_(0, 1, .1))
    def W(p):
        z = np.clip((z0 - p[:, 2]) / L, 0, k - .01); R = {'chest': np.clip(1 - z * 2.6, 0, 1) + 1e-4}
        for i, x in enumerate((-w, 0, w)):
            h = np.clip(1 - np.abs(np.clip(p[:, 0], -w * 1.3, w * 1.3) - x * 1.2) / (w * 1.25), 0, 1) + 1e-4
            for j in range(k): R[f'cape{i}_{j}'] = h * np.clip(1 - np.abs(z - j - .5), 0, 1) * np.clip(z * 2.6, 0, 1)
        return R
    return part(n, 'body', v_, q2, W, at, uvk, uvc=uu, ow=.45 + .55 * np.clip(at[:, 1] / .06, 0, 1))


def lungo(g, a, b):
    """Coordinate lungo un segmento: (t 0..1, distanza dall'asse)."""
    a, b = a_(*a), a_(*b); d = b - a; L = np.linalg.norm(d); d = d / L; t = (g.x - a[0]) * d[0] + (g.y - a[1]) * d[1] + (g.z - a[2]) * d[2]; return t / L, np.sqrt(np.maximum((g.x - a[0]) ** 2 + (g.y - a[1]) ** 2 + (g.z - a[2]) ** 2 - t * t, 0))


def ferro_braccio(B, k=1.0, vox=.0048, tr=(1900, 1100), man=1.58):
    """Lato sinistro: canna del braccio, cubitiera a ventaglio, avambraccio svasato, guanto."""
    S, E, R_, AX = B.S, B.E, B.R, B.AX; KZ = B.KZ; lo = np.minimum(S, R_) - .15 * k; hi = np.maximum(S, R_) + .15 * k; g = G(lo, hi, vox); t, r = lungo(g, S, E); d = smax(np.abs(r - .060 * k + .004 * np.cos(t * 9)) - .012, np.abs(t - .50) - .36, .005); d = np.minimum(d, smax(np.abs(r - .064 * k) - .013, np.abs(np.abs(t - .52) - .30) - .035, .004)); d = np.minimum(d, cone(g, S + AX * .012, E, .052 * k, .046 * k))
    u, q = lungo(g, E, R_); rr = np.interp(np.asarray(u), [0, .25, .75, 1.0], [.056, .062, .050, .066]) * k; d = np.minimum(d, smax(np.abs(q - rr) - .012, np.abs(u - .56) - .42, .005)); d = np.minimum(d, smax(np.abs(q - rr - .006) - .012, np.minimum(np.abs(u - .955), np.abs(u - .20)) - .030, .004)); d = np.minimum(d, smax(q - .040 * k, np.abs(u - .4) - .7, .01))
    c = ell(g, E + (0, .006, 0), (.070 * k, .076 * k, .070 * k)); d = smin(d, c, .006); f = B.OUT; d = np.minimum(d, cone(g, E + f * .050 * k + (0, .012, 0), E + f * .118 * k + (0, .040, .022), .036 * k, .004)); d = np.minimum(d, smax(np.abs(c - .003) - .0065, np.abs((g.x - E[0]) * f[0] + (g.z - E[2]) * f[2] - .030 * k) - .009, .003))
    gm = G(R_ + (-.07 * KZ, -.105 * KZ, -.20 * KZ), R_ + (.175 * KZ, .105 * KZ, .06 * KZ), .0036 * KZ); m_ = cp(gm, x=R_[0] + (gm.x - R_[0]) / man, y=R_[1] + (gm.y - R_[1]) / man, z=R_[2] + (gm.z - R_[2]) / man); h = B.H.hand(m_) * man; ax = nz(B.N - R_); h = np.minimum(h, smax(ell(gm, R_ + ax * .052 * KZ * man * .8 + f * .022 * KZ, (.026 * KZ, .052 * KZ, .044 * KZ), look(f)), -((gm.x - R_[0]) * f[0] + (gm.z - R_[2]) * f[2]) + .004, .004))
    return [('armbraccio', 'body', d, g, (['uarm_l', 'farm_l'], .012), tr[0], 1.15, 1), ('guanto', 'body', h, gm, 'hand_l', tr[1], 1.3, 1)]


def ferro_gamba(B, k=1.0, vox=.0052, tr=2600, punta=1.):
    """Lato sinistro: cosciale, ginocchiera con ala, schiniere a spigolo, scarpa a lame."""
    Q, K_, A, T = B.Q, B.G, B.A, B.T; g = G((-.02 if k > 1.2 else .0, -.30 * k, -.01), (K_[0] + .16 * k, .19 * k, Q[2] + .02), vox); t, r = lungo(g, Q, K_); d = smax(np.abs(r - np.interp(np.asarray(t), [0, 1], [.092, .070]) * k) - .012, np.abs(t - .58) - .36, .006); d = np.minimum(d, smax(np.abs(r - .079 * k) - .012, np.abs(t - .90) - .035, .004)); d = np.minimum(d, smax(r - .062 * k, np.abs(t - .5) - .52, .01))
    u, q = lungo(g, K_, A); x = g.x - (K_[0] + (A[0] - K_[0]) * u); y = g.y - (K_[1] + (A[1] - K_[1]) * u); pr = .010 * np.clip(1 - np.abs(x) / .020, 0, 1) * (y < 0); rr = np.interp(np.asarray(u), [0, .3, .8, 1.02], [.064, .070, .050, .064]) * k + pr; d = np.minimum(d, smax(np.abs(q - rr) - .012, np.abs(u - .55) - .47, .005)); d = np.minimum(d, smax(np.abs(q - rr - .005) - .012, np.minimum(np.abs(u - 1.0), np.abs(u - .10)) - .030, .004)); d = np.minimum(d, smax(q - .044 * k, np.abs(u - .5) - .55, .01))
    c = ell(g, K_ + (0, -.018 * k, .004), (.072 * k, .076 * k, .076 * k)); d = smin(d, c, .005); d = np.minimum(d, cone(g, K_ + (0, -.070 * k, .012), K_ + (0, -.112 * k, .050 * k), .026 * k, .004)) if punta else d; d = np.minimum(d, smax(ell(g, K_ + (.055 * k, .012, 0), (.030 * k, .085 * k, .070 * k)), np.abs(g.z - K_[2]) - .012, .006))
    f = smin(cone(g, A + (0, .030, -.030), T + (0, -.030, .018), .062 * k, .040 * k), ell(g, T + (0, -.045 * k, .012), (.054 * k, .085 * k, .034 * k)), .03); st_ = ((g.y - T[1] + .10) / .038) % 1; f = f - .006 * (st_ ** 1.5) * (g.y < A[1] - .01) * np.clip(1 - np.abs(g.y - T[1]) / .22, 0, 1); d = np.minimum(d, smax(f, -(g.z - .002), .006)); return [('armgamba', 'body', d, g, (['thigh_l', 'shin_l', 'foot_l'], .014), tr, 1.05, 1)]


def manica(m, B, a0=.012, R=.088):
    """Campo negativo nella zona del braccio oltre a0 dalla spalla: da sottrarre a corazze e vesti."""
    t, r = lungo(m, B.S, B.E); return np.maximum(r - R - .25 * np.clip(t, 0, 1) * .285, a0 - t * np.linalg.norm(B.E - B.S))


def lamelle(n, z, r, h=.085, sv=.030, k=3, arc=(-178, 178), w=None, c=(0, 0), th=.013, nu=41, uvk=1.0, passo=None, grp='body', onda=0.):
    """Falde di piastre sovrapposte attorno ai fianchi. attr = (u, metri dal bordo, piastra, rovescio)."""
    L = []; x = 0
    for i in range(k):
        g_ = gonna('x', z - (passo or h * .72) * i, z - (passo or h * .72) * i - h, (r[0] + .011 * i, r[1] + .011 * i), (r[0] + .011 * i + sv, r[1] + .011 * i + sv), {'pelvis': None} if False else 'pelvis', 1, 0., (lambda u: 1 + onda * np.cos(u * 2 * np.pi * 2)) if onda else None, arc, nu, 4, th=th, c=c, pw=1.3); a = g_['attr'].copy(); a[:, 2] = i; u = g_['uvc'].copy(); u = u - u.reshape(-1, 2).min(0) + (x, 0); x = u[..., 0].max() + .006; L.append((g_['v'], g_['f'], a, u))
    v, q, a, u = merge(L); return part(n, grp, v, q, w or ['pelvis'], a, uvk, uvc=u)


# ================================================================ DISCEPOLO: maschera senza bocca, fune dei voti, sigilli di carta
def disc_testa(R):
    B = R['B']; K = B.K; o = []; g = G(B.W(-.095, -.135, -.150), B.W(.095, .020, .125), .0030); q = B.loc(g); f = maschera(q, .080, .120, mento=.010, labbra=0, occhi=(.0340, .0060, .0245, .0125, 14)); f = smax(f, q.y - .004, .006); f = smax(f, -(f + .016), .003)
    zz = q.z + .030 + .55 * (q.x + .02) + .010 * np.abs(((q.x * 34) % 1) - .5) * 2; f = smax(f, -smax(np.maximum(zz, q.x - .004 - .012 * np.abs(((q.z * 30) % 1) - .5)), -9 * np.ones(1), .001), .0015); o.append(sdf('maschera', 'body', f * K, g, 'head', 2600, 1.9))   # l'angolo rotto lascia vedere il vuoto
    g = G(B.W(-.10, -.10, -.150), B.W(.10, .13, .13), .0044); q = B.loc(g); o.append(sdf('vuoto', 'body', smin(ell(q, (0, .012, .006), (.074, .088, .112)), cone(q, (0, .01, -.08), (0, .02, -.14), .050, .046), .03) * K, g, ['head', 'neck'], 500, 1.0)); g = G(B.W(.0, -.12, -.03), B.W(.075, -.03, .045), .0026); q = B.loc(g); o.append(sdf('occhio', 'body', ell(q, (.0345, -.0770, .0065), (.0190, .012, .0085), rot(0, 14, 0)) * K, g, 'head', 200, 1.0))
    g = G(B.W(-.165, -.165, -.250), B.W(.165, .250, .220), .0042); q = B.loc(g); o.append(sdf('cappuccio', 'body', cappuccio(q, **CAP['corrupted']) * K, g, (['head', 'neck'], .03), 3200, 1.3))
    # sigillo di carta sulla fronte, scende sull'occhio cieco
    u, s = np.meshgrid(np.linspace(-1, 1, 5), np.linspace(0, 1, 11), indexing='ij'); x = -.0350 + u * .0190 + .004 * s; z = .066 - .150 * s; y = -.0900 - .016 * np.sin(s * 2.6) - .012 * s + .006 * u * u; P = np.stack([x, y, z], -1); P = B.HC + P * K; v, f_, at, uu = slab(P, .0050, np.stack([u.ravel(), (1 - s.ravel()) * .15 * K, s.ravel()], 1), a_(0, -1, 0)); o.append(part('sigillo', 'body', v, f_, 'head', at, 1.7, uvc=uu)); return o


def disc_corpo(R):
    B = R['B']; Z = B.Z; H = B.H; o = []; S = B.S; AX = B.AX; g = G((-.25, -.22, Z(.93)), (.25, .20, Z(1.60)), .0044); m = g.mirror(); b = H.body(g, False); al = (m.x - S[0]) * AX[0] + (g.y - S[1]) * AX[1] + (g.z - S[2]) * AX[2]; v_ = g.z - Z(1.185) - 1.75 * np.abs(g.x + .012) + .3 * (g.y > -.02); fr = g.y < 0
    mn = manica(m, B, .016); top = smax(b - .012, -mn, .006); fold = ((g.z - Z(1.0)) * 10 - 9 * g.x * (g.x > 0) + 7 * g.x * (g.x < 0)) % 1; top = top - .005 * np.where(fold < .72, fold / .72, (1 - fold) / .28) * (v_ < -.03); lap = smax(b - .021, np.abs(v_ * .50 + .0165) - .0165, .004); d = np.where(fr, np.minimum(smax(top, v_ * .5, .004), smax(lap, -mn, .004)), top); o.append(sdf('veste', 'body', smax(smax(d, g.z - Z(1.555), .006), Z(.955) - g.z, .004), g, ['pelvis', 'spine', 'chest', 'clav_l', 'clav_r'], 3000, 1.1))
    o.append(sdf('petto', 'body', smax(b - .002, np.maximum(Z(1.12) - g.z, np.abs(g.x) - .15), .01), g, ['spine', 'chest', 'neck'], 900, 1.0))
    z = g.z - Z(1.045) - .06 * g.x; w = np.abs(((z * 26 + .5 * np.sin(np.arctan2(g.x, -g.y) * 2 + 1)) % 1) - .5); o.append(sdf('fascia', 'body', smax(shell(b, .004, .032 + .007 * np.clip(1 - w / .18, 0, 1)), np.abs(z) - .064, .010), g, ['pelvis', 'spine'], 1500, 1.1))
    # nodo dietro e code arancioni
    g = G((-.17, .06, Z(.93)), (.17, .27, Z(1.16)), .0042); m = g.mirror(); c = a_(0, .165, Z(1.045)); lp = ell(m, c + (.066, .012, .012), (.078, .026, .042), rot(0, -18, -12)); lp = smax(lp, -ell(m, c + (.074, .012, .013), (.046, .040, .020), rot(0, -18, -12)), .006); o.append(sdf('nodo', 'body', smin(lp, ell(g, c + (0, .012, 0), (.030, .032, .036)), .010), g, 'pelvis', 1100, 1.2))
    o.append(strip('codaL', 'body', C['capeSL'], 'pelvis', .032, .062, (.86, 1.05, .74, .98), 9, 13, .007, (0, .012, 0), .012, 2.5, uvk=1.1)); o.append(strip('codaR', 'body', C['capeSR'], 'pelvis', .032, .066, (.98, .70, 1.06, .80), 9, 13, .007, (0, .012, 0), .012, 2.5, ph=1.3, uvk=1.1))
    # fune dei voti con sigilli
    g = G((-.27, -.27, Z(1.38)), (.27, .27, Z(1.64)), .0048); RT = rot(-13); o.append(sdf('fune', 'body', fune(g, (0, .006, Z(1.524)), .202, .036, 12, 1.03, RT, lambda a: -.034 * np.abs(np.sin(a)) ** 1.6), g, (['chest', 'clav_l', 'clav_r', 'neck'], .05), 3200, 1.1, 1)); L = []
    for i, (a, l, w_) in enumerate(((-.46, .22, .029), (.24, .29, .031), (.92, .18, .027))):
        c = a_(np.sin(a) * .214, -np.cos(a) * .216 - .012, Z(1.462) - .030 * np.abs(np.sin(a))); t = a_(np.cos(a), np.sin(a), 0); n = a_(np.sin(a), -np.cos(a), 0); u, s = np.meshgrid(np.linspace(-1, 1, 4), np.linspace(0, 1, 7), indexing='ij'); P = c + t * (u * w_)[..., None] + n * (.004 + .020 * np.sin(s * 2.2) + .004 * u * np.sin(s * 5 + i))[..., None] + a_(0, 0, -1) * (s * l * (1 + .10 * u * (-1) ** i * s))[..., None]; v, f, at, uu = slab(P, .0050, np.stack([u.ravel(), (1 - s.ravel()) * l, s.ravel()], 1), n); at[:, 3] += 2 * i; L.append((v, f, at, uu))
    o.append(pezzi('carte', 'body', L, ['chest', 'spine'], 1.5)); return o


def disc_stoffe(R):
    B = R['B']; Z = B.Z; H = B.H; o = []; gq = G((0, 0, 0), (.1, .1, .1), .05); b = lambda x, y, z: smin(H.body(cp(gq, x=x, y=y, z=z), False), ell(cp(gq, x=np.abs(x), y=y, z=z), B.S + (.004, 0, .004), (.058, .062, .052)), .05)
    o.append(gonna('bavero', Z(1.590), Z(1.290), (.092, .098), (.268, .225), (['chest', 'neck', 'clav_l', 'clav_r', 'uarm_l', 'uarm_r'], .05), 8, .028, lambda u: punte(u, 7, 6, .46, 1.10) * (.80 + .28 * np.cos(np.radians(-180 + 360 * u)) ** 2), nu=65, nv=15, sd=6, c=(0, 0), uvk=1.1, fit=fuori(b, .010, 10, .02), pf=([0, .12, .24, .40, 1.0, 1.1], [0, .22, .58, .86, 1.0, 1.02])))
    o.append(strip('striscia0', 'body', C['capeTA'], 'chest', .050, .085, (.80, 1.04, .66, .98, .72), 11, 18, .008, (0, .004, 0), .020, 2.5, uvk=1.0)); o.append(strip('striscia1', 'body', C['capeTB'], 'chest', .046, .080, (1.05, .72, .96, .62, .88), 11, 18, .008, (0, .004, 0), .020, 2.5, ph=1.1, uvk=1.0))
    # brache ampie raccolte sotto il ginocchio, fasce, tabi
    g = G((-.24, -.20, .22), (.24, .20, Z(1.02)), .0056); m = g.mirror(); Q, K_, A = B.Q, B.G, B.A; e = a_(A[0] - .002, A[1] - .006, .300); d = path(m, [Q + (.004, .002, .03), Q * .45 + K_ * .55 + (.014, 0, 0), K_ + (.010, -.006, -.05), e], [.100, .108, .100, .066], .05); d = smin(d, ell(g, (0, .004, Z(.965)), (.150, .118, .085)), .04); a = np.arctan2(m.x - np.interp(np.asarray(g.z).ravel(), [.3, K_[2], Q[2]], [e[0], K_[0], Q[0]]).reshape(np.shape(g.z)), -(g.y - .0)); f = (a / np.pi * 4 + .10 * np.sin(g.z * 24) + 1.2 * (g.z - .3)) % 1; h = np.where(f < .7, f / .7, (1 - f) / .3); d = d - .020 * (h * h * (3 - 2 * h) - .5) * np.clip((Z(.95) - g.z) / .20, 0, 1) * np.clip((g.z - .27) / .08, .3, 1)
    o.append(sdf('brache', 'body', smax(d, .285 - g.z + .008 * np.cos(a * 7), .006), g, (['pelvis', 'thigh_l', 'thigh_r', 'shin_l', 'shin_r'], .04), 4200, 1.0)); g = G((.03, -.23, -.01), (.20, .12, .36), .0040); b_ = H.body(g, False); w = np.abs(((g.z * 24 + .35 * np.sin(np.arctan2(g.x - A[0], -g.y) + 1)) % 1) - .5); f = smin(b_, H.foot(g, 1.18), .02) - .007 - .005 * np.clip(1 - w / .16, 0, 1) * (g.z > .10); f = np.minimum(f, smax(H.foot(g, 1.18) - .014, g.z - .022, .003)); o += both([('gambale', 'body', smax(smax(f, g.z - .335, .004), -(g.z - .002), .004), g, (['shin_l', 'foot_l'], .02), 1700, 1.1)]); return o


def disc_braccia(R):
    B = R['B']; H = B.H; S, AX = B.S, B.AX; g = G((.15, -.13, B.Z(.98)), (.60, .11, B.Z(1.57)), .0042); al = (g.x - S[0]) * AX[0] + (g.y - S[1]) * AX[1] + (g.z - S[2]) * AX[2]; d = smax(H.body(g, False) - .003, -(al + .045), .01); t, r, an = B.arm(g); w = np.abs(((t * 5.5 + .25 * np.sin(an)) % 1) - .5); f = smax(np.maximum(r - .0425 - .006 * np.clip(1 - w / .16, 0, 1) + .006 * t, 0 * t - 1), np.abs(t - .78) - .20, .006)
    gm = G(B.R + (-.055, -.090, -.175), B.R + (.150, .090, .055), .0030); k = 1.24; q = cp(gm, x=B.R[0] + (gm.x - B.R[0]) / k, y=B.R[1] + (gm.y - B.R[1]) / k, z=B.R[2] + (gm.z - B.R[2]) / k); return both([('braccio', 'body', d, g, ['clav_l', 'uarm_l', 'farm_l'], 1700, 1.15, 1), ('polso', 'body', f, g, 'farm_l', 700, 1.0, 1), ('mano', 'body', H.hand(q) * k, gm, 'hand_l', 1300, 1.3, 1)])


M['corrupted'] = ([disc_testa, disc_corpo, disc_stoffe, disc_braccia], {})


# ================================================================ SEGUGIO DEGLI ABISSI: cane-pesce, denti ad ago, esca luminosa
def seg_corpo(R):
    B = R['B']; g = G((-.27, -.72, -.02), (.27, .66, 1.20), .0082); m = g.mirror(); LG = B.LG; d = smin(ell(g, (0, -.27, .85), (.182, .27, .235)), ell(g, (0, .09, .850), (.112, .27, .130)), .10); d = smin(d, ell(g, (0, .40, .81), (.142, .175, .160)), .08); d = smin(d, cone(g, (0, -.40, .95), (0, -.68, 1.045), .150, .140), .06)
    rb = np.clip(np.abs(((g.y * 11 + (g.z - .84) * 3.2) % 1) - .5) * 2, 0, 1); d = d + .011 * np.clip(1 - rb / .42, 0, 1) * np.clip(1 - np.abs(g.y + .06) / .24, 0, 1) * np.clip(1 - np.abs(g.z - .82) / .17, 0, 1) * (np.abs(g.x) > .05)
    lf = path(m, LG['f'], [.105, .064, .046, .040], .03); lb = path(m, LG['b'], [.135, .070, .042, .040], .03); d = smin(d, lf, .035); d = smin(d, lb, .035)
    for y, x in ((-.455, .170), (.375, .160)):
        d = smin(d, ell(m, (x, y, .038), (.062, .085, .040)), .02)
        for i in (-1, 0, 1): d = smin(d, cone(m, (x + .030 * i, y - .040, .032), (x + .050 * i, y - .105, .022), .023, .018), .008)
    d = smin(d, path(g, [(0, .50, .83), (0, .60, .80), (0, .66, .77)], [.075, .060, .050], .02), .04); al = [b for b in B.B if b not in ('root', 'jaw', 'head', 'tail1')]; o = [sdf('corpo', 'body', smax(d, -g.z, .004), g, al, 7000, .8)]
    L = []
    for sg in (1, -1):
        for y, x in ((-.455, .170), (.375, .160)):
            for i in (-1, 0, 1): p = a_(sg * (x + .050 * i), y - .105, .026); L.append(tubo([p + (0, .012, .004), p + (sg * .006 * i, -.030, .004), p + (sg * .012 * i, -.062, -.022)], [.0125, .0100, .0012], 6, 4))
    o.append(pezzi('artigli', 'body', L, ['f2_l', 'f2_r', 'b2_l', 'b2_r'], 1.0)); return o


def _pinna(n, base, dirs, H_, w, nr=6, den=.72, th=.0075, uvk=.9, sp=2, rg=.0115, sb=.35):
    """Pinna: raggi d'osso e membrana smerlata. base/dirs per raggio, H_ altezze. attr = (raggio, altezza 0..1, 0 membrana / 1 raggio, rovescio)."""
    base, dirs = np.array(base, float), nz(np.array(dirs, float)); m = len(base); u = np.linspace(0, m - 1, (m - 1) * 2 * sp + 1); b = np.stack([np.interp(u, range(m), base[:, c]) for c in range(3)], 1); d = nz(np.stack([np.interp(u, range(m), dirs[:, c]) for c in range(3)], 1)); f = np.abs((u + .5) % 1 - .5) * 2; h = np.interp(u, range(m), H_) * (1 - (1 - den) * np.sin(f * np.pi / 2) ** .8); s = np.linspace(0, 1, nr); cu = np.stack([0 * s, s ** 1.6 * sb, -s ** 2 * sb * .4], 1); P = b[:, None] + d[:, None] * (s[None] * h[:, None])[..., None] + cu[None] * h[:, None, None]
    U_, S_ = np.meshgrid(u, s, indexing='ij'); v, q, a, uu = slab(P, th, np.stack([U_.ravel(), S_.ravel(), 0 * U_.ravel()], 1)); L = [(v, q, a, uu)]
    for i in range(m): h_ = H_[i] * 1.12; t = np.linspace(0, 1.0, 5); c = np.stack([0 * t, t ** 1.6 * sb, -t ** 2 * sb * .4], 1); L.append(tubo(base[i] - dirs[i] * .03 + (t * (h_ + .03))[:, None] * dirs[i] + c * h_, [rg, rg * .85, rg * .6, rg * .15], 6, None, k=1))
    return pezzi(n, 'body', L, w, uvk)


def seg_pinne(R):
    B = R['B']; o = []; y = np.linspace(-.60, .47, 9); z = np.interp(y, [-.66, -.42, -.25, .05, .40, .50], [1.13, 1.075, 1.055, .955, .945, .885]); H_ = [.12, .24, .33, .36, .33, .28, .22, .16, .10]; o.append(_pinna('cresta', [(0, a, b) for a, b in zip(y, z)], [(0, .30 + .05 * i, 1) for i in range(9)], H_, ['neck', 'chest', 'spine', 'hips']))
    # coda d'anguilla con pinna verticale
    g = G((-.06, .58, .50), (.06, 1.02, .90), .0056); o.append(sdf('coda', 'body', path(g, [(0, .60, .795), (0, .72, .715), (0, .86, .640), (0, .98, .585)], [.058, .046, .030, .012], .03, ((1, 0, 0), .8)), g, ['tail0', 'tail1'], 500, .9)); y = np.linspace(.66, .97, 5); z = np.interp(y, [.60, .72, .86, .98], [.795, .715, .640, .585]); o.append(_pinna('pinnacoda', [(0, a, b) for a, b in zip(y, z)], [(0, .75, .85), (0, .85, .75), (0, 1, .5), (0, 1, .2), (0, 1, -.15)], [.12, .16, .19, .21, .20], ['tail0', 'tail1'], sb=.1)); o.append(_pinna('pinnacoda2', [(0, a, b - .01) for a, b in zip(y[1:], z[1:])], [(0, .5, -.9), (0, .65, -.8), (0, .85, -.6), (0, 1, -.35)], [.08, .12, .16, .17], ['tail0', 'tail1'], sb=.1))
    for n, ps, dr, hh, w in (('pinnaf', [(.185, -.262, .62), (.190, -.235, .54), (.188, -.255, .45)], [(.35, .9, .45), (.40, 1, .05), (.35, .9, -.35)], [.11, .16, .12], ['f0_l', 'f1_l']), ('pinnab', [(.175, .345, .46), (.172, .425, .37), (.170, .500, .29)], [(.30, .8, .75), (.35, 1, .35), (.30, 1, -.05)], [.09, .13, .10], ['b1_l', 'b2_l'])): p = _pinna(n + '_l', ps, dr, hh, w, 4, sb=.05, rg=.009, uvk=1.0); o += [p, specchia(p)]
    return o


def seg_testa(R):
    B = R['B']; o = []; SC = B.SC; ZT = B.zt; gT = lambda lo, hi, v: G(ZT(a_(*lo)), ZT(a_(*hi)), v * SC); lz = lambda g: cp(g, **dict(zip('xyz', B.lt(g)))); S_ = lambda n, d, g, w, t, u: sdf(n, 'body', d * SC, g, w, t, u); gg = gT((-.20, -1.06, .84), (.20, -.54, 1.26), .0060); g = lz(gg); m = g.mirror(); d = smin(ell(g, (0, -.745, 1.065), (.140, .160, .128)), ell(g, (0, -.880, 1.020), (.112, .140, .080)), .06); d = smin(d, cone(m, (.022, -.985, 1.045), (.112, -.800, 1.140), .022, .030), .022); d = smin(d, cone(m, (.080, -.93, .975), (.135, -.74, .985), .024, .036), .02)
    d = smax(d, -ell(m, (.098, -.862, 1.078), (.040, .044, .036)), .008); d = smax(d, -ell(m, (.022, -1.018, 1.030), (.012, .022, .018)), .004); d = smax(d, -smax(ell(g, (0, -.86, .945), (.090, .16, .052)), g.y + .72, .01), .008); o.append(S_('cranio', d, gg, (['head', 'neck'], .02), 3800, 1.3))
    o.append(S_('occhi', sphere(m, (.100, -.862, 1.076), .0200), gg, 'head', 260, 1.0)); gj = gT((-.18, -1.09, .80), (.18, -.62, 1.02), .0058); g2 = lz(gj); m = g2.mirror(); j = path(m, [(.118, -.690, .955), (.118, -.830, .890), (.070, -.985, .880), (0, -1.030, .885)], [.036, .038, .036, .038], .02); j = smin(j, ell(g2, (0, -.860, .868), (.105, .150, .030)), .03); o.append(S_('mascella', j, gj, 'jaw', 2100, 1.2)); L, L2 = [], []
    for sg in (1, -1):   # denti ad ago, piu' lunghi davanti
        for i in range(7):
            a = np.radians(8 + 14.5 * i); p = a_(sg * np.sin(a) * .104, -.880 - np.cos(a) * .132, .985 + .004 * i); l = (.105, .085, .110, .080, .090, .060, .045)[i]; L.append(tubo([ZT(p), ZT(p + (sg * .010, -.014, -l * .5)), ZT(p + (sg * .008, -.010, -l))], [.0165, .0122, .0010], 6, 4))
            a = np.radians(15 + 14.5 * i); p = a_(sg * np.sin(a) * .108, -.880 - np.cos(a) * .142, .893); l = (.115, .090, .100, .085, .070, .055, .040)[i]; L2.append(tubo([ZT(p), ZT(p + (sg * .006, -.012, l * .5)), ZT(p + (sg * .010, -.006, l))], [.0172, .0126, .0010], 6, 4))
    o.append(pezzi('denti', 'body', L, 'head', 1.0)); o.append(pezzi('denti2', 'body', L2, 'jaw', 1.0)); o.append(pezzi('antenna', 'body', [tubo([ZT(a_(*p)) for p in ((0, -.80, 1.175), (0, -.80, 1.30), (0, -.90, 1.405), (0, -1.06, 1.410), (0, -1.150, 1.335))], [.026, .019, .014, .011, .009], 8, 13)], 'head', 1.0))
    gg = gT((-.06, -1.24, 1.19), (.06, -1.08, 1.375), .0040); g = lz(gg); o.append(S_('esca', smin(ell(g, (0, -1.160, 1.285), (.042, .042, .052)), sphere(g, (0, -1.153, 1.336), .015), .012), gg, 'head', 520, 1.0)); o.append(pezzi('filamenti', 'body', [tubo([ZT(a_(*q)) for q in ((x, -1.160 + y, 1.248), (x * 1.9, -1.165 + y * 1.6, 1.208), (x * 1.4, -1.150 + y * 2.0, 1.150))], [.0085, .0070, .0010], 5, 5) for x, y in ((.018, .008), (-.016, .012), (.002, -.018))], 'head', 1.0))
    # collare di ferro con la catena spezzata
    a = nz(a_(0, -.26, .095)); RT = look(a); g = G((-.22, -.62, .76), (.22, -.38, 1.18), .0060); q = g.xf((0, -.500, .985), RT); rr = np.hypot(q.x, q.y * .97); c = smax(np.abs(rr - .163) - .013, np.abs(q.z) - .032, .005); c = np.minimum(c, smax(np.abs(rr - .168) - .013, np.abs(np.abs(q.z) - .026) - .008, .003)); th = np.arctan2(q.x, q.y); c = np.minimum(c, np.sqrt((rr - .172) ** 2 + q.z ** 2 + (((th + .35) % .70 - .35) * .165) ** 2) - .0155); o.append(sdf('collare', 'body', c, g, 'neck', 1500, 1.1)); o.append(pezzi('catena', 'body', catena([(0, -.560, .815), (.012, -.590, .72), (.004, -.575, .60)], .034, .0098, 5), ['chest', 'neck'], 1.0)); return o


M['hound'] = ([seg_corpo, seg_pinne, seg_testa], {})


# ================================================================ CAVALIERE DECADUTO: ferro annegato, conchiglia, corallo sull'elmo
def cav_elmo(R):
    B = R['B']; K = B.K; o = []; g = G(B.W(-.140, -.175, -.165), B.W(.140, .150, .190), .0040); q = B.loc(g); d = elmo(q); m = q.mirror(); ax = np.abs(q.x); fes = np.abs(q.z - .012 - .30 * ax) - .0085; fe = np.maximum(np.maximum(fes, ax - .078), q.y - .02); o.append(sdf('elmo', 'body', smax(smax(d, -(d + .014), .003), -fe, .002) * K, g, 'head', 3000, 1.5)); o.append(sdf('buio', 'body', smax(d + .018, np.maximum(-.13 - q.z, -9), .004) * K, g, 'head', 260, .6))
    o.append(sdf('occhi', 'body', smax(smax(shell(d, -.0125, -.0075), fes - .004, .001), np.maximum(ax - .070, .010 - ax), .001) * K, g, 'head', 300, 1.0)); b = np.minimum(np.abs(q.z - .0125 - .30 * ax) - .0195 + 9 * (ax > .100), np.abs(q.x) - .0120 + 9 * (q.z < .028) * (q.z > -.004)); b = np.minimum(b, np.minimum(np.abs(q.z + .118 + .22 * q.y) - .0135, 9)); o.append(sdf('bordi', 'body', smax(smax(smax(shell(d, -.003, .0075), b, .002), np.where(np.abs(q.z + .118 + .22 * q.y) < .02, -9, q.y - .015), .002), -fe, .002) * K, g, 'head', 1800, 1.4)); L = []
    L += corallo(B.W(-.055, .015, .118), (-.45, .10, .9), .125, .0310, 3, 5); L += corallo(B.W(.045, .050, .118), (.40, .35, .8), .100, .0260, 2, 8); L += corallo(B.W(-.085, .055, .06), (-.85, .45, .35), .080, .0215, 2, 3); o.append(pezzi('corallo', 'body', L, 'head', .9)); return o


def cav_busto(R):
    B = R['B']; Z = B.Z; H = B.H; o = []; S, AX = B.S, B.AX; g = G((-.31, -.26, Z(.98)), (.31, .24, Z(1.60)), .0056); m = g.mirror(); b = H.body(g, False); al = (m.x - S[0]) * AX[0] + (g.y - S[1]) * AX[1] + (g.z - S[2]) * AX[2]; pr = .030 * np.clip(1 - np.abs(g.x) / .10, 0, 1) ** 1.4 * (g.y < 0) * np.clip((g.z - Z(1.02)) / .12, 0, 1); c = smin(b, ell(g, (0, -.006, Z(1.30)), (.205, .150, .200)), .05) - .018 - pr; mn = manica(m, B, .014, .092); cu = smax(smax(c, -mn, .006), np.maximum(g.z - Z(1.520) - .25 * np.abs(g.x), Z(1.075) - g.z), .006); o.append(sdf('corazza', 'body', cu, g, ['chest', 'spine'], 2600, 1.1))
    e = np.minimum(np.abs(g.z - Z(1.505) - .25 * np.abs(g.x)) - .0135, np.abs(g.z - Z(1.090)) - .0150); o.append(sdf('orlocorazza', 'body', smax(smax(shell(c, -.004, .0095), e, .003), -mn, .003), g, ['chest', 'spine'], 1300, 1.0)); n = np.hypot(g.x, g.y - .010) ; k = smax(np.abs(n - .122 + .35 * (g.z - Z(1.50))) - .012, np.abs(g.z - Z(1.545)) - .052, .004); o.append(sdf('collo', 'body', k, g, ['chest', 'neck'], 700, 1.0)); o.append(sdf('maglia', 'body', smax(cone(g, (0, .004, Z(.99)), (0, .008, Z(1.12)), .150, .140, ((0, 1, 0), .82)), g.z - Z(1.11), .004), g, ['pelvis', 'spine'], 400, .9))
    o.append(lamelle('falda', Z(1.045), (.165, .140), .090, .038, 3, w=(['pelvis', 'thigh_l', 'thigh_r'], .12), nu=33)); o.append(gonna('sottana', Z(.945), .52, (.165, .135), (.250, .225), (['pelvis', 'thigh_l', 'thigh_r'], .07), 8, .040, lambda u: punte(u, 8, 4, .62, 1.05), nu=65, nv=12, sd=4, uvk=.9)); g = G((-.21, -.22, Z(1.00)), (.21, .20, Z(1.12)), .0048); e = cone(g, (0, .004, Z(.99)), (0, .008, Z(1.12)), .160, .152, ((0, 1, 0), .84)); o.append(sdf('cintura', 'body', smax(shell(e, -.004, .015), np.abs(g.z - Z(1.050) - .05 * g.x) - .026, .004), g, 'pelvis', 800, 1.0)); c = a_(0, -.156, Z(1.050)); q = g.xf(c, rot(-4)); r = np.hypot(q.x, q.z); o.append(sdf('fibbia', 'body', smax(np.minimum(np.abs(r - .040) - .0100, r - .034), np.abs(q.y) - .013 + .006 * (r < .030), .003), g, 'pelvis', 500, 1.4)); return o


def cav_spalle(R):
    B = R['B']; Z = B.Z; S, AX, OUT = B.S, B.AX, B.OUT; o = []
    # conchiglia sulla spalla sinistra
    nu, nv = 45, 13; f, s = np.meshgrid(np.linspace(-1, 1, nu), np.linspace(0, 1, nv), indexing='ij'); ph = f * 1.42; NR = 11; rb = np.abs(((f + 1) / 2 * NR) % 1 - .5) * 2; R1 = .285 * (1 - .16 * np.abs(f) ** 2.5) * (1 + .035 * (1 - rb)); rho = .012 + R1 * s; p0 = S + a_(-.075, 0, .122); dr = nz(a_(.80, 0, -.60)); nn = a_(-dr[2], 0, dr[0]); h = .150 * np.sin(np.clip(s, 0, 1) ** .75 * np.pi * .78) * (1 - .30 * np.abs(f) ** 2) + .020 * (1 - rb - .5) * s; P = p0 + dr * (rho * np.cos(ph * .92))[..., None] + a_(0, 1, 0) * (rho * np.sin(ph) * .98)[..., None] + nn * h[..., None] - a_(0, 0, 1) * (.09 * np.abs(f) ** 2 * s)[..., None]
    v, q, at, uu = slab(P, .015, np.stack([f.ravel(), s.ravel(), 0 * f.ravel()], 1), nn); pz = part('conchiglia', 'body', v, q, 'uarm_l', at, 1.0, uvc=uu); pz['wb'] = ['clav_l', 'uarm_l']; pz['w'] = np.tile(np.array([[.45, .55]], F), (len(pz['v']), 1)); o.append(pz)
    # spallaccio destro a tre lame
    g = G((.10, -.23, Z(1.20)), (.52, .25, Z(1.72)), .0056); c = S + (.026, 0, .010); al = (g.x - c[0]) * AX[0] + (g.y - c[1]) * AX[1] + (g.z - c[2]) * AX[2]; d = None
    for i, (a0, s_) in enumerate(((.034, 1.0), (.088, .93), (.140, .86))): e = ell(g, c + AX * (.034 * i), (.146 * s_, .150 * s_, .124 * s_), rot(0, 38)); x = smax(shell(e, -.005, .0075), np.maximum(al - a0, -al + (a0 - .085 if i else -9)), .004); x = np.minimum(x, smax(shell(e, -.004, .0145), np.abs(al - a0 + .011) - .0110, .003)); d = x if d is None else np.minimum(d, x)
    d = smax(d, .125 - g.x, .004); p = sdf('spallaccio_l', 'body', d, g, ['clav_l', 'uarm_l'], 2400, 1.2, 1); p['wb'] = ['clav_l', 'uarm_l']; p['w'] = np.tile(np.array([[.5, .5]], F), (len(p['v']), 1)); o.append(specchia(p)); L = []
    for a, b_, r in ((-.55, .35, .030), (-.18, .62, .022), (-.75, .75, .019), (.35, .28, .025), (.62, .60, .018), (.10, .10, .016)): n = nz(a_(-np.cos(a) * np.cos(b_), np.sin(a), np.sin(b_) + .25)); cc = c * (-1, 1, 1) + n * a_(.150, .154, .128); L.append((cc, n, r))
    o.append(pezzi('cirripedi', 'body', cirripedi(L), 'uarm_r', .9)); o[-1]['wb'] = ['clav_r', 'uarm_r']; o[-1]['w'] = np.tile(np.array([[.5, .5]], F), (len(o[-1]['v']), 1)); L = [((.085, -.196, Z(1.335)), (.35, -1, .1), .026), ((.118, -.176, Z(1.290)), (.5, -1, -.1), .019), ((.060, -.200, Z(1.285)), (.2, -1, -.1), .016), ((-.095, -.185, Z(1.18)), (-.4, -1, 0), .021), ((-.125, -.165, Z(1.225)), (-.6, -1, 0), .015)]; o.append(pezzi('cirripedi2', 'body', cirripedi(L), ['chest', 'spine'], .9))
    b = lambda x, y, z: ell(cp(gq, x=x, y=y, z=z), (0, .0, Z(1.30)), (.235, .185, .26)); gq = G((0, 0, 0), (.1, .1, .1), .05); o.append(mantello('mantello', B, .185, .27, .15, fit=fuori(b, .008, 6, .02), wide=1.75, nf=6, lo=.66, su=.105, stringe=.74)); L = []
    for i, (p, l, w_) in enumerate((((-.30, -.075, Z(1.43)), .30, .019), ((-.335, .020, Z(1.40)), .22, .016), ((-.255, -.110, Z(1.44)), .19, .014))): p = a_(*p); L.append(tubo([p + (0, 0, .03), p + (-.012, -.012, -l * .3), p + (.010, -.022, -l * .65), p + (-.008, -.012, -l)], [w_ * .6, w_, w_ * .85, .002], 6, 9, piatto=.28, su=(0, -1, 0), k=i))
    o.append(pezzi('alghe', 'body', L, 'uarm_r', 1.0)); L = []
    for i, (a, l, w_) in enumerate(((-.70, .34, .020), (-.45, .24, .017), (1.05, .28, .018))): p = a_(np.sin(a) * .205, -np.cos(a) * .178, Z(1.035)); n = a_(np.sin(a), -np.cos(a), 0); L.append(tubo([p, p + n * .020 + (0, 0, -l * .35), p + n * .045 + (.012, 0, -l * .7), p + n * .052 + (-.008, 0, -l)], [w_ * .7, w_, w_ * .8, .002], 6, 9, piatto=.28, su=tuple(n), k=i))
    o.append(pezzi('alghe2', 'body', L, ['pelvis', 'thigh_l', 'thigh_r'], 1.0)); return o


def cav_arti(R):
    B = R['B']; return both(ferro_braccio(B, 1.12) + ferro_gamba(B, 1.10))


M['knight'] = ([cav_elmo, cav_busto, cav_spalle, cav_arti], {})


# ================================================================ maniche
def manicone(n, a, b, r0, r1, cade, w, nf=5, amp=.018, hem=None, sd=0, nu=33, nv=11, th=.008, e1=None, pw=1.2, uvk=1.0):
    """Manica larga attorno al segmento a->b: si apre e pende verso il basso. attr come gonna."""
    a, b = a_(*a), a_(*b); d = nz(b - a); L = np.linalg.norm(b - a); e1 = nz(e1 - d * (e1 @ d)); e2 = np.cross(d, e1); u, s = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv), indexing='ij'); an = u * 2 * np.pi; sotto = (.5 - .5 * np.cos(an)) ** 1.4; ln = 1 + ((hem(u[:, :1]) if hem else 1) - 1) * (.35 + .65 * sotto); v = s * (1 + (ln - 1) * s ** 1.3); k = np.clip(v, 0, 1.4) ** pw; r_ = r0 + (r1 - r0) * k; h, f, q, _ = falde(u, np.clip(v, 0, 1), nf, sd); r_ = r_ + amp * h * q * (.3 + v)
    p = a + d * (L * np.minimum(v, 1.15))[..., None] + e1 * (r_ * np.cos(an))[..., None] + e2 * (r_ * np.sin(an))[..., None] + a_(0, 0, -1) * (cade * k * sotto)[..., None]; e = np.cumsum(np.linalg.norm(np.diff(p, axis=1, prepend=p[:, :1]), axis=-1), 1); e = e[:, -1:] - e; O_ = e1 * np.cos(an)[..., None] + e2 * np.sin(an)[..., None]; v_, q_, at, uu = slab(p, th, np.stack([(u * 2 - 1).ravel(), e.ravel(), v.ravel()], 1), O_); return part(n, 'body', v_, q_, w, at, uvk, uvc=uu, ow=.45 + .55 * np.clip(at[:, 1] / .05, 0, 1))
def due(p): return [p, specchia(p)]
GAMBE = ['pelvis', 'thigh_l', 'thigh_r', 'shin_l', 'shin_r']


# ================================================================ OFFICIANTE DEL VUOTO: al posto del volto, l'eclissi
def off_testa(R):
    B = R['B']; K = B.K; o = []; g = G(B.W(-.165, -.165, -.250), B.W(.165, .230, .290), .0044); q = B.loc(g); o.append(sdf('cappuccio', 'body', cappuccio(q, **CAP['mage']) * K, g, (['head', 'neck'], .03), 3200, 1.3)); g = G(B.W(-.10, -.11, -.18), B.W(.10, .13, .13), .0052); q = B.loc(g); o.append(sdf('vuoto', 'body', smin(ell(q, (0, .006, -.002), (.078, .086, .112)), ell(q, (0, .02, -.12), (.06, .06, .06)), .04) * K, g, ['head', 'neck'], 420, .9))
    g = G(B.W(-.09, -.115, -.085), B.W(.09, -.062, .085), .0026); q = g.xf(B.W(0, -.086, -.002), rot(0, 0, 0)); X, Z_ = q.x / K, q.z / K; a = np.arctan2(Z_, X); rr = np.hypot(X, Z_); w = .0050 + .0034 * np.sin(a - .7); d = np.hypot(rr - .0470, q.y / K) - w; t = np.abs(((a / 2 / np.pi * 8) % 1) - .5) * 2; ry = np.maximum(np.abs(q.y / K) - .0030, np.maximum(.047 - rr, (t - .40 * np.clip(1 - (rr - .049) / .026, 0, 1)) * .012)); o.append(sdf('corona', 'body', np.minimum(d, ry) * K, g, 'head', 1500, 1.2))
    # aureola a raggi dietro il capo
    c = B.W(0, .118, .062); L = [tubo([c + (np.sin(a) * .245, .012, np.cos(a) * .245) for a in np.linspace(-1.95, 1.95, 33)], [.0125] * 33, 6, None)]
    for i, a in enumerate(np.linspace(-1.75, 1.75, 9)): e = a_(np.sin(a), 0, np.cos(a)); l = .150 if i % 2 == 0 else .085; p = c + e * .236 + (0, .012, 0); L.append(tubo([p, p + e * l * .3, p + e * l], [.0075, .0185 if i % 2 == 0 else .0130, .0010], 6, 4, k=1, piatto=.5, su=(0, -1, 0)))
    for a in (-1.0, 0, 1.0): e = a_(np.sin(a), 0, np.cos(a)); L.append(tubo([c - e * .02 + (0, -.02, 0), c + e * .24 + (0, .012, 0)], [.0095, .0075], 5, 2, k=2))
    o.append(pezzi('aureola', 'body', L, 'head', 1.0)); return o


def off_veste(R):
    B = R['B']; Z = B.Z; H = B.H; o = []; W_ = (GAMBE, .13); g = G((-.24, -.20, Z(.99)), (.24, .20, Z(1.58)), .0052); m = g.mirror(); b = H.body(g, False); o.append(sdf('busto', 'body', smax(smax(b - .014, -manica(m, B, .03, .085), .01), np.maximum(g.z - Z(1.55), Z(1.02) - g.z), .006), g, ['pelvis', 'spine', 'chest'], 1100, .9))
    o.append(gonna('sopraveste', Z(1.120), .030, (.122, .104), (.400, .370), W_, 10, .052, lambda u: punte(u, 9, 2, .90, 1.02), (26, 334), 81, 17, sd=2, uvk=.72, pw=1.05)); o.append(gonna('tunica', Z(1.130), .045, (.112, .094), (.330, .320), W_, 4, .030, None, (-52, 52), 29, 15, sd=5, uvk=.9, pw=1.05)); o.append(gonna('stola', Z(1.135), .30, (.128, .118), (.300, .305), W_, 1, 0, lambda u: 1.06 - .12 * np.abs(u * 2 - 1), (-15, 15), 9, 13, sd=5, uvk=1.25, pw=1.05, th=.010))
    g = G((-.17, -.15, Z(1.05)), (.17, .15, Z(1.18)), .0042); z = g.z - Z(1.115) - .04 * g.x; o.append(sdf('cintura', 'body', smax(shell(smin(H.body(g, False), cone(g, (0, .0, Z(1.05)), (0, .0, Z(1.17)), .118, .112, ((0, 1, 0), .86)), .02), .002, .020 + .004 * (np.abs(np.abs(z) - .020) < .005)), np.abs(z) - .028, .005), g, ['pelvis', 'spine'], 900, 1.0)); c = a_(0, -.132, Z(1.110)); g = G(c - .06, c + .06, .0030); e = np.hypot(g.x, g.z - c[2]); o.append(sdf('fibbia', 'body', smax(np.minimum(np.abs(e - .036) - .0095, e - .030), np.abs(g.y - c[1]) - .011 + .006 * (e < .027), .002), g, 'spine', 420, 1.4))
    gq = G((0, 0, 0), (.1, .1, .1), .05); f = lambda x, y, z: smin(H.body(cp(gq, x=x, y=y, z=z), False), ell(cp(gq, x=np.abs(x), y=y, z=z), B.S + (.004, 0, .006), (.066, .066, .060)), .05); P_ = (['chest', 'neck', 'clav_l', 'clav_r', 'uarm_l', 'uarm_r'], .05); pf = ([0, .12, .24, .40, 1.0, 1.1], [0, .22, .58, .86, 1.0, 1.02])
    o.append(gonna('pellegrina', Z(1.585), Z(1.265), (.096, .100), (.275, .225), P_, 8, .024, lambda u: punte(u, 8, 0, .74, 1.04), nu=65, nv=15, sd=4, uvk=1.1, fit=fuori(f, .012, 10, .02), pf=pf))
    o.append(mantello('mantello', B, .150, .30, .13, fit=fuori(lambda x, y, z: ell(cp(gq, x=x, y=y, z=z), (0, .0, Z(1.30)), (.20, .150, .26)), .008, 6, .02), wide=1.55, nf=6, lo=.70, su=.085, nu=41, nv=19, sd=3)); return o


def off_braccia(R):
    B = R['B']; S, E, R_ = B.S, B.E, B.R; o = []; AX = B.AX; o += due(manicone('manica_l', S + AX * .06, R_ + AX * .015, .064, .150, .20, ['uarm_l', 'farm_l'], 5, .024, None, 3, 37, 13, e1=B.OUT, pw=1.5, uvk=1.0)); g = G(R_ + (-.10, -.12, -.24), R_ + (.20, .12, .10), .0036); d, un = mano_aperta(B, g, 1.35, .0135, 1.10, .9); d = smin(d, cone(g, E * .35 + R_ * .65, R_, .036, .030), .01); o += both([('mano', 'body', d, g, ['farm_l', 'hand_l'], 1300, 1.2, 1)]); L = [tornio(p + v * .002, v, [(.0130 * B.KZ * 1.35, -.012), (.0125 * B.KZ * 1.35, .004), (.0004, .052)], 6) for p, v in un]; o += due(pezzi('ditali_l', 'body', L, 'hand_l', 1.0))
    # turibolo al fianco sinistro
    Z = B.Z; p = a_(.150, -.085, Z(1.09)); L = catena([p, p + (.045, -.030, -.09), p + (.070, -.040, -.21)], .0165, .0052, 7, m=4, nr=8); o.append(pezzi('catena', 'body', L, 'pelvis', 1.0)); c = p + (.074, -.042, -.275); prof = [(.0004, .070), (.012, .062), (.010, .050), (.030, .040), (.046, .018), (.050, .0), (.044, -.022), (.026, -.040), (.014, -.046), (.020, -.058), (.0004, -.070)]; o.append(pezzi('turibolo', 'body', [tornio(c, (0, 0, 1), prof[::-1], 10)], 'pelvis', 1.2)); return o


M['mage'] = ([off_testa, off_veste, off_braccia], {})


# ================================================================ ECO LAMENTOSA: tre volti dello stesso pianto, velo e maniche stracciate
def eco_volto(q, k=1.):
    d = maschera(cp(q, z=q.z * 1.0), .070, .150, mento=.044, labbra=0, occhi=(.0310, .0200, .0235, .0135, -20), sopr=.8); m = q.mirror(); d = smax(d, -ell(m, (0, -.092, -.084), (.0205, .040, .0390)), .005); return smax(d, -ell(m, (.058, -.066, -.046), (.018, .026, .046)), .014)


def eco_testa(R):
    B = R['B']; K = B.K; o = []; g = G(B.W(-.09, -.135, -.185), B.W(.09, .030, .180), .0032); q = B.loc(g); f = smax(eco_volto(q), q.y - .008, .006); o.append(sdf('volto', 'body', smax(f, -(f + .018), .003) * K, g, 'head', 2600, 1.8))
    for sg, n in ((1, 'eco_l'), (-1, 'eco_r')): c = B.W(sg * .070, .030, .004); RT = rot(0, sg * 6, sg * 58); s_ = .90; ex = a_(.16, .16, .25) * K; g = G(c - ex, c + ex, .0044); w = g.xf(c, RT); w = cp(w, x=w.x / K / s_, y=w.y / K / s_, z=w.z / K / s_); f = smax(eco_volto(w), w.y - .000, .006); o.append(sdf(n, 'body', smax(f, -(f + .020), .003) * K * s_, g, 'head', 1500, 1.2))
    g = G(B.W(-.12, -.09, -.20), B.W(.12, .15, .15), .0062); q = B.loc(g); o.append(sdf('vuoto', 'body', smin(ell(q, (0, .024, .000), (.092, .080, .140)), cone(q, (0, .02, -.10), (0, .02, -.20), .060, .055), .04) * K, g, ['head', 'neck'], 460, .8)); g = G(B.W(-.06, -.085, -.02), B.W(.06, -.045, .055), .0028); q = B.loc(g).mirror(); o.append(sdf('occhi', 'body', ell(q, (.0318, -.0680, .0185), (.0140, .011, .0100)) * K, g, 'head', 260, .9))
    g = G(B.W(-.215, -.140, -.330), B.W(.215, .260, .205), .0054); q = B.loc(g); d = smin(ell(q, (0, .040, .020), (.128, .128, .140)), ell(q, (0, .070, -.150), (.165, .125, .190)), .07); an = np.arctan2(q.x, q.y); f = (an / np.pi * 6 + .5 + .10 * np.sin(q.z * 22)) % 1; d = d - .014 * (np.where(f < .7, f / .7, (1 - f) / .3) - .5) * np.clip((.10 - q.z) / .14, 0, 1)
    y0 = np.interp(np.asarray(q.z).ravel(), [-.30, -.05, .05, .105, .150], [.045, .072, .055, -.040, -.085]).reshape(np.shape(q.z)); e = y0 - q.y; lo_ = -.225 - .055 * np.abs(((an / np.pi * 4.5) % 1) - .5) * 2 - q.z; v = smax(smax(d, -(d + .010), .003), np.maximum(e, lo_), .004); v = np.minimum(v, np.maximum(np.sqrt(np.maximum(np.abs(d + .004) - .001, 0) ** 2 + np.maximum(np.abs(e) - .001, 0) ** 2) - .0085, lo_)); o.append(sdf('velo', 'body', v * K, g, (['head', 'neck'], .04), 3800, 1.1)); L = []
    for i, a in enumerate(np.linspace(-2.2, 2.2, 9)): p = B.W(np.sin(a) * .100, .022 - np.cos(a) * .108, .100 + .010 * np.cos(a)); e = nz(a_(np.sin(a) * .5, -np.cos(a) * .35, 1)); l = .115 - .045 * abs(a) / 2.2; L.append(tubo([p - e * .02, p + e * l * .5, p + e * l + (0, .012, 0)], [.0105, .0080, .0008], 5, 4, k=1))
    a = np.linspace(0, 2 * np.pi, 41); L.append(tubo([B.W(np.sin(t) * .101, .022 - np.cos(t) * .110, .101 + .010 * np.cos(t)) for t in a], [.0085] * 41, 5, None, k=0, chiuso=True)); o.append(pezzi('diadema', 'body', L, 'head', 1.1)); return o


def eco_corpo(R):
    B = R['B']; Z = B.Z; H = B.H; o = []; g = G((-.23, -.18, Z(1.00)), (.23, .19, Z(1.60)), .0052); m = g.mirror(); b = H.body(g, False); rb = np.abs(((g.z * 17 + 2.2 * np.abs(g.x)) % 1) - .5) * 2; b = b + .008 * np.clip(1 - rb / .5, 0, 1) * (np.abs(g.z - Z(1.27)) < .12) * (np.abs(g.x) > .02); o.append(sdf('busto', 'body', smax(smax(b - .004, -manica(m, B, .05, .075), .01), Z(1.04) - g.z, .006), g, ['pelvis', 'spine', 'chest', 'neck', 'clav_l', 'clav_r'], 2000, 1.0)); W_ = (GAMBE, .15)
    o.append(gonna('sotto', Z(1.10), .02, (.108, .092), (.255, .245), W_, 7, .055, lambda u: punte(u, 7, 3, .30, 1.04), nu=57, nv=17, sd=3, uvk=.75, pw=.85)); o.append(gonna('veste', Z(1.140), .30, (.114, .098), (.300, .285), W_, 9, .050, lambda u: punte(u, 9, 8, .38, 1.10), nu=73, nv=15, sd=8, uvk=.85, pw=.80)); o.append(gonna('drappo', Z(1.150), .72, (.118, .102), (.235, .215), (GAMBE[:3], .10), 6, .034, lambda u: punte(u, 6, 5, .46, 1.10), nu=49, nv=9, sd=5, uvk=1.0))
    gq = G((0, 0, 0), (.1, .1, .1), .05); o.append(mantello('strascico', B, .135, .30, .14, fit=fuori(lambda x, y, z: ell(cp(gq, x=x, y=y, z=z), (0, .0, Z(1.30)), (.21, .135, .26)), .008, 6, .02), wide=1.75, nf=7, amp=.055, lo=.36, hi=1.12, np_=7, su=.115, stringe=.72, nu=49, nv=19, sd=5)); return o


def eco_braccia(R):
    B = R['B']; S, E, R_, AX = B.S, B.E, B.R, B.AX; o = due(manicone('manica_l', S - AX * .02, R_ + AX * .02, .074, .115, .46, (['clav_l', 'uarm_l', 'farm_l'], .04), 6, .026, lambda u: punte(u, 6, 2, .52, 1.10), 4, 41, 15, e1=B.OUT, pw=1.35, uvk=.9)); g = G(R_ + (-.12, -.13, -.32), R_ + (.24, .13, .12), .0038); d, un = mano_aperta(B, g, 1.45, .0098, 1.55, .8, .9); d = smin(d, path(g, [S * .2 + E * .8, E, R_], [.030, .027, .020], .01), .01); o += both([('mano', 'body', d, g, ['farm_l', 'hand_l'], 1500, 1.1, 1)]); L = [tubo([p - v * .010, p + v * .030, p + v * .070 + (0, 0, -.004)], [.0100, .0072, .0006], 6, 4) for p, v in un]; o += due(pezzi('unghie_l', 'body', L, 'hand_l', 1.0)); return o


M['specter'] = ([eco_testa, eco_corpo, eco_braccia], {})


# ================================================================ COLOSSO DI SALE: roccia nera, cristalli cubici, volto di statua
def col_busto(R):
    B = R['B']; Z = B.Z; o = []; g = G((-.56, -.40, Z(.78)), (.56, .48, Z(1.72)), .0108); m = g.mirror(); d = smin(masso(g, (0, .040, Z(1.335)), (.455, .310, .330), 18, 3), masso(g, (0, .010, Z(1.085)), (.330, .245, .190), 14, 5), .030); d = smin(d, masso(g, (0, .005, Z(.945)), (.310, .225, .135), 13, 7), .020); d = smin(d, masso(m, (.300, .060, Z(1.470)), (.190, .200, .175), 12, 9), .025); d = smin(d, masso(g, (0, .150, Z(1.440)), (.310, .220, .215), 14, 4), .03); c = a_(0, -.262, Z(1.315)); d = smax(d, -ell(g, c, (.140, .140, .150)), .012); o.append(sdf('roccia', 'body', d, g, (['pelvis', 'spine', 'chest', 'clav_l', 'clav_r'], .05), 4200, .85, 1))
    L = [cubo(c + (0, .050, 0), .074, np.asarray(rot(35, 28, 20), float), .10, 0)] + [cubo(c + a_(np.cos(a) * .070, .060 + .012 * i % 3 * .01, np.sin(a) * .075), h, np.asarray(rot(30 * i, 20 + 37 * i, 15 * i), float), .10, i + 1) for i, (a, h) in enumerate(((.3, .034), (1.5, .030), (2.7, .036), (4.0, .031), (5.2, .027)))]; o.append(pezzi('nucleo', 'body', L, 'chest', 1.0))
    L = grappolo((.105, .255, Z(1.500)), (.25, .75, .75), .165, 6, 2) + grappolo((-.170, .300, Z(1.400)), (-.4, .85, .45), .130, 5, 5) + grappolo((.03, .270, Z(1.200)), (.1, 1, .05), .100, 4, 8); o.append(pezzi('drusa', 'body', L, 'chest', .8)); L = grappolo((.225, -.125, Z(1.020)), (.75, -.6, .15), .074, 4, 3) + grappolo((-.250, -.060, Z(.985)), (-.9, -.4, .1), .092, 4, 6); o.append(pezzi('drusa2', 'body', L, ['pelvis', 'spine'], .9)); return o


def col_testa(R):
    B = R['B']; K = B.K; o = []; g = G(B.W(-.095, -.130, -.155), B.W(.095, .115, .150), .0046); q = B.loc(g); m = q.mirror(); f = maschera(q, .078, .114, mento=.008, labbra=1.05, occhi=(.0325, .0085, .0215, .0100, 2)); f = smin(f, ell(m, (.0325, -.0690, .0055), (.0205, .0150, .0100), rot(0, 2, 0)), .002); f = smin(f, ell(q, (0, .030, .030), (.080, .080, .095)), .02); hr = .006 * np.sin(np.arctan2(q.x, q.z) * 13 + q.y * 60); f = np.where((q.z > .070) | (q.y > .0), f - .004 + hr * .8, f); o.append(sdf('statua', 'body', smax(f, -.128 - q.z + .05 * q.y, .004) * K, g, 'head', 3400, 1.5))
    g = G(B.W(-.09, -.05, -.21), B.W(.09, .13, -.03), .0080); o.append(sdf('collo', 'body', masso(g, B.W(0, .035, -.120), (.135, .120, .130), 12, 2), g, ['chest', 'neck'], 360, .8)); L = grappolo(B.W(.046, .012, .104), (.42, -.10, .9), .092, 6, 4) + grappolo(B.W(-.034, .062, .104), (-.35, .5, .8), .070, 4, 9) + grappolo(B.W(.080, -.014, .014), (.95, -.25, .1), .046, 4, 1); o.append(pezzi('corona', 'body', L, 'head', .9)); return o


def col_arti(R):
    B = R['B']; S, E, R_, N, AX, OUT = B.S, B.E, B.R, B.N, B.AX, B.OUT; lo = np.minimum(S, N) - .27; hi = np.maximum(S, N) + .27; g = G(lo, hi, .0104); d = smin(masso(g, S + AX * .040, (.190, .190, .185), 14, 2), masso(g, S * .35 + E * .65, (.135, .140, .165), 12, 6, look(AX)), .02); d = smin(d, masso(g, E, (.125, .130, .110), 12, 8), .015); d = smin(d, masso(g, E * .42 + R_ * .58, (.185, .180, .215), 15, 4, look(R_ - E)), .015); o = both([('roccia', 'body', d, g, (['clav_l', 'uarm_l', 'farm_l'], .02), 2400, .9, 1)]); ax = nz(N - R_); RP = np.asarray(look(ax), float)
    c = R_ + ax * .130; L = [cubo(c, (.168, .185, .150), RP @ np.asarray(rot(4, 6, 8), float), .10, 0)] + [cubo(c + ax * .122 + a_(0, y, 0) + OUT * .078, (.042, .044, .056), RP @ np.asarray(rot(6 * i, -10, 5 * i), float), .14, i + 1) for i, y in enumerate((-.135, -.045, .045, .135))] + [cubo(c + a_(0, -.195, 0) + ax * .020, (.055, .046, .090), RP @ np.asarray(rot(18, 6, 0), float), .14, 6)]; o += due(pezzi('pugno_l', 'body', L, 'hand_l', .9))
    p = E * .45 + R_ * .55; L = grappolo(p + OUT * .150, OUT + a_(0, .2, .2), .102, 5, 3) + grappolo(p + OUT * .100 + AX * .10 + (0, .10, 0), OUT + a_(0, .9, 0), .062, 3, 7); o += due(pezzi('scaglie_l', 'body', L, 'farm_l', .9)); L = grappolo(S + a_(.065, -.015, .130), (.45, -.10, .90), .172, 7, 6) + grappolo(S + a_(.160, .090, .020), (.9, .4, .3), .092, 4, 2); q = pezzi('spalla_l', 'body', L, 'uarm_l', .85); q['wb'] = ['clav_l', 'uarm_l']; q['w'] = np.tile(np.array([[.5, .5]], F), (len(q['v']), 1)); o.append(q); L = grappolo(S + a_(.050, .020, .140), (.30, .15, .95), .112, 5, 11); q = pezzi('spallad_l', 'body', L, 'uarm_l', .85); q['wb'] = ['clav_l', 'uarm_l']; q['w'] = np.tile(np.array([[.5, .5]], F), (len(q['v']), 1)); o.append(specchia(q)); return o


def col_gambe(R):
    B = R['B']; Q, K_, A, T = B.Q, B.G, B.A, B.T; g = G((.0, -.36, -.01), (.40, .26, Q[2] + .12), .0100); d = smin(masso(g, Q * .45 + K_ * .55 + (.012, -.005, .02), (.160, .165, .225), 14, 3), masso(g, K_ + (.010, -.030, .000), (.132, .138, .105), 12, 5), .015); d = smin(d, masso(g, K_ * .42 + A * .58 + (.016, .000, 0), (.158, .162, .205), 14, 8), .015); d = smin(d, masso(g, A * .5 + T * .5 + (.022, -.010, .030), (.160, .225, .100), 13, 6), .015); o = both([('piede', 'body', smax(d, -(g.z - .002), .004), g, (['thigh_l', 'shin_l', 'foot_l'], .02), 2000, .9, 1)]); L = grappolo(K_ + (.034, -.138, .030), (.25, -1, .3), .076, 4, 4); o += due(pezzi('ginocchio_l', 'body', L, 'shin_l', .9)); return o


M['golem'] = ([col_busto, col_testa, col_arti, col_gambe], {})


# ================================================================ ARALDO DELLA BRACE: corna ad anello attorno al fuoco, tabarro da messaggero
def ara_testa(R):
    B = R['B']; K = B.K; o = []; g = G(B.W(-.165, -.140, -.145), B.W(.165, .135, .125), .0040); q = B.loc(g); o.append(sdf('testa', 'body', demonio(q) * K, g, (['head', 'neck'], .02), 4200, 1.5)); m = q.mirror(); o.append(sdf('occhi', 'body', ell(m, (.0350, -.0850, .0055), (.0225, .013, .0092), rot(0, 20, 0)) * K, g, 'head', 260, 1.0)); L = []
    for sg in (1, -1): f = lambda *p: B.W(sg * p[0], p[1], p[2]); L += [tubo([f(.034, -.094, -.074), f(.040, -.116, -.050), f(.044, -.112, -.018)], [.0125, .0098, .0008], 6, 5), tubo([f(.016, -.106, -.056), f(.017, -.113, -.074), f(.016, -.110, -.088)], [.0080, .0062, .0006], 5, 4)]
    o.append(pezzi('zanne', 'body', L, 'head', 1.2)); L = []
    for sg in (1, -1): f = lambda *p: B.W(sg * p[0], p[1], p[2]); L.append(tubo([f(.045, .012, .082), f(.105, .016, .092), f(.178, .018, .140), f(.204, .016, .222), f(.172, .010, .302), f(.104, .002, .346), f(.030, -.006, .348)], [.0500, .0520, .0460, .0370, .0265, .0160, .0016], 9, 21))
    o.append(pezzi('corna', 'body', L, 'head', 1.0)); g = G(B.W(-.095, -.055, .075), B.W(.095, .105, .325), .0056); q = B.loc(g); L = [fiamma(q, (0, .018, .105), .200, .052, 1), fiamma(q, (-.036, .024, .095), .125, .034, 2.4), fiamma(q, (.040, .014, .095), .140, .036, .4), fiamma(q, (.006, .055, .090), .115, .032, 4)]; o.append(sdf('fuoco', 'body', U(*L, k=.014) * K, g, 'head', 1100, 1.0)); return o


def ara_corpo(R):
    B = R['B']; H = B.H; Z = B.Z; o = []; xr = B.R[0] + .06; g = G((-xr, -.27, Z(.985)), (xr, .24, Z(1.62)), .0078); b = H.body(g, False) - .002; o.append(sdf('corpo', 'body', smax(b, Z(1.0) - g.z + 9 * np.clip(.30 - np.abs(g.x), 0, 0), .006) if False else np.where(np.abs(g.x) < .28, smax(b, Z(1.0) - g.z, .006), b), g, (['pelvis', 'spine', 'chest', 'neck', 'clav_l', 'clav_r', 'uarm_l', 'uarm_r', 'farm_l', 'farm_r'], .025), 5200, .9)); g = G((-.32, -.30, -.01), (.32, .22, Z(1.07)), .0078); b = H.body(g, False); b = smin(b, H.foot(g.mirror(), 1.35), .02); o.append(sdf('gambe', 'body', smax(smax(b, g.z - Z(1.045), .006), -(g.z - .002), .004), g, (H.legs, .025), 3600, .9))
    g = G(B.R + (-.11, -.14, -.26), B.R + (.22, .14, .11), .0044); d, un = mano_aperta(B, g, 1.62, .0150, 1.0, 1.0); o += both([('mano', 'body', smin(d, cone(g, B.E * .3 + B.R * .7, B.R, .056, .044), .015), g, ['farm_l', 'hand_l'], 1500, 1.1)]); L = [tubo([p - v * .012, p + v * .034, p + v * .078 + (0, 0, -.010)], [.0205, .0150, .0008], 7, 5) for p, v in un]; o += due(pezzi('artigli_l', 'body', L, 'hand_l', 1.0)); L = []; T = B.T
    for i in (-1, 0, 1): p = T + a_(.036 * i, -.055, .010); L.append(tubo([p, p + (.006 * i, -.035, .008), p + (.010 * i, -.080, -.020)], [.0200, .0160, .0010], 7, 5))
    o += due(pezzi('unghie_l', 'body', L, 'foot_l', 1.0)); return o


def ara_abiti(R):
    B = R['B']; H = B.H; Z = B.Z; S, E, R_, AX, OUT = B.S, B.E, B.R, B.AX, B.OUT; o = []; gq = G((0, 0, 0), (.1, .1, .1), .05); f = lambda x, y, z: smin(H.body(cp(gq, x=x, y=y, z=z), False), ell(cp(gq, x=x, y=y, z=z), (0, 0, Z(1.02)), (.19, .150, .12)), .05); w = (['chest', 'spine', 'pelvis', 'thigh_l', 'thigh_r'], .06); fz = fuori(f, .020, 14, .03)
    o.append(pendi(gonna('tabarro', Z(1.525), .50, (.205, .150), (.310, .285), w, 4, .030, lambda u: 1.0 + .10 * (1 - np.abs(u * 2 - 1)) - .02, (-50, 50), 33, 27, sd=2, uvk=1.0, pw=.8, fit=fz), B)); o.append(pendi(gonna('tabarrod', Z(1.525), .50, (.205, .140), (.310, .300), w, 4, .034, lambda u: punte(u, 4, 3, .78, 1.05), (130, 230), 33, 23, sd=3, uvk=.85, pw=.8, fit=fz), B))
    g = G((-.29, -.27, Z(1.37)), (.29, .27, Z(1.62)), .0058); b = H.body(g, False); x, y = g.x / 1.25, g.y - .012 + .12 * (g.z - Z(1.46)); r_ = np.hypot(x, y); an = np.arctan2(x, -y); R1 = .176 + .050 * np.abs(np.cos(an)) ** 3; sl = Z(1.545) - .10 * (r_ - .09) - 2.7 * np.clip(r_ - .09, 0, 1) ** 2 - g.z; c = smax(smax(np.abs(sl) * .8 - .0085, (r_ - R1) * .9, .004), .092 - r_, .004); c = np.minimum(c, np.sqrt(((r_ - R1) * .9) ** 2 + (sl * .8) ** 2) - .0140); c = np.minimum(c, np.sqrt((r_ - .096) ** 2 + (g.z - Z(1.560) - .10 * g.y) ** 2) - .0175); o.append(sdf('gorgiera', 'body', c, g, (['chest', 'clav_l', 'clav_r', 'neck'], .05), 2400, 1.1, 1))
    g = G((-.28, -.28, Z(.96)), (.28, .27, Z(1.14)), .0056); b = f(g.x, g.y, g.z); z = g.z - Z(1.050) - .05 * g.x; o.append(sdf('cintura', 'body', smax(shell(b, .010, .060 + .005 * (np.abs(np.abs(z) - .032) < .007)), np.abs(z) - .046, .006), g, ['pelvis', 'spine'], 1300, 1.0)); c = a_(0, -.234, Z(1.048)); g = G(c - .095, c + .095, .0040); q = g.xf(c, rot(-4)); e = np.hypot(q.x, q.z); an = np.arctan2(q.z, q.x); o.append(sdf('fibbia', 'body', smax(np.minimum(np.abs(e - .058) - .0130, e - .048), np.abs(q.y) - .017 + .009 * (e < .044), .003), g, 'pelvis', 700, 1.3))
    g = G(np.minimum(E, R_) - .12, np.maximum(E, R_) + .12, .0050); t, r, a = B.arm(g); rr = np.interp(np.asarray(t), [0, .3, 1], [.066, .074, .058]); d = smax(np.abs(r - rr) - .011, np.abs(t - .60) - .28, .005); d = np.minimum(d, smax(np.abs(r - rr - .004) - .012, np.abs(np.abs(t - .60) - .26) - .040, .004)); o += both([('bracciale', 'body', d, g, 'farm_l', 1200, 1.1, 1)]); L = [tubo([E * (1 - u) + R_ * u + OUT * .066, E * (1 - u) + R_ * u + OUT * .150 + AX * -.030], [.0230, .0010], 7, 3) for u in (.42, .60, .78)]; o += due(pezzi('spine_l', 'body', L, 'farm_l', 1.0))
    A, K_ = B.A, B.G; g = G((.0, -.16, .08), (.30, .16, .30), .0050); t, r, a = B.leg(g); o += both([('cavigliera', 'body', smax(np.abs(r - .064) - .013, np.abs(g.z - .185) - .034, .006), g, 'shin_l', 500, 1.0, 1)]); o.append(mantello('mantello', B, .215, .28, .15, fit=fuori(lambda x, y, z: ell(cp(gq, x=x, y=y, z=z), (0, .0, Z(1.30)), (.27, .205, .29)), .008, 6, .02), wide=1.75, nf=6, lo=.48, hi=1.08, np_=2, su=.085, stringe=.66, sd=6)); return o


M['demon'] = ([ara_testa, ara_corpo, ara_abiti], {})


# ================================================================
def prepara(n):
    Bn.clear(); C.clear(); B = corpo(n); Bn.update(B.B); [ch(*c) for c in CATENE.get(n, lambda B: ())(B)]; return dict(B=B, n=n)
def run(a): n, i = a; t = time.time(); R = prepara(n); r = [x for x in M[n][0][i](R) if x is not None]; return i, r, time.time() - t
sys.modules.setdefault('mostri_geo', sys.modules[__name__]); from armi_geo import ARMI; from custodi_geo import CUSTODI; M.update(ARMI); M.update(CUSTODI)
if __name__ == '__main__':
    t = time.time(); A = [a for a in sys.argv[1:] if not a.startswith('-')]; n = A[0]; only = A[1:]; f = os.path.join(H_, 'cache', n + '_geo.pkl'); R = {}; J = M[n][0]; ids = [i for i, j in enumerate(J) if not only or any(o in j.__name__ for o in only)]
    if only and os.path.exists(f): R = pickle.load(open(f, 'rb'))['R']
    with Pool(min(6, len(ids))) as p:
        for i, r, dt in p.imap_unordered(run, [(n, i) for i in ids]): R[i] = r; print(f'{J[i].__name__} {dt:.1f}s', [(x['n'], len(x['f'])) for x in r], flush=True)
    prepara(n); pickle.dump(dict(R=R, bones=dict(Bn), opt=dict(campioni=60, giri=16, bordo=1, **M[n][1])), open(f, 'wb')); print(f'## {n}: {sum(len(x["f"]) for r in R.values() for x in r)} triangoli, {time.time()-t:.0f}s')
