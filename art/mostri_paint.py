"""Pittura dei mostri: stessa china del ninja, tinte proprie per ogni dungeon. Uso: mostri_paint.py nome [--fast]"""
import sys, os; H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, 'lib'))
from mostridef import *
import china, importlib; from china import *
china.L0[:] = nz(a_(-.42, -.36, .78)); china.HL[:] = nz(a_(-.28, -.42, .86))   # luce piu' dall'alto: i mostri si vedono da ogni lato e dalla camera di gioco
tavolozza(   # luce, base, ombra, profonda
    osso='fff4da d9c09a 8a6b7c 3f2b4a', cera='ff9a86 b52a3c 661433 290922', ferro='a9b6d2 474f70 24243f 0e0c1c', ruggine='c87a4a 74402f 41202c 1c0d1b', cuoio='a87a5c 56332c 2e1a28 140b18', vino='c44a5e 74203a 3e1130 1b0820', fiamma='ffffff 9fe4ff 3f9cf5 2350c0', bordo='f2dfb4 b8965e 6d4a4c 34203a',
    muschio='c6c874 77843f 3b4c38 18262c', fodera='6d6a58 38423a 1c2630 0c121c', piuma='fff1dc d8bfa2 8c6a72 44304c', legno='d9a878 8c5a3e 4e2f36 25152a', sangue='ff7a72 b32436 5e1030 260920', oro='ffe6a0 d39a45 7f4a3c 3c2034',
    avorio='fff8e6 e6d3b8 9c7f92 4a3560', chitina='9f7cb4 54346e 2c1844 130a24', seta='fffaff ddd2ee 8f80b4 453870', porcellana='ffffff efe4e2 a994b8 584476', chioma='8f8ce0 2a2150 150f30 0a0618',
    mattone='ff9a62 b8402e 641c32 2a0f28', arancio='ffd27a ee8a2c a0402e 4c1c30', pece='5c4c82 211a36 130e24 080512', notte='7c86b4 3a4270 20224a 0f0e26', carta='fffdf2 ece0cc a798ae 5a4e78', paglia='fff0b8 d2a660 85564a 402838',
    abisso='d6e8ea 7f9fb8 414e80 1e1d46', ventre='fff0ea dcc0c4 94789c 4e3a68', pinna='ffb27a dd4f3c 7e2046 340f30', gengiva='f08a86 9c3048 531a38 260d24', verderame='b4f4d4 4f9c8a 28505e 14263e', corallo='ffc4a4 ee5a48 8e2446 3c1232', conchiglia='fff6ea f0cdb8 b08294 5e4068', alga='b6d070 5c7c3a 2c4a38 14262c',
    seraf='fbf6fb dccfe2 9684bd 483a74', viola='c49aff 6a3ab8 381c70 180c3c', brina='f6ffff b4e2e6 6690c0 2c3678', abissale='8ab8e8 34508e 1c2656 0c1030', sale='ecccd6 ca8fac 875a98 3e2b68', basalto='9a86bc 4a3a6e 271c48 100b26', nucleo='ffe6ff d070ff 7a2cd8 3a1288',
    brace='ff9a6a b8343a 5e162e 260a20', carbone='7a5468 33202e 1b0f1e 0a0612', corno='ffe2b8 c08a68 6a3e4a 2a1628', notturno='7a68b0 32265c 1a1236 0a0618', argento='ffffff bcc8e0 6c76a6 2e3262',
    regale='93a8ff 34489e 1c2462 0d1030', ermellino='ffffff eae4ee a6a0c4 554e7a', cera_re='dcf4ff 8ec4ec 4c7cc6 2a3a7e', osso_re='f4e0b2 c6a272 86604e 3c2643', cenere='f2d9c6 b8928e 74506e 332142', pietra='dcd6e0 918ca6 514c72 252040', ottone='ffe291 cc9a40 774d36 3a213a', riga='726c94 332f52 1c1836 0c091a', perla='f7e4ea c8a2c4 7f5a9a 3a2462', argentea='ffffff d6d8f4 9593d4 48468a', lilla='f6e2ff c9a2f2 7d50c4 37226f', guanto='6c5a9a 241c40 140f28 080512')


# ------------------------------------------------ materie
def crepe(s, k=1., f=15., w=.0013, dove=.10, sd=0):
    """Crepe a china: linee sottili e spezzate."""
    n = noise(s.x * f, s.y * f, s.z * f * .7, 60 + sd); m = noise(s.x * 9, s.y * 9, s.z * 9, 70 + sd); s.line(np.where(m > dove, n / f * .8, 1), w, k)
def osso_p(s, k='osso', cr=1.):
    s.use(k); s.amp = .20; s.fr = 85.; s.th = (.02, .64); s.dp = .46; s.cr = (75., 165.); s.eg = (70., 190., .45); s.aok = (.17, .30); s.dir = a_(.15, .1, -1)
    if cr: crepe(s, .85 * cr)
    s.t -= .16 * (s.nq > .42)
def ferro_p(s, k='ferro', rug=.40, graffi=1.):
    """Metallo dipinto: due piani netti, tratti di luce lungo la martellatura, ruggine a chiazze nei bordi e nelle fessure."""
    s.use(k); s.amp = .15; s.fr = 70.; s.th = (.10, .70); s.dp = .42; s.dir = a_(.7, .2, -.5); s.cr = (80., 170.); s.eg = (55., 150., .95); g = s.streak(150, 5, lng=.045); s.light(g > .74 - .06 * graffi, .55); s.line(np.where(g < -.70, 0, 1), .001, .6)
    if np.any(rug): n = noise(s.x * 17, s.y * 17, s.z * 17, 8) + .45 * noise(s.x * 48, s.y * 48, s.z * 48, 9); q = n + .75 * np.clip(.80 - s.ao, 0, .5) * 1.6 + .22 * (s.cv > 40); m = q > rug + .18; s.C[m] = PAL['ruggine']; s.line(np.where(np.abs(q - rug - .18) < .08, (q - rug - .18) / 45, 1), .0008, .5)
def cuoio_p(s, k='cuoio'): s.use(k); s.amp = .22; s.fr = 80.; s.cr = (60., 140.); s.eg = (70., 170., .6)
def cera_p(s, k='cera'):
    """Cera lucida: ombra piena, riflesso secco."""
    s.use(k); s.amp = .10; s.fr = 60.; s.th = (.10, 1.3); s.dp = .52; s.cr = (70., 150.); s.eg = (110., 230., .55); s.aok = (.16, .30); h = s.N @ HL; g = s.streak(38, 4, lng=.25); s.light((np.abs(h - .900) < .030 + .035 * g) & (s.x < .02), .85); s.light((h > .972 + .012 * g), .30)
def lume(s, a='c4f0ff', b='46a8f5', c='2056d8', t=None, em=1.):
    """Fuoco che palpita: t 0 alla base .. 1 in punta."""
    t = np.zeros(s.m) if t is None else t + .06 * s.nq; al = np.ones(s.m, bool); s.over(al, b); s.over(np.abs(t - .30) < .22, a); s.over(t > .72, c); s.em[:] = em; s.tw[:] = 1; s.ink[:] = 0; s.ao[:] = 1; s.cv[:] = 0
def nero(s, c='0b0716'): s.over(np.ones(s.m, bool), c); s.ink[:] = 0; s.cv[:] = 0; s.ao[:] = 1
def occhio(s, a='d8f6ff', b='4fb4f8', em=1.): s.over(np.ones(s.m, bool), b); s.over(s.N[:, 1] < -.80, a); s.em[:] = em; s.ao[:] = 1; s.cv[:] = 0; s.ink[:] = 0


def stoffa(s, k, nf, sd, W, orlo=None, hw=.010, rov=None, lati_=False, pw=1., sfr=.0):
    """Stoffa che cade: ombra nel solco, luce sulla cresta, linea lunga a pennello. W = larghezza in metri. Restituisce (u, metri dall'orlo, v, rovescio)."""
    u, e, v, bk = s.a.T; e = e / getattr(s, 'k', 1.); B = bk > .5; h, f, q, c = falde((u + 1) / 2, np.clip(v, 0, 1), nf, sd); w = W * np.clip(.75 + .4 * v, 0, 2) / nf; s.use(k); s.use(rov or k, B); s.dir = a_(.1, .1, -1); s.fr = 62.; s.amp = .30; s.th = (.04, .60); s.cr = (90., 200.); s.eg = (1e6, 2e6, 0)
    s.t = .80 * (s.N @ L0) + np.minimum((s.ao - .74) * 1.1, .08) + .06 - .46 * (c > 0) * q * np.clip(c * 6, 0, 1) - .30 * np.exp(-np.maximum(f, 0) / .10) * (f > 0) * q - .55 * B; s.line(np.where(~B, f * w, 1), .0040 * np.clip(q * 1.25, 0, 1) * pw - .0004)
    s.light(~B & (np.abs(c + .05 + .05 * s.streak(40, 2)) < .040 * q) & (s.N @ L0 > .0), .60); ed = np.minimum(e, (1 - np.abs(u)) * W / 2) if lati_ else e
    if orlo: m = (ed < hw) & ~B; s.use(orlo, m); s.lit[m] = 0; s.ink[m] *= .3; s.t[m] = (s.N @ L0)[m] + .1; s.line(np.where(~B, ed - hw, 1), .0016)
    if sfr: s.t -= sfr * np.clip(v - .45, 0, 1) * 1.6
    s.line(ed, .0026); g = noise(u * 70, v * 2, u * 0 + sd, 12); s.line(np.where((e < .05 + .04 * s.nq) & ~B & (g > .30), 0 * e + np.abs(g - .38) * .02, 1), .0010, .7); return u, e, v, B


def eclissi(s, m, X, Y, R, col='ffc46a', em=.35, raggi=9, disco='08050f', sd=0):
    """Segno dei mostri: disco nero e corona accesa, piu' spessa da un lato."""
    r = np.hypot(X, Y); a = np.arctan2(Y, X); g = noise(np.cos(a) * 3.1, np.sin(a) * 3.1, r * 0 + sd, 5); w = R * (.20 + .07 * g + .09 * np.sin(a - .7)); cor = m & (r > R * .76) & (r < R * .76 + w); t = np.abs(((a / 2 / np.pi * raggi + .10 * g) % 1) - .5) * 2; l = .34 + .26 * rnd(np.floor((a / 2 / np.pi * raggi + .10 * g) % raggi), 1, sd); rag = m & (r > R * 1.06) & (t < .34 * np.clip(1 - (r / R - 1.06) / l, 0, 1)); s.over(m & (r < R * 1.03), disco); k = cor | rag; s.over(k, col); s.em = np.maximum(s.em, k * em); s.ink[m & (r < R * 1.05)] = 0; s.lit[m & (r < R * 1.05)] = 0
    s.line(np.where(m, r - R * 1.05, 1), R * .035, .9); return k


# ------------------------------------------------ volti
def teschio_p(s, luce='9fe4ff', k='osso'):
    """Orbite e naso pieni di china, denti separati, una crepa dalla fronte."""
    X, Y, Z_ = s.L; ax = np.abs(X); osso_p(s, k); c, n = np.cos(.24), np.sin(.24); U, V = ax - .0325, Z_ - .0020; U, V = U * c + V * n, -U * n + V * c; orb = np.hypot(U / .0232, V / .0192); fr = Y < -.030; m = fr & (orb < 1.02); s.ink[m] = 1; s.line(np.where(fr, (orb - 1.05) * .02, 1), .0018)
    s.C[fr & (orb < 1.02)] = PAL['osso'][3]; na = fr & (np.hypot((ax - .0060 + .22 * (Z_ + .029)) / .0066, (Z_ + .029) / .0130) < 1); s.ink[na] = 1; s.t -= .50 * np.exp(-np.maximum(orb - 1, 0) / .22) * fr; s.t -= .45 * (Z_ < -.030) * (ax > .036) * (Y < 0)
    q = X + .021 - .016 * np.sin(Z_ * 160) - .10 * (Z_ - .05); s.line(np.where((Z_ > .030) & (Z_ < .118) & (Y < .03), q, 1), .0022 * np.clip((Z_ - .026) / .04, 0, 1)); s.line(np.where((Z_ > .062) & (Z_ < .085) & (Y < .03) & (X > -.022) & (X < .010), Z_ - .070 - .5 * (X + .02), 1), .0013)
    return X, Y, Z_


# ------------------------------------------------ guardia d'ossa
def skeleton(s, b, l, B):
    Z = B.Z; x, y, z = s.x, s.y, s.z; X, Y, Z_ = s.L
    if b == 'teschio': teschio_p(s)
    elif b == 'mandibola': osso_p(s, cr=.6); s.t -= .30
    elif b == 'occhi': occhio(s)
    elif b == 'cera': cera_p(s)
    elif b == 'fiamme': lume(s, t=flt(s, X, Z_))
    elif b == 'busto': osso_p(s); s.t -= .12 + .25 * (y > .02)
    elif b == 'buio': nero(s)
    elif b in ('braccio', 'mano', 'gamba'): osso_p(s, cr=.8); s.t -= .10 * (b == 'gamba')
    elif b == 'gorgiera': ferro_p(s)
    elif b == 'spallaccio': ferro_p(s, rug=.40)
    elif b == 'schiniere': ferro_p(s, rug=.30); t, r, an = B.leg(s); s.t += .16 * (an < 0) * 1. - .16 * (an > 0); s.line(np.where(np.abs(an) < .25, an * .07, 1), .0013, .7)
    elif b == 'cintura': cuoio_p(s); q = (np.arctan2(x, -y) * 7) % 1 - .5; s.light(np.hypot(q * .021, z - Z(.992) - .05 * x) < .0046, 1.); s.line(np.hypot(q * .021, z - Z(.992) - .05 * x) - .0056, .0012)
    elif b == 'fibbia': ferro_p(s, 'bordo', 0)
    elif b == 'vita': s.use('vino'); s.amp = .3; s.fr = 60.; s.dir = a_(1, 0, .2); s.cr = (40., 100.); s.t -= .10
    elif b == 'tabarro':
        u, e, v, B_ = stoffa(s, 'vino', 4, 1, .34, 'bordo', .011, lati_=True); eclissi(s, ~B_ & (e > .02), u * (.128 + .040 * v), -(v - .46) * .52, .060, 'ffd9a0', .10)
    elif b == 'tabarrod': stoffa(s, 'vino', 5, 4, .42, 'bordo', .010, lati_=True, sfr=.3)
    elif b.startswith('fianco'): stoffa(s, 'vino', 3, 6 + int(b[-1]), .18, None, sfr=.4)
    else: return False


# ------------------------------------------------ arciere esanime
def cappuccio_p(s, b, k='muschio', orlo='bordo', dentro='fodera', w=.0095, sd=0, q=None):
    """Stoffa del cappuccio: rovescio in ombra, orlo doppio, punti di cucitura, toppa."""
    s.use(k); s.amp = .30; s.fr = 60.; s.th = (.04, .62); s.dir = a_(.05, .8, .4); s.cr = (70., 160.); s.eg = (60., 160., .35); X, Y, Z_ = s.L; dn = (s.N * nz(s.p - china.TESTA[0])).sum(1); K = china.TESTA[1]; ins = (dn < -.15) & (Y < .10); s.use(dentro, ins); s.t = np.where(ins, s.t - .40, s.t); fr = (Y < .02) & ~ins
    s.use(orlo, fr & (np.abs(b) < w)); s.line(np.where(fr, (b - w) * K, 1), .0022); o = np.arctan2(X, Z_) * 22; s.line(np.where(fr & (np.abs((o % 1) - .5) < .30), (b - w - .0055) * K, 1), .0013, .9); return X, Y, Z_, ins


def archer(s, b, l, B):
    Z = B.Z; x, y, z = s.x, s.y, s.z; X, Y, Z_ = s.L
    if b == 'teschio': teschio_p(s); m = (np.hypot((X - .0325) / .0232, Z_ / .0192) < 1.02) & (Y < -.03); s.C[m] = np.stack([hx(c) for c in ('b8ff6a', '3f9a2c', '16402a', '08181a')]); s.ink[m] *= .55; k = (X < -.004) & (Y < -.03) & (np.hypot(X + .0325, Z_) < .034 + .008 * s.nq); s.t -= .2 * k; [s.line(np.where(k | (np.hypot(X + .0325, Z_) < .062), (X + .0325) * np.sin(a) - Z_ * np.cos(a) + .004 * np.sin(np.hypot(X + .0325, Z_) * 190 + a * 3), 1) + 9 * ((X + .0325) * np.cos(a) + Z_ * np.sin(a) < .020) + 9 * (np.hypot(X + .0325, Z_) > .036 + .010 * a), .0016) for a in (.5, 1.5, 2.5, 3.9)]
    elif b == 'mandibola': osso_p(s, cr=.6); s.t -= .30
    elif b == 'occhio': occhio(s, 'f4ffc8', '8dff3c')
    elif b == 'busto': osso_p(s); s.t -= .16 + .25 * (y > .02)
    elif b == 'buio': nero(s, '0a1010')
    elif b in ('braccio', 'mano', 'gamba'): osso_p(s, cr=.8); s.t -= .10 * (b == 'gamba')
    elif b == 'cappuccio':
        bo = bocca_cap(cp_(s), r=CAP['archer']['r']); X, Y, Z_, ins = cappuccio_p(s, bo); u, v = Y - .055, Z_ - .075 - .3 * (Y - .055); q = np.maximum(np.abs(u) - .034, np.abs(v) - .028) * B.K; m = (X > .03) & ~ins; t_ = m & (q < 0); s.C[t_] = np.stack([hx(c) for c in ('e0b070', '9a6a3c', '54383a', '26182a')]); s.line(np.where(m, q, 1), .0016); g = np.arctan2(v, u) * 14 / np.pi; s.line(np.where(m & (np.abs(q) < .0075), np.abs(g % 1 - .5) * .010, 1), .0014)
    elif b == 'coda': s.use('muschio'); s.use('bordo', s.a[:, 2] > .5); s.amp = .35; s.fr = 80.; s.dir = a_(0, .4, -1); s.line(np.where(s.a[:, 2] > .5, np.sin(s.a[:, 1] * 9) * .006, 1), .0014); s.t -= .1
    elif b == 'freccia': asta(s, 'sangue')
    elif b == 'frecce': asta(s, 'piuma'); s.t -= .05
    elif b == 'mantellina': stoffa(s, 'muschio', 9, 3, 1.6, 'bordo', .012)
    elif b == 'gonnella': stoffa(s, 'fodera', 7, 9, 1.3, None, sfr=.15); m = s.a[:, 1] < .010; s.use('muschio', m & (s.a[:, 3] < .5))
    elif b == 'spilla': medaglia(s, a_(0, -.150, Z(1.500)), rot(-24), .0265)
    elif b in ('cintura', 'tracolla'): cuoio_p(s)
    elif b == 'fianchi': nero(s, '141018')
    elif b == 'faretra':
        cuoio_p(s); a, e = a_(.085, .175, Z(1.00)), a_(-.120, .235, Z(1.475)); L = np.linalg.norm(e - a); t = ((s.p - a) @ nz(e - a)) / L; r = np.linalg.norm(s.p - a - nz(e - a) * (t * L)[:, None], axis=1); m = r > np.interp(t, [0, 1], [.046, .060]) + .0025; s.use('osso', m); s.eg = (70., 190., .5); s.line(np.where(~m & (np.abs(np.sin(np.arctan2(s.p[:, 0], s.p[:, 1]) * 3)) < .9), 1, 1), .001)
    elif b == 'bracciale': cuoio_p(s); t, r, an = B.arm(s); s.line(np.where(np.abs(an) > 2.2, np.abs(np.sin(t * 34)) * .008 + .5 * np.abs(np.abs(an) - 2.75) * .03, 1), .0018); s.use('bordo', np.abs(np.abs(t - .54) - .34) < .030)
    elif b == 'stivale': cuoio_p(s); s.t -= .06; s.use('fodera', np.abs(np.abs(((z - .135) / .083) % 1 - .5) - .5) < .16)
    elif b == 'fasce': s.use('piuma'); s.amp = .35; s.t -= .10; s.line(np.where(np.abs(s.a[:, 1]) < .9, np.abs(s.a[:, 1]) * .012, 1), .0010, .6)
    else: return False


def cp_(s):
    X, Y, Z_ = s.L; q = Grid.__new__(Grid); q.x, q.y, q.z = X, Y, Z_; return q
def asta(s, k):
    """Freccia: asta di legno, piume con rachide e barbe, punta di ferro."""
    t = s.a[:, 2]; s.use('legno'); m = np.abs(t - 1) < .3; s.use(k, m); s.use('ferro', t > 1.6); s.amp = .22; s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); s.t = np.where(m, .25 + .35 * (s.N @ L0), s.t); g = s.a[:, 0] * 9 - s.a[:, 1] * 2.2; s.line(np.where(m, np.abs(g % 1 - .5) * .010, 1), .0012, .7); s.line(np.where(m & (rnd(np.floor(g), 2) > .72), np.abs(g % 1 - .5) * .004, 1), .0022); s.light(m & (s.a[:, 1] < .16), .8); s.ink[:] = np.where(~m & (t < .5) & (np.abs(s.a[:, 0] - .5) < .5), s.ink, s.ink)
def medaglia(s, c, R_, r, em=.4, k='oro'):
    """Borchia dell'eclissi: anello d'oro, disco nero, un filo di luce."""
    q = (s.p - c) @ R_; e = np.hypot(q[:, 0], q[:, 2]); s.use(k); s.eg = (60., 160., .9); s.amp = .15; fr = q[:, 1] < .002; d = fr & (e < r * .74); s.over(d, '08050f'); g = np.arctan2(q[:, 2], q[:, 0]); s.glow(fr & (np.abs(e - r * .74) < r * (.05 + .07 * np.sin(g - .7))), 'ffd58a', em); s.line(np.where(fr, e - r * .98, 1), .0010); s.line(np.where(fr & (e > r), np.abs((g * 8 / np.pi) % 1 - .5) * .01, 1), .0010)


# ------------------------------------------------ tessitrice pallida
def capelli_p(s, k='chioma', luce=.24):
    """Ciocche: setole lunghe, un'onda di luce spezzata, punta piena d'inchiostro."""
    t, x, kk, sotto = s.a.T; s.use(k); g = noise(x * 5.2 + kk * 9.7, t * 1.6, kk * 3.1, 31); h = noise(x * 13 + kk * 5.1, t * 2.4, kk * 7.7, 32); s.t = .10 + .55 * (s.N @ L0) - .55 * sotto - .35 * np.clip((t - .55) / .45, 0, 1); s.amp = .10; s.cr = (150., 300.); s.eg = (1e6, 2e6, 0); s.light((np.abs(t - luce - .06 * g) < .070 + .050 * h) & (h > -.35) & (sotto < .5) & (s.N @ HL > .25), .95); s.light((g > .34) & (g < .42) & (t > .12) & (t < .85) & (sotto < .5), .5); s.line(np.where(np.abs(h) < .05, 0, 1), .001, .8)


def spider(s, b, l, B):
    x, y, z = s.x, s.y, s.z
    if b.startswith('leg'):
        i = int(b[3]); p = B.zampa(i); q = s.p * (l, 1, 1); D = []; T = []
        for k in range(3): a, e = p[k], p[k + 1]; d = e - a; t = np.clip((q - a) @ d / (d @ d), 0, 1); D.append(np.linalg.norm(q - a - t[:, None] * d, axis=1)); T.append(t)
        k = np.argmin(np.stack(D), 0); t = np.stack(T)[k, np.arange(s.m)]; Lk = a_(*[np.linalg.norm(p[j + 1] - p[j]) for j in range(3)])[k]; s.use('avorio'); s.amp = .24; s.fr = 80.; s.th = (.0, .62); s.dir = a_(*nz(p[2] - p[1])); s.eg = (50., 140., .5); s.cr = (80., 170.); crepe(s, .7, 11., .0014, .2, i)
        nodo = np.minimum(np.linalg.norm(q - p[1], axis=1) - .055, np.linalg.norm(q - p[2], axis=1) - .044); s.use('chitina', nodo < 0); s.line(nodo, .0030); f = (k == 2) * t + .16 * s.streak(70, 3) * (k == 2); s.use('chitina', f > .62); s.line(np.where((k == 2) & (np.abs(f - .62) < .03), (f - .62) * .3, 1), .0012, .8)
        for w in (.30, .37, .50): s.line(np.where(k == 1, (t - w - .012 * np.sin(np.arctan2(q[:, 0], q[:, 1]) * 2)) * Lk, 1), .0022, .9)
        s.use('chitina', (k == 0) & (t < .30 + .10 * s.nq)); s.t -= .10 * (z < .25)
    elif b == 'corpo': s.use('chitina'); s.amp = .26; s.fr = 50.; s.dir = a_(0, 1, .2); s.eg = (30., 90., .6); s.cr = (50., 120.); m = (np.abs(np.abs(x) - .052 - .03 * np.sin(y * 16)) < .012 + .006 * s.nq) & (z > .58); s.C[m] = PAL['avorio']; s.line(np.where(z > .57, np.abs(np.abs(x) - .052 - .03 * np.sin(y * 16)) - .013, 1), .0016)
    elif b == 'vita': s.use('chitina'); s.t -= .3
    elif b == 'gomitolo':
        H_, I, S_, E = bande(s.p, B.AB, B.AR, 11, 4); s.use('seta'); s.use(np.stack([hx(c) for c in ('e6dcff', 'a898d6', '64549a', '30265c')]), I % 3 == 1); s.amp = .16; s.fr = 60.; s.th = (-.02, .55); s.dir = a_(0, 1, 0); s.t += .10 * (H_ - .5); q = (S_ * 30 + .12 * s.nq + I * .37) % 1 - .5; s.line(q * .0105, .0019, .92); s.light((np.abs(q - .22) < .10) & (s.N @ L0 > .15), .55); s.line(np.where(H_ > 0, E * .30, 1), .0065); s.t -= .45 * np.exp(-E / .035) * 0
        lo = (H_ < .30) | (I < 0); gl = lo & (np.abs(q) > .20); s.C[lo] = np.stack([hx(c) for c in ('e4ffb0', '7be03a', '2b7a3a', '123a34')]); s.em[gl] = .75; s.tw[gl] = 1; s.t[lo] += .25
    elif b == 'ferri': s.use('oro'); s.use('sangue', s.a[:, 2] > .5); s.eg = (60., 160., .6); s.light(np.abs(s.a[:, 1] + .3) < .18, .8)
    elif b == 'filo': s.use('seta'); s.line(np.abs((s.a[:, 0] * 26 + s.a[:, 1] * .7) % 1 - .5) * .010, .0016)
    elif b == 'maschera':
        q = B.loc(s); X, Y, Z_ = q.x / 1.55, q.y / 1.55, q.z / 1.55; ax = np.abs(X); s.use('porcellana'); s.amp = .10; s.fr = 50.; s.th = (-.02, .42); s.dp = .52; s.cr = (110., 220.); s.eg = (90., 220., .4); s.t += .10; c, n = np.cos(.29), np.sin(.29); U_, V = ax - .0335, Z_ - .0060; U_, V = U_ * c + V * n, -U_ * n + V * c; o = np.hypot(U_ / .0290, V / .0125); s.ink[o < 1.15] = 1; s.line(np.where(U_ > .012, V - .010 - .55 * (U_ - .012), 1) + 9 * (U_ > .046), .0052)
        for dx, le in ((.028, .066), (.040, .048), (.017, .040)): w = .0016 * np.clip((le + Z_ + .004) / le, 0, 1) + .0002; s.line(np.where((Z_ < 0) & (Z_ > -le), ax - dx - .004 * np.sin(Z_ * 90 + dx * 300), 1), w * 2.4)
        zl = -.0590; m = np.hypot(X / .0150, (Z_ - zl) / (.0085 * (1 - .35 * np.cos(np.clip(X / .0150, -1, 1) * np.pi)))) < 1; s.use('sangue', m); s.line(np.where(ax < .021, Z_ - zl - .0012 * np.cos(X * 260), 1), .0014); br = np.where((ax > .010) & (ax < .056), Z_ - .0410 - .10 * (ax - .01) - .010 * np.sin((ax - .01) * 60), 1); s.line(br, .0044)
        k = X - .016 + .012 * np.sin(Z_ * 130) - .30 * (Z_ - .06); s.line(np.where((Z_ > .026) & (Y < .04), k, 1), .0020); s.line(np.where((Z_ > .055) & (Z_ < .085) & (X > .015) & (X < .050), Z_ - .066 - .4 * (X - .02), 1), .0014); d = np.hypot(X, (Z_ - .078)); s.over((d < .0085) & (Y < 0), 'b32436')
        for a_x, a_z in ((.052, -.030),): s.over((np.hypot(ax - a_x, Z_ - a_z) < .012) & (s.nq + s.streak(150, 3, a_(1, 0, 1)) > .05), 'e89aa6', .55)
    elif b == 'nuca': nero(s, '120a22')
    elif b == 'occhi': occhio(s, 'f6ffd0', '8dff3c')
    elif b == 'zanne': s.use('chitina'); s.eg = (50., 140., .7); s.light(s.N @ HL > .80, .7); q = B.loc(s); s.use('avorio', q.z < -.215 + .01 * s.nq)
    elif b == 'capelli': capelli_p(s)
    elif b == 'spilloni': s.use('oro'); s.use('sangue', s.a[:, 2] > .5)
    else: return False


# ------------------------------------------------ prigione: discepolo, segugio, cavaliere
def carta_p(s, u, d, v, sd=0, R=.020):
    """Sigillo di carta: colonna di segni a china, timbro dell'eclissi, bordi bruciati. d = metri dal fondo, v 0..1 dall'alto."""
    s.use('carta'); s.amp = .14; s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); s.t = .18 + .5 * (s.N @ L0) + np.minimum((s.ao - .7), 0); n = 5; q = (v - .10) / .62 * n; i = np.floor(q); f = q - i; ok = (q > 0) & (q < n) & (s.a[:, 3] % 2 < .5)
    for j in range(5): a = rnd(i, j, sd) ; h = rnd(i, j + 9, sd) > .45; c = .16 + .68 * rnd(i, j + 3, sd); L = .30 + .30 * a; k = np.where(h, np.maximum(np.abs(f - c) - .05, (np.abs(u) - L - .12) * .5), np.maximum(np.abs(u - (c - .5) * 1.1) - .075, (np.abs(f - .5) - L * .85))); s.ink = np.maximum(s.ink, ok & (k < 0) & (np.abs(u) < .66) & (f > .06) & (f < .94))
    m = (np.hypot(u * .028, d - .034) < R * .62) & (s.a[:, 3] % 2 < .5); s.over(m, 'b32436', .9); s.ink[m] = 0; s.ink = np.maximum(s.ink, np.hypot(u * .028, d - .034) < R * .34); b = np.minimum(d, .20) - .010 - .008 * noise(u * 5, u * 0, u * 0 + sd, 3); s.use('cuoio', b < 0); s.line(b, .0016); s.line(np.where(np.abs(u) > .5, (1 - np.abs(u)) * .03, 1), .0014)
def pece_p(s, vene=1., sd=0, col='ff9a3c', k='pece', al=('d8542c', '8a2c2c', '4a1630', '1c0a20'), nc='fff0b0', m=True, f=1.):
    """Pelle d'inchiostro con vene di brace: nucleo chiaro, alone scuro."""
    s.use(k); s.amp = .24; s.fr = 80.; s.th = (.06, .72); s.cr = (80., 170.); s.eg = (50., 140., .6)
    if vene: a = noise(s.x * 9 * f, s.y * 9 * f, s.z * 6.5 * f, 50 + sd); n = noise(s.x * 17 * f, s.y * 17 * f, s.z * 11 * f, 40 + sd) + .22 * noise(s.x * 60 * f, s.y * 60 * f, s.z * 60 * f, 41); d = np.abs(n) / 17 / f + 9 * (1 - np.asarray(m, F)); w = .0042 / np.sqrt(f) * np.clip((a + .15 * vene) * 2.6, 0, 1); s.C[d < w * 2.2] = np.stack([hx(c) for c in al]); s.glow(d < w, col, .85); s.over(d < w * .38, nc)


def corrupted(s, b, l, B):
    Z = B.Z; x, y, z = s.x, s.y, s.z; X, Y, Z_ = s.L; ax = np.abs(X)
    if b == 'maschera':
        s.use('porcellana'); s.amp = .12; s.fr = 50.; s.th = (.0, .46); s.dp = .50; s.cr = (110., 220.); s.eg = (90., 220., .4); s.t += .06; c, n = np.cos(.24), np.sin(.24); U_, V = ax - .0345, Z_ - .0062; U_, V = U_ * c + V * n, -U_ * n + V * c; o = np.hypot(U_ / .0285, V / .0165); s.ink[o < 1.1] = 1; s.line(np.where((ax > .010) & (ax < .058), Z_ - .0400 - .16 * (ax - .01), 1), .0036)
        g = np.abs(((X + .030) * 95) % 1 - .5) * .0105; bo = np.maximum(np.abs(Z_ + .0640), 0); s.line(np.where(ax < .034, bo, 1), .0016); s.line(np.where((ax < .034) & (bo < .0085), g, 1), .0015)   # bocca cucita
        for q, m in ((X - .020 + .014 * np.sin(Z_ * 120) - .25 * (Z_ - .05), (Z_ > .022)), (Z_ + .030 + .5 * (X - .05) + .006 * np.sin(X * 210), (X > .030)), (X + .012 - .010 * np.sin(Z_ * 150) + .5 * (Z_ + .03), (Z_ < -.004) & (Z_ > -.050) & (X < .004))): s.line(np.where(m, q, 1), .0030); s.glow(m & (np.abs(q) < .0010), 'ff9a3c', .8)
        zz = Z_ + .030 + .55 * (X + .02); s.t -= .4 * ((zz < .012) & (X < .010))
    elif b == 'vuoto': nero(s, '0a0410'); n = noise(X * 60, Y * 60, Z_ * 60, 5); s.glow((n > .40) & (X < .012) & (Z_ < -.01), 'c8381e', .5)
    elif b == 'occhio': occhio(s, 'fff6c8', 'ff8a1e')
    elif b == 'sigillo': carta_p(s, s.a[:, 0], s.a[:, 1], s.a[:, 2], 3)
    elif b == 'carte': k = np.floor(s.a[:, 3] / 2); [carta_m(s, k == i, i) for i in range(3)]
    elif b == 'cappuccio': bo = bocca_cap(cp_(s), r=CAP['corrupted']['r']); cappuccio_p(s, bo, 'mattone', 'arancio', 'vino', .0080)
    elif b == 'bavero': stoffa(s, 'mattone', 8, 6, 1.45, None, sfr=.25)
    elif b.startswith('striscia'): stoffa(s, 'mattone', 2, 3 + int(b[-1]), .15, None, lati_=True, sfr=.5)
    elif b == 'veste': s.use('notte'); s.amp = .28; s.fr = 60.; s.dir = a_(.4, 0, -1); s.cr = (55., 130.); v_ = z - Z(1.185) - 1.75 * np.abs(x + .012) + .3 * (y > -.02); m = (np.abs(v_ * .5 + .0165) < .0175) & (y < 0); s.use('arancio', m); s.line(np.where(y < 0, np.abs(v_ * .5 + .0165) - .0175, 1), .0022)
    elif b == 'petto': pece_p(s, 1.6)
    elif b in ('fascia', 'nodo'): s.use('arancio'); s.amp = .30; s.fr = 70.; s.dir = a_(1, 0, .15); s.cr = (45., 110.); s.eg = (50., 150., .4)
    elif b.startswith('coda'): stoffa(s, 'arancio', 2, 5, .12, 'mattone', .010, lati_=True, sfr=.3)
    elif b == 'fune': s.use('paglia'); s.amp = .22; s.fr = 120.; s.cr = (60., 130.); s.eg = (40., 110., .5); g = noise(x * 120, y * 120, z * 120, 4); s.line(np.where(g > .55, 0, 1), .001, .5)
    elif b == 'brache': s.use('notte'); s.amp = .30; s.fr = 55.; s.dir = a_(.1, 0, -1); s.cr = (45., 110.); s.eg = (40., 120., .35); s.t -= .04
    elif b == 'gambale': s.use('carta'); s.amp = .25; s.t -= .22; s.cr = (50., 120.); s.dir = a_(1, 0, .2); m = z < .115; s.use('pece', m); s.line(z - .115, .0024)
    elif b in ('braccio', 'mano'): pece_p(s, 1. if b == 'braccio' else .7, 2)
    elif b == 'polso': s.use('carta'); s.amp = .25; s.t -= .14; s.cr = (50., 120.); s.dir = a_(.2, 1, 0)
    else: return False
def carta_m(s, m, sd):
    if not m.any(): return
    q = Tx.__new__(Tx); q.__dict__.update({k: (v[m] if isinstance(v, np.ndarray) and len(v) == s.m and k not in ('dir',) else v) for k, v in s.__dict__.items()}); q.m = int(m.sum()); carta_p(q, q.a[:, 0], q.a[:, 1], q.a[:, 2], sd)
    for k in ('C', 't', 'ink', 'lit', 'ov'): getattr(s, k)[m] = getattr(q, k)
    s.amp, s.cr, s.eg = q.amp, q.cr, q.eg


def pinna_p(s, k='pinna', sf=.0):
    i, h, ra, bk = s.a.T; m = ra < .5; s.use(k); s.use('avorio', ~m); s.amp = .22; s.fr = 70.; s.dir = a_(0, .3, 1); s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); s.t = np.where(m, .10 + .55 * h - .42 * (h < .28 + .10 * s.nq) + .25 * (s.N @ L0) + .10 * s.streak(60, 4), s.t); f = np.abs(i % 1 - .5) * 2; s.line(np.where(m, (1 - f) * .030 + .001, 1), .0045); s.line(np.where(m & (h < .97), np.abs(((h * 5 + .5 * f) % 1) - .5) * .06 + .010 * (s.nq < 0), 1), .0016, .6); s.line(np.where(m, (1 - h) * .10, 1), .0036); s.light(m & (h > .84) & (h < .93), .5)


def gobba_p(s, x, y, z):
    """Dorso a sella: strisce scure di traverso e due file di luci fredde, perche' il segugio si vede soprattutto dall'alto."""
    n = noise(x * 9, y * 7, z * 9, 15); q = y * 6.2 + .30 * n - 1.1 * np.abs(x); f = np.abs(q % 1 - .5) * 2; w = .60 - 1.9 * np.clip(np.abs(x) - .02, 0, 1) - 1.2 * np.clip(.93 - z, 0, 1); m = (s.N[:, 2] > -.05) & (z > .70) & (f < w) & (y > -.52); s.C[m] = np.stack([hx(c) for c in ('6f86b4', '34437e', '1f2454', '100f2c')]); s.line(np.where((s.N[:, 2] > -.05) & (z > .70) & (y > -.52) & (w > .02), (f - w) * .08, 1), .0024)
    r_ = np.hypot((np.abs(x) - .066) , ((y * 6.2 + .30 * n - 1.1 * np.abs(x) + .5) % 1 - .5) / 6.2); k = (s.N[:, 2] > .3) & (z > .80) & (y > -.45) & (y < .50); s.line(np.where(k, r_ - .0150, 1), .0026); s.glow(k & (r_ < .0125), '5ff0ff', .8)


def hound(s, b, l, B):
    x, y, z = s.x, s.y, s.z; u, v, w = B.lt(s)
    if b in ('corpo', 'coda'):
        s.use('abisso'); s.amp = .24; s.fr = 45.; s.dir = a_(0, 1, -.15); s.th = (-.02, .60); s.cr = (40., 100.); s.eg = (25., 80., .55); s.t += .05; bl = (z < .74 + .10 * np.abs(y) + .02 * s.nq + .05 * s.streak(40, 2, a_(0, 1, 0))) & (np.abs(x) < .165) & (y < .45) & (z > .56 + .02 * s.nq) & (s.N[:, 2] < .10 + .12 * s.nq); s.use('ventre', bl); s.t = np.where(bl, s.t + .25, s.t); gobba_p(s, x, y, z)
        n = noise(x * 13, y * 9, z * 13, 5); mk = (n > .36) & (z > .86) & (s.N[:, 2] > .1); s.use('notte', mk); s.line(np.where(z > .84, (n - .36) / 26, 1), .0016)
        r_ = np.floor((z + .5) * 38); q = np.hypot(((y * 30 + .5 * (r_ % 2)) % 1 - .5) / 30, ((z + .5) * 38 % 1 - .85) / 38); fs = (np.abs(x) > .08) & (z > .50) & (y > -.40) & (y < .50) & (noise(x * 7, y * 7, z * 7, 8) > .05); s.line(np.where(fs & (((z + .5) * 38 % 1) < .85), q - .0135, 1), .0013, .6)
        for i in range(3): c = -.455 - .045 * i; d = y - c - .55 * (z - .93) ** 2 * 6 - .15 * (z - .93); k = (np.abs(z - .930 + .02 * i) < .070 - .010 * i) & (np.abs(x) > .06); s.line(np.where(k, d, 1), .0100); s.glow(k & (np.abs(d) < .0040 * np.clip(1.2 - np.abs(z - .93) / .075, 0, 1)), '5ff0ff', .8)
        s.use('notte', z < .055 + .02 * s.nq)
    elif b == 'cranio':
        s.use('avorio'); s.C[:] = np.stack([hx(c) for c in ('e4eeec', 'a9b8c6', '62659a', '2b2c5c')]); s.amp = .22; s.fr = 55.; s.dir = a_(0, 1, .1); s.cr = (45., 110.); s.eg = (30., 90., .6); s.th = (-.02, .60); s.t += .04; crepe(s, .8, 12., .0018, .12, 2); g = (w < .975 + .012 * np.abs(np.sin(np.arctan2(u, -(v + .88)) * 12)) - .03 * np.clip(v + .80, 0, .3)) & (v < -.70); s.use('gengiva', g); s.line(np.where(v < -.70, w - (.975 + .012 * np.abs(np.sin(np.arctan2(u, -(v + .88)) * 12)) - .03 * np.clip(v + .80, 0, .3)), 1), .0026); o = np.hypot((v + .862) / .036, (w - 1.078) / .030); m = (np.abs(u) > .06) & (o < 1.05); s.ink[m] = 1
        n = noise(u * 16, v * 11, w * 16, 6); s.use('abisso', (v > -.70 + .05 * n) & ~g); s.line(np.where(np.abs(v + .70 - .05 * n) < .02, v + .70 - .05 * n, 1), .0022)
    elif b == 'occhi': occhio(s, 'ffffff', '7df6ff')
    elif b == 'mascella': s.use('abisso'); s.amp = .22; s.fr = 55.; s.dir = a_(0, 1, 0); s.cr = (45., 110.); s.eg = (30., 90., .6); g = (w > .893 + .006 * np.sin(np.arctan2(u, -(v + .88)) * 16)) & (v < -.70); s.use('gengiva', g); s.use('ventre', (s.N[:, 2] < -.35)); s.line(np.where(v < -.70, w - (.893 + .006 * np.sin(np.arctan2(u, -(v + .88)) * 16)), 1), .0022); crepe(s, .6, 14., .0016, .2, 4)
    elif b in ('denti', 'denti2'): s.use('avorio'); s.t += .12 - .55 * (s.a[:, 0] < .16); s.cr = (1e6, 2e6); s.light(np.abs(s.a[:, 1] + .2) < .25, .8); s.line(np.where(s.a[:, 0] < .30, np.abs(s.a[:, 1] - .55) * .012, 1), .0010, .7)
    elif b == 'antenna': s.use('abisso'); s.line(np.abs((s.a[:, 0] * 14) % 1 - .5) * .030, .0018, .8); s.glow(s.a[:, 0] > .90 + .03 * s.nq, '5ff0ff', .8)
    elif b == 'esca': al = np.ones(s.m, bool); s.over(al, '4fe6ff'); s.over(s.N @ nz(a_(-.3, -.6, .7)) > .30, 'eaffff'); s.over(s.N[:, 2] < -.45, '1c8fd0'); s.em[:] = 1; s.tw[:] = 1; s.cv[:] = 0; s.ao[:] = 1
    elif b == 'filamenti': s.glow(np.ones(s.m, bool), '3fc8f0', .7)
    elif b == 'artigli': s.use('avorio'); s.C[s.a[:, 0] < .40] = PAL['notte']; s.light(np.abs(s.a[:, 1] + .2) < .2, .7)
    elif b == 'collare': ferro_p(s, 'ferro', .34)
    elif b == 'catena': ferro_p(s, 'ferro', .30)
    elif b.startswith('cresta') or b.startswith('pinna'): pinna_p(s)
    else: return False


def bordo_p(s, k='verderame'): s.use(k); s.amp = .20; s.fr = 80.; s.eg = (45., 130., .9); s.cr = (70., 160.); g = noise(s.x * 60, s.y * 60, s.z * 60, 12); s.use('oro', (g > .30) & (s.cv > 10))
def knight(s, b, l, B):
    Z = B.Z; x, y, z = s.x, s.y, s.z; X, Y, Z_ = s.L; ax = np.abs(X)
    if b == 'elmo':
        ferro_p(s, rug=.46 - .9 * np.clip(-.05 - Z_[0] * 0, 0, .1)); ru = noise(X * 30, Y * 30, Z_ * 14, 7) * .035 + Z_ + .070; m = ru < 0; s.use('ruggine', m); s.line(np.where(np.abs(ru) < .02, ru, 1), .0016); an = np.arctan2(X, -Y)
        for i in range(3):
            for j in range(2): s.ink[(Y < 0) & (np.hypot(ax - .034 - .020 * i, Z_ + .052 + .022 * j + .004 * i) < .0058)] = 1
        s.line(np.where((Y > -.04) & (Z_ > -.12), np.abs(np.abs(an) - 1.72) * .10, 1), .0020); s.light((Y > -.04) & (np.abs(np.abs(an) - 1.765) < .014) & (Z_ > -.12), .7); k = np.hypot((np.abs(an) - 1.92) * .10, ((Z_ + .4) * 24 % 1 - .5) / 24); s.light((Y > -.04) & (k < .0052), .9); s.line(np.where(Y > -.04, k - .0062, 1), .0013)
    elif b == 'buio': nero(s)
    elif b == 'occhi': s.over(np.ones(s.m, bool), 'ff8a1e'); s.over(np.abs(ax - .036) < .020, 'ffe9a0'); s.em[:] = 1; s.ao[:] = 1; s.cv[:] = 0; s.ink[:] = 0
    elif b in ('bordi', 'orlocorazza'): bordo_p(s)
    elif b == 'corallo': s.use('corallo'); s.amp = .24; s.fr = 110.; s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); t = (s.a[:, 0] + 3 - s.a[:, 2]) / 4; s.t += .55 * (t - .55); n = noise(x * 130, y * 130, z * 130, 5); s.light(n > .50, .75); s.over(t > .90, 'fff0dc'); s.line(np.abs(s.a[:, 1] - .3 - .2 * s.nq) * .02, .0010, .5)
    elif b == 'corazza': ferro_p(s, rug=.34); s.line(np.where(y < 0, np.abs(z - Z(1.235) - .22 * np.abs(x)) , 1), .0024); s.light((y < 0) & (np.abs(z - Z(1.228) - .22 * np.abs(x)) < .0022), .8); m = (y < 0) & (z < Z(1.40)); eclissi(s, (y < 0) & (np.abs(x) < .13), x, z - Z(1.375), .046, 'ff9a3c', .30, 10) if False else None
    elif b == 'collo': ferro_p(s, rug=.5)
    elif b == 'maglia': s.use('ferro'); s.t -= .25; q = np.hypot(((np.arctan2(x, -y) * 14 + .5 * (np.floor(z * 90) % 2)) % 1 - .5), (z * 90 % 1 - .5)); s.line((q - .38) * .010, .0014)
    elif b in ('falda',): u, e, i, bk = s.a.T; ferro_p(s, rug=.34); m = e < .016; s.use('verderame', m & (bk < .5)); s.line(e - .016, .0020); a = np.arctan2(x, -y); k = np.hypot(((a * 5) % 1 - .5) / 5 * .18, e - .036); s.light(k < .0062, .9); s.line(k - .0074, .0014); s.t -= .6 * bk
    elif b == 'sottana': stoffa(s, 'vino', 8, 4, 1.4, None, sfr=.35)
    elif b == 'mantello':
        u, e, v, B_ = stoffa(s, 'sangue', 6, 7, .75, 'bordo', .014, rov='vino', lati_=True, sfr=.35); eclissi(s, ~B_ & (e > .03), u * (.30 + .06 * v), -(v - .44) * .92, .105, 'ffb45a', .22, 11)
    elif b in ('cintura',): cuoio_p(s)
    elif b == 'fibbia': medaglia(s, a_(0, -.156, Z(1.050)), rot(-4), .040, .4, 'verderame')
    elif b == 'conchiglia':
        f, t = s.a[:, 0], s.a[:, 1]; bk = s.a[:, 3] > .5; s.use('conchiglia'); s.amp = .16; s.fr = 60.; s.dir = a_(1, 0, -.6); s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); q = ((f + 1) / 2 * 11) % 1 - .5; s.line(np.where(~bk, (.5 - np.abs(q)) * .05 * (.25 + t), 1), .0052); s.light(~bk & (np.abs(q + .10) < .10) & (t > .12), .7); g = t + .010 * np.cos(q * 6.28) + .012 * s.nq
        for a, w in ((.34, .05), (.58, .07), (.82, .05)): m = ~bk & (np.abs(g - a) < w * .5); s.C[m] = PAL['corallo'] * .55 + PAL['conchiglia'] * .45; s.line(np.where(~bk, (np.abs(g - a) - w * .5) * .28, 1), .0014, .7)
        s.line(np.where(~bk, (1 - t) * .28, 1), .0036); s.use('vino', bk); s.t -= .4 * bk
    elif b == 'spallaccio': ferro_p(s, rug=.32)
    elif b.startswith('cirripedi'): s.use('conchiglia'); t = s.a[:, 0]; s.ink[t > .72] = 1; s.cr = (1e6, 2e6); s.line(np.abs((s.a[:, 1] * 2.5) % 1 - .5) * .012, .0014); s.light((t > .42) & (t < .60), .6)
    elif b.startswith('alghe'): s.use('alga'); s.amp = .25; s.cr = (1e6, 2e6); s.line(np.abs(s.a[:, 1]) * .02, .0018); s.light(np.abs(np.abs(s.a[:, 1]) - .55) < .12, .4)
    elif b == 'armbraccio':
        ferro_p(s, rug=.36); q = np.abs(s.p); t = ((q - B.E) @ (B.R - B.E)) / ((B.R - B.E) @ (B.R - B.E)); m = (np.abs(t - .955) < .034); s.use('verderame', m); s.line(np.where(t > .5, t - .915, 1) * .28, .0018)
    elif b == 'guanto': ferro_p(s, rug=.5); s.t -= .10; s.cr = (60., 140.)
    elif b == 'armgamba': ferro_p(s, rug=.36 - .25 * 0); r_ = noise(x * 24, y * 24, z * 12, 9) * .07 + z - .045; s.use('ruggine', r_ < 0); s.line(np.where(np.abs(r_) < .04, r_, 1), .0018); t, r, an = B.leg(s); s.t += .12 * ((an < 0) & (z < .5)) - .12 * ((an > 0) & (z < .5)); s.line(np.where((np.abs(an) < .22) & (z < .46), an * .07, 1), .0016, .7)
    else: return False


# ------------------------------------------------ santuario: officiante, eco, colosso, araldo
def stelle(s, m, sd=0, f=34., col='ffffff', em=.9):
    """Cielo notturno: punti di luce sparsi, qualcuno a croce."""
    q = s.p * f; c = np.floor(q); h = rnd(c[:, 0] + 57 * c[:, 1] + 113 * c[:, 2], 1, sd); o = (np.stack([rnd(c[:, 0] + 57 * c[:, 1] + 113 * c[:, 2], j, sd) for j in (2, 3, 4)], 1) * .5 + .25); d = np.linalg.norm(q - c - o, axis=1); k = m & (h > .62) & (d < .05 + .10 * (h - .62) / .38); s.over(k, col); s.em = np.maximum(s.em, k * em); s.tw = np.maximum(s.tw, k * 1.)


def mage(s, b, l, B):
    Z = B.Z; x, y, z = s.x, s.y, s.z; X, Y, Z_ = s.L
    if b == 'cappuccio': cappuccio_p(s, bocca_cap(cp_(s), r=CAP['mage']['r']), 'seraf', 'oro', 'viola', .0105)
    elif b == 'vuoto': nero(s, '08041a'); stelle(s, np.ones(s.m, bool), 1, 26. / B.K * 1.4, 'd8c0ff')
    elif b == 'corona': rr = np.hypot(X, Z_ + .002); al = np.ones(s.m, bool); s.over(al, '8a34ff'); s.over(rr < .0560 + .003 * s.nq, 'ffae38'); s.over(np.abs(rr - .0470) < .0026, 'ffeebc'); s.em[:] = 1; s.ao[:] = 1; s.cv[:] = 0; s.ink[:] = 0
    elif b in ('aureola', 'ditali'): oro_p(s)
    elif b == 'busto': s.use('seraf'); s.amp = .25; s.cr = (60., 140.); s.t -= .08
    elif b == 'sopraveste': stoffa(s, 'seraf', 10, 2, 2.1, 'oro', .017, rov='viola', lati_=True)
    elif b == 'tunica': u, e, v, B_ = stoffa(s, 'viola', 4, 5, .60, 'oro', .014); stelle(s, ~B_ & (e > .03), 2, 17., 'e8d0ff', .5)
    elif b == 'stola':
        u, e, v, B_ = stoffa(s, 'oro', 1, 5, .15, 'viola', .010, lati_=True, pw=0); eclissi(s, ~B_, u * (.034 + .044 * v), (v - .74) * .84, .032, 'fff2c8', .35, 8)
        for i in range(4): d = np.hypot(u * (.034 + .044 * v), (v - .16 - .115 * i) * .84); m = ~B_ & (d < .016) & (np.hypot(u * (.034 + .044 * v) + .007, (v - .16 - .115 * i) * .84 - .003) > .0125); s.ink[m] = .95
    elif b == 'cintura': cuoio_p(s, 'viola'); q = np.abs(np.abs(z - Z(1.115) - .04 * x) - .020) < .0055; s.use('oro', q)
    elif b == 'fibbia': medaglia(s, a_(0, -.132, Z(1.110)), np.eye(3), .036, .5)
    elif b == 'pellegrina': stoffa(s, 'viola', 8, 4, 1.45, 'oro', .017)
    elif b == 'mantello': u, e, v, B_ = stoffa(s, 'viola', 6, 3, .62, 'oro', .013, rov='notturno', lati_=True, sfr=.3); eclissi(s, ~B_ & (e > .03), u * (.23 + .06 * v), -(v - .56) * 1.0, .082, 'ffd98a', .35, 11)
    elif b == 'manica': u, e, v, B_ = stoffa(s, 'seraf', 5, 3, .80, 'oro', .017, rov='viola'); s.line(np.where(~B_, e - .030, 1), .0018); s.line(np.where(~B_, e - .036, 1), .0012)
    elif b == 'mano': pece_p(s, .7, 3, 'c080ff', 'notturno', ('8a4ae0', '5a2aa0', '341668', '180a38'), 'f4e0ff')
    elif b == 'catena': oro_p(s)
    elif b == 'turibolo': oro_p(s); t = s.a[:, 0]; a = np.arctan2(x - .224, y + .127); k = (np.abs(t - .42) < .075) & (np.abs((a / np.pi * 4) % 1 - .5) < .24); s.glow(k, 'c98aff', .9); s.line(np.where(np.abs(t - .42) < .09, .001 + np.abs(np.abs((a / np.pi * 4) % 1 - .5) - .24) * .02, 1), .0014)
    else: return False
def oro_p(s, k='oro'): s.use(k); s.amp = .16; s.fr = 70.; s.th = (.05, .62); s.dp = .44; s.eg = (50., 140., .9); s.cr = (80., 170.); g = s.streak(120, 6, lng=.05); s.light(g > .72, .6)


def specter(s, b, l, B):
    Z = B.Z; x, y, z = s.x, s.y, s.z; X, Y, Z_ = s.L; ax = np.abs(X)
    if b in ('volto', 'eco'):
        if b == 'eco': RT = rot(0, l * 6, l * 58); q = (s.p - B.W(l * .070, .030, .004)) @ RT / B.K / .90; X, Y, Z_ = q.T; ax = np.abs(X)
        s.use('porcellana' if b == 'volto' else 'brina'); s.amp = .14; s.fr = 45.; s.th = (.02, .46); s.dp = .46; s.cr = (100., 210.); s.eg = (80., 200., .4); s.t += .06 - .26 * (b == 'eco'); c, n = np.cos(-.35), np.sin(-.35); U_, V = ax - .0315, Z_ - .0195; U_, V = U_ * c + V * n, -U_ * n + V * c; e = np.hypot(U_ / .0265, V / .0165); fr = Y < -.015; s.ink[fr & (e < 1.08)] = 1; s.t -= .42 * np.exp(-np.maximum(e - 1, 0) / .30) * fr; m = np.hypot(X / .0205, (Z_ + .084) / .0390); s.ink[fr & (m < 1.02)] = 1; s.line(np.where(fr, (m - 1.12) * .02, 1), .0020)
        for dx, le, w in ((.0315, .150, .0046), (.0230, .085, .0030), (.0400, .095, .0032)): t = np.clip((.008 - Z_) / le, 0, 1); d = ax - dx - .0045 * np.sin(Z_ * 60 + dx * 400); k = fr & (Z_ < .008) & (t < 1); s.line(np.where(k, d, 1), w * 1.6 * (1 - t) ** .6 + .0004); s.glow(k & (np.abs(d) < w * .55 * (1 - t) ** .6), '7df4ff', .7 if b == 'volto' else .35)
        s.line(np.where((ax > .008) & (ax < .055) & fr, Z_ - .052 + .30 * (ax - .008), 1), .0040); k = X + .012 - .016 * np.sin(Z_ * 90) + .2 * (Z_ - .08); s.line(np.where((Z_ > .056) & fr, k, 1), .0022)
    elif b == 'vuoto': nero(s, '0a0a26')
    elif b == 'occhi': occhio(s, 'ffffff', '7df4ff')
    elif b == 'velo': s.use('brina'); s.amp = .30; s.fr = 50.; s.dir = a_(0, .2, -1); s.th = (.02, .58); s.cr = (45., 110.); s.eg = (40., 120., .45); dn = (s.N * nz(s.p - B.HC)).sum(1); ins = dn < -.1; s.use('abissale', ins); s.t = np.where(ins, s.t - .3, s.t); s.t -= .30 * np.clip((-.02 - Z_) / .22, 0, 1)
    elif b == 'diadema': s.use('argento'); s.eg = (50., 140., .9); s.t -= .05; s.line(np.where(s.a[:, 2] < .5, np.abs((s.a[:, 0] * 30) % 1 - .5) * .02, 1), .0014)
    elif b == 'busto': s.use('brina'); s.amp = .26; s.fr = 60.; s.cr = (40., 100.); s.t -= .22; s.dir = a_(1, 0, -.3)
    elif b == 'drappo': stoffa(s, 'seraf', 6, 5, 1.2, None, rov='abissale')
    elif b == 'veste': stoffa(s, 'brina', 9, 8, 1.7, None, rov='abissale', sfr=.35)
    elif b == 'sotto': u, e, v, B_ = stoffa(s, 'abissale', 7, 3, 1.5, None, rov='notturno', sfr=.2); g = np.clip((v - .62) / .4, 0, 1) + .12 * s.streak(40, 7, a_(0, 0, 1)); s.over((g > .55) & ~B_, '7df4ff', .55); s.em = np.maximum(s.em, (g > .55) * .22)
    elif b == 'strascico': stoffa(s, 'brina', 7, 5, .75, None, rov='abissale', lati_=True, sfr=.65)
    elif b == 'manica': stoffa(s, 'brina', 6, 4, .95, None, rov='abissale', sfr=.40)
    elif b == 'mano': s.use('porcellana'); s.amp = .24; s.t -= .14; s.cr = (70., 160.); g = ((s.p * (l, 1, 1) - B.R) @ nz(B.N - B.R)) / B.KZ + .02 * s.nq; s.use('abissale', g > .165); s.line(np.where(g > .1, g - .165, 1), .0020)
    elif b == 'unghie': s.use('notturno'); s.light(np.abs(s.a[:, 1] + .2) < .2, .8)
    else: return False


def sale_p(s, em=0.):
    """Cristallo di sale: gradini quadrati appena incisi su ogni faccia, spigoli lucidi, una venatura di luce."""
    u, v, k, h = s.a.T; q = np.maximum(np.abs(u), np.abs(v)); s.use('nucleo' if em else 'sale'); s.amp = .12; s.fr = 26.; s.th = (.06, .66); s.dp = .56; s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); o = .08 * (rnd(np.round(k * 20), 3) - .5); j = noise(u * 3 + k, v * 3, k * 7, 5) * .035
    for r_, a, mi in ((.66, -.16, .0), (.34, .14, .060)): r_ = r_ + o; m = (q + j < r_) & (h > mi); s.t = np.where(m, s.t + a, s.t); lato = np.where(np.abs(u) > np.abs(v), u, -v) > 0; s.line(np.where((h > mi) & lato, (q + j - r_) * h, 1), .0034, .80); s.light((h > mi) & ~lato & (np.abs(q + j - r_) * h < .0022), .8)
    s.light((q > 1 - .0045 / h) & (s.nq > -.55), .95); w = u * .8 + v - .8 * (rnd(np.round(k * 20), 5) - .2); s.light(((np.abs(w) < .055) | (np.abs(w + .15) < .020)) & (s.N @ L0 > .05), .75); s.t -= .22 * np.clip((.62 - s.ao) / .4, 0, 1)
    if em: s.em[:] = np.where(s.ink > .5, 0, em); s.ao[:] = np.maximum(s.ao, .5)
def golem(s, b, l, B):
    Z = B.Z; x, y, z = s.x, s.y, s.z; X, Y, Z_ = s.L; ax = np.abs(X)
    if b in ('roccia', 'collo', 'piede'):
        d0 = np.linalg.norm(s.p - a_(0, -.262, Z(1.315)), axis=1) if b != 'piede' and l > 0 or b == 'roccia' else np.full(s.m, 9.); pece_p(s, 1.8, 6, 'd884ff', 'basalto', ('a04ce8', '6a2cb0', '3a1870', '1a0c3c'), 'fff0ff', (d0 < .34 + .10 * s.nq) if s.n == 'roccia' else np.zeros(s.m, bool), .55); s.amp = .16; s.fr = 38.; s.th = (.04, .60); s.cr = (32., 80.); s.eg = (18., 55., .85); crepe(s, .8, 6.5, .0028, .14, 3); g = noise(x * 7, y * 7, z * 7, 6) + .5 * noise(x * 30, y * 30, z * 30, 8); m = (s.N[:, 2] > .45) & (g > .05); s.use('sale', m); s.line(np.where(s.N[:, 2] > .40, np.where(np.abs(g - .05) < .08, (g - .05) / 14, 1), 1), .0022); c = np.linalg.norm(s.p - a_(0, -.262, Z(1.315)), axis=1); s.glow((c < .175 + .010 * s.nq) & (s.n == 'roccia') & (s.ao < .62), '7a2cd8', .55)
    elif b == 'nucleo': sale_p(s, .95)
    elif b in ('drusa', 'drusa2', 'spalla', 'spallad', 'pugno', 'scaglie', 'ginocchio', 'corona'): sale_p(s)
    elif b == 'statua':
        s.use('porcellana'); s.amp = .16; s.fr = 45.; s.th = (.02, .48); s.dp = .48; s.cr = (70., 160.); s.eg = (60., 160., .5); fr = Y < -.02; e_ = np.sqrt(np.clip(1 - ((ax - .0325) / .0235) ** 2, 0, 1)); s.line(np.where(fr & (e_ > 0), Z_ + .0010 + .0055 * np.cos((ax - .0325) / .022 * 1.5), 1), .0040 * e_); s.line(np.where(fr & (e_ > 0), Z_ - .0170 + .0060 * ((ax - .0325) / .023) ** 2, 1), .0028 * e_); s.line(np.where(fr & (ax < .019), Z_ + .0640 + .0016 * np.cos(X * 200), 1), .0022); h = (Z_ > .062 + .010 * np.cos(X * 40)) | (Y > .0); s.use('sale', h); s.t -= .12 * h; s.line(np.where(Y < .01, Z_ - .062 - .010 * np.cos(X * 40), 1), .0020)
        for q, m in ((X - .012 - .020 * np.sin(Z_ * 70) - .35 * (Z_ - .02), (Z_ > -.03)), (Z_ + .020 + .6 * (X - .03) + .006 * np.sin(X * 150), (X > .024)), (X + .036 + .010 * np.sin(Z_ * 110), (Z_ < -.030))): s.line(np.where(m & (Y < .03), q, 1), .0046); s.glow(m & (Y < .03) & (np.abs(q) < .0017), 'd884ff', .85)
    else: return False


def fuoco_p(s, t): lume(s, 'ffd658', 'ff8420', 'd4301a', t)
def demon(s, b, l, B):
    Z = B.Z; x, y, z = s.x, s.y, s.z; X, Y, Z_ = s.L; ax = np.abs(X); BR = ('ff7a3a', 'c83a26', '7a1c2a', '2e0c1e')
    if b in ('corpo', 'gambe', 'testa', 'mano'):
        if b == 'gambe': f = np.clip((.62 - z) / .34, 0, 1.2)
        elif b in ('corpo', 'mano'): f = (np.stack([np.abs(x), y, z], 1) - B.S) @ B.AX / np.linalg.norm(B.R - B.S); f = np.where(np.abs(x) > B.S[0], np.clip((f - .52) / .30, 0, 1.2), 0)
        else: f = np.zeros(s.m)
        f = f + .30 * s.streak(26, 5, a_(.2, 0, 1)); m = f > .5; pece_p(s, 1.5, 7, 'ffa23c', 'brace', BR, 'fff2b8', m | (noise(x * 5, y * 5, z * 5, 9) > .30)); s.use('carbone', m & (s.em < .1) & (s.C[:, 1, 0] > .6)); s.line(np.where(np.abs(f - .5) < .06, (f - .5) * .05, 1), .0020); s.eg = (45., 130., .7); s.cr = (55., 130.); s.th = (.02, .60)
        if b == 'testa':
            fr = Y < -.03; c, n = np.cos(.35), np.sin(.35); U_, V = ax - .0350, Z_ - .0058; U_, V = U_ * c + V * n, -U_ * n + V * c; e = np.hypot(U_ / .0290, V / .0145); s.ink[fr & (e < 1.05)] = 1; q = Z_ + .066 - .010 * np.clip(ax / .05, 0, 1) ** 2; s.ink[fr & (np.abs(q) < .0080) & (ax < .056)] = 1; s.em[fr & ((e < 1.1) | (np.abs(q) < .010))] = 0; s.use('carbone', (Z_ > .068 + .012 * s.nq) | (Y > .05)); s.line(np.where(fr & (ax < .050), np.abs(np.abs(((X + .5) * 105) % 1 - .5) - .5) * .012 + 9 * (np.abs(q) > .017), 1), .0018)
            for i in range(3): s.line(np.where(fr & (ax < .030 - .006 * i), Z_ - .050 - .012 * i - .3 * ax, 1), .0022)
    elif b == 'occhi': occhio(s, 'fffbd0', 'ffb02c')
    elif b == 'zanne': s.use('avorio'); s.t += .1; s.light(np.abs(s.a[:, 1] + .2) < .25, .8)
    elif b in ('artigli', 'unghie'): s.use('carbone'); t = s.a[:, 0]; s.C[t < .22] = np.stack([hx(c) for c in BR]); s.light(np.abs(s.a[:, 1] + .2) < .18, .8)
    elif b == 'corna':
        t = s.a[:, 0]; s.use('corno'); s.amp = .2; s.fr = 60.; g = t + .05 * s.streak(50, 3); s.use('carbone', g < .16); s.C[g > .80] = np.stack([hx(c) for c in ('ffd27a', 'f0702c', 'a02c2c', '4a1428')]); s.line(np.where(g < .30, (g - .16) * .4, 1), .0020); q = (t * 19) % 1; s.line(np.where(t < .78, np.minimum(q, 1 - q) * .05 + .006 * (s.nq > .2), 1), .0034 * (1 - .5 * t)); s.light((np.abs(q - .30) < .16) & (t > .18) & (t < .78) & (s.N @ HL > .55), .7); s.em = np.maximum(s.em, (g > .90) * .5)
    elif b == 'fuoco': fuoco_p(s, np.clip((Z_ - .085) / .215, 0, 1))
    elif b == 'tabarro': u, e, v, B_ = stoffa(s, 'notturno', 4, 2, .62, 'oro', .018, lati_=True); eclissi(s, ~B_ & (e > .03), u * (.21 + .09 * v), -(v - .70) * 1.22, .100, 'ffb04a', .55, 12); [s.line(np.where(~B_ & (v > .06), np.abs(np.abs(u) * (.19 + .08 * v) - .132 - .05 * v) , 1), .0016) for _ in (0,)]
    elif b == 'tabarrod': stoffa(s, 'notturno', 4, 3, .62, 'oro', .016, lati_=True, sfr=.4)
    elif b == 'gorgiera': oro_p(s); an = np.arctan2(x, -y); r_ = np.hypot(x / 1.25, y); q = np.hypot(((an * 4.5) % 1 - .5) / 4.5 * .17, r_ - .150); s.ink[(q < .0085) & (s.N[:, 2] > .2)] = 1; s.light((np.abs(q - .0125) < .0022) & (s.N[:, 2] > .2), .9)
    elif b == 'cintura': cuoio_p(s); q = np.abs(np.abs(z - Z(1.050) - .05 * x) - .032) < .009; s.use('oro', q)
    elif b == 'fibbia': medaglia(s, a_(0, -.234, Z(1.048)), rot(-4), .058, .7)
    elif b == 'bracciale': ferro_p(s, 'ferro', 0); t, r, a = B.arm(cp(s, x=np.abs(x))); m = np.abs(np.abs(t - .60) - .26) < .046; s.use('oro', m); s.line(np.abs(np.abs(t - .60) - .26) * .3 - .0135, .0018)
    elif b == 'cavigliera': oro_p(s)
    elif b == 'spine': s.use('ferro'); s.light(np.abs(s.a[:, 1] + .2) < .2, .8)
    elif b == 'mantello': stoffa(s, 'sangue', 6, 6, .80, 'oro', .013, rov='vino', lati_=True, sfr=.45)
    else: return False


def flt(s, X, Z_):
    """Altezza relativa nella fiamma: base della goccia piu' vicina."""
    b = np.where(X > .034, .120, np.where(X < -.030, .142, .192)); h = np.where(X > .034, .042, np.where(X < -.030, .058, .078)); return np.clip((Z_ - b) / h, 0, 1)


RID = 1.5   # i custodi si dipingono come se fossero piu' piccoli: tratti e grana restano in proporzione alla figura
def ridotto(B, k):
    import copy
    b = copy.copy(B); b.J = {n: p / k for n, p in B.J.items()}; b.grande = B
    for n in ('HC', 'K', 'KZ', 'OZ', 'S', 'E', 'R', 'N', 'Q', 'G', 'A', 'T', 'S2', 'E2', 'R2', 'N2', 'HO'):
        if hasattr(B, n): setattr(b, n, getattr(B, n) / k)
    return b
def pittura(n):
    fn = globals().get(n) or getattr(importlib.import_module('custodi_paint' if n in GRANDI else 'armi_paint'), n); B = corpo(n); china.TESTA[:] = [B.HC, B.K]; k = RID if n in GRANDI else 1.; B = ridotto(B, k) if k != 1 else B
    def paint(s):
        s.k = k
        if k != 1: s.p = s.p / k; s.x, s.y, s.z = s.p.T; s.cv = s.cv * k; s.nq = noise(s.x * 22, s.y * 22, s.z * 22, 3); s.lw = 1 + .55 * noise(s.x * 34, s.y * 34, s.z * 34, 9)
        b = s.n[:-2] if s.n[-2:] in ('_l', '_r') else s.n; r = fn(s, b, -1 if s.n.endswith('_r') else 1, B)
        if r is False: print('?? senza pittura', n, s.n)
        return s.out(), np.stack([s.em * (1 - s.tw), s.em * s.tw], 1)
    return paint
GRANDI = ('boss_king', 'boss_jailer', 'boss_oracle'); LATO = dict(arrow=512, sword=1024, bow=1024, staff=1024)
if __name__ == '__main__': n = sys.argv[1]; N = 4096 if n in GRANDI else LATO.get(n, 2048); dipingi(n, 'mostri_paint', N, min(N, 1024), '--fast' in sys.argv, out=os.path.join(ART, '..', 'game', 'assets', 'weapons' if isinstance(corpo(n), Arma) else 'chars'))
