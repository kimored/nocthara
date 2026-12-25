"""Misure condivise tra geometria e pittura del ninja. Stile proprio di Nocthara: inchiostro e luna, forme a mezzaluna e lama."""
import numpy as np
from sdf import *
from human import Human
a_ = lambda *p: np.array(p, float)
nz = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)
HM = Human(H=.97, W=1.11, B=1.0, arm=1.04, leg=1.075); J = HM.J   # gambe lunghe, busto compatto, spalle larghe
KZ = HM.H; OZ = J['pelvis'][2] - KZ
Z = lambda z: z * KZ + OZ                                          # quota del busto standard -> quota di questo corpo
K = 1.24; HC = a_(*J['head']) + (0, -.007, .114)
SHO, E, Rw, Hn = a_(*J['sho']), a_(*J['elb']), a_(*J['wri']), a_(*J['hnd'])
AX = a_(.643, 0, -.766); OUT = a_(.766, 0, .643); FW = a_(0, -1, 0)
KN, AN, TO, HJ = a_(*J['kne']), a_(*J['ank']), a_(*J['toe']), a_(*J['hipj'])


def cp(g, **k): q = Grid.__new__(Grid); q.__dict__.update(g.__dict__); q.__dict__.update(k); return q
def local(g): return cp(g, x=(g.x - HC[0]) / K, y=(g.y - HC[1]) / K, z=(g.z - HC[2]) / K)
W = lambda x, y, z: HC + a_(x, y, z) * K   # punto locale della testa -> mondo
bump = lambda z, c, w: np.exp(-((z - c) / w) ** 2)
def slim(g):
    """Vita stretta e torace largo."""
    s = 1 + .055 * bump(g.z, Z(1.37), .10) - .070 * bump(g.z, Z(1.12), .095); t = 1 - .07 * bump(g.z, Z(1.12), .10); return cp(g, x=g.x / s, y=g.y / t)


def planes(m, P, k=.010):
    d = None
    for n, p in P: n = nz(a_(*n)); q = plane(m, n, float(n @ a_(*p))); d = q if d is None else smax(d, q, k)
    return d


def headf(q, sock=True):
    """Volto a piani netti: fronte, zigomi e mascella tagliati."""
    m = q.mirror(); cran = ell(m, (0, .012, .036), (.079, .097, .090))
    blk = planes(m, [((0, -1, .05), (0, -.086, 0)), ((.58, -.81, -.05), (.044, -.083, 0)), ((1, -.12, 0), (.069, 0, 0)), ((.86, -.32, -.40), (.058, -.050, -.056)), ((.40, -.62, -.68), (.022, -.086, -.100)), ((0, -.96, -.20), (0, -.088, -.095)), ((0, .12, -1), (0, -.06, -.113)), ((0, 1, -.35), (0, .035, 0)), ((0, 0, 1), (0, 0, .055))], .008)
    d = smin(cran, blk, .018); d = smin(d, cone(m, (.004, -.0885, .0315), (.056, -.068, .0400), .0085, .007), .007)
    d = smin(d, ell(m, (.046, -.066, -.012), (.020, .015, .010), rot(0, 0, 25)), .012)
    if sock: d = smax(d, -ell(m, (.035, -.0990, .0095), (.028, .0170, .0125)), .005)
    return smin(d, cone(m, (0, -.084, .027), (0, -.1045, -.020), .0050, .0076), .010)


masktop = lambda x: -.0045 - .40 * np.clip(np.abs(x), 0, .046) + .60 * np.clip(np.abs(x) - .052, 0, 1) + .0045 * np.clip(1 - np.abs(x) / .013, 0, 1)
MF = [(-.036, -.10, 2.6, .0062), (-.061, .17, 2.1, .0070), (-.087, -.07, 1.2, .0055)]    # pieghe della maschera: quota, inclinazione, curva, profondita'
pleat = lambda x, z, i: z - MF[i][0] - MF[i][1] * x - MF[i][2] * x * x
S0, RH = a_(0, .012, .036), a_(.0835, .1015, .0955)                                      # calotta dei capelli
band_pl = lambda y, z: z - .060 + .26 * (y + .09)                                        # quota rispetto alla mezzeria della fascia
def lune2(x, z):
    """Mezzaluna della fronte, intera, appena inclinata: distanza."""
    c, k = np.cos(.16), np.sin(.16); X, Zz = x * c + z * k, -x * k + z * c; return np.maximum(np.hypot(X, Zz - .012) - .040, .0345 - np.hypot(X, Zz - .0305))
def brk(x, z): return x - .0135 - .0030 * (np.abs(((z * 95) % 1) * 2 - 1) - .5) * 2 + (z + .012) * .35   # incrinatura
# scollo incrociato: sinistra sopra destra
_n = nz(a_(.44, 0, -.15)); s1 = lambda x, z: (x - .072) * _n[0] + (z - Z(1.50)) * _n[2]
s2 = lambda x, z: (-x - .072) * _n[0] + (z - Z(1.50)) * _n[2]
STR = (a_(.882, 0, .471), .882 * .02 + .471 * Z(1.245))
strapd = lambda x, z: STR[0][0] * x + STR[0][2] * z - STR[1]
hole = lambda m: cone(m, SHO + (-.014, 0, -.02), SHO + (.15, .01, -.17), .060, .098)
OBI = ((Z(1.062), .15, .035), (Z(1.008), -.12, .036))
def farm(g):
    """Avambraccio sinistro: (campo, avanzamento 0..1, angolo dall'esterno)."""
    tt = HM.arm_t(g); A = E + 0; D = Rw - E; r1 = (g.x - (A[0] + D[0] * tt)) * OUT[0] + (g.z - (A[2] + D[2] * tt)) * OUT[2]; r2 = -(g.y - (A[1] + D[1] * tt)); return tt, np.arctan2(r2, r1)
def leg_a(x, y, z): t = np.clip((z - AN[2]) / (KN[2] - AN[2]), 0, 1); return np.arctan2(x - (AN[0] + (KN[0] - AN[0]) * t), -(y - (.012 + 0 * t)))
PF = [(.690, .95, .022, .5), (.760, -.75, .024, 1.7), (.840, .85, .026, 2.6), (.632, -.55, .018, -.8), (.905, -.5, .022, .9)]   # pieghe dei calzoni: quota, inclinazione, sfumatura, angolo

neckc = lambda q: cone(q, (0, .016, -.22), (0, .014, -.06), .052, .049)
# piastre a lama: spigolo centrale, due facce, lembo a V. Restituiscono (campo esterno, distanza dal bordo, distanza dal lembo a V)
ARR = lambda t: np.interp(np.asarray(t, float).ravel(), [-.15, .10, .28, .6, 1.], [.046, .050, .052, .041, .033]).reshape(np.shape(t))
def plate_arm(g):
    tt = HM.arm_t(g); D = Rw - E; r1 = (g.x - (E[0] + D[0] * tt)) * OUT[0] + (g.z - (E[2] + D[2] * tt)) * OUT[2]; r2 = -(g.y - (E[1] + D[1] * tt)); an = np.arctan2(r2, r1); aa = np.abs(an); r = ARR(tt); c, k = np.cos(np.radians(37)), np.sin(np.radians(37))
    v = (tt - .40 - .26 * np.clip(1 - aa / 1.45, 0, 1)) * .267; up = v < 0; top = .16 - .27 * np.clip(1 - (aa / 1.25) ** 1.5, 0, 1); ta = .25 + .75 * np.clip((tt + .11) / .30, 0, 1); rd = np.hypot(r1, r2) - r - .0105 * ta; d = smin(rd, np.maximum(r1 * c + np.abs(r2) * k - r - .0100 * ta + .014 * (1 - ta), np.abs(r2) - .034), .010) - .0045 * up * ta; ed = np.minimum(np.minimum(tt - top, .93 - tt) * .267, r1 + .004); return d, ed, v, tt, an
LRR = lambda z: np.interp(np.asarray(z, float).ravel(), [.09, .14, .40, .55], [.038, .040, .058, .061]).reshape(np.shape(z))
def plate_leg(x, y, z):
    t = np.clip((z - AN[2]) / (KN[2] - AN[2]), 0, 1); X = x - (AN[0] + (KN[0] - AN[0]) * t); Y = -(y - .012); la = np.arctan2(X, Y); al = np.abs(la); r = LRR(z); c, k = np.cos(np.radians(36)), np.sin(np.radians(36)); hw = np.interp(np.asarray(z, float).ravel(), [.118, .170, .32, .47, .52], [.05, .66, 1.12, 1.30, 1.15]).reshape(np.shape(z))
    v = z - .335 + .085 * np.clip(1 - al / 1.2, 0, 1); rd = np.hypot(X, Y) - r - .0110; d = smin(rd, np.maximum(Y * c + np.abs(X) * k - r - .0110, np.abs(X) - .040), .010) - .0050 * (v > 0); ed = np.minimum((hw - al) * .058, .520 + .024 * np.cos(la) - z); return d, ed, v, la

# sciarpa: due giri di stoffa piatta. th = angolo (0 davanti, + verso la sinistra del personaggio), s = 0 orlo alto, 1 orlo basso
TK = np.radians(150)                                                                     # il nodo, dietro la spalla sinistra
GIRI = dict(gir1=dict(n=3, A=.0190, ph=.5, dr=.40), gir2=dict(n=3, A=.0145, ph=2.1, dr=.36))
def pieghe(k, th, s):
    """Pieghe lunghe che corrono lungo il giro: (rilievo in metri, distanza dal solco in frazioni di piega, forza)."""
    G_ = GIRI[k]; q = s * G_['n'] + G_['dr'] * np.sin(th * 1.0 + G_['ph']) + .16 * np.sin(th * 2.3 + G_['ph'] * 2) - .35; f = q - np.floor(q); i = np.floor(q); st_ = .45 + .55 * np.clip(np.sin(th * 1.35 + i * 2.2 + G_['ph']) * .9 + .55, 0, 1); e = np.clip(np.minimum(s, 1 - s) / .13, 0, 1); h = np.where(f < .80, f / .80, 1 - (f - .80) / .20) - .5; return G_['A'] * h * st_ * e, np.where(f < .5, f, f - 1), st_ * e

def giacca(x, y, z):
    """Pieghe della giacca: (distanza con segno, presenza 0..1). Davanti tirano verso la cintura, dietro seguono la schiena."""
    for z0, a, sd in ((1.125, .62, 1), (1.175, .46, 1), (1.245, .30, 1), (1.12, .55, -1), (1.185, .38, -1)): X = x * sd; yield z - Z(z0) - a * (X - .075), np.clip((X - .045) / .05, 0, 1) * np.clip((.06 - y) / .05, 0, 1)
    for z0, a in ((1.20, .25), (1.30, -.18), (1.40, .12)): yield z - Z(z0) - a * x - 1.2 * x * x, np.clip((y - .02) / .03, 0, 1) * np.clip((.15 - np.abs(x)) / .05, 0, 1)
