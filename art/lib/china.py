"""Pittura a inchiostro condivisa da ninja e mostri: quattro toni per materiale, pennello asciutto, china nei solchi scolpiti, tagli di luce.
Legge cache/<nome>_uv.npz (texel) e cache/<nome>_geo.pkl (scultura fitta), scrive <nome>_col/emi.png. Ogni modello porta il suo modulo con PAL e paint(texel)."""
import sys, os, time, pickle, importlib
import numpy as np, numba as nb
from sdf import *; from forma import a_, nz, cp
from PIL import Image; from multiprocessing import Pool; from multiprocessing.pool import ThreadPool; from scipy.ndimage import distance_transform_edt as edt, zoom, gaussian_filter as gf; from scipy.spatial import cKDTree
ART = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')); CA = os.path.join(ART, 'cache'); O = os.path.join(ART, '..', 'game', 'assets', 'chars')
hx = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], F); st = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); tri = lambda x: np.abs((x % 1) * 2 - 1); mix = lambda a, b, t: a + (b - a) * t
INK = hx('0a0514'); MOON = hx('dfe4ff')
PAL = {}          # materiale -> luce, base, ombra, profonda (il primo e' quello di partenza)
TESTA = [np.zeros(3), 1.0]   # centro e scala della testa: Tx.L sono le coordinate locali del volto


@nb.njit(cache=True)
def overlap(uv, p, idx, N, K):
    I = np.full((N, N), -1, np.int32); V = np.zeros((N, N, 3), np.float32); o = np.zeros(K, np.int64)
    for t in range(len(uv)):
        x = uv[t, :, 0] * N - .5; y = uv[t, :, 1] * N - .5; d = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
        if abs(d) < 1e-9: continue
        for j in range(max(0, int(np.floor(y.min()))), min(N - 1, int(np.ceil(y.max()))) + 1):
            for i in range(max(0, int(np.floor(x.min()))), min(N - 1, int(np.ceil(x.max()))) + 1):
                b = ((i - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (j - y[0])) / d; c = ((x[1] - x[0]) * (j - y[0]) - (i - x[0]) * (y[1] - y[0])) / d; w = 1 - b - c
                if w < .02 or b < .02 or c < .02: continue
                q = p[t, 0] * w + p[t, 1] * b + p[t, 2] * c
                if I[j, i] >= 0 and (I[j, i] != idx[t] or np.abs(q - V[j, i]).sum() > .006): o[idx[t]] += 1
                I[j, i] = idx[t]; V[j, i] = q
    return o


@nb.njit(cache=True)
def rast(uv, p, n, a, idx, N):
    I = np.full((N, N), -1, np.int16); V = np.zeros((N, N, 11), np.float32)
    for t in range(len(uv)):
        x = uv[t, :, 0] * N - .5; y = uv[t, :, 1] * N - .5; d = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
        if abs(d) < 1e-9: continue
        for j in range(max(0, int(np.floor(y.min()))), min(N - 1, int(np.ceil(y.max()))) + 1):
            for i in range(max(0, int(np.floor(x.min()))), min(N - 1, int(np.ceil(x.max()))) + 1):
                b = ((i - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (j - y[0])) / d; c = ((x[1] - x[0]) * (j - y[0]) - (i - x[0]) * (y[1] - y[0])) / d; w = 1 - b - c
                if w < -.002 or b < -.002 or c < -.002: continue
                I[j, i] = idx[t]
                for k in range(3): V[j, i, k] = p[t, 0, k] * w + p[t, 1, k] * b + p[t, 2, k] * c; V[j, i, 3 + k] = n[t, 0, k] * w + n[t, 1, k] * b + n[t, 2, k] * c
                for k in range(5): V[j, i, 6 + k] = a[t, 0, k] * w + a[t, 1, k] * b + a[t, 2, k] * c
    return I, V


L0 = nz(a_(-.46, -.60, .65)).astype(F); HL = nz(a_(-.30, -.55, .78)).astype(F)
class Tx:
    """Una pezza di texel: quattro toni per materiale, tono di luce, china, tagli di luce, emissione."""
    def __init__(s, n, V, ao, hi):
        s.n = n; s.p = V[:, :3]; s.a = V[:, 6:10]; s.ao = ao; s.x, s.y, s.z = s.p.T; m = s.m = len(ao); s.N = nz(V[:, 3:6]).astype(F); s.cv = np.zeros(m, F)
        if hi is not None:
            v, hn, hc = hi; D, I = cKDTree(v).query(s.p + s.N * .0016, k=7, workers=2); w = np.exp(-(D / .0032) ** 2) * np.clip((hn[I] * s.N[:, None]).sum(-1), 0, 1) ** 2 + 1e-7;   # gusci sottili: conta solo la faccia girata dalla stessa parte
            w /= w.sum(1, keepdims=True); s.N = nz((hn[I] * w[..., None]).sum(1)).astype(F); s.cv = (hc[I] * w).sum(1).astype(F)
        s.C = np.tile(next(iter(PAL.values()))[None], (m, 1, 1)); s.t = (s.N @ L0) + np.minimum((ao - .74) * 1.3, .10); s.ink = np.zeros(m, F); s.lit = np.zeros(m, F); s.em = np.zeros(m, F); s.tw = np.zeros(m, F); s.pal = np.zeros(m, F); s.ov = np.zeros((m, 4), F); s.L = ((s.p - TESTA[0]) / TESTA[1]).T
        s.nq = noise(s.x * 22, s.y * 22, s.z * 22, 3); s.dir = nz(a_(.35, .15, -1)); s.fr = 95.; s.amp = .30; s.th = (.02, .62); s.dp = .36; s.aok = (.15, .24); s.cr = (90., 170.); s.eg = (95., 210., .55); s.lw = 1 + .55 * noise(s.x * 34, s.y * 34, s.z * 34, 9)
    def use(s, k, m=None):
        c = PAL[k] if isinstance(k, str) else k
        if m is None: s.C[:] = c
        else: s.C[m] = c if np.ndim(c) == 2 else c[m]
    def line(s, d, w, k=1.):      # china: d distanza (m), w spessore (m), linea che respira
        s.ink = np.maximum(s.ink, k * (1 - st(np.abs(d), w * .5 * s.lw, w * s.lw + .0004)))
    def light(s, m, k=1.): s.lit = np.maximum(s.lit, np.asarray(m, F) * k)
    def glow(s, m, c, em=1.): s.over(m, c); s.em = np.maximum(s.em, np.asarray(m, F) * em); s.ink[m] = 0; s.ao = np.where(m, 1, s.ao); s.cv = np.where(m, 0, s.cv)
    def over(s, m, c, k=1.): m = np.asarray(m, F) * k; s.ov[:, :3] = np.where((m > .001)[:, None], s.ov[:, :3] * (1 - m[:, None]) + (hx(c) if isinstance(c, str) else c) * m[:, None], s.ov[:, :3]); s.ov[:, 3] = np.maximum(s.ov[:, 3], m)
    def streak(s, fr=None, sd=0, d=None, lng=.13):
        """Setole: rumore stirato lungo la direzione della pennellata."""
        d = nz(np.asarray(s.dir if d is None else d, float)); fr = fr or s.fr; e1 = nz(np.cross(d, a_(.3, 1, .2))); e2 = np.cross(d, e1); u, v, w = s.p @ e1, s.p @ e2, s.p @ d; return .62 * noise(u * fr, v * fr, w * fr * lng, 20 + sd) + .38 * noise(u * fr * 2.3, v * fr * 2.3, w * fr * lng * 2, 40 + sd)
    def out(s):
        sk = s.streak(); T = s.t + s.nq * .07; a = 1 - st(T + sk * s.amp, s.th[0] - .02, s.th[0] + .02); h = st(T + sk * s.amp * .75, s.th[1] - .02, s.th[1] + .02); d = 1 - st(T + sk * s.amp * .9, s.th[0] - s.dp - .02, s.th[0] - s.dp + .02)
        g = mix(.80, 1.08, st(s.z, .15, 1.75)) * (1 + .055 * s.nq); C = s.C; c = C[:, 1].copy(); c = mix(c, C[:, 0], (h * .60)[:, None]); c = mix(c, C[:, 2], a[:, None]); c = mix(c, C[:, 3], d[:, None])
        eg = st(s.cv, s.eg[0], s.eg[1]) * s.eg[2] * (1 - d) * st(sk, -.45, -.05) * st(T, -.25, .12); c = mix(c, C[:, 0], np.maximum(eg, s.lit)[:, None]); c = c * g[:, None]
        c = mix(c, s.ov[:, :3], s.ov[:, 3:]); k = 1 - st(s.ao + s.nq * .012, *s.aok); cr = st(-s.cv * s.lw, *s.cr); i = np.maximum(np.maximum(k, s.ink), cr)[:, None]; return mix(c, INK, i)


def moon(s, m, X, Y, R, t, col='eef0ff', em=.35, edge=True, dim=.30, sg=1):
    """Fase lunare con terminatore vero: t -1 piena, 0 mezza, .7 falce. Il resto del disco resta appena visibile."""
    X = X * sg; d = np.hypot(X, Y) - R; f = np.maximum(d, t * np.sqrt(np.maximum(R * R - Y * Y, 0)) - X)
    if dim: s.over(m & (d < 0), 'a78be0', dim)
    k = m & (f < 0); s.over(k, col); s.em = np.maximum(s.em, k * em)
    if edge: s.line(np.where(m, d, 1), .0013, .9); s.line(np.where(m & (d < 0), f, 1), .0009, .6)
    return k


def falce(s, m, X, Y, R, col='eef0ff', em=.3, w=.80, off=.36, rough=0.):
    """Falce dipinta a pennello, corna lunghe."""
    g = rough * R * s.streak(90, 6, a_(1, 0, .6)) if rough else 0; f = np.maximum(np.hypot(X, Y) - R, w * R - np.hypot(X - off * R, Y - off * R * .35)) + np.maximum(g, 0); k = m & (f < 0); s.over(k, col); s.em = np.maximum(s.em, k * em); return k, f


def metallo(s, X, e, w, k='moon', bev=.5, sd=0):
    """Lama lunare: smusso a due toni, graffi, taglio di luce. X lungo la lama (m), e 0..1 attraverso, w larghezza (m)."""
    s.use(k); s.amp = .12; s.t = .30 * (s.N @ L0) + np.where(e < bev, .30, -.16) + .10 * s.nq; s.th = (.02, .50); s.dir = a_(1, .2, -.3); s.line((e - bev) * w, .0011, .85); s.light(np.abs(e - bev * .45) < .10 * np.clip(noise(X * 26, X * 0, X * 0 + sd, 4) + .35, 0, 1), .9); s.light(np.abs(e - .955) < .03, .8)
    g = noise(X * 90 + e * 5, e * 7, X * 0 + sd, 6); s.line(np.where((g > .52) & (g < .60), 0, 1), .001, .8)


def tavolozza(**k): PAL.update({n: np.stack([hx(c) for c in v.split()]) for n, v in k.items()})


def passata(a):
    """Una passata di campioni (spostata di una frazione di texel): dipinge ogni pezzo."""
    nome, mod, o, N = a; paint = importlib.import_module(mod).pittura(nome); D = np.load(os.path.join(CA, nome + '_uv.npz')); GE = pickle.load(open(os.path.join(CA, nome + '_geo.pkl'), 'rb'))['R']; HI = {p['n']: p['hi'] for r in GE.values() for p in r}; names = [str(x) for x in D['names']]; uv = D['uv'].astype(np.float64); ao = np.load(os.path.join(CA, nome + '_ao.npy'), mmap_mode='r')
    I, V = rast(uv + a_(*o) / N, D['p'], D['n'], D['a'], D['i'], N); V = V.reshape(-1, 11); order = np.argsort(I, axis=None, kind='stable'); srt = I.ravel()[order]; ed = np.searchsorted(srt, np.arange(len(names) + 1)); ix = order[ed[0]:]; V = V[ix]; w = ao[1].ravel()[ix]; ao = ao[0].ravel()[ix] * w + V[:, 10] * (1 - w)   # sui bordi delle isole vale l'occlusione dei vertici
    ed = ed - ed[0]; c = np.zeros((len(ix), 3), F); e = np.zeros((len(ix), 3), F)   # luce fissa, stelle, palpebre
    def job(k):
        q = slice(ed[k], ed[k + 1])
        if ed[k + 1] > ed[k]: c[q], g = paint(Tx(names[k], V[q], ao[q], HI[names[k]])); e[q, :g.shape[1]] = g
    with ThreadPool(3) as p: p.map(job, sorted(range(len(names)), key=lambda k: ed[k] - ed[k + 1]), 1)
    return ix.astype(np.int32), c, e


def dipingi(nome, mod, N=2048, NE=1024, fast=False, out=O):
    t = time.time(); D = np.load(os.path.join(CA, nome + '_uv.npz')); A0 = D['ao']; M0 = A0.shape[0]; ov = overlap(D['uv'].astype(np.float64), D['p'], D['i'], M0, len(D['names'])); print('!! texture sovrapposta', {str(D['names'][k]): int(ov[k]) for k in np.nonzero(ov > 30)[0]}) if (ov > 30).any() else None; cov = rast(D['uv'].astype(np.float64), D['p'], D['n'], D['a'], D['i'], M0)[0] >= 0; W0 = np.clip((edt(cov) - 2) / 4, 0, 1); np.save(os.path.join(CA, nome + '_ao.npy'), np.stack([zoom(q, N / M0, order=1).astype(F) for q in (gf(A0, .7), W0)]))
    cs = np.zeros((N * N, 3), F); es = np.zeros((N * N, 3), F); wt = np.zeros(N * N, F); PS = [(0, 0)] if fast else [(-.125, -.375), (.375, -.125), (.125, .375), (-.375, .125)]
    with Pool(len(PS)) as p:
        for ix, c, e in p.imap_unordered(passata, [(nome, mod, o, N) for o in PS]): cs[ix] += c; es[ix] += e; wt[ix] += 1
    w_ = np.maximum(wt, 1)[:, None]; col = (cs / w_).reshape(N, N, 3); em = (es / w_).reshape(N, N, 3); hole = (wt == 0).reshape(N, N); dist, (iy, ix) = edt(hole, return_indices=True); col = col[iy, ix]; col[dist > 14] = .05
    Image.fromarray((np.clip(col, 0, 1)[::-1] * 255 + .5).astype('u1')).save(os.path.join(out, nome + '_col.png'), compress_level=3); e = np.zeros((N, N, 3), 'u1'); e[...] = em[::-1] * 255; Image.fromarray(e).resize((NE, NE), Image.BOX).save(os.path.join(out, nome + '_emi.png'))
    print(f'## {nome}: pittura {N} in {time.time()-t:.0f}s, coperto {(wt>0).mean():.0%}', flush=True)
