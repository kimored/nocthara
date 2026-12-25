"""Icone dell'app dal ritratto 1024 del ninja (art/out/ritratto_1024.png, prodotto da game/tools/portrait.tscn)."""
import os, numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter as G, maximum_filter as mx
H = os.path.dirname(os.path.abspath(__file__)); O = os.path.join(H, '..', 'game', 'assets', 'ui'); N = 1024; y, x = np.mgrid[0:N, 0:N] / N * 2 - 1; r = np.hypot(x, y)
moon = np.clip((.70 - np.hypot(x - .02, y + .06)) * 200, 0, 1); cut = np.clip((.62 - np.hypot(x - .22, y + .16)) * 200, 0, 1); an = np.arctan2(y, x); ray = np.clip(np.sin(an * 14) * 4, 0, 1) * np.clip(1.25 - r, 0, 1)
bg = np.array([.085, .035, .19]) * (1.35 - r * .75)[..., None] + np.array([.36, .12, .75]) * (ray * .16 + np.exp(-r * 2.2) * .55)[..., None]; c = np.clip(moon - cut * .82, 0, 1)[..., None]; bg = bg * (1 - c) + np.array([.80, .62, .34]) * (1.05 - (y[..., None] + 1) * .25) * c; bg = np.clip(bg, 0, 1)
p = Image.open(H + '/out/ritratto_1024.png').convert('RGBA'); b = p.getchannel('A').point(lambda v: 255 * (v > 40)).getbbox(); w = b[2] - b[0]; print('ritratto', b)
def comp(scale, dy, back):
    q = p.resize((int(N * scale),) * 2, Image.LANCZOS); im = Image.new('RGBA', (N, N)); cx = (512 * scale); im.paste(q, (int(N / 2 - cx), int(dy * N))); a = np.asarray(im, float) / 255; al = a[..., 3]; k = 11; Y, X = np.mgrid[-k:k + 1, -k:k + 1]; o = G(mx(al, footprint=np.hypot(X, Y) <= k), 1.2)[..., None]; m = al[..., None]; ink = np.array([.03, .012, .06])
    col = a[..., :3] * m + ink * (1 - m)
    if back is None: return Image.fromarray((np.dstack([col, np.maximum(o, m)]) * 255).astype('u1'), 'RGBA')
    return Image.fromarray(((back * (1 - o) + col * o) * 255).astype('u1'))
f = comp(1.12, -.02, bg); e = np.asarray(f, float) / 255; d = 1 - np.maximum(np.abs(x), np.abs(y)); e = np.where((d < .055)[..., None], np.array([.07, .03, .13]), e); e = np.where(((d > .022) & (d < .036))[..., None], np.array([.82, .62, .34]), e); F = Image.fromarray((e * 255).astype('u1'))
F.save(O + '/icon_1024.png'); F.resize((256, 256), Image.LANCZOS).save(O + '/icon.png'); F.resize((192, 192), Image.LANCZOS).save(O + '/icon_192.png'); comp(.74, .17, None).resize((432, 432), Image.LANCZOS).save(O + '/icon_432.png'); Image.fromarray((bg * 255).astype('u1')).resize((432, 432), Image.LANCZOS).save(O + '/icon_bg.png')
