"""Armi, moduli ambientali e oggetti di scena. Uso: -- nome..."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'lib'))
from bk import *; from human import skull, face, Human
a_ = np.array
TH = {'cata': dict(c1='37312a', c2='62584a', w='8c8170'), 'pris': dict(c1='20262a', c2='3c464a', w='66747a'), 'sanc': dict(c1='15131b', c2='2c2836', w='5c546c')}
def st(t='cata', **k): return mat('stone', **{**TH[t], **k})
def go(): return mat('gold', c1='4a3518', c2='7c5e2a')


BL = [('noise', 50, .06), ('noise', 160, .05)]
def fin(A, size, prev=2.6, h=.8, az=(-30, 140), emi=False, sub='env', el=66):
    big = any(q in A.name for q in ('_wall_', '_arch', '_column', 'statue', 'sarco'))
    bk_ = __import__('bpy').context.scene.render.bake; bk_.cage_extrusion, bk_.max_ray_distance = (.07, .2) if big else (.02, .06)
    A.cage = .07 if big else .02; A.tf = getattr(A, 'tf', 1); A.finish(size, sub, emi=emi); preview(A.name, sub, cams=tuple((a, el, prev) for a in az), h=h)


# ---------------------------------------------------------------- MURI (larghi 2 m, alti 4, faccia visibile verso -Y, spessore verso +Y)
def bricks(g, rows, wmean, seed, H, depth=.16, jit=.02, gap=.012, y0=0.0):
    rng = np.random.default_rng(seed); d = np.full(np.broadcast_shapes(g.x.shape, g.y.shape, g.z.shape), 9., F); z = 0; hs = rng.uniform(.8, 1.2, rows); hs *= H / hs.sum()
    for r in range(rows):
        n = max(2, int(round(2 / wmean + rng.uniform(-.6, .6)))); ws = rng.uniform(.75, 1.25, n); ws *= 2 / ws.sum(); x = -1 + rng.uniform(0, .6) - .3
        for w in ws:
            j = rng.uniform(-jit, jit * 1.8); c = (x + w / 2, y0 + depth + j, z + hs[r] / 2); h_ = (w / 2 - gap, depth, hs[r] / 2 - gap); R = rot(*rng.uniform(-1.2, 1.2, 3))
            z0, z1 = [int(np.clip((q - g.lo[2]) / g.vox, 0, g.n[2])) for q in (z - .06, z + hs[r] + .06)]
            s = Grid.__new__(Grid); s.__dict__.update(g.__dict__); s.z = g.z[:, :, z0:z1]
            for o in (-2, 0, 2):
                if c[0] + o + w < -1.1 or c[0] + o - w > 1.1: continue
                d[:, :, z0:z1] = np.minimum(d[:, :, z0:z1], box(s, (c[0] + o, c[1], c[2]), h_, .028, R))
            x += w
        z += hs[r]
    return d


def wall(t, var, H=3.8, low=False):
    reset(); nm = f'{t}_wall_{"low" if low else var}'; H = 1.05 if low else H; A = Asset(nm); g = Grid((-1.0, -.32, -.02), (1.0, .46, H + .22), .0125); s = {'cata': 1, 'pris': 5, 'sanc': 9}[t] + 'abc'.index(var) * 20
    rows, wm = {'cata': (9, .55), 'pris': (7, .85), 'sanc': (5, 1.0)}[t]; rows = max(2, int(rows * H / 3.8)); n_ = .016 * fbm(g, 6, 4, s) + .007 * fbm(g, 30, 2, s + 9); b = bricks(g, rows, wm, s, H - .02, jit=.02 if t != 'sanc' else .004, gap=.012 if t != 'sanc' else .006)
    b = np.minimum(b, box(g, (0, .26, H / 2), (1.1, .2, H / 2 - .02), 0)); gl = None
    base = box(g, (0, .06, .14), (1.1, .16, .15), .03); cap = box(g, (0, .12, H + .02), (1.1, .25, .10), .03)
    if low: cap = cap + .05 * fbm(g, 3, 3, s + 3)
    b = U(b, base, cap if t != 'pris' or low else 9)
    if not low:
        if t == 'cata' and var == 'b':  # loculo con teschi
            ni = smin(box(g, (0, 0, 1.45), (.55, .30, .35), .02), cyl(g, (0, 0, 1.75), .55, .30, .02, rot(90)), .02); b = smax(b, -ni, .02); b = np.minimum(b, box(g, (0, .32, 1.6), (.62, .05, .8), 0))
            fr = np.maximum(shell(ni, .0, .07), np.abs(g.y + .02) - .05); b = smin(b, fr, .01); R_ = np.random.default_rng(3); A.add('sk', U(*[skull(g.xf((-.38 + .19 * i + .09 * (k % 2), .13 + .03 * R_.uniform(), 1.21 + .17 * k), rot(0, 0, R_.uniform(-30, 30))), (0, 0, 0), .92) for k in range(3) for i in range(5 - k % 2)]), g, mat('bone'), tris=3400)
        if t == 'cata' and var == 'c': b = smin(b, U(cone(g, (-.95, -.02, 0), (-.95, -.02, H), .16, .13), cone(g, (.95, -.02, 0), (.95, -.02, H), .16, .13)), .03)
        if t == 'pris' and var == 'b':  # finestra con sbarre
            ni = box(g, (0, 0, 1.9), (.5, .45, .6), .02); b = smax(b, -ni, .02); b = np.minimum(b, box(g, (0, .43, 1.9), (.7, .04, .8), 0)); A.add('bars', U(*[cyl(g, (-.4 + .2 * i, .0, 1.9), .024, .66) for i in range(5)], *[box(g, (0, .0, z), (.56, .018, .03), .005) for z in (1.4, 2.4)]), g, mat('rust'), tris=1500)
        if t == 'pris':  # fasce di ferro
            A.add('band', U(*[np.minimum(box(g, (0, .0, z), (1.1, .035, .075), .01), U(*[sphere(g, (-.8 + .4 * i, -.035, z), .026) for i in range(5)])) for z in (.62, 3.3)]), g, mat('rust'), tris=900)
        if t == 'pris' and var == 'c': b = smin(b, box(g, (0, .0, H / 2), (.24, .20, H / 2), .04), .02)
        if t == 'sanc':
            b = smin(b, U(box(g, (-1, .02, H / 2), (.13, .16, H / 2), .03), box(g, (1, .02, H / 2), (.13, .16, H / 2), .03)), .015); A.add('trim', U(*[box(g, (0, -.0 - .01, z), (1.1, .045, .022), .008) for z in (.40, 3.35)], *[box(g, (x, -.14, H / 2 + .1), (.03, .02, 1.3), .006) for x in (-1, 1)]), g, go(), tris=700)
            if var == 'b':
                r = np.sqrt(g.x ** 2 + (g.z - 1.95) ** 2); an = np.arctan2(g.x, g.z - 1.95); b = smax(b, -np.maximum(r - .52, g.y - .07), .02); gl = np.maximum(U(np.abs(r - .44) - .014, np.maximum(np.abs(r - .25 - .10 * np.cos(an * 3)) - .014, -9), np.maximum(np.abs(g.x) - .010, r - .44)), np.abs(g.y - .065) - .025)
            if var == 'c':
                ni = smin(box(g, (0, 0, 1.5), (.42, .34, .9), .02), ell(g, (0, 0, 2.4), (.42, .34, .6)), .03); b = smax(b, -ni, .02); b = np.minimum(b, box(g, (0, .4, 1.7), (.6, .06, 1.5), 0)); f = face(g, (0, .08, 2.12), 1.25); f = U(f, ell(g, (0, .16, 1.6), (.30, .13, .42)), cone(g, (0, .16, .9), (0, .14, 1.6), .28, .2), smax(ell(g, (0, .14, 2.18), (.19, .19, .24)), -ell(g, (0, -.05, 2.12), (.13, .2, .2)), .02), k=.05); A.add('stat', f + .01 * np.sin(np.arctan2(g.x, g.y - .3) * 30) * (g.z < 1.9), g, st(t, c1='2a2734', c2='4a4558'), tris=2600)
    A.add('w', b + n_, g, st(t), tris=2600 if not low else 1300)
    if gl is not None: A.add('gl', gl, g, mat('glow'), tris=700)
    fin(A, 1024, 6, 1.9, emi=True)


def parapet(t):
    """Balaustra gotica con finestrelle accese e parete a strapiombo che scende nell'abisso."""
    reset(); A = Asset(f'{t}_wall_low'); D = 4.6; H = 1.12; g = Grid((-1.0, -.34, -D), (1.0, .42, H + .16), .0135); n_ = .012 * fbm(g, 6, 4, 3) + .006 * fbm(g, 30, 2, 9); X = g.x; y0 = .04
    gz = Grid.__new__(Grid); gz.__dict__.update(g.__dict__); gz.z = g.z + D; b = bricks(gz, 12, .62, 5, D - .10, jit=.03, y0=-.10); b = np.maximum(b, g.z + .12); b = np.minimum(b, box(g, (0, .22, -D / 2 - .1), (1.1, .16, D / 2), 0))
    bt = np.abs(np.abs(X) - 1.0) - (.17 + .10 * np.clip(-g.z / D, 0, 1)); bt = np.maximum(bt, np.maximum(np.abs(g.y - .06) - .33, g.z + .10)); b = smin(b, bt + .01 * (np.abs(((g.z * 2.3) % 1) - .5) > .46), .02)
    pl = box(g, (0, y0, .02), (1.1, .24, .13), .03); tp = U(box(g, (0, y0, H - .02), (1.1, .20, .075), .025), box(g, (0, y0, H + .07), (1.1, .14, .05), .03)); body = box(g, (0, y0, H / 2), (1.1, .125, H / 2), .01); op = None
    for i in range(4):
        cx = -.75 + .5 * i; pt = np.maximum(np.maximum(np.sqrt((X - cx + .10) ** 2 + (g.z - .56) ** 2), np.sqrt((X - cx - .10) ** 2 + (g.z - .56) ** 2)) - .245, .55 - g.z); q = np.minimum(pt, np.maximum(np.abs(X - cx) - .145, np.abs(g.z - .37) - .20)); op = q if op is None else np.minimum(op, q)
    body = smax(body, -op, .012); fr = np.maximum(np.abs(op - .025) - .022, np.abs(g.y - y0) - .16); w = U(b, pl, tp, body, fr); post = U(*[box(g, (x, y0, .62), (.13, .21, .62), .03) for x in (-1, 1)], *[box(g, (x, y0, 1.22), (.17, .25, .06), .02) for x in (-1, 1)]); w = np.minimum(w, post)
    A.add('w', w + n_, g, st(t), tris=3000); e = {'cata': 'ff8a24', 'pris': 'ff6a1c', 'sanc': 'a040ff'}[t]; fl = np.full_like(w, 9.)
    for i in range(4):
        cx = -.75 + .5 * i; fl = np.minimum(fl, U(cone(g, (cx, y0, .36), (cx, y0, .56), .045, .006), sphere(g, (cx, y0, .36), .046)))
    A.add('fl', fl, g, mat('glow', e=e), tris=500); A.add('cn', U(*[cone(g, (-.75 + .5 * i, y0, .12), (-.75 + .5 * i, y0, .32), .05, .045) for i in range(4)]), g, mat('bone'), tris=300); fin(A, 1024, 7, -1.2, emi=True)


def post(t):
    """Pilastro d'angolo della balaustra, con fusto che scende nell'abisso."""
    reset(); A = Asset(t + '_post'); D = 4.6; g = Grid((-.52, -.52, -D), (.52, .52, 1.95), .0135); m = np.maximum(np.abs(g.x), np.abs(g.y)); q = np.abs(np.abs(g.x) - np.abs(g.y)); tp = .05 * np.clip(-g.z / D, 0, 1)
    jz = ((g.z + D) * 2.6) % 1; jn = .012 * (np.abs(jz - .5) > .465) + .012 * (np.abs(((g.x + g.y) * 1.6 + .5 * (np.floor((g.z + D) * 2.6) % 2)) % 1 - .5) > .47)
    sh = np.maximum(m - .33 - tp + jn, np.maximum(g.z - 1.42, -D - g.z)); d = U(sh, box(g, (0, 0, .03), (.40, .40, .12), .03), box(g, (0, 0, 1.44), (.42, .42, .075), .025), box(g, (0, 0, 1.58), (.36, .36, .07), .02)); pyr = np.maximum((m + (g.z - 1.64) * .95 - .33) * .72, 1.62 - g.z); d = np.minimum(d, pyr)
    d = smax(d, -np.maximum(np.maximum(m - .37, .30 - m), np.maximum(np.abs(g.z - .78) - .42, np.minimum(np.abs(g.x), np.abs(g.y)) - .20)), .015); A.add('c', d + .010 * fbm(g, 6, 4) + .005 * fbm(g, 30, 2), g, st(t), tris=1700); A.cage = .035; fin(A, 1024, 7, -1, emi=False)


def stairs(t):
    """Scalinata che sale nel muro verso un arco buio (larga 4 m, al posto di due moduli di muro)."""
    reset(); A = Asset(t + '_stairs'); H = 4.3; g = Grid((-2.05, -.45, -.02), (2.05, 3.5, H + .25), .023); d = np.full_like(np.broadcast_arrays(g.x, g.y, g.z)[0], 9.).astype(F)
    for i in range(8):
        y = -.2 + .34 * i; z = .27 * (i + 1); d = np.minimum(d, box(g, (0, y + 1.9, z / 2), (1.42, 1.9, z / 2 - .008), .012)); d = np.minimum(d, box(g, (0, y + .16, z - .03), (1.46, .20, .035), .012))
    sd = U(*[box(g, (s * 1.72, 1.5, H / 2), (.30, 1.85, H / 2), .03) for s in (-1, 1)], *[box(g, (s * 1.60, -.12, .72), (.26, .26, .74), .03) for s in (-1, 1)], *[box(g, (s * 1.60, -.12, 1.5), (.32, .32, .07), .02) for s in (-1, 1)]); bk = box(g, (0, 3.15, H / 2), (1.7, .28, H / 2), .02); op = U(box(g, (0, 3.0, 2.7), (.72, .55, .75), 0), np.maximum(np.maximum(np.sqrt((g.x - .28) ** 2 + (g.z - 3.35) ** 2), np.sqrt((g.x + .28) ** 2 + (g.z - 3.35) ** 2)) - 1.0, np.abs(g.y - 3.0) - .55)); bk = np.minimum(smax(bk, -op, .02), np.maximum(np.abs(op - .06) - .07, np.abs(g.y - 2.85) - .12))
    jn = .012 * (np.abs(((g.z * 2.1) % 1) - .5) > .47) + .012 * (np.abs(((g.y * 1.4 + .5 * (np.floor(g.z * 2.1) % 2)) % 1) - .5) > .47) * (np.abs(g.x) > 1.4); cp = U(*[box(g, (s * 1.72, 1.5, H + .04), (.36, 1.95, .09), .03) for s in (-1, 1)], box(g, (0, 3.15, H + .04), (1.8, .36, .09), .03))
    A.add('w', U(d, np.minimum(sd, bk) + jn, cp) + .012 * fbm(g, 6, 4, 2) + .006 * fbm(g, 28, 2, 7), g, st(t), tris=5200); fin(A, 1024, 9, 1.8, emi=False)


def column(t):
    reset(); A = Asset(t + '_column'); H = 4.2; g = Grid((-.55, -.55, -.02), (.55, .55, H + .05), .0135); r = np.sqrt(g.x ** 2 + g.y ** 2); an = np.arctan2(g.x, g.y); n_ = .012 * fbm(g, 6, 4) + .005 * fbm(g, 30, 2)
    if t == 'cata': s = np.maximum(r - .27 + .012 * (np.abs(((g.z / .62) % 1) - .5) > .475), np.abs(g.z - H / 2) - H / 2); d = U(s, box(g, (0, 0, .16), (.45, .45, .17), .04), cyl(g, (0, 0, .42), .37, .10, .04), cyl(g, (0, 0, H - .45), .30, .12, .04, None, .42), box(g, (0, 0, H - .16), (.47, .47, .17), .04)); A.add('sk', U(*[skull(g.xf((.31 * np.sin(q), -.31 * np.cos(q), 2.9), rot(0, 0, np.degrees(q))), (0, 0, 0), .95) for q in np.arange(0, 6.2, 1.047)]), g, mat('bone'), tris=2000)
    elif t == 'pris': d = U(box(g, (0, 0, H / 2), (.27, .27, H / 2), .05), box(g, (0, 0, .2), (.42, .42, .22), .05), box(g, (0, 0, H - .2), (.42, .42, .22), .05)); A.add('b', U(*[shell(box(g, (0, 0, z), (.275, .275, .05), .04), 0, .02) + 0 for z in (1.2, 2.6)], *[torus(g, (0, -.33, 2.35 - .115 * i), .045, .012, rot(0 if i % 2 else 90, 90 if i % 2 else 0), .65) for i in range(12)]), g, mat('rust'), tris=1800)
    else:
        tw = np.abs(((an / np.pi * 4 + g.z * .5) % 1) - .5); s = np.maximum(r - .23 - .07 * tw, np.abs(g.z - H / 2) - H / 2); d = U(s, box(g, (0, 0, .18), (.44, .44, .19), .02), cyl(g, (0, 0, .45), .36, .1, .03), cyl(g, (0, 0, H - .45), .27, .16, .02, None, .43), box(g, (0, 0, H - .14), (.46, .46, .15), .02)); A.add('t', U(torus(g, (0, 0, .58), .31, .028), torus(g, (0, 0, H - .64), .29, .028)), g, go(), tris=700); A.add('gl', np.maximum(np.maximum(shell(s, -.012, .006), .035 - tw * 1.0 + 0 - .012), np.abs(g.z - 2.05) - 1.2) if False else np.maximum(shell(s, -.02, .008), np.maximum(tw - .03, np.abs(g.z - 2.05) - 1.15)), g, mat('glow'), tris=1400)
    A.add('c', d + n_, g, st(t), tris=2000); fin(A, 1024, 6.4, 2.1, emi=t == 'sanc')


def arch(t='cata'):
    reset(); A = Asset(t + '_arch'); g = Grid((-2.0, -.42, -.02), (2.0, .42, 4.5), .019); op = U(box(g, (0, 0, 1.25), (1.12, .6, 1.3), 0), cyl(g, (0, 0, 2.4), 1.12, .6, 0, rot(90)), ell(g, (0, 0, 2.9), (.8, .7, .95)), k=.06); b = box(g, (0, 0, 2.15), (1.98, .30, 2.2), .05); fr = np.maximum(shell(op, 0, .26), np.abs(g.y) - .39); an = np.arctan2(g.x, g.z - 2.0); fr = fr + .02 * (np.abs(((an * 3.2) % 1) - .5) > .46) * (g.z > 2.0) + .02 * (np.abs(((g.z * 2.2) % 1) - .5) > .46) * (g.z <= 2.0); d = smax(smin(b, fr, .02), -op, .02); A.add('a', d + .016 * fbm(g, 5, 4) + .007 * fbm(g, 24, 2), g, st(t), tris=2600)
    if t == 'cata': A.add('k', skull(g, (0, -.40, 3.95), 2.1), g, mat('bone'), tris=1600)
    elif t == 'pris': A.add('k', U(*[cone(g, (x, y, 3.75), (x, y * 1.02, 3.2 + .3 * abs(x)), .05, .006) for x in np.linspace(-.9, .9, 7) for y in (0,)], *[sphere(g, (x, -.40, z), .06) for x in (-1.25, 1.25) for z in (.6, 1.3, 2.0)]), g, mat('rust'), tris=1200)
    else: A.add('k', U(torus(g, (0, -.36, 4.0), .24, .035, rot(90)), *[cone(g, (.24 * np.sin(q), -.36, 4 + .24 * np.cos(q)), (.42 * np.sin(q), -.36, 4 + .42 * np.cos(q)), .03, .004) for q in np.arange(0, 6.2, .785)]), g, go(), tris=1300); A.add('gl', np.maximum(shell(op, .11, .14), np.abs(np.abs(g.y) - .39) - .015), g, mat('glow'), tris=900)
    fin(A, 1024, 8, 2.1, emi=t == 'sanc')


# ---------------------------------------------------------------- OGGETTI
def P(name, size=512, prev=3, h=.5, emi=False, **k):
    def dec(fn):
        def run(): reset(); A = Asset(name); fn(A); fin(A, size, prev, h, emi=emi, **k)
        PR[name] = run; return run
    return dec
PR = {}


@P('gate', 1024, 6, 1.4)
def _(A): g = Grid((-1.2, -.12, 0), (1.2, .12, 3.7), .0135); cut = U(box(g, (0, 0, 1.25), (1.12, 9, 1.3), 0), cyl(g, (0, 0, 2.4), 1.12, 9, 0, rot(90)), ell(g, (0, 0, 2.9), (.8, 9, .95)), k=.06); d = U(*[U(cone(g, (x, 0, .05), (x, 0, 3.7), .032, .032), ell(g, (x, 0, 1.5), (.055, .055, .10)), k=.02) for x in np.linspace(-1, 1, 9)], *[box(g, (0, 0, z), (1.15, .035, .055), .012) for z in (.35, 1.5, 2.45)], *[cone(g, (x, 0, .16), (x, 0, .0), .045, .004) for x in np.linspace(-1, 1, 9)]); A.add('g', np.maximum(d, cut), g, mat('rust'), tris=3400); A.add('l', U(skull(g, (0, -.07, 1.5), 1.15), k=0), g, mat('metal'), tris=900)
@P('door_portal', 1024, 7, 1.6, True)
def _(A): g = Grid((-1.7, -.5, 0), (1.7, .5, 3.9), .016); r = np.sqrt(g.x ** 2 + (g.z - 1.9) ** 2); an = np.arctan2(g.x, g.z - 1.9); A.add('r', smin(np.maximum(np.abs(r - 1.45) - .20 - .04 * np.cos(an * 12), np.abs(g.y) - .22), box(g, (0, 0, .2), (1.3, .48, .2), .05), .06) + .014 * fbm(g, 6, 3), g, st('sanc'), tris=3400); A.add('gl', np.maximum(np.minimum(np.abs(r - 1.27) - .02, np.maximum(np.abs(((an / np.pi * 8) % 1) - .5) * .5 - .05, np.abs(r - 1.45) - .10)), np.abs(np.abs(g.y) - .225) - .02), g, mat('glow'), tris=2000); A.add('t', U(*[cone(g, (1.55 * np.sin(q), 0, 1.9 + 1.55 * np.cos(q)), (1.78 * np.sin(q), 0, 1.9 + 1.78 * np.cos(q)), .07, .005) for q in np.arange(-1.8, 1.9, .6)]), g, go(), tris=900)
@P('brazier', 512, 3, .6)
def _(A): g = Grid((-.5, -.5, 0), (.5, .5, 1.2), .0085); r = np.sqrt(g.x ** 2 + g.y ** 2); bw = np.maximum(shell(ell(g, (0, 0, 1.08), (.40, .40, .30)), -.03, .0), g.z - 1.10); d = U(bw, torus(g, (0, 0, 1.09), .40, .03), *[path(g, [(.30 * np.cos(q), .30 * np.sin(q), .92), (.12 * np.cos(q), .12 * np.sin(q), .5), (.34 * np.cos(q), .34 * np.sin(q), .02)], [.028, .03, .035], .02) for q in (0.3, 2.394, 4.488)], torus(g, (0, 0, .52), .13, .02), *[cone(g, (.4 * np.cos(q), .4 * np.sin(q), 1.08), (.48 * np.cos(q), .48 * np.sin(q), 1.19), .025, .003) for q in np.arange(0, 6.2, 1.047)]); A.add('b', d, g, mat('rust', c1='1c1816', c2='3a2a22'), tris=2200); A.add('c', np.maximum(ell(g, (0, 0, 1.0), (.36, .36, .13)) + .035 * noise(g.x * 14, g.y * 14, g.z * 14), .9 - g.z), g, mat('black', c1='180804', c2='401004'), tris=600)
@P('torch', 256, 1.6, .2)
def _(A): g = Grid((-.14, -.34, -.32), (.14, .06, .34), .0065); A.add('t', U(box(g, (0, .03, 0), (.06, .02, .14), .01), path(g, [(0, .02, -.02), (0, -.12, -.08), (0, -.2, .0)], [.016, .016, .02], .01), torus(g, (0, -.2, .02), .045, .012), torus(g, (0, -.215, .12), .05, .012), *[cone(g, (.05 * np.cos(q), -.21 + .05 * np.sin(q), .12), (.075 * np.cos(q), -.22 + .075 * np.sin(q), .27), .012, .004) for q in np.arange(0, 6.2, 1.256)]), g, mat('rust', c1='1c1816', c2='3a2a22'), tris=1100); A.add('w', U(cone(g, (0, -.19, -.22), (0, -.215, .14), .02, .032), ell(g, (0, -.22, .17), (.045, .045, .07))), g, mat('wood', c1='120a06', c2='2c1a10'), tris=400)
def chest(nm, w, me, gl=None):
    def body(A):
        g = Grid((-.56, -.4, 0), (.56, .4, .52), .0075); sh = np.maximum(box(g, (0, 0, .25), (.5, .33, .25), .02), -box(g, (0, 0, .36), (.44, .27, .26), .01)); A.add('b', sh + .004 * (np.abs(((g.z * 9) % 1) - .5) > .44), g, w, tris=1000); A.add('m', U(*[np.maximum(shell(box(g, (0, 0, .25), (.5, .33, .25), .02), -.004, .016), np.minimum(np.abs(np.abs(g.x) - .34) - .035, np.minimum(np.abs(g.z - .03) - .03, np.abs(g.z - .47) - .028))) for _i in (0,)]), g, me, tris=1500); A.add('gold', np.maximum(ell(g, (0, 0, .30), (.44, .27, .12)) + .022 * noise(g.x * 34, g.y * 34, g.z * 34), .12 - g.z), g, go(), tris=700)
    def lid(A):
        g = Grid((-.56, -.72, -.05), (.56, .06, .36), .0075); q = g.xf((0, -.33, 0)); r = np.sqrt((q.y / .335) ** 2 + (np.maximum(q.z, 0) / .27) ** 2); d = np.maximum(np.maximum((r - 1) * .27, -(q.z)), np.abs(q.x) - .505); d = np.maximum(d, -np.maximum(np.maximum((r - .84) * .27, -(q.z + .1)), np.abs(q.x) - .45)); A.add('l', d + .004 * (np.abs(((q.y * 9) % 1) - .5) > .44), g, w, tris=1000); A.add('m', U(np.maximum(np.maximum(np.abs((r - 1.03) * .27) - .012, np.abs(np.abs(q.x) - .34) - .035), -q.z), box(q, (0, -.345, .02), (.075, .03, .085), .015), np.maximum(np.maximum(np.abs((r - 1.0) * .27) - .02, np.abs(q.z - .015) - .025), np.abs(q.x) - .52), np.maximum(np.maximum(np.abs((r - 1.0) * .27) - .02, np.abs(np.abs(q.x) - .5) - .022), -q.z)), g, me, tris=1500)
        if gl: A.add('g', sphere(q, (0, -.38, .03), .032), g, gl(), tris=200)
    return body, lid
for nm, w, me, gl in (('chest', lambda: mat('wood'), lambda: mat('rust'), None), ('chest_rare', lambda: mat('leather', c1='1a1024', c2='36204a'), go, lambda: mat('glow'))):
    def mk(nm=nm, w=w, me=me, gl=gl):
        def b(A): chest(nm, w(), me(), gl)[0](A)
        def l(A): chest(nm, w(), me(), gl)[1](A)
        P(nm + '_base', 512, 2.2, .3)(b); P(nm + '_lid', 512, 2.2, .1, gl is not None)(l)
    mk()
@P('sarcophagus', 1024, 4.2, .5)
def _(A): g = Grid((-.62, -1.25, 0), (.62, 1.25, .98), .0135); n_ = .010 * fbm(g, 7, 3); A.add('b', U(box(g, (0, 0, .30), (.52, 1.12, .28), .03), box(g, (0, 0, .07), (.60, 1.2, .08), .02), box(g, (.03, .03, .64), (.58, 1.18, .07), .025, rot(0, 0, 3)), *[box(g.mirror(), (.52, y, .32), (.03, .07, .24), .01) for y in (-.9, -.3, .3, .9)], k=.01) + n_, g, st('cata'), tris=2400); f = face(g.xf((.03, -.78, .73), rot(-90, 0, 0)), (0, 0, .0), 1.1); A.add('f', smin(f, U(ell(g, (.03, -.15, .72), (.27, .5, .12)), cone(g, (.03, .2, .71), (.03, .95, .71), .2, .12, ((0, 0, 1), .6)), cone(g, (-.12, -.25, .82), (.18, -.1, .83), .05, .05), k=.05), .05) + n_ * .5, g, st('cata', c1='4a4236', c2='70664f'), tris=2000)
@P('urn', 512, 1.8, .35)
def _(A): g = Grid((-.3, -.3, 0), (.3, .3, .75), .007); r = np.sqrt(g.x ** 2 + g.y ** 2); z = g.z; pr = np.interp(np.broadcast_to(z, g.shape).ravel(), [0, .05, .3, .45, .55, .6, .68, .7], [.11, .13, .25, .23, .13, .10, .15, .14]).reshape(g.shape).astype(F); an = np.arctan2(g.x, g.y); d = np.maximum((r - pr) * .8, np.abs(z - .35) - .34); d = np.maximum(d, -np.maximum(r - .09, .55 - z)); d = d + .006 * (np.abs(z - .42) < .012) * -1 + .006 * np.sin(an * 14) * (np.abs(z - .33) < .06); A.add('u', d, g, mat('stone', c1='3a261a', c2='6a4630', w='9a7a5a'), tris=1200)
@P('barrel', 512, 2.4, .45)
def _(A): g = Grid((-.42, -.42, 0), (.42, .42, 1), .009); r = np.sqrt(g.x ** 2 + g.y ** 2); an = np.arctan2(g.x, g.y); R0 = .36 - .28 * (g.z - .48) ** 2; d = np.maximum(r - R0 + .008 * (np.abs(((an / np.pi * 8) % 1) - .5) > .45), np.abs(g.z - .48) - .47); d = np.maximum(d, -np.maximum(r - .28, .9 - g.z)); A.add('b', d, g, mat('wood'), tris=900); A.add('h', np.maximum(np.abs(r - R0 - .004) - .012, U(*[np.abs(g.z - z) - .03 for z in (.12, .33, .63, .84)])), g, mat('rust'), tris=900)
@P('crate', 512, 2.4, .4)
def _(A): g = Grid((-.45, -.45, 0), (.45, .45, .84), .009); b = box(g, (0, 0, .41), (.38, .38, .38), .01) + .008 * (np.abs(((g.z * 5.2) % 1) - .5) > .46); fr = U(*[np.maximum(box(g, (0, 0, .41), (.41, .41, .405), .012), -np.minimum(np.minimum(np.maximum(np.abs(g.x), np.abs(g.y)) - .33 if False else 9, 9), 9)) for _i in (0,)]); m = np.sort(np.stack(np.broadcast_arrays(np.abs(g.x), np.abs(g.y), np.abs(g.z - .41)), 0), 0)[1]; fr = np.maximum(box(g, (0, 0, .41), (.415, .415, .41), .012), .325 - m); A.add('c', np.minimum(b, fr), g, mat('wood', c1='241a14', c2='443425'), tris=1000)
@P('rubble', 512, 3, .15)
def _(A):
    g = Grid((-.85, -.85, -.05), (.85, .85, .6), .0125); R = np.random.default_rng(5); d = None
    for i in range(26):
        q = R.uniform(0, 6.28); r = R.uniform(0, .66) ** 1.0; s = R.uniform(.06, .19) * (1.2 - r); c = box(g, (r * np.cos(q), r * np.sin(q), s * .6 + .14 * (1 - r * 1.4) * R.uniform(0, 1.3)), s * R.uniform(.6, 1.2, 3), s * .2, rot(*R.uniform(-50, 50, 3))); d = c if d is None else np.minimum(d, c)
    A.add('r', d + .012 * fbm(g, 12, 3), g, st('cata'), tris=1800)
@P('bones', 512, 2.4, .12)
def _(A):
    g = Grid((-.7, -.7, -.02), (.7, .7, .42), .0088); R = np.random.default_rng(8); d = None
    for i in range(20):
        q, r, t = R.uniform(0, 6.28), R.uniform(0, .45), R.uniform(0, 3.14); L = R.uniform(.12, .22); c = a_((r * np.cos(q), r * np.sin(q), .025 + .10 * (1 - r * 2) * R.uniform(0, 1))); v = a_((np.cos(t), np.sin(t), R.uniform(-.15, .15))) * L; e = U(cone(g, c - v, c + v, .013, .013), sphere(g, c - v, .025), sphere(g, c + v, .024), k=.02); d = e if d is None else np.minimum(d, e)
    for i in range(6):
        q = i * 1.05; r = .12 + .06 * i; d = np.minimum(d, skull(g.xf((r * np.cos(q), r * np.sin(q), .12 + (.1 if i == 0 else 0)), rot(R.uniform(-30, 30), R.uniform(-30, 30), R.uniform(0, 360))), (0, 0, 0), 1))
    A.add('b', d, g, mat('bone'), tris=4200)
@P('altar', 1024, 4, .6, True)
def _(A): g = Grid((-.95, -.55, 0), (.95, .55, 1.12), .0125); A.add('a', U(box(g, (0, 0, .08), (.9, .5, .09), .02), box(g, (0, 0, .5), (.66, .30, .40), .03), box(g, (0, 0, .97), (.88, .46, .08), .025), k=.02) + .008 * fbm(g, 8, 3), g, st('sanc', c1='262230', c2='423c50'), tris=1500); r = np.sqrt(g.x ** 2 + (g.z - .5) ** 2); A.add('g', np.maximum(np.minimum(np.abs(r - .22) - .012, np.maximum(np.abs(np.abs(g.x) - .1 * np.cos((g.z - .5) * 9)) - .010, r - .22)), np.abs(g.y + .30) - .02), g, mat('glow'), tris=500); A.add('s', skull(g, (.45, -.1, 1.14), .9), g, mat('bone'), tris=800) if False else None; A.add('c', U(*[cyl(g, (x, y, 1.05), .03, .05 + .02 * (i % 2)) for i, (x, y) in enumerate(((-.7, .2), (-.6, .28), (.7, .25), (.62, .12), (-.74, .05)))]), g, mat('bone', c1='8a7a60', c2='b0a080'), tris=400)
@P('statue', 1024, 5.6, 1.5)
def _(A):
    """Monaco incappucciato in preghiera su plinto."""
    g = Grid((-.62, -.62, -.02), (.62, .62, 3.35), .0125); x, y, z = g.x, g.y, g.z; an = np.arctan2(x, y); mt = mat('stone', c1='34303e', c2='6c667a', w='a8a2b4')
    base = U(box(g, (0, 0, .10), (.58, .56, .11), .02), box(g, (0, 0, .40), (.47, .45, .24), .02), box(g, (0, 0, .66), (.54, .52, .06), .02)); t = np.clip((z - .7) / 1.6, 0, 1); r = np.sqrt((x / 1.0) ** 2 + (y / .82) ** 2)
    robe = (r - (.44 - .15 * t ** .8 + .05 * (1 - t) ** 6)) * .8 + (.026 - .010 * t) * np.sin(an * 13 + 2.2 * np.sin(z * 2.1)) + .010 * np.sin(an * 29 + z * 3); robe = np.maximum(robe, np.maximum(.70 - z, z - 2.36))
    sh = ell(g, (0, .03, 2.28), (.36, .25, .26)); hood = smin(ell(g, (0, .02, 2.78), (.225, .25, .31)), cone(g, (0, .06, 2.95), (0, .20, 3.14), .13, .03), .08); hood = smin(hood, ell(g, (0, .05, 2.45), (.30, .24, .20)), .10); hole = ell(g, (0, -.22, 2.72), (.135, .20, .20)); hood = smax(hood, -hole, .03) + .008 * np.sin(z * 34 + an * 3)
    arms = U(*[U(cone(g, (s * .33, .02, 2.20), (s * .37, -.16, 1.78), .13, .125), cone(g, (s * .37, -.16, 1.78), (s * .09, -.40, 2.02), .135, .115), k=.05) for s in (-1, 1)]); sl = U(*[cone(g, (s * .36, -.17, 1.76), (s * .30, -.20, 1.34), .13, .03) for s in (-1, 1)]); arms = smin(arms, sl, .06) + .010 * np.sin(z * 40 + x * 20); d = smin(smin(robe, sh, .10), arms, .04); d = smin(d, hood, .05)
    hands = U(*[U(ell(g, (s * .028, -.47, 2.16), (.030, .055, .12)), cone(g, (s * .024, -.47, 2.2), (s * .012, -.50, 2.37), .026, .012), k=.02) for s in (-1, 1)]); face_ = U(ell(g, (0, -.05, 2.70), (.10, .10, .14)), k=.01)
    A.add('s', U(d, base) + .008 * fbm(g, 7, 4, 4) + .004 * fbm(g, 34, 2, 5), g, mt, tris=6500); A.add('h', np.minimum(hands, face_), g, mt, tris=900)


@P('cage', 512, 3.6, 1.0)
def _(A): g = Grid((-.55, -.55, 0), (.55, .55, 2.5), .0115); A.add('c', U(*[path(g, [(.46 * np.cos(q), .46 * np.sin(q), .08), (.48 * np.cos(q), .48 * np.sin(q), 1.3), (.3 * np.cos(q), .3 * np.sin(q), 1.7), (0, 0, 1.85)], [.018] * 4) for q in np.arange(0, 6.2, .5236)], *[torus(g, (0, 0, z), .47, .026) for z in (.08, .7, 1.3)], cyl(g, (0, 0, .05), .47, .03), torus(g, (0, 0, 1.93), .07, .018, rot(90)), *[torus(g, (0, 0, 2.05 + .1 * i), .045, .012, rot(90, 0, 90 * (i % 2)), 1.0) for i in range(5)]), g, mat('rust'), tris=2600); A.add('b', U(skull(g, (.12, -.12, .22), 1), *[cone(g, (.2 * np.cos(q), .2 * np.sin(q), .1), (-.1 * np.cos(q * 2), .25 * np.sin(q), .12), .015, .015) for q in (0, 1, 2, 4)]), g, mat('bone'), tris=1200)
@P('chains', 256, 3, 0, el=85)
def _(A): g = Grid((-.3, -.08, -2.2), (.3, .08, .1), .0095); A.add('c', U(*[torus(g, (x, 0, -.09 * i), .045, .0125, rot(90, 0, 90 * (i % 2)), .7) for x, n in ((-.2, 22), (.0, 14), (.2, 19)) for i in range(n)], torus(g, (-.2, 0, -2.04), .09, .018, rot(90)), box(g, (0, 0, .05), (.28, .04, .03), .01)), g, mat('rust'), tris=3000)
@P('candles', 256, 1.2, .12)
def _(A): g = Grid((-.24, -.24, 0), (.24, .24, .42), .0058); R = [(0, 0, .34, .042), (.09, .05, .22, .036), (-.08, .07, .26, .034), (-.05, -.1, .15, .038), (.1, -.08, .12, .034)]; A.add('c', U(ell(g, (0, 0, .0), (.21, .2, .025)), *[np.maximum(cyl(g, (x, y, h / 2), r, h / 2, .008), -sphere(g, (x, y, h + .012), .024)) for x, y, h, r in R], *[cone(g, (x + r, y, h * .9), (x + r, y, h * .4), .009, .013) for x, y, h, r in R], k=.02), g, mat('skin', c1='6e5c42', c2='a89470'), tris=1100)
@P('crystals', 512, 2.6, .5, True)
def _(A):
    g = Grid((-.6, -.6, 0), (.6, .6, 1.5), .0115); R = np.random.default_rng(3); d = None
    for i in range(9):
        q = i * 2.4; r = .06 * i ** .8; L = (1.35 - .13 * i) * R.uniform(.8, 1); ax = a_((np.cos(q) * .1 * i ** .7, np.sin(q) * .1 * i ** .7, 1.0)); M = look(ax); p = g.xf((r * np.cos(q), r * np.sin(q), 0), M); an = np.arctan2(p.x, p.y); h = np.cos(((an + np.pi / 6) % (np.pi / 3)) - np.pi / 6) * np.sqrt(p.x ** 2 + p.y ** 2); w = .10 * (1.1 - i * .06); c = np.maximum(np.maximum(h - w, -p.z - .1), (h + (p.z - L) * .45) * .9 - .0); d = c if d is None else np.minimum(d, c)
    A.add('c', np.maximum(d, -g.z), g, mat('crystal', es=.6), tris=1300, smooth=0); A.add('b', smax(ell(g, (0, 0, 0), (.5, .5, .14)) + .05 * noise(g.x * 8, g.y * 8, g.z * 8), -g.z, .01), g, st('sanc'), tris=500)
@P('mushrooms', 512, 1.8, .25, True)
def _(A):
    g = Grid((-.42, -.42, 0), (.42, .42, .72), .0072); R = [(0, 0, .58, .17), (.18, .08, .36, .12), (-.17, .12, .42, .13), (-.1, -.19, .25, .10), (.14, -.16, .2, .08), (.28, -.05, .14, .06)]; A.add('s', U(*[path(g, [(x, y, 0), (x * 1.1, y * 1.1, h * .5), (x * 1.05, y * 1.05, h)], [r * .28, r * .18, r * .15], .02) for x, y, h, r in R]), g, mat('bone', c1='4a5048', c2='78806e'), tris=900); A.add('c', U(*[np.maximum(shell(ell(g, (x * 1.05, y * 1.05, h - r * .25), (r, r, r * .75)), -.02, 0), h - r * .3 - g.z) for x, y, h, r in R]), g, mat('demon', c1='10282a', c2='1e4a4c', w='4a9088'), tris=1600); A.add('g', U(*[np.maximum(ell(g, (x * 1.05, y * 1.05, h - r * .25), (r * .8, r * .8, r * .4)), h - r * .30 - g.z) for x, y, h, r in R]), g, mat('glow', e='30e0c0', c1='104840', c2='30a090'), tris=600)
@P('roots', 512, 3.4, .3)
def _(A):
    g = Grid((-1.0, -.6, -.1), (1.0, .6, 1.5), .0125); R = np.random.default_rng(2); d = None
    for i in range(9):
        x = R.uniform(-.6, .6); p = [(x * .3, .45, 1.45)]
        for k in range(1, 8): p.append((p[-1][0] + R.uniform(-.18, .18) + x * .12, .45 - .13 * max(0, k - 2) + R.uniform(-.05, .05), max(.03, 1.45 - .25 * k)))
        c = path(g, p, list(np.linspace(.055, .012, 8)), .02); d = c if d is None else smin(d, c, .02)
    A.add('r', d + .006 * np.sin(g.z * 50 + g.x * 30), g, mat('wood', c1='1c1610', c2='38301f'), tris=3000)
@P('spikes', 512, 3, .3)
def _(A): g = Grid((-.9, -.9, -.1), (.9, .9, .85), .0125); A.add('s', U(*[cone(g, (x, y, -.05), (x, y, .78), .05, .004) for x in np.linspace(-.7, .7, 5) for y in np.linspace(-.7, .7, 5)]), g, mat('rust', c1='2c2826', c2='54443a', m=1), tris=1500)
@P('spikebase', 512, 3, .1)
def _(A): g = Grid((-1, -1, -.06), (1, 1, .06), .0115); h = U(*[np.sqrt((g.x - x) ** 2 + (g.y - y) ** 2) - .075 for x in np.linspace(-.7, .7, 5) for y in np.linspace(-.7, .7, 5)]); A.add('b', np.maximum(np.maximum(box(g, (0, 0, 0), (.97, .97, .035), .01), -h), -9) + .004 * fbm(g, 12, 2), g, mat('rust', c1='1c1816', c2='362a22'), tris=1800)
@P('banner', 512, 3.6, 1.2, True, el=85)
def _(A):
    g = Grid((-.75, -.1, 2.1), (.75, .1, 2.4), .009); A.add('p', U(cone(g, (-.62, 0, 2.25), (.62, 0, 2.25), .02, .02), cone(g, (.62, 0, 2.25), (.74, 0, 2.25), .035, .003), cone(g, (-.62, 0, 2.25), (-.74, 0, 2.25), .035, .003)), g, go(), tris=400); cl = mat('cloth', c1='140a20', c2='2a1640')
    fn = lambda u, v: ((u - .5) * 1.05, -.02 + .03 * np.sin(u * 14 + v * 3) * v - .02 * np.sin(v * 5), 2.24 - 2.0 * v); v, f = sheet(fn, 60, 90, .01, lambda u, v: v < .93 - .5 * np.abs(u - .5) + .07 * noise(u * 14, u * 0, u * 0)); A.addm('c', v, f, cl, tris=1600)
    fn2 = lambda u, v: ((u - .5) * 1.05, -.034 + .03 * np.sin(u * 14 + v * 3) * v - .02 * np.sin(v * 5), 2.24 - 2.0 * v)
    def sy(u, v): x, y = (u - .5) * 1.05, (v - .42) * 2.0; r = np.hypot(x, y); return (np.abs(r - .30) < .022) | ((np.hypot(x - .07, y) > .20) & (np.hypot(x, y) < .22)) | ((np.abs(x) < .014) & (np.abs(y) < .6) & (r > .30))
    v, f = sheet(fn2, 130, 200, .006, sy); A.addm('s', v, f, mat('glow', e='7a30e0'), tris=2600)
@P('rack', 1024, 4, .8)
def _(A): g = Grid((-1.1, -.5, 0), (1.1, .5, 1.75), .0135); A.add('w', U(*[box(g, (x, y, .42), (.06, .06, .42), .01) for x in (-.9, .9) for y in (-.32, .32)], box(g, (0, 0, .86), (1.02, .42, .045), .01) + .008 * (np.abs(((g.y * 5) % 1) - .5) > .45), cone(g, (.92, -.45, 1.1), (.92, .45, 1.1), .08, .08), box(g, (.92, -.36, 1.0), (.04, .04, .16), .01), box(g, (.92, .36, 1.0), (.04, .04, .16), .01)), g, mat('wood', c1='20120c', c2='3c2418'), tris=1900); A.add('m', U(*[torus(g, (.80 - .09 * i, y, .93 + .015 * (i % 2)), .042, .011, rot(0 if i % 2 else 90), .7) for i in range(6) for y in (-.18, .18)], torus(g, (.25, -.18, .94), .08, .018), torus(g, (.25, .18, .94), .08, .018), torus(g, (-.7, 0, .95), .1, .02)), g, mat('rust'), tris=1500)
@P('shrine', 1024, 4.6, 1, True)
def _(A): g = Grid((-.7, -.7, 0), (.7, .7, 2.2), .0135); r = np.sqrt(g.x ** 2 + g.y ** 2); A.add('b', U(cyl(g, (0, 0, .1), .62, .1, .03), cyl(g, (0, 0, .3), .46, .12, .03), cyl(g, (0, 0, .75), .2, .4, .03), cyl(g, (0, 0, 1.18), .22, .1, .02, None, .42), k=.02) + .010 * fbm(g, 8, 3), g, st('sanc', c1='262230', c2='423c50'), tris=1600); A.add('t', U(torus(g, (0, 0, 1.28), .41, .03), *[path(g, [(.38 * np.cos(q), .38 * np.sin(q), 1.28), (.46 * np.cos(q), .46 * np.sin(q), 1.6), (.2 * np.cos(q), .2 * np.sin(q), 2.0)], [.035, .026, .004], .02) for q in (.5, 2.594, 4.689)]), g, go(), tris=1300); p = g.xf((0, 0, 1.62)); A.add('c', (np.abs(p.x) + np.abs(p.y) + np.abs(p.z) * .55 - .16) * .55, g, mat('glow', c1='402080', c2='a070ff', es=1), tris=200, smooth=0)
@P('tomb', 512, 3, .6)
def _(A): g = Grid((-.5, -.3, 0), (.5, .3, 1.45), .0115); sl = np.maximum(U(box(g, (0, 0, .55), (.38, .10, .6), .03), cyl(g, (0, 0, 1.05), .38, .10, .02, rot(90)), k=.02), -(ell(g, (.42, 0, 1.4), (.25, .3, .2)))); cr = np.maximum(np.minimum(np.maximum(np.abs(g.x) - .035, np.abs(g.z - .92) - .26), np.maximum(np.abs(g.z - 1.0) - .035, np.abs(g.x) - .18)), np.abs(g.y + .11) - .03); A.add('t', U(smin(sl, cr, .01), box(g, (0, 0, .08), (.46, .2, .09), .02), k=.01) + .012 * fbm(g, 9, 3), g, st('cata'), tris=1300)
@P('coin', 256, .5, 0, el=30)
def _(A): g = Grid((-.075, -.075, -.02), (.075, .075, .02), .0022); r = np.sqrt(g.x ** 2 + g.y ** 2); d = cyl(g, (0, 0, 0), .06, .007, .003); d = smax(d, -(np.sqrt((g.x - .045) ** 2 + g.y ** 2) - .028), .002); d = np.minimum(d, np.maximum(np.abs(r - .053) - .004, np.maximum(np.abs(g.z) - .0095, -(np.sqrt((g.x - .045) ** 2 + g.y ** 2) - .031)))); A.add('c', d, g, mat('gold'), tris=500)

R = {**PR}   # le armi sono in armi_geo.py e armi_paint.py
for t in TH:
    R[t + '_column'] = lambda t=t: column(t); R[t + '_arch'] = lambda t=t: arch(t); R[t + '_wall_low'] = lambda t=t: parapet(t); R[t + '_post'] = lambda t=t: post(t); R[t + '_stairs'] = lambda t=t: stairs(t)
    for v in 'abc': R[f'{t}_wall_{v}'] = lambda t=t, v=v: wall(t, v)
if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:]
    if args == ['list']: print('LIST ' + ' '.join(R))
    for n in args:
        for q in n.split(','):
            if q in R: R[q]()
