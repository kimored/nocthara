#!/bin/bash
# mostro.sh nome... : scultura -> UV e scheletro -> pittura di ogni mostro (J alla volta), poi un solo import e le animazioni. Mette da parte i segnaposto nrm/orm del vecchio stile.
cd "/d/Gioco 3D"
uno() { python art/mostri_geo.py $1 > shots/g_$1.log 2>&1 && tools/blender/blender.exe -b -P art/figura_bl.py -- $1 > shots/b_$1.log 2>&1 && python art/mostri_paint.py $1 > shots/p_$1.log 2>&1 && rm -f game/assets/{chars,weapons}/$1_{nrm,orm}.png game/assets/{chars,weapons}/$1_{nrm,orm}.png.import; grep -hE "^##|!!|\?\?|Error|error" shots/[gbp]_$1.log | grep -v "RID" | cut -c1-200; }
for n in "$@"; do uno $n & while [ $(jobs -rp | wc -l) -ge ${J:-4} ]; do sleep .3; done; done; wait
tools/godot/godot_console.exe --headless --path game --import 2>&1 | grep -E "ERROR|rror:" | grep -v WASAPI | head -5
tools/godot/godot_console.exe --headless --path game -s tools/build_anims.gd -- $(for n in "$@"; do [ -f game/assets/chars/$n.glb ] && echo $n; done) 2>&1 | grep -E "anim$|ERROR|rror:" | head -20
