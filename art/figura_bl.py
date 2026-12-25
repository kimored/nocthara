"""Blender: UV, occlusione, scheletro ed esportazione di un personaggio da art/cache/<nome>_geo.pkl. Scrive <nome>.glb e cache/<nome>_uv.npz per la pittura.
Uso: blender -b -P art/figura_bl.py -- nome [--fast] [--out=cartella]"""
import sys, os, pickle; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'lib'))
from bk import *; import bk
t0 = time.time(); CA = os.path.join(ROOT, 'art', 'cache'); NOME = sys.argv[sys.argv.index('--') + 1]; Z = pickle.load(open(os.path.join(CA, NOME + '_geo.pkl'), 'rb')); OP = Z.get('opt', {}); OUT = next((a[6:] for a in sys.argv if a.startswith('--out=')), os.path.join(GAME, 'weapons' if OP.get('arma') else 'chars')); FAST = '--fast' in sys.argv; AOS = 2048; AOD = OP.get('ao', .09)
parts = [p for i in sorted(Z['R']) for p in Z['R'][i]]; S = None
def compat(p, kf):
    """Tiene solo le facce kf e i vertici che usano."""
    f = p['f'][kf]; u = np.unique(f); m = np.full(len(p['v']), -1); m[u] = np.arange(len(u)); p['f'] = m[f].astype(np.int32)
    for k in ('v', 'N', 'w', 'attr', 'ow', 'va'): p[k] = p[k][u]
    if p['uvc'] is not None: p['uvc'] = p['uvc'][kf]
SB = np.random.default_rng(1).dirichlet((1, 1, 1), OP.get('campioni', 14)).astype(F)   # triangoli grandi: servono piu' campioni
def voto(m, v):
    """UV in metri e quota di superficie difettosa: campioni che cadono nella stessa cella ma lontani in 3D, o triangoli schiacciati."""
    u = np.empty(len(m.loops) * 2, F); m.uv_layers.active.data.foreach_get('uv', u); vi = np.empty(len(m.loops), np.int32); m.loops.foreach_get('vertex_index', vi); q = u.reshape(-1, 3, 2); t = v[vi].reshape(-1, 3, 3); d1, d2 = q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]; au = np.abs(d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]); aw = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1); k = float(np.sqrt(aw.sum() / max(au.sum(), 1e-12))); q = q * k; au = au * k * k
    if (q.reshape(-1, 2).max(0) - q.reshape(-1, 2).min(0)).max() > 3: return q, 9.
    P = np.einsum('sk,tkc->tsc', SB, t).reshape(-1, 3); Q = np.einsum('sk,tkc->tsc', SB, q).reshape(-1, 2); c = np.floor(Q / .0016).astype(np.int64); key = c[:, 0] * 2000003 + c[:, 1]; o = np.argsort(key, kind='stable'); s = key[o][1:] == key[o][:-1]; far = np.linalg.norm(P[o][1:] - P[o][:-1], axis=1) > .007; W = np.repeat(aw, len(SB)) / (aw.sum() * len(SB)); return q, float((W[o][1:] * (s & far)).sum() * 2 + (aw * ((au < .16 * aw) | (au > 5 * aw))).sum() / aw.sum())
def comp(A, n, ok):
    """Componenti connesse (propagazione del minimo) tra i triangoli ok, sugli archi A."""
    l = np.arange(n); A = A[ok[A[:, 0]] & ok[A[:, 1]]]
    while len(A):
        k = l.copy(); np.minimum.at(k, A[:, 0], l[A[:, 1]]); np.minimum.at(k, A[:, 1], l[A[:, 0]]); k = k[k]
        if (k == l).all(): break
        l = k
    return l
def ripara(m, v, q):
    """Stacca le zone che si sovrappongono o si schiacciano e le proietta a parte, in piano: nessun texel condiviso."""
    vi = np.empty(len(m.loops), np.int32); m.loops.foreach_get('vertex_index', vi); T = vi.reshape(-1, 3); t = v[T]; n = len(T); cr = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); aw = np.linalg.norm(cr, axis=1); E = np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1).astype(np.int64); key = E[:, 0] * (len(v) + 1) + E[:, 1]; tid = np.tile(np.arange(n), 3); o = np.argsort(key, kind='stable'); s = key[o][1:] == key[o][:-1]; A = np.stack([tid[o][:-1][s], tid[o][1:][s]], 1); q = q.copy(); q -= q.reshape(-1, 2).min(0)
    for it in range(OP.get('giri', 8)):
        d1, d2 = q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]; au = np.abs(d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]); P = np.einsum('sk,tkc->tsc', SB, t).reshape(-1, 3); Q = np.einsum('sk,tkc->tsc', SB, q).reshape(-1, 2); c = np.floor(Q / .0014).astype(np.int64); ky = c[:, 0] * 2000003 + c[:, 1]; o = np.argsort(ky, kind='stable'); s = (ky[o][1:] == ky[o][:-1]) & (np.linalg.norm(P[o][1:] - P[o][:-1], axis=1) > .0055); ti = np.repeat(np.arange(n), len(SB))[o]; a, b = ti[:-1][s], ti[1:][s]; sq = (au < .16 * aw) | (au > 5 * aw); out = sq.copy()
        if not len(a) and not sq.any(): break
        bad = sq.copy(); bad[a] = True; bad[b] = True; l = comp(A, n, bad); ar = np.bincount(l, aw, n); la, lb = l[a], l[b]; df = la != lb; out[np.isin(l, np.where(ar[la[df]] <= ar[lb[df]], la[df], lb[df]))] = True; sm = ~df; out[np.where(aw[a[sm]] < aw[b[sm]], a[sm], b[sm])] = True; l = comp(A, n, out & bad); x0 = q[..., 0].max() + .004
        for k in np.unique(l[out]):
            j = np.nonzero((l == k) & out)[0]; N = cr[j].sum(0); N = N / (np.linalg.norm(N) + 1e-12); e1 = np.cross(N, (.3, .1, .95) if abs(N[2]) < .9 else (1, 0, .1)); e1 /= np.linalg.norm(e1); e2 = np.cross(N, e1); w = np.stack([t[j] @ e1, t[j] @ e2], -1); w -= w.reshape(-1, 2).min(0); q[j] = w + (x0, 0); x0 += w[..., 0].max() + .004
    return q
# facce sepolte sotto altri pezzi: si cuoce l'occlusione sui vertici e si tolgono (piu' risoluzione a cio' che si vede, meno triangoli)
reset(); S = bpy.context.scene; n0 = sum(len(p['f']) for p in parts); o = mesh_obj('tutto', np.concatenate([p['v'] for p in parts]), np.concatenate([p['f'] + k for p, k in zip(parts, np.cumsum([0] + [len(p['v']) for p in parts]))])); m = o.data; m.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); m.color_attributes.active_color_index = 0; m.color_attributes.render_color_index = 0
S.world = S.world or bpy.data.worlds.new('w'); S.world.light_settings.distance = AOD; S.cycles.samples = 192; S.render.bake.use_selected_to_active = False; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; o.data.materials.append(bpy.data.materials.new('v')); bpy.ops.object.bake(type='AO', target='VERTEX_COLORS'); c = np.empty(len(m.vertices) * 4, F); m.color_attributes['Col'].data.foreach_get('color', c); va = c.reshape(-1, 4)[:, 0]; k = 0
for p in parts:
    nv = len(p['v']); p['va'] = va[k:k + nv, None]; vis = va[k:k + nv] > .004; k += nv
    if p['n'] in OP.get('tieni', ()): vis[:] = True   # si scoprono muovendo le braccia
    for _ in range(OP.get('bordo', 3)): q = vis[p['f']].any(1); vis[p['f'][q].ravel()] = True
    compat(p, vis[p['f']].any(1))
parts = [p for p in parts if len(p['f']) > 40]; print(f"## nascoste tolte: {n0} -> {sum(len(p['f']) for p in parts)} tri, {time.time()-t0:.0f}s")
reset(); S = bpy.context.scene; obs = []
for p in parts:
    o = mesh_obj(p['n'], p['v'], p['f']); nv = len(o.data.vertices)
    if o.data.validate() or len(o.data.vertices) != nv: print('!! mesh corretta', p['n'])
    m = o.data
    if p['uvc'] is not None: (m.uv_layers.new(name='UVMap') if not m.uv_layers else m.uv_layers.active).data.foreach_set('uv', (p['uvc'] * p['uvk']).ravel())   # ciocche e lembi: rettangoli dritti, in metri
    else:   # pezzi scolpiti: si provano piu' tagli e si tiene quello senza sovrapposizioni ne' zone schiacciate
        best = None
        for lim, slim in ((70, 0), (70, 1), (52, 0), (52, 1), (38, 0)):
            charts(m, lim)
            if slim: bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.unwrap(method='MINIMUM_STRETCH', fill_holes=True, correct_aspect=False, iterations=10, no_flip=True); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
            q, bad = voto(m, p['v']); c = bad + .0008 * lim * 0 + (.002 if lim < 60 else 0) + (.004 if lim < 45 else 0)
            if best is None or c < best[0]: best = (c, q, bad, lim, slim)
            if bad < .0015: break
        if best[2] > .0002: best = (0, ripara(m, p['v'], best[1])) + best[2:]
        m.uv_layers.active.data.foreach_set('uv', (best[1] * p['uvk']).ravel())
    obs.append(o)
    o.data.normals_split_custom_set_from_vertices(p['N'].tolist()); ca = o.data.color_attributes.new('w', 'BYTE_COLOR', 'POINT'); cc = np.ones((len(p['v']), 4), F); cc[:, :3] = p['ow'][:, None]; ca.data.foreach_set('color', cc.ravel())
    for j, b in enumerate(p['wb']):
        vg = o.vertex_groups.new(name=b); w = np.round(p['w'][:, j], 2)
        for q in np.unique(w):
            if q > 0: vg.add(np.nonzero(w == q)[0].tolist(), float(q), 'REPLACE')
print(f'uv {time.time()-t0:.0f}s')
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in obs]; bpy.context.view_layer.objects.active = obs[0]
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(margin_method='FRACTION', margin=.0014, rotate=True, rotate_method='CARDINAL', shape_method='AABB'); bpy.ops.object.mode_set(mode='OBJECT'); print(f'pack {time.time()-t0:.0f}s')
UV, P, N, A, I = [], [], [], [], []
for k, (o, p) in enumerate(zip(obs, parts)):
    m = o.data; m.calc_loop_triangles(); n = len(m.loops); uv = np.empty(n * 2, F); m.uv_layers.active.data.foreach_get('uv', uv); li = np.empty(len(m.loop_triangles) * 3, np.int32); m.loop_triangles.foreach_get('loops', li); vi = np.empty(n, np.int32); m.loops.foreach_get('vertex_index', vi); v = vi[li]
    UV.append(uv.reshape(-1, 2)[li].reshape(-1, 3, 2)); P.append(p['v'][v].reshape(-1, 3, 3)); N.append(p['N'][v].reshape(-1, 3, 3)); A.append(np.concatenate([p['attr'], p['va']], 1)[v].reshape(-1, 3, 5)); I.append(np.full(len(li) // 3, k, np.int32))
# occlusione, in un'unica cottura
mt = bpy.data.materials.new('b'); mt.use_nodes = True; tx = mt.node_tree.nodes.new('ShaderNodeTexImage'); mt.node_tree.nodes.active = tx; im = bpy.data.images.new('ao', AOS, AOS, float_buffer=False); im.colorspace_settings.name = 'Non-Color'; im.generated_color = (1, 1, 1, 1); tx.image = im
for o in obs: o.data.materials.clear(); o.data.materials.append(mt)
S.world = S.world or bpy.data.worlds.new('w'); S.world.light_settings.distance = AOD; S.cycles.samples = 32 if FAST else 96; S.render.bake.use_selected_to_active = False; cp = []
for o in obs: c = o.copy(); c.data = o.data.copy(); c.vertex_groups.clear(); S.collection.objects.link(c); cp.append(c); o.hide_render = True
bpy.ops.object.select_all(action='DESELECT'); [c.select_set(True) for c in cp]; bpy.context.view_layer.objects.active = cp[0]; bpy.ops.object.join(); bpy.ops.object.bake(type='AO', use_clear=False, margin=6); bpy.data.objects.remove(cp[0]); ao = np.empty(AOS * AOS * 4, F); im.pixels.foreach_get(ao)
np.savez(os.path.join(CA, NOME + '_uv.npz'), uv=np.concatenate(UV), p=np.concatenate(P), n=np.concatenate(N), a=np.concatenate(A), i=np.concatenate(I), ao=ao.reshape(AOS, AOS, 4)[:, :, 0], names=np.array([p['n'] for p in parts])); print(f'ao {time.time()-t0:.0f}s')
As = None if OP.get('arma') else Asset(NOME, Z['bones']); out = []
for g in dict.fromkeys(p['grp'] for p in parts):
    os_ = [o for o, p in zip(obs, parts) if p['grp'] == g]; bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in os_]; bpy.context.view_layer.objects.active = os_[0]
    if len(os_) > 1: bpy.ops.object.join()
    os_[0].name = 'm_' + g; os_[0].data.name = NOME + '_' + g; out.append(os_[0])
a = As.armature() if As else None
PO = Z.get('posa')
if a and PO:   # il riposo dello scheletro non e' la posa di modellazione: le mani si scolpiscono socchiuse e riposano chiuse sull'arma
    from mathutils import Matrix
    for n, R_ in PO.items(): pb = a.pose.bones[n]; B_ = a.data.bones[n].matrix_local.to_3x3(); pb.rotation_mode = 'QUATERNION'; pb.rotation_quaternion = (B_.inverted() @ Matrix(np.asarray(R_).tolist()) @ B_).to_quaternion()
    bpy.context.view_layer.update()
for o in out:
    o.data.materials.clear(); o.data.materials.append(bpy.data.materials.get('M') or bpy.data.materials.new('M'))
    if a: o.parent = a; o.modifiers.new('a', 'ARMATURE').object = a
    else: o.vertex_groups.clear(); o.name = NOME
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, NOME + '.glb'), export_format='GLB', export_materials='NONE', export_animations=False, export_rest_position_armature=not PO, export_tangents=False, export_apply=False, export_vertex_color='ACTIVE', export_all_vertex_colors=True, export_active_vertex_color_when_no_material=True); print(f'## {NOME}.glb {sum(len(p["f"]) for p in parts)} tri {time.time()-t0:.0f}s')
