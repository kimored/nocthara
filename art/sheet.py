import sys; from PIL import Image
ims=[Image.open(f'art/out/{n}.png').convert('RGB') for n in sys.argv[2:]]
c=2; w,h=ims[0].size; s=.62; w2,h2=int(w*s),int(h*s); r=(len(ims)+1)//2
o=Image.new('RGB',(w2*c,h2*r))
for i,m in enumerate(ims): o.paste(m.resize((w2,h2)),((i%c)*w2,(i//c)*h2))
o.save(f'art/out/{sys.argv[1]}.jpg',quality=88)
