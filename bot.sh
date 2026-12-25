#!/bin/bash
# bot.sh nome secondi args: partita automatica senza video, più veloce del tempo reale
cd "/d/Gioco 3D/game"; N=$1; T=$2; shift 2
timeout 100 ../tools/godot/godot_console.exe --headless --fixed-fps 60 --path . -- --dev --nosave --bot --name $N --quit $T "$@" > ../shots/bot_$N.log 2>&1
echo "== $N"; grep -aE "^\[|FINE|danni da|USCITA|BLOCC|BOSS|FUORI|INCASTR|PASSAGGI|  seme " ../shots/bot_$N.log | tail -${TL:-4}; grep -aA2 -E "SCRIPT ERROR|^ERROR" ../shots/bot_$N.log | grep -av '^--' | sort | uniq -c | sort -rn | head -12
