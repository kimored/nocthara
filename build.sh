#!/bin/bash
# build.sh [win] [apk] : esporta. L'APK nasce da una copia temporanea con texture dei personaggi dimezzate.
cd "/d/Gioco 3D"; G=../tools/godot/godot_console.exe
win() { (cd game && $G --headless --path . --export-release Windows ../build/windows/Nocthara.exe > ../shots/exp_w.log 2>&1); echo "win $?"; }
copia() { mkdir -p tmp_mobile && cp -ru game/. tmp_mobile/; }
apk() { python - <<'P'
import glob, re, os
for f in glob.glob('tmp_mobile/assets/**/*.png.import', recursive=True):
    s = open(f, encoding='utf8').read(); b = os.path.basename(f); d = f.replace('\\', '/')
    L = (2048 if b.startswith(('assassin_', 'boss_')) else 1024) if '/chars/' in d else 1024 if '/env/' in d or '/tex/' in d else 512 if '/weapons/' in d else 0
    if L: open(f, 'w', encoding='utf8').write(re.sub(r'process/size_limit=\d+', f'process/size_limit={L}', s))
P
  (cd tmp_mobile && $G --headless --path . --import > ../shots/imp_m.log 2>&1; $G --headless --path . --export-debug Android ../build/android/Nocthara-debug.apk > ../shots/exp_a.log 2>&1); echo "apk $?"; }
K="${*:-win apk}"; [[ $K = *apk* ]] && copia   # prima la copia, poi le due esportazioni insieme
for k in $K; do $k & done; wait; rm -rf tmp_mobile; ls -la build/windows build/android | awk '{print int($5/1048576)" MB",$9}'
