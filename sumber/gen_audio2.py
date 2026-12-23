import os
import re
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'gen_audio.py')).read()
exec(src[:src.index("CH={'Dm'")])   # alat musik & penyimpan
src2=src[src.index("CH={'Dm'"):src.index("b,h=koplo(140,0)")]; exec(src2)
def tt(d): return np.arange(int(d*SR))/SR
# ------------------------------------------------ dangdut hajatan
CH.update({'E':['E3','G#3','B3'],'Am2':['A2','C3','E3']}); N_=N
def hajatan():
    e8=30/116; prog='Am2 Am2 Dm Dm G C E Am2 F F Dm Am2 E E Am2 Am2'.split(); T=16*8*e8; b=Tr(T); s16=e8/2
    for i,c in enumerate(prog):
        t0=i*8*e8; r=m(CH[c][0]); r=r-12 if r>45 else r
        for st,iv,d in ((0,0,1.4),(2,0,.6),(3,7,.8),(4,0,1.2),(6,5,.7),(7,7,.7)): b.add(bass(hz(r+iv),d*e8),t0+st*e8,0,1.0)
        for st in (1,3,5,7):
            for nn in CH[c]: b.add(organ(hz(m(nn)+12),.38*e8),t0+st*e8,-.3,.5)
        # kendang dangdut "tak dut dut"
        for st,f,v in ((0,tak,.8),(1,dut,.9),(2,tak,.6),(3,dut,1),(3.5,dut,.8),(4,tak,.9),(5,dang,.8),(6,dut,1),(6.5,dang,.6),(7,dut,.9)): b.add(f(v),t0+st*e8,.1,.95)
        for k in range(16): b.add(tamb(.9 if k%4==2 else .35),t0+k*s16,-.25,.7)
        for k in range(8): b.add(hat(.6),t0+k*e8,.3,.6)
    A1="A5 2,C6 1,B5 1,A5 2,E5 2|A5 3,B5 1,C6 2,r 2|D6 2,C6 1,B5 1,A5 2,F5 2|D5 6,r 2|B5 2,B5 1,C6 1,D6 2,B5 2|G5 2,E5 2,G5 3,r 1|G#5 1,A5 1,B5 2,G#5 2,E5 2|A5 5,r 3"
    B1="C6 2,C6 1,D6 1,C6 2,A5 2|F5 4,A5 2,C6 2|D6 2,E6 1,D6 1,C6 2,A5 2|C6 1,B5 1,A5 4,r 2|B5 1,C6 1,B5 1,G#5 1,E5 2,G#5 2|B5 4,D6 2,B5 2|A5 2,G5 1,E5 1,A5 4|r 8"
    mel(A1,0,e8,b,suling,.1,1.1); mel(B1,8,e8,b,lambda f,d:organ(f,d,1.7),-.1,1.1); mel(B1,8,e8,b,suling,.2,.5,0,-12)
    return rev(b.b,.2,1.0)
h=hajatan(); save('hajatan',h.mean(1),.8,4)
# ------------------------------------------------ suara orang bergaya komik
VOK={'a':(850,1300,2700),'e':(480,1900,2700),'E':(560,1500,2600),'i':(320,2350,3100),'o':(500,880,2500),'u':(340,760,2400)}
def suara(sil,f0,name,gain=.8):
    # sil: (konsonan, vokal, vokal akhir, durasi, nada relatif, penutup)
    out=[]
    for c,v,v2,d,p,cl in sil:
        n=int(d*SR); t=np.arange(n)/SR; k=t/d
        f=f0*2**(p/12)*(1+.05*np.sin(np.pi*k))*(1+.012*np.sin(2*np.pi*6*t)); ph=2*np.pi*np.cumsum(f)/SR
        A,B=np.array(VOK[v]),np.array(VOK[v2]); mixv=np.clip((k-.35)/.45,0,1); x=np.zeros(n)
        for h in range(1,34):
            fh=h*f; amp=0
            for i,(g,bw) in enumerate(((1,110),(.75,140),(.35,200))): F=A[i]*(1-mixv)+B[i]*mixv; amp=amp+g/(1+((fh-F)/bw)**2)
            x+=np.sin(h*ph)*amp*(fh<9000)
        e=np.clip(t/.018,0,1)*np.clip((d-t)/.05,0,1); 
        if c in 'lwynm': e*=np.clip(.28+t/.07,0,1)
        if cl in 'nm': e*=np.where(k>.72,.45,1)
        x*=e; nz=rng.standard_normal(n)
        if c in 'pbtdkgj': b=filt(nz,{'p':[300,2500],'b':[200,1500],'t':[2500,8000],'d':[1500,5000],'k':[1200,4000],'g':[800,3000],'j':[2000,6500]}[c],'band')*np.exp(-t*(70 if c!='j' else 34))*5; x+=b
        if c in 'sh': b=filt(nz,[4500,11000] if c=='s' else [900,4000],'band')*np.clip(1-t/.11,0,1)*(5 if c=='s' else 3); x=x*np.clip((t-.05)/.05,0,1)+b
        if cl in 'sth': b=filt(nz,[4500,11000] if cl!='h' else [900,4500],'band')*np.clip((k-.72)/.1,0,1)*np.clip((1-k)/.08,0,1)*(3.5 if cl!='t' else 1.5); x+=b
        out.append(x)
    y=np.concatenate(out); save(name,filt(y,[180,9500],'band'),gain)
suara([('p','E','E',.13,0,''),('l','a','a',.24,3,'n'),('w','o','i',.42,7,'')],250,'suara1')
suara([('g','a','a',.26,3,'s'),('p','o','o',.40,6,'l')],250,'suara2')
suara([('m','o','o',.20,2,''),('y','e','e',.36,8,'t')],260,'suara3')
suara([('s','a','a',.17,3,''),('y','u','u',.15,2,''),('n','a','a',.13,3,''),('j','a','a',.16,6,''),('t','u','u',.32,3,'h')],255,'suara4')
suara([('h','a','a',.16,6,''),('d','u','u',.42,1,'h')],270,'aduh')
suara([('h','e','e',.24,5,'')],265,'hei')
suara([('w','a','a',.7,9,'')],270,'waaa')
# ------------------------------------------------ hewan
def bleat():
    d=.95; t=tt(d); f=420*(1-.18*t/d)*(1+.055*np.sign(np.sin(2*np.pi*13*t))*np.clip(t*6,0,1)); ph=2*np.pi*np.cumsum(f)/SR; x=np.zeros(len(t))
    for h in range(1,22):
        fh=h*f; amp=1/(1+((fh-900)/220)**2)+.8/(1+((fh-1900)/300)**2)+.3/(1+((fh-3000)/400)**2); x+=np.sin(h*ph)*amp
    return x*(1+.5*np.sin(2*np.pi*13*t))*np.clip(t/.03,0,1)*np.clip((d-t)/.18,0,1)+.12*filt(rng.standard_normal(len(t)),[1500,5000],'band')*np.sin(np.pi*t/d)
save('kambing',bleat(),.75)
def moo():
    d=1.6; t=tt(d); f=130*(1+.16*np.sin(np.pi*np.clip(t/d*1.2,0,1)))-22*np.clip((t-1.1)*2,0,1); ph=2*np.pi*np.cumsum(f)/SR; x=np.zeros(len(t))
    for h in range(1,30):
        fh=h*f; o=np.clip(t/.5,0,1); F1=280+260*o; amp=1/(1+((fh-F1)/120)**2)+.45/(1+((fh-900)/200)**2)+.15/(1+((fh-2200)/300)**2); x+=np.sin(h*ph)*amp
    return x*np.clip(t/.15,0,1)*np.clip((d-t)/.4,0,1)
save('sapi',moo(),.8)
def quack():
    y=np.zeros(int(.9*SR))
    for s,v in ((0,1),(.2,.9),(.38,.8),(.62,.7)):
        d=.13; t=tt(d); f=310*(1-.25*t/d); ph=2*np.pi*np.cumsum(f)/SR; x=np.zeros(len(t))
        for h in range(1,20): fh=h*f; x+=np.sin(h*ph)*(1/(1+((fh-1150)/200)**2)+.7/(1+((fh-2400)/300)**2))
        x*=np.clip(t/.012,0,1)*np.clip((d-t)/.04,0,1)*v; i=int(s*SR); y[i:i+len(x)]+=x
    return y
save('bebek',quack(),.65)
# ------------------------------------------------ kejadian
def horn(fs,segs,tot):
    y=np.zeros(int(tot*SR))
    for s,d in segs:
        t=tt(d); x=sum(np.sign(np.sin(2*np.pi*f*t))*.4+np.sin(2*np.pi*f*t)+.5*np.sin(4*np.pi*f*t) for f in fs)*np.clip(t/.008,0,1)*np.clip((d-t)/.02,0,1); i=int(s*SR); y[i:i+len(x)]+=x
    return filt(y,[300,4500],'band')
save('tintin',horn([415,523],[(0,.1),(.16,.28)],.5),.6)
t=tt(1.0); n=rng.standard_normal(len(t)); metal=sum(np.sin(2*np.pi*f*t+i)*np.exp(-t*(7+i)) for i,f in enumerate((187,311,466,739,1187,1730))); save('tabrak',metal*.7+filt(n,[200,5000],'band')*np.exp(-t*13)*2.2+np.sin(2*np.pi*58*t)*np.exp(-t*12)*2.2,.95)
t=tt(3.2); n=rng.standard_normal(len(t)); r=filt(n,150)*6+filt(rng.standard_normal(len(t)),[150,900],'band')*.8; hits=np.zeros(len(t))
for k in range(16):
    i=int(rng.uniform(.1,2.7)*SR); q=tt(.3); w=(np.sin(2*np.pi*rng.uniform(55,110)*q)+.6*filt(rng.standard_normal(len(q)),700))*np.exp(-q*16)*rng.uniform(.8,2); hits[i:i+len(w)]+=w[:len(t)-i]
save('longsor',(r*np.clip(t/.4,0,1)+hits*2)*np.clip((3.2-t)/1.2,0,1),.9)
def crunch():
    y=np.zeros(int(.5*SR))
    for s in (0,.09,.17,.3,.38): q=tt(.07); w=filt(rng.standard_normal(len(q)),[900,6500],'band')*np.exp(-q*60)*(1+np.sign(np.sin(2*np.pi*70*q))); i=int(s*SR); y[i:i+len(w)]+=w
    return y
save('kriuk',crunch(),.7)
t=tt(.35); c=np.zeros(len(t))
for s in (0,.018,.05,.08): i=int(s*SR); q=t[:len(t)-i]; c[i:]+=filt(rng.standard_normal(len(q)),[2500,11000],'band')*np.exp(-q*110)
save('retak',c+.5*filt(rng.standard_normal(len(t)),[300,1800],'band')*np.exp(-np.abs(t-.07)*40),.75)
def cheer():
    d=3.2; t=tt(d); y=np.zeros((len(t),2))
    for k in range(26):
        f0=rng.uniform(210,520); st=rng.uniform(0,.5); q=np.clip(t-st,0,None); f=f0*(1+.25*np.sin(np.pi*np.clip(q/1.4,0,1)))*(1+.02*np.sin(2*np.pi*rng.uniform(4,7)*t)); ph=2*np.pi*np.cumsum(f)/SR; x=np.zeros(len(t)); F=VOK['e' if k%3 else 'o']
        for h in range(1,12): fh=h*f; x+=np.sin(h*ph)*(1/(1+((fh-F[0]*1.2)/170)**2)+.6/(1+((fh-F[1])/240)**2))
        x*=np.clip(q/.2,0,1)*np.exp(-np.clip(q-rng.uniform(.8,1.8),0,None)*2.2); p=rng.uniform(0,1); y[:,0]+=x*p; y[:,1]+=x*(1-p)
    for k in range(150):
        i=int((abs(rng.normal(0,.35))*d+.15)*SR)%(len(t)-3000); q=tt(.05); w=filt(rng.standard_normal(len(q)),[900,5500],'band')*np.exp(-q*95)*rng.uniform(1,3.2); p=rng.uniform(0,1); y[i:i+len(w),0]+=w*p; y[i:i+len(w),1]+=w*(1-p)
    return rev(y,.3,1.0,False)
save('sorak',cheer(),.8)
t=tt(.5); k=t/.5; w=rng.standard_normal(len(t)); y=np.zeros(len(t))
for i in range(12): y+=filt(w,[300+i*220,520+i*260],'band')*np.exp(-((k-(i/12))/.13)**2)
save('wus',y*np.sin(np.pi*k),.6)
# hujan putar ulang
def rain():
    d=5.0; n=int(d*SR); y=np.zeros((n,2))
    for c in(0,1):
        w=np.random.default_rng(50+c).standard_normal(n+SR); a=filt(w,[900,9000],'band')*.5+filt(w,[250,900],'band')*.35; f=a[SR//2:SR//2+n].copy(); L_=SR//2; r=np.linspace(0,1,L_); f[:L_]=f[:L_]*np.sqrt(r)+a[SR//2+n:SR//2+n+L_]*np.sqrt(1-r); y[:,c]=f
    for k in range(420):
        i=rng.integers(0,n); q=tt(.03); fz=rng.uniform(1500,5200); w=np.sin(2*np.pi*fz*q*(1+q*6))*np.exp(-q*170)*rng.uniform(.3,1.1); idx=(i+np.arange(len(w)))%n; p=rng.uniform(0,1); np.add.at(y,(idx,0),w*p); np.add.at(y,(idx,1),w*(1-p))
    return y
save('hujan',rain(),.6)
t=tt(2.6); g=filt(rng.standard_normal(len(t)),180)*(np.exp(-t*1.5)*np.clip(t/.05,0,1))*(1+.8*np.sin(2*np.pi*3.1*t+1)*np.exp(-t)); save('guntur',g+.2*filt(rng.standard_normal(len(t)),[200,1200],'band')*np.exp(-t*5),.85)
t=tt(.6); save('terbeli',(np.where(t<.09,np.sin(2*np.pi*784*t),np.where(t<.18,np.sin(2*np.pi*988*t),np.sin(2*np.pi*1568*t)))*np.exp(-np.maximum(t-.18,0)*7)),.45)
