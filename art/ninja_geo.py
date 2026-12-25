"""Ninja di Nocthara: scultura a forme grandi (mezzelune e lame). Ogni gruppo in un processo -> art/cache/assassin_geo.pkl (python di sistema)."""
import sys, os, time, pickle
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, 'lib'))
from multiprocessing import Pool
from ninjadef import *
from forma import *
from scipy.interpolate import PchipInterpolator as Pchip
import mani as MN
Bn.update(HM.bones); _b, POSA = MN.ossa(); Bn.update(_b)   # mani: quindici ossa ciascuna, a riposo gia' chiuse sull'arma
w0 = Z(1.0)
for n, p0, d, L, k in (('capeBL', (.112, .106, w0), (.26, .20, -1), .160, 4), ('capeBR', (-.036, .124, w0), (-.07, .27, -1), .170, 4), ('capeL', (.165, .015, w0), (.34, .05, -1), .185, 3), ('capeR', (-.165, .015, w0), (-.34, .05, -1), .185, 3)): ch(n, 'pelvis', p0, d, L, k)
ch('capeSL', 'chest', (.108, .150, Z(1.492)), (.34, .55, -1), .185, 5, .12); ch('capeSR', 'chest', (.060, .166, Z(1.482)), (-.10, .72, -1), .165, 4, .12)
ch('capeTA', 'pelvis', (.082, -.118, Z(1.015)), (.12, -.16, -1), .150); ch('capeTB', 'pelvis', (.112, -.104, Z(1.015)), (.38, -.16, -1), .115)
for k in range(2): Bn[f'flapF{k}'] = ('pelvis' if k == 0 else 'flapF0', (-.018, -.128 * (1 + .14 * k), w0 - .24 * k), (-.018, -.128 * (1.14 + .14 * k), w0 - .24 * (k + 1)))
T0 = a_(0, .090, .120); HP = [W(*T0), W(0, .190, .174), W(0, .268, .036), W(0, .235, -.200)]
for i in range(3): Bn[f'capeHP_{i}'] = ('head' if i == 0 else f'capeHP_{i-1}', tuple(HP[i]), tuple(HP[i + 1]))
C['capeHP'] = [f'capeHP_{i}' for i in range(3)]
ch('capeHA', 'head', W(.010, .116, .012), (.24, .60, -1), .150, 3, .15); ch('capeHB', 'head', W(-.012, .116, .010), (-.28, .52, -1), .125, 3, .15)


# ================================================================ TESTA
def p_testa():
    g = G(W(-.10, -.135, -.06), W(.10, .125, .14), .0023); q = local(g); o = [sdf('face', 'head', np.maximum(headf(q), masktop(q.x) - .010 - q.z) * K, g, 'head', 4600, 2.7)]
    g = G(W(-.10, -.135, -.20), W(.10, .10, .05), .0023); q = local(g); dm = smin(smin(headf(q, False), cone(q, (0, -.0925, -.026), (0, -.0790, -.096), .0125, .0145), .030), neckc(q), .012); fr = np.clip((.02 - q.y) / .06, 0, 1); dsp = 0
    for i in range(3): dsp = dsp + crease(pleat(q.x, q.z, i), .012, MF[i][3], .14) * fr * np.clip((.085 - np.abs(q.x)) / .03, 0, 1) * (.30 + .70 * np.clip(np.abs(q.x) / .034, 0, 1))
    dsp = dsp - .0028 * np.exp(-np.abs(q.x) / .004) * (q.z < -.02) * fr; top = q.z - masktop(q.x); o.append(sdf('mask', 'head', smax(shell(dm + dsp, -.007, .0062 + .0020 * (top > -.0075)), top, .002) * K, g, 'head', 4600, 2.2, 1))
    g = G(W(.05, -.03, -.035), W(.10, .05, .05), .0021); q = local(g); d = smax(ell(q, (.078, .008, .004), (.0085, .020, .031), rot(12, 0, 14)), -ell(q, (.087, .000, .006), (.008, .011, .019), rot(12, 0, 14)), .004) * K; return o + both([('ear', 'head', d, g, 'head', 420, 1.3)])


def p_capelli():
    ctr = ('c', W(*S0) - (0, 0, .03)); R = np.random.default_rng(7); U_ = R.uniform; o = []
    def bandp(az):
        z = .05
        for _ in range(12): c = np.sqrt(max(1 - ((z - S0[2]) / RH[2]) ** 2, .05)); x = RH[0] * np.sin(az) * c; y = S0[1] - RH[1] * np.cos(az) * c; z = .060 - .26 * (y + .09)
        return a_(x, y, z)
    un = lambda p: (p - S0) / RH
    g = G(W(-.11, -.12, -.10), W(.11, .13, .15), .0034); q = local(g); e = ell(q, S0, RH * 1.015); hl = np.interp(np.asarray(q.y).ravel(), [-.10, -.055, -.015, .04, .1], [.078, .064, -.002, -.062, -.070]).reshape(np.shape(q.y)); o.append(sdf('scalp', 'head', smax(e, hl - q.z, .006) * K, g, 'head', 800, .8))
    L = []; qT = nz(un(T0))
    def comb(az, lift, wd, side, k0=1.0, th=.012, kind=0):
        """Ciocca pettinata dalla fascia fino al laccio della coda."""
        a = nz(un(bandp(az))); w = np.arccos(np.clip(a @ qT, -1, 1)); sd = nz(np.cross(a, qT)); P = []
        for t in (0, .28, .55, .80, 1): d = (a * np.sin((1 - t) * w) + qT * np.sin(t * w)) / np.sin(w) + sd * side * np.sin(np.pi * t); d = nz(d) * (k0 + lift * np.sin(np.pi * min(t * .9 + .08, 1)) ** .8 + .10 * t); P.append(W(*(S0 + d * RH)))
        L.append(dict(P=P, w=wd * K, t=th * K, out=ctr, prof='cap', kind=kind, nr=18))
    N_ = 11
    for i in range(N_): az = np.radians(-158 + 316 * i / (N_ - 1)); comb(az, .058 + .034 * (i % 2), .0325, U_(-.05, .05), th=.0135)
    for az, l, w_, sd in ((-40, .125, .0125, .10), (64, .125, .0125, .10), (-96, .118, .0125, -.09), (124, .115, .012, .08)): comb(np.radians(az), l, w_, sd, 1.02, .010)
    # nuca: corte, aderenti, a punta
    for i in range(11):
        t = i / 5 - 1; az = np.pi + t * 1.42; b = bandp(az); L.append(dict(P=[W(*(S0 + (b - S0) * 1.04)), W(b[0] * 1.02, b[1] * 1.00 + .002, b[2] - .026), W(b[0] * .92, b[1] * .90, b[2] - .052), W(b[0] * .80, b[1] * .78, b[2] - .074 - .012 * (i % 2))], w=.0165 * K, t=.008 * K, out=ctr, prof='nape', kind=4, nr=9))
    o.append(locks('chioma', L, 'head', 1.35, 3)); L = []
    B = lambda P, w, t=.0105, kind=1, tw=0., nr=20: L.append(dict(P=[W(*p) for p in P], w=w * K, t=t * K, out=ctr, prof='bang', kind=kind, nr=nr, tw=tw))
    # ciuffo a lame: nasce dalla riga a sinistra e taglia la fronte in diagonale; la ciocca color luna e' la firma del personaggio
    B([(.016, -.030, .129), (-.040, -.076, .121), (-.081, -.076, .070), (-.098, -.058, .010), (-.088, -.068, -.058)], .0225, .012); B([(.006, -.026, .129), (-.056, -.064, .116), (-.093, -.058, .060), (-.106, -.036, .004), (-.103, -.040, -.040)], .0170, .010)
    B([(.021, -.036, .130), (-.020, -.091, .123), (-.058, -.106, .076), (-.081, -.091, .018), (-.064, -.106, -.050)], .0205, .012, 3); B([(.017, -.036, .131), (-.030, -.088, .127), (-.070, -.097, .078), (-.094, -.078, .022), (-.086, -.084, -.014)], .0100, .008, 3)
    B([(.022, -.038, .131), (-.016, -.096, .121), (-.048, -.112, .082), (-.068, -.100, .044), (-.064, -.104, .012)], .0150, .010); B([(.026, -.042, .131), (.004, -.098, .126), (-.022, -.113, .104), (-.040, -.114, .084)], .0095, .008)
    B([(.031, -.034, .130), (.062, -.076, .118), (.087, -.075, .066), (.099, -.054, .006), (.088, -.068, -.050)], .0205, .012); B([(.031, -.040, .130), (.050, -.092, .116), (.070, -.098, .072), (.084, -.084, .034), (.080, -.088, .008)], .0135, .009); B([(.036, -.028, .129), (.076, -.058, .112), (.099, -.046, .058), (.107, -.028, .002), (.101, -.034, -.034)], .0150, .010)
    # ciocche davanti alle orecchie
    for s, k in ((-1, 1.0), (1, .88)):
        B([(s * .080, -.022, .056), (s * .099, -.032, .004), (s * .097, -.046, -.060 * k), (s * .103, -.060, -.118 * k)], .0130, .009); B([(s * .083, -.008, .046), (s * .104, -.012, -.004), (s * .105, -.012, -.044 * k), (s * .114, -.022, -.084 * k)], .0105, .008)
    o.append(locks('ciuffo', L, 'head', 1.7, 5)); L = []
    # coda alta a fiamma: ciocche lunghe al centro, piu' corte e aperte fuori
    P = [W(*p) for p in ((0, .090, .120), (0, .127, .166), (0, .190, .178), (0, .252, .120), (0, .274, .010), (0, .256, -.135), (0, .222, -.235))]
    PT = [nz(P[min(j + 1, 6)] - P[max(j - 1, 0)]) for j in range(7)]; PN = [np.cross(t, a_(1, 0, 0)) for t in PT]   # PN: verso l'esterno dell'arco
    PN = [n * np.sign(n @ a_(0, .6, .5) + 1e-6) for n in PN]
    for i in range(27):
        long_ = i < 11; mid = 11 <= i < 20; a = i * 2.39996 + (.3 if long_ else (.9 if mid else 1.6)); r = np.sqrt((i + .5) / 11) if long_ else (.92 if mid else 1.02); kl = U_(.84, 1.0) if long_ else (U_(.64, .84) if mid else U_(.52, .66)); sp = a_(.013, .034, .048, .052, .050, .046, .040) * K; fk = (.018 if long_ else (.036 if mid else .030)) * K; pts = []
        if not long_ and np.sin(a) < -.25: a = -a
        for j, p in enumerate(P): t = min(j / (6 * kl), 1); aa = a + .16 * j * (1 if i % 2 else -1); pts.append(p + (a_(1, 0, 0) * np.cos(aa) + PN[j] * np.sin(aa) * .82) * (r * sp[j] + fk * max(t - .45, 0) ** 2 / .30))
        c = curve(pts, 60)[:max(int(60 * kl), 16)]; n_ = PN[2]; L.append(dict(P=c[np.linspace(0, len(c) - 1, 8).astype(int)], w=(U_(.0215, .0280) if long_ else U_(.0165, .0225)) * K, t=.0115 * K, out=('d', nz(a_(np.cos(a), 0, 0) + n_ * np.sin(a) + a_(0, .30, .25))), prof='tail', kind=5 if i in (3, 14) else 2, nr=26 if long_ else 20, tw=U_(-.35, .35)))
    o.append(locks('coda', L, chain(C['capeHP'], 'head'), 1.25, 9)); return o


def p_fascia():
    o = []; g = G(W(-.10, -.12, -.02), W(.10, .13, .11), .0023); q = local(g); e = ell(q, S0, RH); pl = band_pl(q.y, q.z); an = np.arctan2(q.x, -(q.y - .012)); gr = np.minimum(np.abs(pl - .0055 - .0035 * np.sin(an * 4)), np.abs(pl + .006 - .003 * np.sin(an * 3 + 2)))
    o.append(sdf('band', 'hood', smax(shell(e, -.003, .0092 - .0030 * np.exp(-gr / .0012)), np.abs(pl) - .0175, .003) * K, g, 'head', 1700, 1.7, 1))
    # mezzaluna sulla fronte
    g = G(W(-.050, -.13, .015), W(.050, -.045, .115), .0015); q = local(g); e = ell(q, S0, RH); pl = band_pl(q.y, q.z); d = lune2(q.x, pl)
    o.append(sdf('luna', 'hood', smax(shell(e, .004, .0150 + np.clip(-d, 0, .006) * .55), d, .0014) * K, g, 'head', 1300, 2.4, 1))
    # laccio a tre giri
    g = G(W(-.05, .05, .07), W(.05, .20, .20), .0024); q = local(g); ax = nz(a_(0, .55, .80)); t = (q.x - T0[0]) * ax[0] + (q.y - T0[1]) * ax[1] + (q.z - T0[2]) * ax[2]; r = np.sqrt(np.maximum((q.x - T0[0]) ** 2 + (q.y - T0[1]) ** 2 + (q.z - T0[2]) ** 2 - t * t, 0)); d = None
    for i in range(3): c = np.sqrt((r - .0230) ** 2 + (t - .006 - .0125 * i - .10 * q.x) ** 2) - .0078; d = c if d is None else np.minimum(d, c)
    o.append(sdf('laccio', 'hood', np.minimum(d, np.maximum(r - .024, np.abs(t - .018) - .018)) * K, g, 'head', 900, 1.3))
    g = G(W(-.05, .08, -.03), W(.05, .16, .05), .0024); q = local(g); o.append(sdf('nodo', 'hood', smin(ell(q.mirror(), (.018, .121, .011), (.021, .013, .016), rot(0, 25)), ell(q, (0, .124, .010), (.010, .014, .013)), .003) * K, g, 'head', 500, 1.2))
    o.append(strip('ribA', 'hood', C['capeHA'], 'head', .018, .034, (.86, .96, 1.10), 5, 16, .006, fold=.012, nf=1.5)); o.append(strip('ribB', 'hood', C['capeHB'], 'head', .017, .031, (1.10, .96, .82), 5, 15, .006, fold=.012, nf=1.5, ph=2)); return o


# ================================================================ SCIARPA DI NOTTE
_ZP = [Z(z) for z in (1.08, 1.12, 1.16, 1.20, 1.24, 1.28, 1.32, 1.36, 1.40, 1.44, 1.48, 1.54)]
_YC = Pchip(_ZP, [-.105, -.105, -.105, -.108, -.112, -.117, -.122, -.1255, -.1255, -.119, -.101, -.06])   # sporgenza del torace al centro, vestito
_YL = Pchip(_ZP, [.056, .054, .050, .037, .028, .0215, .0165, .013, .0135, .017, .022, .03])   # quanto rientra a 12 cm di lato
def busto(q):
    """Corpo con torace piatto e squadrato: davanti il profilo scende dritto dalle clavicole alla vita, senza pettorali tondi."""
    B = HM.body(slim(q), False); z = np.clip(q.z, _ZP[0], _ZP[-1]); ax = np.abs(q.x); y = _YC(z) + _YL(z) * (ax / .12) ** 2.2 + .0225
    m = (1 - sm(ax, .112, .165)) * sm(q.z, Z(1.13), Z(1.22)) * (1 - sm(q.z, Z(1.43), Z(1.50))) * (1 - sm(q.y, -.055, -.02)); return B * (1 - m) + (y - q.y) * .93 * m
def torso(x, y, z): q = cp(Grid.__new__(Grid), x=x, y=y, z=z); return busto(q) - .0225   # torso vestito
def torso_z(x, y):
    """Quota della spalla sotto un punto: li' si appoggia l'orlo."""
    z = np.linspace(Z(1.25), Z(1.60), 141); return np.where(torso(x[..., None] * np.ones(141), y[..., None] * np.ones(141), z * np.ones(x.shape + (1,))) < 0, z, 0).max(-1)
KNOT = a_(.088, .158, Z(1.496))
def giro(k, prof, w, nu=97, nv=29, thick=.010, off=.007):
    """Giro di sciarpa: striscia di stoffa bombata che posa sul corpo e converge nel nodo. prof(th, s) -> punti (nu, nv, 3)."""
    u, s = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv), indexing='ij'); th = TK - 2 * np.pi * (1 - u); p = prof(th, s); e = 1e-3
    for i in range(10):   # fuori dal corpo, poi si liscia: la stoffa si tende da spalla a spalla
        d = torso(*np.moveaxis(p, -1, 0)); g_ = nz(np.stack([torso(*np.moveaxis(p + a_(*(np.eye(3)[c] * e)), -1, 0)) - d for c in range(3)], -1)); p = p + g_ * np.clip(off - d, 0, .02)[..., None]
        if i < 8: p[1:-1] = .25 * p[:-2] + .5 * p[1:-1] + .25 * p[2:]; p[:, 1:-1] = .25 * p[:, :-2] + .5 * p[:, 1:-1] + .25 * p[:, 2:]
    Q = np.clip(np.minimum(u, 1 - u) / .15, 0, 1); Q = Q * Q * (3 - 2 * Q); wd = np.linalg.norm(np.diff(p, axis=1), axis=-1).sum(1)[:, None]; N = nz(np.cross(np.gradient(p, axis=0), np.gradient(p, axis=1))); O_ = np.stack([np.sin(th), -np.cos(th), th * 0 + .3], -1); N = N * np.sign((N * O_).sum(-1).mean()); h, _, _ = pieghe(k, th, s); p = p + N * ((h + .004 * np.clip(1 - np.minimum(s, 1 - s) / .05, 0, 1)) * (.35 + .65 * Q))[..., None]
    c = KNOT + a_(0, 0, .034) * (.5 - s)[..., None]; p = c + (p - c) * Q[..., None]; v, q, at, uu = slab(p, thick, np.stack([u.ravel(), ((1 - s) * wd).ravel(), s.ravel()], 1), O_); return part(k, 'cape', v, q, w, at, 1.45, uvc=uu)


def p_sciarpa():
    c = np.cos; zh = HC[2]
    def basso(t, s):   # nasce stretto al collo, scende su spalle e petto
        f = np.clip(.5 + .5 * c(t + .30), 0, 1); r0, r1 = .074, .150 + .022 * np.sin(t) ** 2 - .004 * f; cy = .006; z0 = Z(1.540) - .016 * c(t); z1 = np.maximum(Z(1.462) - .094 * f ** 1.6, torso_z(r1 * np.sin(t), cy - r1 * c(t)) + .004); b = .017 * np.sin(np.pi * s ** .85); r = r0 + (r1 - r0) * s ** .92 + b * .75; z = z0 + (z1 - z0) * s ** 1.12 + b * .65; return np.stack([r * np.sin(t), cy - r * c(t), z], -1)
    def alto(t, s):    # accoglie il mento, si ripiega sotto
        X, Y = np.interp(s, [0, .22, .55, .82, 1], [.095, .109, .121, .119, .100]), np.interp(s, [0, .22, .55, .82, 1], [.121, .132, .140, .137, .116]); r = X * Y / np.sqrt((Y * np.sin(t)) ** 2 + (X * c(t)) ** 2); z0 = zh - .093 * K - .014 * K * c(t) + .012 * np.sin(t); R1 = r[:, -1:] + .004; q = posato(t[:, :1], R1) + .007; z1 = np.maximum(Z(1.505) - .024 * (.5 + .5 * c(t)) + .010 * np.sin(t - .3), q); return np.stack([r * np.sin(t), -.006 - r * c(t), z0 + (z1 - z0) * s], -1)
    S_ = np.linspace(0, 1, 60)[None]
    def posato(t, R):   # quota del giro basso sotto un raggio: il giro alto ci si appoggia sopra
        p = basso(np.repeat(t, 60, 1), np.repeat(S_, len(t), 0)); r = np.hypot(p[..., 0], p[..., 1] + .006); return np.array([np.interp(R[i, 0], r[i], p[i, :, 2]) for i in range(len(t))])[:, None]
    o = [giro('gir1', basso, (['chest', 'neck', 'clav_l', 'clav_r'], .05)), giro('gir2', alto, (['chest', 'neck'], .06))]
    g = G((.0, .07, Z(1.40)), (.18, .23, Z(1.57)), .0034); c = KNOT; o.append(sdf('scnodo', 'cape', smin(ell(g, c, (.040, .030, .032), rot(0, 20, 15)), ell(g, c + (-.03, .004, -.012), (.026, .024, .026)), .010) - .006 * (1 - np.abs(((g.x * 14 + g.z * 34) % 1) * 2 - 1) ** 2), g, 'chest', 600, 1.1))
    o.append(strip('scA', 'cape', C['capeSL'], 'chest', .046, .112, (.86, .90, 1.0, 1.10, 1.02, .90), 15, 30, .008, fold=.026, nf=3.2, wp=.75, uvk=1.25)); o.append(strip('scB', 'cape', C['capeSR'], 'chest', .040, .092, (.94, 1.08, 1.0, .88, .80), 13, 26, .008, fold=.024, nf=3, ph=2, wp=.75, uvk=1.25)); return o


# ================================================================ BUSTO
def p_busto():
    o = []; g = G((-.26, -.19, Z(.93)), (.26, .20, Z(1.57)), .0042); s = slim(g); B = busto(g); hl = hole(g.mirror()); st = smin(B, ell(s, (0, 0, Z(1.18)), (.114, .090, .15)), .03); fr = g.y < 0; S1, S2 = s1(g.x, g.z), s2(g.x, g.z)
    q = (g.z * 27 + np.abs(g.x) * 5.0) % 1; sp = np.abs(g.x) > .095; o.append(sdf('fasce', 'body', np.maximum(np.maximum(B - .002 - .0045 * q * ~sp, np.where(sp, -.01, g.y)), np.abs(g.z - Z(1.30)) - .19), g, ['spine', 'chest', 'clav_l', 'clav_r'], 2200, 1.0))   # sotto la giacca: chiude anche il giro manica
    lay = np.where(S1 > 0, .0050, 0) + .0065 * np.where(S1 > 0, S1 < .029, (S2 > 0) & (S2 < .029)); lay = np.where(fr, lay, .003); fl = 0
    for q_, m_ in giacca(g.x, g.y, g.z): fl = fl + crease(q_, .017, .0068, .42) * m_
    j = shell(st, .001, .0165 + lay) + fl * .9 * np.where(fr & (S1 > 0) & (S1 < .031), 0, 1); j = smax(j, -hl, .005); j = np.where(fr, smax(j, -np.maximum(S1, S2), .002), j); j = np.maximum(j, Z(.955) - g.z); j = smax(j, -ell(g.mirror(), SHO + (.004, 0, -.004) + OUT * .004, (.081, .081, .081)), .004)   # la giacca finisce dentro la cupola dello spallaccio
    o.append(sdf('jacket', 'armor', smax(j, -ell(g, (0, 0, Z(1.585)), (.10, .11, .08)), .005), g, ['pelvis', 'spine', 'chest', 'clav_l', 'clav_r'], 5200, 1.35))
    # obi a due giri con cordone, nodo e luna spezzata
    g = G((-.23, -.20, Z(.92)), (.23, .20, Z(1.14)), .0034); s = slim(g); B = smin(HM.body(s, False), ell(s, (0, 0, Z(1.03)), (.142, .104, .13)), .03); sh = None; th = np.arctan2(g.x, -g.y)
    for i, (z, tl, wd) in enumerate(OBI): zz = g.z - z - tl * g.x; gv = np.minimum(np.abs(zz - .012 - .005 * np.sin(th * 2 + i)), np.abs(zz + .011 - .006 * np.sin(th * 1.6 + 2 + i))); d = smax(shell(B, 0, .024 + .007 * i + .007 * np.sqrt(np.clip(1 - (zz / wd) ** 2, 0, 1)) - .0042 * np.exp(-gv / .0016)), np.abs(zz) - wd, .005); sh = d if sh is None else np.minimum(sh, d)
    o.append(sdf('obi', 'armor', sh, g, ['pelvis', 'spine'], 2600, 1.4, 1)); zc = g.z - Z(1.036) - .02 * g.x; o.append(sdf('cordone', 'armor', np.sqrt((B - .0345) ** 2 + zc ** 2) - .0075 - .0016 * np.sin(th * 46 + zc * 420), g, ['pelvis', 'spine'], 1500, 1.4, 1))
    c = a_(.088, -.128, Z(1.022)); Rm = rot(0, 0, 32); o.append(sdf('nodob', 'armor', smin(ell(g, c, (.033, .026, .028), Rm), ell(g, c + (.006, .002, -.028), (.022, .019, .024), Rm), .006) - .004 * (1 - np.abs(((g.x * 16 - g.z * 26) % 1) * 2 - 1) ** 2), g, 'pelvis', 700, 1.3))
    g = G((-.085, -.215, Z(.95)), (.050, -.11, Z(1.115)), .0024); c = a_(-.018, -.167, Z(1.036)); q = g.xf(c, rot(0, 0, -6)); d = np.maximum(np.hypot(q.x, q.z) - .036, .0285 - np.hypot(q.x - .004, q.z - .0095)); d = np.maximum(d, .0022 - np.abs(q.x - .014 - .004 * np.sin(q.z * 500) + q.z * .3)); o.append(sdf('fibbia', 'armor', smax(d, np.abs(q.y) - .0065, .002), g, 'pelvis', 800, 1.6, 1)); return o


def p_code():
    o = [strip('sashA', 'armor', C['capeTA'], 'pelvis', .032, .058, (.84, .92, 1.04, 1.12), 9, 16, .007, fold=.016, nf=2, uvk=1.2), strip('sashB', 'armor', C['capeTB'], 'pelvis', .028, .050, (1.12, 1.0, .88), 7, 14, .007, fold=.014, nf=2, ph=1.5, uvk=1.2)]
    # code del cappotto: taglio a lama, la luna sull'emblema si spezza quando si separano. dal lato interno verso l'esterno
    BL = (.74, .82, .90, .97, 1.05, 1.13, 1.05); o.append(strip('tcapeBL', 'cape', C['capeBL'], 'pelvis', .084, .140, BL[::-1], 15, 24, .009, fold=.016, nf=2.6, curl=.022, off=(0, -.010, .02), uvk=1.1, side=-.02)); o.append(strip('tcapeBR', 'cape', C['capeBR'], 'pelvis', .122, .196, (.80, .92, 1.04, 1.13, 1.05, .95, .85), 21, 26, .009, fold=.012, nf=3, curl=.034, off=(0, .004, .02), uvk=1.35, side=.01))
    o.append(strip('tcapeL', 'cape', C['capeL'], 'pelvis', .092, .134, (.80, .92, 1.10, .96), 13, 18, .009, fold=.018, nf=2.6, curl=.024, off=(-.012, -.006, .02), uvk=1.1)); o.append(strip('tcapeR', 'cape', C['capeR'], 'pelvis', .092, .134, (.96, 1.10, .92, .80), 13, 18, .009, fold=.018, nf=2.6, curl=.024, ph=3, off=(.012, -.006, .02), uvk=1.1))
    o.append(strip('front', 'armor', ['flapF0', 'flapF1'], 'pelvis', .056, .078, (.86, .96, 1.08, .96, .86), 11, 18, .008, fold=.007, nf=2, curl=.012, off=(0, -.010, .015), uvk=1.35)); return o


# ================================================================ SPALLACCIO A MEZZELUNE
def lune3(c0, t0, L, inn, R0, R1, PH, lift, flare, th=.009, ua=-1., ub=1., nu=31, nv=7, id=0, cut=(0, 0), sh=(0, 0), up=0.):
    s = np.linspace(0, 1, nv); zg = .030 * np.sign(np.sin(s * 14)) * np.abs(np.sin(s * 14)) ** .6; a = ua + zg * cut[0]; b = ub + zg * cut[1]; f = np.linspace(0, 1, nu)[:, None]; u = np.clip(a[None] * (1 - f) + b[None] * f, -1, 1); S = np.broadcast_to(s[None], u.shape); c = np.cos(u * np.pi / 2); lo = L * np.maximum(c, 0) ** .80 + .003; hi = L * inn * np.maximum(c, 0) ** 1.4 - .003 * 0
    lift = lift * np.where(u < 0, .30, 1.); flare = flare * np.where(u < 0, .15, 1.); t = t0 - lift * np.abs(u) ** 2.2 + hi + (lo - hi) * S + sh[0]; ph = np.radians(PH) * u + np.radians(up); R = R0 + (R1 - R0) * S * np.sqrt(np.maximum(c, 0)) + flare * np.abs(u) ** 3.2 + sh[1] + .006 * np.exp(-((S - .42) / .16) ** 2) * np.sqrt(np.maximum(c, 0)); p = c0 + AX * t[..., None] + (OUT * np.cos(ph)[..., None] + FW * np.sin(ph)[..., None]) * R[..., None]
    return slab(p, th * (.45 + .55 * np.maximum(c, 0)), np.stack([u.ravel(), S.ravel(), np.full(u.size, id + (lo - hi).ravel() * 5)], 1), p - c0 - AX * ((p - c0) @ AX)[..., None])


def p_spalle():
    c0 = SHO + (.004, 0, -.004); o = []; Wt = lambda w: (lambda v: {f'clav_{w}': np.full(len(v), .42), f'uarm_{w}': np.full(len(v), .58)})
    M = dict(t0=.004, L=.098, inn=.16, R0=.095, R1=.120, PH=122, lift=.098, flare=.050, th=.011, id=0)
    L = [lune3(c0, **M, ua=-1, ub=1, nu=45), lune3(c0, .060, .066, .06, .090, .106, 100, .024, .008, id=1, nu=29), lune3(c0, .104, .052, .06, .083, .097, 88, .016, .006, id=2, nu=25)]
    v, q, a, uu = merge(L); o.append(part('lune_l', 'pauldron', v, q, Wt('l'), a, 1.5, uvc=uu)); L = [lune3(c0, .012, .070, .06, .092, .108, 100, .024, .010, id=1, nu=27), lune3(c0, .060, .054, .06, .084, .098, 88, .016, .006, id=2, nu=25)]; v, q, a, uu = merge(L); o.append(part('lune_r', 'pauldron', v * (-1, 1, 1), q[:, ::-1], Wt('r'), a, 1.4, uvc=uu[:, ::-1]))
    g = G((.085, -.13, Z(1.36)), (.34, .15, Z(1.63)), .0034); ta = (g.x - c0[0]) * AX[0] + (g.y - c0[1]) * AX[1] + (g.z - c0[2]) * AX[2]; e = ell(g, c0 + OUT * .004, (.093, .093, .093)); ra = np.sqrt(np.maximum((g.x - c0[0]) ** 2 + (g.y - c0[1]) ** 2 + (g.z - c0[2]) ** 2 - ta ** 2, 0)); d = smax(smax(shell(e, -.004, .0055 + .0045 * (np.abs(ta + .064) < .007)), ta - .034, .004), -ta - .072, .004); d = np.maximum(d, .10 - g.x)
    v = both([('cupola', 'pauldron', d, g, 'uarm_l', 1500, 1.4)])
    for p in v: w = p['n'][-1]; p['wb'] = [f'clav_{w}', f'uarm_{w}']; p['w'] = np.tile(np.array([[.42, .58]], F), (len(p['v']), 1))
    return o + v


# ================================================================ BRACCIA
def r_a(g): tt = HM.arm_t(g); D = Rw - E; return (g.x - (E[0] + D[0] * tt)) * OUT[0] + (g.z - (E[2] + D[2] * tt)) * OUT[2], -(g.y - (E[1] + D[1] * tt))
def p_braccia():
    g = G((.11, -.12, Z(1.17)), (.46, .14, Z(1.555)), .0036); D = nz(E - SHO); M = lambda t: SHO * (1 - t) + E * t; d = smin(ell(g, SHO + (.012, 0, -.018), (.074, .066, .078)), cone(g, SHO, E, .046, .035), .03); d = smin(d, ell(g, M(.50) + (0, -.021, 0), (.041, .043, .066), look(D)), .009); d = smin(d, ell(g, M(.44) + (0, .024, 0), (.037, .040, .086), look(D)), .009); d = smin(d, cone(g, M(.98), E + (Rw - E) * .3, .036, .044), .014)
    al = (g.x - SHO[0]) * AX[0] + (g.y - SHO[1]) * AX[1] + (g.z - SHO[2]) * AX[2]; L = [('arm', 'body', np.maximum(d, .125 - g.x), g, ['clav_l', 'uarm_l', 'farm_l'], 1900, 1.5), ('manica', 'armor', np.maximum(np.maximum(shell(d, -.002, .0100 + .0030 * (al > .070)), al - .086 - .20 * g.y), .100 - g.x), g, ['clav_l', 'uarm_l'], 900, 1.1)]
    L.append(('fascetta', 'gloves', np.maximum(shell(d, .0, .0095 - .002 * (np.abs(np.abs(al - .205 - .10 * (g.y - .01)) - .006) < .002)), np.abs(al - .205 - .10 * (g.y - .01)) - .0145), g, 'uarm_l', 480, 1.3))
    g = G((.26, -.13, Z(.95)), (.62, .13, Z(1.36)), .0032); tt, an = farm(g); D = Rw - E; fa = smin(cone(g, E, Rw, .041, .031), ell(g, E * .72 + Rw * .28, (.050, .046, .088), look(D)), .02); s = (tt * 5.6 + an / 6.2832) % 1
    bn = np.maximum(shell(fa, -.010, .0020 + .0080 * s), np.maximum(tt - 1.02, -.08 - tt)); L.append(('bende', 'gloves', bn, g, ['uarm_l', 'farm_l', 'hand_l'], 2400, 1.5)); pd, pe, pv, _, _ = plate_arm(g); br = smax(np.maximum(pd, .004 - fa), -pe, .0025); L.append(('bracciale', 'gloves', br, g, 'farm_l', 1900, 1.8, 1, 1)); un = np.minimum(bn, br)
    for i, t_ in enumerate((.34, .80)): bk = np.abs(np.hypot(r_a(g)[1] - .030, (tt - t_) * .267) - .0105) - .0028; L.append((f'cinta{i}', 'gloves', np.minimum(np.maximum(shell(un, -.004, .0052), np.abs(tt - t_) * .267 - .0085), np.maximum(shell(un, .0, .0085), bk)), g, 'farm_l', 760, 1.3, 1, 1))
    L.append(('polso', 'gloves', np.maximum(shell(fa, .004, .0185 - .003 * (np.abs(tt - 1.0) * .267 < .002)), np.abs(tt - 1.0) * .267 - .0135), g, ['farm_l', 'hand_l'], 480, 1.2))
    return both(L) + MN.scolpisci()


# ================================================================ GAMBE
def thigh(m): return U(cone(m, HJ + (.018, .004, -.02), KN + (.012, .004, .17), .104, .100), cone(m, KN + (.012, .004, .17), KN + (.0, .006, -.015), .100, .060), ell(m, (0, .010, Z(.965)), (.150, .114, .095)), k=.045)
def p_gambe():
    l = G((-.26, -.20, .42), (.26, .21, Z(1.02)), .0042); m = l.mirror(); d = thigh(m); la = np.arctan2(m.x - KN[0], -l.y); f = 0
    for z0, s, w, a0 in PF: q = l.z - z0 - s * .060 * np.sin(la + z0 * 9 * np.sign(s)); f = f + crease(q, w, .0185, .15) * np.clip(.30 + np.cos(la - a0), 0, 1) ** .7
    o = [sdf('pants', 'pants', np.maximum(smax(d + .004 - .010 * bump(l.z, .640, .05) + f, l.z - Z(1.0), .004), .475 - l.z), l, (['pelvis', 'thigh_l', 'thigh_r', 'shin_l', 'shin_r'], .026), 6200, 1.15)]
    g = G((-.26, -.13, .64), (-.05, .13, .93), .0034); m = g.mirror(); dd = thigh(m); st = np.minimum(np.abs(g.z - .835 - .1 * g.y), np.abs(g.z - .755 - .1 * g.y)); o.append(sdf('cinghie', 'pants', np.maximum(shell(dd, -.004, .0150 - .002 * (np.abs(st - .0072) < .0016)), st - .0115), g, 'thigh_r', 1000, 1.1, 1))
    b = smin(box(g, (-.226, -.004, .795), (.018, .042, .052), .006, rot(0, 4)), box(g, (-.229, -.004, .828), (.021, .046, .021), .006, rot(0, 4)), .002); o.append(sdf('borsa', 'pants', b, g, 'thigh_r', 520, 1.4, 1)); return o


def p_stivali():
    l = G((.02, -.250, -.012), (.21, .14, .67), .0033); la = leg_a(l.x, l.y, l.z); leg = cone(l, KN + (0, .008, -.02), AN + (0, .004, .04), .060, .039); leg = smin(leg, ell(l, KN * .70 + AN * .30 + (.003, .026, 0), (.054, .057, .125)), .03)
    fo = cone(l, AN + (0, .034, -.042), TO + (0, .010, .004), .046, .036); fo = smin(fo, cone(l, TO + (-.002, .02, .010), TO + (.000, -.072, -.002), .040, .021, ((0, 0, 1), .78)), .025); fo = smin(fo, cone(l, AN + (0, .0, .05), TO + (0, .05, .032), .042, .028), .03); fo = smax(fo, -(l.z - .003), .004); sx = l.x - TO[0] + .012 + .12 * (l.y + .1); fo = smax(fo, -np.maximum(np.abs(sx) - .0024, l.y + .128), .003); bo = smin(leg, fo, .025)
    s = (l.z / .060 + la / 6.2832) % 1; cr = np.minimum(np.abs(l.z - .062 - .55 * (l.y + .02)), np.abs(l.z - .088 + .35 * (l.y + .02))); b2 = bo - np.where(l.z > .135, .0085 * (1 - s), 0) - .0060 * np.clip(1 - (cr / .0065) ** 2, 0, 1) * (l.z < .13) * (l.y > -.15); b3 = np.maximum(b2, l.z - .50); L = [('stivale', 'boots', b3, l, (['shin_l', 'foot_l'], .02), 3800, 1.3)]
    L.append(('suola', 'boots', np.maximum(np.maximum(smax(fo - .0062, .0 - l.z, .003), -fo - .012), l.z - .017), l, 'foot_l', 480, .8)); pd, pe, pv, _ = plate_leg(l.x, l.y, l.z); sc = np.maximum(smax(np.maximum(pd, .003 - leg), -pe, .0025), .100 - l.z); L.append(('schiniere', 'boots', sc, l, 'shin_l', 2400, 1.7, 1, 1)); un = np.minimum(b3, sc)
    for i, z_ in enumerate((.215, .415)): zz = l.z - z_ - .06 * l.y; bk = np.abs(np.hypot(l.y - .010, zz) - .0125) - .0030; L.append((f'cintag{i}', 'boots', np.minimum(np.maximum(shell(un, -.004, .0055), np.abs(zz) - .0095), np.maximum(np.maximum(shell(un, .0, .0090), bk), KN[0] - l.x)), l, 'shin_l', 820, 1.2, 1, 1))
    # ginocchiera a mezzaluna, corna in su
    c = KN + (0, 0, .022); e = ell(l, c + (0, .012, 0), (.066, .078, .080)); xx = la * .066; zz = l.z - c[2]; d = np.maximum(np.hypot(xx, zz - .020) - .070, .0545 - np.hypot(xx, zz - .052)); L.append(('ginocchio', 'boots', smax(shell(e, .002, .0170 + np.clip(-d, 0, .010) * .7), np.maximum(d, l.y - .02), .002), l, (['thigh_l', 'shin_l'], .04), 1500, 1.7))
    return both(L)


JOBS = [p_testa, p_capelli, p_fascia, p_sciarpa, p_busto, p_code, p_spalle, p_braccia, p_gambe, p_stivali]
def run(i): t = time.time(); r = [x for x in JOBS[i]() if x is not None]; return i, r, time.time() - t
if __name__ == '__main__':
    t = time.time(); only = [a for a in sys.argv[1:] if not a.startswith('-')]; f = os.path.join(H_, 'cache', next((a[4:] for a in sys.argv if a.startswith('--f=')), 'assassin_geo') + '.pkl'); os.makedirs(os.path.dirname(f), exist_ok=True); R = {}
    ids = [i for i, j in enumerate(JOBS) if not only or j.__name__[2:] in only]
    if only and os.path.exists(f): R = pickle.load(open(f, 'rb'))['R']
    with Pool(min(6, len(ids))) as p:
        for i, r, dt in p.imap_unordered(run, ids): R[i] = r; print(f'{JOBS[i].__name__} {dt:.1f}s', [(x['n'], len(x['f'])) for x in r])
    for r in R.values():
        for x in r:
            if x['n'] in ('luna', 'fibbia'): x['ow'] = punte(x['v'], x['N']).astype(F)
    import json; json.dump(MN.aperture(), open(os.path.join(H_, '..', 'game', 'data', 'mano.json'), 'w'), separators=(',', ':'))
    pickle.dump(dict(R=R, bones=Bn, posa=POSA, opt=dict(tieni=('fasce', 'jacket', 'arm_l', 'arm_r', 'manica_l', 'manica_r', 'hand_l', 'hand_r', 'dita_l', 'dita_r'))), open(f, 'wb')); print('## triangoli', sum(len(x['f']) for r in R.values() for x in r), f'{time.time()-t:.0f}s')
