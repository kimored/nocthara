"""Pipeline Blender: mesh SDF -> high/low -> pesi -> bake PBR (GPU) -> GLB + texture PNG."""
import bpy, os, sys, time, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from sdf import *

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
GAME = os.path.join(ROOT, 'game', 'assets')
S = bpy.context.scene


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    global S
    S = bpy.context.scene
    bpy.ops.preferences.addon_enable(module='cycles')
    p = bpy.context.preferences.addons['cycles'].preferences
    p.compute_device_type = 'OPTIX'; p.get_devices()
    for d in p.devices: d.use = d.type == 'OPTIX'
    S.render.engine = 'CYCLES'; S.cycles.device = 'GPU'; S.cycles.samples = 8
    S.render.bake.margin = 6
    S.render.bake.use_selected_to_active = True
    S.render.bake.cage_extrusion = .012
    S.render.bake.max_ray_distance = .04


# ---------------------------------------------------------------- materiali
def srgb(h):
    if isinstance(h, str):
        c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
        return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c) + (1,)
    return tuple(h) + (1,) * (4 - len(h))


MATS = {}
PRE = {  # c1,c2 colori; w colore usura; r ruvidità min/max; m metallo; bump: lista (tipo, scala, forza)
    'leather': dict(c1='1b1512', c2='35281f', w='7a5f49', wa=.6, r=(.38, .68), m=0, bump=[('vor', 260, .22), ('noise', 40, .2), ('crack', 26, .10)]),
    'cloth': dict(c1='14131a', c2='25232e', w='4a4656', wa=.25, r=(.8, .95), m=0, bump=[('weave', 1300, .04), ('noise', 24, .14), ('noise', 140, .08)]),
    'metal': dict(c1='35343a', c2='55525a', w='a9a4a0', wa=.9, r=(.28, .6), m=1, bump=[('scr', 150, .13), ('noise', 40, .10), ('noise', 160, .06)]),
    'gold': dict(c1='6b4a1e', c2='97702f', w='e0bd78', wa=.8, r=(.28, .55), m=1, bump=[('noise', 26, .15)]),
    'rust': dict(c1='2c221d', c2='5a3420', w='8f8078', wa=.6, r=(.5, .85), m=.75, bump=[('noise', 60, .25), ('noise', 220, .15), ('vor', 120, .08)]),
    'bone': dict(c1='7d6b50', c2='b3a283', w='d8cbad', wa=.6, r=(.55, .8), m=0, bump=[('noise', 60, .25), ('crack', 14, .25)]),
    'skin': dict(c1='7d5a48', c2='a07860', w='b88f78', wa=.2, r=(.45, .6), m=0, bump=[('vor', 220, .1), ('noise', 20, .1)]),
    'dead': dict(c1='3f4540', c2='666a5c', w='8a8874', wa=.35, r=(.45, .7), m=0, bump=[('vor', 90, .22), ('noise', 24, .3)]),
    'demon': dict(c1='2a0f10', c2='5a1d18', w='8d3a28', wa=.35, r=(.38, .65), m=0, bump=[('vor', 50, .4), ('noise', 24, .25)]),
    'chitin': dict(c1='100d12', c2='2a1f2a', w='5e4a58', wa=.5, r=(.2, .5), m=.1, bump=[('noise', 30, .3), ('vor', 70, .15)]),
    'fur': dict(c1='141216', c2='2c2829', w='4a4442', wa=.3, r=(.7, .95), m=0, bump=[('hair', 60, .6), ('noise', 20, .3)]),
    'stone': dict(c1='3a3836', c2='5c5852', w='85807a', wa=.6, r=(.7, .95), m=0, bump=[('noise', 12, .45), ('noise', 60, .35), ('crack', 5, .4)]),
    'wood': dict(c1='2a1c12', c2='4a3422', w='6e5540', wa=.4, r=(.65, .9), m=0, bump=[('grain', 30, .5), ('noise', 30, .2)]),
    'horn': dict(c1='171210', c2='3a2d24', w='7a6650', wa=.6, r=(.35, .6), m=0, bump=[('grain', 60, .4)]),
    'wax': dict(c1='141217', c2='28242c', w='4e4348', wa=.32, r=(.62, .86), m=0, bump=[('weave', 1500, .035), ('noise', 30, .12), ('noise', 160, .08)]),
    'hide': dict(c1='17120f', c2='2e241f', w='6e5747', wa=.6, r=(.36, .66), m=0, bump=[('vor', 260, .22), ('noise', 40, .22), ('crack', 26, .10)]),
    'steel': dict(c1='2c2b31', c2='56545c', w='b4b0b2', wa=1.0, r=(.24, .52), m=1, bump=[('scr', 160, .10), ('noise', 60, .05)]),
    'hair': dict(c1='060507', c2='15120f', w='2c2622', wa=.4, r=(.32, .55), m=0, bump=[('hair', 260, .6)]),
    'thread': dict(c1='5a4a3a', c2='86705a', w='a8927a', wa=.4, r=(.6, .8), m=0, bump=[]),
    'black': dict(c1='050507', c2='0a0a0e', w='121218', wa=.1, r=(.85, .95), m=0, bump=[('noise', 12, .2)]),
    'glow': dict(c1='200830', c2='3a1060', w='602090', wa=.2, r=(.4, .5), m=0, bump=[], e='8a35ff', es=1.0),
    'crystal': dict(c1='1c1030', c2='3a2070', w='9a80ff', wa=.6, r=(.08, .25), m=0, bump=[('noise', 10, .2)], e='6a30e0', es=.35),
}


def mat(kind, name=None, **over):
    p = {**PRE[kind], **over}
    key = name or kind + '_' + str(abs(hash(str(sorted(over.items())))) % 99999)
    if key in MATS and MATS[key][0] == S.as_pointer(): return bpy.data.materials[key]
    m = bpy.data.materials.new(key); m.use_nodes = True; m.name = key
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()

    def N(t, inp={}, **kw):
        x = n.new('ShaderNode' + t)
        for k, v in kw.items(): setattr(x, k, v)
        for k, v in inp.items():
            if isinstance(v, bpy.types.NodeSocket): l.new(v, x.inputs[k])
            else: x.inputs[k].default_value = v
        return x

    def math(op, a, b=0.0, clamp=True): return N('Math', {0: a, 1: b}, operation=op, use_clamp=clamp).outputs[0]
    def mix(f, a, b):
        x = N('Mix', data_type='RGBA')
        for i, v in ((0, f), (6, a), (7, b)):
            if isinstance(v, bpy.types.NodeSocket): l.new(v, x.inputs[i])
            else: x.inputs[i].default_value = v
        return x.outputs[2]
    co = N('TexCoord').outputs['Object']
    def noise_(s, det=5, stretch=None):
        c = co
        if stretch: c = N('Mapping', {'Vector': co, 'Scale': stretch}).outputs[0]
        return N('TexNoise', {'Vector': c, 'Scale': s, 'Detail': det, 'Roughness': .6}).outputs[0]
    def ramp(v, a, b): return N('MapRange', {0: v, 1: a, 2: b}).outputs[0]
    big = ramp(noise_(5), .35, .65); fine = ramp(noise_(45, 8), .3, .7)
    pt = N('NewGeometry').outputs['Pointiness']
    edge = ramp(pt, .515, .60); cav = ramp(pt, .5, .42)
    edge = math('MULTIPLY', edge, math('MULTIPLY', ramp(noise_(18, 6), .3, .6), p['wa']))
    ao = N('AmbientOcclusion', {'Distance': .12}, samples=16).outputs['AO']
    dirt = math('MULTIPLY', math('SUBTRACT', 1.0, ramp(ao, .15, .8)), .75)
    col = mix(math('ADD', math('MULTIPLY', big, .65), math('MULTIPLY', fine, .35)), srgb(p['c1']), srgb(p['c2']))
    col = mix(edge, col, srgb(p['w']))
    col = mix(math('MAXIMUM', math('MULTIPLY', cav, .55), dirt), col, tuple(x * .22 for x in srgb(p['c1'])[:3]) + (1,))
    ua = N('SeparateXYZ', {0: N('UVMap', uv_map='P0').outputs[0]}); ub = N('SeparateXYZ', {0: N('UVMap', uv_map='P1').outputs[0]}); pa = ub.outputs[1]; pc = N('CombineColor', {0: ua.outputs[0], 1: ua.outputs[1], 2: ub.outputs[0]}).outputs[0]
    col = mix(pa, col, pc)
    col = mix(math('MULTIPLY', dirt, math('MULTIPLY', pa, .6)), col, (.004, .003, .003, 1))
    r0, r1 = p['r']
    rough = math('ADD', r0, math('MULTIPLY', math('ADD', math('MULTIPLY', fine, .6), math('MULTIPLY', big, .4)), r1 - r0))
    rough = math('ADD', rough, math('MULTIPLY', dirt, .25))
    metal = math('MULTIPLY', p['m'], math('SUBTRACT', 1.0, math('MULTIPLY', dirt, .5)))
    h = None
    for t, s, st in p['bump']:
        if t == 'noise': x = noise_(s, 6)
        elif t == 'vor': x = N('TexVoronoi', {'Vector': co, 'Scale': s}, feature='SMOOTH_F1').outputs[0]
        elif t == 'crack': x = ramp(N('TexVoronoi', {'Vector': N('MixRGB', {0: .12, 1: co, 2: N('TexNoise', {'Vector': co, 'Scale': s * 2}).outputs[1]}).outputs[0], 'Scale': s}, feature='DISTANCE_TO_EDGE').outputs[0], 0, .03)
        elif t == 'weave':
            a = N('TexWave', {'Vector': co, 'Scale': s / 6.28, 'Distortion': 1.0}, bands_direction='Z').outputs[1]
            b = N('TexWave', {'Vector': co, 'Scale': s / 6.28, 'Distortion': 1.0}, bands_direction='DIAGONAL').outputs[1]
            x = math('MULTIPLY', a, b)
        elif t == 'scr': x = noise_(s, 3, (1, 1, .06))
        elif t in ('grain', 'hair'): x = noise_(s, 5, (1, 1, .12))
        x = math('MULTIPLY', x, st)
        h = x if h is None else math('ADD', h, x, False)
    e = srgb(p['e']) if 'e' in p else (0, 0, 0, 1)
    sep = N('CombineColor', {0: ao, 1: rough, 2: metal}).outputs[0]
    em = N('Emission'); out = N('OutputMaterial'); bs = N('BsdfDiffuse')
    if h is not None:
        b = N('Bump', {'Height': h, 'Strength': 1.0, 'Distance': p.get('bd', .006)}); l.new(b.outputs[0], bs.inputs['Normal'])
    es = N('RGB'); es.outputs[0].default_value = tuple(x * p.get('es', 0) for x in e[:3]) + (1,)
    m['passes'] = 1; m['kind'] = kind
    MATS[key] = (S.as_pointer(), dict(col=col, orm=sep, emi=es.outputs[0], em=em, out=out, bs=bs, tree=m.node_tree))
    return m


def set_pass(ps):
    for k, (sp, d) in MATS.items():
        if sp != S.as_pointer(): continue
        l = d['tree'].links
        if ps == 'nrm': l.new(d['bs'].outputs[0], d['out'].inputs[0])
        else:
            l.new(d[ps], d['em'].inputs[0]); l.new(d['em'].outputs[0], d['out'].inputs[0])


# ---------------------------------------------------------------- mesh
def mesh_obj(name, v, f, m=None, smooth=True):
    if not np.isfinite(np.asarray(v, float)).all(): print('!! NaN', name); v = np.nan_to_num(np.asarray(v, float))
    me = bpy.data.meshes.new(name)
    if hasattr(f, 'shape') and f.ndim == 2 and len(f):  # via veloce
        v = np.asarray(v, F); f = np.asarray(f, np.int32); k = f.shape[1]
        me.vertices.add(len(v)); me.vertices.foreach_set('co', v.ravel()); me.loops.add(f.size); me.loops.foreach_set('vertex_index', f.ravel())
        me.polygons.add(len(f)); me.polygons.foreach_set('loop_start', np.arange(0, f.size, k, dtype=np.int32)); me.update(calc_edges=True)
    else: me.from_pydata(np.asarray(v).tolist(), [], np.asarray(f).tolist() if hasattr(f, 'tolist') else f)
    if m: me.materials.append(m)
    if smooth: me.shade_smooth()
    if m: me.uv_layers.new(name='P0'); me.uv_layers.new(name='P1'); [l.data.foreach_set('uv', np.zeros(len(me.loops) * 2, F)) for l in me.uv_layers]
    o = bpy.data.objects.new(name, me); S.collection.objects.link(o)
    return o


def sheet(fn, nu, nv, thick=.006, keep=None, relax=7):
    """Panno parametrico: fn(u,v)->(x,y,z). keep(u,v)->bool per bordi strappati (contorno levigato). Ritorna verts, faces; sheet.uv = coordinate per vertice."""
    u, w = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv), indexing='ij')
    p = np.stack(np.broadcast_arrays(*fn(u, w)), -1).astype(float)
    k = np.ones((nu - 1, nv - 1), bool) if keep is None else keep((u[1:, 1:] + u[:-1, :-1]) / 2, (w[1:, 1:] + w[:-1, :-1]) / 2)
    I = np.arange(nu * nv).reshape(nu, nv); N0 = nu * nv
    q = np.stack([I[:-1, :-1][k], I[1:, :-1][k], I[1:, 1:][k], I[:-1, 1:][k]], 1)
    e = np.concatenate([q[:, [0, 1]], q[:, [1, 2]], q[:, [2, 3]], q[:, [3, 0]]]); key = e[:, 0].astype(np.int64) * N0 + e[:, 1]; rk = e[:, 1].astype(np.int64) * N0 + e[:, 0]
    bd = e[~np.isin(key, rk)]
    P = p.reshape(-1, 3)
    if keep is not None and relax:
        for i in range(relax):  # leviga il contorno, poi trascina l'interno vicino
            s_ = np.zeros_like(P); c = np.zeros(N0)
            for x, y in ((0, 1), (1, 0)):
                np.add.at(s_, bd[:, x], P[bd[:, y]]); np.add.at(c, bd[:, x], 1)
            m = (c > 0); ends = m & (((u.ravel() == 0) | (u.ravel() == 1) | (w.ravel() == 0)))
            m &= ~ends; P[m] = P[m] * .4 + .6 * s_[m] / c[m][:, None]
    p = P.reshape(nu, nv, 3)
    n = np.cross(np.gradient(p, axis=0), np.gradient(p, axis=1)); n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
    a = (p + n * thick / 2).reshape(-1, 3); b = (p - n * thick / 2).reshape(-1, 3)
    f = np.concatenate([q, q[:, ::-1] + N0, np.stack([bd[:, 1], bd[:, 0], bd[:, 0] + N0, bd[:, 1] + N0], 1)])
    v = np.concatenate([a, b]); used, inv = np.unique(f, return_inverse=True)
    uv = np.stack([u.ravel(), w.ravel()], 1); sheet.uv = np.concatenate([uv, uv])[used]
    return v[used], inv.reshape(f.shape)


def tatter(s, base=.78, amp=.2, slits=0.0):
    """Orlo strappato credibile: lembi appuntiti, tagli verticali, qualche foro."""
    def f(u, v):
        z = u * 0
        n = .55 * noise(u * 5 + s, z + s, z) + .30 * (1 - 2 * np.abs(noise(u * 13 + s * 2, z, z + s))) + .22 * (1 - 2 * np.abs(noise(u * 34 + s, z + 2, z)))
        k = v < base + amp * n
        if slits: k &= ~((np.abs(noise(u * 9 + s * 5, v * .8, z + 7)) < .016 * slits * np.clip((v - .45) * 4, 0, 1)))
        return k & ~((noise(u * 15 + s, v * 15, z + 3.3) > .80) & (v > .5))
    return f


def inst(v, f, mats):
    """Copie trasformate [(R 3x3, t)] di una mesh, unite."""
    V = [v @ np.asarray(R, float).T + np.asarray(t, float) for R, t in mats]; n = len(v)
    return np.concatenate(V), np.concatenate([np.asarray(f) + n * i for i in range(len(mats))])


def rgba(h, a=1.0): c = srgb(h); return (c[0], c[1], c[2], a)


def refine(v, q):
    """Suddivide i quadrilateri (x4) e leviga: base ad alta densita' per i dettagli scolpiti."""
    v = np.asarray(v, F); q = np.asarray(q, np.int64); n = len(v); e = np.concatenate([q[:, [0, 1]], q[:, [1, 2]], q[:, [2, 3]], q[:, [3, 0]]]); es = np.sort(e, 1); k, inv = np.unique(es[:, 0] * n + es[:, 1], return_inverse=True)
    em = (v[k // n] + v[k % n]) * .5; c = v[q].mean(1); m = len(q); a, b, d, f = [inv[i * m:(i + 1) * m] + n for i in range(4)]; ci = np.arange(m) + n + len(k)
    Q = np.concatenate([np.stack([q[:, 0], a, ci, f], 1), np.stack([a, q[:, 1], b, ci], 1), np.stack([ci, b, q[:, 2], d], 1), np.stack([f, ci, d, q[:, 3]], 1)])
    return smooth_mesh(np.concatenate([v, em, c]), Q, 1), Q


def vnormals(v, q):
    n = np.cross(v[q[:, 2]] - v[q[:, 0]], v[q[:, 3]] - v[q[:, 1]]); N = np.zeros_like(v)
    for i in range(4):
        for c in range(3): N[:, c] += np.bincount(q[:, i], n[:, c], len(v)).astype(F)
    return N / (np.linalg.norm(N, axis=1)[:, None] + 1e-12)


def _r(x, y, z, s=0, p=2): return np.clip(1 - np.abs(noise(x, y, z, s)) * 1.3, 0, 1) ** p
MICRO = {  # rilievo scolpito per materiale: posizioni -> spostamento in metri
    'cloth': lambda x, y, z: .0045 * _r(x * 13, y * 13, z * 5, 1, 2.5) + .0022 * _r(x * 30, y * 30, z * 13, 2, 2),
    'leather': lambda x, y, z: .0024 * _r(x * 24, y * 24, z * 24, 3, 4) + .0012 * noise(x * 60, y * 60, z * 60, 4),
    'metal': lambda x, y, z: -.0055 * np.clip(noise(x * 17, y * 17, z * 17, 5) - .42, 0, 1),
    'rust': lambda x, y, z: -.0045 * np.clip(noise(x * 48, y * 48, z * 48, 7) - .28, 0, 1) - .0060 * np.clip(noise(x * 15, y * 15, z * 15, 8) - .40, 0, 1) + .0010 * noise(x * 90, y * 90, z * 90, 9),
    'gold': lambda x, y, z: -.0035 * np.clip(noise(x * 22, y * 22, z * 22, 5) - .42, 0, 1) - .0012 * (np.abs(noise(x * 30, y * 30, z * 30, 6)) < .05),
    'bone': lambda x, y, z: -.0022 * (np.abs(noise(x * 17, y * 17, z * 8, 10)) < .035) - .0040 * np.clip(noise(x * 60, y * 60, z * 60, 11) - .42, 0, 1) + .0010 * noise(x * 40, y * 40, z * 14, 12),
    'dead': lambda x, y, z: .0042 * _r(x * 10, y * 10, z * 7, 13, 7) + .0020 * _r(x * 34, y * 34, z * 34, 14, 3) - .0050 * np.clip(noise(x * 13, y * 13, z * 13, 15) - .5, 0, 1),
    'skin': lambda x, y, z: .0014 * _r(x * 16, y * 16, z * 12, 13, 7) + .0006 * _r(x * 60, y * 60, z * 60, 14, 3),
    'demon': lambda x, y, z: .0050 * _r(x * 24, y * 24, z * 7, 16, 2.5) + .0045 * _r(x * 9, y * 9, z * 7, 17, 7) + .0022 * _r(x * 55, y * 55, z * 55, 18, 2),
    'stone': lambda x, y, z: .016 * noise(x * 6, y * 6, z * 6, 19) + .008 * noise(x * 17, y * 17, z * 17, 20) + .004 * noise(x * 45, y * 45, z * 45, 21) - .014 * np.clip(1 - np.abs(noise(x * 4.5, y * 4.5, z * 4.5, 22)) / .045, 0, 1),
    'fur': lambda x, y, z: .0110 * _r(x * 34, y * 11, z * 22, 23, 1.6) + .0070 * _r(x * 70, y * 22, z * 46, 24, 1.5),
    'chitin': lambda x, y, z: .0040 * _r(x * 15, y * 15, z * 15, 25, 6) - .0045 * np.clip(noise(x * 50, y * 50, z * 50, 26) - .4, 0, 1) + .0010 * noise(x * 90, y * 90, z * 90, 27),
    'horn': lambda x, y, z: .0022 * _r(x * 22, y * 22, z * 22, 28, 2) + .0012 * noise(x * 70, y * 70, z * 20, 29),
    'wood': lambda x, y, z: .0035 * _r(x * 40, y * 40, z * 6, 30, 2)}


def cull_hidden(lows, dist=.03):
    """Elimina le facce che nessuno puo' vedere (interni, strati coperti): meno triangoli e piu' texture utile."""
    from mathutils.bvhtree import BVHTree; from mathutils import Vector
    V = []; T = []; o = 0
    for l in lows:
        l.data.calc_loop_triangles(); v = np.empty(len(l.data.vertices) * 3, F); l.data.vertices.foreach_get('co', v); V.append(v.reshape(-1, 3)); t = np.empty(len(l.data.loop_triangles) * 3, np.int32); l.data.loop_triangles.foreach_get('vertices', t); T.append(t.reshape(-1, 3) + o); o += len(V[-1])
    bv = BVHTree.FromPolygons([tuple(map(float, x)) for x in np.concatenate(V)], np.concatenate(T).tolist()); R = np.random.default_rng(1); kill = tot = 0
    D = R.normal(size=(18, 3)); D /= np.linalg.norm(D, axis=1)[:, None]
    import bmesh
    for l in lows:
        bad = []
        for p in l.data.polygons:
            n = np.array(p.normal); c = np.array(p.center) + n * .0006; ok = False
            for d in (n, *D):
                d = d if d @ n > 0 else -d
                if d is not n: d = d + n * .25
                if bv.ray_cast(Vector(c), Vector(d), dist)[0] is None: ok = True; break
            if not ok: bad.append(p.index)
        nf = len(l.data.polygons); bm_ = np.zeros(nf, bool); bm_[bad] = True; vt = np.zeros(len(l.data.vertices), bool)
        for ring in range(2):
            vt[:] = False
            for p in l.data.polygons:
                if not bm_[p.index]: vt[list(p.vertices)] = True
            if ring == 0:
                for p in l.data.polygons:
                    if bm_[p.index] and vt[list(p.vertices)].any(): bm_[p.index] = False
        # solo zone coperte ampie: i singoli avvallamenti restano
        e2f = {}
        for p in l.data.polygons:
            if bm_[p.index]:
                for ek in p.edge_keys: e2f.setdefault(ek, []).append(p.index)
        nb = {}
        for fs in e2f.values():
            for a_i in fs: nb.setdefault(a_i, []).extend(fs)
        seen = set()
        for i0 in np.nonzero(bm_)[0].tolist():
            if i0 in seen: continue
            q = [i0]; seen.add(i0); cp = []
            while q:
                x = q.pop(); cp.append(x)
                for y in nb.get(x, ()):
                    if y not in seen: seen.add(y); q.append(y)
            if len(cp) < 40: bm_[cp] = False
        bad = np.nonzero(bm_)[0].tolist()
        tot += len(l.data.polygons); kill += len(bad)
        if bad and len(bad) < len(l.data.polygons):
            b = bmesh.new(); b.from_mesh(l.data); b.faces.ensure_lookup_table(); bmesh.ops.delete(b, geom=[b.faces[i] for i in bad], context='FACES'); 
            b.faces.ensure_lookup_table(); seen = set(); junk = []
            for f0 in b.faces:
                if f0.index in seen: continue
                q = [f0]; seen.add(f0.index); isl = []
                while q:
                    x = q.pop(); isl.append(x)
                    for ed in x.edges:
                        for y in ed.link_faces:
                            if y.index not in seen: seen.add(y.index); q.append(y)
                if len(isl) < 8: junk += isl
            if junk and len(junk) < len(b.faces): bmesh.ops.delete(b, geom=junk, context='FACES')
            b.to_mesh(l.data); b.free()
    print(f'   facce nascoste rimosse: {kill}/{tot}')


def charts(me, lim=62, small=.0):
    """Segna le cuciture UV: crescita di regioni con normale coerente (isole grandi e continue)."""
    import heapq
    nf = len(me.polygons); N = np.empty(nf * 3, F); me.polygons.foreach_get('normal', N); N = np.nan_to_num(N.reshape(-1, 3).astype(float)); A_ = np.empty(nf, F); me.polygons.foreach_get('area', A_)
    ls = np.empty(nf, np.int32); lt = np.empty(nf, np.int32); me.polygons.foreach_get('loop_start', ls); me.polygons.foreach_get('loop_total', lt); le = np.empty(len(me.loops), np.int32); me.loops.foreach_get('edge_index', le); fo = np.repeat(np.arange(nf), lt)
    o = np.argsort(le, kind='stable'); e, f = le[o], fo[o]; m = e[1:] == e[:-1]; E = np.stack([f[:-1][m], f[1:][m]], 1); ei = e[1:][m]
    adj = [[] for _ in range(nf)]
    for a, b in E.tolist(): adj[a].append(b); adj[b].append(a)
    Ns = N * A_[:, None]
    for _ in range(4):
        q = Ns.copy(); np.add.at(q, E[:, 0], Ns[E[:, 1]]); np.add.at(q, E[:, 1], Ns[E[:, 0]]); Ns = q
    Ns /= np.linalg.norm(Ns, axis=1)[:, None] + 1e-12; Nl = Ns.tolist(); Al = A_.tolist(); ch = [-1] * nf; c = 0; L = np.cos(np.radians(lim)); order = np.argsort(-A_)
    for sd in order.tolist():
        if ch[sd] >= 0: continue
        av = [x * Al[sd] for x in Nl[sd]]; h = [(0.0, sd)]
        while h:
            _, x = heapq.heappop(h)
            if ch[x] >= 0: continue
            l = (av[0] ** 2 + av[1] ** 2 + av[2] ** 2) ** .5 + 1e-12; n = Nl[x]; d = (av[0] * n[0] + av[1] * n[1] + av[2] * n[2]) / l
            if d < L and x != sd: continue
            ch[x] = c; a = Al[x]; av = [av[0] + n[0] * a, av[1] + n[1] * a, av[2] + n[2] * a]
            for y in adj[x]:
                if ch[y] < 0: n = Nl[y]; heapq.heappush(h, (1 - (av[0] * n[0] + av[1] * n[1] + av[2] * n[2]) / l, y))
        c += 1
    ch = np.array(ch)
    for _ in range(5):  # assorbe i frammenti nei vicini
        ar = np.bincount(ch, A_, c); cn = np.bincount(ch, minlength=c); tiny = (cn < 14) | (ar < .0035 * A_.sum()); a, b = ch[E[:, 0]], ch[E[:, 1]]; m = a != b; key = np.concatenate([a[m] * c + b[m], b[m] * c + a[m]]); u, n = np.unique(key, return_counts=True); src, dst = u // c, u % c; mp = np.arange(c)
        for i in np.argsort(n): 
            if tiny[src[i]] and (ar[dst[i]] > ar[src[i]] or not tiny[dst[i]]): mp[src[i]] = dst[i]
        if (mp == np.arange(c)).all(): break
        ch = mp[ch]
    seam = np.ones(len(me.edges), bool); same = ch[E[:, 0]] == ch[E[:, 1]]; seam[ei[same]] = False; me.edges.foreach_set('use_seam', seam); u_, ch = np.unique(ch, return_inverse=True); c = len(u_)
    av = np.stack([np.bincount(ch, Ns[:, i] * A_, c) for i in range(3)], 1); av /= np.linalg.norm(av, axis=1)[:, None] + 1e-12
    up = np.where(np.abs(av[:, 2:3]) < .9, np.array([[0, 0, 1.]]), np.array([[0, 1., 0]])); tx = np.cross(up, av); tx /= np.linalg.norm(tx, axis=1)[:, None]; ty = np.cross(av, tx)
    vi = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', vi); co = np.empty(len(me.vertices) * 3, F); me.vertices.foreach_get('co', co); p = co.reshape(-1, 3)[vi]; k = ch[fo]
    uv = np.stack([(p * tx[k]).sum(1), (p * ty[k]).sum(1)], 1); lo_ = np.stack([np.full(c, 1e9)] * 2, 1); np.minimum.at(lo_, k, uv); uv = uv - lo_[k]; g = int(np.ceil(np.sqrt(c))); uv += np.stack([k % g, k // g], 1) * 4.0
    (me.uv_layers.active or me.uv_layers.new(name='UVMap')).data.foreach_set('uv', uv.astype(F).ravel()); return c


def qem_low(lo, tris):
    """Riduce con lib/qem.py (python di sistema: numba); se manca ripiega sul modificatore di Blender."""
    import subprocess, tempfile, bmesh
    me = lo.data; v = np.empty(len(me.vertices) * 3, F); me.vertices.foreach_get('co', v); f = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', f)
    fn = tempfile.mktemp('.npz'); np.savez(fn, v=v.reshape(-1, 3), f=f.reshape(-1, 3), n=tris)
    r = subprocess.run(['python', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'qem.py'), fn], capture_output=True, text=True)
    if r.returncode: print('!! qem', r.stderr[-300:]); md = lo.modifiers.new('d', 'DECIMATE'); md.ratio = tris / len(me.polygons); bpy.ops.object.modifier_apply(modifier='d'); return
    z = np.load(fn); v, f = z['v'], z['f']; z.close(); os.remove(fn); n = me.name; nm = bpy.data.meshes.new(n); nm.from_pydata(v.tolist(), [], f.tolist()); nm.update(); lo.data = nm; bpy.data.meshes.remove(me)
    nm.polygons.foreach_set('use_smooth', np.ones(len(nm.polygons), bool))


class Asset:
    def __init__(self, name, bones=None):
        self.name = name; self.bones = bones or {}; self.parts = []; self.tf = .75; self.t0 = time.time()

    def add(self, nm, d, g, m, w=None, tris=2000, grp='body', smooth=2, paint=None):
        """Aggiunge un pezzo da SDF. w: nome osso, lista ossa (auto) o funzione(verts)->{osso:pesi}. paint(verts)->RGBA per vertice."""
        v, q = surface_nets(d, g)
        if len(v) == 0: print('!! vuoto', nm); return
        if smooth: v = smooth_mesh(v, q, smooth)
        kd = m.get('kind', ''); low = None; k = getattr(self, 'micro', 0)
        if k and kd in MICRO:
            low = (v, q); vv = v
            if len(q) < 260000: v, q = refine(v, q)
            x, y, z = (v / k).T; v = v + vnormals(v, q) * (MICRO[kd](x, y, z) * k)[:, None].astype(F)
        self.addm(nm, v, q, m, w, tris, grp, paint(v) if paint else None, low); print(f'   {nm} {len(v)} {time.time() - self.t0:.0f}s')

    def detail(self, v, f, m, nm=None):
        """Dettaglio solo ad alta definizione (cuciture, borchie): finisce nelle texture del pezzo nm (o dell'ultimo)."""
        p = self.parts[-1] if nm is None else next(x for x in self.parts if x['n'] == nm)
        p.setdefault('ex', []).append(mesh_obj('det', v, f, m))

    def bvh(self, nm=None):
        from mathutils.bvhtree import BVHTree
        p = self.parts[-1] if nm is None else next(x for x in self.parts if x['n'] == nm); me = p['hi'].data
        return BVHTree.FromPolygons([tuple(v.co) for v in me.vertices], [tuple(q.vertices) for q in me.polygons])

    def stitch(self, pts, m, step=.011, L=.0065, r=.0011, nm=None, lift=.0004, cross=False, cen=None):
        """Punti di cucitura lungo una polilinea proiettata sulla superficie del pezzo."""
        from mathutils import Vector
        t = self.bvh(nm); P = np.array(pts, float); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
        s_ = np.arange(step * .5, d[-1], step); Q = np.stack([np.interp(s_, d, P[:, i]) for i in range(3)], 1); T = np.stack([np.interp(np.minimum(s_ + .002, d[-1]), d, P[:, i]) for i in range(3)], 1) - Q
        M = []
        for i, (q, tt) in enumerate(zip(Q, T)):
            if cen is None: co, n, _, _ = t.find_nearest(Vector(q))
            else: d_ = q - cen; d_ /= np.linalg.norm(d_); co, n, _, _ = t.ray_cast(Vector(cen + d_ * .6), Vector(-d_))
            if co is None or np.linalg.norm(tt) < 1e-7: continue
            n = np.array(n); a = tt - n * (tt @ n); a /= np.linalg.norm(a) + 1e-9
            if cross: b = np.cross(n, a); a = a * .55 + b * (.83 if i % 2 else -.83)
            b = np.cross(n, a); M.append((np.stack([b, n, a], 1), np.array(co) + n * lift))
        if not M: return
        g = Grid((-r * 1.6, -r * 1.6, -L * .5 - r * 1.5), (r * 1.6, r * 1.6, L * .5 + r * 1.5), r * .5); v, f = surface_nets(cone(g, (0, 0, -L * .5), (0, 0, L * .5), r, r), g)
        self.detail(*inst(v, f, M), m, nm)

    def studs(self, nm, zs, m, n=26, r=.0055, y0=0.0, x0=0.0, a0=0, a1=360, cond=None):
        """Borchie emisferiche sulla superficie del pezzo nm, ad anello a quota z."""
        from mathutils import Vector
        t = self.bvh(nm); g = Grid((-r * 1.5,) * 3, (r * 1.5,) * 3, r * .3); vv, ff = surface_nets(np.maximum(sphere(g, (0, 0, 0), r), -g.z - r * .3), g); M = []
        for z in (zs if hasattr(zs, '__iter__') else [zs]):
            for a in np.radians(np.linspace(a0, a1, n, endpoint=a1 - a0 < 359)):
                d = np.array([np.sin(a), -np.cos(a), 0]); co, no, _, _ = t.ray_cast(Vector((x0 + d[0] * 1.5, y0 + d[1] * 1.5, z)), Vector(-d))
                if co is None or (cond and not cond(co)): continue
                M.append((look(np.array(no)), np.array(co)))
        if M: self.detail(*inst(vv, ff, M), m, nm)

    def tufts(self, nm, src, m, w, count, L, W, dirf, mask=None, seed=0, grp='body', seg=3, lift=.35, jit=.35, bend=.5):
        """Ciuffi di pelo/setole: ciocche curve distribuite sulla superficie del pezzo src."""
        p = next(x for x in self.parts if x['n'] == src); me = p['hi'].data; n = len(me.vertices); co = np.empty(n * 3, F); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); no = np.empty(n * 3, F); me.vertex_normals.foreach_get('vector', no); no = no.reshape(-1, 3); R = np.random.default_rng(seed)
        ok = np.nonzero(mask(co, no))[0] if mask else np.arange(n); idx = R.choice(ok, min(count, len(ok)), replace=False)
        def fn(u, v): a = (u - .5) * 2; ww = W * (1 - v) ** .7 * (.55 + 1.1 * v * (1 - v) * 1.6); return a * ww, bend * L * v ** 2 * -.5 + W * .35 * (1 - a * a) * (1 - v), v * L
        vv = np.linspace(0, 1, seg); q3 = []
        for x in vv: a_, b_, c_ = [np.array(fn(np.array(u), np.array(x)), float) for u in (0., 1., .5)]; q3 += [a_ - (0, W * .1, 0), b_ - (0, W * .1, 0), c_ + (0, W * .16, 0)]
        lo = (np.array(q3), np.array([[3 * i + a, 3 * i + b, 3 * i + 3 + b, 3 * i + 3 + a] for i in range(seg - 1) for a, b in ((0, 1), (1, 2), (2, 0))])); hi = sheet(lambda u, v: (lambda q: (q[0], q[1] + W * .16 * np.sin(u * 26 + 6 * v), q[2]))(fn(u, v)), 15, 14, W * .28); M = []
        for i in idx:
            nn = no[i]; d = np.array(dirf(co[i], nn), float); d = d - nn * (d @ nn); d /= np.linalg.norm(d) + 1e-9; d = d + nn * lift * R.uniform(.5, 1.5) + R.normal(0, jit, 3) * .5; d /= np.linalg.norm(d); y = nn - d * (nn @ d); y /= np.linalg.norm(y) + 1e-9; M.append((np.stack([np.cross(y, d), y, d], 1) * R.uniform(.65, 1.35), co[i] - nn * W * .3))
        v, f = inst(*hi, M); c = np.zeros((len(v), 4)); c[:, 3] = np.repeat(R.uniform(0, .5, len(M)), len(hi[0])); self.addm(nm, v, f, m, w, 10 ** 9, grp, c, inst(*lo, M))

    def addm(self, nm, v, q, m, w=None, tris=2000, grp='body', paint=None, low=None):
        hi = mesh_obj(nm + '_hi', v, q, m)
        if paint is not None:
            me = hi.data; li = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', li); c = np.asarray(paint, F)[li]
            me.uv_layers['P0'].data.foreach_set('uv', c[:, :2].ravel()); me.uv_layers['P1'].data.foreach_set('uv', c[:, 2:].ravel())
        lo = mesh_obj(nm + '_lo', *(low or (v, q)), None)
        n = sum(len(p.vertices) - 2 for p in lo.data.polygons)
        tris = int(tris * self.tf)
        if n > tris:
            t = lo.modifiers.new('t', 'TRIANGULATE'); bpy.context.view_layer.objects.active = lo; lo.select_set(True); bpy.ops.object.modifier_apply(modifier='t')
            lo.data.validate()
            qem_low(lo, tris)
            lo.select_set(False)
        self.nt = getattr(self, 'nt', []) + [(nm, sum(len(p.vertices) - 2 for p in lo.data.polygons), tris)]
        self.parts.append(dict(n=nm, hi=hi, lo=lo, w=w, grp=grp))

    # pesi
    def _weights(self, lo, w):
        v = np.empty(len(lo.data.vertices) * 3, F); lo.data.vertices.foreach_get('co', v); v = v.reshape(-1, 3)
        if w is None: return
        if isinstance(w, str): W = {w: np.ones(len(v))}
        elif callable(w): W = w(v)
        else:
            tau = .022
            if isinstance(w, tuple): w, tau = w
            D = []
            for b in w:
                a, e = np.array(self.bones[b][1], F), np.array(self.bones[b][2], F); d = e - a
                t = np.clip(((v - a) @ d) / (d @ d), 0, 1); D.append(np.linalg.norm(v - a - t[:, None] * d, axis=1))
            D = np.stack(D, 1); W0 = np.exp(-(D - D.min(1, keepdims=True)) / tau)
            ed = np.empty(len(lo.data.edges) * 2, np.int32); lo.data.edges.foreach_get('vertices', ed); ed = ed.reshape(-1, 2)
            deg = np.bincount(ed.ravel(), minlength=len(v))[:, None] + 1e-6
            for _ in range(4):
                s = np.stack([np.bincount(ed[:, 0], W0[ed[:, 1], c], len(v)) + np.bincount(ed[:, 1], W0[ed[:, 0], c], len(v)) for c in range(W0.shape[1])], 1)
                W0 = .5 * W0 + .5 * s / deg
            W = {b: W0[:, i] for i, b in enumerate(w)}
        names = list(W); A = np.stack([W[b] for b in names], 1)
        if A.shape[1] > 4:
            th = np.sort(A, 1)[:, -4][:, None]; A = np.where(A >= th, A, 0)
        A = A / (A.sum(1, keepdims=True) + 1e-9)
        for i, b in enumerate(names):
            vg = lo.vertex_groups.new(name=b)
            for j in np.nonzero(A[:, i] > .01)[0]: vg.add([int(j)], float(A[j, i]), 'REPLACE')

    def armature(self):
        ad = bpy.data.armatures.new('Rig'); a = bpy.data.objects.new('Rig', ad); S.collection.objects.link(a)
        bpy.context.view_layer.objects.active = a; bpy.ops.object.mode_set(mode='EDIT')
        for b, (par, h, t, *z) in self.bones.items():
            e = ad.edit_bones.new(b); e.head = h; e.tail = t
            if z: e.align_roll(z[0])   # quarto valore: direzione dell'asse Z dell'osso
        for b, (par, *_) in self.bones.items():
            if par: ad.edit_bones[b].parent = ad.edit_bones[par]
        bpy.ops.object.mode_set(mode='OBJECT')
        return a

    def finish(self, size=2048, sub='chars', emi=True, uvmargin=.003):
        lows = [p['lo'] for p in self.parts]
        if getattr(self, 'cull', True): cull_hidden(lows, getattr(self, 'cull_d', .03))
        for p in self.parts: self._weights(p['lo'], p['w'])
        for o in lows:
            v = np.empty(len(o.data.vertices) * 3, F); o.data.vertices.foreach_get('co', v)
            if not np.isfinite(v).all(): print('!! NaN in', o.name, np.isnan(v).sum()); o.data.vertices.foreach_set('co', np.nan_to_num(v))
            if o.data.validate(): print('!! mesh corretta', o.name)
        S.render.bake.cage_extrusion = getattr(self, 'cage', .012); S.render.bake.max_ray_distance = getattr(self, 'cage', .012) * 2.2 + .014
        print('   isole:', sum(charts(o.data) for o in lows))
        for o in lows:
            u = np.empty(len(o.data.loops) * 2, F); L_ = o.data.uv_layers.active.data; L_.foreach_get('uv', u)
            if not np.isfinite(u).all(): print('!! UV NaN in', o.name, np.isnan(u).sum()); L_.foreach_set('uv', np.nan_to_num(u))
        bpy.ops.object.select_all(action='DESELECT')
        for o in lows: o.select_set(True)
        bpy.context.view_layer.objects.active = lows[0]
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.uv.select_all(action='SELECT')
        bpy.ops.uv.pack_islands(margin_method='FRACTION', margin=min(uvmargin, 5 / size), rotate=True, shape_method='CONCAVE')
        bpy.ops.object.mode_set(mode='OBJECT')
        bm = bpy.data.materials.new('bake_' + self.name); bm.use_nodes = True
        tex = bm.node_tree.nodes.new('ShaderNodeTexImage'); bm.node_tree.nodes.active = tex
        for o in lows: o.data.materials.clear(); o.data.materials.append(bm)
        d = os.path.join(GAME, sub); os.makedirs(d, exist_ok=True)
        def bake(ps, bt, sm, sz, pairs, s2a):
            im = bpy.data.images.new(ps, sz, sz, alpha=False, float_buffer=False); im.colorspace_settings.name = 'sRGB' if ps in ('col', 'emi') else 'Non-Color'
            im.generated_color = (.5, .5, 1, 1) if ps == 'nrm' else ((1, 1, 1, 1) if ps == 'ao' else (0, 0, 0, 1))
            tex.image = im; S.cycles.samples = sm; S.render.bake.use_selected_to_active = s2a
            bpy.ops.object.select_all(action='DESELECT')
            for o in pairs: o.select_set(True)
            bpy.context.view_layer.objects.active = pairs[0]
            bpy.ops.object.bake(type=bt, use_clear=False, margin=6)
            return im
        def joined(obs, off):
            cp = []
            for i, o in [(i, x) for i, y in enumerate(obs) for x in (y if isinstance(y, list) else [y])]:
                c = o.copy(); c.data = o.data.copy(); c.hide_render = False; S.collection.objects.link(c)
                if off: c.data.transform(__import__('mathutils').Matrix.Translation(((i % 7) * 4.0, (i // 7) * 4.0, 0)))
                cp.append(c)
            bpy.ops.object.select_all(action='DESELECT')
            for c in cp: c.select_set(True)
            bpy.context.view_layer.objects.active = cp[0]
            if len(cp) > 1: bpy.ops.object.join()
            return cp[0]
        his = [[p['hi']] + p.get('ex', []) for p in self.parts]
        LO, HI = joined(lows, True), joined(his, True)
        for o in lows + sum(his, []): o.hide_render = True
        ims = {}
        for ps, bt, sm in (('col', 'EMIT', 6), ('orm', 'EMIT', 10), ('nrm', 'NORMAL', 4), ('emi', 'EMIT', 1)):
            if ps == 'emi' and not emi: continue
            set_pass(ps); ims[ps] = bake(ps, bt, sm, size // 2 if ps == 'emi' else size, [LO, HI], True)
        bpy.data.objects.remove(LO); bpy.data.objects.remove(HI)
        LA = joined(lows, False); S.world = S.world or bpy.data.worlds.new('aw'); S.world.light_settings.distance = getattr(self, 'ao_d', .12)
        ao = bake('ao', 'AO', 32, size, [LA], False); bpy.data.objects.remove(LA)
        px = lambda im: np.array(im.pixels[:], F).reshape(-1, 4) if False else (lambda b: (im.pixels.foreach_get(b), b.reshape(-1, 4))[1])(np.empty(len(im.pixels), F))
        A_ = px(ao)[:, 0]
        c = px(ims['col']); c[:, :3] *= (.45 + .55 * A_)[:, None]; ims['col'].pixels.foreach_set(c.ravel())
        r = px(ims['orm']); r[:, 0] = np.minimum(r[:, 0], A_); ims['orm'].pixels.foreach_set(r.ravel())
        for ps, im in ims.items():
            im.filepath_raw = os.path.join(d, f'{self.name}_{ps}.png'); im.file_format = 'PNG'; im.save()
        print(f'   bake ok {time.time() - self.t0:.0f}s')
        for o in sum(his, []): bpy.data.objects.remove(o)
        for o in lows: o.hide_render = False
        # unione per gruppo
        out = []
        for g in dict.fromkeys(p['grp'] for p in self.parts):
            obs = [p['lo'] for p in self.parts if p['grp'] == g]
            bpy.ops.object.select_all(action='DESELECT')
            for o in obs: o.select_set(True)
            bpy.context.view_layer.objects.active = obs[0]
            if len(obs) > 1: bpy.ops.object.join()
            obs[0].name = 'm_' + g; obs[0].data.name = f'{self.name}_{g}'; out.append(obs[0])
        for o in out: o.data.materials.clear(); o.data.materials.append(bpy.data.materials.get('M') or bpy.data.materials.new('M'))
        if self.bones:
            a = self.armature()
            for o in out: o.parent = a; o.modifiers.new('a', 'ARMATURE').object = a
        tr = sum(len(p.vertices) - 2 for o in out for p in o.data.polygons)
        bpy.ops.export_scene.gltf(filepath=os.path.join(d, self.name + '.glb'), export_format='GLB', export_materials='NONE',
                                  export_animations=False, export_tangents=False, export_apply=False)
        print('   tri:', sorted(((b, a) for a, b, _ in self.nt), reverse=True)[:14])
        print(f'## {self.name}: {tr} tri, {time.time() - self.t0:.0f}s')
        return out


def lite(name, tris=7000, sub='chars'):
    """Versione leggera a mesh unica (immagini residue, cloni): stesso scheletro, nessuna texture."""
    a = next(o for o in S.objects if o.type == 'ARMATURE'); cp = []
    for o in [o for o in S.objects if o.type == 'MESH']: c = o.copy(); c.data = o.data.copy(); S.collection.objects.link(c); cp.append(c)
    bpy.ops.object.select_all(action='DESELECT')
    for c in cp: c.select_set(True)
    bpy.context.view_layer.objects.active = cp[0]; bpy.ops.object.join(); c = cp[0]; c.name = 'm_lite'; c.modifiers.clear()
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.0004); bpy.ops.object.mode_set(mode='OBJECT')
    for _ in range(6):
        n = sum(len(p.vertices) - 2 for p in c.data.polygons)
        if n < tris * 1.15: break
        md = c.modifiers.new('d', 'DECIMATE'); md.ratio = tris / n; bpy.ops.object.modifier_apply(modifier='d')
        if n - len(c.data.polygons) < 50: bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.004 * (_ + 1)); bpy.ops.object.mode_set(mode='OBJECT')
    c.modifiers.new('a', 'ARMATURE').object = a
    bpy.ops.object.select_all(action='DESELECT'); c.select_set(True); a.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(GAME, sub, name + '_lite.glb'), export_format='GLB', export_materials='NONE', export_animations=False, use_selection=True)
    print(f'## {name}_lite: {sum(len(p.vertices) - 2 for p in c.data.polygons)} tri'); bpy.data.objects.remove(c)


def preview(name, sub='chars', cams=((-25, 78, 3.1), (150, 75, 3.1)), h=1.0, res=700, out=None):
    """Render rapido di controllo con texture bakate."""
    d = os.path.join(GAME, sub)
    m = bpy.data.materials['M']; m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; n.clear()
    b = n.new('ShaderNodeBsdfPrincipled'); o = n.new('ShaderNodeOutputMaterial'); l.new(b.outputs[0], o.inputs[0])
    def T(ps, nc):
        t = n.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(os.path.join(d, f'{name}_{ps}.png'))
        if nc: t.image.colorspace_settings.name = 'Non-Color'
        return t.outputs[0]
    l.new(T('col', 0), b.inputs['Base Color']); s = n.new('ShaderNodeSeparateColor'); l.new(T('orm', 1), s.inputs[0])
    l.new(s.outputs[1], b.inputs['Roughness']); l.new(s.outputs[2], b.inputs['Metallic'])
    nm = n.new('ShaderNodeNormalMap'); l.new(T('nrm', 1), nm.inputs['Color']); l.new(nm.outputs[0], b.inputs['Normal'])
    if os.path.exists(os.path.join(d, name + '_emi.png')):
        l.new(T('emi', 0), b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 3
    w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.10, .11, .14, 1) if 'Background' in w.node_tree.nodes else None
    import math
    for az, el, en, c, sz in ((40, 50, 260, (1, .85, .7), 1.5), (-120, 40, 220, (.55, .6, 1), 1), (190, 60, 160, (.7, .5, 1), 1)):
        L = bpy.data.lights.new('l', 'AREA'); L.energy = en; L.color = c; L.size = sz; lo = bpy.data.objects.new('l', L); S.collection.objects.link(lo)
        a, e = math.radians(az - 90), math.radians(el); lo.location = (4 * math.cos(a) * math.cos(e), 4 * math.sin(a) * math.cos(e), h + 4 * math.sin(e))
        from mathutils import Vector
        lo.rotation_euler = (Vector((0, 0, h)) - lo.location).to_track_quat('-Z', 'Y').to_euler()
    cd = bpy.data.cameras.new('c'); cd.lens = 50; c = bpy.data.objects.new('c', cd); S.collection.objects.link(c); S.camera = c
    S.cycles.samples = 40; S.cycles.use_denoising = True; S.render.resolution_x = res; S.render.resolution_y = int(res * 1.25)
    S.view_settings.exposure = .6
    fs = []
    for i, cc in enumerate(cams):
        az, el, dist = cc[:3]; hh = cc[3] if len(cc) > 3 else h
        a, e = math.radians(az - 90), math.radians(90 - el)
        c.location = (dist * math.cos(a) * math.cos(e), dist * math.sin(a) * math.cos(e), hh + dist * math.sin(e))
        c.rotation_euler = (Vector((0, 0, hh)) - c.location).to_track_quat('-Z', 'Y').to_euler()
        os.makedirs(os.path.join(ROOT, 'art', 'out'), exist_ok=True)
        S.render.filepath = os.path.join(ROOT, 'art', 'out', f'{name}_{i}.png'); bpy.ops.render.render(write_still=True); fs.append(S.render.filepath)
    import numpy as np
    ims = [bpy.data.images.load(f) for f in fs]
    arr = [np.array(i.pixels[:], F).reshape(i.size[1], i.size[0], 4) for i in ims]
    w_ = np.concatenate(arr, 1); im = bpy.data.images.new('sheet', w_.shape[1], w_.shape[0]); im.pixels = w_.ravel()
    im.filepath_raw = os.path.join(ROOT, 'art', 'out', f'{name}.png'); im.file_format = 'PNG'; im.save()
    for f in fs: os.remove(f)
