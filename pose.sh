#!/bin/bash
# pose.sh nome anim1,anim2,anim3 [fotogrammi] [modello] [scala] [alzo] [giro] : foglio di pose -> shots/nome.png
cd "/d/Gioco 3D"; tools/godot/godot_console.exe --path game -s tools/pose_sheet.gd -- --shot --nosave ${4:-assassin} "$(pwd -W)/shots/$1.png" $2 ${3:-6} ${5:-1} ${6:-38.5} ${7:-40} 2>&1 | grep -E "ERROR|rror" | grep -v "RID\|in use\|Unref\|PagedA\|WASAPI\|hr != " | head -4
