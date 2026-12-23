import numpy as np, subprocess, os
from scipy.signal import butter, sosfilt, fftconvolve
SR=44100; OUT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/'+'assets/audio/'; rng=np.random.default_rng(3)
N={'C':0,'D':2,'E':4,'F':5,'G':7,'A':9,'B':11}
def m(n):
    k=N[n[0]]; i=1
    if n[1]=='#': k+=1;i=2
    elif n[1]=='b': k-=1;i=2
    return k+12*(int(n[i:])+1)
hz=lambda x:440*2**((x-69)/12)
def filt(x,f,k='low',o=2): return sosfilt(butter(o,np.array(f)/(SR/2),k,output='sos'),x)
def env(n,a,r):
    e=np.ones(n); A=max(1,min(n,int(a*SR))); R=max(1,min(n,int(r*SR))); e[:A]=np.linspace(0,1,A); e[-R:]*=np.linspace(1,0,R)**1.5; return e
def suling(f,d,v=1):
    n=int((d+.06)*SR); t=np.arange(n)/SR; vib=.006*np.sin(2*np.pi*5.6*t)*np.clip((t-.12)*5,0,1); bend=-.035*np.exp(-t*38)
    ph=2*np.pi*np.cumsum(f*(1+vib+bend))/SR; x=np.sin(ph)+.28*np.sin(2*ph+.4)+.10*np.sin(3*ph); br=filt(rng.standard_normal(n),[f*.9,min(f*3,16000)],'band')*.16
    return (x+br*(1+2*np.exp(-t*30)))*env(n,.022,.07)*.34*v
def organ(f,d,v=1):
    n=int((d+.03)*SR); t=np.arange(n)/SR; x=sum(a*np.sin(2*np.pi*f*h*t*(1+.0007*i)) for i,(h,a) in enumerate([(1,1),(2,.6),(3,.4),(4,.25),(6,.15)])); x*=1+.12*np.sin(2*np.pi*6.4*t)
    return x*env(n,.006,.04)*.15*v
def pluck(f,d,v=1,br=.5,dec=.996):
    n=int(max(d,.5)*SR); p=int(SR/f); b=rng.uniform(-1,1,p); b=np.convolve(np.r_[b,b],[br/2+.25,.5-br/2+.0,.25],'same')[:p]; y=np.zeros(n); L=n//p+1
    cur=b.copy()
    for i in range(L):
        s=i*p; e=min(n,s+p); y[s:e]=cur[:e-s]; cur=dec*(.5*cur+.5*np.roll(cur,1))
    return y*env(n,.001,.12)*.5*v
def bass(f,d,v=1):
    n=int((d+.03)*SR); t=np.arange(n)/SR; x=np.sin(2*np.pi*f*t)+.5*np.sin(4*np.pi*f*t)*np.exp(-t*6)+.25*np.sign(np.sin(2*np.pi*f*t))*np.exp(-t*9)
    return filt(x,900)*env(n,.004,.05)*.55*v
def bell(f,d=1.4,v=1):
    n=int(d*SR); t=np.arange(n)/SR; return sum(a*np.sin(2*np.pi*f*r*t)*np.exp(-t*k) for r,a,k in ((1,1,3),(2.76,.45,6),(5.4,.2,11),(1.004,.6,3)))*env(n,.001,.05)*.22*v
def brass(f,d,v=1):
    n=int((d+.05)*SR); t=np.arange(n)/SR; x=sum(np.sin(2*np.pi*f*h*t+np.sin(2*np.pi*5*t)*.05*h)/h for h in range(1,12)); e=np.minimum(t/.03,1); return filt(x,3200)*e*env(n,.01,.06)*.22*v
def dut(v=1,f0=150,f1=68,d=.32):
    n=int(d*SR); t=np.arange(n)/SR; return np.sin(2*np.pi*(f1*t+(f0-f1)*(1-np.exp(-t*22))/22))*np.exp(-t*9)*.85*v
def dang(v=1):
    n=int(.3*SR); t=np.arange(n)/SR; f=190+70*np.exp(-t*30); return (np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*12)+.25*rng.standard_normal(n)*np.exp(-t*90))*.6*v
def tak(v=1,f=620):
    n=int(.12*SR); t=np.arange(n)/SR; return (np.sin(2*np.pi*f*t)*np.exp(-t*50)*.6+filt(rng.standard_normal(n),[900,6000],'band')*np.exp(-t*70)*.9)*.55*v
def hat(v=1,d=.05):
    n=int(d*2.5*SR); t=np.arange(n)/SR; return filt(rng.standard_normal(n),7000,'high')*np.exp(-t/d*2.2)*.28*v
def tamb(v=1): 
    n=int(.13*SR); t=np.arange(n)/SR; return filt(rng.standard_normal(n),[5000,12000],'band')*(np.exp(-t*34)+.5*np.exp(-np.abs(t-.03)*90))*.35*v
def crash(v=1):
    n=int(1.6*SR); t=np.arange(n)/SR; return filt(rng.standard_normal(n),4000,'high')*np.exp(-t*2.6)*.35*v
class Tr:
    def __init__(s,sec): s.n=int(sec*SR); s.b=np.zeros((s.n,2))
    def add(s,x,t,pan=0,g=1):
        i=int(t*SR); idx=(i+np.arange(len(x)))%s.n; l=np.cos((pan+1)*np.pi/4); r=np.sin((pan+1)*np.pi/4); np.add.at(s.b,(idx,0),x*l*g*1.2); np.add.at(s.b,(idx,1),x*r*g*1.2)
def rev(b,wet=.16,d=1.1,loop=True):
    n=int(d*SR); t=np.arange(n)/SR; o=b.copy()
    for c in(0,1):
        ir=filt(np.random.default_rng(c).standard_normal(n)*np.exp(-t*5.5),5200); ir/=np.sqrt((ir**2).sum()); w=fftconvolve(b[:,c],ir)
        if loop: w[:len(w)-len(b)]+=w[len(b):]; 
        o[:,c]+=wet*w[:len(b)]
    return o
def save(name,b,peak=.85,q=5):
    if b.ndim==1: b=b[:,None]
    b=np.tanh(b/np.abs(b).max()*1.25)/np.tanh(1.25)*peak
    ch=b.shape[1]; p=subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac',str(ch),'-i','-','-c:a','libvorbis','-q:a',str(q),OUT+name+'.ogg'],input=b.astype('<f4').tobytes()); assert p.returncode==0; print(name,round(len(b)/SR,2))
CH={'Dm':['D3','F3','A3'],'Gm':['G3','Bb3','D4'],'Bb':['Bb2','D3','F3'],'C':['C3','E3','G3'],'A':['A2','C#3','E3'],'F':['F3','A3','C4'],'G':['G3','B3','D4'],'Am':['A3','C4','E4'],'Cj':['C4','E4','G4'],'Fj':['F4','A4','C5'],'Gj':['G3','B3','D4'],'Amj':['A3','C4','E4']}
A="D5 2,F5 1,A5 3,G5 1,F5 1|E5 1,F5 1,D5 4,r 2|G5 2,A5 1,Bb5 3,A5 1,G5 1|A5 4,F5 2,r 2|D6 2,C6 1,Bb5 3,A5 1,G5 1|C6 2,Bb5 1,G5 3,E5 2|A5 2,Bb5 1,A5 1,G5 1,F5 1,E5 2|C#5 1,E5 1,A5 4,r 2"
B="F5 1,F5 1,D5 1,F5 1,Bb5 2,A5 2|G5 1,G5 1,E5 1,G5 1,C6 2,Bb5 2|A5 3,F5 1,D5 2,F5 1,G5 1|A5 6,r 2|Bb5 2,A5 1,G5 1,Bb5 2,D6 2|A5 2,G5 1,F5 1,A5 2,D5 2|E5 1,F5 1,G5 1,E5 1,C#5 2,E5 2|D5 5,r 3"
cA='Dm Dm Gm Dm Bb C A A'.split(); cB='Bb C Dm Dm Gm Dm A Dm'.split()
def mel(s,bar0,e8,tr,inst,pan=0,g=1,tp=0,oc=0):
    t=bar0*8*e8
    for bar in s.split('|'):
        for x in bar.split(','):
            n,d=x.split(); d=int(d)
            if n!='r': tr.add(inst(hz(m(n)+tp+oc),d*e8*.92),t,pan,g)
            t+=d*e8
def koplo(bpm,tp,rush=False):
    e8=30/bpm; bars=32; T=bars*8*e8; b=Tr(T); h=Tr(T); prog=cA+cA+cB+cB; s16=e8/2
    for i,c in enumerate(prog):
        t0=i*8*e8; r=m(CH[c][0])+tp; r=r-12 if r>45 else r
        for st,iv,d in ((0,0,1.6),(3,7,.8),(4,0,1.4),(6,7,.9),(7,12 if i%2 else 5,.8)): b.add(bass(hz(r+iv),d*e8),t0+st*e8,0,.95)
        for st in (1,3,5,7):
            for k,nn in enumerate(CH[c]): b.add(organ(hz(m(nn)+tp+12),.42*e8),t0+st*e8,-.35,.5)
        arp=[m(x)+tp+12 for x in CH[c]]; arp+= [arp[0]+12]
        for k in range(16): b.add(pluck(hz(arp[[0,2,1,3,2,1,3,2][k%8]]),.22,.5,dec=.985),t0+k*s16,.45,.42)
        # kendang dasar: dut . tak tak . dang dut .
        for st,f,v in ((0,dut,1),(2,tak,.8),(3,tak,.6),(4,dang,.8),(5,dut,.9),(6,tak,.8),(7,dang,.7)): b.add(f(v),t0+st*e8,0,.8)
        for k in range(8): b.add(hat(.9 if k%2 else .5),t0+k*e8,.2,.7)
        # lapisan panas
        pat='D.ttD.tdT.tdD.tt' if i%2==0 else 'D.tdT.tdDdTtdDTd'
        for k,ch in enumerate(pat):
            f={'D':(dut,1),'t':(tak,.6),'T':(tak,1),'d':(dang,.75)}.get(ch)
            if f: h.add(f[0](f[1]),t0+k*s16,.12,.8)
        for k in range(16): h.add(tamb(1 if k%4==2 else .45),t0+k*s16,-.3,.8)
        if i%8==0: h.add(crash(),t0,0,.7)
        for st,d in ((0,.8),(3,.8),(6,.5)) if i%2 else ((6,.5),(7,.5)):
            for nn in CH[c]: h.add(brass(hz(m(nn)+tp+12),d*e8),t0+st*e8,.25,.55)
        if i%4==3:
            for k in range(8): h.add(tak(.5+.06*k,500+60*k),t0+(8+k)*s16,.3,.8)
    ld=lambda f,d:organ(f,d,1.5)+.0
    mel(A,0,e8,b,suling,.05,1.15,tp); mel(A,8,e8,b,suling,.05,1.1,tp); mel(A,8,e8,b,lambda f,d:bell(f,.7),.35,.55,tp)
    mel(B,16,e8,b,ld,-.05,1.15,tp); mel(B,24,e8,b,suling,.05,1.15,tp); mel(B,24,e8,b,ld,-.3,.55,tp,-12)
    return rev(b.b,.13,.8),rev(h.b,.1,.6)
b,h=koplo(140,0); k=np.abs(b).max(); 
def pair(n1,n2,b,h):
    g=np.abs(b).max(); save(n1,b,.8); save(n2,h,.62)
pair('jalan_dasar','jalan_panas',b,h)
b,h=koplo(164,2,True); save('ngebut',b/np.abs(b).max()+.62*h/np.abs(h).max(),.85)
# kebun
e8=30/92; T=16*8*e8; L=Tr(T); pr='Cj Amj Fj Gj Cj Amj Fj Gj Fj Gj Cj Amj Fj Gj Cj Gj'.split()
for i,c in enumerate(pr):
    t0=i*8*e8; r=m(CH[c][0])-12; r=r-12 if r>50 else r
    L.add(bass(hz(r),e8*3),t0,0,.6); L.add(bass(hz(r+7),e8*2.5),t0+4*e8,0,.5)
    ns=[m(x)+12 if m(x)<60 else m(x) for x in CH[c]]; ns.append(ns[0]+12)
    for k in range(16):
        if k%4!=0: L.add(pluck(hz(ns[(k*3)%4]),.4,.6,dec=.99),t0+k*e8/2+(.012 if k%2 else 0),-.35 if k%2 else .35,.6)
    for q in (2,6):
        for j,nn in enumerate(ns): L.add(pluck(hz(nn),.7,.6),t0+q*e8+j*.012,0,.5)
    for st,f,v in ((0,dut,.5),(3,tak,.25),(4,dut,.35),(6,tak,.35),(7,tak,.2)): L.add(f(v),t0+st*e8,0,.6)
M1="E5 3,G5 1,C6 4|B5 1,A5 3,E5 4|A5 2,C6 2,A5 2,F5 2|G5 6,r 2|E5 3,G5 1,C6 3,D6 1|E6 4,C6 4|A5 2,C6 1,B5 1,A5 2,F5 2|D5 2,G5 4,r 2"
M2="A5 3,C6 1,F5 4|B5 3,D6 1,G5 4|G5 2,E5 2,G5 2,C6 2|A5 6,r 2|F5 2,A5 2,C6 4|B5 2,A5 2,G5 2,D5 2|E5 2,D5 2,C5 4|r 8"
mel(M1,0,e8,L,suling,0,.9); mel(M2,8,e8,L,suling,0,.9); mel(M2,8,e8,L,lambda f,d:bell(f,1.2),.4,.35)
save('kebun',rev(L.b,.25,1.4),.7)
def jing(seq,bpm,inst,T,extra=None):
    J=Tr(T); e=30/bpm; t=0
    for n,d in seq:
        if n!='r':
            for x in n.split('+'):
                for f,g,p in inst: J.add(f(hz(m(x)),d*e*.95),t,p,g)
        t+=d*e
    if extra: extra(J,e)
    return rev(J.b,.22,1.2,False)
def ex(J,e):
    for k,(f,v) in enumerate([(dut,1),(tak,.7),(tak,.7),(dang,.9),(dut,1),(tak,.7),(dut,1),(tak,.7),(dut,1),(tak,.8),(tak,.8),(dang,1),(dut,1.1)]): J.add(f(v),k*e,0,.9)
    J.add(crash(),12*e,0,1)
save('menang',jing([('G4+B4+D5',1),('G4+B4+D5',1),('G4+B4+D5',1),('C5+E5+G5',3),('A4+C5+F5',2),('B4+D5+G5',2),('B4+D5+G5',1),('D5+G5+B5',1),('E5+G5+C6',8)],150,[(brass,.8,-.1),(lambda f,d:bell(f*2,1.2),.4,.4),(organ,.6,-.4)],6,ex),.85)
save('gagal',jing([('E5',3),('Eb5',3),('D5',3),('Db5',9),('r',1)],150,[(brass,1,0),(suling,.5,.2)],5.2,lambda J,e:[J.add(bass(hz(36-i)),i*3*e) for i in range(0)] or J.add(dut(1),9*e)),.8)
# ---------- SFX
def tt(d): return np.arange(int(d*SR))/SR
t=tt(2.0); f=44; x=sum(np.sin(2*np.pi*f*k*t+ (k*k)%5)/k**.75*(1.4 if k%2==0 else 1) for k in range(1,26)); am=1+.35*np.sin(2*np.pi*22*t); ns=np.tile(filt(rng.standard_normal(SR),[200,1800],'band'),2)[:len(t)]; save('mesin',filt(x*am,1500)+.35*ns*am,.7)
def telo():
    y=np.zeros(int(1.75*SR)); 
    for n,s,d in (('E4',0,.17),('A4',.18,.17),('C#5',.36,.17),('E5',.54,.3),('C#5',.88,.17),('A4',1.06,.17),('E5',1.24,.42)):
        T=tt(d); fz=hz(m(n)); w=sum(np.sin(2*np.pi*fz*h*T)/h**.8*(1 if h<9 else .5) for h in range(1,14))+.6*sum(np.sin(2*np.pi*fz*1.26*h*T)/h for h in range(1,9)); w*=env(len(T),.012,.03); i=int(s*SR); y[i:i+len(w)]+=w
    return filt(y,[250,5200],'band')
save('telolet',telo(),.8)
t=tt(1.5); fm=1180+40*np.sin(2*np.pi*2*t); sq=np.sin(2*np.pi*np.cumsum(fm)/SR)+.5*np.sin(2*np.pi*np.cumsum(fm*1.52)/SR); save('decit',filt(sq*(.6+.4*np.sin(2*np.pi*36*t))+.8*filt(rng.standard_normal(len(t)),[900,3500],'band'),[500,6000],'band'),.5)
t=tt(.35); save('buk',np.sin(2*np.pi*(60*t+3*(1-np.exp(-t*30))))*np.exp(-t*14)+.5*filt(rng.standard_normal(len(t)),900)*np.exp(-t*30),.85)
t=tt(.3); save('peti',(np.sin(2*np.pi*210*t)+.7*np.sin(2*np.pi*347*t))*np.exp(-t*32)+.8*filt(rng.standard_normal(len(t)),[400,3500],'band')*np.exp(-t*38),.75)
t=tt(.5); save('penyok',filt(rng.standard_normal(len(t)),[250,2600],'band')*(np.exp(-t*18)+.5*np.exp(-np.abs(t-.09)*50))*(1+.6*np.sin(2*np.pi*31*t)),.8)
t=tt(.3); c=filt(rng.standard_normal(len(t)),[900,7000],'band'); save('tepuk',c*np.exp(-t*45)+np.sin(2*np.pi*170*t)*np.exp(-t*35)*.8,.95)
def monyet():
    y=np.zeros(int(1.1*SR))
    for i,(s,f0,f1,d) in enumerate([(0,520,820,.13),(.17,560,900,.13),(.34,640,1050,.13),(.5,900,1500,.22),(.75,1400,900,.28)]):
        T=tt(d); f=np.linspace(f0,f1,len(T)); p=2*np.pi*np.cumsum(f)/SR; w=(np.sin(p)+.6*np.sin(2*p)+.4*np.sin(3*p)+.3*rng.standard_normal(len(T)))*env(len(T),.02,.05); k=int(s*SR); y[k:k+len(w)]+=w
    return filt(y,[400,5000],'band')
save('monyet',monyet(),.7)
def ayam(seq,tot):
    y=np.zeros(int(tot*SR))
    for s,f0,f1,d,v in seq:
        T=tt(d); f=f0+(f1-f0)*np.sin(np.pi*np.minimum(T/d*.8,1)); p=2*np.pi*np.cumsum(f)/SR; w=sum(np.sin(k*p)/k**.6 for k in range(1,9))*env(len(T),.01,.04)*(1+.4*rng.standard_normal(len(T)))*v; k=int(s*SR); y[k:k+len(w)]+=w
    return filt(y,[450,5500],'band')
save('ayam',ayam([(0,480,560,.07,.6),(.16,480,560,.07,.6),(.32,500,600,.08,.7),(.46,560,1050,.32,1)],.9),.7)
save('kokok',ayam([(0,620,760,.2,.8),(.24,720,900,.18,.9),(.46,820,1120,.42,1),(.9,1050,640,.75,1)],1.8),.6)
t=tt(.7); save('koin',np.where(t<.08,np.sin(2*np.pi*988*t),np.sin(2*np.pi*1319*t))*np.exp(-np.maximum(t-.08,0)*6)+.3*np.sin(2*np.pi*2638*t)*np.exp(-t*9),.5)
t=tt(.09); save('klik',np.sin(2*np.pi*760*t)*np.exp(-t*60)+.3*np.sin(2*np.pi*1520*t)*np.exp(-t*90),.45)
t=tt(.45); save('jatuh',np.sin(2*np.pi*np.cumsum(np.linspace(900,220,len(t)))/SR)*env(len(t),.01,.15),.45)
t=tt(.3); save('hop',np.sin(2*np.pi*np.cumsum(np.linspace(260,720,len(t)))/SR)*env(len(t),.01,.12),.45)
t=tt(.4); save('beep',np.sin(2*np.pi*880*t)*env(len(t),.005,.2),.4)
# jangkrik loop
t=tt(4.0); y=np.zeros((len(t),2))
for c,fz,rt,ph in ((0,4300,2.0,0),(1,4650,2.5,.4),(0,3900,1.5,.7),(1,5100,3.0,.2)):
    g=((t*rt+ph)%1<.45)*(.5+.5*np.sin(2*np.pi*rt*20*t))*np.sin(np.pi*np.clip(((t*rt+ph)%1)/.45,0,1)); y[:,c]+=np.sin(2*np.pi*fz*t)*g; y[:,1-c]+=.35*np.sin(2*np.pi*fz*t)*g
w=np.tile(filt(rng.standard_normal(SR*2),500),2)[:len(t)]; save('jangkrik',y*.5+w[:,None]*.8,.3)
