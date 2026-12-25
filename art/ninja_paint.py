"""Pittura del ninja, stile "inchiostro e luna": masse scure a pennello asciutto, china nei solchi scolpiti, tagli di luce lunare, stoffe di cielo notturno.
Legge cache/assassin_uv.npz (texel) e cache/assassin_geo.pkl (scultura fitta), scrive assassin_col/emi.png."""
import sys, os; H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, 'lib'))
from ninjadef import *; from ninjadef import Z as ZQ
import china; from china import *; import mani as MN; from scipy.interpolate import PchipInterpolator as Pch
china.TESTA[:] = [HC, K]
PAL.update({k: np.stack([hx(c) for c in v.split()]) for k, v in dict(   # luce, base, ombra, profonda
    cloth='3d3a68 1d1a36 100d20 07050d', pants='34315c 191632 0e0b1e 06040c', mask='2d2a4a 141125 0b0916 05040a', seta='a886ff 6d43dc 40209a 1f0d55', skin='f0bd98 c78e70 86506a 402546', ivory='ece6fb b9b0d0 7a6c9c 382f56', filo='cfc8ee 8f87ba 565088 26224a', hide='6a5272 3a2b46 21172c 0f0a16', guanto='a489b0 674d74 3c2a4a 1c1328', mano='f8cba6 dfa584 ae6c7a 5e3752', moon='ffffff c3c9ea 6f73ac 2b2a56', acciaio='9fa6d6 3f416b 232443 0f0e20', lacca='4d4a7c 211e3e 120f25 08060e',
    hair='7d6fe0 1d1738 100c22 07040d', hairw='ffffff c9c8ea 807cb8 38335f', violet='9a5ce0 45207e 260f4c 100624', cord='cfa8ff 8a50d4 482688 1d0e40', amber='fff0b0 f2a52c a4521e 4a1f1c', dark='383466 18142f 0d0a1d 06040c').items()})


# ------------------------------------------------ stoffe di notte
GR = [(0., '100a2a'), (.22, '24145e'), (.50, '5524a6'), (.78, 'a043dc'), (1., 'ee9cff')]
def night(s, m, t, u, e, sd=0, dim=1., dens=1.):
    """Cielo notturno: sfumatura a macchie, stelle a losanga, polvere. t 0..1 dal buio alla luce; (u, e) coordinate in metri sul lembo."""
    t = np.clip(t + .10 * noise(u * 16, e * 9, u * 0 + sd, 50 + sd) + .05 * s.streak(70, 3), 0, 1); q = np.round(t * 9) / 9 * .55 + t * .45; b = np.stack([np.interp(q, [g[0] for g in GR], [hx(g[1])[i] for g in GR]) for i in range(3)], 1).astype(F) * dim
    s.use(np.stack([np.clip(b * 1.35 + .07, 0, 1), b, b * hx('a08ac8'), b * hx('4a3a70')], 1), m); G_ = .017; cu, ce = np.floor(u / G_), np.floor(e / G_); fu, fe = u / G_ - cu, e / G_ - ce; H1 = lambda k: ((np.sin(cu * 127.1 + ce * 311.7 + k * 74.7 + sd * 19.3) * 43758.5453) % 1); r = H1(1); X = (fu - .25 - .5 * H1(2)) * G_; Y = (fe - .25 - .5 * H1(3)) * G_
    R = np.where(r > .93, .0070, np.where(r > .76, .0028, .0015)) * (r > 1 - .48 * dens); star = (np.sqrt(np.abs(X)) + np.sqrt(np.abs(Y)) < np.sqrt(np.maximum(R, 1e-6))) & (R > 0) & m; star |= m & (r > np.maximum(.76, 1 - .48 * dens)) & (np.hypot(X, Y) < .0009); s.over(star, 'f6f0ff'); s.em = np.maximum(s.em, star * .55); s.tw = np.maximum(s.tw, star * 1.)


def emblema(s, m, a, b, R, em=.28):
    """Simbolo di Nocthara: la lama che spezza la luna. (a, b) metri sul tessuto, b verso l'alto."""
    k = R / .105; a, b = a / k, b / k; dr = s.streak(70, 6, a_(.8, 0, .6)); zg = .0030 * np.sign(np.sin(b * 210)) * np.abs(np.sin(b * 210)) ** .5; L_ = a + zg < 0
    p, q = np.where(L_, a + .0065, a - .0015), np.where(L_, b + .0055, b); c, sn = np.cos(-.24), np.sin(-.24); p, q = p * c - q * sn, p * sn + q * c
    f = np.maximum(np.hypot(p, q) - .105, .0885 - np.hypot(p, q - .0340)); f = np.maximum(f, .0125 - np.abs(a + zg)) + .0060 * np.maximum(dr - .16, 0) * (np.hypot(p, q) > .085); mo = m & (f < 0)
    hw = np.where(b > .034, .0042, np.where(b > .026, .0230 - .35 * np.abs(a), .0088 * np.clip((b + .158) / .075, 0, 1) ** .75)); bl = np.maximum(np.abs(a) - hw, np.maximum(b - .082, -b - .158)); bl = np.minimum(bl, np.hypot(a, b - .088) - .0078); bm = m & (bl < 0)
    s.over(m & (np.abs(a + zg) < .0125) & (np.hypot(p, q) < .112) & (np.hypot(p, q - .034) > .082), '7a35d8', .75); s.over(mo, 'd7dcf8'); s.over(mo & (q < -.052 + .3 * p), 'a3a8d6'); s.over(mo & (dr > .40), '8f93c4'); s.over(bm, 'f6f2ff'); s.over(bm & (a > 0) & (b < .026), 'b98cff')
    s.line(np.where(m & ~bm, f, 1) / 1., .0018); s.line(np.where(m, bl, 1), .0018); s.em = np.maximum(s.em, mo * em * .6 + bm * em)
    for i, (x0, y0, r0, an) in enumerate(((-.052, -.118, .0085, .5), (-.030, -.142, .0055, 1.1), (.046, -.128, .0065, -.7), (-.082, -.101, .0045, .2), (.070, -.117, .0040, -.3))): X, Y = (a - x0) * np.cos(an) + (b - y0) * np.sin(an), -(a - x0) * np.sin(an) + (b - y0) * np.cos(an); h = m & (np.abs(X) / .55 + np.abs(Y) < r0); s.over(h, 'cfd4f4'); s.em = np.maximum(s.em, h * em * .6)


def lembo(s, main, w, hem='filo', hw=.0065, t0=0., t1=1., sd=0, dim=1., inn=.62, dens=1.):
    """Lembo: main = 'notte' o materiale sul dritto; rovescio sempre cielo notturno. Orlo chiaro cucito, pieghe d'inchiostro."""
    u, e, v, bk = s.a.T; b = bk > .5; ed = np.minimum((1 - np.abs(u)) * w, e); s.dir = a_(0, 0, -1); s.fr = 60.
    if main == 'notte': night(s, ~b, t0 + (t1 - t0) * v, u * w, e, sd, dim, dens)
    else: s.use(main, ~b)
    night(s, b, inn * (.25 + .75 * v), u * w, e, sd + 5, .85 * dim)
    if hem: m = (ed < hw) & ~b; s.use(hem, m); s.ov[m] = 0; s.em[m] = 0; s.line(np.where(~b, ed - hw, 1), .0016); s.line(np.where((ed < hw) & ~b, ((e + np.abs(u) * w) * 62 % 1 - .5) / 62, 1), .0009, .55)
    s.line(ed, .0022); f = np.sin(u * np.pi * 1.5 + v * 1.4 + sd); s.t += .34 * f - .18 * b
    for q, (c, a0, l) in enumerate(((-.42, .10, .9), (.10, -.10, .75), (.55, .08, .85), (-.12, .05, .5))): x = u - c - a0 * np.sin(v * 5 + q + sd); s.line(np.where(ed > hw, x * w, 1), .0036 * np.clip(1 - np.abs(v - (.15 if q < 3 else .9) - .1 * q) / l, 0, 1) ** 1.4 - .0003)
    return u, e, v, b, ed


# ------------------------------------------------ volto
MM = .001
EUP = Pch(a_(-20.5, -14, -6, 2, 10, 17, 21) * MM, a_(-2.8, .9, 3.2, 3.9, 3.6, 2.4, 1.4) * MM); EDN = Pch(a_(-20.5, -14, -6, 2, 10, 17, 21) * MM, a_(-2.8, -4.6, -5.6, -5.6, -4.3, -1.2, 1.4) * MM)
LSH = Pch(a_(-20.5, -14, -6, 2, 10, 17, 21) * MM, a_(1.0, 2.6, 3.2, 3.5, 3.7, 3.4, 2.4) * MM); BRZ = Pch(a_(6, 18, 34, 47, 56, 64) * MM, a_(14.2, 19.0, 27.5, 32.5, 31.5, 26.5) * MM); BRT = Pch(a_(6, 10, 20, 38, 50, 64) * MM, a_(2.6, 4.6, 5.0, 4.1, 2.6, .3) * MM)
def volto(s):
    X, Y, Z_ = s.L; ax = np.abs(X); fr = Y < -.03; s.use('skin'); s.th = (-.04, .74); s.amp = .16; s.fr = 150.; s.dir = a_(.25, 0, -1); s.eg = (150., 300., .30); s.cr = (150., 260.); s.aok = (.10, .18)
    an = .165; ca, sa = np.cos(an), np.sin(an); U, V = ax - .0348, Z_ - .0082; u = U * ca + V * sa; w = -U * sa + V * ca; cu = np.clip(u, -.0205, .021); up, dn = EUP(cu), EDN(cu); inn = (u > -.0205) & (u < .021) & fr
    # ombre disegnate: fascia, orbita, fianco del naso, zigomo
    s.t -= .85 * st(Z_ - .10 * ax, .0405, .0425) * fr; br = BRZ(np.clip(ax, .006, .064)); bt = BRT(np.clip(ax, .006, .064)); orb = fr & (Z_ < br) & (w > dn - .001) & (u < .024 - .5 * np.maximum(w, 0)) & (ax > .0052); s.t -= .95 * orb
    nl = (X > .0012) & (X < .0150 - .16 * Z_) & (Z_ < .034) & fr; s.t -= .70 * nl; s.light((X < .0002) & (X > -.0036 + .03 * Z_) & (Z_ < .020) & fr, .50); ck = (ax > .040 + .55 * (Z_ + .012)) & (Z_ < -.004) & fr; s.t -= .60 * ck * (X > 0) + .25 * ck * (X < 0)
    bl = np.exp(-((ax - .040) / .016) ** 2 - ((Z_ + .0085) / .0065) ** 2) * fr; s.C[:, 1] = mix(s.C[:, 1], hx('c9705f'), (bl * .55)[:, None]); s.C[:, 0] = mix(s.C[:, 0], hx('ee9a80'), (bl * .5)[:, None])
    # occhio
    eye = inn & (w < up) & (w > dn); s.over(eye, 'f4dcae'); s.over(eye & (w > up - .0030), 'b98a5c'); s.over(eye & (u < -.0165), 'd59aa0'); r = np.hypot(u + .0008, (w + .0004) * .98); ir = eye & (r < .0079)
    s.over(ir, 'f39a1c'); s.over(ir & (w < -.0008), 'ffd45e'); s.over(ir & (r > .0063), '7a2c0c'); s.over(ir & (w > up - .0032), '9c4a14'); rad = ir & (r > .0036) & (r < .0063) & (np.sin(np.arctan2(w, u) * 17) > .55); s.over(rad, 'c96a12'); s.over(eye & (np.hypot((u + .0008) * 1.45, w + .0004) < .0036), INK)
    gl = eye & (np.hypot(X + .0034 - np.sign(X) * .0348, Z_ - .0112) < .0017); s.over(gl, 'ffffff'); s.over(eye & (np.hypot(X - .0030 - np.sign(X) * .0348, Z_ - .0046) < .0008), 'fff2c8'); s.em = np.where(ir & (r < .0063) & (r > .0032), 1., np.where(eye, .42, 0)).astype(F)
    ext = fr & (np.abs(u) < .0275) & (w < up + .006) & (w > dn - .006); s.pal = np.where(ext, .15 + .85 * np.clip((up - w) / np.maximum(up - dn, .0008), 0, 1), 0).astype(F)   # palpebre: 0 fuori, poi da .15 (bordo alto) a 1 (bordo basso)
    lash = inn & (w >= up) & (w < up + LSH(cu)); wing = fr & (u > .015) & (u < .0265) & (np.abs(w - .0014 - (u - .015) * .34) < .0024 * np.clip((.0265 - u) / .0105, 0, 1)); s.ink = np.maximum(s.ink, (lash | (wing & ~eye)) * 1.)
    s.line(np.where(inn, w - dn, 1), .0009 + .0006 * st(u, 0, .02), .9); s.line(np.where(fr & (u > -.0145) & (u < .0195), w - up - LSH(cu) - .0021 + .0000 * u, 1), .0008, .85); s.line(np.where(fr & (u > -.016) & (u < .012), w - dn + .0042 + .045 * np.abs(u + .002), 1), .0008, .7)
    # sopracciglia a pennello, ruga, cicatrice
    hs = noise(X * 420 + Z_ * 260, X * 40 - Z_ * 60, X * 0, 5) * .0009; s.ink = np.maximum(s.ink, st(bt + hs - np.abs(Z_ - br), -.0002, .0003) * ((ax > .0062 + .30 * (br + bt - Z_) * (Z_ > br)) & (ax < .064) & fr)); s.line(np.where(fr & (Z_ > .015) & (Z_ < .030), ax - .0045 - .12 * (Z_ - .015), 1), .0009)
    sc = X - .0405 - .22 * (Z_ - .01) - 5.0 * (Z_ - .008) ** 2; m = fr & (Z_ > -.030) & (Z_ < .048) & ~eye; wd = .0019 * np.clip(1 - np.abs(Z_ - .009) / .041, 0, 1) ** .5; s.over(m & (np.abs(sc) < wd), 'f3c4bc'); s.ink = np.where(m & (np.abs(sc) < wd), 0, s.ink); s.line(np.where(m, sc - wd - .0004, 1), .0008, .8)


def capelli(s):
    u, X, c, un = s.a.T; k = np.floor(c).astype(int); r = c - k; b = un > .5; s.use('hair'); w = (k == 3) | (k == 5); s.use('hairw', w); s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); s.amp = .10; s.dp = .55; s.aok = (.08, .17)
    if w.any(): f = st(u + .04 * np.sin(X * 9 + r * 20), .10, .26)[w, None, None] * (st(1 - u, .0, .10)[w, None, None] * .0 + 1); s.C[w] = PAL['hair'] + (PAL['hairw'] - PAL['hair']) * f
    fil = noise(X * 7.5 + r * 40, u * 1.6 + r * 9, r * 31, 7) * .6 + noise(X * 17 + r * 80, u * 2.5, r * 57, 8) * .4   # filamenti lungo la ciocca
    s.t = .62 * (s.N @ L0) + .17 * np.where(X > 0, 1, -1) * np.where(k == 0, .5, 1) + .05 - .9 * b + .30 * fil * (.4 + .6 * u) + np.minimum((s.ao - .6) * .8, .1); s.th = (.02, 5.)
    nh = s.N @ HL + .07 * fil + .060 * tri(X * 1.0 + r * 3); ring = np.where(k == 0, st(nh, .845, .860) * (1 - st(nh, .925, .940)), 0)
    g = np.where(k == 2, .30 + .16 * r, np.where(k == 4, .3, .36 + .06 * r)); z = np.abs(u - g - .10 * fil - .05 * tri(X * 1.4 + r)); gl = st(.060 * (1 - .55 * np.abs(X)) - z, -.004, .004) * (np.abs(X) < .80) * (k != 0) * (k != 4) * st(s.N @ L0, -.25, .0); s.light(np.maximum(ring, gl) * ~b, np.where(w, 1, .92)); s.light(~b * (np.abs(X - .52 + .7 * r) < .040 * np.clip(np.sin(np.pi * np.clip(u, 0, 1)), 0, 1)) * (s.N @ L0 > -.1), .5)
    s.ink = np.maximum(s.ink, st(np.abs(X) + .05 * fil, .87, .93) * np.where(w, .85, 1) * ~b)
    for q in range(3): kq = np.where((k == 0) & (q > 0), 0, 1); xq = -.55 + .5 * q + .35 * (((r * 7.7) * (q + 1)) % 1); l = np.clip(np.sin(np.pi * np.clip((u - .08 * q) * (1.1 + .5 * ((r * 13 * (q + 2)) % 1)), 0, 1)), 0, 1); s.ink = np.maximum(s.ink, kq * ~b * (np.abs(X - xq - .10 * np.sin(u * 4 + r * 9)) < .046 * l * (.5 + .5 * ((r * 29 * (q + 1)) % 1))) * .95)
    s.ink = np.maximum(s.ink, .9 * (1 - st(u + .05 * fil, .02, .10)) * (k != 0) * (k != 4))
    if (k == 2).any() or (k == 5).any(): f = (st(u, .55, 1.0) * .55 * ((k == 2) | (k == 5)))[:, None, None]; s.C = mix(s.C, PAL['violet'][None], f).astype(F)


def paint(s):
    n = s.n; b = n[:-2] if n[-2:] in ('_l', '_r') else n; R_ = n.endswith('_r'); x, y, z = s.x, s.y, s.z; X, Y, Z_ = s.L; ax = np.abs(X); fr = y < 0
    if b == 'face': volto(s)
    elif b == 'ear': s.use('skin'); s.line(np.hypot((Y - .004) / .7, Z_ - .006) - .010, .0014)
    elif b == 'mask':
        s.use('mask'); s.amp = .24; s.fr = 120.; s.dir = a_(.9, 0, .35); top = masktop(X) - Z_; s.use('filo', (top < .0046) & (Y < -.004)); s.line(np.where(Y < -.004, top - .0050, 1), .0010); q_ = cp(Grid.__new__(Grid), x=X, y=Y, z=Z_); nk = headf(q_, False) - neckc(q_); s.t -= .75 * st(nk, -.004, .002) * (Z_ < -.05); s.t -= .24 * (X > .0015) * (Y < -.02)
        for i in range(3): p = pleat(X, Z_, i); e = np.clip((.080 - ax) / .05, 0, 1) * (Y < .012); s.line(np.where(e > 0, p, 1), .0030 * e + .0001); s.t -= .42 * np.exp(-np.abs(p) / .009) * (p < 0) * e
        mX, mY = (X - .0400) * 1.20, Z_ + .0560; k, f = falce(s, (Y < -.02), -(mX * .80 - mY * .60), mX * .60 + mY * .80, .0195, 'dfe2fb', .22, .80, .38, .10)
    elif b == 'scalp': s.use('hair'); s.t -= .6
    elif b in ('chioma', 'ciuffo', 'coda'): capelli(s)
    elif b == 'band': s.use('violet'); s.amp = .24; s.fr = 110.; s.dir = a_(1, 0, 0); pl = band_pl(Y, Z_); s.line(np.abs(pl) - .0145, .0010); s.light(np.abs(np.abs(pl) - .0160) < .0008, .6)
    elif b == 'luna':
        pl = band_pl(Y, Z_); c, k_ = np.cos(.16), np.sin(.16); Xq, pq = X * c + pl * k_, -X * k_ + pl * c; d = lune2(X, pl); s.use('moon'); s.amp = .10; s.eg = (120., 260., .9); s.aok = (.10, .18); up = np.hypot(Xq, pq - .0305) - .0345; w_ = np.hypot(Xq, pq - .012) - .040; e = up / (up - w_ + 1e-6); s.t = .30 * (s.N @ L0) + np.where(e < .52, .32, -.20); s.line(np.where(d < -.0005, (e - .52) * .02, 1), .0009, .8); s.light(np.abs(e - .24) < .07 * (noise(X * 60, X * 0, X * 0, 3) > -.3), .9)
        k = brk(X, pl); s.line(k, .0022); s.glow(np.abs(k) < .0007, 'a04dff', .8)
    elif b in ('laccio',): s.use('ivory'); s.amp = .15; s.cr = (60., 130.); s.line(((X * 60 + Z_ * 40 + Y * 50) % 1 - .5) / 75, .0007, .5)
    elif b in ('nodo', 'nodob'): s.use('violet'); s.fr = 80.; s.dir = a_(.6, 0, 1)
    elif b in ('ribA', 'ribB'): lembo(s, 'notte', .030, None, .004, .25, .95, 3)
    elif b in ('gir1', 'gir2'):   # sciarpa: tinta unita, pieghe lunghe a china, orlo chiaro
        u, e, v, bk = s.a.T; th = TK - 2 * np.pi * (1 - u); h, f, k = pieghe(b, th, v); w = (.15 if b == 'gir1' else .11) / GIRI[b]['n']; s.use('seta'); s.dir = a_(1, 0, 0); s.fr = 60.; s.amp = .18; s.th = (.10, .74); B_ = bk > .5; tz = nz(np.stack([np.cos(th), np.sin(th), th * 0], 1)); sk = noise(th * 2.2, v * 26, th * 0 + 1, 7)
        s.t = .85 * (s.N @ L0) + .10 - .55 * np.exp(-np.maximum(f, 0) / .16) * (f >= 0) * k + .30 * np.exp(-((f + .24) / .13) ** 2) * k + .10 * sk - .8 * B_ - 1.1 * (1 - st(s.ao, .12, .46)); s.line(np.where(~B_, f * w, 1), .0040 * np.clip(k, .15, 1)); s.light(~B_ & (np.abs(f + .24 + .05 * sk) < .050 * np.clip(k - .25, 0, 1)) & (s.N @ L0 > .05), .85)
        s.line(np.where(~B_, v * .12, 1), .0012); hm = (e < .0060) & ~B_; s.use('filo', hm); s.t[hm] = (s.N @ L0)[hm] + .15; s.line(np.where(~B_, e - .0064, 1), .0013); s.ink[hm & (e < .0055)] = 0; s.lit[hm] = 0; s.aok = (.01, .05); s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0)
    elif b == 'scnodo': s.use('seta'); s.fr = 60.; s.dir = a_(.8, 0, .5); s.amp = .24; s.cr = (60., 120.)
    elif b in ('scA', 'scB'):   # code: viola al nodo, cielo stellato in punta, una sola falce
        u, e, v, bk, ed = lembo(s, 'notte', .10 if b == 'scA' else .085, 'filo', .0055, .10, 1.0, 11 if b == 'scA' else 23, dens=np.clip((s.a[:, 2] - .30) / .5, 0, 1)); w = np.interp(v, [0, .3, 1], [.05, .078, .112] if b == 'scA' else [.042, .064, .092])
        if b == 'scA': falce(s, ~bk & (np.abs(v - .74) < .12), (v - .74) * .925, u * w, .040, 'f4ecff', .5, .80, .40)
    elif b == 'fasce': s.use('ivory'); s.amp = .24; s.dir = a_(1, 0, .2); s.t -= .10; s.cr = (45., 100.); q = np.abs(x) > .100; s.use('dark', q); s.ink[q] = 0
    elif b == 'jacket':
        s.use('cloth'); S1, S2 = s1(x, z), s2(x, z); s.amp = .34; s.fr = 75.; s.dir = a_(.25, 0, -1); c = (S1 > 0) & (S1 < .030) & fr; c2 = (S1 <= 0) & (S2 > 0) & (S2 < .030) & fr; s.use('filo', c | c2); s.line(np.where(fr, S1 - .0305, 1), .0018); s.line(np.where(fr & (S1 <= 0), S2 - .0305, 1), .0018); s.line(np.where(c, S1 - .0220, 1), .0011); s.line(np.where(c2, S2 - .0220, 1), .0011); s.line(np.where(fr, S1 - .0010, 1), .0020); s.t[c2] -= .30; s.cr = (150., 260.)
        for q, m in giacca(x, y, z): m = m * ~(c | c2); s.line(np.where(m > .04, q, 1), .0030 * m); s.t -= .34 * np.exp(-np.abs(q) / .017) * (q < 0) * m
        s.line(np.where(~fr & (np.abs(x) < .010), x, 1), .0014); s.t -= .20 * (z < ZQ(1.10))
    elif b in ('giro',): s.use('filo'); s.amp = .15; s.fr = 60.
    elif b == 'strap': s.use('hide'); q = strapd(x, z); s.line(np.abs(q) - .0165, .0008, .7); s.light(np.abs(np.abs(q) - .0205) < .0010, .7); s.over(np.abs(np.abs(q) - .0132) < .0007 * ((x * 95 % 1) < .6), 'b7a6c9', .8)
    elif b == 'kunai': s.use('moon'); s.amp = .1; q = strapd(x, z); gx = (x + .040 + .0235) % .047 - .0235; s.t = .3 * (s.N @ L0) + np.where(gx + .06 * q < 0, .30, -.18) - .10; h = (q > .014) & (q < .040); s.use('cord', h); s.line(np.where(h, ((q * 190 + gx * 60) % 1 - .5) / 190, 1), .0009)
    elif b == 'obi':
        s.use('violet'); s.amp = .30; s.fr = 80.; s.dir = a_(1, 0, 0); th = np.arctan2(x, -y); s.cr = (60., 130.)
        for i, (z0, tl, wd) in enumerate(OBI): q = z - z0 - tl * x; m = np.abs(q) < wd * .97; g = tri(th * 3.8 + i * .5) * .030 - .015; s.line(np.where(m & (np.abs(q) < .024), np.abs(q) - .021, 1), .0010, .7)
    elif b == 'cordone': s.use('ivory'); s.amp = .1; s.cr = (120., 240.)
    elif b == 'fibbia': s.use('moon'); s.amp = .1; s.eg = (120., 260., .8); s.t += .15 * np.where(z > ZQ(1.036), 1, -1)
    elif b in ('sashA', 'sashB'): lembo(s, 'notte', .050, 'filo', .005, .15, .75, 7)
    elif b.startswith('tcape'):
        big = b[-2] == 'B'; u, e, v, bk, ed = lembo(s, 'cloth', (.170 if b == 'tcapeBR' else .120) if big else .118, 'filo', .0070, 0, 1, ord(b[-1]) + len(b), inn=.85)
        if b == 'tcapeBR': emblema(s, ~bk & (ed > .008), -u * (.122 + .074 * v), -(v - .50) * .68, .128)
    elif b == 'front':
        u, e, v, bk, ed = lembo(s, 'cloth', .070, 'filo', .0058, 0, 1, 2, inn=.85); w = .056 + .022 * v
        falce(s, ~bk & (np.abs(v - .70) < .12), u * w, -(v - .70) * .50, .030, 'd3d8f4', .12, .80, .38)
    elif b == 'lune':
        u, S, q, bk = s.a.T; i = np.floor(q + 1e-4); w = np.maximum((q - i) / 5, .004); B_ = bk > .5;  metallo(s, u * .2, S, w, 'moon', .50, 1); m = i > .5
        if m.any(): c = s.C.copy(); s.C[m] = PAL['lacca']; r_ = m & (S > .88); s.C[r_] = PAL['filo']; s.line(np.where(m, (S - .875) * w, 1), .0012); s.lit[m & (S < .86)] = 0; s.light(m & (np.abs(u + .22 + .10 * S) < .030 * np.clip(np.sin(np.pi * np.clip(S / .86, 0, 1)), 0, 1)), .95); s.light(m & (S < .84) & (np.abs(u + .33 + .10 * S) < .010), .6)
        s.t -= .9 * B_; s.ink = np.maximum(s.ink, ~B_ * .95 * (1 - st(S * w + .003 * s.streak(140, 2, OUT), .006, .014)) * m); s.line(np.where(B_, 1, np.minimum(S, 1 - S) * w), .0014); ck = np.where((i < .5) & ~B_, (u - .10 - .022 * (np.abs(((S * 2.6) % 1) * 2 - 1) - .5) * 2 - .05 * (S - .5)) * .234, 1); c2 = np.where((i < .5) & ~B_ & (S > .42) & (S < .80), (u - .10 - .24 * (S - .42)) * .234, 1); s.line(ck, .0040); s.line(c2, .0022 * np.clip((.80 - S) / .2, 0, 1) + .0002); s.glow(np.abs(ck) < .0014, 'a04dff', .8)
    elif b == 'cupola':
        s.use('lacca'); s.amp = .16; sg = -1 if R_ else 1; q = np.stack([x * sg, y, z], 1) - SHO; ta = q @ AX; m = ta < -.0585; s.use('filo', m); s.line(ta + .0580, .0014); f_, o_ = -q[:, 1], q @ OUT; an = np.arctan2(f_, o_); s.light((np.abs(an - .50 * sg * -1 * -1 + .3) < .075) & (ta > -.045) & (ta < .0), .9); s.light((np.abs(an - .72 + .3) < .022) & (ta > -.045) & (ta < -.005), .6)
        for a in (-1.05, 1.05): s.line(np.hypot((an - a) * .09, ta + .022) - .0050, .0013); s.light(np.hypot((an - a) * .09, ta + .022) < .0034, .5)
    elif b == 'arm':
        s.use('skin'); s.amp = .22; s.fr = 80.; s.dir = AX * (1 if not R_ else a_(-1, 1, 1)); sg = -1 if R_ else 1; g = np.stack([x * sg, y, z], 1) - SHO; t = g @ AX; o_ = g @ OUT; f_ = -g[:, 1]; s.cr = (70., 150.); an = np.arctan2(f_, o_); s.t -= .10
        s.line(np.where(o_ > .0, t - .088 - .16 * np.abs(an) ** 2 * .5, 1), .0020 * np.clip(1 - np.abs(an) / 1.1, 0, 1))
    elif b == 'fascetta': s.use('violet'); s.amp = .15
    elif b == 'manica': s.use('cloth'); sg = -1 if R_ else 1; g = np.stack([x * sg, y, z], 1) - SHO; al = g @ AX - .20 * g[:, 1]; s.use('filo', al > .071); s.line(al - .0705, .0014); s.t -= .25
    elif b.startswith('cinta'):
        s.use('hide'); s.amp = .15
        if b.startswith('cintag'): zz = z - (.215, .415)[int(b[-1])] - .06 * y; k = (np.abs(np.hypot(y - .010, zz) - .0125) < .0036) & (np.abs(x) > KN[0]); ed = .0095 - np.abs(zz)
        else: q = cp(Grid.__new__(Grid), x=x * (-1 if R_ else 1), y=y, z=z); tt, an = farm(q); D = Rw - E; r2 = -(y - (E[1] + D[1] * tt)); zz = (tt - (.34, .80)[int(b[-1])]) * .267; k = (np.abs(np.hypot(r2 - .030, zz) - .0105) < .0034); ed = .0085 - np.abs(zz)
        s.line(np.where(k, 1, ed - .0024), .0007, .6); s.use('moon', k); s.t[k] += .2
    elif b in ('bende', 'bracciale', 'polso') or b.startswith('corda'):
        sg = -1 if R_ else 1
        if 1:
            q = cp(Grid.__new__(Grid), x=x * sg, y=y, z=z); tt, an = farm(q)
            if b == 'bende': s.use('ivory'); s.amp = .22; s.dir = a_(.2, 1, 0); k = (tt * 5.6 + an / 6.2832) % 1; s.cr = (50., 110.); s.line(np.minimum(k, 1 - k) * .047, .0022); s.t -= .55 * (k < .22); s.line(np.where((k > .3) & (k < .85), ((an * 1.3 + tt * 5) % 1 - .5) * .05, 1), .0009 * (s.nq > .1), .8)
            elif b == 'polso': s.use('hide'); s.amp = .15
            elif b == 'bracciale':
                _, ed, v, tt, an = plate_arm(q); D = Rw - E; r2 = -(y - (E[1] + D[1] * tt)); f = r2 > 0; s.use('acciaio'); s.amp = .16; s.fr = 80.; s.dir = AX * (a_(-1, 1, 1) if R_ else 1); s.t = .25 * (s.N @ L0) + np.where(f, .16, -.24) + .06 * s.nq; s.th = (-.02, .40)
                br = noise(tt * 9, tt * 0, tt * 0 + 2, 3); s.light((np.abs(r2 - .0016) < .0015) & (br > -.35), .95); s.line(np.where(np.abs(r2) < .004, r2 + .0004, 1), .0010, .85); s.light(f & (np.abs(r2 - .0165 + .012 * tt) < .0022 * np.clip(br + .55, 0, 1)), .55); s.ink = np.maximum(s.ink, .95 * (1 - st(v, .0010, .0070 + .003 * br)) * (v > 0)); s.line(v, .0017); s.use('filo', (v < 0) & (v > -.0040)); s.line(np.where(v < 0, v + .0044, 1), .0010)
                falce(s, f & (v < -.004), (r2 - .0185) * 1.05, (tt - .215) * -.267, .0098, 'e4e7ff', .10, .80, .38); s.use('filo', ed < .0042); s.line(ed - .0046, .0011)
            else: s.use('cord'); s.amp = .1; s.line(((an * 7 + tt * 60) % 1 - .5) / 120, .0008, .6)
    elif b == 'hand':   # guanto senza punte: cuoio, cuciture attorno alle dita, rinforzo sul palmo
        q = MN.mano(np.stack([x * (-1 if R_ else 1), y, z], 1)); A, B_, C_ = q.T; s.use('guanto'); s.t += .16; s.amp = .20; s.fr = 95.; s.dir = AX * (a_(-1, 1, 1) if R_ else 1); s.cr = (55., 115.); s.aok = (.10, .20)
        for i in (1, 2, 3, 4, 0): P0, P1 = GIUNTI[i][:2]; d = P1 - P0; k = np.clip((q - P0) @ d / (d @ d), 0, 1); r = np.linalg.norm(q - P0 - k[:, None] * d, axis=1) - MN.DITA[i]['r'][0] - .4; s.line(np.where(A > (20 if i == 0 else 62), r * MM, 1), .0017); s.light((np.abs(r - 2.3) < .55) & (A > 62) & (B_ > 0) & (i > 0), .45)
        e = MN.orlo_placca(A, C_); s.line(np.where(B_ > 4, (e - 2.2) * MM, 1), .0011, .8); s.line(A * MM - .0085, .0012); pal = np.maximum(np.hypot((A - 52) / 25, (C_ + 4) / 23) - 1, 0) * 22 - (np.hypot((A - 52) / 25, (C_ + 4) / 23) < 1) * 2; s.t -= .16 * (B_ < -4) * (pal <= 0); s.line(np.where(B_ < -4, pal * MM, 1), .0010, .7)
        for i in (1, 2, 3): c0 = (DM[i][2] + DM[i + 1][2]) / 2; s.line(np.where((B_ > 2) & (A > 66) & (e > 3), (C_ - c0 - .10 * (A - 84)) * MM, 1), .0012, .8)
    elif b == 'placca':   # scudo del dorso: acciaio come i bracciali, mezzaluna al centro
        q = MN.mano(np.stack([x * (-1 if R_ else 1), y, z], 1)); A, B_, C_ = q.T; e = -MN.orlo_placca(A, C_); h = C_ + .5; f = h > 0; s.use('acciaio'); s.amp = .16; s.fr = 90.; s.dir = AX * (a_(-1, 1, 1) if R_ else 1); s.t = .25 * (s.N @ L0) + np.where(f, .16, -.24) + .06 * s.nq; s.th = (-.02, .40); br = noise(A * .09, A * 0, A * 0 + 5, 3)
        m = e > 3.4; s.light(m & (np.abs(h - .9) < .8) & (br > -.4), .9); s.line(np.where(m & (np.abs(h) < 3), h * MM, 1), .0009, .8); s.use('filo', ~m); s.line((e - 3.6) * MM, .0011); s.line(np.where(~m, (e - .2) * MM, 1), .0009, .8); falce(s, m, (A - 47) * -MM, h * MM, .0150, 'eef0ff', .16, .80, .38)
        for x0, z0 in ((26, 15), (26, -16), (64, 14), (64, -15)): r = np.hypot(A - x0, C_ - z0) - 2.0; s.over(r < 0, 'c3c9ea', .9); s.line(r * MM, .0008)
    elif b == 'dita':   # orlo del guanto, pelle, pieghe sui giunti, unghie; fianchi scuri perche' le dita restino distinte anche nel pugno
        u, co, si, k = s.a.T; u = u / MM; i = np.clip(np.round(k).astype(int), 0, 4); J1, J2, E_, O_, R3 = (np.array([v[c] for c in range(5)], float)[i] for v in (GJ[0], GJ[1], GJ[2], MN.ORLO, GJ[3])); s.use('mano'); s.amp = .13; s.fr = 150.; s.dir = AX * (a_(-1, 1, 1) if R_ else 1); s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0.); s.aok = (.05, .13); s.t = s.t * .80 + .22 + .10 * (co > .2) - .14 * (co < -.35)
        pel = u > O_ + .3; gl = ~pel; s.use('guanto', gl); s.amp = np.where(gl, .20, .13); bo = gl & (u > O_ - 3.4); s.use('violet', bo); s.line(np.where(gl, (u - O_ + 3.6) * MM, 1), .0010); s.line((u - O_ - .3) * MM, .0014)
        s.line(np.where(gl & (co > .55), si * R3 * MM * 1.3, 1), .0008, .55); s.light(gl & (np.abs(si - .32) < .10) & (co > .5) & (u > 8) & ~bo, .35)
        for J, w in ((J1, 1.), (J2, .8)):
            for d, g in ((-2.3, .8), (0., 1.), (2.4, .8)): s.line(np.where(pel & (co > .30), (u - J - d - 1.2 * si * si * np.sign(d + .01)) * MM, 1), .0008 * w * g * np.clip((co - .30) / .4, 0, 1) + .0001, .75)
            s.line(np.where(pel & (co < -.05), (u - J) * MM, 1), .0013 * w * np.clip((-co - .05) / .5, 0, 1) + .0001, .85); s.t -= .22 * pel * np.exp(-((u - J) / 3.) ** 2) * (co < .2)
        ro = np.exp(-((u - J1) / 6.) ** 2) * (co > .2) * .45 + np.clip((u - E_ + 9) / 9, 0, 1) * .45; s.C[:, 1] = mix(s.C[:, 1], hx('c9705f'), (ro * pel)[:, None]); s.C[:, 0] = mix(s.C[:, 0], hx('ee9a80'), (ro * .8 * pel)[:, None])
        nu = (u - (E_ - 6.9)) / 5.6; ns = si / .74; un = nu * np.abs(nu) ** 1.2 * np.sign(nu) * 1. + ns * ns - 1; un = np.where((co > 0) & pel, np.maximum(np.hypot(nu, ns), np.abs(nu) ** 3) - 1, 1); s.over(un < 0, 'f2c6ab'); s.over((un < 0) & (nu > .62), 'fbe9dc'); s.over((un < 0) & (np.abs(si - .22) < .10) & (nu < .5), 'fff3ea', .8); s.line(np.where((co > 0) & pel, un * 4.2 * MM, 1), .0008, .85)
        fi = (i > 0) & ~((i == 1) & (si > 0)) & ~((i == 4) & (si < 0)); s.ink = np.maximum(s.ink, .72 * fi * st(np.abs(si) + .02 * s.nq, .945, .990) * st(u, 6, 12) * (1 - st(u, E_ - 6, E_ - 2)))
    elif b == 'pants':
        s.use('pants'); la = np.arctan2(np.abs(x) - KN[0], -y); s.amp = .36; s.fr = 62.; s.dir = a_(.2, 0, -1); s.cr = (48., 105.); s.eg = (60., 150., .5)
        for z0, sl, w, a0 in PF: q = z - z0 - sl * .060 * np.sin(la + z0 * 9 * np.sign(sl)); e = np.clip(.30 + np.cos(la - a0), 0, 1) ** .7; s.line(np.where(e > .05, q, 1), .0032 * e); s.t -= .30 * np.exp(-np.abs(q) / .018) * (q < 0) * e
    elif b == 'cinghie': s.use('hide'); s.amp = .15
    elif b == 'borsa': s.use('hide'); s.line(z - .806 - .35 * np.abs(y + .004), .0016); falce(s, (x < -.20), y + .004, z - .775, .0135, 'c9cfee', .1)
    elif b == 'stivale':
        s.use('ivory'); la = leg_a(np.abs(x), y, z); q = (z / .060 + la / 6.2832) % 1; h = z > .128; s.line(np.where(h, np.minimum(q, 1 - q) * .060, 1), .0024); s.t -= .60 * (q > .80) * h; s.use('dark', ~h); s.line(z - .128, .0026); s.amp = .22; s.cr = (55., 115.); cr = np.minimum(np.abs(z - .062 - .55 * (y + .02)), np.abs(z - .088 + .35 * (y + .02))); m = (cr < .0058) & ~h & (y > -.15); s.use('cord', m); s.line(np.where(~h & (y > -.15), cr - .0062, 1), .0014); sx = np.abs(x) - TO[0] + .012 + .12 * (y + .1); s.line(np.where((y < -.10) & (z > .012), sx, 1), .0020)
    elif b == 'suola': s.use('hide')
    elif b == 'schiniere':
        sg = -1 if R_ else 1; _, ed, v, la = plate_leg(x * sg, y, z); t_ = np.clip((z - AN[2]) / (KN[2] - AN[2]), 0, 1); X_ = (x * sg - (AN[0] + (KN[0] - AN[0]) * t_)) * sg; f = X_ < 0; s.use('acciaio'); s.amp = .16; s.fr = 70.; s.dir = a_(0, .1, -1); s.t = .25 * (s.N @ L0) + np.where(f, .18, -.24) + .06 * s.nq; s.th = (-.02, .40); br = noise(z * 34, z * 0, z * 0 + sg, 3)
        s.light((np.abs(X_ + .0016) < .0016) & (br > -.35), .95); s.line(np.where(np.abs(X_) < .004, X_ - .0004, 1), .0011, .85); s.light(f & (np.abs(X_ + .0215 - .02 * (.45 - z)) < .0024 * np.clip(br + .5, 0, 1)), .55); lo = v < 0; s.ink = np.maximum(s.ink, .95 * (1 - st(-v, .0010, .0085 + .003 * br)) * lo); s.line(v, .0019); s.use('filo', (v > 0) & (v < .0046)); s.line(np.where(v > 0, v - .0050, 1), .0011); s.use('filo', ed < .0046); s.line(ed - .0050, .0012)
        s.line(np.where(lo & (ed > .006), ((v * 26) % 1 - .5) / 26, 1), .0011 * (np.abs(la) > .25), .7)
    elif b == 'ginocchio':
        la = leg_a(np.abs(x), y, z); xx, zz = la * .066, z - KN[2] - .022; up = np.hypot(xx, zz - .052) - .0545; lo = np.hypot(xx, zz - .020) - .070; e = up / (up - lo + 1e-6); metallo(s, xx, e, .030, 'moon', .50, 2); s.line(np.maximum(lo, -up), .0014)
    else: s.use('cloth'); print('?? senza pittura', n)
    return s.out(), np.stack([s.em * (1 - s.tw), s.em * s.tw, s.pal], 1)


MM = .001; DM = {i: MN.DITA[i]['m'] for i in MN.DITA}; GIUNTI = {i: p[0] for i, p in MN.posa(MN.LEG).items()}; GJ = [{i: MN.DITA[i]['L'][0] for i in MN.DITA}, {i: sum(MN.DITA[i]['L'][:2]) for i in MN.DITA}, {i: sum(MN.DITA[i]['L']) for i in MN.DITA}, {i: MN.DITA[i]['r'][0] for i in MN.DITA}]
pittura = lambda n: paint
if __name__ == '__main__':
    FAST = '--fast' in sys.argv; out = next((a[6:] for a in sys.argv if a.startswith('--out=')), O); dipingi('assassin', 'ninja_paint', 2048 if FAST else 4096, 2048, FAST, out)
