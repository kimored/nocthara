"""Mesh unica leggera dell'assassino (immagini residue, cloni) ricavata dal .glb finale."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'lib'))
import bpy, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform
T = 24000; G = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'assets', 'chars')
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.join(G, 'assassin.glb'))
a = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); ms = [o for o in bpy.data.objects if o.type == 'MESH' and o.name.startswith('m_')]
for o in list(bpy.data.objects):
    if o.type == 'MESH' and o not in ms: bpy.data.objects.remove(o)
# le mani si scolpiscono socchiuse ma riposano chiuse sull'arma: si applica quella posa alla mesh e la si rende il riposo dello scheletro
for o in ms:
    bpy.context.view_layer.objects.active = o
    for m in [m.name for m in o.modifiers if m.type == 'ARMATURE']: bpy.ops.object.modifier_apply(modifier=m)
bpy.context.view_layer.objects.active = a; bpy.ops.object.mode_set(mode='POSE'); bpy.ops.pose.select_all(action='SELECT'); bpy.ops.pose.armature_apply(selected=False); bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.select_all(action='DESELECT')
for o in ms: o.select_set(True)
bpy.context.view_layer.objects.active = ms[0]; bpy.ops.object.join(); c = ms[0]; c.name = 'm_lite'; c.modifiers.clear()
hi = c.copy(); hi.data = c.data.copy(); bpy.context.scene.collection.objects.link(hi); tri = lambda: sum(len(p.vertices) - 2 for p in c.data.polygons)
def ap(kind, **k):
    m = c.modifiers.new('m', kind)
    for q, v in k.items(): setattr(m, q, v)
    bpy.ops.object.modifier_apply(modifier='m')
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.0003); bpy.ops.mesh.fill_holes(sides=0); bpy.ops.object.mode_set(mode='OBJECT')
if c.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
ap('REMESH', mode='VOXEL', voxel_size=.0065); print('rimodellato', tri())
# toglie i gusci interni: tiene le isole viste da fuori
ap('SMOOTH', factor=.4, iterations=2); ap('DECIMATE', ratio=min(1, T / tri())); print('ridotto', tri())
c.vertex_groups.clear(); [c.vertex_groups.new(name=g.name) for g in hi.vertex_groups]; ap('DATA_TRANSFER', object=hi, use_vert_data=True, data_types_verts={'VGROUP_WEIGHTS'}, vert_mapping='POLYINTERP_NEAREST', layers_vgroup_select_src='ALL', layers_vgroup_select_dst='NAME'); print('senza peso', sum(1 for v in c.data.vertices if not v.groups))
# luminosita' della texture nei colori dei vertici
im = bpy.data.images.load(os.path.join(G, 'assassin_col.png')); W, H = im.size; px = np.empty(W * H * 4, 'f4'); im.pixels.foreach_get(px); px = px.reshape(H, W, 4)[::8, ::8, :3]; Lm = (px @ np.array([.35, .45, .2], 'f4')) ** .5
hm = hi.data; hm.calc_loop_triangles(); bv = BVHTree.FromPolygons([v.co[:] for v in hm.vertices], [t.vertices[:] for t in hm.loop_triangles]); uv = hm.uv_layers[0].data; at = c.data.color_attributes.new('Col', 'BYTE_COLOR', 'POINT')
for v in c.data.vertices:
    co, _, k, _ = bv.find_nearest(v.co); t = hm.loop_triangles[k]; P = [hm.vertices[q].co for q in t.vertices]; U = [uv[q].uv for q in t.loops]; w = barycentric_transform(co, *P, *[Vector((q[0], q[1], 0)) for q in U]); l = float(Lm[int(w.y * Lm.shape[0]) % Lm.shape[0], int(w.x * Lm.shape[1]) % Lm.shape[1]]); at.data[v.index].color = (l, l, l, 1)
c.data.color_attributes.active_color = at
while c.data.uv_layers: c.data.uv_layers.remove(c.data.uv_layers[0])
for p in c.data.polygons: p.use_smooth = True
c.data.materials.clear(); c.modifiers.new('a', 'ARMATURE').object = a
bpy.ops.object.select_all(action='DESELECT'); c.select_set(True); a.select_set(True); f = os.path.join(G, 'assassin_lite.glb')
bpy.ops.export_scene.gltf(filepath=f, export_format='GLB', export_materials='NONE', export_vertex_color='ACTIVE', export_all_influences=False, export_animations=False, use_selection=True); print('## lite', tri())
