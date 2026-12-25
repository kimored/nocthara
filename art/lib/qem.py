"""Semplificazione di mesh a errore quadrico con controllo dei ribaltamenti. Da riga di comando: qem.py file.npz (v, f, n) -> riscrive v, f."""
import sys
import numpy as np
from numba import njit


@njit(cache=True)
def _verr(q, x, y, z):
    return q[0] * x * x + 2 * q[1] * x * y + 2 * q[2] * x * z + 2 * q[3] * x + q[4] * y * y + 2 * q[5] * y * z + 2 * q[6] * y + q[7] * z * z + 2 * q[8] * z + q[9]


@njit(cache=True)
def _edge(Q, P, B, a, b, out):
    q = Q[a] + Q[b]; det = q[0] * (q[4] * q[7] - q[5] * q[5]) - q[1] * (q[1] * q[7] - q[5] * q[2]) + q[2] * (q[1] * q[5] - q[4] * q[2]); L = 0.0
    for k in range(3): L += (P[a, k] - P[b, k]) ** 2
    if abs(det) > 2e-4 * (q[0] + q[4] + q[7]) ** 3 + 1e-30 and not (B[a] and B[b]):
        c0, c1, c2 = -q[3], -q[6], -q[8]
        x = (c0 * (q[4] * q[7] - q[5] * q[5]) - q[1] * (c1 * q[7] - q[5] * c2) + q[2] * (c1 * q[5] - q[4] * c2)) / det
        y = (q[0] * (c1 * q[7] - q[5] * c2) - c0 * (q[1] * q[7] - q[5] * q[2]) + q[2] * (q[1] * c2 - c1 * q[2])) / det
        z = (q[0] * (q[4] * c2 - c1 * q[5]) - q[1] * (q[1] * c2 - c1 * q[2]) + c0 * (q[1] * q[5] - q[4] * q[2])) / det
        m = 0.0
        for k, w in ((0, x), (1, y), (2, z)): m += (w - .5 * (P[a, k] + P[b, k])) ** 2
        if m < L * .6: out[0] = x; out[1] = y; out[2] = z; return abs(_verr(q, x, y, z)) + 1e-9 * L
    best = 1e30
    for t in (0.5, 0.0, 1.0):
        x = P[a, 0] * (1 - t) + P[b, 0] * t; y = P[a, 1] * (1 - t) + P[b, 1] * t; z = P[a, 2] * (1 - t) + P[b, 2] * t; e = abs(_verr(q, x, y, z))
        if e < best: best = e; out[0] = x; out[1] = y; out[2] = z
    return best + 1e-9 * L


@njit(cache=True)
def _bad(P, F, dead, S, C, R, a, b, p, mark):
    """True se spostando a in p una faccia si ribalta o si schiaccia."""
    for k in range(S[a], S[a] + C[a]):
        t = R[k, 0]; s = R[k, 1]
        if dead[t]: continue
        i1 = F[t, (s + 1) % 3]; i2 = F[t, (s + 2) % 3]
        if i1 == b or i2 == b: mark[k - S[a]] = True; continue
        mark[k - S[a]] = False; d1 = P[i1] - p; d2 = P[i2] - p; n1 = np.sqrt((d1 ** 2).sum()) + 1e-20; n2 = np.sqrt((d2 ** 2).sum()) + 1e-20
        if abs((d1 * d2).sum()) / (n1 * n2) > .9985: return True
        n = np.cross(d1, d2); n /= np.sqrt((n ** 2).sum()) + 1e-20; o1 = P[i1] - P[a]; o2 = P[i2] - P[a]; o = np.cross(o1, o2); o /= np.sqrt((o ** 2).sum()) + 1e-20
        if (n * o).sum() < .55: return True
    return False


@njit(cache=True)
def _run(P, F, target):
    nv, nf = len(P), len(F); dead = np.zeros(nf, np.bool_); alive = nf; Q = np.zeros((nv, 10)); B = np.zeros(nv, np.bool_); p = np.zeros(3); E = np.zeros((nf, 4)); dirty = np.zeros(nf, np.bool_)
    for t in range(nf):
        a, b, c = F[t]; n = np.cross(P[b] - P[a], P[c] - P[a]); l = np.sqrt((n ** 2).sum()) + 1e-20; n = n / l; d = -(n * P[a]).sum(); w = l
        q = np.array([n[0] * n[0], n[0] * n[1], n[0] * n[2], n[0] * d, n[1] * n[1], n[1] * n[2], n[1] * d, n[2] * n[2], n[2] * d, d * d]) * w
        Q[a] += q; Q[b] += q; Q[c] += q
    for t in range(nf):
        for j in range(3): E[t, j] = _edge(Q, P, B, F[t, j], F[t, (j + 1) % 3], p)
        E[t, 3] = min(E[t, 0], E[t, 1], E[t, 2])
    S = np.zeros(nv, np.int64); C = np.zeros(nv, np.int64); R = np.zeros((1, 2), np.int64); base = np.median(E[:, 3]) + 1e-16
    for it in range(600):
        if alive <= target: break
        if it % 3 == 0:  # ricostruisce i riferimenti
            k = 0
            for t in range(nf):
                if not dead[t]: F[k] = F[t]; E[k] = E[t]; k += 1
            nf = k; dead[:] = False; C[:] = 0
            for t in range(nf):
                for j in range(3): C[F[t, j]] += 1
            s = 0
            for v in range(nv): S[v] = s; s += C[v]; C[v] = 0
            R = np.zeros((s * 3 + 1024, 2), np.int64); top = s
            for t in range(nf):
                for j in range(3): v = F[t, j]; R[S[v] + C[v], 0] = t; R[S[v] + C[v], 1] = j; C[v] += 1
            if it == 0:
                for v in range(nv):  # bordi aperti
                    for x in range(S[v], S[v] + C[v]):
                        t = R[x, 0]
                        for j in range(3):
                            u = F[t, j]
                            if u == v: continue
                            m = 0
                            for y in range(S[v], S[v] + C[v]):
                                q2 = R[y, 0]
                                if F[q2, 0] == u or F[q2, 1] == u or F[q2, 2] == u: m += 1
                            if m != 2: B[v] = True
        dirty[:nf] = False; th = base * .5 * 1.08 ** it
        for t in range(nf):
            if dead[t] or dirty[t] or E[t, 3] > th: continue
            for j in range(3):
                if E[t, j] > th: continue
                a = F[t, j]; b = F[t, (j + 1) % 3]
                if B[a] != B[b] or C[a] > 60 or C[b] > 60: continue
                _edge(Q, P, B, a, b, p); ma = np.zeros(C[a], np.bool_); mb = np.zeros(C[b], np.bool_)
                # condizione di legame: solo i vertici opposti in comune
                com = 0; sh = 0
                for x in range(S[a], S[a] + C[a]):
                    if dead[R[x, 0]]: continue
                    f = F[R[x, 0]]
                    if f[0] == b or f[1] == b or f[2] == b: sh += 1
                nb = np.zeros(C[a] * 2, np.int64); c0 = 0
                for x in range(S[a], S[a] + C[a]):
                    if dead[R[x, 0]]: continue
                    for y in range(3):
                        u = F[R[x, 0], y]
                        if u != a and u != b:
                            ok = True
                            for z in range(c0):
                                if nb[z] == u: ok = False; break
                            if ok: nb[c0] = u; c0 += 1
                for z in range(c0):
                    hit = False
                    for x in range(S[b], S[b] + C[b]):
                        if dead[R[x, 0]]: continue
                        f = F[R[x, 0]]
                        if f[0] == nb[z] or f[1] == nb[z] or f[2] == nb[z]: hit = True; break
                    if hit: com += 1
                if com > sh or top + C[a] + C[b] >= len(R): continue
                if _bad(P, F, dead, S, C, R, a, b, p, ma) or _bad(P, F, dead, S, C, R, b, a, p, mb): continue
                P[a] = p; Q[a] += Q[b]; B[a] = B[a] or B[b]; st = top
                for v, m in ((a, ma), (b, mb)):
                    for x in range(S[v], S[v] + C[v]):
                        q2 = R[x, 0]; s2 = R[x, 1]
                        if dead[q2]: continue
                        if m[x - S[v]]: dead[q2] = True; alive -= 1; continue
                        F[q2, s2] = a; dirty[q2] = True; pp = np.zeros(3)
                        for w in range(3): E[q2, w] = _edge(Q, P, B, F[q2, w], F[q2, (w + 1) % 3], pp)
                        E[q2, 3] = min(E[q2, 0], E[q2, 1], E[q2, 2]); R[top, 0] = q2; R[top, 1] = s2; top += 1
                S[a] = st; C[a] = top - st; C[b] = 0; break
            if alive <= target: break
    k = 0
    for t in range(nf):
        if not dead[t]: F[k] = F[t]; k += 1
    return F[:k]


def simplify(v, f, n):
    P = v.astype(np.float64).copy(); F = _run(P, f.astype(np.int64).copy(), int(n)); u, i = np.unique(F, return_inverse=True); return P[u].astype(np.float32), i.reshape(-1, 3).astype(np.int32)


if __name__ == '__main__':
    z = np.load(sys.argv[1]); v, f = simplify(z['v'], z['f'], int(z['n'])); np.savez(sys.argv[1], v=v, f=f, n=len(f))
