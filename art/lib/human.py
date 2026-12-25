"""Umanoide anatomico parametrico: scheletro condiviso + corpo SDF."""
from sdf import *


class Human:
    """H altezza relativa, W larghezza spalle, B massa muscolare, G magrezza (ossa)."""
    def __init__(s, H=1.0, W=1.0, B=1.0, arm=1.0, leg=1.0, head=1.0, hunch=0.0):
        s.H, s.W, s.B, s.hd = H, W, B, head
        L = leg; k = H
        hip = .97 * k * L; s.hip = hip; o = hip - .97 * k  # traslazione busto
        P = lambda x, y, z: (x, y, z * k + o)
        hy = -hunch
        J = s.J = {}
        J['pelvis'] = P(0, 0, 1.0); J['spine'] = P(0, .005, 1.12); J['chest'] = P(0, .01 + hy * .3, 1.29)
        J['neck'] = P(0, .015 + hy, 1.53); J['head'] = P(0, -.005 + hy * 1.3, 1.63); J['top'] = P(0, -.01 + hy * 1.3, 1.63 + .235 * head)
        J['clav'] = P(.03, .0 + hy * .8, 1.485); sx = .185 * W
        J['sho'] = P(sx, .012 + hy * .8, 1.475)
        a = np.radians(50); c, sn = np.cos(a), np.sin(a); ua, fa, ha = .285 * k * arm, .265 * k * arm, .10 * k
        q = J['sho']; J['elb'] = (q[0] + c * ua, q[1] + .015, q[2] - sn * ua)
        q = J['elb']; J['wri'] = (q[0] + c * fa, q[1] - .025, q[2] - sn * fa)
        q = J['wri']; J['hnd'] = (q[0] + c * ha, q[1] - .005, q[2] - sn * ha)
        J['hipj'] = (.092 * (W * .5 + .5), .0, hip); J['kne'] = (.1 * (W * .5 + .5), -.012, .52 * k * L); J['ank'] = (.105 * (W * .5 + .5), .02, .09)
        J['toe'] = (.125 * (W * .5 + .5), -.13, .025)
        b = s.bones = {'root': (None, (0, 0, 0), (0, .15, 0)), 'pelvis': ('root', J['pelvis'], J['spine']), 'spine': ('pelvis', J['spine'], J['chest']),
                       'chest': ('spine', J['chest'], J['neck']), 'neck': ('chest', J['neck'], J['head']), 'head': ('neck', J['head'], J['top'])}
        for sd, m in (('l', 1), ('r', -1)):
            M = lambda p: (p[0] * m, p[1], p[2])
            for n, par, x, y in (('clav', 'chest', 'clav', 'sho'), ('uarm', 'clav_', 'sho', 'elb'), ('farm', 'uarm_', 'elb', 'wri'), ('hand', 'farm_', 'wri', 'hnd'),
                                 ('thigh', 'pelvis', 'hipj', 'kne'), ('shin', 'thigh_', 'kne', 'ank'), ('foot', 'shin_', 'ank', 'toe')):
                b[f'{n}_{sd}'] = (par + sd if par.endswith('_') else par, M(J[x]), M(J[y]))
            g = s.grip(m); b['weapon_' + sd] = ('hand_' + sd, tuple(g), (g[0], g[1] - .12, g[2]))
        s.torso = ['pelvis', 'spine', 'chest', 'neck']
        s.arms = [f'{n}_{d}' for n in ('clav', 'uarm', 'farm', 'hand') for d in 'lr']
        s.legs = ['pelvis'] + [f'{n}_{d}' for n in ('thigh', 'shin', 'foot') for d in 'lr']
        s.all = list(dict.fromkeys(s.torso + ['head'] + s.arms + s.legs))

    def grip(s, m=1):
        w, h = np.array(s.J['wri']), np.array(s.J['hnd']); p = w + (h - w) * .85
        return np.array([p[0] * m, p[1], p[2]])

    def bounds(s, pad=.06):
        x = s.J['hnd'][0] + .1
        return (-x, -.28, -.02), (x, .25, s.J['top'][2] + pad)

    def body(s, g, fingers=True):
        """Campo SDF del corpo (simmetrico)."""
        J, B, k, W = s.J, s.B, s.H, s.W; m = g.mirror()
        o = J['pelvis'][2] - 1.0 * k; Z = lambda z: z * k + o
        ch, hy = J['chest'], J['neck'][1] - .015
        d = ell(m, (0, .012 + hy * .6, Z(1.34)), (.148 * W, .112 * (B * .5 + .5), .19 * k))
        d = smin(d, ell(m, (0, .0, Z(1.13)), (.118 * (W * .4 + .6), .088 * (B * .5 + .5), .17 * k)), .05)
        d = smin(d, ell(m, (0, .008, Z(.985)), (.148 * (W * .5 + .5), .102, .105 * k)), .05)
        d = smin(d, ell(m, (.07 * W, -.066 + hy * .6, Z(1.40)), (.082 * W, .046 * B, .062)), .025)
        d = smin(d, ell(m, (.115 * W, .05 + hy * .6, Z(1.33)), (.06 * W, .06 * B, .15 * k)), .04)
        for i, z in enumerate((1.06, 1.13, 1.20)): d = smin(d, ell(m, (.034, -.078 + .004 * i, Z(z)), (.032, .02, .032)), .014)
        d = smin(d, cone(m, (.02, .03 + hy, Z(1.56)), (J['sho'][0] * .82, .025 + hy * .8, Z(1.49)), .042 * B, .04 * B), .045)
        d = smin(d, cone(m, (0, .012 + hy, Z(1.5)), J['head'], .058 * (B * .5 + .5), .054 * (B * .5 + .5)), .03)
        d = smin(d, ell(m, (.08, .06, Z(.94)), (.085, .078, .10)), .035)
        S_, E, R, N = [np.array(J[x]) for x in ('sho', 'elb', 'wri', 'hnd')]
        d = smin(d, ell(m, S_ + (.012, 0, -.012), (.062 * B, .06 * B, .072 * B)), .035)
        A = smin(cone(m, S_, E, .047 * B, .037 * B), ell(m, S_ * .5 + E * .5 + (0, -.018, .0), (.036 * B, .036 * B, .075), look(E - S_)), .02)
        A = smin(A, ell(m, S_ * .55 + E * .45 + (0, .02, .0), (.034 * B, .034 * B, .09), look(E - S_)), .02)
        d = smin(d, A, .03)
        Fm = smin(cone(m, E, R, .037 * B, .025 * (B * .5 + .5)), ell(m, E * .72 + R * .28, (.042 * B, .038 * B, .085), look(R - E)), .02)
        d = smin(d, Fm, .015)
        if fingers: d = smin(d, s.hand(m), .012)
        H_, Kn, An, T = [np.array(J[x]) for x in ('hipj', 'kne', 'ank', 'toe')]
        Lg = cone(m, H_, Kn, .082 * B, .05 * (B * .5 + .5))
        Lg = smin(Lg, ell(m, H_ * .55 + Kn * .45 + (.012, -.026, 0), (.058 * B, .052 * B, .17 * k), look(H_ - Kn)), .03)
        Lg = smin(Lg, ell(m, H_ * .5 + Kn * .5 + (0, .03, 0), (.05 * B, .05 * B, .16 * k), look(H_ - Kn)), .03)
        Sh = cone(m, Kn, An, .047 * (B * .5 + .5), .032)
        Sh = smin(Sh, ell(m, Kn * .68 + An * .32 + (.004, .03, 0), (.044 * B, .044 * B, .11 * k)), .025)
        d = smin(d, smin(Lg, Sh, .02), .03)
        return smin(d, s.foot(m), .02)

    def foot(s, m, w=1.0):
        A, T = np.array(s.J['ank']), np.array(s.J['toe'])
        f = cone(m, A + (0, .025, -.035), T + (0, .02, .008), .036 * w, .026 * w)
        f = smin(f, ell(m, T + (0, .0, .008), (.036 * w, .062 * w, .024 * w)), .02)
        f = smin(f, cone(m, A + (0, .0, .0), A + (0, .015, -.05), .036 * w, .042 * w), .02)
        return smax(f, -(m.z - .002), .006)

    def hand(s, m, sc=1.0):
        """Pugno chiuso attorno a un'impugnatura orientata lungo -Y."""
        W, N = np.array(s.J['wri']), np.array(s.J['hnd']); ax = (N - W) / np.linalg.norm(N - W)
        up = np.array([ax[2], 0, -ax[0]]) * -1  # verso l'esterno/dorso
        if up[0] < 0: up = -up
        g0 = s.grip(); k = s.H * sc
        d = cone(m, W, W + ax * .055 * k, .025 * k, .034 * k, ((up[0], 0, up[2]), .72))
        for i in range(4):
            y = (-.032 + .0215 * i) * k; L = (1, 1.06, 1.0, .88)[i]
            p0 = W + ax * .07 * k + up * .018 * k + (0, y, 0); p1 = g0 + ax * .033 * k * L + up * .012 * k + (0, y, 0)
            p2 = g0 + ax * .026 * k * L - up * .024 * k + (0, y, 0); p3 = g0 - ax * .012 * k - up * .026 * k + (0, y, 0)
            d = smin(d, path(m, [p0, p1, p2, p3], [.0125 * k, .0118 * k, .011 * k, .0095 * k], .004), .006)
        t0 = W + ax * .025 * k + (0, -.03 * k, 0); t1 = g0 - ax * .02 * k + (0, -.052 * k, 0) - up * .01 * k; t2 = g0 + ax * .02 * k - up * .03 * k + (0, -.045 * k, 0)
        return smin(d, path(m, [t0, t1, t2], [.016 * k, .0135 * k, .011 * k], .005), .01)

    def arm_t(s, m):
        """Coordinata 0..1 lungo avambraccio, e distanza assiale."""
        E, R = np.array(s.J['elb'], F), np.array(s.J['wri'], F); d = R - E; L2 = d @ d
        return ((m.x - E[0]) * d[0] + (m.y - E[1]) * d[1] + (m.z - E[2]) * d[2]) / L2


def face(g, c, k=1.0):
    """Testa realistica: c = centro cranio (articolazione head + ~.1)."""
    m = g.mirror(); C = np.array(c, float)
    P = lambda x, y, z: C + np.array((x, y, z)) * k
    d = ell(m, P(0, .012, .03), (.076 * k, .096 * k, .092 * k))
    d = smin(d, ell(m, P(0, -.03, -.035), (.057 * k, .062 * k, .075 * k)), .03 * k)
    d = smin(d, ell(m, P(0, -.066, -.088), (.026 * k, .022 * k, .02 * k)), .02 * k)          # mento
    d = smin(d, cone(m, P(.052, .005, -.05), P(.018, -.062, -.088), .016 * k, .013 * k), .02 * k)  # mandibola
    d = smin(d, ell(m, P(.045, -.055, -.012), (.022 * k, .02 * k, .014 * k)), .018 * k)      # zigomo
    d = smin(d, cone(m, P(.008, -.09, .03), P(.052, -.072, .034), .01 * k, .009 * k), .012 * k)  # arcata
    d = smax(d, -ell(m, P(.031, -.094, .010), (.018 * k, .016 * k, .011 * k)), .012 * k)    # orbita
    d = smin(d, sphere(m, P(.030, -.074, .010), .0125 * k), .002 * k)
    d = smin(d, cone(m, P(0, -.088, .018), P(0, -.112, -.024), .007 * k, .0115 * k), .010 * k)  # naso
    d = smin(d, ell(m, P(.010, -.099, -.026), (.008 * k, .009 * k, .007 * k)), .006 * k)
    d = smin(d, ell(m, P(0, -.090, -.050), (.022 * k, .009 * k, .006 * k)), .006 * k)
    d = smin(d, ell(m, P(0, -.088, -.062), (.018 * k, .009 * k, .007 * k)), .006 * k)
    return smax(d, -ell(m, P(0, -.101, -.0555), (.022 * k, .006 * k, .0016 * k)), .003 * k)


def skull(g, c, k=1.0, jaw=.0):
    m = g.mirror(); C = np.array(c, float)
    P = lambda x, y, z: C + np.array((x, y, z)) * k
    d = ell(m, P(0, .015, .032), (.074 * k, .094 * k, .086 * k))
    d = smin(d, ell(m, P(0, -.05, -.015), (.046 * k, .038 * k, .05 * k)), .02 * k)
    d = smin(d, cone(m, P(.03, -.083, .026), P(.06, -.05, .03), .012 * k, .01 * k), .01 * k)
    d = smin(d, cone(m, P(.05, -.055, -.02), P(.066, .0, -.012), .010 * k, .007 * k), .008 * k)
    d = smax(d, -ell(m, P(.030, -.088, .004), (.0205 * k, .034 * k, .018 * k)), .006 * k)
    d = smax(d, -ell(m, P(.0, -.094, -.026), (.009 * k, .02 * k, .016 * k)), .004 * k)
    d = smax(d, -ell(m, P(.062, -.01, -.005), (.012 * k, .03 * k, .022 * k)), .01 * k)
    t = ell(m, P(0, -.052, -.053), (.034 * k, .036 * k, .013 * k))
    t = np.maximum(t, -(.0022 * k - np.abs(((m.x / k) % .0115) - .00575) * k) * .7)
    d = np.minimum(d, t)
    J = P(0, 0, -jaw)
    Q = lambda x, y, z: J + np.array((x, y, z)) * k
    j = path(m, [Q(.058, .008, -.02), Q(.052, -.008, -.075), Q(.024, -.075, -.095), Q(0, -.086, -.095)], [.009 * k, .012 * k, .013 * k, .014 * k], .012 * k)
    t2 = ell(m, Q(0, -.054, -.074), (.031 * k, .033 * k, .012 * k))
    t2 = np.maximum(t2, -(.002 * k - np.abs(((m.x / k) % .0105) - .00525) * k) * .7)
    return np.minimum(d, smin(j, t2, .004 * k))
