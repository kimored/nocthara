#!/bin/bash
# colpi.sh nome "anim[:da:a],..." [fotogrammi] ["giro:alzo;..."] [distanza] : fendenti con la scia della lama -> shots/nome.png (viola destra, azzurro sinistra)
cd "/d/Gioco 3D"; tools/godot/godot_console.exe --path game res://tools/colpi.tscn -- --shot --nosave "$(pwd -W)/shots/$1.png" "$2" "$3" "$4" "$5" 2>&1 | grep -E "ERROR|rror" | grep -v "RID\|in use\|Unref\|PagedA\|WASAPI\|hr != \|HRESULT" | head -8
