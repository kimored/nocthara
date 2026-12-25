"""Texture tileabili (pavimenti, rumore, vfx) generate in numpy puro."""
import numpy as np, os
from PIL import Image
from scipy.ndimage import gaussian_filter as gf, distance_transform_edt as edt
OUT = os.path.join(os.path.dirname(__file__), '..', 'game', 'assets', 'tex'); os.makedirs(OUT, exist_ok=True)
N = 1024
def val(f, s, n=N):
    r = np.random.default_rng(s).random((f, f)); x = np.arange(n) / n * f; i = x.astype(int); t = x - i; t = t * t * (3 - 2 * t); j = (i + 1) % f; i %= f
    a = r[np.ix_(i, i)] * (1 - t)[None] + r[np.ix_(i, j)] * t[None]; b = r[np.ix_(j, i)] * (1 - t)[None] + r[np.ix_(j, j)] * t[None]; return a * (1 - t)[:, None] + b * t[:, None]
def fbm(f, s, o=6, n=N):
    r = 0; a = 1; t = 0
    for k in range(o):
        if f >= n: break
        r = r + a * val(f, s + k, n); t += a; a *= .55; f *= 2
    return r / t
def voro(pts, n=N, warp=0, ws=0, stretch=1.0):
    y, x = np.mgrid[0:n, 0:n] / n; x = x + warp * (fbm(6, ws) - .5); y = y + warp * (fbm(6, ws + 9) - .5); d1 = np.full((n, n), 9.); d2 = d1.copy(); idx = np.zeros((n, n), int)
    for i, (px, py) in enumerate(pts):
        dx = np.abs(x - px) % 1; dx = np.minimum(dx, 1 - dx); dy = np.abs(y - py) % 1; dy = np.minimum(dy, 1 - dy); d = np.sqrt((dx * stretch) ** 2 + dy ** 2)
        m = d < d1; d2 = np.where(m, d1, np.minimum(d2, d)); idx = np.where(m, i, idx); d1 = np.where(m, d, d1)
    return d1, d2, idx
def smooth(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def hexc(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def save(nm, a, m='RGB'): Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), m).save(os.path.join(OUT, nm + '.png'))
def normal(h, st):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * st; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * st; n = np.dstack([-gx, gy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True); return n * .5 + .5
def stone(nm, gap, idx, cols, wear, rough, seed, dirt, inlay=None, nst=26, flat=.12):
    R = np.random.default_rng(seed); k = idx.max() + 1; tilt = R.uniform(-1, 1, (k, 2)); hh = R.uniform(0, 1, k); y, x = np.mgrid[0:N, 0:N] / N
    n1, n2, n3 = fbm(5, seed), fbm(24, seed + 20), fbm(90, seed + 40, 3); _, _, _ = 0, 0, 0; p = R.random((26, 2)); c1, c2, _i = voro(p, warp=.12, ws=seed + 3); crack = smooth(c2 - c1, .0, .006) ; crack = np.where(fbm(4, seed + 77) > .52, crack, 1)
    h = smooth(gap, 0, .10) * (.75 + .25 * hh[idx]) + flat * np.sin(x * 6.283) * 0 + (n2 - .5) * .35 + (n3 - .5) * .16 - (1 - crack) * .28 - smooth(fbm(9, seed + 5), .60, .72) * .30
    ao = np.clip(1 - (gf(h, 12, mode='wrap') - h) * 1.3, .25, 1); t = np.clip(.55 * n1 + .45 * hh[idx] + (n2 - .5) * .6, 0, 1)[..., None]; col = hexc(cols[0]) * (1 - t) + hexc(cols[1]) * t
    e = np.clip((h - gf(h, 5, mode='wrap')) * 5, 0, 1)[..., None]; col = col * (1 - e * .55) + hexc(wear) * e * .55; d = np.clip((1 - smooth(gap, .0, .09)) + smooth(n1, .55, .8) * .55 * (1 - h), 0, 1)[..., None]; col = col * (1 - d * .85) + hexc(dirt) * d * .85; col = col * (.55 + .45 * ao[..., None]) * (.82 + .36 * n3[..., None])
    r = np.clip(rough + (n2 - .5) * .35 + d[..., 0] * .2 - e[..., 0] * .1, .08, 1); m = np.zeros_like(r)
    if inlay is not None: col = np.where(inlay[..., None] > .5, hexc('8a6a34') * (.6 + .6 * n2[..., None]), col); r = np.where(inlay > .5, .35 + .3 * (n2 - .5), r); m = np.where(inlay > .5, .9, 0); h = h + inlay * .08
    save(nm + '_col', col); save(nm + '_nrm', normal(h, nst * .35)); h01 = (h - h.min()) / (h.max() - h.min()); save(nm + '_orm', np.dstack([ao, r, m])); save(nm + '_h', h01, 'L')
R = np.random.default_rng(1)
g = 7; pts = [((i + .5 + R.uniform(-.36, .36) + .5 * (j % 2)) / g, (j + .5 + R.uniform(-.34, .34)) / g) for i in range(g) for j in range(g)]
d1, d2, ix = voro(pts, warp=.035, ws=4); stone('floor_cata', (d2 - d1) * 3.2, ix, ('3a342b', '6a6152'), '9a8f7c', .72, 11, '1c1812')
y, x = np.mgrid[0:N, 0:N] / N; w = .012 * (fbm(7, 31) - .5); yy = (y + w) * 6; row = np.floor(yy).astype(int) % 6; off = np.array([0, .31, .12, .55, .22, .71])[row]; xx = ((x + w + off) % 1) * 4; ci = np.floor(xx).astype(int) % 4; fx, fy = xx % 1, yy % 1; gap = np.minimum(np.minimum(fx, 1 - fx) / 4, np.minimum(fy, 1 - fy) / 6) * 5.; stone('floor_pris', gap, row * 4 + ci, ('22292d', '444f54'), '6e7c80', .55, 23, '0e1312')
u, v = (x + y) * 4, (x - y) * 4; iu, iv = np.floor(u).astype(int), np.floor(v).astype(int); fu, fv = u % 1, v % 1; gap = np.minimum(np.minimum(fu, 1 - fu), np.minimum(fv, 1 - fv)) * 1.6; id_ = ((iu % 8) * 8 + (iv % 8)); chk = ((iu + iv) % 2); cx, cy = np.abs(fu - .5), np.abs(fv - .5); inlay = (((np.abs(np.hypot(cx, cy) - .27) < .014) | (np.abs(np.maximum(cx, cy) - .40) < .012)) & (chk == 0) & (fbm(12, 66) > .36)).astype(float); stone('floor_sanc', gap, id_, ('15131c', '383246'), '6a6080', .34, 37, '0a080e', inlay, nst=14)
# rumori generici + vfx
save('noise', np.dstack([fbm(6, 101), fbm(12, 111), fbm(24, 121)])); c = voro(R.random((60, 2)), warp=.05, ws=8); save('cells', np.dstack([np.clip(c[0] * 8, 0, 1), np.clip((c[1] - c[0]) * 10, 0, 1), fbm(8, 141)]))
n = 256; y, x = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1; r = np.hypot(x, y); an = np.arctan2(y, x); f = fbm(5, 201, 5, n)
A = lambda nm, a: Image.fromarray(np.dstack([np.full((n, n, 3), 255, np.uint8), (np.clip(a, 0, 1) * 255).astype(np.uint8)]), 'RGBA').save(os.path.join(OUT, nm + '.png'))
A('p_soft', np.clip(1 - r, 0, 1) ** 2); A('p_smoke', smooth(1 - r + (f - .5) * 1.1, .05, .75) * smooth(1 - r, 0, .25) * (.45 + .8 * f)); A('p_spark', np.exp(-(y * 14) ** 2) * np.clip(1 - np.abs(x), 0, 1) ** 1.3 + np.exp(-(r * 9) ** 2)); A('p_star', np.clip(np.exp(-(np.abs(x) * 26)) * (1 - np.abs(y)) ** 2 + np.exp(-(np.abs(y) * 26)) * (1 - np.abs(x)) ** 2, 0, 1) + np.exp(-(r * 7) ** 2))
A('p_ring', np.exp(-((r - .8) * 16) ** 2)); A('p_ember', np.clip(1 - r * 1.2, 0, 1) ** .7 * (r < .83)); fl = smooth(1 - np.hypot(x * (1.5 + .9 * (1 - y) * .5), (y - .25) * 1.05) + (f - .5) * .8 * (y < .5), .0, .7); A('p_flame', fl * smooth(1 - np.abs(x), 0, .3) * smooth(1 - np.abs(y), 0, .2)); A('p_shard', ((np.abs(x) * 2.6 + np.abs(y)) < .9).astype(float) * (.6 + .4 * (x > 0))); sp = smooth(1 - r * (1.05 + .55 * np.abs(np.sin(an * 3.5 + f * 5)) * f * 2) + (f - .5) * .3, .22, .30); A('p_blood', sp)
sl = np.exp(-((r - .74 - .06 * np.cos(an)) * 9) ** 2) * smooth(np.cos(an), -.35, .8) * (.55 + .6 * f); A('p_slash', sl); web = np.zeros((n, n))
for k in range(9): a = k * .19 - .02; web = np.maximum(web, np.exp(-(np.abs((x + 1) * np.sin(a) - (y + 1) * np.cos(a)) * 90)))
rr = np.hypot(x + 1, y + 1); aa = np.arctan2(y + 1, x + 1)
for q in np.arange(.25, 1.9, .2): web = np.maximum(web, np.exp(-np.abs(rr - q * (1 - .06 * np.abs(np.sin(aa * 16.5)))) * 80) * .8)
A('p_web', web * (.35 + .5 * f) * (rr < 1.95))
print('ok')
