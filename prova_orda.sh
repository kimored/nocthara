#!/bin/bash
# prova_orda.sh cartella_di_lavoro : APK di prova per contare i nemici che regge il telefono (app separata dal gioco).
# Serve "godot" 4.8 nel PATH (oppure G=percorso) con modelli Android, SDK e chiave già impostati nell'editor.
set -e; cd "$(dirname "$0")"; G=${G:-godot}; W=${1:-tmp_mobile}; mkdir -p "$W" build/android; cp -ru game/. "$W/"; O=$PWD/build/android/Nocthara-prova-orda.apk
python3 - "$W" <<'P'
import glob, re, os, sys
for f in glob.glob(sys.argv[1] + '/assets/**/*.png.import', recursive=True):   # stesse texture ridotte di build.sh
    s = open(f, encoding='utf8').read(); b = os.path.basename(f); d = f.replace('\\', '/')
    L = (2048 if b.startswith(('assassin_', 'boss_')) else 1024) if '/chars/' in d else 1024 if '/env/' in d or '/tex/' in d else 512 if '/weapons/' in d else 0
    if L: open(f, 'w', encoding='utf8').write(re.sub(r'process/size_limit=\d+', f'process/size_limit={L}', s))
P
$G --headless --path "$W" --import > "$W.import.log" 2>&1
$G --headless --path "$W" --export-debug "Android Orda" "$O" > "$W.export.log" 2>&1 || { tail -20 "$W.export.log"; exit 1; }
ls -la "$O"
