"""Genera tutte le 52 icone PNG (160x160) per Katana, Falce, Shuriken e Mago
con lo stesso identico motore 2D SDF a china + bagliore di art/ui.py."""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as G, zoom

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'overlay', 'assets', 'ui', 'skills')
os.makedirs(OUT, exist_ok=True)

def fbm(n, o=5, s=4, sd=1):
    r = np.random.default_rng(sd)
    a = np.zeros((n, n))
    for i in range(o):
        k = s * 2**i
        z = r.random((k + 3, k + 3))
        a += zoom(z, (n + 8) / (k + 1), order=3)[4:n+4, 4:n+4] * .5**i
    a -= a.min()
    return a / a.max()

N = 384
Y, X = np.mgrid[1:-1:N*1j, -1:1:N*1j]
AA = 2.4 / N

def rot(a, x=X, y=Y, cx=0.0, cy=0.0):
    a = np.radians(a)
    x = x - cx
    y = y - cy
    return x * np.cos(a) + y * np.sin(a), -x * np.sin(a) + y * np.cos(a)

def poly(P, x=X, y=Y):
    P = np.array(P, float)
    d = np.full(x.shape, 1e9)
    s = np.ones(x.shape)
    for i in range(len(P)):
        a, b = P[i], P[i - 1]
        e = b - a
        w0, w1 = x - a[0], y - a[1]
        t = np.clip((w0 * e[0] + w1 * e[1]) / (e @ e + 1e-12), 0, 1)
        d = np.minimum(d, (w0 - e[0] * t)**2 + (w1 - e[1] * t)**2)
        c1 = y >= a[1]
        c2 = y < b[1]
        c3 = e[0] * w1 > e[1] * w0
        s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
    return s * np.sqrt(d)

def seg(p, q, w0, w1=None, x=X, y=Y):
    p, q = np.array(p, float), np.array(q, float)
    e = q - p
    t = np.clip(((x - p[0]) * e[0] + (y - p[1]) * e[1]) / (e @ e + 1e-12), 0, 1)
    return np.hypot(x - p[0] - e[0] * t, y - p[1] - e[1] * t) - (w0 + ((w0 if w1 is None else w1) - w0) * t)

def circ(c, r, x=X, y=Y):
    return np.hypot(x - c[0], y - c[1]) - r

def moon(c, r, o, r2):
    return np.maximum(circ(c, r), -circ((c[0] + o[0], c[1] + o[1]), r2))

def arcb(c, r, w, a0, a1, x=X, y=Y):
    an = np.degrees(np.arctan2(y - c[1], x - c[0]))
    u = ((an - a0) % 360) / (a1 - a0)
    rr = np.hypot(x - c[0], y - c[1])
    th = w * np.sin(np.pi * np.clip(u, 0, 1))**.8
    return np.where(u <= 1, np.abs(rr - r) - th, .2)

def bolt(p, w):
    d = np.full(X.shape, 9.)
    for i in range(len(p) - 1):
        d = np.minimum(d, seg(p[i], p[i + 1], w * (1 - i / len(p)), w * (1 - (i + 1) / len(p))))
    return d

def star(n, r0, r1, cx=0.0, cy=0.0, a=0.0):
    return poly([((r0 if i % 2 == 0 else r1) * np.sin(np.radians(a) + np.pi * i / n) + cx,
                  (r0 if i % 2 == 0 else r1) * np.cos(np.radians(a) + np.pi * i / n) + cy) for i in range(2 * n)])

def katana(a, s=1.0, cx=0.0, cy=0.0):
    x, y = rot(a, X, Y, cx, cy)
    x, y = x / s, y / s
    blade = poly([(-.055, -.28), (.055, -.28), (.075, .25), (.13, .70), (.20, 1.02), (.07, .92), (.01, .52), (-.03, .15)], x, y)
    tsuba = poly([(-.17, -.26), (.17, -.26), (.17, -.34), (-.17, -.34)], x, y)
    hilt = seg((0, -.34), (0, -.76), .048, .052, x, y)
    return np.minimum.reduce([blade, tsuba, hilt]) * s

def scythe(a, s=1.0, cx=0.0, cy=0.0):
    x, y = rot(a, X, Y, cx, cy)
    x, y = x / s, y / s
    shaft = seg((-.12, -.84), (-.04, .68), .052, .056, x, y)
    blade = poly([(-.08, .66), (.22, .76), (.64, .66), (.92, .32), (.98, -.08), (.76, .22), (.48, .38), (.16, .42), (-.05, .38)], x, y)
    return np.minimum(shaft, blade) * s

def shuriken(a, s=1.0, cx=0.0, cy=0.0):
    x, y = rot(a, X, Y, cx, cy)
    x, y = x / s, y / s
    body = poly([(0, .88), (.20, .24), (.88, 0), (.24, -.20), (0, -.88), (-.20, -.24), (-.88, 0), (-.24, .20)], x, y)
    hole = circ((0, 0), .14, x, y)
    return np.maximum(body, -hole) * s

def crystal(a, s=1.0, cx=0.0, cy=0.0):
    x, y = rot(a, X, Y, cx, cy)
    x, y = x / s, y / s
    return poly([(0, .92), (.26, .20), (.18, -.68), (0, -.88), (-.18, -.68), (-.26, .20)], x, y) * s

def tail(P, r, x=X, y=Y, n=26):
    P = np.array(P, float)
    d = np.full(x.shape, 9.)
    q = [(1 - t)**3 * P[0] + 3 * (1 - t)**2 * t * P[1] + 3 * (1 - t) * t * t * P[2] + t**3 * P[3] for t in np.linspace(0, 1, n)]
    for i in range(n - 1):
        d = np.minimum(d, seg(q[i], q[i + 1], r(i / (n - 1)), r((i + 1) / (n - 1)), x, y))
    return d

def flame(cx=0.0, cy=0.0, s=1.0, a=0.0):
    # Fiamma grafica iconica stile cel-ink: pancia tondeggiante fluida + 3 punte a falce affilate
    x, y = rot(a, X, Y, cx, cy)
    x, y = x / s, y / s
    belly = circ((0, -.28), .40, x, y)
    tip = poly([(-.36, -.20), (-.24, .22), (.04, .98), (.28, .36), (.38, -.20)], x, y) - .02
    left = poly([(-.34, -.34), (-.62, -.02), (-.54, .48), (-.30, .14), (-.18, -.24)], x, y) - .01
    right = poly([(.34, -.34), (.62, .02), (.56, .52), (.32, .16), (.18, -.24)], x, y) - .01
    return np.minimum.reduce([belly, tip, left, right]) * s

def ice_lance(a, s=1.0, cx=0.0, cy=0.0):
    # Lancia di ghiaccio affilata e leggibile come dagger() di art/ui.py
    x, y = rot(a, X, Y, cx, cy)
    x, y = x / s, y / s
    head = poly([(0, .98), (.20, .38), (0, .06), (-.20, .38)], x, y)
    shaft = poly([(-.065, .30), (.065, .30), (.042, -.76), (0, -.92), (-.042, -.76)], x, y)
    barb = poly([(-.26, .16), (0, .34), (.26, .16), (0, .06)], x, y)
    return np.minimum.reduce([head, shaft, barb]) * s

def ice_spike(a, s=1.0, cx=0.0, cy=0.0):
    # Spuntone glaciale geometrico netto
    x, y = rot(a, X, Y, cx, cy)
    x, y = x / s, y / s
    return poly([(0, .94), (.22, .10), (.28, -.76), (-.28, -.76), (-.22, .10)], x, y) * s

def chevron(o=0.0, cy=0.0, s=1.0, a=0.0):
    x, y = rot(a, X, Y, o, cy)
    x, y = x / s, y / s
    return poly([(-.38, .44), (-.10, .44), (.28, 0), (-.10, -.44), (-.38, -.44), (.0, 0)], x, y) * s

def drop(cx, cy, r):
    return np.minimum(circ((cx, cy), r), poly([(cx - r * .86, cy + r * .5), (cx, cy + r * 2.25), (cx + r * .86, cy + r * .5)]))

def snowflake(cx=0.0, cy=0.0, s=1.0):
    x, y = (X - cx) / s, (Y - cy) / s
    d = np.full(x.shape, 9.)
    for k in range(6):
        a = k * np.pi / 3.0
        dx, dy = np.cos(a), np.sin(a)
        px, py = -dy, dx
        d = np.minimum(d, seg((0, 0), (dx * .84, dy * .84), .055, .026, x, y))
        for r0, ln in ((.38, .22), (.62, .18)):
            bx, by = dx * r0, dy * r0
            d = np.minimum(d, seg((bx, by), (bx + (dx * .6 + px * .8) * ln, by + (dy * .6 + py * .8) * ln), .036, .018, x, y))
            d = np.minimum(d, seg((bx, by), (bx + (dx * .6 - px * .8) * ln, by + (dy * .6 - py * .8) * ln), .036, .018, x, y))
    return np.minimum(d, circ((0, 0), .13, x, y)) * s

def hand_open(cx=0.0, cy=0.0, s=1.0):
    x, y = (X - cx) / s, (Y - cy) / s
    return np.minimum.reduce([
        seg((-.30, -.10), (-.36, .48), .085, .07, x, y),
        seg((-.10, .0), (-.11, .68), .085, .07, x, y),
        seg((.10, .0), (.13, .64), .085, .07, x, y),
        seg((.29, -.10), (.38, .44), .075, .065, x, y),
        seg((-.34, -.34), (-.60, .04), .085, .07, x, y),
        circ((0, -.30), .38, x, y)
    ]) * s

def shield():
    return poly([(0, .74), (.54, .52), (.52, -.05), (.28, -.50), (0, -.76), (-.28, -.50), (-.52, -.05), (-.54, .52)])

C = {
    'kat':  ((.76, .32, 1.00), (.14, .04, .22)),
    'fal':  ((.82, .20, 1.00), (.17, .03, .22)),
    'shu':  ((.92, .30, .86),  (.17, .04, .18)),
    'fire': ((1.00, .42, .12), (.22, .05, .02)),
    'ice':  ((.28, .86, 1.00), (.03, .14, .22)),
    'volt': ((.72, .30, 1.00), (.12, .04, .24)),
}

def icon(name, br, layers):
    col, bg = [np.array(c) for c in C[br]]
    r = np.hypot(X, Y)
    f = fbm(N, 5, 3, sum(map(ord, name)))
    an = np.arctan2(Y, X)
    im = np.zeros((N, N, 3))
    im += bg * (1.25 - r[..., None] * .85) * (.45 + 1.1 * f[..., None])
    im += col * (np.clip(1 - r * 1.05, 0, 1)**2 * .35 * f)[..., None]
    ray = np.clip(.5 + np.sin(an * 9 + f * 3) * 2.2, 0, 1) * np.clip(1 - r * .8, 0, 1) * .10
    im += col * ray[..., None]
    INK = np.array([.035, .015, .07])
    for d, t, a in layers:
        m = np.clip(.5 - d / AA, 0, 1)
        k = np.clip(.5 - (d - .040) / AA, 0, 1) * min(1, a * 1.3)
        gl = np.exp(-np.maximum(d - .03, 0) * 9) * .55 * a
        im += col * gl[..., None]
        im = im * (1 - k[..., None]) + INK * k[..., None]
        gy, gx = np.gradient(G(d, 2.5))
        lam = (-gx * .6 + gy * .8) / (np.hypot(gx, gy) + 1e-6)
        sh = np.clip(.5 + (lam + .05 + (f - .5) * .5) * 7, 0, 1) * .36 + .64
        body = (col * (1 - t) + np.array([1, .95, .98]) * t) * 1.12 * sh[..., None]
        hi = np.clip(1 - np.abs(d + .034) / .016, 0, 1) * np.clip(lam * 3, 0, 1)
        body = body + (1 - body) * (hi * .8)[..., None]
        im = im * (1 - (m * a)[..., None]) + body * (m * a)[..., None]
    im *= (1 - np.clip(r - .72, 0, 1)**1.3 * 1.6)[..., None]
    im = np.clip(im, 0, 1)**.92
    Image.fromarray((np.clip(im, 0, 1) * 255).astype('u1')).resize((160, 160), Image.LANCZOS).save(f'{OUT}/{name}.png')

# ---- KATANA (13) ----
icon('kat_attack', 'kat', [(katana(-38, .92, -.05, .02), .75, 1), (arcb((0, 0), .78, .08, -25, 115), .45, .9)])
icon('kat0', 'kat', [(poly([(-.92, -.55), (.08, .08), (.92, .62), (.04, -.04)]), 1, 1), (poly([(-.55, .68), (.05, .02), (.62, -.68), (-.04, -.02)]), .7, 1), (star(4, .34, .06, .08, .04), 1, 1)])
icon('kat1', 'kat', [(moon((0, .28), .74, (0, -.26), .70), .85, 1), (moon((0, -.04), .60, (0, -.22), .56), .55, .95), (moon((0, -.34), .44, (0, -.16), .40), .30, .85)])
icon('kat2', 'kat', [(poly([(-.82, -.56 + o), (.0, .04 + o), (.84, .56 + o), (.06, -.05 + o)]), .45 + .22 * i, 1) for i, o in enumerate((-.32, .0, .32))] + [(star(4, .28, .06, .28, .22), 1, 1)])
icon('kat3', 'kat', [(circ((0, 0), .68), .15, .45), (np.abs(circ((0, 0), .68)) - .04, .75, 1), (poly([(-.92, .25), (0, .04), (.92, -.32), (0, -.05)]), 1, 1), (poly([(-.48, -.82), (0, -.02), (.56, .82), (.08, .0)]), 1, 1), (poly([(-.70, -.52), (0, .02), (.72, .48), (.06, -.04)]), .6, .9)])
icon('kat4', 'kat', [(np.abs(circ((0, 0), .58)) - .03, .25, .8)] + [(katana(90 * i + 45, .48, .54 * np.cos(i * np.pi / 2), .54 * np.sin(i * np.pi / 2)), .8, 1) for i in range(4)] + [(circ((0, 0), .12), 1, 1)])
icon('kat5', 'kat', [(bolt([(-.78, -.62), (.22, -.02), (-.26, .16), (.78, .66)], .08), .9, 1), (katana(-42, .62, .26, .20), .6, .95), (star(4, .25, .05, .72, .62), 1, 1)])
icon('kat6', 'kat', [(np.abs(circ((0, 0), .70)) - .04, .35, 1), (np.abs(circ((0, 0), .46)) - .025, .25, .85), (poly([(-.62, -.62), (.04, .02), (.62, .62), (-.04, -.02)]), .9, 1), (poly([(-.62, .62), (.04, -.02), (.62, -.62), (-.04, .02)]), .9, 1)])
icon('kat7', 'kat', [(poly([(-.86, 0), (.28, .16), (.92, 0), (.28, -.16)]), 1, 1), (arcb((-.10, 0), .48, .06, -70, 70), .5, .9), (arcb((-.48, 0), .36, .05, -65, 65), .3, .8)])
icon('kat8', 'kat', [(shield(), .30, .95), (katana(-40, .86, .02, -.04), .9, 1), (star(4, .26, .06, .24, .24), 1, 1)])
icon('kat9', 'kat', [(poly([(-.88, -.82), (.04, .04), (.88, .82), (-.04, -.04)]), .95, 1), (poly([(-.88, .82), (.04, -.04), (.88, -.82), (-.04, .04)]), .95, 1), (star(4, .36, .08), 1, 1)])
icon('kat10', 'kat', [(katana(a, .58, .56 * np.sin(np.radians(a)), .56 * np.cos(np.radians(a)) - .12), .85 if a == 0 else .55, 1) for a in (-52, -26, 0, 26, 52)] + [(arcb((0, -.2), .84, .05, 25, 155), .35, .8)])
icon('kat11', 'kat', [(star(5, .88, .34), .30, .65)] + [(seg((.82 * np.sin(i * 4 * np.pi / 5), .82 * np.cos(i * 4 * np.pi / 5)), (.82 * np.sin((i + 1) * 4 * np.pi / 5), .82 * np.cos((i + 1) * 4 * np.pi / 5)), .042), .9, 1) for i in range(5)] + [(circ((0, 0), .12), 1, 1)])

# ---- FALCE / BERSERKER (13) ----
icon('fal_attack', 'fal', [(scythe(-18, .92, -.12, -.04), .75, 1), (arcb((0, 0), .80, .09, -40, 100), .45, .9)])
icon('fal0', 'fal', [(arcb((0, 0), .76, .16, -20, 155), .65, 1), (bolt([(-.45, .75), (-.05, .20), (.20, .25), (.55, -.68)], .08), 1, 1), (scythe(-25, .68, -.16, -.08), .5, .9)])
icon('fal1', 'fal', [(arcb((0, 0), .74, .16, 10, 175), .6, 1), (arcb((0, 0), .74, .16, 190, 355), .6, 1), (arcb((0, 0), .40, .10, 100, 260), .35, .9), (circ((0, 0), .14), 1, 1)])
icon('fal2', 'fal', [(arcb((0, -.1), .78, .08, 25, 155), .45, .9), (scythe(-15, .74, -.10, .16), .85, 1), (bolt([(.0, .0), (-.25, -.45), (.10, -.52), (-.12, -.86)], .07), 1, 1)])
icon('fal3', 'fal', [(star(12, .92, .62), .22, .55), (arcb((0, 0), .68, .15, 0, 210), .7, 1), (scythe(-12, .80, -.12, .05), .95, 1), (bolt([(.32, .88), (.10, .20), (.34, .14), (.05, -.82)], .08), 1, 1)])
icon('fal4', 'fal', [(bolt([(-.78, .55), (-.10, .12), (.18, .40), (.78, -.12), (.25, -.35), (.62, -.78)], .09), 1, 1), (star(4, .26, .06, -.74, .52), .8, 1), (star(4, .28, .07, .60, -.76), 1, 1)])
icon('fal5', 'fal', [(bolt([(.08, .92), (-.18, .22), (.14, .18), (-.08, -.54)], .11), 1, 1), (np.abs(circ((0, -.52), .48)) - .05, .55, 1), (np.abs(circ((0, -.52), .26)) - .035, .35, .9)])
icon('fal6', 'fal', [(poly([(-.82, .22), (.20, .22), (.20, .54), (.88, 0), (.20, -.54), (.20, -.22), (-.82, -.22)]), .8, 1), (bolt([(-.86, .48), (-.12, .48)], .05), .5, .9), (bolt([(-.86, -.48), (-.12, -.48)], .05), .5, .9)])
icon('fal7', 'fal', [(flame(0, -.04, .95), .65, 1), (star(8, .88, .48), .25, .55), (bolt([(.06, .52), (-.14, .02), (.12, -.02), (-.08, -.54)], .08), 1, 1)])
icon('fal8', 'fal', [(moon((0, 0), .76, (.24, -.10), .56), .8, 1), (moon((0, 0), .76, (-.24, .10), .56), .5, .85), (arcb((0, 0), .84, .06, 20, 140), .4, .85), (arcb((0, 0), .84, .06, 200, 320), .4, .85)])
icon('fal9', 'fal', [(scythe(12, .94, -.10, .06), .9, 1), (poly([(-.84, -.64), (.84, -.64), (.84, -.76), (-.84, -.76)]), .45, 1), (star(4, .30, .06, .22, -.52), 1, 1)])
icon('fal10', 'fal', [(np.abs(circ((0, 0), .74)) - .05, .4, 1), (arcb((0, 0), .56, .12, 30, 195), .65, 1), (arcb((0, 0), .56, .12, 210, 375), .65, 1), (bolt([(.12, .78), (-.18, .10), (.16, .06), (-.14, -.78)], .10), 1, 1)])
icon('fal11', 'fal', [(np.abs(circ((0, 0), .82)) - .045, .35, .9), (np.abs(circ((0, 0), .56)) - .05, .6, 1), (np.abs(circ((0, 0), .30)) - .05, .85, 1), (circ((0, 0), .12), 1, 1)] + [(seg((0, 0), (.85 * np.cos(k * np.pi / 3), .85 * np.sin(k * np.pi / 3)), .035), .75, .9) for k in range(6)])

# ---- SHURIKEN (13) ----
icon('shu_attack', 'shu', [(shuriken(15, .84), .8, 1), (arcb((0, 0), .86, .06, 15, 130), .4, .85)])
icon('shu0', 'shu', [(shuriken(22, .92), .9, 1), (arcb((0, 0), .82, .10, 0, 145), .45, .9), (arcb((0, 0), .82, .10, 180, 325), .45, .9)])
icon('shu1', 'shu', [(bolt([(-.76, -.52), (-.12, .56), (.22, -.24), (.76, .58)], .06), .65, .95), (shuriken(20, .38, .66, .52), 1, 1), (shuriken(10, .28, -.68, -.48), .5, .85)])
icon('shu2', 'shu', [(arcb((0, -.15), .78, .08, 30, 150), .45, .9), (shuriken(15, .32, -.42, -.36), .75, 1), (shuriken(15, .36, 0, -.48), .95, 1), (shuriken(15, .32, .42, -.36), .75, 1)])
icon('shu3', 'shu', [(np.abs(circ((0, 0), .76)) - .04, .35, .9)] + [(shuriken(20 + 45 * i, .34, .54 * np.cos(i * np.pi / 2), .54 * np.sin(i * np.pi / 2)), .85, 1) for i in range(4)] + [(star(4, .32, .08), 1, 1)])
icon('shu4', 'shu', [(np.abs(circ((0, 0), .68)) - .035, .35, .9)] + [(shuriken(45 * i, .22, .66 * np.cos(i * np.pi / 4), .66 * np.sin(i * np.pi / 4)), .8, 1) for i in range(8)] + [(circ((0, 0), .12), 1, 1)])
icon('shu5', 'shu', [(seg((-.78, -.62), (.78, .62), .055), .4, .85), (shuriken(15, .28, -.48, -.38), .7, 1), (shuriken(30, .30, 0, 0), .85, 1), (shuriken(45, .32, .48, .38), 1, 1)])
icon('shu6', 'shu', [(arcb((0, 0), .62, .06, 0, 150), .4, .9), (arcb((0, 0), .62, .06, 180, 330), .4, .9), (shuriken(15, .38, -.48, .32), .9, 1), (shuriken(35, .38, .48, -.32), .9, 1)])
icon('shu7', 'shu', [(poly([(-.75, -.18), (.72, .48), (.68, .58)]), .7, 1), (poly([(-.75, 0), (.84, 0), (.78, .12)]), 1, 1), (poly([(-.75, .18), (.72, -.48), (.68, -.58)]), .7, 1), (shuriken(15, .28, .66, 0), 1, 1)])
icon('shu8', 'shu', [(seg((-.66, 0), (.66, 0), .055), .95, 1), (seg((-.66, .28), (.66, -.28), .03), .45, .85), (seg((-.66, -.28), (.66, .28), .03), .45, .85), (shuriken(15, .32, -.64, 0), .9, 1), (shuriken(15, .32, .64, 0), .9, 1)])
icon('shu9', 'shu', [(arcb((0, 0), .72, .12, 10, 165), .6, 1), (arcb((0, 0), .72, .12, 190, 345), .6, 1), (shuriken(20, .44), 1, 1)])
icon('shu10', 'shu', [(seg((-.45, .82), (-.18, -.10), .045), .5, .9), (seg((0, .90), (0, -.18), .05), .8, 1), (seg((.45, .82), (.18, -.10), .045), .5, .9), (shuriken(15, .30, -.26, -.36), .85, 1), (shuriken(25, .34, 0, -.46), 1, 1), (shuriken(35, .30, .26, -.36), .85, 1)])
icon('shu11', 'shu', [(seg((-.84, -.44), (.84, .44), .032), .6, .95), (seg((-.84, .44), (.84, -.44), .032), .6, .95), (seg((-.44, -.84), (.44, .84), .032), .6, .95), (seg((-.44, .84), (.44, -.84), .032), .6, .95), (shuriken(22, .42), 1, 1)])

# ---- MAGO: 3 ICONE ATTACCO ELEMENTALI + FUOCO / GHIACCIO / FULMINI ----
# Stesso identico stile grafico a china + cel-shading dei pugnali (art/ui.py),
# zero mani: solo simboli elementali puri, netti e distinti per ogni abilità!
icon('mag_attack_0', 'fire', [
    (arcb((0, -.04), .76, .09, 130, 310), .45, .92),
    (arcb((0, -.04), .76, .09, -40, 110), .45, .92),
    (flame(0, .02, .84), .85, 1),
    (star(4, .28, .07, 0, -.22), 1, 1),
])
icon('mag_attack_1', 'ice', [
    (np.abs(circ((0, 0), .68)) - .032, .30, .85),
    (crystal(45, .82), .55, 1),
    (crystal(-45, .82), .85, 1),
    (star(4, .34, .08), 1, 1),
])
icon('mag_attack_2', 'volt', [
    (arcb((0, 0), .74, .07, 115, 255), .45, .9),
    (arcb((0, 0), .74, .07, -65, 75), .45, .9),
    (bolt([(.28, .88), (-.20, .14), (.22, .08), (-.26, -.86)], .13), 1, 1),
    (star(4, .28, .06, .02, .10), 1, 1),
])
icon('mag_attack', 'fire', [
    (arcb((0, -.04), .76, .09, 130, 310), .45, .92),
    (arcb((0, -.04), .76, .09, -40, 110), .45, .92),
    (flame(0, .02, .84), .85, 1),
    (star(4, .28, .07, 0, -.22), 1, 1),
])

# Banco 1 — Fuoco: simboli grafici distinti (Esplosione Solare, Soffio del Drago, Passo di Cenere, Inferno Cataclismico)
icon('mag0', 'fire', [
    (star(12, .94, .54), .30, .75),
    (np.abs(circ((0, 0), .56)) - .05, .85, 1),
    (circ((0, 0), .36), .65, 1),
    (star(4, .52, .10), 1, 1),
])
icon('mag1', 'fire', [
    # Soffio del Drago: 3 onde/lingue di fiamma affilate a ventaglio (punte nette, zero bastoncini!)
    (poly([(-.84, -.46), (-.08, -.20), (.56, .26), (.92, .68), (.34, .34), (-.18, .02)]), .55, 1),
    (poly([(-.84, -.46), (-.24, .04), (.16, .52), (.50, .88), (.04, .50), (-.36, .08)]), .80, 1),
    (poly([(-.84, -.46), (-.04, -.48), (.46, -.32), (.90, -.04), (.38, -.16), (-.14, -.30)]), .80, 1),
    (arcb((-.72, -.42), 1.02, .085, -8, 66), .45, .92),
    (arcb((-.72, -.42), 1.38, .075, -2, 58), .70, .95),
    (flame(-.54, -.32, .38, -45), 1, 1),
    (star(4, .26, .06, .74, .54), 1, 1),
])
icon('mag2', 'fire', [
    (chevron(-.44, -.12, .74, 24), .22, .62),
    (chevron(-.10, .00, .86, 24), .55, .94),
    (flame(.36, .16, .64, -36), .95, 1),
    (seg((-.84, .16), (-.34, .36), .012, .042), .45, .9),
    (seg((-.80, -.44), (-.24, -.22), .012, .042), .45, .9),
    (star(4, .24, .05, .60, .42), 1, 1),
])
icon('mag3', 'fire', [
    # Inferno Cataclismico: meteora affilata in picchiata + anello d'impatto + lingue di fuoco
    (star(14, .96, .62), .22, .55),
    (np.abs(circ((-.06, -.36), .60)) - .048, .50, .95),
    (poly([(.88, .88), (.26, .48), (-.26, -.02), (-.02, -.38), (.50, .18)]), .60, 1),
    (poly([(.74, .82), (.20, .38), (-.16, -.10), (.04, -.26), (.42, .20)]), .88, 1),
    (circ((-.12, -.24), .32), .95, 1),
    (flame(-.56, .04, .44, 18), .65, .95),
    (flame(.54, -.20, .44, -22), .65, .95),
    (star(4, .36, .07, -.12, -.24), 1, 1),
])

# Banco 2 — Ghiaccio: simboli grafici distinti (Lance di Ghiaccio, Spuntoni Glaciali, Nova Glaciale, Era Glaciale)
icon('mag4', 'ice', [
    (arcb((0, -.70), .78, .055, 32, 148), .35, .88),
] + [
    (ice_lance(a, .78 if a == 0 else .68, -.58 * np.sin(np.radians(a)), -.52 + .58 * np.cos(np.radians(a))), .95 if a == 0 else (.72 if abs(a) < 40 else .50), 1)
    for a in (54, -54, 27, -27, 0)
])
icon('mag5', 'ice', [
    (ice_spike(-20, .64, -.48, -.06), .58, 1),
    (ice_spike(20, .64, .48, -.06), .58, 1),
    (ice_spike(0, .92, 0, .08), .92, 1),
    (arcb((0, -1.02), .92, .08, 42, 138), .70, 1),
    (star(4, .22, .05, -.46, .56), 1, 1),
    (star(4, .22, .05, .48, .50), 1, 1),
])
icon('mag6', 'ice', [
    (np.abs(circ((0, 0), .76)) - .042, .40, .95),
    (np.abs(circ((0, 0), .46)) - .034, .70, 1),
] + [
    (poly([(0, .92), (.13, .56), (0, .42), (-.13, .56)], *rot(a)), .85, 1)
    for a in range(0, 360, 60)
] + [
    (star(6, .34, .12), 1, 1),
])

# Banco 3 — Fulmini (mag7, mag8, mag9 invariati — già approvati nello stile dei pugnali!)
icon('mag7', 'volt', [(bolt([(-.78, -.46), (-.20, .54), (.16, -.16), (.78, .54)], .09), 1, 1), (star(4, .26, .06, -.74, -.44), .7, 1), (star(4, .30, .07, .74, .52), 1, 1)])
icon('mag8', 'volt', [(circ((0, 0), .44), .75, 1), (np.abs(circ((0, 0), .68)) - .035, .4, .9), (bolt([(-.10, .86), (.14, .24), (-.14, .18), (.08, -.86)], .08), 1, 1), (bolt([(-.86, .08), (-.22, -.12), (.22, .12), (.86, -.08)], .07), .85, 1)])
icon('mag9', 'volt', [(bolt([(.14, .94), (-.24, .16), (.16, .12), (-.16, -.88)], .13), 1, 1), (np.abs(circ((0, -.58), .44)) - .045, .5, .95), (star(4, .28, .07, -.12, -.58), 1, 1)])

# Ultimate Ghiaccio (Era Glaciale: corona glaciale + fiocco runico come dominion!) e Ultimate Fulmini (Ira di Zeus)
icon('mag10', 'ice', [
    (np.abs(circ((0, -.06), .78)) - .034, .35, .95),
    (snowflake(0, -.16, .68), .75, 1),
    (poly([(-.36, .34), (-.46, .78), (-.18, .56), (0, .92), (.18, .56), (.46, .78), (.36, .34)]), .95, 1),
    (star(4, .22, .055, 0, -.16), 1, 1),
])
icon('mag11', 'volt', [
    (star(12, .94, .58), .25, .55),
    (np.abs(circ((0, -.54), .52)) - .045, .45, .95),
    (bolt([(-.40, .92), (-.58, .22), (-.28, .18), (-.46, -.66)], .08), .70, 1),
    (bolt([(.44, .90), (.24, .20), (.54, .16), (.34, -.66)], .08), .70, 1),
    (bolt([(.06, .96), (-.18, .14), (.18, .10), (-.08, -.84)], .13), 1, 1),
    (star(4, .30, .07, -.08, -.58), 1, 1),
])

print('Generated 55 PNG icons in', OUT)
