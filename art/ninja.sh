#!/bin/bash
# art/ninja.sh [geo] [bl] [paint] [anim] [view] [--fast] [--bozza] : catena del ninja (scultura, uv+scheletro, pittura, animazioni, tavola di controllo)
# SOLO="sciarpa spalle" rifa' solo quei pezzi in geo; --bozza = pittura rapida a 2048
cd "$(dirname "$0")/.."; F=""; B=""; [[ " $* " == *" --fast"* ]] && F=--fast; [[ " $* " == *" --bozza"* ]] && B=--fast; GD=tools/godot/godot_console.exe
[[ " $* " == *" geo"* ]] && { python art/ninja_geo.py $SOLO $F | grep -E '!!|##|rror'; }
[[ " $* " == *" bl"* ]] && { tools/blender/blender.exe -b --factory-startup -P art/figura_bl.py -- assassin $F 2>&1 | grep -E '##|!!|rror|pack|^ao|^uv|line [0-9]'| grep -v Info; }
[[ " $* " == *" paint"* ]] && { python art/ninja_paint.py $F $B 2>&1 | tail -4; }
if [[ " $* " == *" anim"* || " $* " == *" view"* ]]; then $GD --headless --path game --import > art/out/imp.log 2>&1; grep -iE "error" art/out/imp.log | head -5; fi
[[ " $* " == *" anim"* ]] && { $GD --headless --path game -s tools/build_anims.gd -- assassin 2>&1 | grep -iE " anim|error" | head -5; }
[[ " $* " == *" view"* ]] && { $GD --path game res://tools/ninja_view.tscn -- --shot --nosave "$(pwd -W)/shots/nv.png" 2>&1 | grep -E "ERROR|error|at:" | head -8; }
true
