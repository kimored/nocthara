"""Imposta i parametri di import delle texture (normal map RGTC, UI senza compressione). Rieseguire dopo nuovi asset."""
import glob, re, os
G = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'assets'); n = 0
for f in glob.glob(G + '/**/*.png.import', recursive=True):
    s = o = open(f, encoding='utf8').read(); ui = os.sep + 'ui' + os.sep in f or '/ui/' in f.replace('\\', '/')
    if '_nrm.' in f: s = re.sub(r'compress/normal_map=\d', 'compress/normal_map=1', s)
    if ui: s = re.sub(r'compress/mode=\d', 'compress/mode=0', s)
    s = re.sub(r'detect_3d/compress_to=\d', 'detect_3d/compress_to=0', s)
    if s != o: open(f, 'w', encoding='utf8').write(s); n += 1
for f in glob.glob(G + '/audio/*.wav.import'):
    s = o = open(f, encoding='utf8').read()
    s = re.sub(r'compress/mode=\d', 'compress/mode=2', s)
    if 'mus_' in f: s = re.sub(r'edit/loop_mode=\d', 'edit/loop_mode=2', s)
    if s != o: open(f, 'w', encoding='utf8').write(s); n += 1
print('import modificati:', n)
