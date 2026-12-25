#!/bin/bash
# mosse.sh nome "dodge,attack*4,skill1,skill2,skill3" abilita1,abilita2,abilita3 [ogni n] [altri argomenti] : mosse vere in partita, passo fisso (FPS=60) -> shots/mosse_<nome>.jpg, una riga per mossa
cd "/d/Gioco 3D"; rm -rf "shots/mosse_$1"; GOPT="--fixed-fps ${FPS:-60}" RES=${RES:-1600x900} bash go.sh "$1" 60 --map cata --seed 3 --lv 22 --god --nohud --zoom ${Z:-9} --mosse "$2" --load "$3" --ogni ${4:-3} "${@:5}" | grep -E "SCRIPT|Parse|Invalid" | head -5
python - "$1" <<'P'
import sys, glob, os; from PIL import Image, ImageDraw
n = sys.argv[1]; G = {}
for f in sorted(glob.glob(f'shots/mosse_{n}/*.jpg')): G.setdefault(os.path.basename(f).rsplit('_', 1)[0], []).append(f)
w = 260; c = max((len(v) for v in G.values()), default=0); c = min(c, 12); R = [(k, v[i:i + c]) for k, v in G.items() for i in range(0, len(v), c)]; print({k: len(v) for k, v in G.items()})
o = Image.new('RGB', (w * c, w * len(R)))
for j, (k, v) in enumerate(R):
    for i, f in enumerate(v): im = Image.open(f); o.paste(im.resize((w, int(w * im.height / im.width))), (i * w, j * w))
    ImageDraw.Draw(o).text((6, j * w + 5), k, fill='white')
o.save(f'shots/mosse_{n}.jpg', quality=88); print(o.size)
P
