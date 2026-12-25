#!/bin/bash
# tri.sh secondi istante [args]: i tre ambienti in parallelo e un foglio unico
T=$1; S=$2; shift 2
for k in "cata 7 3" "pris 3 8" "sanc 5 14"; do set -- $k "${@:1}"; m=$1; sd=$2; lv=$3; shift 3; bash "/d/Gioco 3D/go.sh" $m $T --map $m --seed $sd --lv $lv --snap $S "$@" & done; wait
cd "/d/Gioco 3D/shots"; python -c "
from PIL import Image
im=[Image.open(f'{n}_$S.jpg').resize((1100,619)) for n in ('cata','pris','sanc')]; o=Image.new('RGB',(1100,1857))
for i,x in enumerate(im): o.paste(x,(0,619*i))
o.save('sheet.jpg')"
