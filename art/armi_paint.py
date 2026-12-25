"""Pittura delle armi di mostri e custodi: stessa china, stessi materiali."""
from mostri_paint import *; import mostri_paint as mp
from armi_geo import prof_spada, prof_spadone, prof_falce, _morso


def lama_p(s, e, y, w, k='ferro', rug=.42, bev=.50, sd=0):
    """Lama: piano scuro, smusso chiaro, filo di luce spezzato, graffi di traverso."""
    ferro_p(s, k, rug); s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); j = .05 * noise(y * 14, y * 0, y * 0 + sd, 4); s.t = np.where(e > bev + j, .66, .22) + .16 * (s.N @ L0) + .12 * s.nq; s.th = (.0, .50); s.line((e - bev - j) * w, .0024, .9); s.light((e > .86) & (noise(y * 11, e * 2, y * 0 + sd, 6) > -.25), .95); s.light((np.abs(e - bev + .10) < .035) & (noise(y * 8, y * 0, y * 0 + sd, 7) > .05), .7)
    g = noise(y * 60 + e * 9, e * 3, y * 0 + sd, 8); s.line(np.where((g > .50) & (g < .57) & (e < .9), 0, 1), .001, .75)
def presa_p(s, k='cuoio', n=9., giro=.5, w=.0020, filo=None):
    """Impugnatura fasciata: giri inclinati, un filo chiaro."""
    cuoio_p(s, k); q = s.a[:, 0] * n + np.arcsin(np.clip(s.a[:, 1], -1, 1)) / np.pi * giro; f = np.abs(q % 1 - .5); s.line((.5 - f) * .03, w); s.light(np.abs(f - .22) < .07, .55); s.t -= .25 * (f > .40)
    if filo: s.use(filo, f > .43)
def nastro_p(s, k, orlo=None, sfr=.3):
    t, e, v, bk = s.a.T; s.use(k); s.amp = .3; s.fr = 70.; s.dir = a_(.1, .1, -1); s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); s.t = .35 * (s.N @ L0) + .10 - .4 * bk - sfr * v + .22 * np.sin(v * 9 + t * 1.5); s.line(np.where(bk < .5, np.sin(t * 5 + v * 4) * .01, 1), .0016, .8); s.line((1 - np.abs(t)) * .015, .0022); s.line(e, .0022)
    if orlo: s.use(orlo, (np.abs(t) > .72) | (e < .012)); s.line((np.abs(t) - .72) * .015, .0014)


def sword(s, b, l, B):
    x, y, z = s.x, s.y, s.z
    if b == 'lama': gx, yb, u, w = prof_spada(x, y); e = np.abs(gx) / w; lama_p(s, e, yb, w, 'ferro', .30); m = (np.abs(gx) < .0085) & (yb > .02) & (yb < .51); s.t -= .45 * m; s.line(np.where((yb > .015) & (yb < .515), np.abs(gx) - .0085, 1), .0016); s.t -= .2 * (yb < .05)
    elif b == 'elsa': ferro_p(s, 'ferro', .26); r = np.hypot(x, y + .060); m = (s.a[:, 2] > .5) & (np.abs(z) > .012); s.over(m & (r < .0205), '08050f'); s.glow(m & (np.abs(r - .0215) < .0022 + .0014 * np.sin(np.arctan2(y + .06, x) - .7)), 'ffd58a', .5); s.line(np.where(m, r - .0268, 1), .0014)
    elif b == 'presa': presa_p(s, 'vino', 9)
    elif b == 'pomo': ferro_p(s, 'ferro', .22)
    elif b == 'nastro': nastro_p(s, 'vino')
    else: return False


def shield(s, b, l, B):
    x, y, z = s.x, s.y, s.z; r = np.hypot(x, z)
    if b == 'legno':
        q = (x + .3) / .088; i = np.floor(q); f = q - i; s.use('legno'); s.amp = .30; s.fr = 60.; s.dir = a_(0, 0, 1); s.cr = (60., 140.); s.eg = (45., 130., .7); s.t += .10 * (rnd(i, 1) - .5) * 2 - .10; fr = s.N[:, 1] < -.25; n = noise(x * 9, z * 5, x * 0, 7) + .5 * noise(x * 40, z * 9, x * 0, 8); vern = fr & (n < .30 - .35 * np.clip((r - .22) / .1, 0, 1)); s.use('vino', vern); s.line(np.where(fr & (np.abs(n - .30 + .35 * np.clip((r - .22) / .1, 0, 1)) < .06), (n - .30 + .35 * np.clip((r - .22) / .1, 0, 1)) / 16, 1), .0018, .8); s.line(np.minimum(f, 1 - f) * .088, .0036); s.line(np.where((s.streak(46, 5, a_(0, 0, 1), .06) > .52), 0, 1), .001, .65)
        eclissi(s, fr & (n < .62), x, z, .128, 'ffd08a', .16, 12, sd=3); s.line(np.where(fr, _morso(x, z), 1), .0040); s.use('legno', _morso(x, z) < .012); s.t -= .30 * (~fr)
    elif b == 'orlo': ferro_p(s, 'ferro', .30)
    elif b == 'borchie': ferro_p(s, 'bordo', 0)
    elif b == 'umbone': s.use('pece'); s.amp = .16; s.th = (.30, .92); s.eg = (40., 120., .5); s.t -= .1; m = r > .0765; s.use('ferro', m); s.t += .2 * m; s.line(r - .0785, .0022); s.light((np.abs(s.N @ HL - .90) < .035) & (x < .01), .8)
    elif b == 'frecce': asta(s, 'muschio')
    elif b == 'cinghie': cuoio_p(s)
    else: return False


def bow(s, b, l, B):
    t = s.a[:, 0]
    if b.startswith('costola'): osso_p(s); s.t -= .30 * (np.abs(s.z) < .12) + .10 * (s.y > .0); s.use('muschio', (np.abs(s.z) > .700)); s.line(np.abs(s.z) - .700, .0018)
    elif b == 'legature': presa_p(s, 'cuoio', 7, .6, .0022)
    elif b == 'corda': s.glow(np.ones(s.m, bool), '8dff3c', .9)
    elif b == 'piume': asta(s, 'muschio')
    else: return False


def arrow(s, b, l, B):
    if b == 'asta': asta(s, 'muschio'); s.C[(s.a[:, 2] > .5) & (s.a[:, 0] > .70)] = PAL['piuma']; s.t += .12
    elif b == 'punta': osso_p(s, cr=.4); s.t += .15; u = np.clip(-(s.y + .335) / .108, 0, 1); s.glow((np.abs(s.x) < .0050 * (1 - u)) & (u > .04), '9dff4a', .9); s.line(np.where(u > .02, np.abs(s.x) - .0062 * (1 - u), 1), .0014)
    else: return False


def greatsword(s, b, l, B):
    x, y, z = s.x, s.y, s.z
    if b == 'lama': gx, yb, u, w = prof_spadone(x, y); e = np.abs(gx) / np.maximum(w, .004); lama_p(s, e, yb, w, 'ferro', .20 + .25 * u, .52, 3); s.t -= .45 * ((np.abs(gx) < .0170) & (yb > .02) & (yb < .80)); s.line(np.where((yb > .015) & (yb < .81), np.abs(gx) - .0172, 1), .0026); g = noise(x * 20, y * 12, z * 20, 9) + .55 - yb * 1.9; m = g > .15; s.use('verderame', m); s.line(np.where(np.abs(g - .15) < .1, (g - .15) / 20, 1), .0018)
    elif b == 'ancora': bordo_p(s); s.eg = (40., 120., .9); s.th = (.02, .60)
    elif b == 'presa': presa_p(s, 'paglia', 13, 1.0, .0024)
    elif b == 'anello': ferro_p(s, 'ferro', .24)
    elif b in ('cirripedi', 'corallo'): return mp.knight(s, b, l, B)
    else: return False


def staff(s, b, l, B):
    x, y, z = s.x, s.y, s.z; c = a_(0, 0, .960)
    if b == 'asta': s.use('notturno'); s.amp = .3; s.fr = 70.; s.dir = a_(0, 0, 1); s.t += .05; an = np.arctan2(y, x); q = np.abs(((z * 5.2 + an / 2 / np.pi) % 1) - .5); s.use('oro', q > .465); s.line((.465 - q) / 5.2, .0018)
    elif b == 'sole': oro_p(s)
    elif b == 'sfera': nero(s, '07031a'); mp.stelle(s, np.ones(s.m, bool), 1, 24., 'd8c0ff'); s.light(np.abs(s.N @ HL - .93) < .02, .7)
    elif b == 'corona': s.glow(np.ones(s.m, bool), 'ffb63e', 1.); s.over(np.hypot(x, z - c[2]) < .0900, 'fff0c4')
    elif b == 'nastri': nastro_p(s, 'viola', 'oro')
    else: return False


def kingsword(s, b, l, B):
    x, y, z = s.x, s.y, s.z; ax = np.abs(x)
    if b == 'anima': al = np.ones(s.m, bool); n = noise(x * 20, y * 7, z * 20, 5); s.glow(al, '2a78e0', .9); s.over(n + .8 * (1 - ax / .09) > .55, '6fd0ff'); s.over(n + .8 * (1 - ax / .09) > .95, 'eafcff')
    elif b == 'costole': osso_p(s, cr=1.); s.t -= .38 * np.clip(1 - ax / .05, 0, 1); s.eg = (40., 120., .7); s.fr = 45.
    elif b == 'vertebre': osso_p(s, cr=.5); s.fr = 50.; s.t += .08; s.use('oro', np.abs(z) > .058)
    elif b == 'punta': osso_p(s); s.t += .05; s.line(np.where(np.abs(z) > .004, x, 1), .0024); s.light((s.cv > 60), .8)
    elif b == 'elsa': oro_p(s)
    elif b == 'teschio': L = (s.p - a_(0, -.125, .034)) @ np.asarray(rot(-78), float) / .86; s.L = L.T; teschio_p(s)
    elif b == 'occhi': occhio(s); s.over(s.N[:, 2] > .8, 'eafcff')
    elif b == 'presa': presa_p(s, 'notte', 12, .6, .0040, 'oro')
    elif b == 'pomo': oro_p(s)
    else: return False


def maul(s, b, l, B):
    x, y, z = s.x, s.y, s.z
    if b == 'manico': s.use('legno'); s.amp = .32; s.fr = 40.; s.dir = a_(0, 1, 0); s.t -= .22; s.line(np.where(s.streak(30, 5, a_(0, 1, 0), .05) > .50, 0, 1), .001, .8)
    elif b == 'ghiere': ferro_p(s, 'ferro', .26)
    elif b == 'teste': ferro_p(s, 'ferro', .16); r = np.hypot(y + 1.360, z); q = np.abs(x) < .262; s.over(q & (r < .19), 'ff7a24'); s.em = np.maximum(s.em, (q & (r < .19)) * .7); s.line(np.abs(r - .200) + 9 * (np.abs(x) < .3), .0040); a = np.arctan2(z, y + 1.360); s.light((np.abs(r - .222) < .009) & (np.abs((a * 12 / 2 / np.pi) % 1 - .5) < .13) & (np.abs(x) > .3), .9)
    elif b == 'punte': ferro_p(s, 'ferro', .5); s.light(s.a[:, 0] > .72, .7); s.t += .1
    elif b == 'sbarre': ferro_p(s, 'ferro', .35); r = np.hypot(y + 1.360, z); m = (s.N[:, 1] * (y + 1.360) + s.N[:, 2] * z) / (r + 1e-6) < -.15; s.over(m, 'ff8a30', .75); s.em = np.maximum(s.em, m * .35)
    elif b == 'brace': lume(s, 'ffe070', 'ff8a22', 'd4301a', .5 + .5 * noise(x * 9, y * 9, z * 9, 4)); n = np.abs(noise(x * 11, y * 11, z * 11, 6)); s.over(n < .06, '3a0f16'); s.em[n < .06] = .1
    elif b == 'catena': ferro_p(s, 'ferro', .30)
    elif b == 'presa': presa_p(s, 'cuoio', 11, .6, .0045)
    else: return False


def scythe(s, b, l, B):
    x, y, z = s.x, s.y, s.z; c = a_(0, -.010, 1.480)
    if b == 'asta': s.use('notturno'); s.amp = .3; s.fr = 50.; s.dir = a_(0, 0, 1); an = np.arctan2(y, x); q = np.abs(((z * 3.1 + an / 2 / np.pi) % 1) - .5); s.use('oro', q > .470); s.line((.470 - q) / 3.1, .0022)
    elif b == 'sole': oro_p(s)
    elif b == 'disco': nero(s, '07031a'); r = np.hypot(y - c[1], z - c[2]); mp.stelle(s, r < .095, 2, 22., 'e0ccff'); s.glow(np.abs(r - .112) < .010 + .005 * np.sin(np.arctan2(z - c[2], y - c[1]) - .7), 'ffd98a', 1.)
    elif b == 'lama':
        q, t, w = prof_falce(y, z); e = np.abs(q) / w; dietro = y > .015; e = np.where(dietro, .3, e); f = (q < 0) & ~dietro; s.use('notturno'); s.amp = .16; s.fr = 40.; s.cr = (1e6, 2e6); s.eg = (1e6, 2e6, 0); s.t = .12 * (s.N @ L0) + np.where(f & (e > .45), .30, -.05) + .12 * s.nq; s.th = (.0, .50); s.dir = nz(a_(0, -.7, -.5)); al = np.stack([hx(k) for k in ('f0dcff', 'a06ae8', '4e2a94', '241250')]); m = f & (e > .45 + .05 * s.streak(30, 3)); s.C[m] = al; s.line(np.where(f, (e - .45) * w, 1), .0034); s.glow(f & (e > .86 - .02 / np.maximum(w, .02) * .1), 'd29aff', .95); s.over(f & (e > .95), 'fbf0ff')
        g = (~f) & (e > .80) & ~dietro; s.use('oro', g); s.line(np.where(~f & ~dietro, (e - .80) * w, 1), .0026); s.light(g & (s.nq > .1), .5)
        for i, u in enumerate((.10, .22, .34, .46, .57, .67)): a = np.radians(96 * u); r = .985 + .145 * u ** 1.4 + .02; cy, cz = .02 - np.sin(a) * r, .50 + np.cos(a) * r; R = .030 - .0025 * i; X, Y = (y - cy), (z - cz); k = np.hypot(X, Y) < R; fa = np.hypot(X - R * (.9 - .32 * i), Y) > R * .96; s.glow(k & fa & ~dietro, 'ffe2a0', .45); s.line(np.where(~dietro, np.hypot(X, Y) - R, 1), .0018)
        for (cy, cz), R in (((-.470, 1.372), .096), ((-.690, 1.215), .036), ((-.785, 1.105), .026)): s.line(np.hypot(y - cy, z - cz) - R, .0036)
    elif b == 'nastri': nastro_p(s, 'viola', 'oro')
    else: return False
