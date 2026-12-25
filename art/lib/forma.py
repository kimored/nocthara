"""Strumenti di scultura condivisi da ninja e mostri: campi di distanza -> mesh leggere con normali levigate, lembi di stoffa, ciocche, pesi.
Il modello in lavorazione tiene le sue ossa in Bn e le catene di stoffa in C."""
import sys, os, time, pickle
import numpy as np
from sdf import *
import qem
a_ = lambda *p: np.array(p, float)
nz = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)
VX = 1.35 if '--fast' in sys.argv else 1.0
Bn, C = {}, {}
G = lambda lo, hi, v: Grid(lo, hi, v * VX)
sm = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
np.seterr(over='ignore', under='ignore')
def cp(g, **k): q = Grid.__new__(Grid); q.__dict__.update(g.__dict__); q.__dict__.update(k); return q


def ch(n, par, p0, d, L, k=3, sag=0.):
    p = a_(*p0); d = nz(a_(*d))
    for i in range(k): q = p + nz(d + a_(0, 0, -sag * i)) * L; Bn[f'{n}_{i}'] = (par if i == 0 else f'{n}_{i-1}', tuple(p), tuple(q)); p = q
    C[n] = [f'{n}_{i}' for i in range(k)]


# ------------------------------------------------ pesi
def chain(names, root, soft=.35):
    def w(v):
        P = np.array([Bn[names[0]][1]] + [Bn[n][2] for n in names], float); best = np.full(len(v), 1e9); t = np.zeros(len(v))
        for i in range(len(P) - 1):
            d = P[i + 1] - P[i]; k = np.clip((v - P[i]) @ d / (d @ d), 0 if i else -1, 1); D = np.linalg.norm(v - P[i] - np.clip(k, 0, 1)[:, None] * d, axis=1); m = D < best; best = np.where(m, D, best); t = np.where(m, i + k, t)
        o = {root: np.clip(1 - (t - .02) / soft, 0, 1)}
        for i, n in enumerate(names): o[n] = np.clip(1 - np.abs(t - i - .5), 0, 1) * np.clip(t / soft, 0, 1) + (1e-3 if i == len(names) - 1 else 0)
        return o
    return w


def near(v, f, bs, tau=.022):
    D = []
    for b in bs: a, e = a_(*Bn[b][1]), a_(*Bn[b][2]); d = e - a; t = np.clip(((v - a) @ d) / (d @ d), 0, 1); D.append(np.linalg.norm(v - a - t[:, None] * d, axis=1))
    D = np.stack(D, 1); w = np.exp(-(D - D.min(1, keepdims=True)) / tau); e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); dg = np.bincount(e.ravel(), minlength=len(v))[:, None] + 1e-6
    for _ in range(3): s = np.stack([np.bincount(e[:, 0], w[e[:, 1], c], len(v)) + np.bincount(e[:, 1], w[e[:, 0], c], len(v)) for c in range(w.shape[1])], 1); w = .5 * w + .5 * s / dg
    return {b: w[:, i] for i, b in enumerate(bs)}


# ------------------------------------------------ pezzi
def fnorm(v, f):
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); N = np.zeros_like(v)
    for i in range(3):
        for c in range(3): N[:, c] += np.bincount(f[:, i], n[:, c], len(v))
    return nz(N)
tri = lambda q: np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]) if q.shape[1] == 4 else q


def hires(v, f, it=3):
    """Normali levigate e curvatura (1/m, positiva sugli spigoli) della scultura fitta: guidano pittura, china e lumeggiature."""
    N = fnorm(v, f); e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); dg = np.bincount(e.ravel(), minlength=len(v)) + 1e-6
    def avg(a): return (np.bincount(e[:, 0], a[e[:, 1]], len(v)) + np.bincount(e[:, 1], a[e[:, 0]], len(v))) / dg
    
    for _ in range(it): N = nz(.4 * N + .6 * np.stack([avg(N[:, c]) for c in range(3)], 1))
    d = v[e[:, 0]] - v[e[:, 1]]; k = ((N[e[:, 0]] - N[e[:, 1]]) * d).sum(1) / ((d * d).sum(1) + 1e-9); cv = (np.bincount(e[:, 0], k, len(v)) + np.bincount(e[:, 1], k, len(v))) / dg; 
    for _ in range(it): cv = .4 * cv + .6 * avg(cv)
    return N, cv


def punte(v, N, lo=.0025, w=.0075):
    """Spessore del contorno (0..1) che cala dove la forma e' sottile: le punte non fanno macchie nere. Spessore = distanza dal vertice opposto."""
    from scipy.spatial import cKDTree
    d, i = cKDTree(v).query(v, k=min(80, len(v))); op = np.einsum('ijk,ik->ij', N[i], N) < -.25; return np.clip((np.where(op.any(1), np.where(op, d, 9).min(1), 9) - lo) / w, .10, 1)


def part(n, grp, v, f, w, attr=None, uvk=1.0, N=None, hi=None, ow=None, uvc=None):
    v = np.asarray(v, float); f = np.asarray(f); f = tri(f); ok = (f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2]); f = f[ok]; uvc = None if uvc is None else uvc[ok].astype(F)
    if callable(w): w = w(v, f) if w.__code__.co_argcount > 1 else w(v)
    elif isinstance(w, str): w = {w: np.ones(len(v))}
    elif isinstance(w, tuple): w = near(v, f, *w)
    else: w = near(v, f, w)
    b = list(w); A = np.stack([w[x] for x in b], 1)
    if A.shape[1] > 4: A = np.where(A >= np.sort(A, 1)[:, -4][:, None], A, 0)
    A = A / (A.sum(1, keepdims=True) + 1e-9); at = np.zeros((len(v), 4)); 
    if attr is not None: at[:, :attr.shape[1]] = attr
    return dict(n=n, grp=grp, v=v.astype(F), f=f.astype(np.int32), wb=b, w=A.astype(F), attr=at.astype(F), uvk=uvk, N=(fnorm(v, f) if N is None else N).astype(F), hi=None if hi is None else [x.astype(F) for x in hi], ow=np.ones(len(v), F) if ow is None else np.asarray(ow, F), uvc=uvc)


def sculpt(d, g, tris, smooth=2, it=3):
    from scipy.spatial import cKDTree
    v, q = surface_nets(d, g)
    if not len(v): return None
    v = smooth_mesh(v, q, smooth).astype(float) if smooth else v.astype(float); f = tri(q); N, cv = hires(v, f, it); lv, lf = qem.simplify(v, f, tris) if len(f) > tris else (v, f); D, I = cKDTree(v).query(lv, k=4); w = 1 / (D + 1e-4); return lv.astype(float), lf, nz((N[I] * w[..., None]).sum(1)), (v, N, cv)


def sdf(n, grp, d, g, w, tris, uvk=1.0, smooth=2, it=3):
    r = sculpt(d, g, tris, smooth, it)
    if r is None: print('!! vuoto', n); return None
    return part(n, grp, r[0], r[1], w, None, uvk, r[2], r[3])


def both(L):
    """Scolpisce il lato sinistro e lo specchia a destra."""
    o = []
    for n, grp, d, g, w, t, uk, *k in L:
        r = sculpt(d, g, t, *(k or ()))
        if r is None: print('!! vuoto', n); continue
        for s, c in ((1, 'l'), (-1, 'r')):
            if n.endswith('>') and c == 'r': continue
            sw = lambda b: b[:-2] + '_' + c if b.endswith('_l') else b
            ww = sw(w) if isinstance(w, str) else ([sw(b) for b in w[0]], w[1]) if isinstance(w, tuple) else [sw(b) for b in w]; m = (s, 1, 1)
            o.append(part(n.strip('>') + '_' + c, grp, r[0] * m, r[1] if s > 0 else r[1][:, ::-1], ww, None, uk, r[2] * m, (r[3][0] * m, r[3][1] * m, r[3][2])))
    return o


uv4 = lambda u: np.concatenate([u[:, [0, 1, 2]], u[:, [0, 2, 3]]])   # angoli dei quadrilateri -> dei triangoli (stesso ordine di tri)
def slab(p, th, at, out=None):
    """Griglia parametrica (nu,nv,3) -> lamina chiusa di spessore th. attr[3] = 1 sul rovescio. out: direzione del dritto."""
    nu, nv = p.shape[:2]; N = nz(np.cross(np.gradient(p, axis=0), np.gradient(p, axis=1)))
    if out is not None and (N * out).sum(-1).mean() < 0: N = -N
    th = np.broadcast_to(np.asarray(th, float), (nu, nv))[..., None]; a = (p + N * th / 2).reshape(-1, 3); b = (p - N * th / 2).reshape(-1, 3); I = np.arange(nu * nv).reshape(nu, nv); M = nu * nv; q = np.stack([I[:-1, :-1], I[1:, :-1], I[1:, 1:], I[:-1, 1:]], -1).reshape(-1, 4)
    if (np.cross(a[q[:, 1]] - a[q[:, 0]], a[q[:, 2]] - a[q[:, 0]]) * N.reshape(-1, 3)[q[:, 0]]).sum() < 0: q = q[:, ::-1]
    E_ = np.concatenate([q[:, [0, 1]], q[:, [1, 2]], q[:, [2, 3]], q[:, [3, 0]]]); key = E_[:, 0].astype(np.int64) * M + E_[:, 1]; rk = E_[:, 1].astype(np.int64) * M + E_[:, 0]; bd = E_[~np.isin(key, rk)]
    e = np.stack([bd[:, 1], bd[:, 0], bd[:, 0] + M, bd[:, 1] + M], 1); A = np.concatenate([at, np.zeros((M, 4 - at.shape[1]))], 1); B = A.copy(); B[:, 3] = 1
    cs = lambda ax: np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=ax), axis=-1).mean(1 - ax))]); U, V = np.meshgrid(cs(0), cs(1), indexing='ij'); uv = np.stack([U, V], -1).reshape(-1, 2); bk = uv * (-1, 1) - (.01, 0); return np.concatenate([a, b]), np.concatenate([q, q[:, ::-1] + M, e]), np.concatenate([A, B]), uv4(np.concatenate([uv[q], bk[q[:, ::-1]], uv[e % M]]))


def merge(L):
    V, Q, A, U = [], [], [], []; k = 0
    for v, q, a, u in L: V.append(v); Q.append(tri(q) + k); A.append(a); U.append(u); k += len(v)
    return np.vstack(V), np.vstack(Q), np.vstack(A), np.concatenate(U)


# ------------------------------------------------ ciocche e lembi
def curve(P, n):
    P = np.array(P, float); Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); s = np.linspace(0, len(P) - 1, n); i = np.minimum(s.astype(int), len(P) - 2); f = (s - i)[:, None]; a, b, c, d = Q[i], Q[i + 1], Q[i + 2], Q[i + 3]
    return .5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f ** 2 + (3 * b - a - 3 * c + d) * f ** 3)


def tubo(P, R, m=8, nr=None, k=0., piatto=1., su=(0, 0, 1), chiuso=False):
    """Tubo lungo una curva, capi chiusi: (v, facce, attr, uv in metri). attr = (avanzamento, angolo -1..1, k, 0); piatto schiaccia la sezione lungo la normale."""
    c = curve(P, nr) if nr and len(P) > 2 else (np.linspace(a_(*P[0]), a_(*P[-1]), nr) if nr else np.array(P, float)); n = len(c); s = np.linspace(0, 1, n); R = np.interp(s, np.linspace(0, 1, len(R)), R); T = nz(np.gradient(c, axis=0))
    if chiuso: T[0] = T[-1] = nz(c[1] - c[-2])
    N = np.zeros_like(c); u = a_(*su); u = u if abs(T[0] @ u) < .95 else a_(0, 1, 0); N[0] = nz(u - T[0] * (u @ T[0]))
    for i in range(1, n): N[i] = nz(N[i - 1] - T[i] * (N[i - 1] @ T[i]))
    if chiuso: N[:] = nz(np.cross(c[0] - c[n // 4], c[0] - c[n // 2])); 
    B = np.cross(T, N); a = np.arange(m) / m * 2 * np.pi; v = c[:, None] + R[:, None, None] * (np.cos(a)[None, :, None] * N[:, None] * piatto + np.sin(a)[None, :, None] * B[:, None]); I = np.arange(n * m).reshape(n, m); at = np.stack([np.repeat(s, m), np.tile(np.sin(a), n), np.full(n * m, float(k)), np.zeros(n * m)], 1); S = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]); C_ = 2 * np.pi * R.mean() / m
    if chiuso: I[-1] = I[0]
    else: v = np.concatenate([c[:1][None] + 0 * v[:1], v, c[-1:][None] + 0 * v[:1]]); I = np.arange((n + 2) * m).reshape(n + 2, m); I[0] = I[0, 0]; I[-1] = I[-1, 0]; at = np.concatenate([at[:m] * (1, 0, 1, 1), at, at[-m:] * (1, 0, 1, 1)]); S = np.concatenate([[-R[0]], S, [S[-1] + R[-1]]])
    Q = np.roll(I, -1, 1); q = np.stack([I[:-1], Q[:-1], Q[1:], I[1:]], -1).reshape(-1, 4); j = np.arange(m); i = np.arange(len(I) - 1); g = lambda i, j: np.stack(np.broadcast_arrays((j * C_)[None], S[i][:, None]), -1); uq = np.stack([g(i, j), g(i, j + 1), g(i + 1, j + 1), g(i + 1, j)], 2).reshape(-1, 4, 2); return v.reshape(-1, 3), q, at, uv4(uq)


def tornio(c, ax, prof, m=9, k=0.):
    """Solido di rivoluzione: prof = [(raggio, quota)...] lungo ax dal punto c. attr = (avanzamento, angolo, k, 0)."""
    R_ = look(ax); prof = np.array(prof, float); n = len(prof); a = np.arange(m) / m * 2 * np.pi; v = a_(*c) + prof[:, None, :1] * (np.cos(a)[None, :, None] * R_[:, 0] + np.sin(a)[None, :, None] * R_[:, 1]) + prof[:, None, 1:] * R_[:, 2]; I = np.arange(n * m).reshape(n, m); at = np.stack([np.repeat(np.linspace(0, 1, n), m), np.tile(np.sin(a), n), np.full(n * m, float(k)), np.zeros(n * m)], 1)
    if prof[0, 0] < 1e-4: I[0] = I[0, 0]
    if prof[-1, 0] < 1e-4: I[-1] = I[-1, 0]
    S = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(prof, axis=0), axis=1))]); C_ = 2 * np.pi * max(prof[:, 0].mean(), .002) / m; Q = np.roll(I, -1, 1); q = np.stack([I[:-1], Q[:-1], Q[1:], I[1:]], -1).reshape(-1, 4); j = np.arange(m); i = np.arange(n - 1); g = lambda i, j: np.stack(np.broadcast_arrays((j * C_)[None], S[i][:, None]), -1); uq = np.stack([g(i, j), g(i, j + 1), g(i + 1, j + 1), g(i + 1, j)], 2).reshape(-1, 4, 2)
    if (prof[:, 0] * np.roll(prof[:, 1], -1) - np.roll(prof[:, 0], -1) * prof[:, 1]).sum() < 0:   # profilo scritto dall'alto in basso: le facce vanno girate in fuori
        q, uq = q[:, ::-1], uq[:, ::-1]
        if os.environ.get('GIRI'): print('~~ tornio girato', len(prof), m, k)
    return v.reshape(-1, 3), q, at, uv4(uq)


def specchia(p):
    """Copia speculare di un pezzo sinistro."""
    q = dict(p); sw = lambda b: b[:-2] + ('_r' if b.endswith('_l') else '_l') if b[-2:] in ('_l', '_r') else b; m = np.array((-1, 1, 1), F); q['n'] = sw(p['n']); q['v'] = p['v'] * m; q['N'] = p['N'] * m; q['f'] = p['f'][:, ::-1]; q['wb'] = [sw(b) for b in p['wb']]; q['uvc'] = None if p['uvc'] is None else p['uvc'][:, ::-1]; q['hi'] = None if p['hi'] is None else [p['hi'][0] * m, p['hi'][1] * m, p['hi'][2]]; return q


def pezzi(n, grp, L, w, uvk=1.):
    """Piu' tubi e lamine in un pezzo solo, ognuno con la sua isola di texture."""
    x = 0; O = []
    for v, q, a, u in L: u = u - u.reshape(-1, 2).min(0); O.append((v, q, a, u + (x, 0))); x += u[..., 0].max() + .004
    v, q, a, u = merge(O); return part(n, grp, v, q, w, a, uvk, uvc=u)


PRF = {  # profilo di larghezza lungo la ciocca
    'cap': lambda s: (.72 + .28 * np.sin(np.clip(s / .25, 0, 1) * np.pi / 2)) * (1 - .62 * s ** 1.15),
    'bang': lambda s: (.30 + .70 * np.sin(np.clip(s / .34, 0, 1) * np.pi / 2)) * np.clip((1 - s) / .60, 0, 1) ** .80,
    'tail': lambda s: (.42 + .58 * np.sin(np.clip(s / .42, 0, 1) * np.pi / 2)) * np.clip((1 - s) / .58, 0, 1) ** .88,
    'nape': lambda s: np.clip((1 - s) / .85, 0, 1) ** .7}
def lock(P, w, t, out, prof='bang', nr=17, kind=0, tw=0.):
    """Ciocca: sezione lenticolare a otto lati, si assottiglia in punta. attr = (avanzamento, traverso, tipo+caso, sotto)."""
    c = curve(P, nr); T = nz(np.gradient(c, axis=0)); o = nz(c - out[1]) if out[0] == 'c' else np.broadcast_to(out[1], c.shape); N = nz(o - T * (o * T).sum(1, keepdims=True)); B = np.cross(N, T); s = np.linspace(0, 1, nr); k = PRF[prof](s)
    if tw: a = (tw * s)[:, None]; N, B = N * np.cos(a) + B * np.sin(a), B * np.cos(a) - N * np.sin(a)
    X = a_(-1, -.70, -.25, .25, .70, 1, .5, -.5); Y = a_(0, .62, .96, .96, .62, 0, -.45, -.45); m = 8; v = c[:, None] + B[:, None] * (X[None] * w * k[:, None])[..., None] + N[:, None] * (Y[None] * t * k[:, None] ** .8)[..., None]
    I = np.arange(nr * m).reshape(nr, m)
    if k[-1] < .02: I[-1] = I[-1, 2]
    Q = np.roll(I, -1, 1); q = np.stack([I[:-1], Q[:-1], Q[1:], I[1:]], -1).reshape(-1, 4); at = np.stack([np.repeat(s, m), np.tile(X, nr), np.full(nr * m, kind + .0), np.tile((Y < -.1) * 1., nr)], 1); S = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]); sx = np.stack([X * w, Y * t], 1); U = np.concatenate([[0], np.cumsum(np.linalg.norm(np.roll(sx, -1, 0) - sx, axis=1))]); g = lambda i, j: np.stack(np.broadcast_arrays(U[j][None], S[i][:, None]), -1); i0, i1, j0, j1 = np.arange(nr - 1), np.arange(1, nr), np.arange(m), np.arange(1, m + 1); uq = np.stack([g(i0, j0), g(i0, j1), g(i1, j1), g(i1, j0)], 2).reshape(-1, 4, 2); return v.reshape(-1, 3), q[:, ::-1], at, uv4(uq[:, ::-1])


def locks(n, L, w, uvk, seed=1):
    R = np.random.default_rng(seed); O = []
    for a in L: v, q, at, u = lock(**a); at[:, 2] += .05 + .9 * R.random(); O.append((v, q, at, u))
    v, q, at, u = merge(O); s = at[:, 0]; return part(n, 'head', v, q, w, at, uvk, uvc=u, ow=.12 + .88 * np.clip((1 - s) / .45, 0, 1) ** .8)


def strip(n, grp, bn, par, w0, w1, hem, nu=11, nv=18, thick=.007, off=(0, 0, 0), fold=.014, nf=2.5, curl=0., ph=0., uvk=1.0, wp=1.0, side=0.):
    """Lembo di stoffa lungo una catena d'ossa. hem = lunghezza relativa per colonna (taglio a lama). attr = (u, metri dall'orlo, avanzamento, rovescio)."""
    P = np.array([Bn[bn[0]][1]] + [Bn[b][2] for b in bn], float) + off; m = len(P) - 1; D = np.linalg.norm(np.diff(P, axis=0), axis=1).sum(); nr = nz(a_(P[0][0] + side, P[0][1] - .01, 0)); tg = np.cross(a_(0, 0, 1), nr); u, s = np.meshgrid(np.linspace(-1, 1, nu), np.linspace(0, 1, nv), indexing='ij')
    x = np.linspace(0, 1, len(hem)); ln = np.interp(np.linspace(0, 1, nu), x, hem)[:, None]; v = s * (1 + (ln - 1) * s ** 1.5); c = curve(P, 200)[np.clip((v * 199), 0, 199).astype(int)] + (np.maximum(v - 1, 0) * D)[..., None] * nz(P[-1] - P[-2]); wd = w0 + (w1 - w0) * np.clip(v, 0, 1.2) ** wp
    f = fold * (.22 + v) * np.sin(u * np.pi * nf * .5 + ph + .8 * v) - curl * u * u; p = c + tg * (u * wd)[..., None] + nr * f[..., None]; e = np.cumsum(np.linalg.norm(np.diff(p, axis=1, prepend=p[:, :1]), axis=-1), 1); e = e[:, -1:] - e
    v_, q_, a_t, uu = slab(p, thick, np.stack([u.ravel(), e.ravel(), v.ravel()], 1), nr); return part(n, grp, v_, q_, chain(bn, par), a_t, uvk, uvc=uu, ow=.35 + .65 * np.clip(np.minimum(a_t[:, 1], (1 - np.abs(a_t[:, 0])) * w1 + .012) / .05, 0, 1))


def crease(q, w, amp, sharp=.16): return amp * np.where(q < 0, np.exp(q / w), np.exp(-q / (w * sharp)))   # piega: solco netto da un lato, sfumato dall'altro
