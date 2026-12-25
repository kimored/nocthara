#!/bin/bash
# zoom.sh nome "giro:x:y:z:distanza:alzo;..." [contorni 0-2] [gruppi visibili] [animazione:frazione] : primi piani scelti del ninja -> shots/nome.png
cd "/d/Gioco 3D"; tools/godot/godot_console.exe --path game res://tools/ninja_view.tscn -- --shot --nosave "$(pwd -W)/shots/$1.png" assassin "$2" ${3:-1} "${4:-m_}" $5 2>&1 | grep -E "ERROR|error|at:" | head -8
