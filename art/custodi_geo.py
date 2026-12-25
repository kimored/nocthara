"""I tre custodi di Nocthara. Vhorgast: re d'ossa con corona di candele e cuore di fiamma. Maelkor: una cella al posto della testa. Nyxara: quattro braccia, l'eclissi per aureola.
Si costruiscono come i mostri: bash mostro.sh boss_king boss_jailer boss_oracle"""
from mostri_geo import *; from armi_geo import anello
M3 = lambda *a: np.asarray(rot(*a), float)
Y1 = lambda n: {n: 1.}


# ================================================================ attrezzi comuni
def fuoco(p, h, r, sd=0, k=0, m=8, nr=10):
    """Fiamma a goccia con la punta che frusta. attr = (avanzamento, angolo, k, 0)."""
    p = a_(*p); a = sd * 2.1; b = a_(np.sin(a), np.cos(a * .8), 0); s = np.linspace(0, 1, 5); P = [p + a_(0, 0, h * t) + b * h * .15 * np.sin(t * 4.2 + sd) * t for t in s]; return tubo(P, [r * .35, r * .92, r, r * .74, r * .40, r * .16, r * .02], m, nr, k=k)


def sulla(campo, P, n, off=0.):
    """Punti di una spezzata appoggiati a una superficie: campo(x, y, z) -> distanza."""
    c = curve(P, n)
    for _ in range(14):
        d = campo(*c.T); g_ = nz(np.stack([campo(*(c + np.eye(3)[k] * 2e-3).T) - d for k in range(3)], -1)); c = c + g_ * np.clip(off - d, -.05, .05)[:, None]
    return c


def ciuffi(n, C_, r, file, w, sd=1, nr=5, uvk=1., k=0):
    """Bordo di pelliccia: rotolo di base e ciuffi a lama in file sfalsate. C_(t) -> (punto, fuori, giu'); file = [(angolo sul rotolo, quanti, lunghezza, mezza larghezza, spessore)]."""
    R_ = np.random.default_rng(sd); T = np.linspace(0, 1, 30); O = [tubo([C_(t)[0] for t in T], [r * .55, r * .95, r, r, r, r * .95, r * .55], 8, None, k=9)]
    for ph, q, L, wd, th in file:
        for i in range(q):
            t = np.clip((i + .5 + .35 * (R_.random() - .5) + .25 * (ph > 0)) / q, .01, .99); p, o, g = C_(t); a = np.radians(ph + 14 * (R_.random() - .5)); e = o * np.cos(a) - g * np.sin(a); b = p + e * r * .72; l = L * (.80 + .45 * R_.random()); d = nz(e * .55 + o * .35 + g * (.55 + .25 * np.cos(a))); la = np.cross(o, g) * (.36 * (R_.random() - .5)); v, f, at, u = lock([b - e * r * .30, b + e * l * .16 + d * l * .22, b + e * l * .20 + (d + la) * l * .62, b + e * l * .14 + (d + la * 1.8) * l], wd, th, ('v', e), 'tail', nr); at[:, 2] = k + .02 + .9 * R_.random(); O.append((v, f, at, u))
    x = 0; Q = []
    for v, f, a, u in O: u = u - u.reshape(-1, 2).min(0); Q.append((v, f, a, u + (x, 0))); x += u[..., 0].max() + .004
    v, f, a, u = merge(Q); s = a[:, 0]; return part(n, 'body', v, f, w, a, uvk, uvc=u, ow=np.where(a[:, 2] > 8, 1, .30 + .70 * np.clip((1 - s) / .5, 0, 1)))


def coppa(B, k, x0, fal=((.040, 1.0), (.092, .90)), vox=.0075, dc=(.030, 0, .006)):
    """Spallaccio a falde sul lato sinistro: (griglia, campo, centro)."""
    c = B.S + a_(*dc) * k; g = G(c + a_(-.17, -.18, -.21) * k, c + a_(.25, .18, .18) * k, vox); al = ((g.x - c[0]) * B.AX[0] + (g.y - c[1]) * B.AX[1] + (g.z - c[2]) * B.AX[2]) / k; d = None
    for i, (a0, s_) in enumerate(fal):
        e = ell(g, c + B.AX * (.030 * i * k), a_(.134, .136, .116) * s_ * k, rot(0, 38)); x = smax(shell(e, -.004 * k, .0070 * k), np.maximum(al - a0, -al + (.0 if i else -9)) * k, .004 * k); x = np.minimum(x, smax(shell(e, -.003 * k, .0135 * k), (np.abs(al - a0 + .010) - .0105) * k, .003 * k)); d = x if d is None else np.minimum(d, x)
    return g, smax(d, x0 - g.x, .004), c


_T = {}
def teschietto(tris=760):
    """Un teschio solo, scolpito una volta: si posa con posa()."""
    if tris not in _T: g = G((-.10, -.125, -.135), (.10, .13, .14), .0044); _T[tris] = sculpt(np.minimum(teschio(g), mandibola(g, .006)), g, tris, 1, 2)
    return _T[tris]
def posa(n, r, c, R, s, w, uvk=1., grp='body'):
    v, f, N, hi = r; m = lambda a: a @ np.asarray(R, float).T; return part(n, grp, m(v) * s + c, f, w if isinstance(w, str) else {b: np.full(len(v), x) for b, x in w.items()}, None, uvk, m(N), (m(hi[0]) * s + c, m(hi[1]), hi[2] / s))
def mezzo(p, a='clav_l', b='uarm_l', t=.5): p['wb'] = [a, b]; p['w'] = np.tile(np.array([[t, 1 - t]], F), (len(p['v']), 1)); return p


# ================================================================ VHORGAST
def re_testa(R):
    B = R['B']; K = B.K; o = testa_ossa(B, .010, (3200, 1300, 200)); W = B.W; ey = .016
    # calotta di cera, candele sulla volta e colate che scavalcano la corona
    CA_ = [((.004, .022, .118), .0165, .070), ((-.040, .034, .104), .0125, .046), ((.044, .018, .102), .0120, .038), ((.018, .062, .100), .0110, .052), ((-.022, -.014, .114), .0105, .030)]; g = G(W(-.125, -.140, -.06), W(.125, .150, .225), .0080); q = B.loc(g)
    w = colata(q, cranio(q), .078, [(-.95, .070, .17), (-.42, .034, .15), (.38, .058, .15), (.92, .034, .20), (1.50, .092, .20), (2.20, .060, .22), (2.95, .110, .26), (-2.45, .070, .24), (-1.65, .105, .20)], .0105)
    for i, (p, r, h) in enumerate(CA_): w = smin(w, candela(q, p, r, h, i * 2.3 + 1), .008)
    o.append(sdf('cera', 'body', w * K, g, 'head', 2600, 1.2)); L = [fuoco(W(p[0], p[1], p[2] + h - .004), .062 * K * (1.15 if i == 0 else .82 + .06 * i), .0155 * K * (1.12 if i == 0 else .88), i, m=7, nr=8) for i, (p, r, h) in enumerate(CA_)]
    # corona: fascia svasata, costole ricurve, candele tra le punte, l'eclissi sulla fronte
    c = W(0, ey, 0); rx, ry, z0, h = .0880 * K, .1050 * K, .052, .042; F_ = lambda a, v, k=0.: a_(np.sin(a) * (rx + (.012 * v + k) * K), c[1] - np.cos(a) * (ry + (.012 * v + k) * K), c[2] + (z0 + h * v + .014 * np.cos(a)) * K); C_ = []; T = np.linspace(-np.pi, np.pi, 57)
    u, s = np.meshgrid(T, np.linspace(0, 1, 5), indexing='ij'); p = np.stack([np.stack([F_(a, v) for v in np.linspace(0, 1, 5)]) for a in T]); O_ = np.stack([np.sin(u), -np.cos(u), 0 * u], -1); C_.append(slab(p, .0100 * K, np.stack([(u / np.pi).ravel(), ((1 - s) * h * K).ravel(), s.ravel() + 0], 1), O_)); C_[-1][2][:, 3] += 2
    for v, r in ((0, .0070), (1, .0060)): C_.append(tubo([F_(a, v) for a in np.linspace(-np.pi, np.pi, 57)], [r * K] * 57, 5, None, k=0, chiuso=True))
    for i, a in enumerate(np.radians([-150, -112, -74, -37, 37, 74, 112, 150])): e = a_(np.sin(a), -np.cos(a), 0); q0 = F_(a, .8); l = (.108 if abs(a) < 1 else .092 if abs(a) < 1.6 else .076) * K; C_.append(tubo([q0 - a_(0, 0, .010 * K), q0 + e * .034 * K + a_(0, 0, l * .42), q0 + e * .026 * K + a_(0, 0, l * .80), q0 - e * .012 * K + a_(0, 0, l * 1.18)], [.0095 * K, .0125 * K, .0098 * K, .0010 * K], 7, 8, k=1)); C_.append(tornio(F_(a, 1), e * .30 + a_(0, 0, 1), [(.0001, -.010 * K), (.0150 * K, -.006 * K), (.0165 * K, .004 * K), (.0120 * K, .014 * K), (.0001, .016 * K)], 8, k=0))
    o.append(pezzi('corona', 'body', C_, 'head', 1.0)); CB = [(a, .036 + .010 * rnd(i, 3)) for i, a in enumerate(np.radians([-131, -93, -56, 56, 93, 131, 180]))]; g = G(W(-.135, -.135, .045), W(.135, .165, .160), .0080); d = None
    for i, (a, h_) in enumerate(CB): p = (F_(a, 1, .001) - B.HC) / K; e = candela(B.loc(g), p - a_(0, 0, .004), .0125, h_, i * 1.7); d = e if d is None else np.minimum(d, e); L.append(fuoco(F_(a, 1, .001) + a_(0, 0, h_ * K - .008), .054 * K, .0132 * K, i + 6, m=7, nr=8))
    o.append(sdf('mozziconi', 'body', d * K, g, 'head', 1100, 1.0)); o.append(pezzi('fiamme', 'body', L, 'head', 1.0))
    p = F_(0, .95, .010); e = nz(a_(0, -1, .16)); X = M3(-9.1); L = [tornio(p, e, [(.0001, .004 * K), (.0245 * K, .004 * K), (.0255 * K, .011 * K), (.0330 * K, .010 * K), (.0350 * K, .002 * K), (.0330 * K, -.008 * K), (.0001, -.008 * K)], 24, k=0)]
    for i, a in enumerate(np.radians([-104, -78, -52, -26, 0, 26, 52, 78, 104])): d_ = X @ a_(np.sin(a), 0, np.cos(a)); l = (.058 if i % 2 == 0 else .034) * (1.25 - .35 * abs(a) / 1.8) * K; L.append(tubo([p + d_ * .031 * K, p + d_ * (.034 * K + l * .4), p + d_ * (.034 * K + l)], [.0070 * K, .0088 * K, .0008 * K], 6, 4, k=1, piatto=.55, su=e))
    o.append(pezzi('sole', 'body', L, 'head', 1.0))
    # barba: stalattiti di cera che colano dalla mandibola
    g = G(W(-.095, -.150, -.345), W(.095, .045, -.035), .0075); q = B.loc(g); d = None; N = 13; J_ = lambda a: a_(.0600 * np.sin(a), -.010 - .078 * np.cos(a), -.106 + .052 * (np.abs(a) / 1.25) ** 2.2)
    for i, a in enumerate(np.linspace(-1.25, 1.25, N)):
        l = (.034 + .150 * np.cos(a * 1.2) ** 2.4) * (.72 + .42 * rnd(i, 1, 4)) * (1.0 if i % 2 == 0 else .72); p = J_(a) + a_(0, (.004 if i % 2 else -.004), 0); f = a_(.16 * np.sin(a), -.05 * np.cos(a), -1); e = path(q, [p, p + f * l * .30, p + f * l * .72, p + f * l * .96], [.0150, .0125, .0078, .0040], .003); e = smin(e, sphere(q, p + f * l * .97, .0068), .004); d = e if d is None else smin(d, e, .0040)
    P = [J_(a) for a in np.linspace(-1.32, 1.32, 9)]; d = smin(d, path(q, P, [.0105] * 9, .004), .010); o.append(sdf('barba', 'body', d * K, g, 'head', 3000, 1.1)); return o


def re_busto(R):
    B = R['B']; Z = B.Z; o = []; g = G((-.46, -.34, Z(.93)), (.46, .36, Z(1.67)), .0078); d = ossa_busto(B, g, 6, .0128, 1.62); br = ell(g, (0, -.27, Z(1.305)), (.098, .22, .205)) + .020 * noise(g.x * 13, g.y * 13, g.z * 13, 3); d = smax(d, -br, .006); m = g.mirror(); il = smax(ell(m, (.140, .030, Z(1.010)), (.130, .055, .092), rot(14, -14, 26)), -ell(m, (.155, -.020, Z(1.045)), (.105, .058, .092), rot(14, -14, 26)), .010); d = np.minimum(d, smin(il, ell(g, (0, .070, Z(1.015)), (.075, .050, .100)), .03)); o.append(sdf('busto', 'body', d, g, ['pelvis', 'spine', 'chest', 'neck', 'clav_l', 'clav_r'], 5600, 1.0, 1))
    c = a_(0, -.035, Z(1.232)); L = [tornio(c, (0, 0, 1), [(.0001, -.150), (.030, -.130), (.016, -.100), (.014, -.080), (.060, -.055), (.112, -.010), (.128, .040), (.118, .046), (.100, .000), (.0001, -.030)], 18)] + [tubo([c + a_(np.sin(a) * .118, -np.cos(a) * .118, .036), c + a_(np.sin(a) * .160, -np.cos(a) * .150, .13), c + a_(np.sin(a) * .200, -np.cos(a) * .170 + .02, .24)], [.0075, .0060, .0060], 5, 5, k=1) for a in np.radians([62, 180, 298])] + [tornio((0, -.010, Z(1.000)), (0, 0, 1), [(.0001, .0), (.245, .0), (.250, .012), (.0001, .040)], 20, k=2)]; o.append(pezzi('coppa', 'body', L, 'chest', 1.0))
    L = [fuoco(c + a_(x, y, .0), h, r, i, k=i) for i, (x, y, h, r) in enumerate(((0, -.010, .390, .088), (-.050, .010, .240, .052), (.052, .004, .270, .054), (.004, .050, .220, .050), (.010, -.060, .200, .042)))]; o.append(pezzi('cuore', 'body', L, 'chest', 1.0))
    # gorgiera di costole a ventaglio e velluto teso tra l'una e l'altra
    P0 = a_(0, .085, Z(1.490)); A1 = np.radians(97); q = lambda a, r: P0 + a_(np.sin(a) * r, .02 + .30 * r - .52 * np.abs(np.sin(a)) ** 2.4 * r, np.cos(a) * r); RL = lambda a: .770 + .090 * np.cos(a) - .10 * (np.abs(a) / A1) ** 3; N = 11; AN = np.linspace(-A1, A1, N); nu = (N - 1) * 6 + 1; u, s = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, 9), indexing='ij'); f = np.abs((u * (N - 1)) % 1 - .5) * 2; f = np.where(np.abs(u - 1) < 1e-9, 1, f); a = A1 * (2 * u - 1); rm = RL(a) * (.70 + .19 * f ** 1.6); r = .13 + (rm - .13) * s; p = np.stack([P0[0] + np.sin(a) * r, P0[1] + .02 + .30 * r - .52 * np.abs(np.sin(a)) ** 2.4 * r + .020 * (1 - f) * s, P0[2] + np.cos(a) * r], -1); e = rm - r
    v, k, at, uu = slab(p, .012, np.stack([(u * 2 - 1).ravel(), e.ravel(), s.ravel()], 1), a_(0, -1, .2)); o.append(part('ventaglio', 'body', v, k, 'chest', at, .8, uvc=uu)); L = []
    for i, a in enumerate(AN): l = RL(a); n_ = a_(0, -.018, 0); L.append(tubo([q(a, .10) + n_, q(a, l * .30) + n_ * 1.6, q(a, l * .66) + n_ * 1.6, q(a, l * .90) + n_ * 2.4, q(a, l * 1.04) + a_(0, -.075, 0)], [.0230, .0270, .0215, .0225, .0170, .0014], 6, 13, k=1))
    o.append(pezzi('stecche', 'body', L, 'chest', .9)); L = [tubo([q(a, .155 + .0 * a) + a_(0, -.030, 0) for a in np.linspace(-A1, A1, 25)], [.0165] * 25, 6, None, k=0)] + [tornio(q(a, RL(a) * .56) + a_(0, -.028, 0), (0, -1, .3), [(.0001, -.02), (.0330, -.018), (.0360, .004), (.0250, .016), (.0001, .022)], 9, k=2) for a in AN]; o.append(pezzi('borchie', 'body', L, 'chest', 1.0)); return o


def re_spalle(R):
    B = R['B']; Z = B.Z; S = B.S; o = []; CR = crani_re(B)
    def C_(t): a = np.radians(-152 + 304 * t); p = a_(np.sin(a) * .330, -.035 + np.cos(a) * .270, Z(1.502) + .010 - .185 * ((1 - np.cos(a)) / 2) ** 1.6); return p, nz(a_(np.sin(a), np.cos(a) * 1.1, .25)), a_(0, 0, -1)
    o.append(ciuffi('pelliccia', C_, .088, ((88, 17, .175, .062, .030), (40, 20, .205, .068, .032), (-6, 21, .205, .068, .032), (-46, 17, .165, .060, .028)), (['chest', 'clav_l', 'clav_r'], .06), 3))
    # spalla destra: tre falde d'oro e costole spezzate; spalla sinistra: il mucchio dei vassalli
    g, d, c = coppa(B, 1.72, .205, ((.040, 1.0), (.090, .92), (.138, .83)), .0080); q = sdf('spallaccio_l', 'body', d, g, ['uarm_l'], 2100, 1.0, 1); o.append(specchia(mezzo(q))); L = []
    for i in (-1, 0, 1): b = c + a_(.085, .095 * i - .005, .178 - .028 * abs(i)); L.append(tubo([b - a_(.02, 0, .06), b + a_(.060, .020 * i, .070), b + a_(.085, .040 * i, .190), b + a_(.040, .055 * i, .330 - .05 * abs(i))], [.0360, .0400, .0300, .0020], 8, 8, k=1)); L.append(tornio(b, a_(.35, .1 * i, 1), [(.0001, -.02), (.0540, -.015), (.0560, .010), (.0440, .026), (.0001, .030)], 10, k=0))
    o.append(specchia(mezzo(pezzi('corna_l', 'body', L, 'uarm_l', 1.0)))); g, d, c = coppa(B, 1.42, .205, ((.050, 1.0), (.105, .90)), .0080, (.045, 0, -.030)); o.append(mezzo(sdf('conca_l', 'body', d, g, ['uarm_l'], 900, .9, 1)))
    for i in range(6): p, R_, s, w = CR[f'mucchio{i}']; o.append(posa(f'mucchio{i}', teschietto(1000 if i == 0 else 700), p, R_, s, w, 1.1 if i == 0 else 1.0))
    g = G(S + a_(-.04, -.23, .02), S + a_(.36, .20, .50), .0080); p0 = CR['mucchio0'][0]; p1 = CR['mucchio2'][0]; d = None; L = []
    for i, (p, r, h) in enumerate(((p0 + a_(-.010, .022, .185), .034, .070), (p0 + a_(.060, .050, .160), .025, .040), (p1 + a_(.03, -.01, .145), .028, .055))): e = candela(g, p, r, h, i + 2); e = smin(e, smax(sphere(g, p - a_(0, 0, .02), r * 1.9), p[2] - .035 - g.z, .01), .02); d = e if d is None else np.minimum(d, e); L.append(fuoco(p + a_(0, 0, h - .006), .125 - .018 * i, .033 - .004 * i, i + 3))
    o.append(mezzo(sdf('ceri', 'body', d, g, ['uarm_l'], 900, .9))); o.append(mezzo(pezzi('fiammelle', 'body', L, 'uarm_l', 1.0))); return o


def re_braccia(R):
    B = R['B']; Z = B.Z; S, E, R_, OUT = B.S, B.E, B.R, B.OUT; o = []; g = G(np.minimum(S, R_) - .12, np.maximum(S, R_) + .12, .0072); gm = G(R_ + (-.12, -.19, -.36), R_ + (.32, .19, .12), .0054); o += both([('braccio', 'body', ossa_braccio(B, g, 1.08), g, ['clav_l', 'uarm_l', 'farm_l'], 1000, 1.0, 1), ('mano', 'body', ossa_mano(B, gm, 1.30), gm, 'hand_l', 1700, 1.2, 1)])
    g = G(np.minimum(E, R_) - .18, np.maximum(E, R_) + .18, .0072); t, r = lungo(g, E, R_); rr = np.interp(np.asarray(t), [.20, .45, .80, 1.0], [.104, .092, .080, .106]); d = smax(np.abs(r - rr) - .0125, np.abs(t - .59) - .38, .005)
    for u, h in ((.215, .034), (.50, .018), (.955, .034)): d = np.minimum(d, smax(np.abs(r - rr - .008) - .0165, np.abs(t - u) - h, .005))
    o += both([('bracciale', 'body', d, g, 'farm_l', 1300, 1.0, 1)]); D = R_ - E; L = []
    for i, u in enumerate((.30, .48, .66)): p = E + D * u + OUT * .092; L.append(tubo([p - OUT * .02, p + OUT * .070 - nz(D) * .030, p + OUT * (.165 - .022 * i) - nz(D) * .120], [.0270, .0230, .0016], 7, 5, k=1, piatto=.6, su=(0, 1, 0)))
    o += due(pezzi('alette_l', 'body', L, 'farm_l', 1.0)); return o


def re_vesti(R):
    B = R['B']; Z = B.Z; o = []; W_ = (GAMBE[:3] + ['shin_l', 'shin_r'], .14); CR = crani_re(B); g = G((-.36, -.32, Z(.90)), (.36, .30, Z(1.075)), .0078); r = np.sqrt((g.x / .262) ** 2 + ((g.y + .010) / .222) ** 2); z = g.z - Z(.985) - .06 * np.abs(g.x); d = smax(np.abs(r - 1) * .222 - .019, np.abs(z) - .082, .008); d = np.minimum(d, smax(np.abs(r - 1.02) * .222 - .026, np.abs(np.abs(z) - .072) - .016, .005)); o.append(sdf('cintura', 'body', d, g, 'pelvis', 1500, .9, 1)); L = []
    for a in np.radians([34, 62, 90, 118, 146, 180, 214, 242, 270, 298, 326]): e = a_(np.sin(a), -np.cos(a), 0); L.append(tornio(a_(e[0] * .275, e[1] * .236 - .010, Z(.985) + .06 * abs(e[0] * .275)), e, [(.0001, -.01), (.0340, -.008), (.0350, .010), (.0260, .014), (.0240, .020), (.0001, .034)], 9))
    o.append(pezzi('gemme', 'body', L, 'pelvis', .9)); o.append(gonna('veste', Z(.960), .40, (.232, .190), (.430, .400), W_, 12, .060, lambda u: punte(u, 9, 2, .66, 1.06), (32, 328), 65, 13, sd=2, uvk=.60, pw=.95, th=.011)); o.append(gonna('sottoveste', Z(.955), .62, (.220, .180), (.375, .350), W_, 9, .045, lambda u: punte(u, 7, 5, .74, 1.05), (20, 340), 49, 9, sd=6, uvk=.55, pw=.95, th=.010))
    o.append(pendi(gonna('tabarro', Z(.975), .42, (.262, .238), (.330, .400), W_, 4, .034, lambda u: 1.0 + .13 * (1 - np.abs(u * 2 - 1)) - .03, (-46, 46), 33, 17, sd=2, uvk=.95, pw=.85, th=.012), B, giu=.8)); L = []
    for sg in (1, -1):
        for i in range(3): L.append(lamelle('x', Z(.955) - .118 * i, (.282 + .030 * i, .246 + .030 * i), .165, .040, 1, (90 - 48 + 4 * i, 90 + 52 - 4 * i) if sg > 0 else (270 - 52 + 4 * i, 270 + 48 - 4 * i), th=.017, nu=19, onda=.10)); L[-1]['attr'][:, 2] = i
    for sg, l in ((1, L[:3]), (-1, L[3:])):
        c = 'l' if sg > 0 else 'r'; x = 0; Q = []
        for p in l: u = p['uvc'] - p['uvc'].reshape(-1, 2).min(0); Q.append((p['v'].astype(float), p['f'], p['attr'].astype(float), u + (x, 0))); x += u[..., 0].max() + .006
        v, f, a, u = merge(Q); o.append(part(f'scarselle_{c}', 'body', v, f, {'pelvis': np.interp(v[:, 2], [Z(.72), Z(.95)], [.45, 1.]), f'thigh_{c}': np.interp(v[:, 2], [Z(.72), Z(.95)], [.55, 0.])}, a, .9, uvc=u))
    for n in ('fibbia', 'pendente0', 'pendente1', 'pendente2'): p, R_, s, w = CR[n]; o.append(posa(n, teschietto(1000 if n == 'fibbia' else 640), p, R_, s, w, 1.1))
    L = catena([(.250, -.175, Z(.94)), (.285, -.200, 1.72), CR['pendente0'][0] + (0, 0, .10)], .022, .0068, 6, m=4, nr=8) + catena([CR['pendente0'][0] - (0, -.01, .10), CR['pendente1'][0] + (0, 0, .09)], .020, .0062, 3, m=4, nr=8) + catena([(-.255, -.170, Z(.94)), (-.310, -.185, 1.66), CR['pendente2'][0] + (0, 0, .10)], .022, .0068, 7, m=4, nr=8); o.append(pezzi('catenelle', 'body', L, {} if False else 'pelvis', .9)); return o


def re_gambe(R):
    B = R['B']; Z = B.Z; Q, K_, A, T = B.Q, B.G, B.A, B.T; o = []; g = G((.0, -.16, .16), (.27, .16, Q[2] + .10), .0074); d = osso(g, Q + (.012, .004, .004), K_ + (0, .004, .015), .0520, 1.7, 1.6); d = np.minimum(d, osso(g, K_ + (-.010, .006, -.03), A + (-.010, .004, .012), .0420, 1.65, 1.3)); d = np.minimum(d, osso(g, K_ + (.046, .028, -.06), A + (.040, .018, .010), .0210, 1.3, 1.5, .1)); d = np.minimum(d, ell(g, Q + (-.02, .01, .02), (.075, .085, .070))); o += both([('gamba', 'body', d, g, ['pelvis', 'thigh_l', 'shin_l'], 900, .9, 1)])
    g = G((-.02, -.44, -.01), (.33, .22, K_[2] + .24), .0082); u, r = lungo(g, K_, A); x = g.x - (K_[0] + (A[0] - K_[0]) * u); y = g.y - (K_[1] + (A[1] - K_[1]) * u); pr = .018 * np.clip(1 - np.abs(x) / .036, 0, 1) * (y < 0); rr = np.interp(np.asarray(u), [0, .22, .70, 1.0], [.112, .124, .088, .104]) + pr; d = smax(np.abs(r - rr) - .013, np.abs(u - .54) - .44, .006)
    for q, h in ((.135, .030), (.50, .014), (.955, .032)): d = np.minimum(d, smax(np.abs(r - rr - .008) - .0165, np.abs(u - q) - h, .005))
    d = np.minimum(d, smax(r - .070, np.abs(u - .5) - .55, .01)); f = smin(cone(g, A + (0, .050, -.030), T + (.006, -.060, .040), .098, .070), cone(g, T + (.006, -.060, .036), T + (.012, -.255, .016), .070, .010, ((0, 0, 1), .70)), .04); s_ = ((g.y - T[1] + .30) / .062) % 1; f = f - .011 * (s_ ** 1.5) * (g.y < A[1] - .02); d = np.minimum(d, smax(f, -(g.z - .003), .008)); o += both([('schiniere', 'body', d, g, (['shin_l', 'foot_l'], .02), 2200, .9, 1)]); L = []
    L.append(tornio(K_ + a_(.004, -.060, .03), (0, -1, .05), [(.0001, -.02), (.105, -.016), (.112, .004), (.096, .018), (.0001, .024)], 16, k=0)); o += due(pezzi('raggi_l', 'body', L, 'shin_l', .9))
    for c in 'lr': p, R_, s, w = crani_re(B)[f'ginocchio_{c}']; o.append(posa(f'ginocchio_{c}', teschietto(640), p, R_, s, w, 1.0))
    return o


def re_manto(R):
    B = R['B']; Z = B.Z; gq = G((0, 0, 0), (.1, .1, .1), .05); f = lambda x, y, z: np.minimum(ell(cp(gq, x=x, y=y, z=z), (0, .02, Z(1.33)), (.335, .245, .42)), ell(cp(gq, x=x, y=y, z=z), (0, .0, Z(.98)), (.33, .270, .30))); return [mantello('mantello', B, .300, .70, .33, fit=fuori(f, .012, 8, .03), wide=1.95, nf=9, amp=.085, lo=.90, hi=1.03, np_=7, su=.150, stringe=.60, nu=61, nv=21, sd=4, th=.016, uvk=.62)]


# ================================================================ MAELKOR
def car_testa(R):
    B = R['B']; K = B.K; W = B.W; o = []; g = G(W(-.115, -.112, -.155), W(.115, .112, .150), .0078); q = B.loc(g); c = cella(q); f, z = c['f'], q.z; ax, ay = np.abs(q.x), np.abs(q.y); fr = q.y < 0
    m = c['muro']; mz = (z > -.112) & (z < .074); por = np.where(fr, c['porta'], 1.); m = m + np.where(mz & (por > .017), .0042 * np.clip(1 - c['giunto'] / .0042, 0, 1) + .0030 * (rnd(c['idx'], 1) - .35), 0)
    arco = np.arctan2(q.x, z - .010); vj = np.where(z > .010, np.abs((arco / np.pi * 9 + .5) % 1 - .5) * np.pi / 9 * .062, np.abs(((z + .112) / .031 + .5) % 1 - .5) * .031); m = np.where(fr & (np.abs(por - .0085) < .0088), m - .0085 + .0035 * np.clip(1 - vj / .0032, 0, 1), m); d = smax(m, np.abs(z + .002) - .134, .004)
    p = np.where(ay / .085 > ax / .089, ax, ay); merlo = np.maximum((np.abs(p - .037) - .0125), .100 - z); d = smax(d, -np.maximum(merlo, -9), .003); d = smax(d, -np.maximum(np.maximum(np.maximum(ax, ay) - .074, (ax + ay) * .7071 - .092), .088 - z), .003); d = smax(d, -np.maximum(por + .001, q.y + .050), .003); o.append(sdf('torre', 'body', d * K, g, (['head', 'neck'], .02), 5200, 1.0, 1))
    # porta di ferro: battente, bandelle, rivetti, finestrella con le sbarre, toppa
    g = G(W(-.062, -.108, -.122), W(.062, -.030, .070), .0054); q = B.loc(g); c = cella(q); z = q.z; ax = np.abs(q.x); y0 = -.0790; d = smax(np.abs(q.y - y0 - .006) - .006, c['porta'] + .0005, .0015); w = c['finestra']
    for zz in (-.034, -.100): d = np.minimum(d, smax(smax(np.abs(q.y - y0) - .0040, np.abs(z - zz) - .0075, .001), c['porta'] + .0020, .001))
    d = np.minimum(d, smax(np.abs(q.y - y0) - .0045, np.abs(c['porta'] + .0050) - .0036, .001)); d = np.minimum(d, smax(np.abs(q.y - y0) - .0060, np.abs(w - .0038) - .0040, .001)); d = np.minimum(d, smax(np.abs(q.y - y0) - .0050, np.hypot(ax, (z + .069) * .82) - .0270, .0015)); d = smax(d, -w, .0015); d = smax(d, -c['toppa'], .0012)
    for x in (-.0245, -.0082, .0082, .0245): d = np.minimum(d, np.maximum(np.hypot(q.x - x, q.y - y0 - .002) - .0046, np.maximum(c['porta'], np.maximum(-.022 - z, z - .054))))
    d = np.minimum(d, np.maximum(np.hypot(z - .0060, q.y - y0 - .001) - .0040, ax - .040)); L = [(x, zz) for zz in (-.034, -.100) for x in (-.042, -.030, .030, .042)] + [(sx * .0475, zz) for sx in (1, -1) for zz in (-.066, -.012, .012)]
    for x, zz in L: d = np.minimum(d, ell(q, (x, y0 - .0045, zz), (.0044, .0042, .0044)))
    o.append(sdf('porta', 'body', d * K, g, 'head', 4200, 1.5, 1)); g = G(W(-.050, -.075, -.110), W(.050, -.015, .062), .0072); q = B.loc(g); o.append(sdf('buio', 'body', box(q, (0, -.044, -.020), (.047, .018, .080), .006) * K, g, 'head', 160, 1.0)); L = []
    for sg in (1, -1): f_ = lambda *p: W(sg * p[0], p[1], p[2]); L.append(tubo([f_(.0065, -.0690, .0100), f_(.0175, -.0725, .0185), f_(.0315, -.0690, .0270)], [.0030 * K, .0082 * K, .0088 * K, .0014 * K], 8, 7, k=0, piatto=1., su=(0, 0, 1)))
    o.append(pezzi('occhi', 'body', L, 'head', 1.2)); q0 = W(0, -.0700, -.062); L = [tornio(q0, (0, -1, 0), [(.0001, -.004), (.0150 * K, -.004), (.0150 * K, .002), (.0001, .003)], 12), tubo([q0 - a_(0, 0, .004 * K), q0 - a_(0, 0, .037 * K)], [.0100 * K, .0160 * K], 6, 2, piatto=.12, su=(0, 1, 0))]; o.append(pezzi('serratura', 'body', L, 'head', 1.0))
    # grata del tetto, braci e fiamme; anelli murati ai lati
    L = [tubo([W(x, -.080 * (1 if abs(x) < .05 else .80), .094), W(x, .080 * (1 if abs(x) < .05 else .80), .094)], [.0050 * K] * 2, 5, 2) for x in (-.060, -.036, -.012, .012, .036, .060)] + [tubo([W(-.084, y, .099), W(.084, y, .099)], [.0050 * K] * 2, 5, 2) for y in (-.048, -.016, .016, .048)]; o.append(pezzi('grata', 'body', L, 'head', 1.0)); g = G(W(-.090, -.090, .050), W(.090, .090, .098), .0100); q = B.loc(g); o.append(sdf('braci', 'body', smax(box(q, (0, 0, .070), (.080, .078, .012), .004), 0 * q.x - 9, .001) * K - .010 * noise(g.x * 24, g.y * 24, g.z * 24, 2), g, 'head', 700, .9))
    L = [fuoco(W(x, y, .080), h * K, r * K, i, k=i) for i, (x, y, h, r) in enumerate(((0, .004, .165, .0300), (-.036, -.018, .105, .0215), (.038, -.010, .118, .0225), (-.016, .042, .100, .0205), (.030, .044, .090, .0190), (.004, -.046, .092, .0190), (-.052, .030, .070, .0150), (.056, .026, .066, .0145)))]; o.append(pezzi('fuoco', 'body', L, 'head', 1.0)); L = []
    for sg in (1, -1): p = W(sg * .098, .010, -.010); L += [tornio(p - a_(sg * .012, 0, 0), (sg, 0, 0), [(.0001, -.01), (.0440, -.008), (.0440, .010), (.0280, .018), (.0001, .022)], 9), anello(p + a_(sg * .022, 0, -.062), (1, .25 * sg, 0), .062, .0130, 6, 18)]
    o.append(pezzi('campanelle', 'body', L, 'head', .9)); return o


def car_campo(B):
    """Il corpo di Maelkor: pancia da orco, petto cadente, gobba."""
    Z = B.Z
    def f(g, dita=False):
        m = g.mirror(); b = B.H.body(g, dita); b = smin(b, ell(g, (0, -.120, Z(1.120)), (.425, .385, .345)), .12); b = smin(b, ell(m, (.170, -.225, Z(1.365)), (.215, .115, .105), rot(18, 0, 8)), .095); b = smin(b, ell(g, (0, .085, Z(1.415)), (.385, .270, .235)), .10); b = smin(b, ell(m, (.250, -.010, Z(1.140)), (.175, .220, .170)), .09); return smax(b, -ell(g, (0, -.520, Z(1.055)), (.022, .060, .034)), .020)
    return f
def _pt(B, f): gq = G((0, 0, 0), (.1, .1, .1), .05); return lambda x, y, z: f(cp(gq, x=x, y=y, z=z))


def _pesi_maelkor(B):
    """La pelle segue il braccio solo dove e' braccio: conta se il punto sta piu' vicino al braccio o al tronco, cosi' pancia e fianchi non si tirano quando alza il maglio."""
    Z = B.Z; gq = G((0, 0, 0), (.1, .1, .1), .05)
    def w(v, f):
        o = near(v, f, ['pelvis', 'spine', 'chest', 'neck', 'clav_l', 'clav_r'], .06); g = cp(gq, x=np.abs(v[:, 0]), y=v[:, 1], z=v[:, 2]); dt = smin(smin(ell(g, (0, -.120, Z(1.120)), (.425, .385, .345)), ell(g, (.250, -.010, Z(1.140)), (.175, .220, .170)), .09), smin(ell(g, (0, .085, Z(1.415)), (.385, .270, .235)), ell(g, (.170, -.225, Z(1.365)), (.215, .115, .105), rot(18, 0, 8)), .09), .10); da = np.minimum(cone(g, B.S, B.E, .170, .140), cone(g, B.E, B.R, .140, .100)); p = np.stack([np.abs(v[:, 0]), v[:, 1], v[:, 2]], 1); u = lambda a, b: ((p - a) @ (b - a)) / ((b - a) @ (b - a)); wa = sm(dt - da, -.05, .13) * sm(u(B.S, B.E), -.12, .30); wf = sm(u(B.E, B.R), -.14, .14)
        for b in o: o[b] = o[b] * (1 - wa)
        for s, c in ((1, 'l'), (-1, 'r')): k = wa * (v[:, 0] * s > 0); o['uarm_' + c] = k * (1 - wf); o['farm_' + c] = k * wf
        return o
    return w


def car_corpo(R):
    B = R['B']; Z = B.Z; f = car_campo(B); o = []; xr = B.R[0] + .02; g = G((-xr, -.60, Z(.93)), (xr, .46, Z(1.60)), .0118); b = f(g); m = g.mirror(); t, r = lungo(m, B.S, B.E); b = smin(b, smax(ell(m, B.S * .42 + B.E * .58 + (0, -.02, .02), (.135, .130, .205), look(B.E - B.S)), -9 + 0 * t, .01), .05); t, r = lungo(m, B.E, B.R); b = smin(b, ell(m, B.E * .66 + B.R * .34, (.125, .120, .200), look(B.R - B.E)), .05); o.append(sdf('corpo', 'body', smax(np.where(np.abs(g.x) < .50, smax(b, Z(.96) - g.z, .008), b), t * 9 - 9 * 1.02, .01), g, _pesi_maelkor(B), 7600, .72, 2))
    c = a_(0, -.205, Z(1.535)); L = [anello(c, (0, -.34, 1), .245, .050, 9, 34, 0)] + [tornio(c + M3(19) @ a_(np.sin(a) * .245, -np.cos(a) * .245, 0) + M3(19) @ a_(np.sin(a), -np.cos(a), 0) * .044, M3(19) @ a_(np.sin(a), -np.cos(a), 0), [(.0001, -.01), (.0280, -.008), (.0280, .010), (.0180, .022), (.0001, .026)], 7, k=1) for a in np.radians([0, 40, 80, 120, 160, 200, 240, 280, 320])]; o.append(pezzi('collare', 'body', L, (['chest', 'neck'], .05), .9)); return o


def car_catene(R):
    B = R['B']; Z = B.Z; f = _pt(B, car_campo(B)); o = []; r, w = .056, .0165; L = []
    for sg in (1, -1): L += catena(sulla(f, [(sg * .235, .06, Z(1.545)), (sg * .245, -.25, Z(1.47)), (sg * .02, -.44, Z(1.285)), (-sg * .26, -.42, Z(1.12)), (-sg * .40, -.18, Z(1.00))], 40, .026), r, w, 19, .64, 5, 10)
    for sg in (1, -1): L += catena(sulla(f, [(sg * .235, .06, Z(1.545)), (sg * .20, .26, Z(1.47)), (sg * .06, .36, Z(1.36))], 24, .026), r, w, 8, .64, 5, 10) + catena(sulla(f, [(sg * .06, .36, Z(1.24)), (sg * .24, .27, Z(1.12)), (sg * .40, .06, Z(1.00))], 24, .026), r, w, 9, .64, 5, 10)
    o.append(pezzi('catene', 'body', L, (['chest', 'spine', 'pelvis'], .05), .8)); c = sulla(f, [(0, .30, Z(1.30)), (0, .30, Z(1.30)), (0, .30, Z(1.30))], 3, .040)[1]; o.append(pezzi('anellone', 'body', [anello(c, (0, 1, .12), .118, .026, 8, 26)], 'chest', .9))
    # lucchetto all'incrocio
    p = sulla(f, [(0, -.44, Z(1.285))] * 3, 3, .070)[1]; g = G(p + (-.15, -.10, -.20), p + (.15, .12, .20), .0062); q = g.xf(p + (0, 0, -.035), rot(-6)); d = box(q, (0, 0, 0), (.108, .042, .098), .022); d = np.minimum(d, box(q, (0, -.036, 0), (.092, .012, .082), .010)); d = smax(d, -np.maximum(np.minimum(np.hypot(q.x, q.z - .012) - .021, np.maximum(np.abs(q.x) - .010 - .20 * np.clip(.012 - q.z, 0, 1), np.maximum(q.z - .012, -.052 - q.z))), q.y + .020), .003); d = np.minimum(d, np.maximum(np.hypot(np.hypot(q.x, np.maximum(q.z - .110, 0)) - .062, q.y) - .0185, .07 - q.z)); 
    for sx in (1, -1):
        for sz in (1, -1): d = np.minimum(d, ell(q, (sx * .076, -.048, sz * .066), (.012, .010, .012)))
    o.append(sdf('lucchetto', 'body', d, g, ['chest', 'spine'], 1900, 1.1, 1)); q0 = p + (0, -.012, -.030); o.append(pezzi('toppa', 'body', [tornio(q0, (0, -1, .1), [(.0001, -.004), (.026, -.004), (.026, .002), (.0001, .003)], 10), tubo([q0, q0 - a_(0, 0, .055)], [.014, .026], 6, 2, piatto=.12, su=(0, 1, 0))], ['chest', 'spine'], 1.0)); return o


def car_spalle(R):
    B = R['B']; Z = B.Z; S = B.S; o = []; g, d, c = coppa(B, 1.95, .190, ((.036, 1.0), (.084, .93), (.130, .85)), .0090, (.030, 0, .010)); o.append(specchia(mezzo(sdf('spallaccio_l', 'body', d, g, ['uarm_l'], 2200, .85, 1)))); L = []
    for i, (x, y, z, h) in enumerate(((.10, -.120, .175, .20), (.135, .015, .190, .25), (.10, .140, .170, .20), (.235, -.060, .060, .17), (.235, .085, .060, .17))): b = c + a_(x, y, z); e = nz(a_(x * 1.1, y * .8, z)); L += [tubo([b - e * .03, b + e * h * .5, b + e * h], [.0440, .0290, .0016], 8, 3, k=1), tornio(b, e, [(.0001, -.02), (.0600, -.014), (.0620, .008), (.0480, .020), (.0001, .024)], 10, k=0)]
    o.append(specchia(mezzo(pezzi('spuntoni_l', 'body', L, 'uarm_l', .9))))
    # spalla sinistra: una gabbietta con dentro l'ultimo che ha provato a fuggire
    c = S + a_(.155, -.005, .115); X = M3(0, 24); L = []; Rg = .262; f = lambda a, t: c + X @ a_(np.sin(a) * Rg * np.cos(t) ** .72, -np.cos(a) * Rg * np.cos(t) ** .72, .345 * np.sin(t) - .085)
    for i in range(11): a = i / 11 * 2 * np.pi; L.append(tubo([f(a, t) for t in np.linspace(0, np.pi / 2 - .06, 7)], [.0155] * 7, 5, 10, k=0))
    for t, r in ((0., .0270), (.52, .0190), (1.02, .0170)): L.append(tubo([f(a, t) for a in np.linspace(0, 2 * np.pi, 27)], [r] * 27, 7, None, k=1, chiuso=True))
    q = c + X @ a_(0, 0, .262); L += [tornio(q, X[:, 2], [(.0001, -.03), (.062, -.022), (.066, .000), (.040, .020), (.022, .034), (.0001, .040)], 10, k=1), anello(q + X[:, 2] * .072, X[:, 1], .042, .0125, 6, 16, 1)]; o.append(mezzo(pezzi('gabbia', 'body', L, 'uarm_l', .9))); o.append(mezzo(pezzi('fondo', 'body', [tornio(c + X @ a_(0, 0, -.115), X[:, 2], [(.0001, .0), (.262, .0), (.270, .022), (.262, .044), (.0001, .040)], 24)], 'uarm_l', .8))); o.append(mezzo(posa('recluso', teschietto(1000), *recluso(B), 'uarm_l', 1.1))); L = [fuoco(c + X @ a_(x, y, -.070), h, r, i) for i, (x, y, h, r) in enumerate(((.110, .120, .20, .042), (-.105, .105, .17, .038), (.005, .165, .23, .046)))]; o.append(mezzo(pezzi('lumi', 'body', L, 'uarm_l', 1.0))); return o


def car_braccia(R):
    B = R['B']; E, R_, N, OUT, AX = B.E, B.R, B.N, B.OUT, B.AX; KZ = B.KZ; man = 1.46; o = []; gm = G(R_ + (-.10 * KZ, -.13 * KZ, -.25 * KZ), R_ + (.22 * KZ, .13 * KZ, .08 * KZ), .0088); m_ = cp(gm, x=R_[0] + (gm.x - R_[0]) / man, y=R_[1] + (gm.y - R_[1]) / man, z=R_[2] + (gm.z - R_[2]) / man); h = B.H.hand(m_) * man; ax = nz(N - R_); h = smin(h, ell(gm, R_ + ax * .040 * KZ, (.052 * KZ, .078 * KZ, .070 * KZ), look(ax)), .03); o += both([('mano', 'body', h, gm, 'hand_l', 2000, 1.0, 1)])
    g = G(np.minimum(E, R_) - .20, np.maximum(E, R_) + .20, .0090); t, r = lungo(g, E, R_); d = smax(np.abs(r - .128 - .012 * (t > 1)) - .024, np.abs(t - .90) - .155, .008)
    for u in (.765, 1.035): d = np.minimum(d, smax(np.abs(r - .136) - .030, np.abs(t - u) - .030, .006))
    o += both([('ceppi', 'body', d, g, 'farm_l', 1500, .9, 1)]); L = []; D = nz(R_ - E); p = E * .10 + R_ * .90
    for a in np.radians([-90, -30, 30, 90, 150, 210]): e = OUT * np.cos(a) + a_(0, -1, 0) * np.sin(a); L.append(tornio(p + e * .146, e, [(.0001, -.01), (.0270, -.008), (.0270, .010), (.0170, .021), (.0001, .025)], 7, k=1))
    q = p - OUT * .150; L.append(anello(q - a_(0, 0, .040), (0, 1, .1), .046, .0135, 6, 16)); L += catena([q - a_(0, 0, .07), q + a_(-.012, -.02, -.19), q + a_(.004, -.01, -.30)], .044, .0135, 5, .64, 5, 10); o += due(pezzi('catenaccio_l', 'body', L, 'farm_l', .9)); return o


def car_vita(R):
    B = R['B']; Z = B.Z; F0 = car_campo(B); f = _pt(B, lambda g: smin(F0(g), ell(g, (0, 0, Z(.96)), (.36, .285, .17)), .06)); o = []; g = G((-.56, -.62, Z(.86)), (.56, .46, Z(1.09)), .0108); b = f(g.x, g.y, g.z); z = g.z - Z(.975) + .10 * g.y - .02 * g.x; d = smax(shell(b, .004, .036), np.abs(z) - .066, .008); d = np.minimum(d, smax(shell(b, .004, .046), np.abs(np.abs(z) - .058) - .012, .005)); o.append(sdf('cintura', 'body', d, g, ['pelvis', 'spine'], 2400, .75, 1)); L = []; W_ = (['pelvis', 'thigh_l', 'thigh_r', 'shin_l', 'shin_r'], .15)
    for a in np.radians([-150, -112, -75, 75, 112, 150, 180]): e = a_(np.sin(a), -np.cos(a), 0); p = sulla(f, [a_(e[0] * .42, e[1] * .36 - .05, Z(.975) + .03 * e[1] * -1)] * 3, 3, .044)[1]; L.append(cubo(p, (.052, .014, .062), M3(0, 0, np.degrees(a)), .25, k=0))
    c = sulla(f, [(0, -.45, Z(.975) + .035)] * 3, 3, .056)[1]; L += [anello(c, (0, 1, .12), .098, .0230, 7, 24, 1), tubo([c + a_(-.108, -.010, 0), c + a_(.100, -.022, .0)], [.0165, .0120], 6, 2, k=1)]; o.append(pezzi('piastre', 'body', L, ['pelvis', 'spine'], .9))
    fz = fuori(f, .030, 16, .04); o.append(pendi(gonna('grembiule', Z(.985), .47, (.330, .330), (.340, .420), W_, 4, .030, lambda u: punte(u, 5, 3, .84, 1.05), (-54, 54), 41, 23, sd=2, uvk=.85, pw=.7, th=.016, fit=fz), B, giu=.8, largo=.24)); o.append(gonna('grembiuled', Z(.985), .62, (.330, .270), (.390, .330), W_, 5, .034, lambda u: punte(u, 5, 8, .74, 1.05), (128, 232), 37, 15, sd=5, uvk=.7, pw=.7, th=.014, fit=fz))
    # chiavi del carcere al fianco destro
    c = sulla(f, [(-.300, -.36, Z(.93))] * 3, 3, .075)[1]; L = [anello(c, (.62, .78, .10), .098, .0135, 6, 26, 0)]
    for i, (a, l, dn) in enumerate(((-36, .250, 3), (-10, .300, 2), (16, .235, 3), (40, .275, 2))):
        q = c + M3(0, 0, -38) @ a_(np.sin(np.radians(a)) * .098, 0, -np.cos(np.radians(a)) * .098); X = M3(0, 0, -38 + 8 * i - 12) @ M3(-5 + 3 * i, 0, 0) @ M3(0, -a * .32, 0); p = q + X @ a_(0, -.008 * i, -.038); L.append(anello(p, X[:, 1], .037, .0120, 6, 16, 1)); s0, s1 = p - X[:, 2] * .034, p - X[:, 2] * (.034 + l); L.append(tubo([s0, s1], [.0145, .0125], 7, 3, k=1)); L.append(tornio(s0 - X[:, 2] * .030, X[:, 2], [(.0001, -.02), (.024, -.012), (.024, .012), (.0001, .02)], 8, k=1)); L += [cubo(s1 + X @ a_(.036, 0, .012 + .034 * j), (.030 - .007 * (j % 2), .0085, .011), X, .2, k=1) for j in range(dn)]
    o.append(pezzi('chiavi', 'body', L, 'pelvis', 1.0)); return o


def car_gambe(R):
    B = R['B']; Z = B.Z; Q, K_, A, T = B.Q, B.G, B.A, B.T; o = []; g = G((-.40, -.30, .28), (.40, .32, Z(1.01)), .0108); m = g.mirror(); d = smin(cone(m, Q + (.050, .0, .02), K_ + (.045, -.015, .02), .215, .190), cone(m, K_ + (.045, -.015, .02), A * .55 + K_ * .45 + (.045, .012, .02), .190, .150), .05); d = smin(d, ell(m, (0, .0, Z(.93)), (.310, .255, .170)), .07); an = np.arctan2(m.x - .19, -m.y); d = d - .014 * np.sin(an * 5 + m.z * 9) * np.clip((Z(.90) - m.z) / .3, 0, 1) - .034 * np.abs(((m.z * 7.5 + .35 * np.sin(an * 1.0 + 1)) % 1) - .5) * np.clip((.95 - m.z) / .35, 0, 1); d = smax(d, -(m.x - .012) - 9 * (m.z > Z(.80)), .02); o.append(sdf('calzoni', 'body', smax(d, .33 - g.z, .01), g, (['pelvis', 'thigh_l', 'thigh_r', 'shin_l', 'shin_r'], .035), 4200, .72, 1))
    g = G((.0, -.42, -.01), (.40, .28, .52), .0092); t, r = lungo(g, K_ + (.045, 0, 0), A + (.030, .01, 0)); rr = np.interp(np.asarray(t), [.40, .60, .90, 1.05], [.166, .142, .118, .128]); d = smax(np.abs(r - rr + .02) - .020, .40 - t, .01); d = np.minimum(d, smax(np.abs(r - rr - .006) - .020, np.abs(t - .455) - .070, .010)); d = np.minimum(d, smax(r - rr + .012, np.abs(t - .80) - .34, .01)); f = smin(cone(g, A + (.030, .050, .010), T + (.024, .000, .070), .125, .118), ell(g, T + (.026, -.090, .058), (.130, .185, .105)), .05); d = smin(d, f, .03); sole = smax(np.maximum(f - .022, g.z - .042), -9 + 0 * g.z, .004); d = np.minimum(d, sole); d = np.minimum(d, smax(shell(f, -.004, .018), np.maximum(g.y - T[1] + .080, g.z - .30), .006))
    for zz in (.205, .305): d = np.minimum(d, smax(np.abs(r - rr - .002) - .016, np.abs(g.z - zz + .10 * g.y) - .018, .005))
    o += both([('stivale', 'body', smax(d, -(g.z - .002), .006), g, (['shin_l', 'foot_l'], .03), 2800, .8, 1)]); return o


# ================================================================ NYXARA
def ora_testa(R):
    B = R['B']; K = B.K; W = B.W; o = []; g = G(W(-.095, -.125, -.135), W(.095, .035, .130), .0052); q = B.loc(g); f = maschera(q, .0700, .1100, mento=.012, labbra=.95, occhi=(.0320, .0080, .0185, .0060, 6), sopr=.65); o.append(sdf('volto', 'body', smax(f, q.y - .020, .006) * K, g, 'head', 3000, 2.0))
    g = G(W(-.075, -.075, -.300), W(.075, .100, -.060), .0072); q = B.loc(g); P = B.J['neck']; o.append(sdf('collo', 'body', smin(cone(q, (0, .012, -.085), (P - B.HC) / K, .0370, .0390), cone(q, (P - B.HC) / K, (P - B.HC) / K - a_(0, 0, .05), .039, .046), .02) * K, g, ['head', 'neck', 'chest'], 600, 1.0)); L = [tornio(B.J['neck'] * (1 - u) + W(0, .012, -.085) * u, W(0, .012, -.085) - B.J['neck'], [(.072 - .004 * i, -.014), (.086 - .004 * i, -.010), (.089 - .004 * i, .0), (.086 - .004 * i, .010), (.072 - .004 * i, .014)], 20, k=i) for i, u in enumerate((-.08, .16, .40))]; o.append(pezzi('collarini', 'body', L, (['neck', 'head', 'chest'], .03), 1.0))
    # benda dell'eclissi: fascia di seta, nodo dietro, lembi
    g = G(W(-.115, -.125, -.040), W(.115, .160, .075), .0050); q = B.loc(g); m = q.mirror(); e = smin(ell(m, (0, .016, .012), (.0840, .1080, .118)), ell(m, (0, -.030, .008), (.066, .078, .090)), .02); z = q.z - .0100 - .16 * (q.y + .02) + .006 * np.cos(np.arctan2(q.x, -q.y) * 1); d = smax(shell(e, -.004, .0060 + .0018 * np.sin(z * 260 + 3 * q.x * 20)), np.abs(z) - .0290 + .010 * np.clip((q.y - .02) / .10, 0, 1), .003); o.append(sdf('benda', 'body', smin(d, ell(q, (0, .130, .034), (.020, .014, .016)), .006) * K, g, 'head', 1700, 1.4)); L = []
    for i, (sx, l) in enumerate(((1, .230), (-1, .285))):
        s, t = np.meshgrid(np.linspace(0, 1, 11), np.linspace(-1, 1, 4), indexing='ij'); p0 = W(.012 * sx, .134, .030); p = p0 + np.stack([(sx * (.030 + .080 * s) + .016 * np.sin(s * 5 + i)) * K * .8, (.055 * s + .030 * np.sin(s * 4)) * K, -(l * s + .020 * np.abs(t) * (s > .95)) * K], -1) + np.stack([t * .014 * K * (.6 + .6 * s), 0 * t, .3 * t * .014 * K * sx], -1); L.append(slab(p, .008, np.stack([t.ravel(), ((1 - s) * l * K).ravel(), s.ravel()], 1), a_(0, 1, 0)))
    o.append(pezzi('lembi', 'body', L, 'head', 1.0)); c = W(0, -.1150, .0100); L = [tornio(c, (0, -1, -.06), [(.0001, .008), (.0200 * K, .006), (.0215 * K, .013), (.0262 * K, .012), (.0275 * K, .000), (.0001, -.01)], 22, k=0)]
    for i in range(12): a = i / 12 * 2 * np.pi; e = M3(3.4) @ a_(np.sin(a), 0, np.cos(a)); l = (.0260 if i % 2 == 0 else .0140) * K; L.append(tubo([c + e * .0245 * K, c + e * (.026 * K + l * .4) + a_(0, .02 * abs(np.sin(a)) * l, 0), c + e * (.026 * K + l) + a_(0, abs(np.sin(a)) * l * .55, 0)], [.0044 * K, .0056 * K, .0005 * K], 5, 4, k=1, piatto=.6, su=(0, -1, 0)))
    o.append(pezzi('occhio', 'body', L, 'head', 1.2)); return o


def ora_capelli(R):
    """Capelli d'argento con la riga in mezzo: calotta, ciocche che incorniciano il viso, massa dietro divisa in tre code pesate sulle molle."""
    B = R['B']; K = B.K; W = B.W; o = []; g = G(W(-.115, -.115, -.090), W(.115, .145, .155), .0066); q = B.loc(g); m = q.mirror(); d = ell(m, (0, .024, .026), (.0940, .1120, .1140)); d = smax(d, -smax(-(q.z - .030 + 2.4 * np.maximum(-(q.y + .052), 0)) * .6 + 0 * m.x, 9 * (q.y + .040) if False else q.y + .040 - .9 * m.x, .01), .004); an = np.arctan2(m.x, q.z - .02); f = np.abs(((np.arctan2(q.y - .02, m.x + .02) * 5.5) % 1) - .5) * 2; d = d - .0042 * f + .010 * np.exp(-(m.x / .0045) ** 2) * (q.z > .05); o.append(sdf('calotta', 'body', smax(d, -.075 - q.z, .004) * K, g, 'head', 2600, 1.2)); R_ = np.random.default_rng(7); V = lambda x, y, z: W(x, y, z)
    def ciocche(n, L, bn, sd): p = locks(n, L, chain(bn, 'head', .8), 1.0, sd); p['grp'] = 'body'; return p
    for sg, c in ((1, 'L'), (-1, 'R')):
        L = []   # davanti: dalla riga alla tempia, scoprono il viso e scendono a onde sul petto
        for i, (y0, x1, y1, xe, ye, ze, w, t) in enumerate(((-.064, .082, -.080, .165, -.150, -.500, .0270, .0145), (-.050, .092, -.066, .205, -.125, -.620, .0310, .0165), (-.034, .099, -.044, .235, -.095, -.545, .0300, .0160), (-.072, .074, -.092, .125, -.165, -.360, .0170, .0100), (-.014, .104, -.022, .262, -.060, -.440, .0240, .0135))):
            on = .012 * np.sin(i * 2.1 + .6); xm = lambda t: x1 + .024 + (xe - x1 - .024) * t; L.append(dict(P=[V(sg * .003, y0, .124 - .34 * abs(y0 + .02)), V(sg * x1 * .62, y1 - .010, .100), V(sg * (x1 + .012), y1 + .004, .020), V(sg * (xm(.12) + on), y1 + .012, -.095), V(sg * (xm(.55) - on), ye * .6 + y1 * .4, -.095 + (ze + .095) * .42), V(sg * (xm(.95) + on * 2), ye - .010, -.095 + (ze + .095) * .74), V(sg * xm(.90), ye + .010, ze)], w=w * K, t=t * K, out=('c', V(0, .03, -.05)), prof='nape', nr=21))
        o.append(ciocche(f'ciocche_{c}', L, C[f'capeHF{c}'], 3 + (sg > 0))); L = []
        for i in range(8): u = i / 7; y0 = -.004 + .085 * u; x1 = .108 - .020 * u; y1 = .012 + .085 * u; xe = .255 - .150 * u + .03 * R_.random(); ye = .125 + .085 * u; ze = -.62 - .20 * np.sin(u * 3.1) - .10 * R_.random(); on = .024 * np.sin(i * 2.2); L.append(dict(P=[V(sg * .003, y0, .131 - .42 * max(y0 - .02, 0)), V(sg * x1 * .74, y1 * .8, .100), V(sg * (x1 + .012), y1 + .014, .010), V(sg * (x1 + .034 + on), y1 + .040, -.125), V(sg * (xe - .026 - on), ye + .010, ze * .50), V(sg * (xe + .012 + on), ye + .028, ze * .76), V(sg * (xe - .02 + .035 * np.cos(i)), ye + .040, ze)], w=(.0310 - .004 * u) * K, t=.0165 * K, out=('c', V(0, .03, -.05)), prof='nape', nr=17))
        o.append(ciocche(f'chioma_{c}', L, C[f'capeH{c}'], 11 + (sg > 0)))
    L = []
    for i in range(9): u = i / 8 * 2 - 1; ze = -.95 + .20 * abs(u) + .10 * (R_.random() - .5); on = .020 * np.sin(i * 1.9); L.append(dict(P=[V(.030 * u, .060, .122 - .02 * abs(u)), V(.074 * u, .114, .080), V(.096 * u, .146, -.020), V(.110 * u + on, .160, -.140), V(.112 * u - on, .176, ze * .46), V(.130 * u + on, .196, ze * .76), V(.118 * u + .030 * np.sin(i * 2.6), .214, ze)], w=.0330 * K, t=.0170 * K, out=('c', V(0, .02, -.05)), prof='nape', nr=17))
    o.append(ciocche('chioma', L, C['capeHB'], 21)); return o


def ora_aureola(R):
    B = R['B']; c = B.HO; X = M3(-10); n_ = X[:, 1]; o = []; P = lambda a, r, y=0.: c + X @ a_(np.sin(a) * r, y, np.cos(a) * r); o.append(pezzi('disco', 'body', [tornio(c, -n_, [(.0001, -.020), (.300, -.020), (.420, -.014), (.446, .000), (.420, .014), (.300, .020), (.0001, .022)], 48)], 'halo', .9)); L = [tubo([P(a, .462) for a in np.linspace(0, 2 * np.pi, 61)], [.0260] * 61, 8, None, k=0, chiuso=True), tubo([P(a, .540) for a in np.linspace(0, 2 * np.pi, 61)], [.0110] * 61, 5, None, k=0, chiuso=True)]
    for i in range(24):
        a = i / 24 * 2 * np.pi; l = (.285 if i % 6 == 0 else .205 if i % 2 == 0 else .110); s = .030 if i % 2 == 0 else .020
        if i % 2 == 0: L.append(tubo([P(a, .455), P(a + .050, .455 + l * .30), P(a - .030, .455 + l * .62), P(a + .012, .455 + l)], [.0240, s * 1.15, s * .78, .0014], 7, 9, k=1, piatto=.42, su=n_))
        else: L += [tubo([P(a, .470), P(a, .470 + l)], [.0130, .0050], 5, 2, k=1), tornio(P(a, .475 + l), n_, [(.0001, -.020), (.0170, -.013), (.0240, 0), (.0170, .013), (.0001, .020)], 9, k=2)]
    o.append(pezzi('raggi', 'body', L, 'halo', .9)); o.append(pezzi('corona', 'body', [tubo([P(a, .436, -.012) for a in np.linspace(0, 2 * np.pi, 61)], [.0115] * 61, 5, None, chiuso=True), tubo([P(a, .436, .012) for a in np.linspace(0, 2 * np.pi, 61)], [.0115] * 61, 5, None, k=1, chiuso=True)], 'halo', .8)); return o


def ora_busto(R):
    B = R['B']; Z = B.Z; H = B.H; o = []; f0 = lambda g: smin(H.body(g, False), ell(g.mirror(), (.082, -.092, Z(1.375)), (.092, .070, .094)), .045); g = G((-.32, -.24, Z(.97)), (.32, .22, Z(1.60)), .0084); m = g.mirror(); b = f0(g) - .010; o.append(sdf('corpetto', 'body', smax(smax(b, -manica(m, B, .035, .095), .012), np.maximum(g.z - Z(1.570) + .10 * np.abs(g.x), Z(1.0) - g.z), .006), g, ['pelvis', 'spine', 'chest', 'clav_l', 'clav_r'], 3000, 1.0)); f = _pt(B, f0); AS = B.S
    # mezzaluna d'oro sul petto, cintura con il disco, alto colletto a corna di luna
    P = [sulla(f, [a_(np.sin(a) * .150, -.15, Z(1.500) - np.cos(a) * .120)] * 3, 3, .024)[1] for a in np.radians(np.linspace(-128, 128, 17))]; L = [tubo(P, [.0030, .0150, .0250, .0320, .0350, .0320, .0250, .0150, .0030], 8, 27, k=0, piatto=.42, su=(0, -1, 0))]; c = sulla(f, [a_(0, -.15, Z(1.408))] * 3, 3, .030)[1]; L.append(tornio(c, (0, -1, .05), [(.0001, .016), (.030, .014), (.032, .022), (.042, .020), (.044, .000), (.0001, -.01)], 18, k=2)); L += [tubo([c - a_(0, 0, .045 + .0 * i), c - a_(-.0 * i, 0, .11), c - a_(0, -.01, .165)], [.0060, .0150, .0010], 5, 4, k=1) for i in (0,)]; o.append(pezzi('collana', 'body', L, 'chest', 1.1))
    g = G((-.25, -.22, Z(1.02)), (.25, .20, Z(1.18)), .0070); b = f0(g); z = g.z - Z(1.095) - .28 * np.abs(g.x) * 0 + .10 * np.clip(-g.y, 0, 1) * (1 - 5 * np.abs(g.x)); d = smax(shell(b, .004, .026), np.abs(z) - .030, .005); d = np.minimum(d, smax(shell(b, .004, .032), np.abs(np.abs(z) - .030) - .007, .003)); o.append(sdf('cintura', 'body', d, g, ['pelvis', 'spine'], 1500, 1.0, 1)); c = sulla(f, [a_(0, -.16, Z(1.098))] * 3, 3, .066)[1]; L = [tornio(c, (0, -1, .10), [(.0001, .012), (.056, .010), (.059, .020), (.075, .018), (.080, .000), (.070, -.010), (.0001, -.012)], 26, k=0)]
    for i in range(12): a = i / 12 * 2 * np.pi; e = M3(-5.7) @ a_(np.sin(a), 0, np.cos(a)); l = .070 if i % 2 == 0 else .038; L.append(tubo([c + e * .072, c + e * (.076 + l * .45), c + e * (.076 + l) + a_(0, .025 * abs(e[0]), 0)], [.0120, .0140, .0010], 6, 4, k=1, piatto=.55, su=(0, -1, 0)))
    o.append(pezzi('sole', 'body', L, ['pelvis', 'spine'], 1.1)); L = []
    for sg in (1, -1):
        u, v = np.meshgrid(np.linspace(0, 1, 23), np.linspace(0, 1, 9), indexing='ij'); a = np.radians(26 + 118 * u); h = .060 + .540 * np.clip(np.sin(np.clip((u - .06) / .94, 0, 1) ** 1.20 * np.pi), 0, 1) ** 1.25; r = .150 + .030 * np.sin(a) + (.150 * v + .070 * v ** 3) * (.35 + .65 * np.sin(np.clip(u * 1.1, 0, 1) * np.pi / 2)); p = np.stack([sg * np.sin(a) * r * 1.16, .012 - np.cos(a) * r * .92 + .10 * v * u, Z(1.500) - .012 + h * v - .030 * np.sin(a)], -1); O_ = np.stack([sg * np.sin(a), -np.cos(a), 0 * a - .2], -1); v_, q_, at, uu = slab(p, .012, np.stack([(u * 2 - 1).ravel(), (h * (1 - v)).ravel(), v.ravel()], 1), O_); L.append((v_, q_, at, uu))
    o.append(pezzi('colletto', 'body', L, (['chest', 'clav_l', 'clav_r'], .06), .9)); return o


def _petalo(a0, la, z0, z1, r0, r1, nu=13, nv=15, ric=.10, cv=.030, k=0, sg=0.):
    """Pannello a mezzaluna: largo a meta', punta che gira di lato e si arriccia in fuori. attr = (u, distanza dal bordo, v, rovescio)."""
    u, v = np.meshgrid(np.linspace(-1, 1, nu), np.linspace(0, 1, nv), indexing='ij'); w = la * (.62 + .62 * np.sin(np.clip(v * 1.05, 0, 1) * np.pi * .62) ** 1.4) * np.sqrt(np.clip(1 - v ** 5, 0, 1)); a = np.radians(a0) + w * u + sg * .30 * v ** 3; kr = np.clip(v, 0, 1) ** 1.15; rx, ry = r0[0] + (r1[0] - r0[0]) * kr, r0[1] + (r1[1] - r0[1]) * kr; off = cv * (1 - u * u) * (.3 + v) + ric * v ** 5 + .012 * k; p = np.stack([np.sin(a) * (rx + off), -np.cos(a) * (ry + off), z0 + (z1 - z0) * v + .10 * v ** 7], -1); e = np.minimum(w * (1 - np.abs(u)) * (r0[0] * .5 + rx * .5), (1 - v) * abs(z1 - z0)); O_ = np.stack([np.sin(a), -np.cos(a), 0 * a + .2], -1); return slab(p, .011, np.stack([u.ravel(), e.ravel(), v.ravel()], 1), O_)


def ora_veste(R):
    B = R['B']; Z = B.Z; o = []; W_ = (GAMBE, .17); o.append(gonna('sottana', Z(1.05), .05, (.165, .128), (.560, .540), W_, 13, .075, lambda u: punte(u, 11, 3, .66, 1.05), (-180, 180), 91, 19, sd=3, uvk=.55, pw=1.25, th=.010)); w = near
    for n, L in (('petali', [_petalo(a, .40, Z(1.075), .30 + .10 * (i % 2), (.172, .136), (.590, .570), k=1 + i % 2, sg=1 if i % 2 else -1, nu=13, nv=17) for i, a in enumerate((0, 52, 103, 154, 206, 257, 308))]), ('falde', [_petalo(a, .30, Z(1.090), Z(.70) - .06 * (i % 2), (.180, .146), (.340, .310), k=3, sg=1 if a > 0 else -1, ric=.07, nu=11, nv=11) for i, a in enumerate((38, 78, 122, 168, -38, -78, -122, -168))])):
        for i, l in enumerate(L): l[2][:, 2] = np.clip(l[2][:, 2], 0, .999) + i
        o.append(pezzi(n, 'body', L, W_, .62 if n == 'petali' else .75))
    gq = G((0, 0, 0), (.1, .1, .1), .05); o.append(mantello('mantello', B, .190, .58, .20, fit=fuori(lambda x, y, z: ell(cp(gq, x=x, y=y, z=z), (0, .0, Z(1.30)), (.27, .180, .33)), .010, 6, .02), wide=1.80, nf=7, amp=.060, lo=.52, hi=1.06, np_=3, su=.110, stringe=.66, nu=49, nv=25, sd=6, th=.011, uvk=.62)); g = G((.0, -.36, -.02), (.24, .14, .40), .0062); A, T = B.A, B.T; d = smin(cone(g, B.G * .32 + A * .68, A, .058, .044), cone(g, A + (0, .012, -.02), T + (0, -.040, .010), .046, .028), .03); d = smin(d, cone(g, T + (0, -.040, .010), T + (.004, -.150, -.004), .028, .006), .02); o += both([('scarpa', 'body', d, g, (['shin_l', 'foot_l'], .02), 700, .9)]); return o


def ora_braccia(R):
    B = R['B']; o = []; B2 = B.secondo(); Z = B.Z
    for b, x, sp in ((B, '', 1.0), (B2, '2', .94)):
        S, E, R_, N, AX, OUT = b.S, b.E, b.R, b.N, b.AX, b.OUT; wb = [f'uarm{x}_l', f'farm{x}_l']; g = G(np.minimum(S, R_) - .10, np.maximum(S, R_) + .10, .0074); d = smin(cone(g, S, E, .064 * sp, .047 * sp), cone(g, E, R_, .049 * sp, .035 * sp), .015); d = smin(d, ell(g, S * .5 + E * .5 + (0, -.012, 0), (.055 * sp, .052 * sp, .15), look(E - S)), .02); d = smin(d, ell(g, E * .74 + R_ * .26, (.052 * sp, .050 * sp, .13), look(R_ - E)), .02); o += both([(f'braccio{x}', 'body', d, g, (wb, .02), 1000, .9)]); L = []
        for p0, p1, u, r, h in ((S, E, .46, .062, .030), (E, R_, .86, .046, .026), (E, R_, .06, .056, .018)): q = p0 + (p1 - p0) * u; L.append(tornio(q, p1 - p0, [(r * sp, -h), (r * sp + .010, -h), (r * sp + .015, -h * .55), (r * sp + .007, -h * .30), (r * sp + .007, h * .30), (r * sp + .015, h * .55), (r * sp + .010, h), (r * sp, h)], 16))
        o += due(pezzi(f'monili{x}_l', 'body', L, (wb, .012), 1.0)); gm = G(R_ + (-.13, -.19, -.38), R_ + (.33, .19, .15), .0052); d, un = mano_aperta(b, gm, 1.22, .0112, 1.28, .62 if x else .85, .92); ap = sdf(f'mano{x}_l', 'body', d, gm, f'hand{x}_l', 1500, 1.1, 1); un_ = pezzi(f'unghie{x}_l', 'body', [tubo([p - v * .012, p + v * .040, p + v * .092 + a_(0, 0, -.006)], [.0165, .0120, .0008], 6, 4) for p, v in un], f'hand{x}_l', 1.0); o += [ap, un_]
        if x: o += [specchia(ap), specchia(un_)]; ax = nz(N - R_); q = R_ + ax * .150 - OUT * .185; P = [tornio(q, (0, -1, 0), [(.082 * np.sin(t) + .0001, -.082 * np.cos(t)) for t in np.linspace(0, np.pi, 13)], 18)]; o += due(pezzi('globo_l', 'body', P, 'hand2_l', 1.0)); o += due(pezzi('orbita_l', 'body', [anello(q, OUT * .8 + a_(0, .55, .2), .118, .0085, 5, 30, 0), anello(q, OUT * .8 + a_(0, -.45, .1), .140, .0045, 4, 30, 1)], 'hand2_l', .9))
        else:   # la destra stringe la falce
            man = 1.30; m_ = cp(gm, x=R_[0] + (gm.x - R_[0]) / man, y=R_[1] + (gm.y - R_[1]) / man, z=R_[2] + (gm.z - R_[2]) / man); p = sdf('mano_l', 'body', B.H.hand(m_) * man, gm, 'hand_l', 1400, 1.1, 1); o.append(specchia(p))
    # spalline: due mezzelune d'oro a corna in su e una manica corta a petali
    S, AX = B.S, B.AX; c = S + a_(.050, .0, .048); X = M3(0, 26) @ M3(0, 0, 0); L = []; 
    for y, r, w in ((-.010, .205, .036), (.030, .150, .024)): P = [c + X @ a_(np.sin(a) * r, y, -np.cos(a) * r + r * .62) for a in np.radians(np.linspace(-142, 142, 19))]; L.append(tubo(P, [.0016, w * .55, w * .90, w * 1.10, w * 1.18, w * 1.10, w * .90, w * .55, .0016], 8, 31, k=0, piatto=.50, su=(0, -1, 0)))
    L.append(tornio(c + X @ a_(0, -.030, .02), (0, -1, 0), [(.0001, .030), (.030, .024), (.042, .004), (.044, -.030), (.0001, -.040)], 14, k=2)); o += [mezzo(p, f'clav_{s}', f'uarm_{s}', .6) for p, s in zip(due(pezzi('luna_l', 'body', L, 'uarm_l', 1.0)), 'lr')]; o += due(manicone('manica_l', S - AX * .03, S + (B.E - S) * .62, .076, .175, .10, (['clav_l', 'uarm_l'], .04), 6, .030, lambda u: punte(u, 6, 2, .60, 1.10), 4, 43, 11, e1=B.OUT, pw=1.2, uvk=.9)); return o


CUSTODI = dict(boss_king=([re_testa, re_busto, re_spalle, re_braccia, re_vesti, re_gambe, re_manto], {'tieni': ('cuore', 'coppa')}), boss_jailer=([car_testa, car_corpo, car_catene, car_spalle, car_braccia, car_vita, car_gambe], {'tieni': ('recluso', 'lumi', 'occhi', 'serratura', 'toppa', 'braci')}), boss_oracle=([ora_testa, ora_capelli, ora_aureola, ora_busto, ora_veste, ora_braccia], {}))
