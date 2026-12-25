import sys
"""Icone abilità/talenti, cornici e logo in 2D procedurale (numpy). python ui.py"""
import numpy as np, os; from PIL import Image, ImageFilter
from scipy.ndimage import gaussian_filter as G, zoom
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game','assets','ui'); os.makedirs(OUT+'/skills',exist_ok=True); rg=np.random.default_rng(5)
def fbm(n,o=5,s=4,sd=1):
    r=np.random.default_rng(sd); a=np.zeros((n,n))
    for i in range(o): k=s*2**i; z=r.random((k+3,k+3)); a+=zoom(z,(n+8)/(k+1),order=3)[4:n+4,4:n+4]*.5**i
    a-=a.min(); return a/a.max()
N=384; Y,X=np.mgrid[1:-1:N*1j,-1:1:N*1j]; Y=Y; AA=2.4/N
def rot(a,x=X,y=Y,cx=0,cy=0): a=np.radians(a); x=x-cx; y=y-cy; return x*np.cos(a)+y*np.sin(a),-x*np.sin(a)+y*np.cos(a)
def poly(P,x=X,y=Y):
    P=np.array(P,float); d=np.full(x.shape,1e9); s=np.ones(x.shape)
    for i in range(len(P)):
        a,b=P[i],P[i-1]; e=b-a; w0,w1=x-a[0],y-a[1]; t=np.clip((w0*e[0]+w1*e[1])/(e@e+1e-12),0,1); d=np.minimum(d,(w0-e[0]*t)**2+(w1-e[1]*t)**2); c1=y>=a[1]; c2=y<b[1]; c3=e[0]*w1>e[1]*w0; s=np.where((c1&c2&c3)|(~c1&~c2&~c3),-s,s)
    return s*np.sqrt(d)
def seg(p,q,w0,w1=None,x=X,y=Y): p,q=np.array(p,float),np.array(q,float); e=q-p; t=np.clip(((x-p[0])*e[0]+(y-p[1])*e[1])/(e@e),0,1); return np.hypot(x-p[0]-e[0]*t,y-p[1]-e[1]*t)-(w0+(( w0 if w1 is None else w1)-w0)*t)
def circ(c,r): return np.hypot(X-c[0],Y-c[1])-r
def moon(c,r,o,r2): return np.maximum(circ(c,r),-circ((c[0]+o[0],c[1]+o[1]),r2))
def arcb(c,r,w,a0,a1,x=X,y=Y): # fendente: spessore a mezzaluna
    an=np.degrees(np.arctan2(y-c[1],x-c[0])); u=((an-a0)%360)/(a1-a0); rr=np.hypot(x-c[0],y-c[1]); th=w*np.sin(np.pi*np.clip(u,0,1))**.8; return np.where(u<=1,np.abs(rr-r)-th,.2)
def dagger(a,s=1,cx=0,cy=0):
    x,y=rot(a,X,Y,cx,cy); x,y=x/s,y/s; return np.minimum.reduce([poly([(0,.95),(.10,.55),(.085,.0),(-.085,.0),(-.10,.55)],x,y),poly([(-.26,.06),(-.20,-.03),(0,-.06),(.20,-.03),(.26,.06),(0,.02)],x,y),seg((0,-.05),(0,-.42),.042,.05,x,y),np.hypot(x,y+.49)-.07])*s
def drop(cx,cy,r): return np.minimum(circ((cx,cy),r),poly([(cx-r*.86,cy+r*.5),(cx,cy+r*2.3),(cx+r*.86,cy+r*.5)]))
def tail(P,r,x,y,n=26): # ciocca lungo una curva di Bezier cubica, spessore r(t)
    P=np.array(P,float); d=np.full(x.shape,9.); q=[(1-t)**3*P[0]+3*(1-t)**2*t*P[1]+3*(1-t)*t*t*P[2]+t**3*P[3] for t in np.linspace(0,1,n)]
    for i in range(n-1): d=np.minimum(d,seg(q[i],q[i+1],r(i/(n-1)),r((i+1)/(n-1)),x,y))
    return d
def hood(cx=0,cy=0,s=1): # testa del ninja: chioma raccolta con coda alta, luna in fronte, maschera, sciarpa in due giri -> (sagoma, occhi e luna)
    x,y=(X-cx)/s,(Y-cy)/s; P=lambda *p:poly(list(p),x,y); T=lambda p,r:tail(p,r,x,y); pt=lambda w:lambda t:w*np.sin(np.pi*min(1,.22+t*.78))**.8*(1-t*.15)
    capo=np.minimum(np.hypot(x*1.06,(y-.14)*.98)-.41,P((-.37,.12),(.37,.12),(.28,-.30),(0,-.45),(-.28,-.30)))
    coda=np.minimum.reduce([T([(.06,.48),(.22,1.10),(.98,1.02),(.86,-.62)],pt(.150)),T([(.10,.50),(.30,.98),(.80,.80),(.60,-.40)],pt(.085)),T([(.12,.56),(.40,1.10),(1.12,.86),(1.02,-.22)],pt(.07))])
    lati=np.minimum(T([(-.20,.50),(-.52,.46),(-.40,-.10),(-.56,-.56)],pt(.095)),T([(.20,.50),(.50,.44),(.38,-.08),(.50,-.48)],pt(.085)))
    tagli=np.minimum.reduce([T([(-.02,.54),(-.24,.50),(-.34,.32),(-.32,.02)],lambda t:.018),T([(.04,.54),(.24,.50),(.33,.32),(.31,.04)],lambda t:.018),np.maximum(np.abs(np.hypot(x-.07,y-.56)-.12)-.016,y-.66)])
    lu=np.maximum(np.hypot(x,y-.335)-.175,-(np.hypot(x,y-.475)-.200)); f=np.minimum(P((-.30,.12),(-.11,.165),(0,.12),(.11,.165),(.30,.12),(.29,-.035),(.10,-.08),(0,-.035),(-.10,-.08),(-.29,-.035)),lu-.030)
    o=np.maximum(np.minimum.reduce([np.maximum(capo,-tagli),coda,lati])-.006,-f)
    k=np.minimum(P((-.34,-.38),(.34,-.38),(.44,-.55),(0,-.69),(-.44,-.55)),P((-.50,-.53),(-.44,-.60),(0,-.75),(.44,-.60),(.50,-.53),(.68,-.74),(0,-.98),(-.68,-.74)))-.012
    e=np.minimum(P((.055,.005),(.13,.085),(.255,.105),(.20,.01)),P((-.055,.005),(-.13,.085),(-.255,.105),(-.20,.01)))-.006; return np.minimum(np.maximum(o,-(P((-.40,-.345),(0,-.505),(.40,-.345),(.40,-.375),(0,-.535),(-.40,-.375))-.004)),k)*s,np.minimum(e,lu)*s
def bolt(p,w):
    d=np.full(X.shape,9.)
    for i in range(len(p)-1): d=np.minimum(d,seg(p[i],p[i+1],w*(1-i/len(p)),w*(1-(i+1)/len(p))))
    return d
def skull(cx=0,cy=0,s=1):
    x,y=(X-cx)/s,(Y-cy)/s; c=np.minimum(np.hypot(x,(y-.15)*1.05)-.48,poly([(-.27,-.1),(.27,-.1),(.22,-.55),(-.22,-.55)],x,y)-.03); h=np.minimum.reduce([np.hypot(x-.19,y-.08)-.13,np.hypot(x+.19,y-.08)-.13,poly([(0,-.05),(.06,-.2),(-.06,-.2)],x,y)]+[seg((q,-.40),(q,-.6),.015,None,x,y) for q in(-.12,0,.12)]); return np.maximum(c,-h)*s
def star(n,r0,r1,cx=0,cy=0,a=0): return poly([((r0 if i%2==0 else r1)*np.sin(np.radians(a)+np.pi*i/n)+cx,(r0 if i%2==0 else r1)*np.cos(np.radians(a)+np.pi*i/n)+cy) for i in range(2*n)])
def hour(): return np.minimum.reduce([poly([(-.38,.6),(.38,.6),(.05,0),(.38,-.6),(-.38,-.6),(-.05,0)]),seg((-.45,.64),(.45,.64),.05),seg((-.45,-.64),(.45,-.64),.05)])
def shield(): return poly([(0,.72),(.52,.52),(.50,-.05),(.28,-.48),(0,-.74),(-.28,-.48),(-.50,-.05),(-.52,.52)])
C={'shadow':((.42,.22,.95),(.10,.04,.20)),'blade':((.88,.26,.80),(.18,.04,.17)),'venom':((.42,.92,.28),(.05,.15,.05))}
def icon(name,br,layers,passive=False):
    """layers: (sdf, tono 0..1, alpha)"""
    col,bg=[np.array(c) for c in C[br]]; r=np.hypot(X,Y); f=fbm(N,5,3,abs(hash(name))%999 if False else sum(map(ord,name))); an=np.arctan2(Y,X); im=np.zeros((N,N,3)); im+=bg*(1.25-r[...,None]*.85)*(.45+1.1*f[...,None]); im+=col*(np.clip(1-r*1.05,0,1)**2*.35*f)[...,None]
    ray=np.clip(.5+np.sin(an*9+f*3)*2.2,0,1)*np.clip(1-r*.8,0,1)*.10; im+=col*ray[...,None]; INK=np.array([.035,.015,.07])
    for d,t,a in layers:  # campiture a due toni con contorno a china
        m=np.clip(.5-d/AA,0,1); k=np.clip(.5-(d-.040)/AA,0,1)*min(1,a*1.3); gl=np.exp(-np.maximum(d-.03,0)*9)*.55*a; im+=col*gl[...,None]; im=im*(1-k[...,None])+INK*k[...,None]
        gy,gx=np.gradient(G(d,2.5)); lam=(-gx*.6+gy*.8*1.0)/(np.hypot(gx,gy)+1e-6); sh=np.clip(.5+(lam+.05+(f-.5)*.5)*7,0,1)*.36+.64
        body=(col*(1-t)+np.array([1,.95,.98])*t)*1.12*sh[...,None]; hi=np.clip(1-np.abs(d+.034)/.016,0,1)*np.clip(lam*3,0,1); body=body+(1-body)*(hi*.8)[...,None]; im=im*(1-(m*a)[...,None])+body*(m*a)[...,None]
    im*=(1-np.clip(r-.72,0,1)**1.3*1.6)[...,None] if not passive else 1; im=np.clip(im,0,1)**.92; Image.fromarray((np.clip(im,0,1)*255).astype('u1')).resize((160,160),Image.LANCZOS).save(f'{OUT}/skills/{name}.png')
h,e=hood(); h1,e1=hood(.22,-.02,.82); h2,e2=hood(-.30,.10,.72)
icon('shadowstep','shadow',[(dagger(-40,.75,-.42,.36),.0,.25),(dagger(-40,.82,-.20,.18),.05,.5),(dagger(-40,.95,.05,-.02),.75,1),(arcb((0,0),.82,.05,150,265),.3,.9)])
icon('veil','shadow',[(h,.12,.85),(e,1,1),(arcb((0,-.2),.86,.035,-20,80),.2,.6),(arcb((0,-.2),.86,.035,100,200),.2,.6)])
icon('smoke','shadow',[(circ((-.30,-.05),.36),.0,.35),(circ((.36,.02),.32),.0,.35),(circ((.05,.38),.34),.0,.4),(np.maximum(circ((0,-.22),.36),-moon((-.02,-.20),.27,(.10,-.10),.27)),.45,1),(bolt([(.05,.12),(.18,.30),(.10,.46),(.28,.62)],.045),.9,1),(star(5,.17,.06,.30,.66),1,1)])
icon('clone','shadow',[(h2,.0,.45),(e2,.6,.7),(h1,.22,1),(e1,1,1)])
icon('knives','blade',[(dagger(a,.78,.62*-np.sin(np.radians(a)),-.72+.62*np.cos(np.radians(a))),.8 if a==0 else .55,1) for a in(56,-56,28,-28,0)])
icon('bladedance','blade',[(arcb((0,0),.70,.15,20,185),.55,1),(arcb((0,0),.70,.15,200,365),.55,1),(arcb((0,0),.38,.09,110,270),.3,.9),(arcb((0,0),.38,.09,290,450),.3,.9),(circ((0,0),.09),1,1)])
icon('flashcut','blade',[(poly([(-.95,-.62),(.05,.06),(.95,.70),(.10,-.02)]),1,1),(poly([(-.80,-.20),(.05,.32),(.62,.78),(.0,.24)]),.35,.7),(poly([(-.55,-.80),(.20,-.28),(.82,.26),(.26,-.34)]),.35,.7),(star(4,.34,.05,.22,.13),1,1)])
icon('chain','blade',[(bolt([(-.72,.44),(.10,.58)],.05),.6,.9),(bolt([(.10,.58),(-.12,-.12)],.05),.6,.9),(bolt([(-.12,-.12),(.70,.0)],.05),.6,.9),(bolt([(.70,.0),(.30,-.68)],.05),.6,.9)]+[(np.abs(circ(p,.15))-.035,.4,1) for p in((-.72,.44),(.10,.58),(-.12,-.12),(.70,0))]+[(star(4,.26,.07,.30,-.66),1,1)])
icon('venom','venom',[(dagger(-35,.98,-.06,-.02),.55,1),(drop(.44,-.02,.10),.15,1),(drop(.60,-.42,.13),.15,1),(drop(.24,-.52,.08),.15,1)])
icon('mark','venom',[(np.abs(circ((0,0),.72))-.03,.2,.9)]+[(poly([(0,.98),(.09,.62),(-.09,.62)],*rot(a)),.4,1) for a in(0,90,180,270)]+[(np.maximum(np.maximum(circ((0,-.36),.62),circ((0,.36),.62)),-np.maximum(circ((0,-.36),.55),circ((0,.36),.55))),.6,1),(np.maximum(circ((0,0),.21),-poly([(0,.2),(.05,0),(0,-.2),(-.05,0)])),.8,1)])
icon('eclipse','blade',[(star(16,.95,.60),.25,.55),(np.abs(circ((0,0),.52))-.04,.9,1),(poly([(-.9,.30),(.1,.05),(.95,-.42),(-.05,-.06)]),1,1),(poly([(-.6,-.75),(.05,-.02),(.62,.80),(.10,.0)]),1,1)])
icon('dominion','shadow',[(np.abs(circ((0,-.05),.80))-.028,.3,1),(np.abs(circ((0,-.05),.64))-.014,.2,.9),(poly([(-.46,-.38),(-.56,.26),(-.26,.0),(0,.50),(.26,.0),(.56,.26),(.46,-.38)]),.6,1),(star(4,.13,.05,0,-.14),1,1)]+[(poly([(0,.92),(.05,.72),(-.05,.72)],*rot(a,cy=-.05)),.6,1) for a in range(22,382,45)])
icon('judgement','venom',[(poly([(0,1.0),(.12,.1),(.05,-.95),(-.05,-.95),(-.12,.1)]),1,1),(arcb((0,-1.0),1.0,.07,35,145),.35,.9),(poly([(-.85,-.5),(-.1,-.42),(-.1,-.55)]),.3,.8),(poly([(.85,-.5),(.1,-.42),(.1,-.55)]),.3,.8)])
icon('attack','shadow',[(dagger(42,.98,.12,-.05),.7,1),(dagger(-42,.98,-.12,-.05),.7,1)]); icon('dodge','shadow',[(moon((.12,0),.62,(-.26,.06),.58),.6,1),(seg((-.85,.28),(-.25,.24),.012,.05),.3,.9),(seg((-.95,0),(-.30,0),.012,.05),.3,.9),(seg((-.85,-.28),(-.25,-.24),.012,.05),.3,.9)])
chev=lambda o:poly([(-.40+o,.42),(-.12+o,.42),(.26+o,0),(-.12+o,-.42),(-.40+o,-.42),(-.02+o,0)]); drops=lambda *P:[(drop(*p),.35,1) for p in P]
PA={'s_eva':('shadow',[(moon((0,0),.6,(.24,.12),.56),.5,1),(star(4,.2,.05,.34,.12),1,1)]),'s_mob':('shadow',[(chev(-.12),.35,.8),(chev(.22),.7,1)]),'s_ambush':('shadow',[(h,.0,.5),(dagger(180,.8,0,.1),.8,1)]),'s_cdr':('shadow',[(hour(),.5,1)]),'s_perfect':('shadow',[(np.abs(circ((0,0),.62))-.05,.3,1),(seg((0,0),(0,.44),.05),.8,1),(seg((0,0),(.3,-.14),.05),.8,1),(star(4,.26,.05,.46,.46),1,1)]),'s_echo':('shadow',[(circ((-.24,0),.36),.0,.45),(np.abs(circ((.16,0),.42))-.05,.6,1),(circ((.16,0),.16),.9,1)]),'s_kill':('shadow',[(skull(),.5,1)]),'s_dodge':('shadow',[(chev(-.38),.2,.6),(chev(-.04),.5,.9),(chev(.30),.9,1)]),'s_cap':('shadow',[(h,.4,1),(e,1,1),(star(8,1.0,.86),.1,.35)]),
'b_aspd':('blade',[(poly([(-.7,-.6+o),(.0,.05+o),(.7,.5+o),(.08,-.05+o)]),.8,1) for o in(-.3,.05,.4)]),'b_dmg':('blade',[(dagger(0,1.0,0,-.2),.7,1)]),'b_crit':('blade',[(star(8,.78,.26),.5,1),(circ((0,0),.14),1,1)]),'b_bleed':('blade',drops((0,-.22,.36))),'b_critd':('blade',[(star(4,.85,.18),.8,1),(star(4,.55,.14,0,0,45),.3,.9)]),'b_combo':('blade',[(poly([(-.75+o,.62),(-.66+o,.66),(-.36+o,-.66),(-.42+o,-.68)]),.4+.15*i,1) for i,o in enumerate((0,.32,.64))]+[(poly([(-.85,-.3),(.1,.02),(.85,.38),(.05,-.08)]),1,1)]),'b_back':('blade',[(np.abs(circ((0,-.1),.5))-.04,.1,.8),(dagger(180,.85,0,.2),.8,1)]),'b_exec':('blade',[(skull(0,-.18,.72),.3,1),(poly([(-.6,.85),(.6,.55),(.6,.40),(-.6,.62)]),.9,1)]),'b_cap':('blade',[(bolt([(-.1,.9),(-.3,.15),(.1,.2),(-.12,-.85)],.12),1,1),(arcb((0,0),.75,.09,-60,60),.4,1),(arcb((0,0),.75,.09,120,240),.4,1)]),
'v_pot':('venom',drops((0,-.25,.40))),'v_dur':('venom',[(hour(),.35,1)]),'v_slow':('venom',[(np.minimum.reduce([seg((0,0),(.85*np.cos(a),.85*np.sin(a)),.022) for a in np.arange(6)*np.pi/3]+[np.abs(poly([(q*np.cos(a),q*np.sin(a)) for a in np.arange(6)*np.pi/3]))-.018 for q in(.28,.52,.76)]),.6,1)]),'v_weak':('venom',[(np.maximum(shield(),-bolt([(.1,.8),(-.12,.25),(.14,.0),(-.08,-.8)],.06)),.4,1)]),'v_leech':('venom',[(poly([(-.52,.45),(-.12,.45),(-.30,-.55)]),.8,1),(poly([(.52,.45),(.12,.45),(.30,-.55)]),.8,1),(seg((-.62,.52),(.62,.52),.07),.3,1)]),'v_spread':('venom',drops((0,.22,.22),(-.38,-.42,.2),(.38,-.42,.2))),'v_cloud':('venom',[(np.minimum.reduce([circ((-.32,-.1),.34),circ((.32,-.1),.32),circ((0,.18),.38)])-.01,.25,1),(skull(0,-.02,.42),1,1)]),'v_energy':('venom',drops((0,-.22,.42))+[(bolt([(.08,.25),(-.10,-.15),(.08,-.12),(-.05,-.5)],.06),1,1)]),'v_burst':('venom',[(star(9,.85,.36),.2,1)]+drops((0,-.10,.18))),'v_cap':('venom',[(star(12,.98,.78),.1,.4),(skull(0,0,1.15),.65,1)])}
PA.update({
's_echo2':('shadow',[(dagger(20,.8,-.22),.1,.5),(dagger(20,.8,.2),.8,1)]),
's_keen':('shadow',[(chev(-.3),.25,.7)]+[(dagger(-90,.42,.1,.45*i),.8,1) for i in(-1,0,1)]),
's_slip':('shadow',[(moon((0,0),.62,(-.26,0),.56),.3,.9),(chev(.18),.9,1)]),
's_host':('shadow',[(circ((-.45,.12),.17),.1,.6),(circ((.45,.12),.17),.1,.6),(poly([(-.7,-.5),(-.45,.05),(-.2,-.5)]),.1,.6),(poly([(.2,-.5),(.45,.05),(.7,-.5)]),.1,.6),(circ((0,.3),.22),.8,1),(poly([(-.36,-.62),(0,.2),(.36,-.62)]),.7,1)]),
's_march':('shadow',[(star(6,.9,.62),.05,.35)]+[(dagger(60*i,.5,.42*np.sin(np.radians(60*i)),.42*np.cos(np.radians(60*i))),.7,1) for i in range(6)]+[(circ((0,0),.12),1,1)]),
'b_rain':('blade',[(dagger(200,.5,-.42,.25),.4,.9),(dagger(200,.62,0,-.05),.8,1),(dagger(200,.5,.42,.25),.4,.9),(star(4,.2,.05,.1,.68),1,1)]),
'b_crest':('blade',[(moon((0,.12),.72,(0,-.26),.70),.8,1),(moon((0,-.18),.50,(0,-.18),.48),.5,.9),(moon((0,-.42),.30,(0,-.11),.28),.2,.8)]),
'b_rend':('blade',drops((-.38,-.05,.2),(.38,-.05,.2),(0,-.28,.3))),
'b_twin':('blade',[(dagger(35,.95),.6,1),(dagger(-35,.95),.8,1)]),
'b_gyre':('blade',[(moon((.30*np.cos(2.094*i),.30*np.sin(2.094*i)),.46,(.16*np.cos(2.094*i+2.2),.16*np.sin(2.094*i+2.2)),.42),.35+.25*i,1) for i in range(3)]+[(circ((0,0),.11),1,1)]),
'v_spit':('venom',[(circ((0,-.1),.44),.3,1),(circ((-.42,.36),.16),.7,1),(circ((.4,.42),.12),.8,1),(circ((.1,.62),.09),1,1)]),
'v_feed':('venom',[(poly([(0,.75),(.5,.1),(.32,-.5),(0,-.72),(-.32,-.5),(-.5,.1)]),.2,.9),(seg((0,-.62),(0,.5),.05,.02),.9,1),(seg((0,-.2),(.28,.12),.035),.9,1),(seg((0,-.2),(-.28,.12),.035),.9,1)]),
'v_verdict':('venom',[(np.abs(circ((0,0),.62))-.045,.3,1),(dagger(180,.7,0,.12),.9,1),(seg((-.8,0),(-.45,0),.04),.6,1),(seg((.45,0),(.8,0),.04),.6,1)]),
'v_plague':('venom',[(circ((0,0),.2),.9,1)]+[(circ((.52*np.cos(i*1.2566),.52*np.sin(i*1.2566)),.14),.4,1) for i in range(5)]+[(seg((.2*np.cos(i*1.2566),.2*np.sin(i*1.2566)),(.42*np.cos(i*1.2566),.42*np.sin(i*1.2566)),.03),.3,.8) for i in range(5)]),
'v_requiem':('venom',[(star(8,.95,.55),.05,.45),(skull(0,0,.85),.8,1)])})
for k,(b,l) in PA.items(): icon(k,b,l,True)
if 'icone' in sys.argv: sys.exit()
# ---- cornici con rilievo illuminato
def lit(hm,base,met=1.0,sc=6):
    gy,gx=np.gradient(G(hm,.8)); n=np.stack([-gx*sc,-gy*sc,np.ones_like(hm)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); L=np.array([-.45,-.65,.62]); d=np.clip(n@(L/np.linalg.norm(L)),0,1); q=np.floor(d*4+.35)/4; d=q*.75+d*.25; s=np.clip((d-.90)*14,0,1); return base*(.22+1.0*d[...,None])+s[...,None]*.42*met*np.array([1,.95,1])
def sv(n,c,a): Image.fromarray((np.dstack([np.clip(c,0,1),np.clip(a,0,1)])*255).astype('u1'),'RGBA').save(f'{OUT}/{n}.png')
def rr(w,h,r,cut=True):
    y,x=np.mgrid[0:h,0:w]+.5; dx=np.minimum(x,w-x); dy=np.minimum(y,h-y); d=np.minimum(dx,dy); return np.minimum(d,(dx+dy-r)*.7071) if cut else np.where((dx<r)&(dy<r),r-np.hypot(r-dx,r-dy),d)
GOLD=np.array([.70,.55,.30]); IRON=np.array([.44,.42,.54]); STONE=np.array([.070,.050,.105])
def panel(n,s=192,cut=20,b=7,fill=STONE,al=.95,rim=GOLD,orn=True,glow=None):
    d=rr(s,s,cut); f=fbm(s,5,4,3); hm=np.clip(d,0,b)*.5*(d<b)+np.where(d<b,np.minimum(d,b-d)*.9,0); c=np.ones((s,s,3))*fill*(.65+.8*f[...,None]); m=(d<b)[...,None]; c=np.where(m,lit(hm+f*1.2,np.where((d<b*.45)[...,None],IRON*.7,rim*.62)),c); inner=np.exp(-np.clip(d-b,0,99)/7.); c*=1-(inner*(d>=b)*.55)[...,None]
    l=np.exp(-((d-b-4.5)/1.0)**2)[...,None]; c=c*(1-l*.5)+rim*.5*l
    if glow is not None: c+=np.array(glow)*(np.exp(-np.clip(d-b,0,99)/9.)*(d>=b)*.5)[...,None]
    if orn: # borchie a losanga negli angoli
        y,x=np.mgrid[0:s,0:s]+.5; q=np.abs(np.minimum(x,s-x)-cut*.62)+np.abs(np.minimum(y,s-y)-cut*.62); k=np.clip(7.5-q,0,1)[...,None]; c=c*(1-k)+lit(np.clip(7.5-q,0,7)*1.1,rim*.9)*k; d=np.maximum(d,7.5-q)
    ik=(np.clip(2.2-d,0,1)+np.clip(1.1-np.abs(d-b),0,1))[...,None].clip(0,1); c=c*(1-ik)+np.array([.02,.01,.04])*ik
    sv(n,c,np.clip(d,0,1)*np.where(d<b,1,al))
panel('panel'); panel('panel_flat',96,10,2,orn=False,rim=GOLD*.7,al=.88); panel('tip',96,8,3,orn=False,al=.97,rim=GOLD*.9)
for n,fl,gl in(('btn',(.085,.070,.105),None),('btn_h',(.15,.105,.22),(.35,.18,.7)),('btn_p',(.05,.04,.075),(.5,.25,.9)),('btn_d',(.05,.05,.055),None)): panel(n,96,14,5,np.array(fl),.97,GOLD*(1 if n!='btn_d' else .4),False,gl)
panel('slot',96,8,4,np.array([.045,.04,.055]),.95,IRON*1.1,False); panel('slot_h',96,8,4,np.array([.10,.075,.15]),.95,GOLD*1.2,False,(.3,.15,.6)); panel('bar',64,10,5,np.array([.02,.018,.025]),.95,GOLD*.8,False)
s=192; y,x=np.mgrid[0:s,0:s]+.5; r=np.hypot(x-s/2,y-s/2); an=np.arctan2(y-s/2,x-s/2); f=fbm(s,5,4,9)
def ring(n,ro,ri,rim,spk=0,fill=0.0):
    ro2=ro+(np.clip(1-np.abs(((an/(2*np.pi)*spk+.5)%1)-.5)*14,0,1)*9 if spk else 0); w=(ro-ri)/2; h=np.clip(np.minimum(ro2-r,r-ri),0,w)*1.3; a=np.clip(np.minimum(ro2-r,r-ri)+.5,0,1); c=lit(h+f*1.5,np.ones((s,s,3))*rim); a2=np.clip(ri-r+.5,0,1)*fill; c=np.where((r<ri)[...,None],np.array([.03,.025,.045])*(1+f[...,None]),c); sv(n,c,np.maximum(a,a2))
ring('ring',84,72,GOLD*.85,4); ring('ring_big',90,74,GOLD,8); ring('ring_t',90,80,IRON*1.2,0,.5); ring('orb',92,78,GOLD,4,.9)
m=np.clip(74-r,0,1); Image.fromarray((np.dstack([np.ones((s,s,3)),m])*255).astype('u1'),'RGBA').save(OUT+'/mask.png'); k=np.clip(60-r,0,1); sv('knob',lit(np.clip(60-r,0,16)*.8+f*2,np.ones((s,s,3))*IRON*1.3),k*.95)
# separatore e nastro
w=640; yy,xx=np.mgrid[0:32,0:w]+.5; u=np.abs(xx/w-.5)*2; a=np.exp(-((yy-16)/1.1)**2)*(1-u)**.7; dm=np.clip(8-(np.abs(xx-w/2)+np.abs(yy-16)),0,1)+np.clip(4-(np.abs(np.abs(xx-w/2)-22)+np.abs(yy-16)),0,1); a=np.maximum(a,dm); sv('sep',np.ones((32,w,3))*GOLD*1.25,a)
w=1024; yy,xx=np.mgrid[0:128,0:w]+.5; u=np.abs(xx/w-.5)*2; a=np.clip(1-u,0,1)**.8*np.clip(1-(np.abs(yy-64)/64)**4,0,1)*.86; l=(np.exp(-((yy-6)/1.2)**2)+np.exp(-((yy-122)/1.2)**2))*np.clip(1-u*1.05,0,1); c=np.ones((128,w,3))*np.array([.02,.014,.03])*(1-l[...,None])+GOLD*1.2*l[...,None]; sv('ribbon',c,np.maximum(a,l))
# simboli semplici bianchi (menu/HUD)
def sym(n,d,z=96): Image.fromarray((np.dstack([np.ones((N,N,3)),np.clip(.5-d/AA,0,1)])*255).astype('u1'),'RGBA').resize((z,z),Image.LANCZOS).save(f'{OUT}/s_{n}.png')
gear=np.maximum(np.minimum(circ((0,0),.52),np.minimum.reduce([np.maximum(np.abs(rot(a)[0])-.13,np.abs(rot(a)[1])-.74) for a in range(0,180,45)])),-circ((0,0),.24)); sym('gear',gear); sym('lock',np.minimum(np.maximum(np.abs(X)-.46,np.abs(Y+.25)-.38),np.maximum(np.abs(np.hypot(X,Y-.16)-.32)-.075,-(Y-.1)))); sym('check',bolt([(-.6,.0),(-.15,-.45),(.65,.5)],.11)); sym('x',np.minimum(seg((-.5,-.5),(.5,.5),.1),seg((-.5,.5),(.5,-.5),.1))); sym('map',np.minimum.reduce([np.maximum(poly([(-.8,.55),(-.3,.7),(-.3,-.5),(-.8,-.65)]),-9),poly([(-.24,.7),(.24,.55),(.24,-.65),(-.24,-.5)]),poly([(.3,.55),(.8,.7),(.8,-.5),(.3,-.65)])])); sym('bag',np.minimum(poly([(-.5,.25),(.5,.25),(.66,-.65),(-.66,-.65)])-.05,np.maximum(np.abs(np.hypot(X,Y-.25)-.3)-.06,-(Y-.25)))); sym('tree',np.minimum.reduce([circ((0,-.6),.17),circ((-.5,.1),.17),circ((.5,.1),.17),circ((0,.65),.17),seg((0,-.6),(-.5,.1),.045),seg((0,-.6),(.5,.1),.045),seg((-.5,.1),(0,.65),.045),seg((.5,.1),(0,.65),.045)])); sym('hood',np.minimum(h,e)); sym('pause',np.minimum(np.maximum(np.abs(X-.26)-.14,np.abs(Y)-.6),np.maximum(np.abs(X+.26)-.14,np.abs(Y)-.6))); sym('hand',np.minimum.reduce([seg((-.30,-.1),(-.34,.45),.09),seg((-.10,.0),(-.11,.66),.09),seg((.10,.0),(.13,.62),.09),seg((.29,-.1),(.36,.42),.08),seg((-.35,-.35),(-.62,.02),.09),circ((0,-.32),.40)])); sym('skull',skull(0,.05,1.3)); sym('excl',np.minimum(poly([(-.13,.75),(.13,.75),(.06,-.2),(-.06,-.2)])-.03,circ((0,-.52),.13))); sym('arrow',poly([(0,.8),(.5,-.5),(0,-.2),(-.5,-.5)])); sym('up',poly([(0,.6),(.6,-.4),(-.6,-.4)])); sym('dot',circ((0,0),.7)); sym('ring',np.abs(circ((0,0),.8))-.06); sym('moon',moon((0,0),.78,(.34,.12),.66)); sym('hammer',np.minimum(seg((-.45,-.7),(.2,.25),.09),poly([(-.15,.45),(.35,.75),(.62,.32),(.12,.02)]))); sym('coin',np.maximum(circ((0,0),.75),-circ((.34,.06),.40))); sym('scroll',np.maximum(np.maximum(np.abs(X)-.5,np.abs(Y)-.72),-np.minimum.reduce([seg((-.3,q),(.3,q),.045) for q in(.35,.05,-.25)]))); sym('star',star(5,.85,.36)); sym('gift',np.minimum.reduce([np.maximum(np.abs(X)-.62,np.abs(Y+.28)-.42),np.maximum(np.abs(X)-.72,np.abs(Y-.28)-.12),np.abs(np.hypot(X-.2,Y-.55)-.17)-.05,np.abs(np.hypot(X+.2,Y-.55)-.17)-.05])); sym('eye',np.maximum(np.maximum(circ((0,-.5),.95),circ((0,.5),.95)),-np.maximum(circ((0,0),.36),-circ((0,0),.18))))
sym('sword',dagger(45,1.0,.18,-.18))
print('ui ok')
