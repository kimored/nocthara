"""Pavimenti illustrati (lastre irregolari, crepe a china) e medaglioni intarsiati. Scrive in game/assets/tex."""
import os, sys, numpy as np
sys.argv = [sys.argv[0]]
from PIL import Image
from scipy.ndimage import gaussian_filter as gf, distance_transform_edt as edt
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'assets', 'tex'); N = 1536
hx = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]); sm = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def val(f, s, n=N):
    r = np.random.default_rng(s).random((f, f)); x = np.arange(n) / n * f; i = x.astype(int); t = x - i; t = t * t * (3 - 2 * t); j = (i + 1) % f; i %= f
    a = r[np.ix_(i, i)] * (1 - t)[None] + r[np.ix_(i, j)] * t[None]; b = r[np.ix_(j, i)] * (1 - t)[None] + r[np.ix_(j, j)] * t[None]; return a * (1 - t)[:, None] + b * t[:, None]
def fbm(f, s, o=5, n=N):
    r = 0; a = 1; t = 0
    for k in range(o): r = r + a * val(f, s + k, n); t += a; a *= .55; f *= 2
    return r / t
def save(nm, a, m='RGB'): Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8), m).save(os.path.join(OUT, nm + '.png'))
def wedt(m): p = N // 6; return edt(np.pad(m, p, mode='wrap'))[p:-p, p:-p]
def cells(seed, rows, warp):
    """Lastre: file di altezza diversa, larghezze irregolari, alcune spezzate da una crepa."""
    R = np.random.default_rng(seed); y, x = np.mgrid[0:N, 0:N] / N; x = (x + warp * (fbm(5, seed + 1) - .5) + .012 * (fbm(24, seed + 5, 3) - .5)) % 1; y = (y + warp * (fbm(5, seed + 2) - .5) + .012 * (fbm(24, seed + 7, 3) - .5)) % 1
    h = R.uniform(.7, 1.35, rows); h = np.r_[0, np.cumsum(h / h.sum())]; row = np.clip(np.searchsorted(h, y, 'right') - 1, 0, rows - 1); ix = np.zeros((N, N), int); k = 0
    for r in range(rows):
        n = R.integers(3, 6); w = R.uniform(.6, 1.5, n); w = np.r_[0, np.cumsum(w / w.sum())]; u = (x + R.random()) % 1; c = np.clip(np.searchsorted(w, u, 'right') - 1, 0, n - 1); m = row == r
        for q in range(n):
            mm = m & (c == q); z = np.zeros((N, N), int)
            if R.random() < .42:
                a = R.uniform(0, np.pi); cu, cv = (w[q] + w[q + 1]) / 2, (h[r] + h[r + 1]) / 2; z = ((u - cu) * np.cos(a) + (y - cv) * np.sin(a) + .05 * (fbm(9, seed + 90 + k, 3) - .5) > 0).astype(int)
            ix[mm] = (k + z)[mm]; k += 2
    return ix, k
def floor(nm, seed, pal, rows=5, warp=.05, gapw=.0042, moss=None, inlay=None):
    ix, k = cells(seed, rows, warp); R = np.random.default_rng(seed + 50); e = np.zeros((N, N), bool)
    for ax in (0, 1): e |= ix != np.roll(ix, 1, ax)
    d = wedt(~e) / N; n1, n2, n3 = fbm(4, seed + 20), fbm(16, seed + 30), fbm(70, seed + 40, 3); g = gapw * (.7 + 1.1 * n2)
    q = fbm(7, seed + 60, 5); cr = np.abs(q - .5) / (np.hypot(*np.gradient(q)) * N * .010 + .15); ck = sm(cr, .020, .004) * sm(fbm(5, seed + 71, 3), .52, .60)  # crepe sottili
    chip = sm(d, g * 3.2, g * 1.2) * sm(n3 * .5 + n2 * .5, .50, .60); gap = np.maximum(sm(d, g * 1.3, g * .6), chip * .8)
    tone = R.uniform(0, 1, k)[ix]; v = np.clip(.30 + .36 * tone + .42 * (n1 - .5) + .30 * (n2 - .5), 0, 1); v = (np.floor(v * 5) + sm(v * 5 % 1, .3, .7)) / 5  # macchie a tempera
    c = np.where((v < .5)[..., None], hx(pal[0]) + (hx(pal[1]) - hx(pal[0])) * (v * 2)[..., None], hx(pal[1]) + (hx(pal[2]) - hx(pal[1])) * (v * 2 - 1)[..., None]); hue = R.uniform(-1, 1, k)[ix][..., None]; c = c * (1 + .10 * hue * np.array([1, 0, -1]))
    lx = np.roll(d, 6, 0) * 0 + d; up = sm(d, g * 3.6, g * 1.8) * (1 - gap); gy, gx = np.gradient(gf(d, 2, mode='wrap')); lit = np.clip((gy + gx) * N * .8, -1, 1)  # spigolo chiaro verso la luce, scuro dall'altra parte
    c = c + (hx(pal[3]) - c) * (up * np.clip(lit, 0, 1) * .75)[..., None]; c = c * (1 - .38 * up * np.clip(-lit, 0, 1))[..., None]; hat = (np.sin((np.mgrid[0:N, 0:N][0] + np.mgrid[0:N, 0:N][1]) * 6.2832 / 12) > .55) * sm(n2, .56, .64) * .10; c = c * (1 - hat)[..., None]
    if moss: m = sm(n2 * .6 + (1 - np.clip(d / .03, 0, 1)) * .35 + n1 * .2, .60, .70) * .8; c = c + (hx(moss) * (.7 + .6 * n3[..., None]) - c) * m[..., None]
    ink = np.clip(np.maximum(gap, ck * .9), 0, 1); c = c * (1 - ink[..., None] * .93) + hx('0b0a16') * ink[..., None] * .93
    hh = sm(d, 0, g * 4) * (.72 + .28 * R.random(k)[ix]) + .10 * (n2 - .5) - .35 * ck - .3 * chip; hh = np.clip(hh, 0, 1); gy2, gx2 = np.gradient(gf(hh, 1.5, mode='wrap')); nn = np.dstack([-gx2 * 30, gy2 * 30, np.ones_like(hh)]); nn /= np.linalg.norm(nn, axis=2, keepdims=True)
    save(nm + '_col', c); save(nm + '_nrm', nn * .5 + .5); save(nm + '_orm', np.dstack([1 - .6 * ink, np.clip(.62 + .3 * (n2 - .5) + ink * .2, 0, 1), np.zeros_like(d)])); save(nm + '_h', hh, 'L'); print(nm)
floor('floor_cata', 3, ('16383f', '2c5e62', '4f8c87', '9fd0c0'), 6, .05, .0030)
floor('floor_pris', 17, ('1a2c42', '33506a', '5a7e94', 'a8c8d4'), 6, .02, .0034, moss='2c5236')
floor('floor_sanc', 29, ('241d30', '433850', '6b5f74', 'c8bcd0'), 5, .008, .0026)


def medal(nm, kind, col, glow):
    M = 1536; y, x = (np.mgrid[0:M, 0:M] + .5) / M * 2 - 1; y = -y; r = np.hypot(x, y); a = np.arctan2(x, y); D = np.full((M, M), 9.); F2 = D.copy(); U = np.minimum
    ring = lambda R0, w: np.abs(r - R0) - w; circ = lambda cx, cy, q: np.hypot(x - cx, y - cy) - q
    def spikes(n, r0, r1, w, off=0., cur=0.):
        b = (a + off + cur * (r - r0)) % (2 * np.pi / n) - np.pi / n; t = np.clip((r - r0) / (r1 - r0), 0, 1); return np.maximum(np.abs(b) * r - w * (1 - t), np.maximum(r0 - r, r - r1))
    def dia(R0, n, s, off=0.):
        b = (a + off) % (2 * np.pi / n) - np.pi / n; u, v = r * np.sin(b), r * np.cos(b) - R0; return (np.abs(u) * 1.35 + np.abs(v)) / 1.4 - s
    mn = lambda cx, cy, q, ox, oy, q2: np.maximum(circ(cx, cy, q), -circ(cx + ox, cy + oy, q2))
    D = U(D, U(ring(.93, .010), ring(.80, .007))); tick = np.maximum(np.maximum(np.abs(((a / (2 * np.pi) * 48) % 1) - .5) * 2 * np.pi * r / 48 - .006, .815 - r), r - .915); F2 = tick
    D = U(D, np.maximum(dia(.865, 8, .055), -(dia(.865, 8, .028)))); D = U(D, dia(.865, 8, .013))
    if kind == 'sun':
        D = U(D, spikes(16, .40, .70, .060)); D = U(D, spikes(16, .40, .56, .034, np.pi / 16)); D = U(D, U(ring(.38, .010), ring(.33, .005))); D = U(D, mn(0, 0, .27, .10, .05, .235))
        for s in (-1, 1): D = U(D, mn(s * .60, 0, .135, s * -.055, .035, .120)) if False else np.where(np.hypot(x - s * .62, y) < .19, U(mn(s * .62, 0, .135, -s * .06, .03, .122), 9), D)
    elif kind == 'gear':
        D = U(D, U(ring(.62, .012), ring(.30, .010))); D = U(D, np.maximum(ring(.68, .045), np.abs(((a / (2 * np.pi) * 24) % 1) - .5) * 2 * np.pi * r / 24 - .032))
        for i in range(6): b = i * np.pi / 3; u = x * np.cos(b) - y * np.sin(b); v = x * np.sin(b) + y * np.cos(b); D = U(D, np.maximum(np.abs(np.abs(((v * 11) % 1) - .5) - .32) / 11 - .008 + 0 * u, np.maximum(np.abs(u) - .022, np.maximum(.32 - v, v - .60))) if i % 2 else np.maximum(np.abs(np.abs(u) - .02) - .006, np.maximum(.32 - v, v - .60)))
        D = U(D, U(np.maximum(np.abs(np.hypot(x, np.abs(y) + .16) - .28) - .010, r - .26), circ(0, 0, .075)))
    else:
        D = U(D, spikes(12, .47, .76, .050, 0, .5)); D = U(D, spikes(24, .47, .60, .016)); D = U(D, U(ring(.45, .014), ring(.40, .004))); D = U(D, mn(0, 0, .34, 0, .07, .31)); D = U(D, U(circ(0, -.02, .10) , np.maximum(np.hypot(np.abs(x) * .72 + .10, y + .02) - .24, -circ(0, -.02, .125))))
    f = fbm(6, 5, 5, M); f2 = fbm(26, 9, 4, M); aa = 1.2 / M; A = np.maximum(sm(D, aa, -aa), sm(F2, aa, -aa) * .7); wear = sm(f * .55 + f2 * .45, .40, .54); q = fbm(8, 60, 5, M); ck = sm(np.abs(q - .5), .010, .003)
    edge = sm(D, -.012, -.004) * A; ln = sm(np.abs(D), .0065, .003) * (r < .99); c = np.ones((M, M, 1)) * hx(col); c = c * (.72 + .5 * f2[..., None]) ; c = c + (hx('fff0c8') - c) * (edge * .22)[..., None]; al = np.maximum(A * (.30 + .62 * wear), ln * .75); c = c * (1 - ln * .9)[..., None] + hx('0b0a16') * (ln * .9)[..., None]
    disk = sm(r, .80, .79) * .16; al2 = np.maximum(al, disk * 1); c = np.where((al < disk)[..., None], hx('0c1420'), c); al2 = al2 * (1 - ck * .8); Image.fromarray((np.dstack([np.clip(c, 0, 1), np.clip(al2, 0, 1)]) * 255).astype('u1'), 'RGBA').save(os.path.join(OUT, nm + '.png')); print(nm)
medal('medal_cata', 'sun', 'b09a6a', 0); medal('medal_pris', 'gear', '9a8a78', 0); medal('medal_sanc', 'ecl', 'c8a45c', 0)
