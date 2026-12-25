#!/bin/bash
# film.sh nome "vivo|anim,anim" secondi [ogni n fotogrammi] [ritaglio x,y,l,a] [altri argomenti] : sequenza del ninja nel menu -> shots/film_<nome>/*.jpg e tavola shots/film_<nome>.jpg
cd "/d/Gioco 3D"; rm -rf "shots/film_$1"; GOPT="--fixed-fps ${FPS:-30}" bash go.sh "$1" $((${3%.*} + 26)) --film "$2" --sec $3 --fps ${FPS:-30} --ogni ${4:-15} ${5:+--ritaglia $5} ${@:6} | grep -avE "WASAPI|HRESULT|audio driver|still in use|leaked"
python - "$1" "${4:-15}" <<'P'
import sys, glob; from PIL import Image, ImageDraw
n, og = sys.argv[1], int(sys.argv[2]); L = sorted(glob.glob(f'shots/film_{n}/*.jpg')); print(len(L), 'fotogrammi')
if L and len(L) <= 80:
    I = [Image.open(f) for f in L]; w, h = I[0].size; c = max(1, round((len(I) * h / w * 1.6) ** .5)); s = min(1, 2400 / (c * w)); tw, th = int(w * s), int(h * s); r = -(-len(I) // c); o = Image.new('RGB', (c * tw, r * th))
    for i, im in enumerate(I): o.paste(im.resize((tw, th), Image.LANCZOS), (i % c * tw, i // c * th)); ImageDraw.Draw(o).text((i % c * tw + 6, i // c * th + 4), f'{i * og / 30:.1f}s', fill='white')
    o.save(f'shots/film_{n}.jpg', quality=90); print(o.size)
P
