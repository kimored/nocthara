"""Anteprima rapida di un personaggio dalla sua scultura: dipinge i pixel visibili con la stessa pittura del gioco, senza Blender.
Uso: vista.py nome [--creta] [--v="giro:alzo[:x:z:altezza];..."] -> shots/v_nome.png"""
import sys, os, pickle, time, importlib; H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, 'lib')); sys.path.insert(0, H_)
import numpy as np, numba as nb; from PIL import Image; from scipy.ndimage import gaussian_filter as gf, maximum_filter as mxf; from concurrent.futures import ThreadPoolExecutor
F = np.float32


@nb.njit(cache=True)
def zr(xy, z, W, H):
    Z = np.full((H, W), -1e9, np.float32); T = np.full((H, W), -1, np.int32); B = np.zeros((H, W, 2), np.float32)
    for t in range(len(xy)):
        x = xy[t, :, 0]; y = xy[t, :, 1]; d = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
        if d >= -1e-9: continue   # facce girate dall'altra parte
        for j in range(max(0, int(np.floor(y.min()))), min(H - 1, int(np.ceil(y.max()))) + 1):
            for i in range(max(0, int(np.floor(x.min()))), min(W - 1, int(np.ceil(x.max()))) + 1):
                b = ((i - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (j - y[0])) / d; c = ((x[1] - x[0]) * (j - y[0]) - (i - x[0]) * (y[1] - y[0])) / d; w = 1 - b - c
                if w < -1e-4 or b < -1e-4 or c < -1e-4: continue
                q = z[t, 0] * w + z[t, 1] * b + z[t, 2] * c
                if q > Z[j, i]: Z[j, i] = q; T[j, i] = t; B[j, i, 0] = b; B[j, i, 1] = c
    return Z, T, B


def vista(P, paint, az, el, c, h, W, H, creta):
    a, e = np.radians(az), np.radians(el); X = np.array([np.cos(a), np.sin(a), 0]); f = np.array([np.sin(a) * np.cos(e), -np.cos(a) * np.cos(e), np.sin(e)]); U = np.cross(f, X) * -1; U = U if U[2] > 0 else -U; k = H / h
    xy, z, V, I = [], [], [], []
    for i, p in enumerate(P):
        v = p['v'] - c; s = np.stack([v @ X * k + W / 2, H / 2 - v @ U * k], 1); xy.append(s[p['f']]); z.append((v @ f)[p['f']]); V.append(np.concatenate([p['v'], p['N'], p['attr']], 1)[p['f']]); I.append(np.full(len(p['f']), i))
    xy, z, V, I = np.concatenate(xy).astype(np.float64), np.concatenate(z).astype(np.float64), np.concatenate(V), np.concatenate(I); Z, T, B = zr(xy, z, W, H); m = T >= 0; t = T[m]; b = B[m]; w = np.stack([1 - b[:, 0] - b[:, 1], b[:, 0], b[:, 1]], 1)[..., None]; q = (V[t] * w).sum(1).astype(F); id_ = I[t]
    zf = np.where(m, Z, Z[m].min() if m.any() else 0); r = max(2, k * .012); ao = np.clip(1 - .55 * np.clip((gf(zf, r) - zf) / .022, 0, 1), 0, 1)[m].astype(F); col = np.zeros((len(t), 3), F); em = np.zeros(len(t), F)
    def job(i):
        j = np.nonzero(id_ == i)[0]
        if not len(j): return
        if creta: n = q[j, 3:6]; n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9); l = n @ np.array([-.46, -.60, .65]); base = np.array([(.62, .60, .66), (.70, .56, .50), (.50, .62, .64), (.68, .64, .48), (.56, .52, .70)][i % 5]); col[j] = base * (.35 + .65 * np.clip(l * .6 + .5, 0, 1))[:, None] * ao[j][:, None]; return
        from china import Tx
        V_ = np.concatenate([q[j], ao[j][:, None]], 1); cc, ee = paint(Tx(P[i]['n'], V_, ao[j], P[i]['hi'])); col[j] = cc; em[j] = ee.sum(1)
    with ThreadPoolExecutor(6) as ex: list(ex.map(job, range(len(P))))
    n = q[:, 3:6]; n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9); L = np.stack([n @ X, n @ U, n @ f], 1); kk = np.where(L @ np.array([-.45, .70, .55]) > -.12, 1., 0.)[:, None]
    if not creta: col = col * (np.array([.46, .40, .80]) * (1 - kk) + kk) * 1.12 + em[:, None] * col * 1.1
    out = np.zeros((H, W, 3), F) + np.array([.17, .20, .27], F); out[m] = col; ed = mxf(np.where(m, Z, -9), 5) - np.where(m, Z, -9) > .03; g = mxf((ed & m) | (mxf(m, 5) & ~m), 1); out[g] = (.045, .02, .08); return out


if __name__ == '__main__':
    t = time.time(); n = [a for a in sys.argv[1:] if not a.startswith('-')][0]; D = pickle.load(open(os.path.join(H_, 'cache', n + '_geo.pkl'), 'rb')); P = [p for i in sorted(D['R']) for p in D['R'][i]]; creta = '--creta' in sys.argv; vs = next((a[4:] for a in sys.argv if a.startswith('--v=')), '')
    v = np.concatenate([p['v'] for p in P]); lo, hi = v.min(0), v.max(0); hh = hi[2] - lo[2]; wd = max(hi[0] - lo[0], hi[1] - lo[1]); h0 = max(hh, wd * 1.5) * 1.06; hd = D['bones'].get('head', (0, (lo + hi) / 2, 0))[1]; W, H = 1000, 1500
    if D['opt'].get('arma'): piana = hd[0] == 0 and (hi - lo)[1] > (hi - lo)[2]; h0 = (hi - lo).max() * 1.08
    L = [[float(x) for x in a.split(':')] for a in vs.split(';')] if vs else ([[0, 89], [55, 40], [180, 89], [90, 5], [0, 60, 0, 0, h0 * .42]] if piana else [[0, 4], [40, 12], [90, 4], [180, 4], [30, 40]]) if D['opt'].get('arma') else [[0, 4], [38, 8], [90, 4], [180, 4], [32, 50], [-20, 6, hd[0], hd[2] + .04 * hh, hh * .30]];
    if '--vicino' in sys.argv: k_ = hh * .24; zt = hd[2]; L = [[0, 4, hd[0], zt + .03 * hh, k_], [-38, 8, hd[0], zt + .03 * hh, k_], [0, 4, 0, zt - .20 * hh, k_ * 1.35], [180, 6, 0, zt - .12 * hh, k_ * 1.7], [0, 4, 0, zt - .47 * hh, k_ * 1.5], [22, 14, 0, zt - .72 * hh, k_ * 1.4]]
    paint = None if creta else importlib.import_module('ninja_paint' if n == 'assassin' else 'mostri_paint').pittura(n)
    ims = []
    for q in L:
        c = np.array([0, (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2]); h = h0
        if len(q) > 2: c = np.array([q[2], hd[1] if not D['opt'].get('arma') else -.12 * h0, q[3]]); h = q[4]
        im = vista(P, paint, q[0], q[1], c, h, W, H, creta); ims.append(Image.fromarray((np.clip(im, 0, 1) * 255).astype('u1')).resize((W // 2, H // 2), Image.LANCZOS))
    c = min(len(ims), 6 if len(ims) == 6 else 5 if len(ims) == 5 else 4); o = Image.new('RGB', (W // 2 * c, H // 2 * ((len(ims) + c - 1) // c)))
    for i, im in enumerate(ims): o.paste(im, (i % c * W // 2, i // c * H // 2))
    o.save(os.path.join(H_, '..', 'shots', f'v_{n}{"_v" if "--vicino" in sys.argv else ""}.png')); print(f'{n}: {sum(len(p["f"]) for p in P)} tri, {len(P)} pezzi, vista {time.time()-t:.0f}s')
