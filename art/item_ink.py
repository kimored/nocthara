"""Ripassa a china e a tempera le icone di amuleto, anello e pozioni (originali in art/tex_src/items). Equipaggiamento: icone_eq.py, pugnali: icone_lame.py."""
import os, glob, numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter as G, uniform_filter as uf, maximum_filter as mx
H = os.path.dirname(os.path.abspath(__file__)); LW = np.array([.3, .55, .15])
for f in glob.glob(H + '/tex_src/items/*.png'):
    if os.path.basename(f)[:-4].rstrip('123456') in ('dagger', 'hood', 'armor', 'gloves', 'pants', 'boots', 'cloak'): continue
    im = Image.open(f).convert('RGBA'); a = np.asarray(im, float) / 255; al = a[..., 3]; c = a[..., :3]; w = al > .5; N = im.size[0]
    if w.sum() < 50: continue
    L = c @ LW; q = np.percentile(L[w], 70); c = np.clip(c * max(1, .58 / (q + .02)), 0, 1.6); c = c / (1 + np.maximum(c.max(2, keepdims=True) - .8, 0)); L = (c @ LW)[..., None]; c = np.clip(L + (c - L) * 1.55, 0, 1); v = np.clip(L, .02, 1) ** .8 * 5; s = (np.floor(v) + np.clip((v % 1 - .3) / .4, 0, 1)) / 5; c = c * (np.clip(s, .05, 1) ** 1.25 / np.clip(L, .02, 1)) ** .7
    l = G(L[..., 0], .8); e = np.clip((np.hypot(*np.gradient(l)) - .055) / .07, 0, 1) * w; c = c * (1 - e * .75)[..., None]; dk = np.clip((.22 - L) / .2, 0, 1); c = c * (1 - dk * .5) + np.array([.13, .08, .24]) * dk * .5
    k = max(2, N // 48); y, x = np.mgrid[-k:k + 1, -k:k + 1]; o = mx(al, footprint=np.hypot(x, y) <= k + .3); o = G(o, .5); m = al[..., None]; out = c * m + np.array([.04, .02, .07]) * (1 - m); Image.fromarray((np.dstack([np.clip(out, 0, 1), np.clip(np.maximum(o, al), 0, 1)]) * 255).astype('u1'), 'RGBA').save(os.path.join(H, '..', 'game', 'assets', 'ui', 'items', os.path.basename(f)))
