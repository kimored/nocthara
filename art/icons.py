"""Icone 3D degli oggetti, renderizzate dai modelli del gioco o da piccole sculture SDF. blender -b -P icons.py -- misc (amuleto, anello, pozioni)"""
import bpy,sys,os,math; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'lib'))
import numpy as np; from sdf import *; from bk import *; from mathutils import Vector
A=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game','assets'); OUT=os.path.join(A,'ui','items'); os.makedirs(OUT,exist_ok=True)
def scene(res=192):
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=48; s.cycles.use_denoising=True; s.render.film_transparent=True; s.render.resolution_x=s.render.resolution_y=res; s.view_settings.view_transform='AgX'; s.view_settings.look='AgX - Medium High Contrast'; s.view_settings.exposure=.5
    p=bpy.context.preferences.addons['cycles'].preferences
    try: p.compute_device_type='OPTIX'; p.get_devices(); [setattr(d,'use',True) for d in p.devices]; s.cycles.device='GPU'
    except Exception: pass
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.16,.15,.22,1); w.node_tree.nodes['Background'].inputs[1].default_value=1.0
    for d,c,e in (((-2,-3,4),(1,.86,.7),650),((3,-1,1.5),(.55,.4,1),520),((.5,3,3),(.7,.8,1),600)):
        l=bpy.data.lights.new('l','AREA'); l.energy=e; l.color=c; l.size=2.5; o=bpy.data.objects.new('l',l); s.collection.objects.link(o); o.location=Vector(d)*1.6; o.rotation_euler=(-Vector(d)).to_track_quat('-Z','Y').to_euler()
def shot(obs,name,dirv,pad=1.12,roll=0):
    s=bpy.context.scene
    for o in s.objects:
        if o.type=='MESH': o.hide_render=o not in obs
    P=np.array([o.matrix_world@v.co for o in obs for v in o.data.vertices]); c=(P.max(0)+P.min(0))/2; r=np.abs(P-c).max()
    for o in s.objects:   # luci proporzionate all'oggetto
        if o.type=='LIGHT': o.data.energy=o.get('e0',o.data.energy) if False else o.data.energy
    k=1/r; 
    root=[o for o in obs if o.parent is None or o.parent not in obs]
    cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; co=bpy.data.objects.new('c',cam); s.collection.objects.link(co); d=Vector(dirv).normalized(); q=(-d).to_track_quat('-Z','Y'); q=q@__import__('mathutils').Quaternion((0,0,1),math.radians(roll)); co.rotation_euler=q.to_euler(); R=np.array(q.to_matrix())
    V=(P-c)@R; mn,mx=V.min(0),V.max(0); off=R@np.array([(mn[0]+mx[0])/2,(mn[1]+mx[1])/2,0]); co.location=Vector(c+off)+d*20*r; cam.ortho_scale=max(mx[0]-mn[0],mx[1]-mn[1])*pad; cam.clip_end=100
    for l in s.objects:
        if l.type=='LIGHT':
            if 'p0' not in l: l['p0']=list(l.location); l['e0']=l.data.energy; l['s0']=l.data.size
            l.location=Vector(c)+Vector(l['p0'])*r; l.data.energy=l['e0']*r*r; l.data.size=l['s0']*r
    s.camera=co; s.render.filepath=os.path.join(OUT,name+'.png'); bpy.ops.render.render(write_still=True); print('##',name)
def tex(d,n,mul=1.5):
    m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; 
    def I(k,cs):
        f=os.path.join(A,d,f'{n}_{k}.png')
        if not os.path.exists(f): return None
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f); t.image.colorspace_settings.name=cs; return t
    c=I('col','sRGB'); g=nt.nodes.new('ShaderNodeMix'); g.data_type='RGBA'; g.blend_type='MULTIPLY'; g.inputs[0].default_value=1; g.inputs[7].default_value=(mul,mul,mul,1); nt.links.new(c.outputs[0],g.inputs[6]); nt.links.new(g.outputs[2],b.inputs['Base Color'])
    o=I('orm','Non-Color'); s=nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(o.outputs[0],s.inputs[0]); nt.links.new(s.outputs[1],b.inputs['Roughness']); nt.links.new(s.outputs[2],b.inputs['Metallic'])
    nn=I('nrm','Non-Color'); nm=nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(nn.outputs[0],nm.inputs[1]); nt.links.new(nm.outputs[0],b.inputs['Normal'])
    e=I('emi','sRGB')
    if e: nt.links.new(e.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=5
    return m
def load(d,n,mul=1.5):
    old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(A,d,n+'.glb')); o=[x for x in set(bpy.data.objects)-old if x.type=='MESH']; m=tex(d,n,mul)
    for x in o: x.data.materials.clear(); x.data.materials.append(m)
    return o
def sc(name,parts,dirv=(-.5,-1,.55),pad=1.12):
    obs=[]
    for d,g,m in parts: v,q=surface_nets(d,g); v=smooth_mesh(v,q,1); obs.append(mesh_obj(name,v,q,m))
    shot(obs,name,dirv,pad)
def glass(c,e):
    m=bpy.data.materials.new('g'); m.use_nodes=True; c=tuple(x*x*.6 for x in c); e*=.35; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*c,1); b.inputs['Roughness'].default_value=.05; b.inputs['Emission Color'].default_value=(*c,1); b.inputs['Emission Strength'].default_value=e; b.inputs['Coat Weight'].default_value=1; return m
def mat(kind,c1=None,c2='8a7a58',m=None,**k): # materiale semplice con variazione procedurale
    P={'gold':('5a3c14','d8a850',1,.28),'rust':('3a3c44','7a7e8a',1,.4),'cloth':('241a3a','5a4690',0,.8),'wood':('2a180e','5a3820',0,.6),'demon':('1a0608','3a0c10',0,.45)}[kind]; a,b=c1 or P[0],c2 if c1 else P[1]; h=lambda x:tuple((int(x[i:i+2],16)/255)**2.2 for i in(0,2,4))+(1,)
    q=bpy.data.materials.new(kind); q.use_nodes=True; nt=q.node_tree; B=nt.nodes['Principled BSDF']; n=nt.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=7; n.inputs['Detail'].default_value=8; r=nt.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.3; r.color_ramp.elements[1].position=.65; r.color_ramp.elements[0].color=h(a); r.color_ramp.elements[1].color=h(b); nt.links.new(n.outputs[0],r.inputs[0]); nt.links.new(r.outputs[0],B.inputs['Base Color']); B.inputs['Metallic'].default_value=P[2] if m is None else m; B.inputs['Roughness'].default_value=P[3]; u=nt.nodes.new('ShaderNodeBump'); u.inputs['Strength'].default_value=.35; u.inputs['Distance'].default_value=.02; nt.links.new(n.outputs[0],u.inputs['Height']); nt.links.new(u.outputs[0],B.inputs['Normal']); return q
k=sys.argv[sys.argv.index('--')+1]; reset(); scene()
if k=='misc':
    go=lambda:mat('gold'); g=Grid((-1,-.4,-1.15),(1,.4,1.05),.016)
    ch=np.abs(np.sqrt((g.x/.72)**2+((g.z-.25)/.72)**2)-1)*.72; chain=np.maximum(np.sqrt(ch**2+g.y**2)-.035-.018*np.sin(np.arctan2(g.x,g.z-.25)*40),-g.z-.35)
    med=smax(cyl(g,(0,0,-.55),.36,.07,.03,rot(90)),-(np.sqrt((g.x-.13)**2+(g.z+.55)**2)-.24),.02); sc('amulet',[(U(chain,med),g,go()),(np.sqrt((g.x-.12)**2+(g.y*1.4)**2+(g.z+.55)**2)-.17,g,glass((.3,.08,.9),0.24))],(-.25,-1,.2))
    g=Grid((-.75,-.75,-.4),(.75,.75,.95),.012); sc('ring1',[(U(np.sqrt((np.sqrt(g.x**2+g.z**2)-.5)**2+(g.y*.8)**2)-.085,*[path(g,[(s*.12,q*.1,.48),(s*.2,q*.17,.66),(s*.12,q*.13,.8)],[.05,.035,.015],.02) for s in(-1,1) for q in(-1,1)],k=.03),g,mat('gold',c1='6a6470',c2='b8b0c0')),((np.abs(g.x)+np.abs(g.y)+np.abs(g.z-.70)*.8-.24)*.55,g,glass((.45,.1,1),0.32))],(-.55,-1,.5))
    for n,c in(('pot_hp',(.75,.02,.04)),('pot_en',(.30,.06,.85))):
        g=Grid((-.6,-.6,-.65),(.6,.6,1.0),.012); body=smin(sphere(g,(0,0,-.1),.46),cyl(g,(0,0,.42),.13,.25,.02),.12); sc(n,[(body,g,glass(c,1.2)),(U(cyl(g,(0,0,.60),.17,.04,.02),torus(g,(0,0,-.1),.468,.028),torus(g,(0,0,-.1),.468,.028,rot(90)),torus(g,(0,0,-.1),.468,.028,rot(0,90)),k=.02),g,mat('gold',c1='4a4238',c2='8a7a58')),(cyl(g,(0,0,.75),.12,.13,.03),g,mat('wood'))],(-.4,-1,.35))
    g=Grid((-.9,-.6,-.35),(.9,.6,.75),.013); ig=lambda c,ry:smax(box(g,c,(.55,.24,.15),.03,rot(0,0,ry)),-9,.01)+.012*fbm(g,6,3); sc('mat_iron',[(U(ig((-.12,0,-.15),12),ig((.15,.05,.16),-20)),g,mat('rust',c1='3a3c44',c2='7a7e8a',m=1))],(-.5,-1,.7))
    g=Grid((-.7,-.7,-.75),(.7,.7,.75),.012); r=np.sqrt(g.x**2+g.y**2); sc('mat_silk',[(np.maximum(r-.34-.02*np.sin(g.z*60+np.arctan2(g.x,g.y)),np.abs(g.z)-.48)*.8,g,mat('cloth',c1='241a3a',c2='5a4690')),(U(cyl(g,(0,0,.54),.46,.07,.03),cyl(g,(0,0,-.54),.46,.07,.03)),g,mat('wood'))],(-.6,-1,.45))
    g=Grid((-.8,-.8,-.9),(.8,.8,.95),.013); oc=lambda c,s,R:(lambda p:(np.abs(p.x)+np.abs(p.y)+np.abs(p.z)*.45-s)*.6)(g.xf(c,R)); sc('mat_essence',[(U(oc((0,0,.05),.36,rot(8,4,20)),oc((.34,.05,-.35),.2,rot(-20,25,0)),oc((-.34,-.05,-.3),.22,rot(15,-28,10))),g,glass((.42,.12,1),0.35))],(-.4,-1,.35))
    g=Grid((-.85,-.7,-.95),(.85,.7,.95),.013); h=smin(smin(ell(g,(-.24,0,.2),(.4,.34,.42)),ell(g,(.26,0,.24),(.36,.32,.38)),.12),cone(g,(0,0,.05),(.06,0,-.75),.4,.03),.15); ve=U(*[path(g,p,[.07,.05,.03],.03) for p in ([(.05,0,.45),(.1,.02,.75),(-.12,.05,.88)],[(-.2,0,.45),(-.35,0,.7),(-.5,.05,.72)],[(.3,-.1,.45),(.45,-.05,.65),(.62,0,.6)])]); sc('mat_heart',[(smin(h,ve,.06)+.03*fbm(g,3,3),g,mat('demon',c1='1a0608',c2='3a0c10',w='602018')),(np.abs(h+.01+.05*fbm(g,3.5,3,5))-.018,g,glass((1,.22,.04),0.64))],(-.3,-1,.25))
    c=load('env','coin',1.6)[0]; O=[c]; R=np.random.default_rng(3)
    for i in range(11): o=c.copy(); bpy.context.scene.collection.objects.link(o); o.location=(R.normal()*.045,R.normal()*.035,.012*i); o.rotation_mode='XYZ'; o.rotation_euler=(R.normal()*.35,R.normal()*.35,R.random()*6); O.append(o)
    bpy.context.view_layer.update(); shot(O,'gold',(-.4,-1,.9))
