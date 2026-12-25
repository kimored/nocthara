#!/bin/bash
# lay.sh prefisso colonne file... : foglio di anteprime
cd "/d/Gioco 3D/shots"; python -c "
from PIL import Image,sys
" 2>/dev/null; python - "$@" <<'P'
import sys
from PIL import Image
c=int(sys.argv[2]); n=sys.argv[3:]; w=2000//c
ims=[Image.open(x+'.jpg') for x in n]; ims=[i.resize((w,int(i.height*w/i.width))) for i in ims]; h=max(i.height for i in ims)
o=Image.new('RGB',(w*c,h*-(-len(n)//c)))
for i,x in enumerate(ims): o.paste(x,(i%c*w,i//c*h))
o.save(sys.argv[1]+'.jpg')
P
