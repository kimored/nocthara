#!/bin/bash
# gioco3.sh nome [argomenti] : il ninja alla distanza di gioco nei tre dungeon, insieme -> shots/nome.png (ritagli 2x)
cd "/d/Gioco 3D"; n=$1; shift
for m in cata pris sanc; do bash go.sh ${n}_$m 5 --map $m --god --nohud --snap 4 "$@" > shots/${n}_$m.txt & done; wait
grep -hE "ERROR" shots/${n}_*.txt | grep -v "PagedAlloc\|Unreferenced\|RID" | head -5
python - $n <<'P'
import sys, glob; from PIL import Image
n = sys.argv[1]; o = Image.new('RGB', (2100, 840))
for k, m in enumerate(('cata', 'pris', 'sanc')):
    i = Image.open(glob.glob(f'shots/{n}_{m}_4*.jpg')[0]); o.paste(i.crop((625, 215, 975, 635)).resize((700, 840), Image.LANCZOS), (k * 700, 0))
o.save(f'shots/{n}.png')
P
