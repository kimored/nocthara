#!/bin/bash
# mani.sh nome "anim:tempo:lato(l|r):giro:alzo:distanza;..." [arma|-] : primi piani delle mani -> shots/nome.png (4 per riga)
cd "/d/Gioco 3D"; tools/godot/godot_console.exe --path game res://tools/mani.tscn -- --shot --nosave "$(pwd -W)/shots/$1.png" "$2" "$3" 2>&1 | grep -E "ERROR|error|at:" | grep -v "RID\|in use\|Unref\|PagedA\|WASAPI\|hr != " | head -8
