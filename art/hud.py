"""Pezzi dell'HUD: cornice del ritratto, barra delle abilità, cornice della minimappa, targhe, punte delle barre."""
import sys, os; sys.argv = ['ui.py']; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter as G
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'assets', 'ui'); SS = 2
SIL = np.array([.52, .50, .64]); DRK = np.array([.16, .13, .23]); GLD = np.array([.78, .60, .30]); INK = np.array([.03, .015, .055])
def grid(w, h): y, x = np.mgrid[0:h * SS, 0:w * SS] / SS + .25; return x - w / 2, h / 2 - y
def noise(sh, s, sd): r = np.random.default_rng(sd).random((sh[0] // s + 3, sh[1] // s + 3)); from scipy.ndimage import zoom; return zoom(r, s, order=3)[:sh[0], :sh[1]]
def poly(x, y, P):
    P = np.array(P, float); d = np.full(x.shape, 1e9); s = np.ones(x.shape)
    for i in range(len(P)):
        a, b = P[i], P[i - 1]; e = b - a; w0, w1 = x - a[0], y - a[1]; t = np.clip((w0 * e[0] + w1 * e[1]) / (e @ e + 1e-9), 0, 1); d = np.minimum(d, (w0 - e[0] * t) ** 2 + (w1 - e[1] * t) ** 2); c1 = y >= a[1]; c2 = y < b[1]; c3 = e[0] * w1 > e[1] * w0; s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
    return s * np.sqrt(d)
class Pic:
    def __init__(s, w, h): s.w, s.h = w, h; s.x, s.y = grid(w, h); s.c = np.zeros(s.x.shape + (3,)); s.a = np.zeros(s.x.shape); s.n = noise(s.x.shape, 14, 3); s.n2 = noise(s.x.shape, 4, 8)
    def metal(s, d, col, bev=5., ink=1.8, flat=False):
        """d<0 dentro: bisello a due toni, contorno a china, graffi"""
        k = np.clip(.5 - (d - ink) * SS, 0, 1); s.c = s.c * (1 - k[..., None]) + INK * k[..., None]; s.a = np.maximum(s.a, k); h = np.clip(-d, 0, bev); gy, gx = np.gradient(G(h, .8) * SS); l = (-gx * .55 - gy * .83) * -1; v = .52 + np.clip(l * 6, -1, 1) * .34 * (0 if flat else 1) + (s.n - .5) * .22; v = np.floor(v * 5 + .5) / 5 * .7 + v * .3
        q = np.clip(1 - np.abs(d + 1.4) / .8, 0, 1) * np.clip(l * 5, 0, 1) * .7; b = col * (.35 + 1.15 * v)[..., None] * (1 - .35 * (s.n2 > .80))[..., None]; b = b + (1 - b) * q[..., None]; m = np.clip(.5 - d * SS, 0, 1)[..., None]; s.c = s.c * (1 - m) + b * m
    def gem(s, cx, cy, r, col=(.62, .20, 1.)):
        x, y = s.x - cx, s.y - cy; s.metal((np.abs(x) * 1.25 + np.abs(y)) * .72 - r * 1.35, GLD, 3); d = (np.abs(x) * 1.25 + np.abs(y)) * .72 - r * .86; col = np.array(col); f = np.where(x < 0, np.where(y > 0, 1.5, .85), np.where(y > 0, 1.05, .45)); b = col * f[..., None]; b = b + (1 - b) * (np.clip(1 - np.hypot(x + r * .3, y - r * .35) / (r * .28), 0, 1) > .3)[..., None] * .9
        k = np.clip(.5 - (d - 1) * SS, 0, 1)[..., None]; s.c = s.c * (1 - k) + INK * k; m = np.clip(.5 - d * SS, 0, 1)[..., None]; s.c = s.c * (1 - m) + b * m
    def cut(s, d): s.a *= np.clip(.5 + d * SS, 0, 1)
    def save(s, n): im = Image.fromarray((np.dstack([np.clip(s.c, 0, 1), np.clip(s.a, 0, 1)]) * 255).astype('u1'), 'RGBA').resize((s.w, s.h), Image.LANCZOS); im.save(f'{OUT}/{n}.png')
# ritratto: anello d'argento con spine
p = Pic(320, 320); r = np.hypot(p.x, p.y); a = np.degrees(np.arctan2(p.x, p.y))
def thorn(p, ang, r0, L, w, bend=0):
    t = np.radians(ang); u = p.x * np.cos(t) - p.y * np.sin(t); v = p.x * np.sin(t) + p.y * np.cos(t); u = u - bend * np.clip((v - r0) / L, 0, 1) ** 2 * 14; return poly(u, v, [(-w, r0), (0, r0 + L), (w, r0)])
for ang, L, w, b in ((0, 34, 15, 0), (-32, 30, 11, -1), (32, 30, 11, 1), (-64, 24, 10, -1), (64, 24, 10, 1), (-118, 28, 11, 1), (118, 28, 11, -1), (180, 26, 16, 0), (-150, 26, 10, 1), (150, 26, 10, -1), (-90, 34, 11, 0), (90, 20, 9, 0)): p.metal(thorn(p, ang, 112, L, w, b), SIL * .8, 5)
p.metal(np.maximum(r - 124, 104 - r), SIL, 9); p.metal(np.maximum(r - 107, 100 - r), GLD * .9, 3); p.metal(np.maximum(np.abs(r - 115) - 1.0, 0 * r - 1), DRK, 1, .8)
for ang in (-90, 0, 90): t = np.radians(ang); p.gem(116 * np.sin(t), 116 * np.cos(t), 10)
p.cut(r - 101); p.save('hud_portrait')
# targa del livello
p = Pic(96, 60); P = [(-40, 0), (-28, 22), (28, 22), (40, 0), (28, -22), (-28, -22)]; d = poly(p.x, p.y, P); p.metal(d, SIL, 5); p.metal(d + 6, DRK * .7, 2, 1.2, True); p.save('hud_level')
# piastra delle abilità
W, H = 1000, 176; p = Pic(W, H)
def plate(p, w, h, c, e): return poly(p.x, p.y, [(-w, -h + c), (-w - e, 0), (-w, h - c), (-w + c, h), (w - c, h), (w, h - c), (w + e, 0), (w, -h + c), (w - c, -h), (-w + c, -h)])
for s in (-1, 1):
    x = p.x * s
    p.metal(poly(x, p.y, [(395, 14), (452, 58), (424, 14), (492, 2), (424, -14), (452, -58), (395, -14)]), SIL * .8, 6); p.metal(poly(x, p.y, [(372, 50), (392, 82), (330, 56)]), SIL * .8, 5); p.metal(poly(x, p.y, [(372, -50), (392, -82), (330, -56)]), SIL * .8, 5)
d = plate(p, 392, 60, 18, 26); p.metal(d, SIL, 9); p.metal(d + 9, GLD * .85, 3); p.metal(d + 12, DRK * .75, 3, 1.4)
for s in (-1, 1): p.gem(s * 404, 0, 14)
p.gem(0, 56, 11); p.gem(0, -56, 11)
for q in (-196, 196): p.gem(q, 56, 7); p.gem(q, -56, 7)
p.save('hud_bar')
# riquadro abilità (sopra l'icona, centro vuoto)
for n, rim in (('hud_slot', SIL), ('hud_slot_h', GLD)):
    p = Pic(128, 128); d = np.maximum(np.maximum(np.abs(p.x), np.abs(p.y)) - 60, (np.abs(p.x) + np.abs(p.y) - 106) * .7071); p.metal(d, rim, 6); p.metal(d + 8, DRK, 2, 1.); 
    for sx in (-1, 1):
        for sy in (-1, 1): p.metal((np.abs(p.x - sx * 49) + np.abs(p.y - sy * 49)) * .7071 - 7, rim * 1.1, 4)
    p.cut(np.maximum(np.maximum(np.abs(p.x), np.abs(p.y)) - 51, (np.abs(p.x) + np.abs(p.y) - 92) * .7071)) ; p.save(n)
# minimappa: cornice ad angoli vivi con foro tondo
p = Pic(420, 420); r = np.hypot(p.x, p.y); ax, ay = np.abs(p.x), np.abs(p.y)
for s in (-1, 1):
    for q in (-1, 1): p.metal(poly(p.x * s, p.y * q, [(128, 176), (200, 200), (176, 128)]), SIL * .85, 7)
for ang in (0, 90, 180, 270): p.metal(thorn(p, ang, 176, 30, 16), SIL * .85, 6)
d = np.maximum(np.maximum(ax, ay) - 178, (ax + ay - 290) * .7071); p.metal(d, SIL, 10); p.metal(d + 11, DRK, 5, 1.6); p.metal(np.maximum(r - 166, 0 * r - 9), GLD * .85, 4)
for ang in (45, 135, 225, 315): t = np.radians(ang); p.gem(182 * np.sin(t), 182 * np.cos(t), 11)
p.cut(r - 160); p.save('hud_map')
# targa del titolo e cornice dell'esperienza (con spazio per il livello)
p = Pic(520, 76); d = plate(p, 214, 26, 12, 22); 
for s in (-1, 1): p.metal(poly(p.x * s, p.y, [(214, 8), (258, 0), (214, -8)]), SIL * .85, 4)
p.metal(d, SIL * .95, 6); p.metal(d + 7, DRK * .55, 3, 1.4, True); p.save('hud_title')
p = Pic(1100, 40); d = poly(p.x, p.y, [(-545, 0), (-530, 12), (530, 12), (545, 0), (530, -12), (-530, -12)]); p.metal(d, SIL * .85, 4); p.metal(d + 5, DRK * .4, 2, 1.2, True); p.save('hud_xp')
print('hud ok')
