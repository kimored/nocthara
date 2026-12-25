"""Lame della luna: i sei pugnali del ninja. Forma da campi di distanza, colore = illustrazione piatta proiettata sui due lati.
Scrive game/assets/weapons/daggerN.glb + _col/_emi e art/cache/lama_N.png (illustrazione con alfa, per le icone). Uso: lame.py [n ...]"""
import sys, os, json, struct, time; H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, 'lib'))
import numpy as np; from sdf import *; from presa import *; from forma import punte; import qem; from PIL import Image; from multiprocessing import Pool
OUT_ = os.path.join(H_, '..', 'game', 'assets', 'weapons'); CA = os.path.join(H_, 'cache'); np.seterr(all='ignore')
hx = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], F); st = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); mix = lambda a, b, t: a + (b - a) * t
INK = hx('0a0514')
# lunghezza, larghezza, curva, denti sul dorso, foro, crepa, rune, acciaio (luce base ombra), metallo guardia (luce base ombra), impugnatura (base filo), bagliore
T = {1: dict(L=.36, w=.024, cur=.17, barb=0, hole=0, crack=0, rune=0, R=.040, st='c9cce0 7a7d98 3c3d56', gu='8d8a9c 55536a 2a283a', gr='4a2f3a 8a6a78', em=None),
     2: dict(L=.39, w=.026, cur=.21, barb=0, hole=1, crack=0, rune=0, R=.046, st='dfe3fb 868bb4 3e4066', gu='b9bde0 63668f 2f3052', gr='2a2450 6a5cc0', em='9a6bff'),
     3: dict(L=.42, w=.028, cur=.24, barb=1, hole=1, crack=0, rune=4, R=.052, st='e6f0ff 7f97cc 34406e', gu='e8ecff 8a92c4 3e4474', gr='1c2a56 5a80e0', em='5fa0ff'),
     4: dict(L=.45, w=.031, cur=.28, barb=1, hole=1, crack=1, rune=5, R=.058, st='efeaff 6d5fa8 2a2150', gu='dcd6ff 6f62b0 2f2458', gr='2c1650 9a5ce0', em='bb6cff'),
     5: dict(L=.48, w=.034, cur=.31, barb=2, hole=1, crack=1, rune=6, R=.064, st='fff2dc a08478 46303c', gu='ffe6b4 c08a4c 5a3428', gr='40201c c8803c', em='ffb03a'),
     6: dict(L=.51, w=.037, cur=.34, barb=3, hole=1, crack=1, rune=7, R=.070, st='ffe2e6 6a3a52 26101f', gu='ffb8bc 8c2c40 3c0f20', gr='1c0a14 c23048', em='ff3a4c')}


def lama(x, y, P):
    """Campi 2D condivisi da scultura e disegno (metri)."""
    L, w = P['L'], P['w']; yb = -(y + .075); u = np.clip(yb / L, 0, 1); cx = P['cur'] * L * (u ** 2 - .24 * np.sin(u * np.pi)); ww = w * (.60 + .66 * np.maximum(np.sin(np.clip(u * .93 + .03, 0, 1) * np.pi), 0) ** 1.1) * np.clip((1 - u) / .55, 0, 1) ** .72 * (1 - .40 * np.exp(-((u - .05) / .035) ** 2)) + 1e-4
    q = x - cx + ww * .22; e = q / ww; sp = ww.copy()
    for i in range(P['barb']): a = .40 + .17 * i; sp = sp + w * (.78 - .10 * i) * np.clip((u - a + .15) / .15, 0, 1) ** 2.6 * np.clip((a + .012 - u) / .012, 0, 1)
    d = np.maximum(np.where(q > 0, q - ww, -q - sp) * .80, np.maximum(-yb, yb - L)); zz = .0085 * (np.abs(((x * 62 + .2) % 1) * 2 - 1) - .5) + .0040 * (np.abs(((x * 171 + .6) % 1) * 2 - 1) - .5); ck = np.abs(yb - .60 * L - .75 * q - zz) if P['crack'] else np.full_like(x, 9.)
    if P['hole']: hx_, hy = x - np.interp(.175, [0, 1], [0, 0]) - P['cur'] * L * (.175 ** 2 - .24 * np.sin(.175 * np.pi)) + w * .26, yb - .175 * L; ho = np.maximum(np.hypot(hx_, hy) - w * .50, w * .42 - np.hypot(hx_ - w * .22, hy + w * .10))
    else: ho = np.full_like(x, 9.)
    return dict(d=np.maximum(d, -ho), u=u, e=e, ww=ww, q=q, yb=yb, ck=ck, ho=ho, cx=cx)


def guardia(x, y, P):
    R = P['R']; yg = y + .076 + R * .52; r = np.hypot(x, yg); lun = np.maximum(r - R, R * .80 - np.hypot(x, yg + R * .34)); core = np.hypot(x, (y + .072) * 1.15) - .0190; pm = np.abs(np.hypot(x - ANE[0], y - ANE[1]) - ANR) - ANT; col = np.hypot(x - grx(MAN[1]) + .0006, (y - MAN[1] + .0035) * 1.3) - .0135; return lun, core, pm, col


def costruisci(n):
    t0 = time.time(); P = T[n]; L = P['L']; R = P['R']; xm = max(P['cur'] * L * 1.0 + .05, R + .02); lo, hi = (-max(R + .015, P['w'] * 2.4), -.075 - L - .012, -.022), (xm, ANE[1] + ANR + ANT + .010, .022); g = Grid(lo, hi, .0019); q = lama(g.x, g.y, P); e = q['e']; th = .0074 * (1 - .50 * q['u']); az = np.abs(g.z)
    b = th * np.where(e > .22, np.clip((1.04 - e) / .82, 0, 1), np.where(e < -.72, np.clip((e + 1.9) / 1.18, .45, 1), 1)); fu = np.maximum(np.abs(e + .30) - .17, np.abs(q['u'] - .38) - .24); d = np.maximum(q['d'], az - b); d = smax(d, -np.maximum(fu * q['ww'], .0042 - az), .001); d = np.maximum(d, .0019 - q['ck'])
    if P['crack']: d = np.minimum(d, np.maximum(np.maximum(q['d'] + .0025, az - .0016), q['ck'] - .004))
    lu, co, pm, cl = guardia(g.x, g.y, P); d = np.minimum(d, smax(lu, az - .0070 + .10 * np.maximum(lu + .008, 0), .002)); d = np.minimum(d, np.hypot(np.maximum(co + .019, 0), g.z * 1.5) - .0190); d = np.minimum(d, np.hypot(pm + ANT, g.z) - ANT); d = np.minimum(d, np.hypot(cl + .0135, g.z) - .0130)
    gx = g.x - grx(g.y); wr = np.abs(((g.y * 62 + np.sign(g.z) * gx * 26) % 1) - .5); d = np.minimum(d, np.maximum(np.hypot(gx, g.z * 1.12) - .0142 + .0022 * wr, np.maximum(MAN[0] - g.y, g.y - MAN[1]))); v, f = surface_nets(d, g); v = smooth_mesh(v, f, 1).astype(float); f = np.concatenate([f[:, [0, 1, 2]], f[:, [0, 2, 3]]]); v, f = qem.simplify(v, f, 3600); v = np.asarray(v, float)
    N = np.zeros_like(v); fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for i in range(3):
        for c in range(3): N[:, c] += np.bincount(f[:, i], fn[:, c], len(v))
    N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12; x0, x1, y0, y1 = lo[0], hi[0], lo[1], hi[1]; H = 2048; Wd = 1024; uv = np.stack([(v[:, 0] - x0) / (x1 - x0), (v[:, 1] - y0) / (y1 - y0)], 1); ow = 1 - .85 * np.clip((-(v[:, 1] + .075) / L - .80) / .2, 0, 1); ow = np.where(v[:, 1] > -.115, np.minimum(ow, punte(v, N)), ow); glb(os.path.join(OUT_, f'dagger{n}.glb'), v, N, uv, f, ow, f'dagger{n}')
    S = 2; X, Y = np.meshgrid(x0 + (np.arange(Wd * S) + .5) / (Wd * S) * (x1 - x0), y0 + (np.arange(H * S) + .5) / (H * S) * (y1 - y0)); ql = lama(X, Y, P); ac = (np.minimum(ql['d'], np.minimum.reduce(guardia(X, Y, P))) < .003) | ((np.abs(X - grx(Y)) < .018) & (Y > MAN[0] - .006) & (Y < MAN[1] + .004)); cc, ee, aa = dipingi(X[ac].astype(F), Y[ac].astype(F), P, n); c = np.tile(INK, X.shape + (1,)); em = np.zeros(X.shape, F); al = np.zeros(X.shape, F); c[ac] = cc; em[ac] = ee; al[ac] = aa; bx = lambda a: a.reshape(H, S, Wd, S, -1).mean((1, 3)); c, em, al = bx(c), bx(em[..., None])[..., 0], bx(al[..., None])[..., 0]
    Image.fromarray((np.clip(c, 0, 1) * 255 + .5).astype('u1')).save(os.path.join(OUT_, f'dagger{n}_col.png'), compress_level=4); E = np.zeros((H, Wd, 3), 'u1'); E[..., 0] = np.clip(em, 0, 1) * 255; Image.fromarray(E).resize((512, 1024), Image.BOX).save(os.path.join(OUT_, f'dagger{n}_emi.png'))

    np.savez(os.path.join(CA, f'lama_{n}.npz'), c=(np.clip(c, 0, 1) * 255).astype('u1'), a=(np.clip(al, 0, 1) * 255).astype('u1'), e=(np.clip(em, 0, 1) * 255).astype('u1'), box=(x0, x1, y0, y1)); return n, len(f), time.time() - t0


def dipingi(x, y, P, n):
    pal = lambda k: [hx(c) for c in P[k].split()]; z0 = np.zeros_like(x); C = np.tile(INK, x.shape + (1,)); em = np.zeros_like(x); al = np.zeros_like(x, bool); G_ = hx(P['em']) if P['em'] else None; px = .0009
    def put(m, c, k=1.): nonlocal C; m = np.asarray(m, F) * k; C = C * (1 - m[..., None]) + np.asarray(c, F) * m[..., None]
    def ink(d, w, m=True, k=1.): put(np.where(m, 1 - st(np.abs(d), w * .5, w), 0), INK, k)
    # impugnatura a treccia
    gx = x - grx(y); m = (np.abs(gx) < .0150) & (y > MAN[0] - .001) & (y < MAN[1] + .001); al |= m; b_, f_ = pal('gr'); sh = np.clip(.5 - gx / .028 * .7, 0, 1); a1 = (y * 62 + gx * 26) % 1; a2 = (y * 62 - gx * 26) % 1; put(m, b_ * .55); w1, w2 = np.abs(a1 - .5) < .30, np.abs(a2 - .5) < .30; top = ((np.floor(y * 62 + gx * 26) + np.floor(y * 62 - gx * 26)) % 2) == 0
    put(m & w1, b_ * (1.1 + .5 * (sh > .62))[..., None]); put(m & w2 & (top | ~w1), b_ * (1.45 + .5 * (sh > .62))[..., None]); ink((np.abs(a1 - .5) - .30) / 62, .0010, m & ~(w2 & top)); ink((np.abs(a2 - .5) - .30) / 62, .0010, m & (top | ~w1)); put(m & w2 & (np.abs(a2 - .40) < .045) & (sh > .55), f_); put(m & ~w1 & ~w2, f_, .8); put(m & (gx > .0075), INK, .50)
    lu, co, pm, cl = guardia(x, y, P); gl, gb, gs = pal('gu')
    def metal(d, m, dirx=1.):
        nonlocal al; al |= m; r = noise(x * 60, y * 60, z0, 4); put(m, gb); put(m & (d > -.0045 + .0012 * r) & (x * dirx > 0), gs); put(m & (d < -.0030) & (d > -.0062 - .001 * r) & (x * dirx < .004), gl)
    metal(pm, pm < 0); ink(pm, .0011, pm < 0, .85); metal(cl, cl < 0); ink(cl, .0014, cl < 0)
    # lama
    q = lama(x, y, P); e, u, ww, yb = q['e'], q['u'], q['ww'], q['yb']; m = q['d'] < 0; al |= m & (q['ck'] > .0016); hl, hb, hs = pal('st'); bt = noise(e * 7, u * 3.2, z0 + n, 5) * .6 + noise(e * 17, u * 6, z0 + n, 6) * .4; bev = .22 + .05 * np.sin(u * 5)
    put(m, mix(hb, hs, st(-e + .28 * bt, -.12, -.02)[..., None])); put(m & (e < -.10) & (bt > .30), mix(hb, hs, .45)); dg = (u * 5.2 + e * .55 + n * .17) % 1; put(m & (e > bev), mix(hb, hl, .62)); put(m & (e > bev) & (dg + .10 * bt < .30), hl); put(m & (e > bev) & (dg + .10 * bt > .72), mix(hb, hl, .25)); put(m & (e < bev) & (e > -.10) & (np.abs(dg - .16 + .06 * bt) < .10), mix(hb, hl, .55))
    fu = np.maximum(np.abs(e + .30) - .17, (np.abs(u - .38) - .24) * 3); put(m & (fu < 0), hs * .62); put(m & (np.abs(e + .30 - .165) < .035) & (fu < .05) & (np.abs(u - .38) < .23), hl, .8); put(m & (e < -.80 - .1 * bt), mix(hb, hl, .40)); put(m & (e > .80) & (e < .95), hl, .9)
    if G_ is not None:
        put(m, G_, .60 * st(e + .06 * bt, .55, 1.02)); k = m & (e > .955 - .0006 / ww); put(k, mix(G_, hx('ffffff'), .55)); em = np.maximum(em, k * 1. + (m & ~k) * .40 * st(e, .60, 1.0))
    ink((e - bev) * ww, .0010 + .0003 * bt, m & (u > .02) & (u < .97)); ink(fu * ww, .0011, m & (np.abs(u - .38) < .26)); cr = noise(x * 95 + y * 40, y * 26 - x * 30, z0 + n, 8); put(m & (np.abs(cr - .46) < .018) & (e < .7), hs * .5); put(m & (np.abs(cr + .47) < .014) & (e < .5), hl)
    if P['rune']:   # segni incisi, accesi
        ce = .062 * P['L']; k = np.floor((yb - .16 * P['L']) / ce); fy = ((yb - .16 * P['L']) / ce - k - .5) * ce; fx = (e + .30) * ww; rn = (k >= 0) & (k < P['rune']) & m; h = lambda s_: (np.sin(k * 37.7 + s_ * 91.3 + n) * 4375.5) % 1; g_ = np.minimum(np.maximum(np.abs(fx) - .0008, np.abs(fy) - ce * .34), np.maximum(np.abs(np.abs(fx - (h(1) - .5) * .002) - .0028) - .0008, np.abs(fy - (h(2) - .5) * .01) - ce * .16)); g_ = np.minimum(g_, np.maximum(np.abs(fy - fx * np.where(h(3) > .5, 1.1, -1.1) - (h(4) - .5) * .012) - .0009, np.abs(fx) - .0036)); r_ = rn & (g_ < 0); put(rn & (g_ < .0022), G_, .35); put(r_, mix(G_, hx('ffffff'), .45)); em = np.maximum(em, r_ * 1. + (rn & (g_ < .0022)) * .25)
    if P['crack']: k = (q['d'] < -.0002) & (q['ck'] < .0042); al |= k; put((q['d'] < 0) & (q['ck'] < .0100), G_, .35); put(k, G_); put(k & (q['ck'] < .0014), 'x' and hx('ffffff'), .85); em = np.maximum(em, k * 1.); ink(q['ck'] - .0046, .0010, q['d'] < 0)
    ink(q['ho'], .0016, q['d'] < .002); ink(np.minimum(q['d'], 0), .0014, m & ((e < .5) | (G_ is None)))
    if n == 1: put(m & (e > .93), hl)
    # guardia a falce e gemma lunare
    metal(lu, lu < 0); w = (lu < 0) & (np.abs(x) > .012); put(w & (np.abs(lu + .0040) < .0006), INK, .7); ink(lu, .0014, lu < 0); m = co < 0; metal(co, m); ink(co, .0016, m)
    if G_ is not None: r = np.hypot(x, y + .072); g1 = r < .0112; put(g1, G_ * .45); put(g1 & (np.hypot(x - .0032, y + .0705) > .0098), mix(G_, hx('ffffff'), .35)); put(g1 & (np.hypot(x + .0036, y + .0688) < .0022), hx('ffffff')); em = np.maximum(em, g1 * .55); ink(r - .0114, .0014)
    else: r = np.hypot(x, y + .072); put(r < .0095, gs); put((r < .0095) & (np.hypot(x - .003, y + .0705) > .0082), gl); ink(r - .0098, .0012)
    return C, em, al


def glb(path, v, N, uv, f, ow, name):
    """GLB minimo: assi Blender (x, y, z) -> glTF (x, z, -y)."""
    ax = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1).astype('<f4'); P_, N_ = ax(v), ax(N); U_ = uv.astype('<f4'); C_ = np.ones((len(v), 4), '<f4'); C_[:, :3] = np.clip(ow, 0, 1)[:, None]; I_ = f.astype('<u4').ravel(); B = [P_.tobytes(), N_.tobytes(), U_.tobytes(), C_.tobytes(), I_.tobytes()]; off = np.cumsum([0] + [len(b) for b in B]); n = len(v)
    J = dict(asset=dict(version='2.0', generator='nocthara'), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(mesh=0, name=name)], meshes=[dict(name=name, primitives=[dict(attributes=dict(POSITION=0, NORMAL=1, TEXCOORD_0=2, COLOR_0=3), indices=4)])], buffers=[dict(byteLength=int(off[-1]))], bufferViews=[dict(buffer=0, byteOffset=int(off[i]), byteLength=len(b), target=34963 if i == 4 else 34962) for i, b in enumerate(B)],
             accessors=[dict(bufferView=0, componentType=5126, count=n, type='VEC3', min=P_.min(0).tolist(), max=P_.max(0).tolist()), dict(bufferView=1, componentType=5126, count=n, type='VEC3'), dict(bufferView=2, componentType=5126, count=n, type='VEC2'), dict(bufferView=3, componentType=5126, count=n, type='VEC4'), dict(bufferView=4, componentType=5125, count=len(I_), type='SCALAR')])
    j = json.dumps(J, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4); b = b''.join(B); b += b'\0' * (-len(b) % 4); open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(j) + len(b)) + struct.pack('<I4s', len(j), b'JSON') + j + struct.pack('<I4s', len(b), b'BIN\0') + b)


if __name__ == '__main__':
    ids = [int(a) for a in sys.argv[1:] if a.isdigit()] or list(T)
    with Pool(min(6, len(ids))) as p:
        for n, k, dt in p.imap_unordered(costruisci, ids): print(f'dagger{n} {k} tri {dt:.1f}s')
    W = 330; o = Image.new('RGB', (W * len(ids), 660), (61, 76, 107))   # tavola di controllo
    for i, n in enumerate(ids): D = np.load(os.path.join(CA, f'lama_{n}.npz')); x0, x1, y0, y1 = D['box']; im = Image.fromarray(np.dstack([D['c'], D['a']])).resize((int(900 * (x1 - x0)), int(900 * (y1 - y0))), Image.LANCZOS); o.paste(im, (i * W + 20, 10), im)
    o.save(os.path.join(H_, '..', 'shots', 'lame.png'))
