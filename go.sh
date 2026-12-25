#!/bin/bash
# go.sh nome secondi argomenti... : avvia il banco prova e riassume gli errori
cd "/d/Gioco 3D/game"; N=$1; T=$2; shift 2; timeout $((T+45)) ../tools/godot/godot_console.exe --path . --resolution ${RES:-1600x900} ${GOPT} -- --dev --shot --nosave --name $N --quit $T "$@" > ../shots/$N.log 2>&1
grep -avE "^(Godot|Vulkan|OpenGL|D3D|$)|backtrace|^ +\[" ../shots/$N.log | sort | uniq -c | sort -rn | head -${H:-25}
