"""Misure e forme condivise tra scultura e pittura dei mostri di Nocthara.
Segno comune: l'eclissi (disco nero, corona accesa), il contrario della luna spezzata del ninja."""
import numpy as np
from sdf import *
from human import Human
from forma import a_, nz, cp, sm
rnd = lambda i, k=0, s=0: (np.sin(np.asarray(i, float) * 127.1 + k * 311.7 + s * 74.7 + 3.1) * 43758.5453) % 1


class Corpo:
    """Umanoide: ossa di Human piu' centro e scala della testa. Z(z) porta le quote standard su questo corpo."""
    def __init__(s, K=1.28, hc=(0, -.008, .100), **k):
        s.H = Human(**k); s.J = J = {n: a_(*p) for n, p in s.H.J.items()}; s.KZ = s.H.H; s.OZ = J['pelvis'][2] - s.KZ; s.K = K; s.HC = J['head'] + a_(*hc)
        s.S, s.E, s.R, s.N, s.Q, s.G, s.A, s.T = [J[x] for x in ('sho', 'elb', 'wri', 'hnd', 'hipj', 'kne', 'ank', 'toe')]; s.B = s.H.bones; s.AX = nz(s.E - s.S); s.OUT = nz(a_(-s.AX[2], 0, s.AX[0]))
    def Z(s, z): return z * s.KZ + s.OZ
    def loc(s, g): return cp(g, x=(g.x - s.HC[0]) / s.K, y=(g.y - s.HC[1]) / s.K, z=(g.z - s.HC[2]) / s.K)   # coordinate del volto
    def W(s, x, y, z): return s.HC + a_(x, y, z) * s.K
    def arm(s, g):
        """Avambraccio sinistro: (avanzamento 0..1, distanza dall'asse, angolo: 0 dorso, + davanti)."""
        t = s.H.arm_t(g); D = s.R - s.E; r1 = (g.x - (s.E[0] + D[0] * t)) * s.OUT[0] + (g.z - (s.E[2] + D[2] * t)) * s.OUT[2]; r2 = -(g.y - (s.E[1] + D[1] * t)); return t, np.hypot(r1, r2), np.arctan2(r2, r1)
    def leg(s, g):
        t = np.clip((g.z - s.A[2]) / (s.G[2] - s.A[2]), 0, 1); x = np.abs(g.x) - (s.A[0] + (s.G[0] - s.A[0]) * t); y = -(g.y - (s.A[1] + (s.G[1] - s.A[1]) * t)); return t, np.hypot(x, y), np.arctan2(x, y)


class Ragno:
    """Otto zampe ad ago, corpo, addome; il volto e' una maschera inclinata verso l'alto."""
    K = 1.0; HC = a_(0, -.400, .655); RT = rot(-34); ZAMPE = ((-52, 1.0), (-16, .88), (20, .9), (54, 1.08)); AB = a_(0, .43, .70); AR = a_(.285, .315, .275)
    def zampa(s, i):
        an, L = s.ZAMPE[i]; dx, dy = np.cos(np.radians(an)), np.sin(np.radians(an)); return [a_(.12 * dx, -.08 + .16 * dy, .53), a_(.42 * dx * L, -.08 + .46 * dy * L, .88), a_(.78 * dx * L, -.08 + .82 * dy * L, .48), a_(1.02 * dx * L, -.08 + 1.06 * dy * L, .0)]
    def __init__(s):
        B = s.B = {'root': (None, (0, 0, 0), (0, .15, 0)), 'body': ('root', (0, 0, .52), (0, -.22, .54)), 'abd': ('body', (0, .1, .56), (0, .6, .66)), 'head': ('body', (0, -.22, .54), (0, -.42, .5))}
        for i in range(4):
            p = s.zampa(i)
            for sd, m in (('l', 1), ('r', -1)):
                for k in range(3): B[f'leg{i}_{k}_{sd}'] = ('body' if k == 0 else f'leg{i}_{k-1}_{sd}', tuple(p[k] * (m, 1, 1)), tuple(p[k + 1] * (m, 1, 1)))
    def loc(s, g): q = Grid.xf(g, s.HC, s.RT); return cp(q, x=q.x / s.K, y=q.y / s.K, z=q.z / s.K)
    def W(s, x, y, z): return s.HC + s.RT @ a_(x, y, z) * s.K


class Segugio:
    """Quadrupede: ossa del vecchio segugio, testa grande da pesce degli abissi."""
    K = 1.0; HC = a_(0, -.80, 1.05); LG = {'f': [(.15, -.34, .84), (.17, -.28, .52), (.17, -.34, .24), (.17, -.42, .03)], 'b': [(.13, .40, .78), (.16, .28, .48), (.16, .50, .28), (.16, .42, .03)]}
    def __init__(s):
        B = s.B = {'root': (None, (0, 0, 0), (0, .15, 0)), 'hips': ('root', (0, .42, .80), (0, .15, .82)), 'spine': ('hips', (0, .15, .82), (0, -.2, .88)), 'chest': ('spine', (0, -.2, .88), (0, -.45, .95)), 'neck': ('chest', (0, -.45, .95), (0, -.65, 1.05)), 'head': ('neck', (0, -.65, 1.05), (0, -1.0, .95)), 'jaw': ('head', (0, -.68, .98), (0, -.95, .88)), 'tail0': ('hips', (0, .5, .82), (0, .7, .72)), 'tail1': ('tail0', (0, .7, .72), (0, .92, .6))}
        for n, p in s.LG.items():
            for sd, m in (('l', 1), ('r', -1)):
                for k in range(3): B[f'{n}{k}_{sd}'] = (('chest' if n == 'f' else 'hips') if k == 0 else f'{n}{k-1}_{sd}', (p[k][0] * m, p[k][1], p[k][2]), (p[k + 1][0] * m, p[k + 1][1], p[k + 1][2]))
    SC = 1.30; PC = a_(0, -.620, .985)   # testa ingrandita attorno al collo
    def zt(s, p): return s.PC + (np.asarray(p, float) - s.PC) * s.SC
    def lt(s, g): return [(q - c) / s.SC + c for q, c in zip((g.x, g.y, g.z), s.PC)]
    def W(s, x, y, z): return s.HC + a_(x, y, z)


class Oracolo(Corpo):
    """Quattro braccia: il secondo paio nasce dalle costole; l'aureola ha un osso suo dietro il capo."""
    def __init__(s):
        super().__init__(K=1.86, hc=(0, -.020, .165), H=1.75, W=1.40, B=.88, arm=1.15, leg=1.1); J = s.J; s.S2 = a_(.175, .040, 2.500); d = nz(a_(np.cos(np.radians(64)), .02, -np.sin(np.radians(64)))); s.E2 = s.S2 + d * .52; s.R2 = s.E2 + nz(d + a_(.05, -.10, 0)) * .47; s.N2 = s.R2 + nz(d + a_(.05, -.10, 0)) * .175; s.HO = a_(0, .230, 3.330)
        for sd, m in (('l', 1), ('r', -1)):
            for n, par, a, b in (('uarm2', 'chest', s.S2, s.E2), ('farm2', 'uarm2_', s.E2, s.R2), ('hand2', 'farm2_', s.R2, s.N2)): s.B[f'{n}_{sd}'] = (par + sd if par[-1] == '_' else par, tuple(a * (m, 1, 1)), tuple(b * (m, 1, 1)))
        s.B['halo'] = ('head', tuple(s.HO), tuple(s.HO + (0, 0, .3)))
    def secondo(s):
        """Lo stesso corpo visto dal secondo braccio."""
        import copy
        b = copy.copy(s); b.S, b.E, b.R, b.N = s.S2, s.E2, s.R2, s.N2; b.AX = nz(b.E - b.S); b.OUT = nz(a_(-b.AX[2], 0, b.AX[0])); return b


class Arma:
    """Arma: nessuno scheletro, tutto riferito all'impugnatura."""
    K = KZ = 1.0; HC = a_(0, 0, 0)
    def __init__(s): s.B = {'root': (None, (0, 0, 0), (0, .15, 0))}
    def Z(s, z): return z


CORPI = dict(**{n: Arma for n in ('sword', 'shield', 'bow', 'arrow', 'greatsword', 'staff', 'kingsword', 'maul', 'scythe')}, corrupted=dict(K=1.42, hc=(0, -.016, .086), H=1.0, W=1.02, B=.92, arm=1.06, hunch=.07), hound=Segugio, mage=dict(K=1.40, hc=(0, -.010, .090), H=1.04, W=.92, B=.85, hunch=.04), specter=dict(K=1.30, hc=(0, -.018, .098), H=1.08, W=.95, B=.80, arm=1.2, hunch=.05), golem=dict(K=2.20, hc=(0, -.090, .100), H=1.35, W=1.75, B=2.0, arm=1.28, leg=.82, hunch=.14), demon=dict(K=1.56, hc=(0, -.020, .100), H=1.2, W=1.42, B=1.62, arm=1.12, hunch=.07),
    boss_king=dict(K=2.45, hc=(0, -.030, .170), H=1.9, W=1.85, B=1.2, arm=1.1, head=1.45, hunch=.1), boss_jailer=dict(K=2.55, hc=(0, -.040, .250), H=1.75, W=1.85, B=2.1, arm=1.18, leg=.86, head=1.35, hunch=.18), boss_oracle=lambda: Oracolo(),
    knight=dict(K=1.36, hc=(0, -.010, .098), H=1.06, W=1.16, B=1.15), skeleton=dict(K=1.52, hc=(0, -.012, .098), H=1.0, W=1.10, arm=1.05, hunch=.025), archer=dict(K=1.44, hc=(0, -.016, .096), H=1.0, W=.98, arm=1.07, hunch=.045), spider=Ragno)
def corpo(n): c = CORPI[n]; return c() if callable(c) else Corpo(**c)
_cape = lambda B, y, L, w, n=3, q=.13: [(f'cape{i}', 'chest', (x, y, B.J['chest'][2] + q * B.KZ), (x * .15 / L, .025 / L, -1), L, n, 0.) for i, x in enumerate((-w, 0, w))]
CATENE = dict(   # mostro -> ossa di stoffa: B -> [(nome, genitore, origine, direzione, passo, quante, caduta)]
    archer=lambda B: [('capeT', 'head', B.W(0, .275, .135), (0, .62, -.78), .130, 3, .45)],
    corrupted=lambda B: [('capeTA', 'chest', (-.055, .125, B.Z(1.50)), (-.22, .50, -.85), .20, 4, .15), ('capeTB', 'chest', (.060, .125, B.Z(1.49)), (.30, .46, -.85), .17, 4, .15), ('capeSL', 'pelvis', (.050, .150, B.Z(1.03)), (.25, .28, -.95), .17, 3, .1), ('capeSR', 'pelvis', (-.045, .150, B.Z(1.03)), (-.20, .30, -.95), .20, 3, .1)],
    knight=lambda B: _cape(B, .185, .27, .15), mage=lambda B: _cape(B, .150, .30, .13), specter=lambda B: _cape(B, .135, .30, .14), demon=lambda B: _cape(B, .215, .28, .15))
CATENE.update(boss_king=lambda B: _cape(B, .300, .70, .33), boss_oracle=lambda B: _cape(B, .190, .58, .20) + [(f'capeH{n}', 'head', B.W(x, y, z), d, .27, 4, .12) for n, x, y, z, d in (('B', 0, .110, -.02, (0, .22, -1)), ('L', .085, .070, -.02, (.22, .20, -1)), ('R', -.085, .070, -.02, (-.22, .20, -1)), ('FL', .088, -.040, -.03, (.16, -.10, -1)), ('FR', -.088, -.040, -.03, (-.16, -.10, -1)))])


def crani_re(B):
    """Teschi del re ossario: nome -> (centro, rotazione, scala, ossa). Li leggono scultura e pittura."""
    S, Z = B.S, B.Z; R_ = lambda y, p=0, r=0: np.asarray(rot(0, 0, y), float) @ np.asarray(rot(p, 0, 0), float) @ np.asarray(rot(0, r, 0), float); sp = {'clav_l': .5, 'uarm_l': .5}
    return dict(mucchio0=(S + a_(.125, -.105, .185), R_(28, -6, 4), 1.52, sp), mucchio1=(S + a_(.300, -.020, .060), R_(74, 2, 8), 1.16, sp), mucchio2=(S + a_(.150, .125, .190), R_(140, -4, -6), 1.18, sp), mucchio3=(S + a_(.255, -.170, -.010), R_(38, 8, -14), .92, sp), mucchio4=(S + a_(.290, .150, .020), R_(118, 6, 10), .98, sp), mucchio5=(S + a_(.020, .020, .270), R_(-8, -16, 6), .90, sp),
        fibbia=(a_(0, -.275, Z(.985)), R_(0, 4), 1.10, {'pelvis': 1.}), pendente0=(a_(.300, -.195, 1.560), R_(22, 0, 8), .80, {'pelvis': .7, 'thigh_l': .3}), pendente1=(a_(.350, -.150, 1.330), R_(40, 0, -6), .72, {'pelvis': .6, 'thigh_l': .4}), pendente2=(a_(-.330, -.165, 1.500), R_(-30, 0, -6), .78, {'pelvis': .7, 'thigh_r': .3}), ginocchio_l=(B.G + a_(.004, -.115, .030), R_(6, 6), .92, {'shin_l': .75, 'thigh_l': .25}), ginocchio_r=((B.G + a_(.004, -.115, .030)) * (-1, 1, 1), R_(-6, 6), .92, {'shin_r': .75, 'thigh_r': .25}))


def recluso(B):
    """Il teschio nella gabbietta di Maelkor."""
    X = np.asarray(rot(0, 24), float); return B.S + a_(.155, -.005, .115) + X @ a_(.010, -.030, .060), np.asarray(rot(0, 0, 38), float) @ np.asarray(rot(-4, 10, 0), float), 1.38


def cella(q):
    """Testa di Maelkor: una torretta di pietra con la porta sbarrata. Distanze (in coordinate della testa) che servono a scolpire e a dipingere."""
    ax, ay, z = np.abs(q.x), np.abs(q.y), q.z; f = np.interp(np.asarray(z).ravel(), [-.150, -.122, -.112, .074, .090, .150], [1.13, 1.13, 1.0, .985, 1.13, 1.15]).reshape(np.shape(z)); m = np.maximum(np.maximum(ax / f - .089, ay / f - .085), ((ax + ay) / f) * .7071 - .1075)
    fronte = ay / .085 > ax / .089; p = np.where(fronte, q.x, q.y); r = np.floor((z + .112) / .0372); bz = (z + .112) / .0372 - r; bx = p / .062 + .5 * (r % 2) + .25; i = np.floor(bx); fx = bx - i; giunto = np.minimum(np.minimum(bz, 1 - bz) * .0372, np.minimum(fx, 1 - fx) * .062); idx = i * 7 + r * 13 + fronte * 5 + (q.y > 0) * 3 + (q.x > 0) * 2 * (~fronte)
    porta = np.maximum(np.where(z < .010, ax - .054, np.hypot(ax, z - .010) - .054), -.116 - z); fin = np.maximum(np.where(z < .012, ax - .037, np.hypot(ax, z - .012) - .037), -.018 - z); c = z + .062; toppa = np.minimum(np.hypot(ax, c) - .0125, np.maximum(ax - .0065 - .20 * np.clip(-c, 0, 1), np.maximum(c, -.034 - c)))
    return dict(muro=m, f=f, giunto=giunto, idx=idx, riga=r, porta=porta, finestra=fin, toppa=toppa)


CAP = dict(mage=dict(tip=((0, .075, .110), (0, .140, .165), (0, .165, .225)), tr=(.072, .040, .012), r=(.082, .116), gola=.100, sd=4), specter=dict(tip=((0, .050, .095), (0, .100, .090), (0, .150, .040)), tr=(.085, .080, .070), r=(.098, .160), gola=.150, sd=5, pieghe=.8, orlo=.0070), corrupted=dict(tip=((0, .075, .100), (0, .150, .125), (0, .205, .100)), tr=(.076, .050, .026), r=(.086, .118), gola=.092, sd=2), archer=dict(tip=((0, .085, .110), (0, .185, .160), (0, .275, .145)), tr=(.074, .040, .018), r=(.066, .108), gola=.115))


# ------------------------------------------------ stoffe
def falde(u, v, nf, sd=0):
    """Pieghe a lama di una stoffa che cade. u 0..1 lungo il giro, v 0..1 dall'alto: (rilievo -.5...5, distanza dal solco in frazioni di piega, forza, distanza dalla cresta)."""
    q = u * nf + (.24 * np.sin(4 * np.pi * u + sd) + .12 * np.sin(10 * np.pi * u + sd * 3)) * (.35 + .65 * v) + sd * .37; i = np.floor(q); f = q - i; j = i % nf
    k = (.50 + .50 * rnd(j, 1, sd)) * np.clip((v - .30 * rnd(j, 2, sd)) / .35, 0, 1); c = .66 + .16 * rnd(j, 3, sd); h = np.where(f < c, f / c, (1 - f) / (1 - c)); return h * h * (3 - 2 * h) - .5, np.where(f < .5, f, f - 1), k, f - c


def punte(u, n, sd=0, lo=.76, hi=1.06):
    """Orlo tagliato a lame: lunghezza relativa della stoffa in u."""
    q = np.asarray(u, float) * n + sd * .31; i = np.floor(q); f = q - i; t = .30 + .42 * rnd(i % n, 4, sd); g = np.where(f < t, (t - f) / t, (f - t) / (1 - t)); return hi - .10 * rnd(i % n, 6, sd) - (hi - lo) * (.60 + .40 * rnd(i % n, 5, sd)) * g ** 1.25


# ------------------------------------------------ teschio (coordinate locali della testa)
def denti(m, cy, rx, ry, z0, z1, n=9, passo=24., r=.0075, k=.0016):
    """Arcata di denti a blocchi tra le quote z0 e z1."""
    an = np.arctan2(m.x / rx, -(m.y - cy) / ry); e = np.abs(np.hypot(m.x / rx, (m.y - cy) / ry) - 1) * rx - r; p = np.radians(passo); gv = np.abs((an / p + (.5 if n % 2 == 0 else 0) + .5) % 1 - .5); gv = (.5 - gv) * p * rx
    return smax(smax(e, np.abs(m.z - (z0 + z1) / 2) - abs(z1 - z0) / 2 + .0016 * np.clip(1 - gv / .004, 0, 1), .002), np.maximum(k - gv, np.abs(an) - p * n / 2), .0014)


def cranio(q):
    """Calotta a lampadina: larga in alto, tempie rientrate."""
    m = q.mirror(); d = ell(m, (0, .016, .040), (.084, .101, .087)); return smax(d, plane(m, (1, -.10, -.42), .0660), .020)


def teschio(q, ira=1.):
    """Cranio senza mandibola: orbite grandi, sopracciglia a taglio, zigomi sporgenti."""
    m = q.mirror(); d = cranio(q); d = smin(d, box(m, (0, -.050, -.018), (.043, .038, .040), .018), .018); d = smin(d, cone(m, (.034, -.073, -.021), (.071, -.018, -.008), .0135, .0100), .007)
    d = smin(d, cone(m, (.007, -.0900, .0275 - .009 * ira), (.061, -.066, .0345 + .008 * ira), .0125, .0125), .007); d = smax(d, -ell(m, (.0325, -.092, .0020), (.0240, .036, .0205), rot(0, 14 * ira, 0)), .0035)
    d = smax(d, -ell(m, (.0070, -.099, -.0290), (.0072, .024, .0140), rot(0, -17, 0)), .002); d = smax(d, -ell(m, (.0840, -.020, .012), (.0150, .028, .026)), .008); return np.minimum(d, denti(m, -.048, .0350, .0400, -.0690, -.0475))


def mandibola(q, apri=.010):
    """Mandibola quadrata con i denti di sotto."""
    m = cp(q.mirror(), z=q.z + apri, y=q.y + apri * .25); d = path(m, [(.0590, -.002, .000), (.0560, -.010, -.066), (.0240, -.0730, -.0970), (0, -.0790, -.0985)], [.0110, .0150, .0150, .0160], .012); d = smin(d, box(m, (0, -.0830, -.1010), (.0185, .0120, .0120), .007), .008)
    return np.minimum(d, denti(m, -.045, .0335, .0375, -.0885, -.0690, 8, 25.))


def colata(q, d, z0, gocce, s=.0085, al=(0, .016)):
    """Cera colata su una superficie d: orlo a z0 e gocce (angolo, lunghezza, larghezza in radianti)."""
    th = np.arctan2(q.x - al[0], -(q.y - al[1])); lo = z0 + .006 * np.sin(th * 4 + 1) + 0 * q.z
    for a, L, w in gocce: x = np.angle(np.exp(1j * (th - a))) / w; lo = np.minimum(lo, z0 - L * np.sqrt(np.clip(1 - x * x, 0, 1)))
    return smax(d - s - .0045 * np.exp(-((q.z - lo - .007) / .009) ** 2), (lo - q.z) * .75, .005)


def fiamma(g, p, h, r, s=0):
    """Fiamma a goccia, appena piegata."""
    p = a_(*p); b = a_(.16 * np.sin(s * 2.1), .12 * np.cos(s * 1.3), 1) * h; return path(g, [p + (0, 0, r * .8), p + b * .42 + (0, 0, r * .3), p + b * .74, p + b], [r * .80, r * .98, r * .48, r * .05], r * .35)


def candela(g, p, r, h, s=0):
    """Mozzicone di cera: orlo consumato e due colature lungo il fianco."""
    p = a_(*p); th = np.arctan2(g.x - p[0], g.y - p[1]); top = p[2] + h + .12 * r * np.sin(th * 2 + s); d = np.hypot(g.x - p[0], g.y - p[1]) - r - .10 * r * np.sin((g.z - p[2]) * 130 + s); d = smax(d, np.maximum(g.z - top, p[2] - .02 - g.z), .20 * r)
    d = smax(d, -ell(g, p + (0, 0, h + .10 * r), (.66 * r, .66 * r, .42 * r)), .10 * r)
    for i in range(3): a = s * 1.7 + i * 2.2; e = a_(np.sin(a), np.cos(a), 0) * r * .98; d = smin(d, cone(g, p + e + (0, 0, h * .96), p + e * 1.10 + (0, 0, h * (.62 - .22 * i)), r * .26, r * .36), .16 * r)
    return d


def osso(m, a, b, r, ea=1.5, eb=1.4, pinch=.24, lat=None):
    """Osso lungo: fusto stretto al centro, due nodi a ogni capo."""
    a, b = a_(*a), a_(*b); L = np.linalg.norm(b - a); d = (b - a) / L; t = np.clip(((m.x - a[0]) * d[0] + (m.y - a[1]) * d[1] + (m.z - a[2]) * d[2]) / L, 0, 1); o = cone(m, a, b, r, r) + r * pinch * np.sin(np.pi * t); s = nz(np.cross(d, a_(0, 1, 0))) if lat is None else a_(*lat)
    for p, e, g in ((a, ea, 1), (b, eb, -1)):
        if e: c = p + d * g * r * .35; o = smin(o, np.minimum(sphere(m, c + s * r * .66, r * e * .74), sphere(m, c - s * r * .66, r * e * .74)), r * .5)
    return o


# ------------------------------------------------ volti, cappucci, oggetti
def maschera(q, w=.076, h=.112, naso=1., mento=.0, labbra=1., occhi=(.0330, .0100, .0225, .0088, 10), sopr=1.):
    """Volto di porcellana a piani larghi. occhi = (x, z, mezza larghezza, mezza altezza, gradi)."""
    m = q.mirror(); d = ell(m, (0, .020, .010), (w, .098, h)); d = smin(d, ell(m, (0, -.040, -.058 - mento), (w * .60, .042, .052)), .030); d = smin(d, cone(m, (.012, -.0790, .0330), (w * .80, -.044, .0400), .0095 * sopr, .0075 * sopr), .014)
    d = smin(d, cone(m, (0, -.0760, .0280), (0, -.0990, -.0190), .0060, .0112), .010) if naso else d; d = smin(d, ell(m, (.043, -.0540, -.0220), (.0215, .018, .017)), .018); x, z, a, b, an = occhi; d = smax(d, -ell(m, (x, -.104, z), (a, .030, b), rot(0, an, 0)), .005)
    if labbra: zl = -.0530 - mento * .6; d = smin(d, ell(m, (0, -.0790, zl), (.0190 * labbra, .0090, .0060)), .004); d = smin(d, ell(m, (0, -.0770, zl - .0115), (.0150 * labbra, .0095, .0068)), .004); d = smax(d, -ell(m, (0, -.0900, zl - .0052), (.0200 * labbra, .0080, .0013)), .0015)
    return d


def bocca_cap(q, c=(0, .002), r=(.068, .100)):
    """Bordo dell'apertura del cappuccio: distanza (negativa dentro l'apertura), forma a mandorla con la punta in alto."""
    x, z = np.abs(q.x) / r[0], (q.z - c[1]) / r[1]; return (np.hypot(x * (1 + .30 * np.clip(z, 0, 1.2)), z) - 1) * r[0]


def cappuccio(q, tip=((0, .090, .150), (0, .185, .205), (0, .260, .190)), tr=(.078, .040, .017), sp=.0095, r=(.068, .100), gola=.115, orlo=.0095, pieghe=1., sd=0):
    """Cappuccio a punta: guscio di stoffa, bordo arrotolato, pieghe che partono dalla punta."""
    m = q.mirror(); d = ell(m, (0, .024, .030), (.106, .120, .118)); d = smin(d, path(m, list(tip), list(tr), .035), .055); d = smin(d, ell(m, (0, .012, -.115), (.086, .096, gola)), .055); d = smin(d, ell(m, (0, -.066, .078), (.060, .058, .040)), .040); b = bocca_cap(q, r=r)
    t = np.arctan2(q.x, q.z - .01 + .25 * q.y); f = np.clip((q.y + .055) / .06, 0, 1); k = (t / np.pi * 4.5 + .5 + .18 * np.sin(t * 3 + sd) + 1.2 * q.y) % 1; d = d - pieghe * .0085 * f * (np.where(k < .7, k / .7, (1 - k) / .3) - .5) - pieghe * .005 * np.sin(q.z * 46 + 2.5 * np.cos(t * 2) + sd) * f * np.clip((-.03 - q.z) / .05, 0, 1)
    sh = smax(smax(d, -(d + sp), .003), -np.maximum(b, q.y - .030), .004); return np.minimum(sh, np.sqrt(np.maximum(np.abs(d + sp * .4) - .0012, 0) ** 2 + np.maximum(np.abs(b) - .0012, 0) ** 2 + (9 * np.clip(q.y - .010, 0, 1)) ** 2) - orlo) if orlo else sh


def bande(p, c, ax, N=9, sd=0):
    """Filo avvolto a fasce su un ellissoide: per ogni punto la fascia in cima -> (altezza 0..1, indice, coordinata lungo la fascia, distanza dal bordo)."""
    d = (p - c) / ax; d = d / (np.linalg.norm(d, axis=-1, keepdims=True) + 1e-9); H = np.zeros(d.shape[:-1]); I = np.full(d.shape[:-1], -1); S = np.zeros_like(H); E = np.full_like(H, 1.)
    for i in range(N):
        a = rnd(i, 1, sd) * 2 * np.pi; z = .75 * (rnd(i, 2, sd) * 2 - 1); n = a_(np.sqrt(1 - z * z) * np.cos(a), np.sqrt(1 - z * z) * np.sin(a), z); o = .55 * (rnd(i, 3, sd) - .5); w = .20 + .12 * rnd(i, 4, sd); s = d @ n - o; m = np.abs(s) < w; H = np.where(m, (i + 1) / N, H); I = np.where(m, i, I); S = np.where(m, s, S); E = np.where(m, w - np.abs(s), E)
    return H, I, S, E


def freccia(p, d, L, r=.0062, pl=.085, pw=.026, giro=.4, punta=0.):
    """Freccia piantata: p punto d'ingresso, d verso la cocca. Lista di pezzi (v, facce, attr, uv); attr = (avanzamento, traverso, 0 asta / 1 piuma / 2 punta, rovescio)."""
    from forma import tubo, slab
    p, d = a_(*p), nz(a_(*d)); e1 = nz(np.cross(d, a_(.3, .2, 1))); e2 = np.cross(d, e1); o = [tubo([p, p + d * L], [r, r], 6, 2, k=0)]
    for i in range(3):
        a = giro + i * 2.094; n = e1 * np.cos(a) + e2 * np.sin(a); s, w = np.meshgrid(np.linspace(0, 1, 5), np.linspace(0, 1, 3), indexing='ij'); q = p + d * (L - .012 - pl * (1 - s) - .018 * w * (1 - s))[..., None] + n * (r * .6 + pw * w * np.sin(np.clip(s * 1.25 + .12, 0, 1) * np.pi * .5) ** .6)[..., None]; v, f, at, u = slab(q, .0042, np.stack([s.ravel(), w.ravel(), np.ones(s.size)], 1)); o.append((v, f, at, u))
    if punta: q = p - d * punta; o.append(tubo([q, q + d * punta * .55, p], [.0004, r * 2.6, r * .8], 4, 3, k=2))
    return o


def catena(P, r=.034, w=.010, n=22, sch=.62, m=5, nr=12):
    """Catena ad anelli alternati lungo i punti P: lista di pezzi."""
    from forma import curve, tubo
    c = curve(P, 200); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]); o = []
    for i in range(n):
        t = np.linspace(0, L[-1], n)[i]; q = a_(*[np.interp(t, L, c[:, k]) for k in range(3)]); d = nz(a_(*[np.interp(min(t + .01, L[-1]), L, c[:, k]) - np.interp(max(t - .01, 0), L, c[:, k]) for k in range(3)])); R_ = look(d); e = R_[:, i % 2] if True else 0; a = np.linspace(0, 2 * np.pi, nr + 1); o.append(tubo(q + np.outer(np.cos(a), d) * r + np.outer(np.sin(a), e) * r * sch, [w, w], m, None, k=i, chiuso=True))
    return o


def fune(g, c, R, r, n=14, sy=1., RT=None, onda=None):
    """Fune ritorta ad anello, tre trefoli."""
    q = g.xf(c, RT); a = np.arctan2(q.x, -q.y / sy); rho = np.hypot(q.x, q.y / sy) - R; z = q.z - (onda(a) if onda else 0); d = None
    for k in range(3): ph = n * a + k * 2.0944; e = np.hypot(rho - r * .52 * np.cos(ph), z - r * .52 * np.sin(ph)) - r * .60; d = e if d is None else smin(d, e, r * .10)
    return d


def corallo(p, d, L, r, liv=3, sd=0, apre=.55):
    """Ramo di corallo che si biforca: lista di tubi. attr k = livello."""
    from forma import tubo
    R_ = np.random.default_rng(sd); o = []
    def ramo(p, d, L, r, l):
        d = nz(d); e = nz(np.cross(d, R_.normal(size=3))); q = p + d * L * .5 + e * L * .10; f = p + d * L; o.append(tubo([p - d * r * .6, q, f], [r, r * .80, r * (.62 if l else .42)], 7 if l > 1 else 6, 4, k=l))
        if l:
            for s_ in (1, -1): a = R_.uniform(.8, 1.25) * apre; ramo(f - d * r * .3, d * np.cos(a) + s_ * e * np.sin(a) + a_(0, 0, .16), L * R_.uniform(.62, .84), r * .64, l - 1)
    ramo(a_(*p), a_(*d), L, r, liv); return o


def cirripedi(L, m=8):
    """Denti di cane: coni tronchi scavati. L = [(centro, normale, raggio)...]"""
    from forma import tornio
    return [tornio(a_(*c) - nz(a_(*n)) * r * .25, n, [(r * 1.0, 0), (r * .92, r * .30), (r * .62, r * .98), (r * .50, r * 1.02), (r * .40, r * .78), (0, r * .50)], m, i) for i, (c, n, r) in enumerate(L)]


def elmo(q):
    """Elmo chiuso a campana con la prua davanti (coordinate locali della testa)."""
    ax = np.abs(q.x); y = q.y - .004; s = 1 - .22 * np.clip((q.z - .03) / .13, 0, 1) ** 2 + .05 * np.clip((-.04 - q.z) / .09, 0, 1); d = (((ax / (.104 * s)) ** 2.4 + (np.abs(y) / (.118 * s)) ** 2.4) ** (1 / 2.4) - 1) * .104; pr = np.maximum(ax * .74 - y * .67 - .098 * s, y - .02); d = smin(d, pr, .012); return smax(smax(d, ell(q, (0, .0, .010), (.145, .165, .158)), .030), -.132 - .22 * q.y - q.z, .004)


def mano_aperta(B, g, k=1., r=.0125, L=1., curva=1., pal=1.):
    """Mano artigliata, dita larghe e appena piegate: (campo, punte delle dita [(da, a)])."""
    W, ax, up = B.R, nz(B.N - B.R), B.OUT; k = k * B.KZ; d = cone(g, W, W + ax * .060 * k * pal, .024 * k, .037 * k, (up, .55)); un = []
    for i in range(4):
        y = (-.034 + .0225 * i) * k; l = (1, 1.12, 1.06, .88)[i] * L; b = W + ax * .064 * k * pal + a_(0, y, 0); p1 = b + ax * .044 * k * l + up * .016 * k + a_(0, y * .30, 0); p2 = p1 + ax * .036 * k * l - up * .012 * k * curva + a_(0, y * .15, 0); p3 = p2 + ax * .020 * k * l - up * .026 * k * curva; d = smin(d, path(g, [b, p1, p2, p3], [r * 1.10 * k, r * 1.05 * k, r * .92 * k, r * .70 * k], .003), .006 * k); un.append((p3, nz(ax * .55 - up * .85 * curva)))
    b = W + ax * .020 * k + a_(0, -.030 * k, 0); p1 = b + ax * .030 * k - a_(0, .034 * k, 0) - up * .010 * k; p2 = p1 + ax * .034 * k * L - a_(0, .008 * k, 0) - up * .018 * k; un.append((p2, nz(ax * .7 - up * .7))); return smin(d, path(g, [b, p1, p2], [r * 1.35 * k, r * 1.15 * k, r * .80 * k], .004), .008 * k), un


def masso(g, c, ax, N=15, sd=0, R=None, k=.008, lo=.80):
    """Blocco di roccia sbozzato: intersezione di piani casuali attorno a un ellissoide."""
    q = g.xf(c, R); ax = a_(*ax); d = None
    for i in range(N): z = 1 - 2 * (i + .5) / N; a = i * 2.39996 + sd * 1.7; n = a_(np.sqrt(1 - z * z) * np.cos(a), np.sqrt(1 - z * z) * np.sin(a), z); n = nz(n + .35 * (a_(rnd(i, 1, sd), rnd(i, 2, sd), rnd(i, 3, sd)) - .5)); e = q.x * n[0] + q.y * n[1] + q.z * n[2] - np.linalg.norm(ax * n) * (lo + (1 - lo) * rnd(i, 4, sd)); d = e if d is None else smax(d, e, k)
    return d


def cubo(c, h, R=None, bev=.08, k=0.):
    """Cristallo di sale: cubo smussato. attr = (u, v della faccia -1..1, k, semilato in metri). h = semilato (o terna)."""
    h = np.ones(3) * h if np.ndim(h) == 0 else a_(*h); R = np.eye(3) if R is None else R; V, Q, A, U_ = [], [], [], []; idx = {}; b = bev * h.min()
    for ax in range(3):
        for s in (1, -1):
            e = [(ax + 1) % 3, (ax + 2) % 3]; f = []
            for a, d in ((-1, -1), (1, -1), (1, 1), (-1, 1)): p = np.zeros(3); p[ax] = s * h[ax]; p[e[0]] = a * (h[e[0]] - b); p[e[1]] = d * (h[e[1]] - b); f.append(len(V)); idx[(ax, s, a, d)] = len(V); V.append(p); A.append((a, d, k + .1 * ax + .05 * (s > 0), h.min()))
            Q.append(f if s > 0 else f[::-1]); u = np.array([(-1, -1), (1, -1), (1, 1), (-1, 1)], float) * (h[e[0]], h[e[1]]); u = u if s > 0 else u[::-1]; U_.append(u - u.min(0) + (len(Q) * h.max() * 2.2, 0))
    sg = lambda ax, s, o, t: idx[(ax, s) + ((o[(ax + 1) % 3], o[(ax + 2) % 3]))]
    for ax in range(3):   # smussi lungo gli spigoli
        a1, a2 = (ax + 1) % 3, (ax + 2) % 3
        for s1 in (1, -1):
            for s2 in (1, -1):
                P = []
                for t in (-1, 1): o = {ax: t, a1: s1, a2: s2}; P.append((sg(a1, s1, o, t), sg(a2, s2, o, t)))
                q = [P[0][0], P[1][0], P[1][1], P[0][1]]; n = np.cross(V[q[1]] - V[q[0]], V[q[3]] - V[q[0]]); m = V[q[0]] + V[q[2]]; q = q if n @ m > 0 else q[::-1]; Q.append(q); U_.append(np.array([(0, 0), (.002, 0), (.002, .002), (0, .002)]) + (-.004, 0))
    for sx in (1, -1):
        for sy in (1, -1):
            for sz in (1, -1): o = {0: sx, 1: sy, 2: sz}; q = [sg(0, sx, o, 0), sg(1, sy, o, 0), sg(2, sz, o, 0)]; n = np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]]); q = q if n @ a_(sx, sy, sz) > 0 else q[::-1]; Q.append(q + [q[-1]]); U_.append(np.array([(0, 0), (.002, 0), (.002, .002), (.002, .002)]) + (-.004, .004))
    from forma import uv4
    return np.array(V) @ np.asarray(R, float).T + a_(*c), np.array(Q), np.array(A, float), uv4(np.array(U_, float))


def grappolo(c, n, s, N, sd=0, R0=None, sparso=1.):
    """Drusa di cristalli cubici: uno grande e altri piu' piccoli attorno, orientati lungo n."""
    c, n = a_(*c), nz(a_(*n)); R0 = np.asarray(look(n) if R0 is None else R0, float); o = [cubo(c + n * s * .35, s, R0 @ np.asarray(rot(8, 14, 20 + 40 * rnd(sd, 9)), float), k=0)]
    for i in range(N): a = i * 2.4 + sd; r = s * (.95 + .55 * rnd(i, 1, sd)) * sparso; h = s * (.30 + .36 * rnd(i, 2, sd)); p = c + (R0[:, 0] * np.cos(a) + R0[:, 1] * np.sin(a)) * r + n * (s * .55 * (rnd(i, 3, sd) - .35)); o.append(cubo(p, h, R0 @ np.asarray(rot(50 * (rnd(i, 4, sd) - .5), 50 * (rnd(i, 5, sd) - .5), 90 * rnd(i, 6, sd)), float), k=i + 1))
    return o


def demonio(q):
    """Testa dell'araldo: arcata a spigolo, muso corto, mascella larga, orecchie a punta."""
    m = q.mirror(); d = ell(m, (0, .022, .030), (.080, .098, .084)); d = smin(d, cone(m, (.008, -.0920, .0240), (.074, -.0560, .0580), .0165, .0120), .008); d = smin(d, cone(m, (.066, -.045, -.004), (.040, -.082, -.026), .0190, .0160), .012); d = smin(d, ell(m, (0, -.066, -.046), (.050, .046, .038)), .020); d = smin(d, path(m, [(.070, -.002, -.030), (.062, -.040, -.088), (.026, -.088, -.108), (0, -.096, -.110)], [.022, .026, .024, .026], .02), .012)
    d = smin(d, cone(m, (0, -.092, .020), (0, -.112, -.014), .0095, .0165), .008); d = smax(d, -ell(m, (.0080, -.122, -.022), (.0048, .010, .0040)), .002); d = smax(d, -ell(m, (.0350, -.104, .0060), (.0275, .030, .0130), rot(0, 20, 0)), .004); z = .010 * np.clip(m.x / .05, 0, 1) ** 2; d = smax(d, -smax(np.abs(m.z + .066 - z) - .0085, m.x - .058, .004) - 9 * (m.y > -.045), .003)
    e = cone(m, (.070, .020, .020), (.150, .060, .062), .020, .003, ((0, 1, .2), .45)); return smin(d, e, .010)
