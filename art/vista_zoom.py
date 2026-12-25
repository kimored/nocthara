"""Ingrandimenti della tavola dei volti: python art/vista_zoom.py out.png  i,x,y,w  i,x,y,w ... (i = tessera 0-5, riquadro 5:3)"""
import sys, os; from PIL import Image
S = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'shots'); a = Image.open(S + '/nv_volti.png'); R = sys.argv[2:]; o = Image.new('RGB', (2000, 600 * ((len(R) + 1) // 2)))
for k, r in enumerate(R): i, x, y, w = map(int, r.split(',')); x += i % 3 * 800; y += i // 3 * 800; o.paste(a.crop((x, y, x + w, y + w * 3 // 5)).resize((1000, 600), Image.LANCZOS), (k % 2 * 1000, k // 2 * 600))
o.save(os.path.join(S, sys.argv[1]))
