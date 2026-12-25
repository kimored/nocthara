"""Mani del ninja: palmo scolpito e cinque dita a tre falangi, ognuna con le sue ossa.
Presa rovescia: l'indice sta dentro l'anello, tre dita avvolgono il manico, il pollice chiude sopra. La chiusura e' calcolata: ogni falange tocca il manico.
Spazio della mano sinistra in millimetri: x verso le dita, y verso il dorso, z verso il pollice, origine nel polso. La destra e' lo specchio."""
from forma import *; from presa import *; from ninjadef import Hn, Rw, FW
from scipy.optimize import minimize
MM = .001; f_ = nz(Hn - Rw); t_ = nz(FW - f_ * (FW @ f_)); d_ = np.cross(t_, f_); HF = np.stack([f_, d_, t_])
mondo = lambda p: Rw + (np.asarray(p, float) * MM) @ HF            # punti mano -> mondo
versore = lambda v: np.asarray(v, float) @ HF
def mano(p): return ((np.asarray(p) - Rw) @ HF.T) / MM             # mondo -> mano


def Rq(ax, g):
    """Rotazione di g gradi attorno ad ax."""
    a = nz(a_(*ax)); g = np.radians(g); K_ = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]]); return np.eye(3) + np.sin(g) * K_ + (1 - np.cos(g)) * K_ @ K_


# base (nocca), lunghezza delle falangi, raggi a nocca, prima piega, seconda piega, punta
DITA = {1: dict(m=(86, 2, 31), L=(44, 27, 24), r=(10.9, 9.5, 8.2, 6.9)), 2: dict(m=(89, 3.5, 10), L=(48, 31, 25), r=(11.1, 9.7, 8.4, 7.0)),
        3: dict(m=(85, 2.5, -11), L=(45, 29, 25), r=(10.8, 9.4, 8.1, 6.8)), 4: dict(m=(78, -.5, -30.5), L=(36, 22, 21), r=(9.7, 8.2, 7.1, 6.0)),
        0: dict(m=(24, -8, 19), L=(46, 35, 29), r=(12.6, 12.4, 10.7, 8.2))}
APRE = {1: 5., 2: 1., 3: -4., 4: -11.}    # gradi a ventaglio, a mano aperta
FL = a_(0, 0, -1)                          # asse di piega: porta le dita verso il palmo


def catena(i, ang, base=None):
    """Falangi di un dito: angoli di piega -> (giunti 4x3, orientamenti 3x3x3)."""
    D = DITA[i]; R = np.eye(3) if base is None else base; P = [a_(*D['m'])]; O = []
    for j in range(3): R = R @ Rq(FL, ang[j]); O.append(R); P.append(P[-1] + R[:, 0] * D['L'][j])
    return np.array(P), O


# ------------------------------------------------ il pugnale nella mano chiusa
KP = np.radians(12.); LAMA = a_(-np.sin(KP), 0, -np.cos(KP)); FILO = a_(np.cos(KP), 0, -np.sin(KP))   # la lama esce dal mignolo e piega verso il polso
def in_mano(x, y): return CEN + (np.asarray(x)[..., None] - ANE[0]) / MM * FILO - (np.asarray(y)[..., None] - ANE[1]) / MM * LAMA
def manico(z):
    """Centro del manico alla quota z (verso il pollice)."""
    y = np.linspace(MAN[0], MAN[1] + .006, 400); q = in_mano(grx(y), y); return np.array([np.interp(z, q[:, 2], q[:, k]) for k in range(3)])


def tocca(P, R, C, rag, lim):
    """Piega del dito nel giunto P (verso corrente R) che lo rende tangente al cerchio di centro C."""
    v = C - P; best = None
    for g in np.linspace(0, lim, 1600):
        u = (R @ Rq(FL, g))[:, 0]; s = v @ u; n = np.linalg.norm(v - s * u)
        side = np.cross(u, v)[2]   # il manico deve restare dalla parte del palmo
        if side < 0 and n <= rag and s > 0: break
        best = g
    return best


def chiuse():
    o = {}
    for i in (2, 3, 4):
        D = DITA[i]; r = D['r']; H = manico(D['m'][2]); H[2] = D['m'][2]; P = a_(*D['m']); R = np.eye(3); A = []
        for j, lim in enumerate((92, 104, 64)): g = tocca(P, R, H, RM / MM + (r[j] + r[j + 1]) / 2 + .2, lim); A.append(g); R = R @ Rq(FL, g); P = P + R[:, 0] * D['L'][j]
        o[i] = A
    D = DITA[1]; m = a_(*D['m']); v = CEN - m; g1 = np.degrees(np.arctan2(-v[1], v[0])); R = Rq(FL, g1); P = m + R[:, 0] * D['L'][0]; H = CEN - a_(ANR / MM, 0, 0)   # l'indice attraversa l'anello e ne abbraccia l'arco interno
    g2 = tocca(P, R, H, ANT / MM + (D['r'][1] + D['r'][2]) / 2, 102); o[1] = [g1, g2, 42.]; return o


CEN = a_(91.5, -27.5, 31.)   # centro dell'anello
CHIUSA = chiuse()
def pollice():
    """Pollice della presa: passa di fianco all'anello e si posa di traverso su indice e medio."""
    P1, O1 = catena(1, CHIUSA[1]); P2, _ = catena(2, CHIUSA[2]); q1 = P1[1] * .45 + P1[2] * .55; q2 = P2[1] * .42 + P2[2] * .58; giu = O1[1] @ a_(0, 1, 0)   # il dorso della seconda falange: nel pugno guarda in fuori
    T3 = q2 * .55 + q1 * .45 + giu * (9.4 + 8.4); T2 = q1 + giu * (9.4 + 4.) + a_(-8, 0, 20.); T1 = a_(52, -30, 43.)
    def f(x): P, _ = catena(0, (0, x[3], x[4]), Rq((0, 0, 1), x[0]) @ Rq((0, 1, 0), x[1]) @ Rq((1, 0, 0), x[2])); return ((P[3] - T3) ** 2).sum() + ((P[2] - T2) ** 2).sum() * .8 + ((P[1] - T1) ** 2).sum() * .25 + .02 * (max(0, x[4] - 72) ** 2 + max(0, -x[3]) ** 2 * 9 + max(0, -x[4]) ** 2 * 9)
    b = min((minimize(f, x0, method='Nelder-Mead', options=dict(maxiter=6000, xatol=1e-3, fatol=1e-4)) for x0 in ((-30, -40, 60, 25, 50), (-30, -40, 120, 25, 50), (-30, -30, 20, 30, 40), (-45, -30, 90, 40, 60))), key=lambda q: q.fun); return b.x, b.fun
PX, PE = pollice()
base0 = lambda x: Rq((0, 0, 1), x[0]) @ Rq((0, 1, 0), x[1]) @ Rq((1, 0, 0), x[2])


def posa(q, dita=(1, 1, 1, 1, 1)):
    """q: 0 presa, 1 aperta. dita = quota per (pollice, indice, medio, anulare, mignolo). -> {dito: (giunti, orientamenti)}"""
    o = {}
    for i in range(1, 5):
        k = q * dita[i]; c = CHIUSA[i]; a = a_(8, 11, 7) if i < 4 else a_(12, 14, 9); o[i] = catena(i, c + (a - c) * k, Rq((0, 1, 0), -APRE[i] * max(k, 0)))
    k = q * dita[0]; R0 = base0(PX); R1 = base0(APX); D = R1 @ R0.T; w = np.degrees(np.arccos(np.clip((np.trace(D) - 1) / 2, -1, 1))); ax = a_(D[2, 1] - D[1, 2], D[0, 2] - D[2, 0], D[1, 0] - D[0, 1])
    o[0] = catena(0, (0, PX[3] + (10 - PX[3]) * k, PX[4] + (8 - PX[4]) * k), (Rq(ax, w * k) if w > .01 else np.eye(3)) @ R0); return o
APX = a_(-13, -44, PX[2] - 28)             # pollice aperto: in fuori, un po' davanti al palmo
LEG = .36                                  # posa in cui la mano e' modellata: piu' vicina al pugno che alla mano aperta


# ------------------------------------------------ dita: tubi ad anelli, cosi' le pieghe cadono sempre sui giunti
ORLO = {1: 30., 2: 32., 3: 30., 4: 25., 0: 58.}   # fin dove arriva il guanto (mm dalla nocca)
def pesi(i, s):
    L = DITA[i]['L']; h1, h2 = (6.5, 5.) if i else (8., 6.); a = sm(s, L[0] - h1, L[0] + h1); b = sm(s, L[0] + L[1] - h2, L[0] + L[1] + h2); return np.stack([1 - a, a * (1 - b), a * b], -1)


def dito(i, m=10):
    """Dito dritto lungo x: (vertici mm, facce, attr, uv in metri, pesi). attr = (metri dalla nocca, dorso, lato pollice, numero del dito)."""
    D = DITA[i]; L = D['L']; r = D['r']; J1, J2, E = L[0], L[0] + L[1], sum(L); o = ORLO[i]; b0 = -9. if i else -6.
    S = [b0, b0 + 3, 1., 10., 19.] + ([o - 6, o, o + .5] if i else [30., J1 - 9, J1 - 4, J1, J1 + 4, J1 + 8, o, o + .5, J1 + 18]) + ([J1 - 6.5, J1 - 3.2, J1, J1 + 3.2, J1 + 6.5, (J1 + J2) / 2] if i else [])
    S += [J2 - 5, J2 - 2.5, J2, J2 + 2.5, J2 + 5, E - 11, E - 7, E - 4, E - 1.8, E - .4]; S = np.array(sorted(S)); T = r[3] * 1.08
    R = np.interp(S, [b0, 0, 9, J1 * .5, J1, (J1 + J2) / 2, J2, E - T], [r[0] * .70, r[0] * .86, r[0], r[0] * .5 + r[1] * .5, r[1], (r[1] + r[2]) / 2 - .3, r[2], r[3]] if i else [r[0] * .5, r[0] * .8, r[0] * .95, r[0] * 1.10, r[1], (r[1] + r[2]) / 2 - .3, r[2], r[3]]); q = np.clip((S - (E - T)) / T, 0, 1); R = R * np.sqrt(np.maximum(1 - q ** 2.3, .02)); bu = lambda c, w: np.exp(-((S - c) / w) ** 2)
    a = np.arange(m) / m * 2 * np.pi; c, s = np.cos(a)[None], np.sin(a)[None]; pal = np.maximum(-c, 0) ** 1.4; dor = np.maximum(c, 0) ** 1.6
    pad = 1.7 * bu(J1 * .55, 11) * (i > 0) + 1.6 * bu((J1 + J2) / 2, 7) + 1.9 * bu((J2 + E) / 2, 7.5); cre = 1.1 * bu(J1, 3.2) + .9 * bu(J2, 2.8); noc = 1.9 * bu(J1, 6.0) + 1.1 * bu(J2, 4.5) - .9 * bu(E - 8, 6)
    rr = R[:, None] + (pad - cre)[:, None] * pal + noc[:, None] * dor + (1.15 * (S <= o + .01) * (S > b0 + 1))[:, None]; n = len(S)
    v = np.stack([np.broadcast_to(S[:, None], rr.shape), rr * c * .96, rr * s * 1.03], -1); v = np.concatenate([np.broadcast_to(a_(S[0] - 1.5, 0, 0), (1, m, 3)), v, np.broadcast_to(a_(E, -.3, 0), (1, m, 3))]); S = np.concatenate([[S[0] - 1.5], S, [E]]); n += 2
    I = np.arange(n * m).reshape(n, m); I[0] = I[0, 0]; I[-1] = I[-1, 0]; Q = np.roll(I, -1, 1); f = np.stack([I[:-1], Q[:-1], Q[1:], I[1:]], -1).reshape(-1, 4); at = np.stack([np.repeat(S * MM, m), np.tile(c[0], n), np.tile(s[0], n), np.full(n * m, float(i))], 1); at[0, 1:3] = 0; at[(n - 1) * m, 1:3] = 0
    CI = 2 * np.pi * r[0] * MM / m; j = np.arange(m)[None]; y = (S * MM)[:, None]; g = lambda k, dj: np.stack(np.broadcast_arrays((j + dj) * CI, y[k:n - 1 + k]), -1); uq = np.stack([g(0, 0), g(0, 1), g(1, 1), g(1, 0)], 2).reshape(-1, 4, 2)
    v = v.reshape(-1, 3); T_ = tri(f); vol = np.einsum('ij,ij->i', v[T_[:, 0]], np.cross(v[T_[:, 1]], v[T_[:, 2]])).sum(); 
    if vol < 0: f, uq = f[:, ::-1], uq[:, ::-1]
    return v, f, at, uv4(uq), pesi(i, np.repeat(S, m))


def piega(i, v, w, P, O):
    """Porta il dito dritto nella posa (giunti, orientamenti), con i pesi delle tre falangi."""
    L = DITA[i]['L']; b = [0, L[0], L[0] + L[1]]; return sum(w[:, j, None] * (P[j] + (v - (b[j], 0, 0)) @ O[j].T) for j in range(3))


# ------------------------------------------------ palmo
def palmo(g):
    """Campo del palmo guantato (metri), nella griglia del mondo."""
    q = lambda *p: mondo(p); k = MM; dn = d_; R_ = np.stack([f_, d_, t_], 1); d = cone(g, q(-2, 0, 0), q(52, 0, -1), 27 * k, 37 * k, (tuple(dn), .60))
    for i in range(1, 5): m = DITA[i]['m']; r = DITA[i]['r'][0]; d = smin(d, cone(g, q(18, 0, m[2] * .52), q(m[0] - 1.5, m[1] - .6, m[2]), 13 * k, (r + 2.9) * k), 6.5 * k)
    d = smin(d, ell(g, q(38, -10, 22), (31 * k, 17 * k, 17 * k), R_ @ Rq((0, 1, 0), -26)), 10 * k); d = smin(d, ell(g, q(38, -9, -23), (32 * k, 12.5 * k, 13 * k), R_), 9 * k)
    d = smin(d, ell(g, q(78, -9, 1), (12 * k, 8.5 * k, 36 * k), R_), 7 * k); d = smax(d, -ell(g, q(58, -27, 0), (25 * k, 13 * k, 24 * k), R_), 9 * k); return d
def coord(g): x, y, z = g.x - Rw[0], g.y - Rw[1], g.z - Rw[2]; return [(x * HF[k][0] + y * HF[k][1] + z * HF[k][2]) / MM for k in range(3)]
def orlo_placca(a, c):
    """Distanza (mm) dal bordo della placca sul dorso: scudo a punta verso le nocche, coda verso il polso."""
    h = np.abs(c + .5); return np.maximum.reduce([(h - 27.5 + .13 * np.abs(a - 58)), (a - 82 + .55 * h) * .87, (9 - a + .62 * h) * .85])


def placca():
    q = np.array([mondo((a, b, c)) for a in (4, 88) for b in (2, 27) for c in (-34, 34)]); g = G(q.min(0), q.max(0), .0015); d = palmo(g); a, b, c = coord(g); e = orlo_placca(a, c); h = np.abs(c + .5)
    s = 3.0 + 2.2 * np.clip(1 - h / 11, 0, 1) + .9 * (e > -3.2); return ('placca', 'gloves', smax(np.maximum(shell(d, -.0010, s * MM), (5 - b) * MM), e * MM, .0008), g, 'hand_l', 560, 1.9, 1, 1)


def scolpisci():
    """Pezzi delle due mani e ossa, nella posa di modellazione."""
    lo, hi = np.array([mondo((a, b, c)) for a in (-10, 108) for b in (-36, 26) for c in (-52, 52)]).min(0), np.array([mondo((a, b, c)) for a in (-10, 108) for b in (-36, 26) for c in (-52, 52)]).max(0); g = G(lo, hi, .0021); d = palmo(g); a, b, c = coord(g)
    o = both([('hand', 'gloves', np.maximum(d, (-4 - a) * MM), g, 'hand_l', 1700, 1.7), placca()])
    PB = posa(LEG); L = []; x = 0
    for i in (1, 2, 3, 4, 0): v, f, at, u, w = dito(i); v = mondo(piega(i, v, w, *PB[i])); W = np.zeros((len(v), 15)); W[:, i * 3:i * 3 + 3] = w; u = u - u.reshape(-1, 2).min(0); L.append((v, f, at, u + (x, 0), W)); x += u[..., 0].max() + .004
    v, f, at, u = merge([q[:4] for q in L]); W = np.concatenate([q[4] for q in L]); nm = [f'dito{i}{j}_l' for i in range(5) for j in range(3)]; p = part('dita_l', 'gloves', v, f, lambda v: {n: W[:, k] for k, n in enumerate(nm)}, at, 1.55, uvc=u); return o + [p, specchia(p)]


def ossa():
    """Ossa delle dita e della lama: posa di modellazione + rotazioni che portano alla presa (riposo dello scheletro)."""
    B, Q = {}, {}; PB, PC = posa(LEG), posa(0)
    for s, m in (('l', a_(1, 1, 1)), ('r', a_(-1, 1, 1))):
        M = np.diag(m); w = lambda p: tuple(mondo(p) * m)
        for i in range(5):
            par = f'hand_{s}'; Dp = np.eye(3)
            for j in range(3):
                n = f'dito{i}{j}_{s}'; B[n] = (par, w(PB[i][0][j]), w(PB[i][0][j + 1])); D = PC[i][1][j] @ PB[i][1][j].T; Q[n] = M @ HF.T @ (Dp.T @ D) @ HF @ M; Dp, par = D, n
        D = (PC[1][1][0] @ PB[1][1][0].T).T; o = PB[1][0][0] + D @ (CEN - PC[1][0][0]); B[f'weapon_{s}'] = (f'dito10_{s}', w(o), w(o + D @ LAMA * 60), tuple(versore(D @ FILO) * m))
    return B, Q


def aperture():
    """Rotazioni (assi di Godot, mano sinistra) che dalla presa portano alla mano aperta: {osso: quaternione relativo al genitore}."""
    PC, PA = posa(0), posa(1); C = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float); o = {}
    for i in range(5):
        Dp = np.eye(3)
        for j in range(3):
            D = PA[i][1][j] @ PC[i][1][j].T; R = C @ HF.T @ (Dp.T @ D) @ HF @ C.T; Dp = D; w = np.sqrt(max(0, 1 + np.trace(R))) / 2; o[f'dito{i}{j}'] = [round(float(x), 6) for x in ((R[2, 1] - R[1, 2]) / (4 * w), (R[0, 2] - R[2, 0]) / (4 * w), (R[1, 0] - R[0, 1]) / (4 * w), w)]
    return o


if __name__ == '__main__':
    print('mete', 0) or print('presa', {i: np.round(CHIUSA[i], 1).tolist() for i in CHIUSA}); print('pollice', np.round(PX, 1).tolist(), 'errore', round(float(PE), 2)); P = posa(0)
    for i in P: print(i, np.round(P[i][0], 1).tolist())
