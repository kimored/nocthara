"""Carattere originale 'Nocthara': capitali incise con aste svasate. Le minuscole sono maiuscoletto. python font.py"""
import numpy as np, os
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter
from skimage.measure import find_contours, approximate_polygon
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
H=700; S=2; K=92; T_=40
def ln(p,q,w=K,f=.55,e=(1,1)): # asta con estremità svasate
    p,q=np.array(p,float),np.array(q,float); L=np.hypot(*(q-p)); d=(q-p)/L; n=np.array([-d[1],d[0]]); t=np.linspace(0,1,26); fl=lambda u:np.exp(-u*L/34); W=w*(1+f*(92/max(w,40))**.6*(e[0]*fl(t)+e[1]*fl(1-t))); c=p+np.outer(t,q-p); return [np.concatenate([c+n*W[:,None]/2,(c-n*W[:,None]/2)[::-1]])]
def arc(cx,cy,rx,ry,a0,a1,wt=K,wn=T_,tap=(0,0),st=0): # spessore modulato: pieno ai lati, sottile sopra/sotto
    a=np.radians(np.linspace(a0,a1,60)); u=np.linspace(0,1,60); W=wn+(wt-wn)*np.abs(np.cos(a-np.radians(st)))**1.6; W=W*(1+tap[0]*np.exp(-u*14)+tap[1]*np.exp(-(1-u)*14)); c=np.stack([cx+rx*np.cos(a),cy+ry*np.sin(a)],1); n=np.stack([np.cos(a)/rx,np.sin(a)/ry],1); n/=np.linalg.norm(n,axis=1,keepdims=True); return [np.concatenate([c+n*W[:,None]/2,(c-n*W[:,None]/2)[::-1]])]
def dia(x,y,r=58): return [np.array([(x,y+r),(x+r*.8,y),(x,y-r),(x-r*.8,y)])]
O_=lambda x=360,r=300:arc(x,350,r,348,0,360,K+8,T_)
GL={'A':(690,ln((345,700),(110,0),T_,.9,(0,1))+ln((335,720),(590,0),K+4,.5,(0,1))+ln((190,235),(490,235),T_,.4)),
'B':(570,ln((120,0),(120,700))+arc(120,528,300,158,-90,90,K,T_)+arc(120,190,360,180,-90,90,K+6,T_)),
'C':(640,arc(370,350,300,348,48,312,K+8,T_,(.9,.9))),'D':(690,ln((120,0),(120,700))+arc(120,350,480,332,-90,90,K+8,T_)),
'E':(540,ln((120,0),(120,700))+ln((90,680),(480,680),T_,.9,(0,1))+ln((120,360),(400,360),T_,.9,(0,1))+ln((90,20),(505,20),T_,.9,(0,1))),'F':(510,ln((120,0),(120,700))+ln((90,680),(480,680),T_,.9,(0,1))+ln((120,350),(400,350),T_,.9,(0,1))),
'G':(700,arc(370,350,300,348,48,325,K+8,T_,(.9,0))+ln((600,20),(600,310),K,.5,(0,1))+ln((470,310),(640,310),T_,.4)),'H':(710,ln((120,0),(120,700))+ln((590,0),(590,700))+ln((120,360),(590,360),T_,0)),
'I':(250,ln((125,0),(125,700))),'J':(350,ln((220,700),(220,90),K,.55,(1,0))+arc(80,95,140,150,-100,0,K,T_,(.9,0))),'K':(640,ln((120,0),(120,700))+ln((130,310),(540,700),T_,.9,(0,1))+ln((260,430),(590,0),K+4,.5,(0,1))),
'L':(520,ln((120,0),(120,700))+ln((90,20),(490,20),T_,1,(0,1))),'M':(840,ln((130,0),(165,700),T_+6,.8)+ln((165,700),(420,60),K,.3,(1,0))+ln((420,60),(675,700),T_,.4,(0,1))+ln((710,0),(675,700),K,.5)),
'N':(740,ln((120,0),(120,700),T_+8,.9)+ln((110,710),(620,0),K+6,.2,(1,0))+ln((620,-10),(620,700),T_+8,.9,(0,1))),'O':(720,O_()),'P':(560,ln((120,0),(120,700))+arc(120,490,350,192,-90,90,K+4,T_)),
'Q':(720,O_()+ln((400,150),(660,-120),K*.8,.5,(0,1))),'R':(610,ln((120,0),(120,700))+arc(120,505,320,178,-90,90,K+2,T_)+ln((300,340),(570,0),K+4,.5,(0,1))),
'S':(500,arc(255,520,165,162,25,250,K-6,T_+6,(.9,0),40)+arc(250,185,185,168,-155,70,K-6,T_+6,(.9,0),40)+ln((135,455),(385,275),K+8,0)),'T':(600,ln((300,0),(300,690),K,.5,(1,0))+ln((40,680),(560,680),T_,1)),
'U':(690,ln((120,700),(120,250),K,.55,(1,0))+ln((575,700),(575,250),T_+8,.9,(1,0))+arc(347,255,228,240,180,360,K-10,T_)),'V':(670,ln((90,700),(345,-15),K+4,.5,(1,0))+ln((345,-10),(585,700),T_,.9,(0,1))),
'W':(960,ln((80,700),(290,-15),K,.5,(1,0))+ln((290,-10),(480,640),T_,.4)+ln((470,660),(690,-15),K,.3)+ln((690,-10),(890,700),T_,.9,(0,1))),'X':(640,ln((90,700),(560,0),K+4,.5)+ln((550,700),(80,0),T_,.9)),
'Y':(620,ln((75,700),(312,320),K,.5,(1,0))+ln((312,320),(550,700),T_,.9,(0,1))+ln((312,0),(312,340),K,.5,(1,0))),'Z':(600,ln((80,680),(530,680),T_,1,(1,0))+ln((520,680),(80,20),K+4,0)+ln((70,20),(545,20),T_,1,(0,1))),
'0':(560,arc(280,350,212,346,0,360,K,T_)),'1':(360,ln((205,0),(205,700),K,.5)+ln((80,560),(205,690),T_,.4)),'2':(520,arc(250,505,180,185,-35,165,K,T_,(0,.9))+ln((390,395),(80,30),T_+16,0)+ln((70,24),(465,24),T_+8,1,(0,1))),
'3':(510,arc(235,520,165,170,-80,150,K-6,T_,(0,.9))+arc(225,190,205,185,-150,85,K,T_,(.9,0))),'4':(560,ln((390,0),(390,700),K,.45,(1,0))+ln((390,690),(60,210),T_,0)+ln((50,205),(520,205),T_+4,.8,(0,1))),'5':(510,ln((130,680),(430,680),T_+6,1,(0,1))+ln((130,690),(110,380),T_+8,0)+arc(215,215,215,205,-150,118,K,T_,(.9,0))),
'6':(550,arc(275,205,195,200,0,360,K,T_)+arc(420,240,340,450,102,180,K,T_,(.9,0))),'7':(500,ln((60,680),(460,680),T_+8,1,(1,0))+ln((450,680),(190,0),K,.4,(0,1))),'8':(530,arc(265,528,155,165,0,360,K-10,T_)+arc(265,187,195,182,0,360,K,T_)),'9':(550,arc(275,495,195,200,0,360,K,T_)+arc(130,460,340,450,-78,0,K,T_,(.9,0))),
'.':(230,dia(115,52)),',':(230,dia(115,52)+ln((125,40),(75,-110),36,0)),':':(230,dia(115,52)+dia(115,400)),"'":(200,ln((105,720),(90,520),60,.2,(1,0))),'’':(200,ln((105,720),(80,520),60,.2,(1,0))),'-':(360,ln((60,290),(300,290),T_+10,.5)),'–':(520,ln((60,290),(460,290),T_,.5)),'!':(260,ln((130,700),(130,210),K,.4,(1,-.5))+dia(130,52)),'?':(460,arc(215,520,165,175,-60,165,K-6,T_,(0,.9))+ln((290,370),(215,210),T_+10,.0)+dia(215,52)),
'+':(520,ln((260,90),(260,500),T_+8,.4)+ln((55,295),(465,295),T_+8,.4)),'/':(420,ln((60,-60),(360,740),T_+6,.3)),'×':(480,ln((90,120),(390,430),T_+10,.4)+ln((390,120),(90,430),T_+10,.4)),'%':(760,arc(190,520,120,160,0,360,60,34)+arc(570,170,120,160,0,360,60,34)+ln((600,700),(160,0),T_,.3)),'(':(330,arc(420,320,300,470,118,242,K-10,T_)),')':(330,arc(-90,320,300,470,-62,62,K-10,T_)),'&':(720,arc(300,540,130,155,0,360,K-16,T_)+arc(280,190,210,190,60,330,K,T_)+ln((190,470),(620,0),K,.4,(0,1))+ln((450,90),(600,360),T_,.8,(0,1))),'·':(230,dia(115,320)),'•':(300,dia(150,320,80))}
AC={'`':lambda x:ln((x-80,880),(x+40,770),58,.5,(1,-.4)),'´':lambda x:ln((x+80,880),(x-40,770),58,.5,(1,-.4))}
for c,b,a in (('À','A','`'),('È','E','`'),('É','E','´'),('Ì','I','`'),('Ò','O','`'),('Ù','U','`')): w,p=GL[b]; GL[c]=(w,p+AC[a](w/2))
def outline(ps,w,sc=1.0,fat=1.0):
    P=70; W=int((w+2*P)*S); Hh=int((1150+2*P)*S); im=Image.new('L',(W,Hh),0); d=ImageDraw.Draw(im)
    for q in ps: d.polygon([((x+P)*S,(900+P-y)*S) for x,y in q],fill=255)
    a=gaussian_filter(np.asarray(im,float)/255,2.6*S/2+(.0 if fat==1 else 0)); lv=.5 if fat==1 else .30; pen=TTGlyphPen(None)
    for c in find_contours(a,lv):
        c=approximate_polygon(c,.55*S/2)
        if len(c)<4: continue
        pts=[(round((x/S-P)*sc),round((900+P-y/S)*sc)) for y,x in c[:-1]]; pen.moveTo(pts[0]); [pen.lineTo(p) for p in pts[1:]]; pen.closePath()
    return pen.glyph()
g={'.notdef':TTGlyphPen(None).glyph(),'space':TTGlyphPen(None).glyph()}; m={'.notdef':(400,0),'space':(250,0)}; cm={32:'space',160:'space'}
for c,(w,p) in GL.items():
    n='u%04X'%ord(c); g[n]=outline(p,w); m[n]=(w,0); cm[ord(c)]=n; lo=c.lower()
    if lo!=c and len(lo)==1: k='s%04X'%ord(c); g[k]=outline(p,w,.80,2); m[k]=(int(w*.80)+14,0); cm[ord(lo)]=k
fb=FontBuilder(1000,isTTF=True); fb.setupGlyphOrder(list(g)); fb.setupCharacterMap(cm); fb.setupGlyf(g); gl=fb.font['glyf']; fb.setupHorizontalMetrics({k:(m[k][0],getattr(gl[k],'xMin',0) or 0) for k in g}); fb.setupHorizontalHeader(ascent=930,descent=-220); fb.setupNameTable({'familyName':'Nocthara','styleName':'Regular','copyright':'Disegno originale del progetto NOCTHARA'}); fb.setupOS2(sTypoAscender=930,sTypoDescender=-220,usWinAscent=930,usWinDescent=220,sCapHeight=700); fb.setupPost()
o=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game','assets','fonts','nocthara.ttf'); os.makedirs(os.path.dirname(o),exist_ok=True); fb.save(o)
from PIL import ImageFont
im=Image.new('RGB',(1500,620),(20,16,26)); d=ImageDraw.Draw(im); y=10
for t,z in (('NOCTHARA',190),('Catacombe Dimenticate · Livello 12',68),('ABCDEFGHIJKLMNOPQRSTUVWXYZ',62),('ÀÈÉÌÒÙ 0123456789 +25% (3/10) L’Eclissi!?&',62),('Vhorgast, il Re Ossario',90)): d.text((20,y),t,font=ImageFont.truetype(o,z),fill=(214,190,150)); y+=int(z*1.12)
im.save('../shots/font.png'); print('font ok',len(g))
