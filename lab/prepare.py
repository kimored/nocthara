"""Build isolata: game + Orda V14 + Lab. Non modifica gli originali."""
from pathlib import Path
import shutil,re,sys
root=Path(__file__).resolve().parent.parent
dst=Path(sys.argv[1]) if len(sys.argv)>1 else root/"lab-build"
if dst.exists() and not (dst/".lab").exists(): raise SystemExit("Cartella non creata dal Lab")
for src in ("game","orda/overlay","lab/overlay"):
    shutil.copytree(root/src,dst,dirs_exist_ok=True,ignore=shutil.ignore_patterns(".git",".godot"))
(dst/".lab").write_text("")
def patch(file,a,b):
    p=dst/file
    s=p.read_text(encoding="utf-8")
    if s.count(a)!=1: raise SystemExit(f"{file}: {s.count(a)} occorrenze: {a}")
    p.write_text(s.replace(a,b),encoding="utf-8")
patch("scripts/core/game.gd",'run = load("res://orda.gd").new()','run = load("res://lab.gd").new()')
patch("scripts/core/game.gd",'"NOCTHARA   /   ORDA"','"NOCTHARA   /   ARMERIA"')
patch("scripts/core/game.gd",'"Diagnosi V13   /   Preparazione effetti"','"Pugnali / Katana / Falce"')
patch("scripts/world/run.gd","player = Player.new()","player = load(\"res://scripts/lab/duellante.gd\").new()")
patch("scripts/gfx/rig.gd",'\ttree.advance(dt)\n','\ttree.advance(dt)\n\tif has_meta("lab_pose"):\n\t\tget_meta("lab_pose").aggiorna(dt)\n')
patch("scripts/gfx/rig.gd",'\tvar w: MeshInstance3D = weapons[side]\n\treturn sk.global_transform', '\tvar w: MeshInstance3D = weapons[side]\n\tif w.has_meta("lab_tip"):\n\t\treturn sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_" + side)) * w.transform * (w.get_meta("lab_base") as Vector3).lerp(w.get_meta("lab_tip"), u)\n\treturn sk.global_transform')
patch("scripts/ui/ui.gd",'var p := "res://assets/ui/%s.png" % n','var p := "res://assets/ui/%s.svg" % n if n.begins_with("skills/kat") or n.begins_with("skills/fal") else "res://assets/ui/%s.png" % n')
for file in ("project.godot","export_presets.cfg"):
    patch(file,"NOCTHARA V14","NOCTHARA Armeria")
    patch(file,"1.4.1-orda.14","1.4.1-lab.3")
patch("project.godot","NoctharaV014","NoctharaLab03")
patch("export_presets.cfg","com.nocthara.v014","com.nocthara.lab03")
patch("export_presets.cfg","Nocthara-Orda-v14.apk","Nocthara-Armeria-03.apk")
patch("export_presets.cfg","version/code=19","version/code=3")
# Il neon ha alone geometrico e nucleo ad alta luminosita': non richiede bloom.
# Le telegraph (shader tele) non vengono modificate.
for name in ("slash","trail"):
    shutil.copyfile(dst/"shaders"/("lab_"+name+".gdshader"),dst/"shaders"/(name+".gdshader"))
patch("shaders/glow.gdshader","ALBEDO = mix(col.rgb, vec3(1.0), clamp(a - 1.0, 0.0, .8)) * (mode < .5 ? 1.25 : 2.0) * fx_gain;","ALBEDO = (col.rgb * 2.6 + vec3(1.0,.72,1.0) * smoothstep(.70,1.35,a) * 2.4) * max(.42,fx_gain);")
patch("shaders/flare.gdshader","ALBEDO = mix(col.rgb, vec3(1.0), clamp(a - .75, 0.0, .6)) * 1.7 * fx_gain;","ALBEDO = (col.rgb * 2.7 + vec3(1.0,.75,1.0) * smoothstep(.35,1.05,a)*2.8) * max(.42,fx_gain);")
patch("scripts/gfx/vfx.gd","col.a = minf(col.a, 0.52 if pri == 2 else 0.35)","col.a = minf(col.a, 0.78 if pri == 2 else 0.42)")
patch("scripts/gfx/vfx.gd","t:= 0.22, pitch:= 0.0) -> void:","t:= 0.22, pitch:= 0.0, lab_kind:= 0) -> void:")
patch("scripts/gfx/vfx.gd",'m.set_instance_shader_parameter("col", col)\n\t_run(m, t)\n\nfunc _run','m.set_instance_shader_parameter("col", col)\n\tm.set_instance_shader_parameter("lab_kind", float(lab_kind))\n\t_run(m, t)\n\nfunc _run')
for p in dst.glob("assets/**/*.png.import"):
    d=p.as_posix()
    n=(2048 if p.name.startswith(("assassin_","boss_")) else 1024) if "/chars/" in d else 1024 if "/env/" in d or "/tex/" in d else 512 if "/weapons/" in d else 0
    if n: p.write_text(re.sub(r"process/size_limit=\d+",f"process/size_limit={n}",p.read_text(encoding="utf-8")),encoding="utf-8")
print(dst)
