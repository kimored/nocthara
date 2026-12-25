"""Icone dell'equipaggiamento: dai render di game/tools/icone.tscn (art/out/ico_*.png) ai riquadri con china -> game/assets/ui/items/<slot>.png"""
import os, numpy as np; from PIL import Image; from scipy.ndimage import distance_transform_edt as edt, label
H = os.path.dirname(os.path.abspath(__file__)); S = 768; INK = np.array([.045, .022, .08])
def icona(n, f, box=None, gira=0, solo=False, sfuma=None, luce=1.0):
    a = np.asarray(Image.open(f'{H}/out/ico_{f}.png').convert('RGBA'), float) / 255
    if box: q = np.zeros_like(a); x0, y0, x1, y1 = (int(v * 1024) for v in box); q[y0:y1, x0:x1] = a[y0:y1, x0:x1]; a = q
    if solo: l, k = label(a[..., 3] > .3); b = np.bincount(l.ravel())[1:].argmax() + 1; a[..., 3] *= edt(l != b) < 3   # solo il pezzo piu' grande
    a[..., :3] *= a[..., 3:]; im = Image.fromarray((a * 255).astype('u1'), 'RGBA').rotate(gira, Image.BICUBIC, expand=True); x0, y0, x1, y1 = im.getchannel('A').point(lambda v: 255 * (v > 60)).getbbox(); r = max(x1 - x0, y1 - y0) * .545; cx, cy = (x0 + x1) / 2, (y0 + y1) / 2; p = np.asarray(im.crop(tuple(int(v) for v in (cx - r, cy - r, cx + r, cy + r))).resize((S, S), Image.LANCZOS), float) / 255
    A = np.clip(p[..., 3:], 0, 1); C = np.clip(p[..., :3] / np.maximum(A, .05), 0, 1) ** .84 * luce; rim = np.clip(13.5 - edt(A[..., 0] <= .5), 0, 1); al = np.maximum(rim, A[..., 0])[..., None]; out = np.clip(INK * (1 - A) + C * A, 0, 1)
    if sfuma: y = np.arange(S)[:, None, None] / S; al = al * np.clip((sfuma - y) / .10, 0, 1)
    p = np.asarray(Image.fromarray((np.dstack([out * al, al]) * 255).astype('u1'), 'RGBA').resize((192, 192), Image.LANCZOS), float) / 255; p[..., :3] = np.clip(p[..., :3] / np.maximum(p[..., 3:], .01), 0, 1); Image.fromarray((p * 255 + .5).astype('u1'), 'RGBA').save(f'{H}/../game/assets/ui/items/{n}.png')
icona('hood', 'hood', box=(.10, 0, .78, .66), sfuma=.95); icona('armor', 'armor', luce=1.08); icona('gloves', 'gloves', box=(0, 0, .5, 1), solo=True, gira=8, luce=1.05); icona('pants', 'pants', luce=1.18); icona('boots', 'boots', luce=1.05); icona('cloak', 'cloak', luce=1.05)
