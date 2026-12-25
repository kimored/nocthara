#!/bin/bash
# Controllo di tutti gli script: elenca solo gli errori radice, con posizione
cd "/d/Gioco 3D/game"; G=../tools/godot/godot_console.exe
[ "$1" = i ] && $G --headless --path . --import >/dev/null 2>&1
$G --headless --path . -s tools/chk.gd 2>&1 | grep -aA1 -E "SCRIPT ERROR|SHADER ERROR|^ERROR" | grep -av '^--' | paste - - | sed 's/SCRIPT ERROR: //; s/GDScript::reload //' | grep -vE "Could not (resolve|parse|find)|Failed to|depended|Cannot find member" | sort -u | head -40
