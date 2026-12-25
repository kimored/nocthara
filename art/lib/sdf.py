"""Mini libreria SDF + surface nets (numpy puro). Convenzione Blender: Z su, fronte = -Y, sinistra pg = +X."""
import numpy as np

F = np.float32


def v3(*a):
    return np.array(a, dtype=F)


class Grid:
    def __init__(self, lo, hi, vox):
        self.lo = np.array(lo, F); self.vox = float(vox)
        n = np.ceil((np.array(hi) - self.lo) / vox).astype(int) + 1
        self.n = n
        ax = [self.lo[i] + np.arange(n[i], dtype=F) * vox for i in range(3)]
        self.x, self.y, self.z = np.meshgrid(*ax, indexing='ij', sparse=True)
        self.shape = tuple(n)

    def mirror(self):
        g = Grid.__new__(Grid); g.__dict__.update(self.__dict__); g.x = np.abs(self.x); return g

    def flipx(self):
        g = Grid.__new__(Grid); g.__dict__.update(self.__dict__); g.x = -self.x; return g

    def xf(self, loc=(0, 0, 0), rot=None):
        """Restituisce una griglia nello spazio locale di un oggetto (rot: matrice 3x3 locale->mondo)."""
        g = Grid.__new__(Grid); g.__dict__.update(self.__dict__)
        x, y, z = self.x - loc[0], self.y - loc[1], self.z - loc[2]
        if rot is not None:
            r = np.array(rot, F)
            x, y, z = (r[0, 0] * x + r[1, 0] * y + r[2, 0] * z, r[0, 1] * x + r[1, 1] * y + r[2, 1] * z,
                       r[0, 2] * x + r[1, 2] * y + r[2, 2] * z)
        g.x, g.y, g.z = x, y, z
        return g


def rot(rx=0, ry=0, rz=0):
    rx, ry, rz = np.radians([rx, ry, rz])
    cx, sx, cy, sy, cz, sz = np.cos(rx), np.sin(rx), np.cos(ry), np.sin(ry), np.cos(rz), np.sin(rz)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]); Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return (Z @ Y @ X).astype(F)


def look(d, up=(0, 0, 1)):
    """Matrice con asse Z locale lungo d."""
    d = np.array(d, float); d /= np.linalg.norm(d)
    u = np.array(up, float)
    if abs(d @ u) > .98: u = np.array([0, 1.0, 0])
    x = np.cross(u, d); x /= np.linalg.norm(x); y = np.cross(d, x)
    return np.stack([x, y, d], 1).astype(F)


# ---- primitive
def sphere(g, c, r):
    return np.sqrt((g.x - c[0]) ** 2 + (g.y - c[1]) ** 2 + (g.z - c[2]) ** 2) - r


def ell(g, c, r, R=None):
    q = g.xf(c, R)
    a = np.sqrt((q.x / r[0]) ** 2 + (q.y / r[1]) ** 2 + (q.z / r[2]) ** 2)
    b = np.sqrt((q.x / r[0] ** 2) ** 2 + (q.y / r[1] ** 2) ** 2 + (q.z / r[2] ** 2) ** 2)
    return a * (a - 1) / np.maximum(b, 1e-6)


def cone(g, a, b, ra, rb, flat=None):
    """Capsula rastremata a->b. flat=(asse,scala) schiaccia la sezione."""
    a, b = np.array(a, F), np.array(b, F)
    d = b - a; L2 = float(d @ d) + 1e-9
    px, py, pz = g.x - a[0], g.y - a[1], g.z - a[2]
    t = np.clip((px * d[0] + py * d[1] + pz * d[2]) / L2, 0, 1)
    ex, ey, ez = px - d[0] * t, py - d[1] * t, pz - d[2] * t
    if flat is not None:
        ax, s = np.array(flat[0], F), flat[1]; ax = ax / np.linalg.norm(ax)
        k = (ex * ax[0] + ey * ax[1] + ez * ax[2]) * (1 / s - 1)
        ex, ey, ez = ex + k * ax[0], ey + k * ax[1], ez + k * ax[2]
    dd = np.sqrt(ex * ex + ey * ey + ez * ez) - (ra + (rb - ra) * t)
    return dd * (flat[1] if flat is not None and flat[1] < 1 else 1)


def path(g, pts, rs, k=0.0, flat=None):
    d = None
    for i in range(len(pts) - 1):
        c = cone(g, pts[i], pts[i + 1], rs[i], rs[i + 1], flat)
        d = c if d is None else (smin(d, c, k) if k else np.minimum(d, c))
    return d


def box(g, c, h, r=0.0, R=None):
    q = g.xf(c, R)
    x, y, z = np.abs(q.x) - (h[0] - r), np.abs(q.y) - (h[1] - r), np.abs(q.z) - (h[2] - r)
    out = np.sqrt(np.maximum(x, 0) ** 2 + np.maximum(y, 0) ** 2 + np.maximum(z, 0) ** 2)
    return out + np.minimum(np.maximum(x, np.maximum(y, z)), 0) - r


def cyl(g, c, r, h, rd=0.0, R=None, r2=None):
    q = g.xf(c, R)
    rr = r if r2 is None else r + (r2 - r) * np.clip((q.z + h) / (2 * h), 0, 1)
    x = np.sqrt(q.x ** 2 + q.y ** 2) - (rr - rd); z = np.abs(q.z) - (h - rd)
    return np.minimum(np.maximum(x, z), 0) + np.sqrt(np.maximum(x, 0) ** 2 + np.maximum(z, 0) ** 2) - rd


def torus(g, c, R0, r, R=None, sy=1.0):
    q = g.xf(c, R)
    return np.sqrt((np.sqrt(q.x ** 2 + (q.y / sy) ** 2) - R0) ** 2 + q.z ** 2) - r


def plane(g, n, d):
    n = np.array(n, F); n = n / np.linalg.norm(n)
    return g.x * n[0] + g.y * n[1] + g.z * n[2] - d


def smin(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def U(*ds, k=0.0):
    r = ds[0]
    for d in ds[1:]: r = smin(r, d, k) if k else np.minimum(r, d)
    return r


def shell(d, inner, outer):
    """Guscio tra distanza inner e outer dalla superficie d."""
    return np.maximum(d - outer, inner - d)


# ---- rumore periodico/ripetibile
def _hash(i, j, k, s):
    n = (i * 374761393 + j * 668265263 + k * 2147483647 + s * 1274126177).astype(np.int64)
    n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
    return ((n ^ (n >> 16)) & 0xffff).astype(F) / 65535.0


try:   # versione compilata (python di sistema); in Blender resta quella numpy
    import numba as _nb

    @_nb.njit(nogil=True, cache=True)
    def _noise(x, y, z, s, o):
        for q in range(x.size):
            X, Y, Z = x[q], y[q], z[q]; i, j, k = np.floor(X), np.floor(Y), np.floor(Z); u, v, w = X - i, Y - j, Z - k; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); w = w * w * (3 - 2 * w); i, j, k = np.int64(i), np.int64(j), np.int64(k); r = 0.0
            for a in range(2):
                for b in range(2):
                    for c in range(2):
                        n = (i + a) * 374761393 + (j + b) * 668265263 + (k + c) * 2147483647 + s * 1274126177; n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff; r += (u if a else 1 - u) * (v if b else 1 - v) * (w if c else 1 - w) * ((n ^ (n >> 16)) & 0xffff) / 65535.0
            o[q] = r * 2 - 1
except ImportError: _noise = None


def noise(x, y, z, s=0):
    x, y, z = np.broadcast_arrays(x, y, z)
    if _noise is not None: o = np.empty(x.size, F); _noise(np.ascontiguousarray(x, np.float64).ravel(), np.ascontiguousarray(y, np.float64).ravel(), np.ascontiguousarray(z, np.float64).ravel(), int(s), o); return o.reshape(x.shape)
    i, j, k = np.floor(x), np.floor(y), np.floor(z)
    fx, fy, fz = x - i, y - j, z - k
    fx, fy, fz = [f * f * (3 - 2 * f) for f in (fx, fy, fz)]
    i, j, k = i.astype(np.int64), j.astype(np.int64), k.astype(np.int64)
    r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (fx if a else 1 - fx) * (fy if b else 1 - fy) * (fz if c else 1 - fz)
                r = r + w * _hash(i + a, j + b, k + c, s)
    return (r * 2 - 1).astype(F)


def fbm(g, f, oct=3, s=0):
    r = 0; a = 1.0; t = 0
    for o in range(oct):
        r = r + a * noise(g.x * f, g.y * f, g.z * f, s + o); t += a; a *= .5; f *= 2.03
    return r / t


# ---- mesh
def surface_nets(d, g):
    """d: campo SDF -> (verts Nx3, quads Mx4)"""
    d = np.asarray(np.broadcast_to(d, g.shape), F)
    d = np.pad(d, 1, constant_values=float(max(1.0, abs(d).max())))
    s = d < 0
    c = [s[a:s.shape[0] - 1 + a, b:s.shape[1] - 1 + b, e:s.shape[2] - 1 + e] for a in (0, 1) for b in (0, 1) for e in (0, 1)]
    cnt = sum(x.astype(np.int8) for x in c)
    act = (cnt > 0) & (cnt < 8)
    idx = np.argwhere(act)
    if len(idx) == 0: return np.zeros((0, 3), F), np.zeros((0, 4), int)
    vid = -np.ones(act.shape, np.int64); vid[act] = np.arange(len(idx))
    pos = np.zeros((len(idx), 3), F); w = np.zeros(len(idx), F)
    off = np.array([[a, b, e] for a in (0, 1) for b in (0, 1) for e in (0, 1)])
    val = np.stack([d[idx[:, 0] + o[0], idx[:, 1] + o[1], idx[:, 2] + o[2]] for o in off], 1)
    for i in range(8):
        for ax in range(3):
            if off[i][ax]: continue
            j = i + (4, 2, 1)[ax]
            a, b = val[:, i], val[:, j]
            m = (a < 0) != (b < 0)
            t = a[m] / (a[m] - b[m])
            p = np.repeat(off[i][None].astype(F), m.sum(), 0); p[:, ax] = t
            pos[m] += p; w[m] += 1
    v = (idx + pos / w[:, None] - 1) * g.vox + g.lo
    quads = []
    for ax in range(3):
        o = [0, 0, 0]; o[ax] = 1
        a = s[tuple(slice(0, s.shape[i] - o[i]) for i in range(3))]; b = s[tuple(slice(o[i], None) for i in range(3))]
        e = np.argwhere(a != b)
        if not len(e): continue
        fl = a[tuple(e.T)]
        u, w2 = [(1, 2), (2, 0), (0, 1)][ax]
        q = []
        for du, dw in ((0, 0), (-1, 0), (-1, -1), (0, -1)):
            c2 = e.copy(); c2[:, u] += du; c2[:, w2] += dw
            q.append(vid[tuple(np.clip(c2, 0, np.array(vid.shape) - 1).T)])
        q = np.stack(q, 1); q[~fl] = q[~fl][:, ::-1]
        quads.append(q)
    q = np.concatenate(quads)
    return v.astype(F), q[(q >= 0).all(1)]


def smooth_mesh(v, q, it=2, lam=.5):
    e = np.concatenate([q[:, [0, 1]], q[:, [1, 2]], q[:, [2, 3]], q[:, [3, 0]]])
    n = len(v); deg = np.bincount(e.ravel(), minlength=n).astype(F)[:, None] + 1e-6
    for i in range(it * 2):
        s = np.zeros_like(v)
        for c in range(3):
            s[:, c] = np.bincount(e[:, 0], v[e[:, 1], c], n) + np.bincount(e[:, 1], v[e[:, 0], c], n)
        v = v + (lam if i % 2 == 0 else -lam * 1.04) * (s / deg - v)
    return v
