"""Pittura dei tre custodi. Le coordinate arrivano divise per RID: spessori e grana valgono come sui mostri, le quote assolute della scultura vanno divise per s.k."""
from mostri_paint import *; import mostri_paint as mp
SI = lambda s: np.ones(s.m, bool)


def disco(s, m, t, a, b, luce, fondo='08050f', em=1., sd=0):
    """Medaglione tornito dell'eclissi: t avanzamento sul profilo; fino ad a disco nero, tra a e b corona accesa."""
    s.over(m & (t < b), fondo); an = np.arcsin(np.clip(s.a[:, 1], -1, 1)); k = m & (t > a - .5 * (b - a) * (1 + np.sin(an + sd))) & (t < b); s.glow(k, luce, em)


def teschio_di(s, c, R_, sc, occhi=None, k='osso'):
    s.L = (((s.p * s.k - c) @ np.asarray(R_, float)) / sc).T; teschio_p(s, k=k); X, Y, Z_ = s.L; s.t -= .22 * ((Z_ < -.070) & (Y < 0)); u, v = np.abs(X) - .0325, Z_ - .0015
    if occhi: m = (np.hypot(u / .0232, v / .0192) < 1.02) & (Y < -.030); s.glow(m & (np.hypot(u, v) < .0085), occhi, 1.); s.C[m] = np.stack([hx(q) for q in (('bfe6ff', '2f6fc0', '163a78', '0a1230') if occhi[0] != 'f' else ('ffd08a', 'c8541e', '6a1f1c', '240a14'))]); s.ink[m] *= .55
    # denti separati a china
    an = np.arctan2(X / .035, -(Y + .046) / .040) / np.radians(24.5); s.line(np.where((Y < -.02) & (Z_ < -.046) & (Z_ > -.092) & (np.abs(an) < 4.4), np.abs((an + .5) % 1 - .5 - .0) * .010 + 9 * (np.abs((an + 1.0) % 1 - .5) > .5), 1), .0010, .0)


def ermellino_p(s, m, lung, prof, sd=0):
    """Code nere sull'ermellino: lung lungo il bordo, prof verso l'interno (metri ridotti)."""
    q = lung / .052; i = np.floor(q); f = (q - i - .5) * .052; r = np.floor(prof / .034); c = prof - r * .034 - .017; f = np.where(r % 2 > .5, ((q + .5) % 1 - .5) * .052, f); g = np.maximum(np.abs(f) - .0058 * np.clip((c + .013) / .020, 0, 1), np.abs(c) - .0125); s.ink = np.maximum(s.ink, (m & (g < 0)) * 1.)


# ================================================================ VHORGAST, RE OSSARIO
def boss_king(s, b, l, B):
    Z = B.Z; x, y, z = s.x, s.y, s.z; X, Y, Z_ = s.L; t = s.a[:, 0]; kk = s.a[:, 2]; k_ = s.k
    if b == 'teschio':
        teschio_p(s, k='osso_re'); U_, V = np.abs(X) - .0325, Z_ - .0020; m = (np.hypot(U_ / .0232, V / .0192) < 1.03) & (Y < -.03); s.C[m] = np.stack([hx(c) for c in ('c4ecff', '2f78cc', '163c80', '0a1230')]); s.ink[m] *= .45; s.t[m] += .12; d = (X > .0085) & (X < .0200) & (Z_ < -.0480) & (Y < -.05); s.use('oro', d); s.light(d & (Z_ > -.058) & (Z_ < -.053), .8)
        for q, n in ((X + .040 - .012 * np.sin(Z_ * 130) - .3 * (Z_ - .03), (Z_ > .022) & (Z_ < .070)), (Z_ + .034 - .5 * (X - .05) + .004 * np.sin(X * 300), (X > .040) & (Y < .0))): s.line(np.where(n, q, 1), .0022)
    elif b == 'mandibola': osso_p(s, 'osso_re', cr=.6); s.t -= .26
    elif b == 'occhi': occhio(s, 'f2fdff', '62c4ff')
    elif b in ('cera', 'mozziconi', 'barba', 'ceri'):
        cera_p(s, 'cera_re'); s.t -= .10
        if b == 'barba': s.t -= .25 * np.clip((-.13 - Z_) / .12, 0, 1); s.light((np.abs(((np.arctan2(X, -Y) * 9 + .4 * np.sin(Z_ * 60)) % 1) - .30) < .055) & (Z_ < -.10) & (s.N[:, 1] < -.2) & (s.nq > -.35), .8)
    elif b in ('fiamme', 'fiammelle', 'cuore'): lume(s, t=t)
    elif b == 'corona':
        oro_p(s); os = np.abs(kk - 1) < .3; s.use('osso_re', os & (t > .12)); s.line(np.where(os, (t - .12) * .10, 1), .0020); s.t -= .25 * (os & (t < .3)); f = s.a[:, 3] > 1.5
        if f.any(): u = t * 21; q = u % 1 - .5; h = s.a[:, 1] / k_; H_ = .042 * B.K; w = (h / H_ - .5); s.t[f] -= .10; s.line(np.where(f, (np.abs(w) - .30 + .0 * q) * H_, 1), .0014); s.line(np.where(f & (np.abs(w) < .30), np.maximum(np.abs(q * 1.0) * .05 + np.abs(w) * .055 - .0135, -.0135) , 1), .0014); s.over(f & (np.abs(q) * .05 + np.abs(w) * .055 < .0085), '3f9cf5'); s.em = np.maximum(s.em, (f & (np.abs(q) * .05 + np.abs(w) * .055 < .0085)) * .5)
    elif b == 'sole': oro_p(s); disco(s, kk < .5, t, .130, .172, 'bfeaff')
    elif b == 'busto':
        osso_p(s, 'osso_re'); s.t -= .02 + .20 * (y > .05); c = a_(0, -.035, Z(1.320) * 1.0); v = c - s.p; d = np.linalg.norm(v * (1, 1, .55), axis=1); lu = ((s.N * nz(v)).sum(1) > .15 + .25 * s.nq) & (d < .235); s.C[lu] = np.stack([hx(q) for q in ('e6fbff', '6cc0f4', '3a62b8', '1c2460')]); s.t[lu] += .35; s.em = np.maximum(s.em, lu * .12)
    elif b == 'coppa': oro_p(s); m = kk > 1.5; s.use('vino', m); s.t -= .4 * m
    elif b == 'ventaglio':
        u, e, v, bk = s.a.T; e = e / k_; R_ = bk > .5; s.use('regale'); s.use('vino', R_); s.amp = .26; s.fr = 60.; s.dir = a_(.2, 0, 1); s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); q = np.abs((u + 1) * 5 % 1 - .5) * 2; s.t = .22 - .62 * np.clip(1 - v, 0, 1) ** 1.3 + .30 * (s.N @ L0) - .20 * q - .35 * R_
        for f in (.30, .62): s.line(np.where(~R_ & (e > .02), (q - f) * .05 * (.3 + v), 1), .0018, .8)
        stelle(s, ~R_ & (e > .026) & (v > .25), 4, 21., 'cfeaff', .7); m = e < .014; s.use('oro', m); s.t[m] = .25 + .4 * (s.N @ L0)[m]; s.line(e - .014, .0022); s.line(np.where(~R_, np.abs(e - .022), 1), .0010, .8); s.line(e, .0024)
    elif b == 'stecche': osso_p(s, 'osso_re'); s.t += .05 - .4 * (t < .16); s.line(np.abs(np.sin(s.a[:, 1] * 2.2 + t * 5)) * .02, .0012, .5)
    elif b == 'borchie': oro_p(s); m = kk > 1.5; s.glow(m & (t > .56), '6fd0ff', .7); s.over(m & (t > .80), 'eafcff'); s.line(np.where(m, (t - .56) * .06, 1), .0018)
    elif b == 'pelliccia':
        r, X_, g, sotto = s.a.T; ba = g > 8; s.use('ermellino'); s.amp = .20; s.fr = 90.; s.dir = a_(.1, .2, -1); s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); s.th = (-.02, .48); s.t = np.where(ba, -.45, .34 * (s.N @ L0) + .24 - .55 * sotto - .30 * (r < .30)); n = noise(X_ * 4.2 + g * 31, r * 1.6, g * 17, 5); s.line(np.where(~ba & (n > .10) & (n < .20) & (r > .20), 0, 1), .001, .85); s.line(np.where(~ba, (1 - np.abs(X_)) * .030, 1), .0040); nera = ~ba & (rnd(np.floor(g * 997), 2) > .74) & (r > .54 + .05 * s.nq); s.C[nera] = PAL['pece']; s.t[nera] -= .05; s.line(np.where(~ba & (rnd(np.floor(g * 997), 2) > .74), (r - .54 - .05 * s.nq) * .12, 1), .0016)
    elif b in ('spallaccio', 'conca'): oro_p(s); n = noise(x * 13, y * 13, z * 13, 7); s.line(np.where(np.abs(n) < .03, 0, 1), .001, .55); s.t -= .12 * (b == 'conca')
    elif b == 'corna': osso_p(s, 'osso_re'); m = kk < .5; s.use('oro', m); s.eg = (50., 150., .7)
    elif b[:-1] in ('mucchio', 'pendente') or b in ('fibbia', 'ginocchio'):
        n = s.n; c, R_, sc, _ = crani_re(B.grande)[n]; teschio_di(s, c, R_, sc, 'eafaff' if n in ('mucchio0', 'mucchio1', 'mucchio3', 'fibbia') else None, ('osso_re', 'avorio', 'osso_re', 'corno', 'osso_re', 'avorio')[int(n[-1])] if n[-1].isdigit() else 'oro' if b == 'ginocchio' else 'avorio')
    elif b in ('braccio', 'mano', 'gamba'): osso_p(s, 'osso_re', cr=.9); s.t -= .02
    elif b == 'bracciale': oro_p(s); q = np.abs(s.p * (l, 1, 1) * 1.); u = ((s.p * (l, 1, 1)) - B.E) @ (B.R - B.E) / ((B.R - B.E) @ (B.R - B.E)); a = np.arctan2(y - B.E[1], ((s.p * (l, 1, 1)) - B.E) @ B.OUT); w = np.abs(u - .725) - .16; d = np.abs(np.abs((a / np.pi * 4) % 1 - .5) - (np.abs(u - .725) / .16 * .5)); s.line(np.where(w < 0, d * .08, 1), .0018); s.over((w < 0) & (np.hypot(((a / np.pi * 4 + .5) % 1 - .5) * .075, (u - .725) * .37) < .0125), '5ab8f8'); s.em = np.maximum(s.em, ((w < 0) & (np.hypot(((a / np.pi * 4 + .5) % 1 - .5) * .075, (u - .725) * .37) < .0125)) * .6)
    elif b == 'schiniere': oro_p(s); u = (z - B.A[2]) / (B.G[2] - B.A[2]); a = np.arctan2(np.abs(x) - B.A[0], -(y - B.A[1])); s.line(np.where((u > .1) & (u < .95), np.abs(a) * .06, 1), .0018); s.line(np.where((u > .1) & (u < .82), np.abs(((u * 5 + np.abs(a) * .35) % 1) - .5) * .11, 1), .0014, .8); pi = u < .06; q = (y - B.A[1] + .25 * np.abs(np.abs(x) - B.A[0])) / .030; s.t += pi * (.22 * (q - np.floor(q)) - .10); s.line(np.where(pi & (y < B.A[1] + .02), np.abs(q - np.round(q)) * .030, 1), .0032); s.line(np.where(np.abs(u - .06) < .12, (u - .06) * .30, 1), .0030); s.use('osso_re', pi & (y < B.T[1] - .052)); s.line(np.where(pi, y - B.T[1] + .052, 1), .0028)
    elif b in ('alette', 'raggi', 'catenelle'): oro_p(s)
    elif b == 'gemme': oro_p(s); s.glow(t > .60, '55b4ff', .8); s.over(t > .86, 'eafcff'); s.line((t - .60) * .10, .0020)
    elif b == 'cintura': oro_p(s); r = z - Z(.985) - .06 * np.abs(x); m = np.abs(r) < .037; s.use('vino', m); s.t -= .05 * m; s.line(np.abs(r) - .037, .0022)
    elif b == 'veste': stoffa(s, 'vino', 12, 2, 1.55, 'oro', .013, rov='notte', lati_=True, sfr=.30)
    elif b == 'sottoveste': stoffa(s, 'notte', 9, 6, 1.4, None, sfr=.3)
    elif b == 'tabarro':
        u, e, v, B_ = stoffa(s, 'regale', 4, 2, .30, 'oro', .014, rov='notte', lati_=True, pw=.8); fr = ~B_ & (e > .020); s.line(np.where(~B_, np.abs(e - .021), 1), .0012, .9); W_ = u * (.118 + .030 * v); q = (v - .33) * 1.10 / 1.0 * .70; k = eclissi(s, fr, W_, -q, .064, 'ffd98a', .30, 12, sd=2)
        h = (v - .33) * .77; f = fr & (np.abs(W_) < .0040 * np.clip(1 - (h - .115) / .29, .15, 1)) & (h > .115) & (h < .40); s.over(f, 'ffd98a'); s.em = np.maximum(s.em, f * .2)
        for j, hh in enumerate((.165, .225, .285)): w = .030 - .007 * j; d = np.abs(W_) + np.abs(h - hh) * 1.3; m = fr & (d < w) & (d > w * .52); s.over(m, 'ffd98a'); s.em = np.maximum(s.em, m * .2); s.line(np.where(fr, d - w, 1), .0014)
    elif b == 'scarselle': u, e, i, bk = s.a.T; e = e / k_; oro_p(s); s.line(e - .016, .0020); s.t -= .7 * bk + .10 * (e > .016); a = np.arctan2(x, -y); q = np.hypot(((a * 6) % 1 - .5) / 6 * .19, e - .036); s.light(q < .0062, .9); s.line(q - .0074, .0014)
    elif b == 'mantello':
        u, e, v, B_ = stoffa(s, 'sangue', 9, 4, 1.05, None, rov='vino', lati_=True, sfr=.22); L = 1.60; W_ = u * (.36 + .10 * v); ed = np.minimum(e, (1 - np.abs(u)) * (.36 + .10 * v)); er = (ed < .052 + .004 * np.sin(np.where(e < (1 - np.abs(u)) * .4, W_, v * L) * 60)); m = er & ~B_; s.use('ermellino', m); s.ink[m] *= .25; s.lit[m] = 0; s.t[m] = .10 + .45 * (s.N @ L0)[m]; ermellino_p(s, m, np.where(e < (1 - np.abs(u)) * (.36 + .10 * v), W_ + 5, v * L + 5), ed + .004); s.line(np.where(~B_, ed - .053, 1), .0028); s.line(ed, .0028); fr = ~B_ & (ed > .064)
        h = (v - .47) * L; k = eclissi(s, fr, W_, -h, .150, 'ffcf7a', .25, 14, sd=5); q0, q1 = W_ / .115, (v * L) / .115; i1 = np.floor(q1); q0 = q0 + .5 * (i1 % 2); X_, Y_ = (q0 % 1 - .5) * .115, (q1 - i1 - .5) * .115; far = np.hypot(W_, h) > .245; f = fr & far & (np.hypot(X_, Y_) < .0165) & (np.hypot(X_ - .0075, Y_ + .003) > .0145); s.over(f, 'ffcf7a'); s.em = np.maximum(s.em, f * .12)
    else: return False


# ================================================================ MAELKOR, CARCERIERE
def tacche(s, m, X, Y, h=.030, p=.0125, n=3, sd=0, w=.0030):
    """Giorni contati: gruppi di quattro tacche e una di traverso."""
    G_ = 5.2 * p; q = X / G_; i = np.floor(q); f = (q - i) * G_ - .5 * p; ok = m & (i >= 0) & (i < n); j = np.round(f / p); d = np.abs(f - j * p - .0016 * np.sin(Y * 90 + j * 2 + i)); s.line(np.where(ok & (j >= 0) & (j < 4) & (np.abs(Y) < h * (.42 + .10 * rnd(j, 1, sd + 3))), d, 1), w); s.line(np.where(ok & (f > -p * .6) & (f < 3.7 * p), np.abs(Y - (f - 1.5 * p) * .55) * .88, 1), w)
def cicatrice(s, m, X, Y, L, sd=0):
    """Taglio ricucito con punti grossi: X lungo la ferita."""
    c = Y - .004 * np.sin(X * 55 + sd); ok = m & (X > 0) & (X < L); s.line(np.where(ok, c, 1), .0034); g = X / .017; s.line(np.where(ok & (np.abs(c) < .0125), np.abs(g % 1 - .5) * .017, 1), .0024); s.t -= .30 * (ok & (np.abs(c) < .009)); s.over(ok & (np.abs(c) < .0090) & (np.abs(c) > .0030), 'd4606a', .55)
def ottone_p(s): oro_p(s, 'ottone')


def boss_jailer(s, b, l, B):
    Z = B.Z; x, y, z = s.x, s.y, s.z; X, Y, Z_ = s.L; ax, ay = np.abs(X), np.abs(Y); t = s.a[:, 0]; kk = s.a[:, 2]; k_ = s.k; K = B.K; F4 = ('ffd08a', 'ea6a22', '8a2620', '2e0c18')
    if b == 'torre':
        c = cella(cp_(s)); s.use('pietra'); s.amp = .26; s.fr = 48.; s.th = (.02, .60); s.dp = .44; s.cr = (45., 110.); s.eg = (30., 95., .75); s.dir = a_(.6, .2, -.6); mz = (Z_ > -.112) & (Z_ < .074); por = np.where(Y < 0, c['porta'], 1.); mu = mz & (por > .017); s.t = s.t + np.where(mu, .34 * (rnd(c['idx'], 2) - .5), 0); s.line(np.where(mu, c['giunto'] * K, 1), .0044); q = (rnd(c['idx'], 5) > .80) & mu; s.C[q] = np.stack([hx(h) for h in ('c4b8d8', '6e6890', '3c3662', '1a1636')])
        n = noise(X * 60, Y * 60, Z_ * 60, 7); s.line(np.where(n > .55, 0, 1), .001, .7); crepe(s, .8, 13., .0020, .16, 2); ar = np.arctan2(X, Z_ - .010); vj = np.where(Z_ > .010, np.abs((ar / np.pi * 9 + .5) % 1 - .5) * np.pi / 9 * .062, np.abs(((Z_ + .112) / .031 + .5) % 1 - .5) * .031); fr = (Y < 0) & (por > .0) & (por < .0170); s.t += .14 * fr; s.line(np.where(fr, vj * K, 1), .0036); s.line(np.where((Y < 0), (por - .0175) * K, 1), .0036)
        s.line(np.where(~mz, 1, np.minimum(np.abs(Z_ + .112), np.abs(Z_ - .074)) * K), .0030); fu = np.clip((Z_ - .060) / .07, 0, 1) + .35 * s.streak(30, 4, a_(0, 0, 1)) + .15 * n; s.t -= .30 * (fu > .55); inn = (np.maximum(ax, ay) < .083) & (Z_ > .070) & (Y > -.083) & (ax < .0865); s.C[inn] = np.stack([hx(h) for h in F4]); s.t[inn] += .30; s.em = np.maximum(s.em, inn * .25)
        co = (Y < 0) & (por < .010) & (por > -.02) & (Z_ < -.06); s.t -= .2 * co; ru = (Y < 0) & (np.abs(ax - .049) < .010 + .006 * s.nq) & (Z_ < -.118); s.use('ruggine', ru)
        for sg in (1, -1): d = np.hypot(Y - .010, (Z_ + .030) * .45); s.use('ruggine', (X * sg > .070) & (np.abs(Y - .010) < .010 + .006 * s.nq) & (Z_ < -.030) & (Z_ > -.100 + .02 * s.nq))
    elif b == 'porta':
        c = cella(cp_(s)); ferro_p(s, 'ferro', .26); st = ((np.abs(Z_ + .034) < .0080) | (np.abs(Z_ + .100) < .0080)); s.t -= .16 * ~st; s.t += .12 * st; s.line(np.where(c['finestra'] > .004, np.minimum(np.abs(Z_ + .034), np.abs(Z_ + .100)) * K - .0080 * K, 1), .0026); s.line(np.where(c['finestra'] > .009, np.abs(((X + .0105) / .021) % 1 - .5) * .021 * K, 1) + 9 * st, .0020, .8); L = [(xx, zz) for zz in (-.034, -.100) for xx in (.042, .030)] + [(.0475, zz) for zz in (-.066, -.012, .012)]
        for xx, zz in L: d = np.hypot(ax - xx, Z_ - zz); s.line((d - .0052) * K, .0022); s.light((d < .0042) & (s.N @ HL > .55), .9)
        g = c['toppa']; lu = (g < .0065 + .002 * s.nq) & (Y < -.060); s.C[lu] = np.stack([hx(h) for h in F4]); s.t[lu] += .3; s.em = np.maximum(s.em, lu * .3); s.over((g < .0012) | (Y > -.0705) & (g < .004), 'ff9a2c'); s.em = np.maximum(s.em, ((g < .0012)) * .8); w = c['finestra']; lu = (w < .003) & (s.N[:, 1] > -.55); s.C[lu] = np.stack([hx(h) for h in F4]); s.em = np.maximum(s.em, lu * .22); s.line(np.where(Y < -.06, (np.hypot(ax, (Z_ + .069) * .82) - .0275) * K, 1), .0026)
    elif b == 'buio': nero(s, '1c070c'); n = noise(X * 40, Y * 40, Z_ * 40, 4) + np.clip((-.0 - Z_) / .06, 0, 1); s.over(n > .55, '5e1616'); s.over(n > .85, '9c2c16'); s.em[:] = np.where(n > .55, .5, 0)
    elif b == 'occhi': s.over(SI(s), 'ff8a1e'); s.over((np.abs(s.a[:, 0] - .5) < .30) & (s.N[:, 1] < -.55), 'fff4c0'); s.em[:] = 1; s.ink[:] = 0; s.ao[:] = 1; s.cv[:] = 0
    elif b in ('serratura', 'toppa'): s.over(SI(s), 'ffb030'); s.over(s.nq > .2, 'fff0b0'); s.em[:] = 1; s.tw[:] = 1; s.ink[:] = 0; s.ao[:] = 1
    elif b == 'grata': ferro_p(s, 'ferro', .2); s.t -= .25; m = s.N[:, 2] < .25; s.over(m, 'ff8a2c', .85); s.em = np.maximum(s.em, m * .5)
    elif b == 'braci': lume(s, 'ffe884', 'ff8a22', 'd4301a', .5 + .5 * noise(x * 26, y * 26, z * 26, 4)); n = np.abs(noise(x * 34, y * 34, z * 34, 6)); s.over(n < .10, '3a0f16'); s.em[n < .10] = .1
    elif b in ('fuoco', 'lumi'): fuoco_p(s, t)
    elif b == 'campanelle': ferro_p(s, 'ferro', .30)
    elif b == 'corpo':
        s.use('cenere'); s.amp = .30; s.fr = 42.; s.th = (.0, .60); s.dp = .46; s.dir = a_(.3, .1, -1); s.cr = (30., 85.); s.eg = (22., 70., .45); q = s.p; fr = y < 0; e = (np.abs(x) > B.S[0] * 1.02); zc = Z(1.105); Xb, Zb = x, z - zc; r = np.hypot(Xb, Zb); br = fr & (np.abs(x) < .24) & (z < Z(1.30)); s.use('brace', br & (r < .150 + .030 * s.nq)); s.t -= .28 * (br & (r < .165 + .03 * s.nq)); n = np.abs(noise(x * 16, y * 16, z * 16, 9)); s.line(np.where(br & (r < .19) & (r > .10), n / 16, 1), .0026); eclissi(s, br, Xb, Zb, .082, 'ff9a30', .95, 10, disco='14060a', sd=1); s.over(br & (np.abs(r - .0695) < .0040), 'fff0b0')
        # pieghe, peli, ferite ricucite, giorni contati
        for zz, w in ((Z(1.215), .0060), (Z(1.020), .0050)): d = z - zz - .10 * x * x / .05 * .35; s.line(np.where(fr & (np.abs(x) < .20) & (np.abs(d) < .03), d, 1), w * np.clip(1.15 - (x / .20) ** 2, 0, 1)); s.t -= .30 * np.exp(-np.maximum(-d, 0) / .03) * (d < 0) * (d > -.09) * fr * (np.abs(x) < .24)
        h = noise(x * 60, z * 26, y * 0, 11); s.line(np.where(fr & (np.abs(x) < .055) & (z > Z(1.22)) & (z < Z(1.40)) & (h > .42) & (h < .52), 0, 1), .001, .8)
        cicatrice(s, fr, (x - .085) * .86 + (z - Z(1.43)) * -.50, (z - Z(1.43)) * .86 + (x - .085) * .50, .150, 1); cicatrice(s, fr & (x < 0), (-x - .110) * .92 + (z - Z(1.155)) * .38, (z - Z(1.155)) * .92 - (-x - .110) * .38, .120, 3); p_ = np.stack([np.abs(x), y, z], 1); d = nz(B.E - B.S); u = (p_ - B.S) @ d; o_ = (p_ - B.S) @ B.OUT; tacche(s, (np.abs(x) > B.S[0]) & (o_ > .0) & (x > 0), u - .170, y - B.S[1] + .005, .052, .0150, 2, 1, .0036); d2 = nz(B.R - B.E); u2 = (p_ - B.E) @ d2; o2 = (p_ - B.E) @ B.OUT; cicatrice(s, (x < 0) & (o2 > 0) & (np.abs(x) > B.E[0] - .02), u2 - .030, y - B.E[1] - .010, .130, 5)
        tacche(s, (y > .05) & (np.abs(x) < .24), x + .185, z - Z(1.050), .060, .0160, 4, 2, .0040); tacche(s, (y > .05) & (np.abs(x) < .20), x + .120, z - Z(1.425), .056, .0150, 3, 5, .0038); s.t -= .18 * np.clip((Z(1.06) - z) / .1, 0, 1) * (np.abs(x) < .35); s.over((np.abs(x) > .10) & (np.abs(x) < .15) & fr & (np.hypot(np.abs(x) - .118, z - Z(1.325)) < .0135), '8a4a5e', .9); s.line(np.where(fr, np.hypot(np.abs(x) - .118, z - Z(1.325)) - .0140, 1), .0018)
    elif b == 'collare': ferro_p(s, 'ferro', .24); s.t += .06
    elif b in ('catene', 'anellone', 'catenaccio'): ferro_p(s, 'ferro', .30); s.t += .10; s.eg = (1e6, 2e6, 0); s.cr = (1e6, 2e6); s.light((s.N @ HL > .80) & (s.nq > -.2), .75)
    elif b == 'lucchetto': ottone_p(s); c = a_(0, 0, 0); s.line(np.where(np.abs(x) < .001, 1, 1), .001); m = (z > Z(1.285) + .032); s.use('ferro', m)
    elif b in ('spallaccio', 'ceppi'): ferro_p(s, 'ferro', .24); s.t += .04
    elif b == 'spuntoni': ferro_p(s, 'ferro', .36); s.t += .12 * (kk > .5); s.light((kk > .5) & (t > .70), .6); s.use('ruggine', (kk > .5) & (t < .22 + .06 * s.nq))
    elif b == 'gabbia': ottone_p(s); s.t += .04 * (kk > .5)
    elif b == 'fondo': ferro_p(s, 'ferro', .3); m = s.N[:, 2] > .5; lume_ = noise(x * 30, y * 30, z * 30, 3) > .0; s.over(m & lume_, 'ff8a2c', .8); s.em = np.maximum(s.em, (m & lume_) * .5)
    elif b == 'recluso': c, R_, sc = recluso(B.grande); teschio_di(s, c, R_, sc, 'ffd070')
    elif b == 'mano':
        s.use('cuoio'); s.amp = .24; s.fr = 55.; s.cr = (45., 110.); s.eg = (45., 125., .7); s.t -= .04; q = s.p * (l, 1, 1) - B.R; u = q @ nz(B.N - B.R); s.line(np.where(np.abs(u - .020) < .02, u - .020, 1), .0030); s.line(np.where(np.abs(u - .012) < .02, u - .012, 1), .0016, .8)
    elif b == 'cintura': cuoio_p(s); q = z - Z(.975) + .10 * y - .02 * x; m = np.abs(q) > .034; s.use('ferro', m); s.line(np.abs(q) - .034, .0024); s.t += .08 * m
    elif b == 'piastre': ferro_p(s, 'ferro', .3); m = kk > .5; s.use('ottone', m); s.light((~m) & (np.hypot(np.abs(s.a[:, 0]) - .55, np.abs(s.a[:, 1]) - .55) < .16), .9); s.line(np.where(~m, (np.hypot(np.abs(s.a[:, 0]) - .55, np.abs(s.a[:, 1]) - .55) - .20) * .03, 1), .0014)
    elif b in ('grembiule', 'grembiuled'):
        d = b == 'grembiule'; u, e, v, B_ = stoffa(s, 'cuoio', 4 if d else 5, 2 if d else 5, .52, 'pece', .012, lati_=True, sfr=.25, pw=.9); W_ = u * (.20 + .04 * v); ed = np.minimum(e, (1 - np.abs(u)) * .26); g = np.where(e < (1 - np.abs(u)) * .26, W_, v * .62) / .019; s.over(~B_ & (np.abs(ed - .021) < .0022) & (np.abs(g % 1 - .5) < .30), 'f0c890'); n = noise(x * 9, z * 9, y * 0, 13) + .4 * noise(x * 30, z * 30, y * 0, 14); m = ~B_ & (n > .34 - .25 * v); s.t -= .30 * m; s.line(np.where(~B_, (n - .34 + .25 * v) / 12, 1), .0016, .8)
        if d: Xt, Yt = W_ - .030, (v - .40) * .62; t_ = np.maximum(np.abs(Xt - .05) - .062, np.abs(Yt) - .062); s.use('mattone', ~B_ & (t_ < 0)); s.line(np.where(~B_, t_, 1), .0030); s.over(~B_ & (np.abs(t_ + .009) < .0018) & (np.abs(((Xt + Yt) / .016) % 1 - .5) < .30), 'ffd9a0'); tacche(s, ~B_ & (np.abs(Yt - .20) < .05), W_ + .150, Yt - .20, .050, .0140, 3, 7, .0032)
    elif b == 'chiavi': ottone_p(s); m = kk < .5; s.use('ferro', m); s.t += .06
    elif b == 'calzoni':
        an = np.arctan2(np.abs(x) - .19 / k_, -y); q = z * 7.0 + .10 * np.sin(an * 2 + 1) + .10 * noise(x * 7, y * 7, z * 7, 3); i = np.floor(q); f = q - i; s.use('carta'); s.use('riga', i % 2 > .5); s.amp = .28; s.fr = 50.; s.cr = (28., 80.); s.eg = (26., 80., .35); s.dir = a_(1, 0, .2); s.th = (.02, .62); s.t -= .10; s.line(np.minimum(f, 1 - f) / 7.0, .0030)
    elif b == 'stivale':
        s.use('cuoio'); s.C[:] = np.stack([hx(h) for h in ('9a7a86', '4a3040', '281a30', '110a1a')]); s.amp = .22; s.fr = 55.; s.cr = (40., 100.); s.eg = (35., 100., .7); p = y - B.T[1] + .080 / k_; m = (p < 0) & (z > .030) & (z < .20); s.use('ferro', m); s.t += .10 * m; s.line(np.where((z > .03) & (z < .20), p, 1), .0036); s.light(m & (s.N @ HL > .90), .8); so = z < .030; s.use('pece', so); s.line(z - .030, .0034)
        for zz in (.205 / k_, .305 / k_): q = z - zz + .10 * y; s.use('ruggine', np.abs(q) < .0125); s.line(np.abs(q) - .0130, .0022); d = np.hypot(np.abs(x) - B.A[0] - .012, q * 1.2) ; m = (y < -.02) & (d < .024); s.use('ottone', m & (d > .011)); s.line(np.where(y < -.02, np.abs(d - .0175) - .0070, 1), .0018)
    else: return False


# ================================================================ NYXARA, VOCE DELL'ECLISSI
def ciocca_p(s):
    """Capelli d'argento che verso le punte prendono il colore della notte: poche setole larghe, chine nette."""
    t, x, kk, sotto = s.a.T; g = noise(x * 2.4 + kk * 9.7, t * 1.3, kk * 3.1, 31); h = noise(x * 5.2 + kk * 5.1, t * 1.7, kk * 7.7, 32); q = t + .13 * h + .05 * g; s.use('argentea'); s.use('lilla', q > .60); s.use('viola', q > .80)
    s.t = .10 + .52 * (s.N @ L0) + .20 * g - .55 * sotto; s.amp = .10; s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); s.line(np.where(np.abs(h) < .045, 0, 1), .001, .85); s.light((np.abs(t - .20 - .05 * g) < .055 + .04 * h) & (h > -.2) & (sotto < .5) & (s.N @ HL > .3), .9); s.light((np.abs(g - .42) < .05) & (t > .10) & (t < .58) & (sotto < .5), .55); stelle(s, (q > .66) & (sotto < .5), 11, 26., 'ffffff', .7)
def notte_p(s, k='notturno'): s.use(k); s.amp = .22; s.fr = 60.; s.th = (.02, .64); s.cr = (60., 140.); s.eg = (50., 150., .8)
def fasi(s, m, X_, Y_, R, n, r, col='ffe2a8', em=.55):
    """Le fasi lunari in cerchio: da piena a nuova e ritorno."""
    a = np.arctan2(X_, Y_); i = np.round(a / (2 * np.pi / n)); c = i * 2 * np.pi / n; dx, dy = X_ - R * np.sin(c), Y_ - R * np.cos(c); u = dx * np.cos(c) - dy * np.sin(c); v = dx * np.sin(c) + dy * np.cos(c); d = np.hypot(u, v); f = np.abs(i % n - n / 2) / (n / 2); sg = np.where((i % n) < n / 2, 1, -1); T = np.where(sg * u > (1 - 2 * f) * np.sqrt(np.maximum(r * r - v * v, 0)), 1, 0); k = m & (d < r) & (T > 0); s.over(m & (d < r) & (T < 1), '2c1a5c', .9); s.over(k, col); s.em = np.maximum(s.em, k * em); s.over(m & (np.abs(d - r) < .0014), col); return k


def boss_oracle(s, b, l, B):
    Z = B.Z; x, y, z = s.x, s.y, s.z; X, Y, Z_ = s.L; ax = np.abs(X); t = s.a[:, 0]; kk = s.a[:, 2]; k_ = s.k; K = B.K
    if b == 'volto':
        s.use('perla'); s.amp = .10; s.fr = 45.; s.th = (-.04, .44); s.dp = .54; s.cr = (120., 240.); s.eg = (100., 230., .35); s.t += .10; zl = -.0602; m = np.hypot(X / .0160, (Z_ - zl) / (.0092 * (1 - .35 * np.cos(np.clip(X / .0160, -1, 1) * np.pi)))) < 1; s.C[m & (Y < -.03)] = np.stack([hx(c) for c in ('d888d0', '6a2470', '3c1250', '1a0828')]); s.light(m & (np.hypot(X + .004, (Z_ - zl + .0045) * 1.6) < .0035) & (Y < -.03), .9); s.line(np.where((ax < .0215) & (Y < -.03), Z_ - zl - .0012 * np.cos(X * 260), 1), .0018); s.line(np.where((ax < .0110) & (ax > .0020) & (Y < -.05), Z_ + .0290 + .16 * ax, 1), .0018, .9)
        # porcellana incrinata e ricucita d'oro
        for q, n in ((X - .036 - .010 * np.sin(Z_ * 105) + .10 * (Z_ + .03), (Z_ < -.006) & (Z_ > -.092)), (Z_ + .046 + .55 * (X - .036) + .004 * np.sin(X * 260), (X > .034) & (X < .072)), (X + .040 + .008 * np.sin(Z_ * 120) - .12 * (Z_ + .02), (Z_ < -.006) & (Z_ > -.062)), (Z_ + .040 - .45 * (X + .040), (X < -.040) & (X > -.066)), (X + .016 - .010 * np.sin(Z_ * 130), (Z_ > .040) & (Z_ < .105))): n = n & (Y < .0); s.line(np.where(n, q, 1), .0052); k = n & (np.abs(q) < .0018); s.over(k, 'ffd070'); s.em = np.maximum(s.em, k * .5); s.ink[k] = 0
        s.t -= .25 * np.exp(-np.abs(Z_ + .024) / .008) * (Z_ < -.02) * (Y < -.02); s.over((np.hypot(ax - .047, (Z_ + .036) * 1.3) < .0125) & (s.nq + s.streak(150, 3, a_(1, 0, 1)) > .15) & (Y < -.02), 'c49ae0', .45)
    elif b == 'collo': s.use('perla'); s.t -= .06; s.amp = .14; s.th = (.0, .5)
    elif b in ('collarini', 'monili', 'monili2', 'collana', 'luna', 'unghie', 'unghie2', 'orbita'):
        oro_p(s)
        if b == 'collana': m = kk > 1.5; disco(s, m, t, .30, .40, 'd9a8ff'); s.line(np.where(kk < .5, np.abs(np.abs(s.a[:, 1]) - .62) * .02, 1), .0014, .8)
        if b == 'luna': m = kk > 1.5; s.over(m & (t < .55), '08050f'); s.glow(m & (t > .30) & (t < .50), 'd9a8ff', .9); s.line(np.where(~m, np.abs(np.abs(s.a[:, 1]) - .70) * .02, 1), .0014, .8)
        if b == 'orbita': m = kk > .5; s.glow(m, 'c070ff', .9)
        if b.startswith('unghie'): s.light(np.abs(s.a[:, 1] + .2) < .2, .8)
    elif b == 'benda': notte_p(s, 'guanto'); q = Z_ - .0100 - .16 * (Y + .02); s.dir = a_(1, 0, .1); s.line(np.where(np.abs(np.sin(q * 260 + 60 * X * .33 + 2)) < .16, 0, 1), .001, .8); s.use('oro', np.abs(np.abs(q) - .0245) < .0024); s.line((np.abs(np.abs(q) - .0245) - .0026) * K, .0014)
    elif b == 'lembi': notte_p(s, 'guanto'); e = np.minimum(s.a[:, 1] / k_, (1 - np.abs(t)) * .017); s.use('oro', e < .0036); s.line(e - .0040, .0014); s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); s.line(np.where(np.abs(t) < .8, np.sin(t * 4 + kk * 9) * .010, 1), .0014, .8)
    elif b == 'occhio':
        oro_p(s); m = kk < .5; q = (s.p * k_ - B.grande.W(0, -.1150, .0100)) / B.grande.K; r = np.hypot(q[:, 0], q[:, 2]); d = m & (r < .0212) & (s.N[:, 1] < -.2); s.over(d, '08041a'); s.glow(d & (np.abs(r - .0180) < .0022 + .0012 * np.sin(np.arctan2(q[:, 2], q[:, 0]) - .7)), 'c888ff', 1.); s.glow(d & (np.abs(q[:, 0]) < .0046 * np.sqrt(np.clip(1 - (q[:, 2] / .0135) ** 2, 0, 1))), 'f4e6ff', 1.)
    elif b == 'calotta':
        s.use('argentea'); s.amp = .14; s.cr = (60., 150.); s.eg = (50., 150., .35); a = np.arctan2(Y - .02, ax + .02); n = noise(a * 9, Z_ * 6 + a * 2, X * 0, 8); s.line(np.where(np.abs(n) < .05, 0, 1), .001, .8); s.light((np.abs(np.hypot(ax, Y - .02) - .060 - .006 * n) < .009) & (Z_ > .04) & (n > -.3), .8); s.line(np.where(Z_ > .05, X * K, 1), .0040); s.t -= .4 * np.exp(-ax / .010) * (Z_ > .05)
    elif b.startswith('cio') or b.startswith('chioma'): ciocca_p(s)
    elif b == 'disco':
        q = (s.p * k_ - B.grande.HO) @ np.asarray(rot(-10), float); r = np.hypot(q[:, 0], q[:, 2]); nero(s, '08041c'); A_ = SI(s); g = noise(q[:, 0] * 5, q[:, 2] * 5, q[:, 1] * 0, 3) + .5 * noise(q[:, 0] * 13, q[:, 2] * 13, q[:, 1] * 0, 4); s.over(g > .22, '160a3c'); s.over(g > .52, '2a1266'); stelle(s, (np.abs(r - .355) > .040), 6, 15., 'efe0ff', 1.); fasi(s, A_, q[:, 0], q[:, 2], .355, 16, .026)
        for R_, w in ((.302, .0030), (.408, .0034)): m = np.abs(r - R_) < w; s.over(m, 'e8b860'); s.em = np.maximum(s.em, m * .3)
        a = np.arctan2(q[:, 2], q[:, 0]); m = r > .446 - .024 * (1 + .9 * np.sin(a - .7)); s.over(m, '8a34ff'); s.over(r > .446 - .010 * (1 + .9 * np.sin(a - .7)), 'e6c8ff'); s.em = np.maximum(s.em, m * .9)
    elif b == 'raggi': oro_p(s); m = kk > 1.5; s.C[m] = PAL['argento']; s.line(np.where(np.abs(kk - 1) < .3, np.abs(s.a[:, 1]) * .016, 1), .0014, .8)
    elif b == 'corona': s.over(SI(s), 'b860ff'); s.over(np.abs(s.a[:, 1]) < .5, 'f6e8ff'); s.em[:] = 1; s.ink[:] = 0; s.ao[:] = 1; s.cv[:] = 0
    elif b == 'corpetto':
        notte_p(s); fr = y < .02; stelle(s, z < Z(1.36), 3, 27., 'e0ccff', .7); s.line(np.where(fr & (z < Z(1.30)), np.abs(x), 1), .0020); u = (Z(1.31) - z) / .0215; i = np.floor(u); f = u - i
        w = .034 - .020 * np.clip((Z(1.31) - z) / .13, 0, 1); d = np.abs(np.abs(x) - np.abs(f - .5) * 2 * w) * .55; m = (y < 0) & (u > 0) & (z > Z(1.125)) & (np.abs(x) < w); s.over(m & (d < .0016), 'f0c060'); s.line(np.where(m, d - .0024, 1), .0010)
        for sg in (1, -1): c = np.abs(x) - .072 - .020 * np.cos((z - Z(1.20)) * 22); k = (z < Z(1.34)) & (z > Z(1.12)); s.over(k & (np.abs(c) < .0024), 'f0c060'); s.line(np.where(k, np.abs(c) - .0030, 1), .0012)
        q = z - Z(1.515) + .10 * np.abs(x); s.use('oro', q > 0); s.line(q, .0020)
    elif b == 'cintura': oro_p(s); q = z - Z(1.095) + .10 * np.clip(-y * k_, 0, 1) / k_ * (1 - 5 * np.abs(x) * k_); m = np.abs(q) < .012; s.use('viola', m); s.line(np.abs(q) - .012, .0018)
    elif b == 'sole': oro_p(s); disco(s, kk < .5, t, .135, .168, 'd9a8ff'); s.line(np.where(kk > .5, np.abs(s.a[:, 1]) * .014, 1), .0012, .8)
    elif b == 'colletto':
        u, e, v, bk = s.a.T; e = e / k_; R_ = bk > .5; s.use('notturno'); s.use('viola', R_); s.amp = .26; s.fr = 55.; s.dir = a_(0, .2, 1); s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); s.t = .10 + .35 * (s.N @ L0) + .30 * v - .25 * (v < .25); q = np.abs((u * 6 + .5) % 1 - .5); s.line(np.where(v < .92, q * .030 * (.4 + v), 1), .0020, .85); g = v + .16 * s.streak(40, 5, a_(0, 0, 1)); m = R_ & (g > .70); s.over(m, 'c88aff', .6); s.em = np.maximum(s.em, m * .28); stelle(s, ~R_ & (e > .02), 5, 24., 'e8d8ff', .7); m = (e < .011) | (np.abs(u) > .965); s.use('oro', m); s.t[m] = .3; s.line(e - .0115, .0020); s.line(e, .0024)
    elif b == 'sottana':
        u, e, v, B_ = stoffa(s, 'viola', 13, 3, 2.2, 'oro', .008, rov='notturno', sfr=.0); g = np.clip((v - .52) / .5, 0, 1) + .16 * s.streak(34, 7, a_(0, 0, 1)); m = ~B_ & (g > .46) & (e > .009); s.over(m, 'b06cff', .55); s.em = np.maximum(s.em, m * .22); s.over(~B_ & (g > .80) & (e > .009), 'f0c8ff', .55); s.t -= .30 * (v < .35)
    elif b in ('petali', 'falde'):
        u, e, w, bk = s.a.T; e = e / k_; v = w % 1; i = np.floor(w); R_ = bk > .5; s.use('notturno'); s.amp = .24; s.fr = 48.; s.dir = a_(.1, .1, -1); s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); s.th = (.02, .62); g = v + .13 * s.streak(30, 4, a_(0, 0, 1)) + .05 * s.nq; P2 = (np.stack([hx(c) for c in ('a684f0', '5030a0', '2a1866', '120a38')]), np.stack([hx(c) for c in ('e0b4ff', '9048e0', '4c2494', '20104c')])); s.C[(g > .52) & ~R_] = P2[0]; s.C[(g > .80) & ~R_] = P2[1]
        for q in (.52, .80): s.line(np.where(~R_ & (np.abs(g - q) < .012), 0, 1), .001, .0)
        s.use('viola', R_); s.t = .16 + .50 * (s.N @ L0) - .22 * np.abs(u) ** 2 - .30 * (v < .12); s.t[R_] += .10; s.em = np.maximum(s.em, R_ * .16); s.line(np.where(~R_, u * .10 * (1 - .4 * v), 1), .0030 * np.clip(1.1 - v, 0, 1)); s.light(~R_ & (np.abs(u - .16 - .05 * np.sin(v * 9)) < .026) & (v > .08) & (v < .70) & (s.nq > -.3), .5); stelle(s, ~R_ & (e > .030), int(3 + 0), 15., 'ffffff', .85)
        if b == 'petali': m = ~R_ & (e > .02); X_, Y_ = u * .125, (v - .70) * .95; k = m & (np.hypot(X_, Y_) < .046) & (np.hypot(X_, Y_ + .016) > .038); s.over(k, 'ffd98a'); s.em = np.maximum(s.em, k * .3); s.line(np.where(k, 1, 1), .001)
        m = e < .0125; s.use('oro', m); s.t[m] = .26 + .35 * (s.N @ L0)[m]; s.line(e - .0130, .0024); s.line(np.where(~R_, np.abs(e - .0205), 1), .0012, .85); s.line(e, .0026)
    elif b == 'mantello':
        u, e, v, B_ = stoffa(s, 'notturno', 7, 6, .60, 'oro', .012, rov='viola', lati_=True, sfr=.0); g = v + .12 * s.streak(30, 4, a_(0, 0, 1)); m = ~B_ & (g > .62) & (e > .013); s.over(m, '5a34b0', .6); s.over(~B_ & (g > .86) & (e > .013), 'a060f0', .6); stelle(s, ~B_ & (e > .02), 2, 15., 'f0e4ff', .8)
    elif b == 'scarpa': notte_p(s, 'guanto'); s.use('oro', y < B.T[1] - .060); s.line(y - B.T[1] + .060, .0020)
    elif b in ('braccio', 'braccio2'):
        P0, P1 = (B.S, B.E) if b == 'braccio' else (B.S2, B.E2); u = (s.p * (l, 1, 1) - P0) @ (P1 - P0) / ((P1 - P0) @ (P1 - P0)); g = u > .46; s.use('perla'); s.amp = .14; s.th = (.0, .52); s.cr = (90., 200.); s.eg = (70., 190., .5); s.use('guanto', g); s.line((u - .46) * .3, .0024); s.light(g & (np.abs(s.N @ HL - .80) < .050 + .03 * s.nq), .55); stelle(s, g, 8, 30., 'cbb0ff', .5)
    elif b in ('mano', 'mano2'): notte_p(s, 'guanto'); s.light((np.abs(s.N @ HL - .82) < .05), .5)
    elif b == 'globo': nero(s, '08041c'); stelle(s, SI(s), 9, 30., 'efe0ff', 1.); q = s.N @ nz(a_(-.45, -.55, .70)); s.over(q > .80, '4a2496', .8); s.over(np.abs(q - .93) < .03, 'e6ccff', .9); m = s.N[:, 1] > -.10; s.glow(m & (s.N[:, 1] < .16), 'c070ff', 1.)
    elif b == 'manica': stoffa(s, 'notturno', 6, 4, .70, 'oro', .011, rov='viola')
    else: return False
