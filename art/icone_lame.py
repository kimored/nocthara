"""Icone delle sei lame: le illustrazioni di art/lame.py in diagonale, con china e bagliore -> game/assets/ui/items/daggerN.png"""
import os, numpy as np; from PIL import Image; from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as G
H = os.path.dirname(os.path.abspath(__file__)); S = 768; INK = np.array([.045, .022, .08]); HU = ['c8ccf0', '9a5cff', '5a9bff', 'b14bff', 'ffae3c', 'ff3b5c']
for n in range(1, 7):
    d = np.load(f'{H}/cache/lama_{n}.npz'); x0, x1, y0, y1 = d['box']; h, w = d['a'].shape; px, py = (x1 - x0) / w, (y1 - y0) / h; k = .5 / min(px, py)   # pixel quadrati
    def gira(a):
        i = Image.fromarray(a).resize((int(w * px * k), int(h * py * k)), Image.LANCZOS); m = max(i.size); q = Image.new(i.mode, (m, m)); q.paste(i, ((m - i.width) // 2, (m - i.height) // 2)); return q.rotate(45, Image.BICUBIC, expand=True)
    al, col, em = gira(d['a']), gira(np.where(d['a'][..., None] > 0, d['c'], 0).astype('u1')), gira(d['e']); b = al.point(lambda v: 255 * (v > 40)).getbbox(); cx, cy, r = (b[0] + b[2]) / 2, (b[1] + b[3]) / 2, max(b[2] - b[0], b[3] - b[1]) * .55; box = tuple(int(v) for v in (cx - r, cy - r, cx + r, cy + r))
    A, C, E = (np.asarray(i.crop(box).resize((S, S), Image.LANCZOS), float) / 255 for i in (al, col, em)); C = np.clip(C / np.maximum(A, .05)[..., None], 0, 1); C = np.clip(C * (1.37 - .25 * C.max(2, keepdims=True)), 0, 1)
    hue = np.array([int(HU[n - 1][i:i + 2], 16) / 255 for i in (0, 2, 4)]); rim = np.clip(13.5 - edt(A <= .5), 0, 1); m = A[..., None]; out = np.clip(INK * (1 - m) + C * m + G(E * A, 9)[..., None] * hue * 1.1 * m, 0, 1); a = np.maximum(rim, A)[..., None]
    p = np.asarray(Image.fromarray((np.dstack([out * a, a]) * 255).astype('u1'), 'RGBA').resize((192, 192), Image.LANCZOS), float) / 255; p[..., :3] = np.clip(p[..., :3] / np.maximum(p[..., 3:], .01), 0, 1); Image.fromarray((p * 255 + .5).astype('u1'), 'RGBA').save(f'{H}/../game/assets/ui/items/dagger{n}.png')
