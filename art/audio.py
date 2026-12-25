"""Tutti i suoni e le musiche di NOCTHARA, sintetizzati da zero con numpy. Uso: python audio.py sfx | music <nome>"""
import numpy as np, sys, os, wave
from scipy.signal import butter, sosfilt, fftconvolve
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game','assets','audio'); SR=44100; R=np.random.default_rng(7)
def T(d): return np.arange(int(SR*d))/SR
def noise(d): return R.standard_normal(int(SR*d))
def filt(x,lo=None,hi=None,o=2):
    if lo and hi: s=butter(o,[lo,hi],'band',fs=SR,output='sos')
    elif lo: s=butter(o,lo,'high',fs=SR,output='sos')
    else: s=butter(o,hi,'low',fs=SR,output='sos')
    return sosfilt(s,x)
def env(d,a=.005,p=3.0): t=T(d); return np.minimum(t/a,1)*np.clip(1-t/d,0,1)**p
def ex(d,k): return np.exp(-T(d)*k)
def sweep(f0,f1,d,p=1.0): t=T(d); f=f0*(f1/f0)**((t/d)**p); return np.sin(2*np.pi*np.cumsum(f)/SR)
def saw(f,d,det=0): t=T(d)*f*(1+det); return 2*(t%1)-1
def mix(*a):
    n=max(len(x) for x in a); o=np.zeros(n)
    for x in a: o[:len(x)]+=x
    return o
def at(x,s,tot): o=np.zeros(int(SR*tot)); i=int(SR*s); n=min(len(x),len(o)-i); o[i:i+n]+=x[:n]; return o
def verb(x,d=.8,k=6,w=.3,hi=5000):
    ir=filt(noise(d),200,hi)*ex(d,k); ir/=np.sqrt((ir**2).sum()); y=np.concatenate([x,np.zeros(len(ir))]); return y+w*fftconvolve(x,ir)[:len(y)] if len(y)<=len(x)+len(ir)-1 else y+w*np.pad(fftconvolve(x,ir),(0,1))
def metal(d,f,k,n=9,spread=1.0): t=T(d); return sum(np.sin(2*np.pi*f*r*t+R.random()*6)*np.exp(-t*k*(1+i*.35))/(1+i*.5) for i,r in enumerate(np.sort(1+R.random(n)*5.5*spread)))
def save(n,x,g=.8,rate=SR):
    x=np.asarray(x,float)
    if x.ndim==1: f=min(len(x)//4,200); x[-f:]*=np.linspace(1,0,f)
    x=np.tanh(x/np.abs(x).max()*1.15)*g; os.makedirs(OUT,exist_ok=True)
    with wave.open(os.path.join(OUT,n+'.wav'),'wb') as w: w.setnchannels(1 if x.ndim==1 else 2); w.setsampwidth(2); w.setframerate(rate); w.writeframes((x*32767).astype('<i2').tobytes())
def voice(d,f0,f1,form,rough=.3,p=1.0):
    f=f0*(f1/f0)**((T(d)/d)**p)*(1+rough*.12*filt(noise(d),None,40)*6); ph=np.cumsum(f)/SR; s=2*(ph%1)-1+rough*noise(d)*.6; return sum(filt(s,a*.8,a*1.25)*g for a,g in form)
def sfx():
    S={}
    for i in range(3): d=.24; b=filt(noise(d),700+i*250,5200); S[f'swing_{i+1}']=b*np.sin(np.pi*np.clip(T(d)/d,0,1))**2.2*(1+.4*np.sin(T(d)*90))+.15*sweep(1500+i*200,500,d)*env(d,.05,2)
    for i in range(3):
        d=.3; S[f'hit_flesh_{i+1}']=mix(filt(noise(d),None,900+i*150)*ex(d,26)*1.6,sweep(170,55,d)*ex(d,18),filt(noise(.09),1800,6000)*ex(.09,60)*.8,at(filt(noise(.12),400,2200)*ex(.12,40),.03,d)*.6)
        S[f'hit_bone_{i+1}']=mix(*[at(filt(noise(.06),900+k*500,5200)*ex(.06,90)*(1-.2*k),.018*k+R.random()*.012,.28) for k in range(4)],sweep(260,120,.12)*ex(.12,40)*.7)
        S[f'hit_metal_{i+1}']=mix(metal(.55,620+i*130,11)*.6,filt(noise(.05),2500,9000)*ex(.05,80),sweep(200,90,.12)*ex(.12,30)*.8)
        S[f'hit_stone_{i+1}']=mix(filt(noise(.35),150,1500)*ex(.35,20)*1.6,at(filt(noise(.2),1000,4500)*ex(.2,30),.03,.35)*.6,sweep(120,50,.2)*ex(.2,18))
    S['hit_ghost']=verb(filt(noise(.3),900,3000)*ex(.3,16)+sweep(900,300,.3)*ex(.3,12)*.5,.8,6,.6)
    S['crit']=mix(metal(.6,1450,9,7)*.5,sweep(2400,700,.18)*ex(.18,16)*.5,sweep(110,38,.4)*ex(.4,9)*1.2)
    S['heavy']=verb(mix(sweep(120,34,.6)*ex(.6,7)*1.6,filt(noise(.5),None,1200)*ex(.5,12),filt(noise(.25),900,5000)*np.sin(np.pi*T(.25)/.25)*.4),.7,7,.25)
    S['blast']=verb(mix(sweep(150,30,.7)*ex(.7,6)*1.5,filt(noise(.7),None,1700)*ex(.7,8)),.9,6,.3)
    S['fire']=filt(noise(.8),180,2600)*env(.8,.03,1.6)*(1+.5*filt(noise(.8),None,18)*6)
    S['dodge']=mix(filt(noise(.28),500,3500)*np.sin(np.pi*T(.28)/.28)**1.5,sweep(420,150,.28)*env(.28,.03,2)*.25)
    S['perfect']=verb(mix(*[at(np.sin(2*np.pi*f*T(.9))*ex(.9,5),i*.035,1.1)*.4 for i,f in enumerate([880,1318,1760,2637])],sweep(300,900,.25)*env(.25,.1,1)*.3),1.0,5,.5)
    S['hurt']=mix(sweep(150,60,.25)*ex(.25,14)*1.3,filt(noise(.2),300,1800)*ex(.2,22),voice(.22,150,95,[(600,1),(1100,.5)],.5)*env(.22,.01,1.5)*.9)
    S['potion']=mix(*[at(sweep(300+R.random()*300,700+R.random()*500,.09)*env(.09,.01,1),.07*i,.8)*.7 for i in range(5)],at(verb(np.sin(2*np.pi*660*T(.3))*ex(.3,8),.6,7,.5),.35,1.2)*.35)
    S['teleport']=verb(mix(sweep(1400,120,.35,.6)*env(.35,.01,1.5)*.6,filt(noise(.4),300,4000)*env(.4,.12,1.2)*.8,sweep(60,140,.35)*env(.35,.05,1)),.8,6,.4)
    S['stealth']=verb(mix(filt(noise(.9),200,1600)*env(.9,.3,1.5),sweep(500,130,.9)*env(.9,.1,1.5)*.4),1.0,4,.5)
    S['throw']=mix(*[at(filt(noise(.12),1800,8000)*np.sin(np.pi*T(.12)/.12),.03*i,.3) for i in range(4)],metal(.25,2600,20,5)*.2)
    S['flash']=verb(mix(metal(.7,2100,8,8)*.5,filt(noise(.12),3000,11000)*ex(.12,30)),.6,8,.3)
    S['smoke']=mix(filt(noise(1.0),120,1100)*env(1.0,.02,2)*1.3,sweep(130,50,.25)*ex(.25,12))
    S['mark']=verb(mix(voice(.6,90,70,[(300,1),(700,.6)],.6)*env(.6,.03,1.5),at(metal(.5,900,9)*.3,.05,.7)),1.0,5,.5)
    S['venom']=mix(filt(noise(.7),2500,7000)*env(.7,.05,2)*.5,*[at(sweep(180+R.random()*200,420,.08)*env(.08,.02,1),R.random()*.5,.8)*.5 for _ in range(9)])
    S['charge']=sweep(70,420,.9,2)*env(.9,.6,.4)*.6+filt(noise(.9),300,2500)*(T(.9)/.9)**2*.6
    S['ult']=verb(mix(sweep(900,40,1.2,.5)*env(1.2,.01,1.4),filt(noise(1.2),100,3000)*env(1.2,.02,2.5),metal(1.4,420,3,12)*.3,sweep(55,30,1.3)*ex(1.3,2.5)*1.4),1.6,3,.5)
    S['chain']=mix(*[at(metal(.18,1100+R.random()*1500,24,6)*(.5+R.random()*.5),.045*i+R.random()*.02,.9) for i in range(12)])
    S['bow']=mix(sweep(260,120,.18)*ex(.18,20),filt(noise(.16),1500,6000)*np.sin(np.pi*T(.16)/.16)*.6,at(filt(noise(.05),400,2000)*ex(.05,60),0,.2))
    S['cast']=verb(mix(sweep(240,720,.5)*env(.5,.2,1)*.5,filt(noise(.5),800,3500)*env(.5,.25,1)*.4,np.sin(2*np.pi*110*T(.5))*env(.5,.1,1)*.5),.7,6,.4)
    S['break_wood']=mix(*[at(filt(noise(.08),300+R.random()*900,3800)*ex(.08,45),R.random()*.18,.5) for _ in range(9)],sweep(190,80,.15)*ex(.15,22))
    S['break_stone']=mix(*[at(filt(noise(.12),700+R.random()*1500,6500)*ex(.12,38)*R.random(),R.random()*.3,.7) for _ in range(12)],filt(noise(.3),150,900)*ex(.3,16)*1.4)
    S['chest']=mix(filt(noise(.5),200,900)*env(.5,.2,1)*.5*(1+np.sign(np.sin(T(.5)*140))*.4),at(sweep(140,70,.2)*ex(.2,16),.42,1.2)*1.2,at(verb(sum(np.sin(2*np.pi*f*T(.5))*ex(.5,6) for f in (523,784,1046)),.8,5,.5),.45,1.7)*.25)
    S['gate']=mix(filt(noise(.6),120,1300)*env(.6,.05,1)*(1+np.sign(np.sin(T(.6)*200))*.5)*.6,at(mix(sweep(95,38,.5)*ex(.5,8)*1.6,metal(.8,240,6,12)*.6),.33,1.2))
    S['spikes']=mix(metal(.35,1700,14,8)*.6,filt(noise(.12),1200,7000)*ex(.12,28),sweep(150,70,.12)*ex(.12,25))
    S['loot_rare']=verb(sum(at(np.sin(2*np.pi*f*T(1.4))*ex(1.4,3.2)+.3*np.sin(4*np.pi*f*T(1.4))*ex(1.4,6),i*.09,2.0) for i,f in enumerate([293,440,587,880,1174])),1.6,3,.6)
    for i in range(3): S[f'coin_{i+1}']=metal(.28,2900+i*420,17,6,.6)*.7+at(metal(.22,3400+i*300,20,5,.6)*.5,.05,.33)[:int(SR*.28)]
    S['orb']=sweep(420,840,.22)*env(.22,.02,1.5)
    S['clear']=verb(sum(at(np.sin(2*np.pi*f*T(1.2))*ex(1.2,3),i*.12,1.8) for i,f in enumerate([220,330,440])),1.4,3,.6)
    S['secret']=verb(sum(at(np.sin(2*np.pi*f*T(1.0))*ex(1.0,4),i*.11,2.0) for i,f in enumerate([440,466,587,698,880])),1.5,3,.6)
    S['shrine']=verb(sum(np.sin(2*np.pi*f*T(1.8)*(1+.001*np.sin(T(1.8)*30)))*env(1.8,.3,1.5) for f in (220,330,440,554)),1.8,2.5,.7)
    S['death']=verb(mix(sweep(220,40,1.8,.7)*env(1.8,.01,1.5),voice(1.2,130,60,[(500,1),(900,.5)],.6)*env(1.2,.03,1.5)*.7,filt(noise(1.8),None,300)*env(1.8,.2,1.5)*2),2.2,2.2,.6)
    for th,lo,hi in (('cata',250,2400),('pris',500,3800),('sanc',350,3000)):
        for i in range(3):
            x=mix(filt(noise(.1),lo,hi)*ex(.1,55),at(filt(noise(.07),lo*1.5,hi)*ex(.07,70)*.5,.045,.13),sweep(120,70,.06)*ex(.06,60)*.5)
            if th=='pris': x=mix(x,at(sweep(700+R.random()*500,1500,.05)*env(.05,.01,1)*.3,.03,.14))
            S[f'step_{th}_{i+1}']=x
    F={'bone':(210,[(900,1),(2300,.8)],.9),'insect':(520,[(2600,1),(4200,.8)],1.0),'human':(140,[(550,1),(1100,.7)],.5),'beast':(120,[(450,1),(950,.7)],.8),'armor':(85,[(300,1),(750,.6)],.6),'mage':(105,[(480,1),(1500,.5)],.4),'ghost':(330,[(700,1),(1700,.7)],.3),'stone':(48,[(160,1),(420,.7)],1.0),'demon':(68,[(260,1),(700,.8)],.9)}
    for k,(f,fm,r) in F.items():
        S[k+'_alert']=verb(voice(.45,f*.9,f*1.35,fm,r)*env(.45,.04,1),.5,8,.25); S[k+'_attack']=voice(.28,f*1.3,f*.9,fm,r)*env(.28,.02,1.3); S[k+'_death']=verb(voice(.75,f*1.25,f*.45,fm,r)*env(.75,.02,1.4),.6,7,.3)
        if k=='bone': S[k+'_death']=mix(S[k+'_death']*.5,*[at(S[f'hit_bone_{1+i%3}']*(1-.1*i),.09*i,1.0) for i in range(6)])
        if k=='armor': S[k+'_death']=mix(S[k+'_death'],at(metal(.7,300,7,12),.2,1.2)*.5)
    for k,f in (('bone',62),('demon',50),('ghost',150)): S[k+'_roar']=verb(mix(voice(1.7,f*.8,f*1.1,[(280,1),(650,.9),(1500,.5)],1.0)*env(1.7,.15,.9)*1.4,sweep(60,34,1.7)*env(1.7,.1,1)*.8,filt(noise(1.7),200,1500)*env(1.7,.2,1.2)*.3),2.0,2.6,.5)
    bell=lambda f,d,k:(np.sin(2*np.pi*f*T(d))+.4*np.sin(2*np.pi*f*2.76*T(d))*ex(d,k))*ex(d,k)
    S['ui_click']=mix(filt(noise(.03),1200,5000)*ex(.03,160),sweep(500,300,.05)*ex(.05,70)*.7); S['ui_hover']=sweep(900,1100,.035)*env(.035,.01,1)*.3; S['ui_back']=mix(filt(noise(.03),800,3000)*ex(.03,150),sweep(380,220,.07)*ex(.07,50)*.7); S['ui_open']=filt(noise(.22),300,2600)*np.sin(np.pi*T(.22)/.22)**2*.6+sweep(180,320,.22)*env(.22,.08,1)*.4
    S['ui_deny']=mix(saw(110,.16)*env(.16,.005,1)*.4,at(saw(92,.16)*env(.16,.005,1)*.4,.08,.26)); S['ui_deny']=filt(S['ui_deny'],None,1200)
    S['ui_ready']=bell(1175,.3,14)*.5; S['ui_loot']=mix(filt(noise(.12),500,2500)*ex(.12,30)*.6,at(bell(784,.3,12)*.4,.04,.35)); S['ui_equip']=mix(metal(.3,1250,16,7)*.6,filt(noise(.15),300,1500)*ex(.15,25)*.8)
    S['ui_buy']=mix(*[at(metal(.2,2900+R.random()*900,18,5,.6)*.6,.05*i,.45) for i in range(4)]); S['ui_scrap']=S['break_stone'].copy(); S['ui_upgrade']=verb(mix(metal(.8,820,6,9),at(metal(.8,820,6,9),.26,1.2),sweep(130,60,.2)*ex(.2,16)),.8,6,.3)
    S['ui_unlock']=verb(sum(at(bell(f,1.2,4)*.5,i*.08,1.8) for i,f in enumerate([330,494,659,988])),1.4,3,.5); S['ui_claim']=verb(sum(at(bell(f,.9,5)*.5,i*.07,1.4) for i,f in enumerate([523,659,784,1046])),1.0,4,.4)
    S['ui_levelup']=verb(mix(sum(at(np.sin(2*np.pi*f*T(1.8))*env(1.8,.05,1.6)+.3*saw(f/2,1.8)*env(1.8,.1,2)*.3,i*.12,2.6) for i,f in enumerate([220,277,330,440,554])),sweep(50,45,1.5)*ex(1.5,2)),2.0,2.4,.6)
    for k,v in S.items(): save(k,v)
    print(len(S),'effetti')
# ------------------------------------------------------------------ musica
MR=32000
def music(name):
    global SR; SR=MR
    C={'menu':(62,38,'min',11),'cata_a':(66,38,'min',21),'cata_b':(66,38,'min',21),'pris_a':(72,37,'phr',31),'pris_b':(72,37,'phr',31),'sanc_a':(60,40,'har',41),'sanc_b':(60,40,'har',41),'boss':(132,38,'har',51)}[name]
    bpm,root,mode,sd=C; rg=np.random.default_rng(sd); beat=60/bpm; bars=16 if name!='boss' else 32; L=bars*4*beat; N=int(L*SR); sc={'min':[0,2,3,5,7,8,10],'phr':[0,1,3,5,7,8,10],'har':[0,2,3,5,7,8,11]}[mode]
    hz=lambda m:440*2**((m-69)/12); deg=lambda d,o=0:root+12*(o+d//7)+sc[d%7]; TR=2.5; O=np.zeros((N+int(SR*TR*2),2)); W=np.zeros_like(O)
    def put(x,s,g=1,pan=0,wet=.5):
        i=int(s*SR)%N; e=min(len(x),len(O)-i); l,r=np.cos((pan+1)*np.pi/4),np.sin((pan+1)*np.pi/4); st=np.stack([x[:e]*l,x[:e]*r],1)*g; O[i:i+e]+=st*(1-wet*.5); W[i:i+e]+=st*wet
    def pad(m,d,br=900,k=5): # archi/coro: seghe scordate e filtrate
        x=sum(saw(hz(m),d,(j-k//2)*.0022+rg.normal()*.0006)*1 for j in range(k))/k; x=filt(x,None,br); t=T(d); return x*np.minimum(t/(d*.3),1)*np.minimum((d-t)/(d*.35),1)*(1+.12*np.sin(t*4.6+rg.random()*6))
    def choir(m,d,v=0):
        t=T(d); f=hz(m)*(1+.006*np.sin(t*5.2+rg.random()*6)*np.minimum(t/1.2,1)); s=sum(2*((np.cumsum(f*(1+(j-1.5)*.003))/SR)%1)-1 for j in range(4))/4; F=[[(620,1),(1050,.6),(2700,.25)],[(380,1),(820,.5),(2500,.15)]][v]; return sum(filt(s,a*.85,a*1.18)*g for a,g in F)*np.minimum(t/(d*.25),1)*np.minimum((d-t)/(d*.3),1)*2.2
    def bell(m,d=4,k=1.3): t=T(d); f=hz(m); return sum(np.sin(2*np.pi*f*r*t)*np.exp(-t*k*(1+i*.8))*g for i,(r,g) in enumerate([(1,1),(2.0,.5),(2.76,.4),(5.4,.15)]))
    def cello(m,d,at_=.12): t=T(d); f=hz(m)*(1+.005*np.sin(t*5.5)*np.minimum(t/.6,1)); s=2*((np.cumsum(f)/SR)%1)-1; return (filt(s,None,1400)+.5*filt(s,250,600))*np.minimum(t/at_,1)*np.minimum((d-t)/(d*.25),1)
    def pluck(m,d=.5,br=1800): return filt(saw(hz(m),d)+saw(hz(m),d,.004),None,br)*ex(d,9)
    def drum(f=70,d=.9,k=6): return sweep(f*1.9,f,d,.25)*ex(d,k)*1.4+filt(noise(d),None,500)*ex(d,16)*.8
    def tick(d=.1): return filt(noise(d),3000,9000)*ex(d,55)
    prog={'min':[0,5,3,4,0,2,5,4],'phr':[0,1,0,3,0,5,1,0],'har':[0,5,3,4,0,3,1,4]}[mode]; layer=name[-1] if name[-2:] in('_a','_b') else ''
    B=4*beat
    if layer!='b':
        for b in range(bars):
            c=prog[b%8]
            if b%2==0 or name=='boss':
                d=B*(2 if name!='boss' else 1)*1.25; ch=c if name=='boss' else prog[(b//2)%8]
                for j,(q,o) in enumerate([(0,1),(4,1),(2,2)]): put(pad(deg(ch+q,o),d,700 if name!='boss' else 1300),b*B,.16,[-.6,.6,0][j],.7)
                put(filt(pad(deg(ch,0),d,260),None,300),b*B,.5,0,.2)
            if name in('menu','sanc_a','boss') and b%2==0: put(choir(deg(prog[(b//2)%8]+(4 if b%4 else 2),2),B*2.2,b//2%2),b*B,.20 if name!='boss' else .26,(-1)**(b//2)*.4,.9)
        if name=='menu': mel=[(0,0,3),(3,2,1),(4,4,4),(8,3,2),(10,2,2),(12,1,4),(16,0,3),(19,2,1),(20,5,4),(24,4,3),(27,3,1),(28,4,4)]
        elif name=='cata_a': mel=[(2,4,3),(12,3,4),(22,2,3),(26,0,5),(36,4,2),(38,5,2),(44,4,4),(54,1,4)]
        elif name=='pris_a': mel=[(4,1,4),(16,0,5),(28,3,3),(31,1,5),(44,4,4),(52,1,6)]
        elif name=='sanc_a': mel=[(0,4,2),(2,6,2),(4,7,4),(12,5,4),(20,4,3),(23,3,1),(24,2,4),(34,6,2),(36,7,4),(44,8,3),(48,7,5)]
        else: mel=[]
        for rep in range(2 if name=='menu' else 1):
            for s,dg,d in mel: put(cello(deg(dg,2),d*beat*1.15),(s+rep*32)*beat,.17,.15,.8)
        if name in('menu','sanc_a','cata_a'):
            for i in range(bars*2):
                if rg.random()<(.75 if name!='cata_a' else .3): put(bell(deg(prog[(i//4)%8]+[0,2,4,6][rg.integers(4)],3)),i*2*beat+rg.choice([0,.5])*beat,.05,rg.uniform(-.8,.8),1)
        if name!='boss':
            w=filt(noise(L),120,700); w*=.5+.5*np.sin(np.linspace(0,2*np.pi*5,len(w))); put(w,0,.05,0,.3)
        if name=='pris_a':
            for i in range(26): put(sweep(700+rg.random()*900,1600+rg.random()*600,.09)*env(.09,.01,1),rg.random()*L,.05*rg.random(),rg.uniform(-1,1),1)
            for i in range(5): put(metal(2.5,150+rg.random()*90,1.8,10),rg.random()*L,.05,rg.uniform(-.7,.7),1)
        if name=='cata_a':
            for i in range(6): put(drum(48,1.6,2.8),(i*10+2)*beat,.22,0,.9)
    if layer=='b' or name=='boss':
        q=beat/2 if name!='boss' else beat/2; pat={'cata_b':[1,0,0,1,0,0,1,0],'pris_b':[1,0,1,0,0,1,0,0],'sanc_b':[1,0,0,1,0,1,0,1],'boss':[1,0,1,1,0,1,1,0]}[name]; ost={'cata_b':[0,0,2,0,3,0,2,1],'pris_b':[0,0,1,0,0,3,1,0],'sanc_b':[0,4,3,4,2,4,1,6],'boss':[0,0,3,0,4,0,3,2]}[name]
        for b in range(bars):
            c=prog[b%8] if name=='boss' else prog[(b//2)%8]
            for k in range(8 if name=='boss' else 16):
                st=b*B+k*(q if name=='boss' else q/2)
                put(pluck(deg(c+ost[k%8],1),.45,1500 if name!='boss' else 2200),st,.20 if k%4 else .28,.25,.25)
                if k%2==1: put(tick(),st,.07,-.4,.2)
                if pat[k%8] and (name=='boss' or k%2==0 or b%2): put(drum(62 if k%8 else 50,.7,7),st,.50 if k%8==0 else .30,-.1,.35)
            if b%4==3:
                for k in range(6): put(drum(80+k*6,.35,10),b*B+(2.5+k*.25)*beat,.16+.05*k,.4-.15*k,.4)
            if name!='boss' or b%2==0: put(cello(deg(c,1),B*.95,.03),b*B,.18,-.25,.4)
            if name=='boss' and b>=16:
                for s,dg in [(0,4),(1.5,5),(2,4),(3,2)] if b%2 else [(0,7),(1,6),(2,4),(3,5)]: put(choir(deg(c+dg,2),beat*1.4,0),b*B+s*beat,.22,0,.7); put(cello(deg(c+dg,2),beat*1.3,.04),b*B+s*beat,.14,.3,.5)
    ir=np.stack([filt(noise(TR),150,4500)*ex(TR,2.4) for _ in range(2)],1); ir/=np.sqrt((ir**2).sum(0)); Y=O.copy()
    for c in range(2): Y[:,c]+=fftconvolve(W[:,c],ir[:,c])[:len(Y)]*.75
    Z=Y[:N].copy(); tail=Y[N:N+N]; Z[:len(tail)]+=tail; Z=np.stack([filt(Z[:,c],28) for c in range(2)],1); save('mus_'+name,Z,.62,MR); print(name,round(L,1),'s')
if sys.argv[1]=='sfx': sfx()
else: music(sys.argv[2])
