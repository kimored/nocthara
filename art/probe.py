import bpy,sys,numpy
print(sys.version, numpy.__version__)
p=bpy.context.preferences.addons['cycles'].preferences
for t in ('OPTIX','CUDA'):
    try:
        p.compute_device_type=t; p.get_devices(); print(t,[(d.name,d.type) for d in p.devices])
    except Exception as e: print(t,e)
print([n for n in dir(bpy.types) if n.startswith('ShaderNodeTex')])
