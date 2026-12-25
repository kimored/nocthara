"""Ridipinge le texture cotte in stile illustrato: tinte piatte a pennellata, china nelle fessure, luce sugli spigoli, ombre virate al viola.
Legge gli originali da art/tex_src, scrive in game/assets. Uso: paint.py [dir/nome ...]"""
import os, sys, glob
import numpy as np
from multiprocessing import Pool
from PIL import Image
from scipy.ndimage import uniform_filter as uf, gaussian_filter as gf, zoom
Image.MAX_IMAGE_PIXELS = None
H = os.path.dirname(os.path.abspath(__file__)); S = os.path.join(H, 'tex_src'); O = os.path.join(H, '..', 'game', 'assets'); f4 = np.float32
hx = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], f4)
sm = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
lin = lambda c: c ** 2.2
srg = lambda c: np.clip(c, 0, 1) ** (1 / 2.2)
LW = np.array([.3, .55, .15], f4)

# nome: (guadagno, saturazione, [(tinta, quanto) per valori scuri, medi, chiari], inchiostro, luce spigoli)
D = dict(gain=2.3, sat=1.35, dark='1c1428', dk=.45, ink=1.0, edge=.55, lv=5, grade=None, tgt=.46)
G = {
    'env/cata': dict(gain=1.7, sat=.9, grade=[('231c36', .62), ('564c6c', .60), ('8d82a2', .50)], ink=.9, edge=.5, dk=.5),
    'env/pris': dict(gain=1.7, sat=.9, grade=[('182434', .62), ('44566a', .60), ('869cab', .50)], ink=.9, edge=.5, dk=.5),
    'env/sanc': dict(gain=1.6, sat=1.0, grade=[('221a30', .6), ('564a62', .6), ('a89cae', .5)], ink=.9, edge=.5, dk=.5),
    'env/statue': dict(gain=1.7, sat=.8, grade=[('241e34', .7), ('6a6080', .65), ('a59cb6', .6)]), 'env/sarcophagus': dict(gain=1.7, sat=.8, grade=[('241e34', .6), ('665d78', .55), ('a59cb6', .5)]),
    'env/tomb': dict(gain=1.7, sat=.8, grade=[('241e34', .6), ('665d78', .55), ('a59cb6', .5)]), 'env/rubble': dict(gain=1.6, sat=.8, grade=[('201c30', .6), ('544c68', .55), ('8d82a2', .5)]),
    'env/banner': dict(gain=1.9, sat=1.6, grade=[('2a0f48', .6), ('6a2ab0', .55), ('d8c090', .2)]), 'env/skull': dict(gain=2.0, sat=1.2),
    'env/altar': dict(gain=1.7, sat=.9, grade=[('241e34', .5), ('5c5272', .45), ('a59cb6', .4)]),
    'env': dict(gain=1.9, sat=1.35),
}


def conf(n):
    c = dict(D); k = [q for q in G if n.startswith(q)]
    if k: c.update(G[max(k, key=len)])
    return c


def kuwa(c, r):
    """Kuwahara a quattro quadranti: macchie di colore dal bordo netto, come tempera."""
    n = r + 1; L = c @ LW; best = None; out = np.zeros_like(c)
    for dy in (-1, 1):
        for dx in (-1, 1):
            sh = lambda a: np.roll(np.roll(a, dy * (r // 2), 0), dx * (r // 2), 1)
            m = sh(uf(L, n)); v = sh(uf(L * L, n)) - m * m; q = np.dstack([sh(uf(c[..., i], n)) for i in range(3)])
            if best is None: best, out = v, q
            else: b = v < best; best = np.where(b, v, best); out[b] = q[b]
    return out


def paint(n):
    c0 = conf(n); p = lambda k: os.path.join(S, n + '_' + k + '.png'); im = Image.open(p('col')).convert('RGB'); N = im.size[0]; k = N / 2048
    c = np.asarray(im, f4) / 255; nm = np.asarray(Image.open(p('nrm')).convert('RGB').resize(im.size), f4)[..., :2] / 127.5 - 1; orm = np.asarray(Image.open(p('orm')).convert('RGB').resize(im.size), f4) / 255
    char = not n.startswith('env'); empty = c.sum(2) < .004
    c = kuwa(c, max(2, int(round(7 * k)))); c = kuwa(c, max(2, int(round(4 * k)))) if N > 700 else c
    # curvatura dalle normali: conca = china, convessa = lumeggiatura
    def curv(s): x, y = gf(nm[..., 0], s), gf(nm[..., 1], s); d = (np.roll(x, -1, 1) - np.roll(x, 1, 1)) - (np.roll(y, -1, 0) - np.roll(y, 1, 0)); return d * s
    a, b = curv(max(.8, 1.3 * k)), curv(max(1.2, 4.5 * k)); w = ~empty; ao = orm[..., 0]
    if np.corrcoef(b[w][::97], (ao - gf(ao, 8 * k + 1))[w][::97])[0, 1] < -.02: a, b = -a, -b
    con = np.clip(-(a * .8 + b * 1.0), 0, 9); cvx = np.clip(a * .7 + b * .9, 0, 9); q1, q2 = np.percentile(con[w], 93), np.percentile(cvx[w], 94)
    ink = sm(gf(con, .9 * k + .3) / (q1 + 1e-5), .55, 1.35); ink = np.maximum(ink, sm(ao, .42, .16) * .8) * c0['ink']; ink = ink * (sm(gf(ink, 5 * k + .5), .10, .24) if char else 1);  # via i puntini isolati
    hi = sm(cvx / (q2 + 1e-5), .6, 1.7) * (1 - ink)
    # valori: esposizione, saturazione, gradazione a tre tinte, scalini morbidi
    l = lin(c); q = float(np.percentile((l @ LW)[w][::53], 62)); g0 = c0['gain']; g0 = max(g0, min(9, lin(c0['tgt']) / (q + 1e-4))); l = (l * g0) ** .88 * (.55 + .45 * ao[..., None]); l = l / (1 + np.maximum(l.max(2, keepdims=True) - .55, 0) * .9); s = srg(l); L = (s @ LW)[..., None]
    s = np.clip(L + (s - L) * c0['sat'], 0, 1)
    if c0['grade']:
        g = [(hx(h), m) for h, m in c0['grade']]; wd, wl = sm(L, .42, .12), sm(L, .42, .72); wm = 1 - wd - wl; sat = np.clip((s.max(2, keepdims=True) - s.min(2, keepdims=True)) * 2.2 - .25, 0, 1) * (1 if char else .35)
        t = g[0][0] * wd + g[1][0] * wm + g[2][0] * wl; m = (g[0][1] * wd + g[1][1] * wm + g[2][1] * wl) * (1 - sat); tl = (t @ LW)[..., None]; s = s * (1 - m) + t * (L / (tl + .02)) ** .72 * m
    L = np.clip((s @ LW)[..., None], 1e-3, 1); v = L ** .7 * c0['lv']; f = v - np.floor(v); v2 = (np.floor(v) + sm(f, .30, .70)) / c0['lv']; s = s * (np.clip(v2, .04, 1) ** (1 / .7) / L) ** .65
    # pennellate: striature lievi lungo due direzioni
    R = np.random.default_rng(abs(hash(n)) % 9999 if False else len(n)); z = R.random((N // 4, N // 4)).astype(f4); st = zoom(gf(z, (1, 9)), 4, order=1)[:N, :N]; st = (st - st.mean()) / (st.std() + 1e-6); s = s * (1 + .035 * np.clip(st, -2, 2))[..., None]
    L = (s @ LW)[..., None]; dk = hx(c0['dark']); s = s + (dk * (.35 + L * 1.6) - s) * sm(L, .34, .06) * c0['dk']
    s = s + (np.clip(s * 1.55 + .07, 0, 1) - s) * (hi * c0['edge'])[..., None]
    s = s * (1 - ink[..., None] * .86) + dk * .30 * ink[..., None] * .86
    os.makedirs(os.path.dirname(os.path.join(O, n)), exist_ok=True); Image.fromarray((np.clip(s, 0, 1) * 255 + .5).astype('u1')).save(os.path.join(O, n + '_col.png'))
    return f'{n} {N} luma {float((s @ LW)[w].mean()):.2f}'


if __name__ == '__main__':
    A = sys.argv[1:] or [d + '/' + os.path.basename(f)[:-8] for d in ('env',) for f in glob.glob(os.path.join(S, d, '*_col.png'))]
    A = [a for a in A if a.startswith('env/') and os.path.exists(os.path.join(S, a + '_nrm.png'))]   # personaggi e armi: ninja_paint, mostri_paint, armi_paint, custodi_paint, lame
    with Pool(6) as P:
        for r in P.imap_unordered(paint, A): print(r, flush=True)
