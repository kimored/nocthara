"""Armi di mostri e custodi: impugnatura nell'origine, lama verso -Y (davanti), piatto nel piano XY; bastone, arco e falce stanno in piedi lungo Z.
Si costruiscono come i mostri: bash mostro.sh sword shield ..."""
from mostridef import *; from forma import *
CX = lambda n, L, uvk=1.: pezzi(n, 'body', L, 'root', uvk)
SD = lambda n, d, g, tris, uvk=1., *k: sdf(n, 'body', d, g, 'root', tris, uvk, *k)
anello = lambda c, ax, R, r, m=6, n=24, k=0, su=None: (lambda Q, a: tubo(a_(*c) + np.outer(np.cos(a), Q[:, 0]) * R + np.outer(np.sin(a), Q[:, 1]) * R, [r] * len(a), m, None, k=k, chiuso=True))(np.asarray(look(ax), float), np.linspace(0, 2 * np.pi, n + 1))


def piatto(g, x, y, w, L, t, filo=.55, spina=None):
    """Lama piatta: x scarto dall'asse, y 0..L dal tallone, w mezza larghezza (campo), t mezzo spessore al centro. Restituisce (distanza, frazione 0 centro .. 1 filo)."""
    e = np.abs(x) / np.maximum(w, 1e-4); b = t * np.clip((1.02 - e) / filo, .10, 1); d2 = np.maximum((np.abs(x) - w) * .85, np.maximum(-y, y - L)); return smax(d2, np.abs(g.z) - b, .0008), e


def presa(a, b, r, nr=10, k=0): return tubo([(0, a, 0), (0, a * .6 + b * .4, 0), (0, b, 0)], [r * .92, r * 1.10, r * .90], 9, nr, k=k)
def raggi(c, n, u, v, R0, l, r, alt=.55, a0=0., k=1, piatto_=.5, spess=None):
    """Corona: punte piatte attorno a c nel piano (u, v)."""
    c, u, v = a_(*c), a_(*u), a_(*v); nn = np.cross(u, v); o = []
    for i in range(n): a = a0 + i / n * 2 * np.pi; e = u * np.cos(a) + v * np.sin(a); L = l * (1 if i % 2 == 0 else alt); o.append(tubo([c + e * R0, c + e * (R0 + L * .30), c + e * (R0 + L)], [r * .55, r * (1 if i % 2 == 0 else .75), r * .05], 6, 4, k=k, piatto=piatto_, su=nn))
    return o


def prof_spada(gx, gy): y = -(gy + .062); u = np.clip(y / .815, 0, 1); w = .0285 + .0150 * np.sin(np.clip(u * 1.02, 0, 1) * np.pi * .78) ** 2.2 - .006 * np.exp(-(u / .05) ** 2); return gx - .016 * np.sin(u * np.pi * .9), y, u, w
def prof_spadone(gx, gy): y = -(gy + .085); u = np.clip(y / 1.225, 0, 1); w = (.0640 + .0060 * np.sin(u * 14 + 1) * (u < .85)) * np.clip((1 - u) / .155, 0, 1) ** .62 + .0004; return gx - .006 * np.sin(y * 9), y, u, w
def prof_falce(gy, gz):
    """Mezzaluna attorno a un centro a meta' asta: (scarto dalla mezzeria: + dorso, - filo; avanzamento 0..1; mezza larghezza)."""
    dy, dz = -(gy - .02), gz - .50; a = np.degrees(np.arctan2(dy, dz)); t = np.clip(a / 96, 0, 1); r = np.hypot(dy, dz); rc = .985 + .145 * t ** 1.4; w = .188 * np.clip(1 - t, 0, 1) ** .62 * (.80 + .85 * t * (1 - t)) + .0012; return r - rc, a / 96, w
# ---------------------------------------------------------------- guardia d'ossa
def spada(R):
    g = G((-.085, -.905, -.022), (.085, -.050, .022), .0030); L = .815; x, y, u, w = prof_spada(g.x, g.y); d, e = piatto(g, x, y, w, L, .0092)
    zz = .010 * (np.abs(((g.x * 38 + .2) % 1) * 2 - 1) - .5); d = smax(d, (y - (L - .055) - 1.15 * x + zz) * .65, .001)   # punta spezzata
    for y0, sx, q in ((.215, 1, .017), (.455, 1, .024), (.330, -1, .013), (.585, -1, .015)): d = np.maximum(d, -(np.abs(y - y0) * .75 - .62 * (x * sx - w + q)))   # tacche
    d = np.maximum(d, -np.maximum(np.abs(x) - .0070, np.maximum(.0058 - np.abs(g.z), np.maximum(.03 - y, y - .50)))); o = [SD('lama', d, g, 1500, 1.5, 0)]
    L_ = [tubo([(0, -.060, 0), (sx * .040, -.058, 0), (sx * .080, -.070, 0), (sx * .112, -.098, 0)], [.0165, .0150, .0125, .0070], 7, 7, piatto=.72) for sx in (1, -1)] + [tornio((0, -.060, 0), (0, 0, 1), [(.0004, -.0165), (.026, -.0150), (.0310, -.008), (.0310, .008), (.026, .0150), (.0004, .0165)], 14, k=1)]; o.append(CX('elsa', L_, 1.4)); o.append(CX('presa', [presa(-.045, .076, .0165)], 1.3))
    o.append(CX('pomo', [tornio((0, .070, 0), (0, 1, 0), [(.0004, -.004), (.0145, .0), (.0165, .008), (.0235, .018), (.0255, .030), (.0205, .043), (.0100, .050), (.0004, .052)], 10)], 1.3)); L_ = []
    for i, (dx, l, w0) in enumerate(((.008, .150, .017), (-.010, .105, .014))):
        s, t = np.meshgrid(np.linspace(0, 1, 7), np.linspace(-1, 1, 4), indexing='ij'); p = np.stack([dx + .018 * np.sin(s * 5 + i * 2) * s + w0 * t * (1 - .25 * s) * .3, .062 + .035 * s + .012 * np.sin(s * 4 + i) + w0 * t * .8, -.012 - l * s - .018 * (t > .5) * (s > .9)], -1); L_.append(slab(p, .0045, np.stack([t.ravel(), ((1 - s) * l).ravel(), s.ravel()], 1), a_(1, 0, 0)))
    o.append(CX('nastro', L_, 1.0)); return o


def _morso(x, z): return (np.hypot((x - .262) / .100, (z - .205) / .112) - 1) * .10 - .012 * (np.abs(((np.arctan2(z - .205, x - .262) * 3.2) % 1) * 2 - 1) - .5)
def scudo(R):
    g = G((-.35, -.150, -.35), (.35, .010, .35), .0056); r = np.hypot(g.x, g.z); y0 = -.118 + .50 * r * r; s = np.abs(g.y - y0); m = _morso(g.x, g.z); cr = np.abs(g.x + .045 - .25 * g.z - .008 * np.sin(g.z * 60)) - .0035 + 9 * np.clip(-g.z - .02, 0, 1) + 9 * np.clip(.10 - r, 0, 1); d = smax(smax(s - .0100, r - .318, .003), -m, .002); d = np.maximum(d, -cr); o = [SD('legno', d, g, 2200, 1.0)]
    rim = smax(np.sqrt(np.maximum(np.abs(r - .312) - .0150, 0) ** 2 + np.maximum(np.abs(g.y - y0) - .0110, 0) ** 2) - .0050, -(m + .012), .002); o.append(SD('orlo', rim, g, 1300, 1.0)); a = np.radians(np.arange(8) * 45 + 100); L = []
    for t in a:
        p = a_(np.cos(t) * .312, 0, np.sin(t) * .312); p[1] = -.118 + .5 * .312 ** 2 - .012
        if _morso(p[0], p[2]) > .03: L.append(tornio(p, (np.cos(t) * -.25, -1, np.sin(t) * -.25), [(.0145, -.004), (.0130, .006), (.0070, .012), (.0004, .0135)], 7))
    o.append(CX('borchie', L, 1.0)); prof = [(.0980, .0), (.0960, .010), (.0800, .014), (.0770, .020), (.0700, .046), (.0500, .068), (.0260, .078), (.0004, .081)]; o.append(CX('umbone', [tornio((0, -.112, 0), (0, -1, 0), prof, 20)], 1.1))
    q = freccia(a_(-.150, -.102, .145), nz(a_(-.42, -1, .52)), .170, .0068, .075, .028, .3) + freccia(a_(.095, -.108, -.150), nz(a_(.10, -1, .62)), .125, .0068, .0, .0, 1.1)[:1]; o.append(CX('frecce', q, 1.0))
    o.append(CX('cinghie', [tubo([(-.085, -.085, dz), (-.070, -.012, dz), (.0, .016, dz), (.070, -.012, dz), (.085, -.085, dz)], [.0125] * 5, 6, 10, piatto=1.0) for dz in (0, .1)], .8)); return o


# ---------------------------------------------------------------- arciere: due costole e una corda di fuoco fatuo
def arco(R):
    g = G((-.045, -.115, -.012), (.045, .125, .745), .0042); P = [(0, .004, 0), (0, -.050, .155), (0, -.048, .330), (0, .000, .500), (0, .056, .628), (0, .066, .690), (0, .030, .728)]; c = curve(P, 15); r = np.interp(np.linspace(0, 1, 15), [0, .12, .30, .55, .80, .90, 1], [.0200, .0290, .0265, .0215, .0170, .0205, .0060]); d = path(g, c, r, .010, ((1, 0, 0), .78))
    d = smin(d, path(g, [(0, -.050, .240), (0, -.082, .275), (0, -.092, .325)], [.0190, .0130, .0024], .006), .010); d = smin(d, path(g, [(0, -.026, .420), (0, -.060, .468), (0, -.064, .515)], [.0155, .0105, .0020], .005), .008); d = smax(d, -cone(g, (0, .010, .20), (0, .022, .46), .0065, .0065), .004)
    a = SD('costola', d, g, 1300, 1.2); b = dict(a); m = a_(1, 1, -1); b['n'] = 'costola2'; b['v'] = (a['v'] * m).astype(F); b['N'] = (a['N'] * m).astype(F); b['f'] = a['f'][:, ::-1]; b['hi'] = [(a['hi'][0] * m).astype(F), (a['hi'][1] * m).astype(F), a['hi'][2]]; o = [a, b]
    L = [tubo([(0, .004, -.078), (0, .002, 0), (0, .004, .078)], [.0250, .0285, .0250], 9, 7)] + [tubo([(0, y0, z0), (0, y1, z1)], [.0300, .0290], 9, 3) for y0, z0, y1, z1 in ((-.052, .175, -.053, .215), (-.052, -.175, -.053, -.215), (-.014, .455, -.002, .490), (-.014, -.455, -.002, -.490))]; o.append(CX('legature', L, 1.0)); o.append(CX('corda', [tubo([(0, .062, .672), (0, .058, 0), (0, .062, -.672)], [.0060, .0060, .0060], 5, 3)], .8)); L = []
    for i, (z0, sx) in enumerate(((-.720, 1), (-.700, -1))): s, w = np.meshgrid(np.linspace(0, 1, 5), np.linspace(-1, 1, 3), indexing='ij'); p = np.stack([sx * .010 + sx * .012 * s, .040 + .022 * w * np.sin(np.clip(s + .15, 0, 1) * np.pi) ** .7 + .01 * s, z0 + .01 - (.115 - .03 * i) * s], -1); L.append(slab(p, .0042, np.stack([1 - s.ravel(), (w.ravel() + 1) / 2, np.ones(s.size)], 1)))
    o.append(CX('piume', L, 1.0)); return o


def freccia_(R):
    L = freccia((0, -.340, 0), (0, 1, 0), .735, .0072, .165, .036, .52); q = [CX('asta', L, 1.0)]; g = G((-.034, -.450, -.016), (.034, -.318, .016), .0020); y = -(g.y + .335); L_ = .108; u = np.clip(y / L_, 0, 1); w = .0275 * (1 - u) ** .85 + .0006; d, e = piatto(g, g.x, y + .018, w, L_ + .018, .0080, .9); d = np.maximum(d, -(np.hypot(np.abs(g.x) - .020, y + .020) - .0165)); d = smin(d, cone(g, (0, -.322, 0), (0, -.360, 0), .0095, .0060), .004); q.append(SD('punta', d, g, 420, 1.3, 0)); return q


# ---------------------------------------------------------------- cavaliere annegato: un'ancora diventata spada
def spadone(R):
    g = G((-.115, -1.330, -.028), (.115, -.070, .028), .0042); L = 1.225; x, y, u, w = prof_spadone(g.x, g.y); d, e = piatto(g, x, y, w, L, .0135, .60); d = np.maximum(d, -np.maximum(np.abs(x) - .0165, np.maximum(.0075 - np.abs(g.z), np.maximum(.02 - y, y - .80))))
    for y0, sx, q in ((.360, 1, .034), (.520, -1, .022), (.700, 1, .020), (.905, -1, .036), (.250, -1, .016)): d = np.maximum(d, -(np.abs(y - y0) * .62 - .70 * (x * sx - w + q) + .003 * np.sin(y * 300)))
    for y0, x0, r in ((.615, .030, .0135), (.985, -.018, .011)): d = np.maximum(d, -(np.hypot(y - y0, x - x0) - r))
    o = [SD('lama', d, g, 2600, 1.3, 0)]; g = G((-.235, -.150, -.034), (.235, .110, .034), .0040); m = g.mirror(); d = path(m, [(0, -.095, 0), (.075, -.098, 0), (.142, -.070, 0), (.186, -.012, 0), (.200, .040, 0)], [.0270, .0235, .0210, .0180, .0130], .012, ((0, 0, 1), .80)); p = np.array([(.150, .010), (.232, .028), (.206, .098)]); x, y_ = m.x, m.y; f = None
    for i in range(3): a, b = p[i], p[(i + 1) % 3]; n = a_(b[1] - a[1], a[0] - b[0]); n = n / np.linalg.norm(n); q = (x - a[0]) * n[0] + (y_ - a[1]) * n[1]; f = q if f is None else np.maximum(f, q)
    d = smin(d, smax(f, np.abs(m.z) - .0115 * np.clip(.4 - f / .02, .25, 1), .002), .006); d = smin(d, box(g, (0, -.090, 0), (.046, .034, .0235), .010), .008); o.append(SD('ancora', d, g, 1700, 1.2)); o.append(CX('presa', [presa(-.060, .205, .0205, 14)], 1.1)); o.append(CX('anello', [tornio((0, .196, 0), (0, 1, 0), [(.0004, -.004), (.0215, .0), (.0255, .010), (.0235, .024), (.0120, .032), (.0004, .034)], 10), anello((0, .262, 0), (0, 0, 1), .0360, .0088, 7, 20, 1)], 1.1))
    L_ = [((.040, -.150, .0150), (.2, 0, 1), .0165), ((.014, -.176, .0140), (0, -.2, 1), .0125), ((.052, -.186, .0120), (.4, 0, 1), .0115), ((-.030, -.215, .0135), (-.2, 0, 1), .0150), ((-.012, -.246, .0135), (0, 0, 1), .0100), ((-.044, -.155, -.0140), (-.2, 0, -1), .0160), ((.020, -.205, -.0145), (.1, 0, -1), .0130), ((.046, -.170, -.0130), (.4, .1, -1), .0110), ((-.058, -.500, .0060), (-.8, 0, .6), .0120), ((.060, -.830, .0050), (.8, 0, .5), .0105)]; o.append(CX('cirripedi', cirripedi(L_, 8), 1.0)); o.append(CX('corallo', corallo((-.052, -.125, .010), (-.62, -.62, .28), .078, .0110, 2, 4) + corallo((.030, -.128, -.012), (.42, -.75, -.42), .062, .0090, 1, 9), 1.0)); return o


# ---------------------------------------------------------------- officiante: asta e sole nero
def bastone(R):
    o = [CX('asta', [tubo([(0, 0, -.900), (.010, .004, -.45), (-.008, -.003, .10), (.004, 0, .50), (0, 0, .800)], [.0130, .0165, .0175, .0165, .0190], 9, 26)], 1.0)]; L = [tornio((0, 0, z), (0, 0, 1), [(.0160, -.020), (.0250, -.014), (.0215, -.006), (.0275, .0), (.0215, .006), (.0250, .014), (.0160, .020)], 10, k=i) for i, z in enumerate((-.700, -.120, .125, .560, .745))] + [tornio((0, 0, -.900), (0, 0, -1), [(.0190, -.030), (.0220, -.010), (.0150, .004), (.0004, .052)], 9)]
    c = a_(0, 0, .960); L.append(tubo([c + a_(np.cos(t) * .160, 0, np.sin(t) * .160) for t in np.linspace(-np.pi / 2 - 2.55, -np.pi / 2 + 2.55, 31)], [.0040, .0120, .0175, .0215, .0175, .0120, .0040], 7, None, piatto=1.)); L += [q for i, q in enumerate(raggi(c, 14, (1, 0, 0), (0, 0, 1), .172, .095, .0185, .60, np.pi / 2)) if abs(((i / 14 * 2 * np.pi + np.pi / 2 + np.pi / 2) + np.pi) % (2 * np.pi) - np.pi) < 2.5 and i != 7]; L += [tubo([(0, 0, .790), (0, sy * .046, .845), (0, sy * .062, .920)], [.0140, .0100, .0024], 6, 5) for sy in (1, -1)]; o.append(CX('sole', L, 1.1))
    o.append(CX('sfera', [tornio(c, (0, -1, 0), [(.0760 * np.sin(t) + .0001, -.0760 * np.cos(t)) for t in np.linspace(0, np.pi, 11)], 18)], 1.2)); o.append(CX('corona', [anello(c, (0, 1, 0), .0920, .0085, 6, 30)], 1.0)); L = []
    for i, (sx, l) in enumerate(((1, .300), (-1, .235))):
        s, t = np.meshgrid(np.linspace(0, 1, 9), np.linspace(-1, 1, 4), indexing='ij'); p = np.stack([sx * (.018 + .030 * np.sin(s * 2.6)) + .012 * np.sin(s * 7 + i), .018 * t * (1 + .5 * s) + .010 * np.sin(s * 6 + i * 2), .748 - l * s - .030 * np.abs(t) * (s > .95)], -1); L.append(slab(p, .0045, np.stack([t.ravel(), ((1 - s) * l).ravel(), s.ravel()], 1), a_(sx, 0, 0)))
    o.append(CX('nastri', L, 1.0)); return o


# ---------------------------------------------------------------- Vhorgast: la spina dorsale di un gigante
def spina(R):
    o = []; L = 2.28; y0 = -.150; ys = lambda u: y0 - u * L; hw = lambda u: np.interp(u, [0, .06, .20, .55, .84, 1], [.070, .118, .150, .128, .096, .010]); g = G((-.13, -2.36, -.030), (.13, -.12, .030), .0085); y = -(g.y - y0); u = np.clip(y / L, 0, 1); w = np.interp(u, [0, .06, .20, .55, .84, .97], [.045, .080, .104, .088, .062, .004]); d, e = piatto(g, g.x, y, w, L * .93, .0150, .7); o.append(SD('anima', d, g, 700, 1.0, 1)); n = 11
    g = G((-.185, -2.44, -.052), (.185, -.12, .052), .0062); m = g.mirror(); d = None
    for i in range(n): t = .035 + .072 * i; c = ys(t); W = hw(t + .03); r = np.interp(t, [0, .8], [.0330, .0225]); q = path(m, [(.0, c, 0), (W * .55, c - .030, 0), (W * 1.02, c - .092, 0), (W * 1.10, c - .165, 0)], [r, r * .86, r * .66, r * .10], .012, ((0, 0, 1), .62)); d = q if d is None else smin(d, q, .008)
    d = smax(d, -(np.abs(g.z) - .0010 + 9 * (m.x < .012)), .001) if False else d; o.append(SD('costole', d, g, 5200, .9)); d = None; g = G((-.062, -2.14, -.075), (.062, -.10, .075), .0056)
    for i in range(n + 1): t = .010 + .072 * i; c = ys(t); k = np.interp(t, [0, .85], [1.0, .70]); q = smin(ell(g, (0, c, 0), (.040 * k, .054 * k, .036 * k)), cone(cp(g, z=np.abs(g.z)), (0, c, .020 * k), (0, c - .040 * k, .062 * k), .0170 * k, .0060 * k), .010); d = q if d is None else np.minimum(d, q)
    o.append(SD('vertebre', d, g, 2600, 1.0)); g = G((-.090, -2.470, -.030), (.090, -2.00, .030), .0050); y = -(g.y + 2.02); w = np.interp(np.clip(y / .43, 0, 1), [0, .10, .30, 1], [.030, .060, .072, .002]); d, e = piatto(g, g.x, y, w, .43, .0250, .95); d = np.maximum(d, -(np.hypot(np.abs(g.x) - .050, y - .020) - .022)); o.append(SD('punta', d, g, 700, 1.1, 1))
    # elsa: una corona rovesciata, con un teschio al centro
    L_ = [tubo([(sx * x0, -.100, 0), (sx * (x0 + .030 * (x0 > .05)), -.175 - .02 * (i == 0), 0), (sx * (x0 + .070 * (x0 > .05)), -.300 + .055 * i, 0)], [.0300, .0260, .0020], 7, 7, piatto=.62) for sx in (1, -1) for i, x0 in enumerate((.095, .180, .262))] + [tubo([(sx * .0, -.092, 0), (sx * .14, -.096, 0), (sx * .28, -.070, 0), (sx * .352, -.010, 0)], [.0360, .0340, .0280, .0070], 8, 9, piatto=.70) for sx in (1, -1)]; o.append(CX('elsa', L_, .9)); gs = G((-.105, -.235, -.030), (.105, -.020, .118), .0040); q = gs.xf((0, -.125, .034), rot(-78)); k = .86; q = cp(q, x=q.x / k, y=q.y / k, z=q.z / k); d = np.minimum(teschio(q), mandibola(q, .006)) * k; o.append(SD('teschio', d, gs, 1500, 1.2)); m = q.mirror(); o.append(SD('occhi', ell(m, (.0325, -.0560, .0010), (.0150, .012, .0130)) * k, gs, 160, .8))
    o.append(CX('presa', [presa(-.060, .330, .0370, 16)], .9)); o.append(CX('pomo', [tornio((0, .322, 0), (0, 1, 0), [(.0004, -.004), (.0360, .0), (.0440, .014), (.0360, .026), (.0500, .046), (.0480, .070), (.0260, .092), (.0004, .100)], 12)], .9)); return o


# ---------------------------------------------------------------- Maelkor: una fornace in gabbia sulla punta di un palo
def mazza(R):
    o = [CX('manico', [tubo([(0, .600, 0), (0, .10, .006), (0, -.60, -.006), (0, -1.150, 0)], [.0370, .0400, .0400, .0460], 10, 24)], .8)]; Yh = -1.360; L = [tornio((0, y, 0), (0, 1, 0), [(.040, -.036), (.058, -.028), (.058, .028), (.040, .036)], 12, k=1) for y in (-1.02, -.44, .32)] + [tornio((0, .600, 0), (0, 1, 0), [(.036, -.030), (.060, -.018), (.064, .020), (.040, .046), (.0004, .056)], 12, k=1), anello((0, .702, 0), (1, 0, 0), .0520, .0125, 7, 18, 2)]; o.append(CX('ghiere', L, .8))
    prof = [(.0004, -.052), (.150, -.052), (.215, -.040), (.246, -.018), (.246, .022), (.222, .046), (.170, .058), (.0004, .058)]; L = [tornio((sx * .275, Yh, 0), (sx, 0, 0), prof, 16, k=0) for sx in (1, -1)]; o.append(CX('teste', L, .8)); L = []
    for sx in (1, -1):
        for i in range(6): a = i / 6 * 2 * np.pi + .3; p = a_(sx * .330, Yh + np.cos(a) * .148, np.sin(a) * .148); L.append(tubo([p, p + (sx * .040, 0, 0), p + (sx * .118, np.cos(a) * .020, np.sin(a) * .020)], [.0430, .0360, .0020], 6, 4))
        L.append(tubo([(sx * .330, Yh, 0), (sx * .375, Yh, 0), (sx * .470, Yh, 0)], [.0560, .0480, .0020], 7, 4))
    o.append(CX('punte', L, .8)); L = [tubo([(-.262, Yh + np.cos(a) * .196, np.sin(a) * .196), (0, Yh + np.cos(a) * .232, np.sin(a) * .232), (.262, Yh + np.cos(a) * .196, np.sin(a) * .196)], [.0215, .0235, .0215], 6, 5) for a in np.arange(10) / 10 * 2 * np.pi] + [anello((0, Yh, 0), (1, 0, 0), .236, .0180, 6, 26, 1)]; o.append(CX('sbarre', L, .8)); g = G((-.255, Yh - .20, -.20), (.255, Yh + .20, .20), .0120); d = ell(g, (0, Yh, 0), (.255, .150, .150)) - .020 * noise(g.x * 14, g.y * 14, g.z * 14, 3); o.append(SD('brace', d, g, 900, .8))
    h = np.linspace(0, 1, 60); a = h * 2 * np.pi * 3.2; P = np.stack([np.cos(a) * .066, -.98 + h * .52, np.sin(a) * .066], 1); P = np.concatenate([P, [(.072, -.40, -.05), (.085, -.35, -.13), (.080, -.33, -.22)]]); o.append(CX('catena', catena(P, .0270, .0085, 40, m=4, nr=8), .8)); o.append(CX('presa', [tubo([(0, -.300, 0), (0, 0, .004), (0, .270, 0)], [.0450, .0480, .0450], 10, 14)], .8)); return o


# ---------------------------------------------------------------- Nyxara: la falce che taglia la luna
def falce_(R):
    o = [CX('asta', [tubo([(0, .012, -1.240), (0, -.018, -.55), (0, .012, .25), (0, -.010, .95), (0, .0, 1.560)], [.0190, .0240, .0250, .0240, .0280], 9, 34)], .8)]; c = a_(0, -.010, 1.480); L = [tornio((0, y, z), (0, 0, 1), [(.0230, -.034), (.0370, -.024), (.0310, -.010), (.0420, .0), (.0310, .010), (.0370, .024), (.0230, .034)], 10) for y, z in ((.0, -1.10), (-.018, -.42), (.010, .36), (-.008, .90), (-.004, 1.24))] + [tornio((0, .012, -1.240), (0, 0, -1), [(.0270, -.030), (.0330, -.006), (.0200, .010), (.0004, .080)], 9)]
    g = G((-.034, -1.160, .330), (.034, .370, 1.800), .0072); q, t, w = prof_falce(g.y, g.z); e = np.abs(q) / w; th = .0165 * np.where(q < 0, np.clip((1.02 - e) / .80, .06, 1), np.clip((1.05 - e) / .22, .3, 1)); d = smax(np.maximum((np.abs(q) - w) * .72, np.maximum(-t, t - 1) * 1.2), np.abs(g.x) - th, .001)
    yb = g.y - .02; ub = np.clip(yb / .33, 0, 1); zc2 = 1.500 + .26 * ub ** 1.6; w2 = .150 * (1 - ub) ** .8 + .001; d2 = smax(np.maximum((np.abs(g.z - zc2) - w2) * .8, yb - .32), np.abs(g.x) - .0150 * np.clip(1.05 - np.abs(g.z - zc2) / w2, .1, 1), .001); d = np.where(g.y < .02, d, np.maximum(d2, -yb - .001)); f = np.maximum(np.hypot(g.y + .470, g.z - 1.372) - .088, .078 - np.hypot(g.y + .440, g.z - 1.338)); d = np.maximum(d, -f); d = np.maximum(d, -(np.hypot(g.y + .690, g.z - 1.215) - .030)); d = np.maximum(d, -(np.hypot(g.y + .785, g.z - 1.105) - .021)); o.append(SD('lama', d, g, 3000, 1.0, 1))
    L += [anello(c, (1, 0, 0), .1360, .0180, 7, 30)] + raggi(c, 16, (0, 1, 0), (0, 0, 1), .150, .115, .0200, .55, np.pi / 16); o.append(CX('sole', L, .9)); prof = [(.0004, -.034), (.090, -.030), (.126, -.014), (.126, .014), (.090, .030), (.0004, .034)]; o.append(CX('disco', [tornio(c, (1, 0, 0), prof, 24)], 1.0)); L = []
    for i, (sy, l) in enumerate(((1, .46), (.6, .34))):
        s, t = np.meshgrid(np.linspace(0, 1, 11), np.linspace(-1, 1, 4), indexing='ij'); p = np.stack([.028 * t * (1 + .4 * s) + .012 * np.sin(s * 6 + i), .034 * sy + .060 * np.sin(s * 2.4 + i) * s, 1.235 - l * s - .050 * np.abs(t) * (s > .95)], -1); L.append(slab(p, .0055, np.stack([t.ravel(), ((1 - s) * l).ravel(), s.ravel()], 1), a_(0, 1, 0)))
    o.append(CX('nastri', L, .9)); return o


ARMI = {n: ([f], {'arma': 1}) for n, f in dict(sword=spada, shield=scudo, bow=arco, arrow=freccia_, greatsword=spadone, staff=bastone, kingsword=spina, maul=mazza, scythe=falce_).items()}
