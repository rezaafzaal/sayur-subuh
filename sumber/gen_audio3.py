import os
# Suara dan lagu tambahan versi 2. Memakai alat musik dari gen_audio.py dan suara formant dari gen_audio2.py
import re,sys
s1=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'gen_audio.py')).read(); exec(s1[:s1.index("b,h=koplo(140,0)")])
s2=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'gen_audio2.py')).read(); a=s2.index("VOK="); exec(s2[a:s2.index("suara([('p','E'")].replace("if c in 'lwynm'","if c in 'lwynmr'").replace("        x*=e; nz","        if c=='r': e*=np.where(t<.09,.55+.45*np.sin(2*np.pi*27*t),1)\n        x*=e; nz"))
def tt(d): return np.arange(int(d*SR))/SR
noise=lambda n:rng.standard_normal(n)
only=sys.argv[1:]
def want(k): return not only or k in only
if want('suara'):
    suara([('k','i','i',.15,3,''),('r','i','i',.36,8,'')],255,'aba1',.9)
    suara([('k','a','a',.15,3,''),('n','a','a',.40,8,'n')],255,'aba2',.9)
    suara([('l','o','o',.19,3,'n'),('j','a','a',.34,8,'t')],255,'aba3',.9)
    suara([('r','E','E',.50,7,'m')],260,'aba4',.9)
    suara([('g','a','a',.52,8,'s')],255,'aba5',.9)
    suara([('t','u','u',.19,3,'n'),('g','u','u',.44,7,'')],250,'suara5')
if want('efek'):
    # tali ditarik: serat berderit lalu hentak
    t=tt(.42); f=170+130*np.clip(t/.25,0,1); g=filt(noise(len(t)),[700,3200],'band')*(.5+.5*np.sign(np.sin(2*np.pi*np.cumsum(f)/SR)))*np.clip(t/.03,0,1)*np.exp(-np.clip(t-.24,0,9)*26); g+=1.6*np.sin(2*np.pi*(95*t))*np.exp(-np.abs(t-.26)*55)*(t>.2); save('tali',g,.75)
    # dongkrak: klik gerigi dua kali
    t=tt(.36); x=np.zeros(len(t))
    for q,v in((.02,1),(.10,.6),(.21,.9)): k=np.clip(t-q,0,9); on=(t>=q); x+=on*v*(np.sin(2*np.pi*1450*k)*np.exp(-k*70)+.7*np.sin(2*np.pi*2310*k)*np.exp(-k*95)+.8*filt(noise(len(t)),[1500,7000],'band')*np.exp(-k*130))
    x+=.5*np.sin(2*np.pi*150*t)*np.exp(-t*16); save('dongkrak',x,.75)
    # kunci pas berputar
    t=tt(.34); x=np.zeros(len(t))
    for i in range(7): q=.02+i*.038; k=np.clip(t-q,0,9); x+=(t>=q)*(.5+.08*i)*(np.sin(2*np.pi*(2600+i*60)*k)*np.exp(-k*140)+.8*filt(noise(len(t)),[2500,9000],'band')*np.exp(-k*200))
    save('kunci',x,.65)
    # palu ke mesin
    t=tt(.5); x=sum(a*np.sin(2*np.pi*f*t)*np.exp(-t*k) for f,a,k in((640,1,14),(1590,.7,20),(2730,.5,26),(4100,.3,34)))+1.2*filt(noise(len(t)),[800,6000],'band')*np.exp(-t*110)+np.sin(2*np.pi*120*t)*np.exp(-t*30); save('palu',x,.8)
    # klontang: beberapa logam jatuh
    t=tt(1.1); x=np.zeros(len(t)); r2=np.random.default_rng(8)
    for q in(0,.13,.24,.40,.52,.70): 
        k=np.clip(t-q,0,9); b0=r2.uniform(380,900); x+=(t>=q)*np.exp(-q*1.8)*(sum(a*np.sin(2*np.pi*b0*m_*k)*np.exp(-k*d_) for m_,a,d_ in((1,1,11),(2.31,.7,15),(3.87,.5,20)))+.8*filt(noise(len(t)),[900,7000],'band')*np.exp(-k*90))
    save('klontang',x,.8)
    # mesin dinyalakan: starter lalu menggerung
    t=tt(1.5); st=(t<.7); cr=np.sign(np.sin(2*np.pi*9*t))*.4+.6; x=filt(noise(len(t)),[300,2200],'band')*cr*st*1.1+np.sin(2*np.pi*70*t)*cr*st*.7
    f=np.interp(t,[0,.7,.95,1.5],[30,34,88,52]); ph=np.cumsum(f)/SR*2*np.pi; x+=filt(sum(np.sin(ph*k)/k**.7 for k in range(1,18)),1700)*np.clip((t-.68)/.08,0,1)*np.clip((1.5-t)/.3,0,1)*1.3; save('mesin_nyala',x,.8)
    # babi hutan: dengus rendah
    t=tt(.75); f=np.interp(t,[0,.12,.3,.45,.75],[95,140,90,150,80]); ph=2*np.pi*np.cumsum(f)/SR; x=np.sign(np.sin(ph))*(.6+.4*np.sin(2*np.pi*31*t)); e=np.interp(t,[0,.03,.26,.32,.37,.68,.75],[0,1,.8,.05,1,.6,0]); save('babi',(filt(x,[180,1500],'band')+.5*filt(noise(len(t)),[400,2500],'band'))*e,.8)
    # byur
    t=tt(1.2); x=filt(noise(len(t)),[250,5200],'band')*np.clip(t/.04,0,1)*np.exp(-t*3.6); x+=.7*filt(noise(len(t)),[2500,9000],'band')*np.clip(t/.10,0,1)*np.exp(-t*5.2); x+=.8*np.sin(2*np.pi*np.cumsum(90*np.exp(-t*5)+45)/SR)*np.exp(-t*7); save('byur',x,.8)
    # angin datang: siulan naik
    t=tt(1.6); f=np.interp(t,[0,1.0,1.6],[380,900,620]); y=noise(len(t)); a1=np.zeros(len(t)); 
    w=2*np.pi*np.cumsum(f)/SR; x=filt(y*np.cos(w),130)*np.cos(w)*2.4+.45*filt(y,[300,1500],'band'); save('angin_datang',x*np.interp(t,[0,.7,1.2,1.6],[0,1,.7,0]),.75)
    # klakson kereta
    t=tt(2.3); x=sum(np.sin(2*np.pi*f*t*(1+.0015*np.sin(2*np.pi*5*t)))*a+.45*np.sin(4*np.pi*f*t)*a+.2*np.sin(6*np.pi*f*t)*a for f,a in((311,1),(370,.9),(466,.8),(622,.35))); e=np.interp(t,[0,.06,.75,.85,.95,2.0,2.3],[0,1,1,.1,1,1,0]); save('kereta',np.tanh(x*.6)*e+.10*filt(noise(len(t)),[500,3000],'band')*e,.85)
    # bel palang: satu ketukan ning
    t=tt(.42); x=sum(a*np.sin(2*np.pi*f*t)*np.exp(-t*k) for f,a,k in((880,1,9),(1320,.5,12),(2210,.35,18),(3480,.2,26))); save('palang',x*np.clip(t/.002,0,1),.6)
    # peluit polisi
    t=tt(.9); f=2350+110*np.sign(np.sin(2*np.pi*34*t)); x=np.sin(2*np.pi*np.cumsum(f)/SR)+.25*filt(noise(len(t)),[1800,5000],'band'); e=np.interp(t,[0,.02,.22,.26,.32,.36,.85,.9],[0,1,1,0,0,1,1,0]); save('priwitan',x*e,.55)
    # letusan jauh: dentum panjang
    t=tt(3.2); x=1.5*np.sin(2*np.pi*np.cumsum(30+55*np.exp(-t*3.5))/SR)*np.exp(-t*1.7)+1.5*filt(noise(len(t)),220)*np.exp(-t*1.3)*3+.7*filt(noise(len(t)),[200,1800],'band')*np.exp(-t*4.5); save('letusan',x*np.clip(t/.01,0,1)*np.clip((3.2-t)/.5,0,1),.95)
    # desis bara
    t=tt(.8); x=filt(noise(len(t)),[3500,11000],'band')*np.exp(-t*5)*np.clip(t/.01,0,1)*(1+.5*np.sin(2*np.pi*19*t)); save('desis',x,.55)
    # siul batu jatuh
    t=tt(1.75); f=np.interp(t,[0,1.75],[1900,420])**1; x=np.sin(2*np.pi*np.cumsum(f)/SR)*.8+.35*filt(noise(len(t)),[800,4000],'band')*np.clip(t/1.2,0,1); save('siul',x*np.interp(t,[0,.25,1.55,1.75],[0,.5,1,0]),.6)
def ulang(x,ov):      # sambungan mulus untuk suara latar
    n=int(ov*SR); k=np.linspace(0,1,n)[:,None]; y=x[:-n].copy(); y[:n]=x[:n]*np.sqrt(k)+x[-n:]*np.sqrt(1-k); return y
def lebar(x,sd): r2=np.random.default_rng(sd); return x
if want('latar'):
    T=13.0; t=tt(T); st=lambda lo,hi:np.stack([filt(noise(len(t)),[lo,hi],'band') for _ in(0,1)],1)
    g=(.30+.70*np.clip(np.sin(2*np.pi*t/6.0-.6),0,1)**1.6)[:,None]; x=st(120,900)*g*1.4+st(900,5200)*(np.clip(np.sin(2*np.pi*t/6.0-1.15),0,1)**2.4)[:,None]*.8+st(2500,8000)*(np.clip(np.sin(2*np.pi*t/6.0-1.9),0,1)**3)[:,None]*.35; save('ombak',ulang(x,1.0),.55,4)
    g2=(.55+.30*np.sin(2*np.pi*t/5.1)+.15*np.sin(2*np.pi*t/2.3+1))[:,None]; f=520+190*np.sin(2*np.pi*t/4.3)+90*np.sin(2*np.pi*t/1.7); w=2*np.pi*np.cumsum(f)/SR; s_=filt(noise(len(t))*np.cos(w),110)*np.cos(w)*2.6; x=st(150,1100)*g2+s_[:,None]*g2*.9; save('angin',ulang(x,1.0),.55,4)
    x=np.stack([filt(noise(len(t)),95)*5 for _ in(0,1)],1)*(1+.45*np.sin(2*np.pi*t/3.1)*np.sin(2*np.pi*t/1.3))[:,None]+st(90,420)*.55*(1+.5*np.sin(2*np.pi*t/2.2))[:,None]; save('gemuruh',ulang(x,1.0),.7,4)
# ------------------------------------------------ dua lagu baru, masing-masing dua lapis yang sinkron
CH.update({'Em':['E3','G3','B3'],'D':['D3','F#3','A3'],'B':['B2','D#3','F#3'],'C3':['C3','E3','G3'],'F3':['F3','A3','C4']})
def lagu(bpm,prog,tema,gaya):
    e8=30/bpm; T=len(prog)*8*e8; b=Tr(T); h=Tr(T); s16=e8/2
    for i,c in enumerate(prog):
        t0=i*8*e8; r=m(CH[c][0]); r=r-12 if r>45 else r
        if gaya=='pantai':      # bas melompat, kocokan di ketukan lemah
            for st,iv,d in((0,0,1.7),(2,7,.8),(3,12,1.0),(5,7,.9),(6,0,.9),(7,5 if i%2 else 7,.8)): b.add(bass(hz(r+iv),d*e8),t0+st*e8,0,.95)
            for st in(1,3,5,7):
                for nn in CH[c]: b.add(organ(hz(m(nn)+12),.30*e8),t0+st*e8,-.35,.62); b.add(pluck(hz(m(nn)+24),.12,.5,dec=.97),t0+st*e8,.4,.30)
            for st,f,v in((0,dut,.95),(3,tak,.55),(4,dang,.75),(6,tak,.6),(7,tak,.45)): b.add(f(v),t0+st*e8,0,.8)
            arp=[m(x)+24 for x in CH[c]]+[m(CH[c][0])+36]
            for k in range(8): b.add(bell(hz(arp[[0,2,3,2,1,2,3,1][k]]),.5,.5),t0+k*e8,.35,.22)
        else:                   # tegang: bas menghentak tiap ketukan
            for st in range(8): b.add(bass(hz(r+(0 if st%4!=3 else 12)),.8*e8),t0+st*e8,0,.95 if st%2==0 else .7)
            for st in(0,3,6):
                for nn in CH[c]: b.add(organ(hz(m(nn)+12),.7*e8),t0+st*e8,-.3,.6)
            arp=[m(x)+12 for x in CH[c]]+[m(CH[c][0])+24]
            for k in range(16): b.add(pluck(hz(arp[[0,3,2,3,1,3,2,3][k%8]]),.18,.55,dec=.98),t0+k*s16,.45,.42)
            for st,f,v in((0,dut,1),(1,tak,.4),(2,tak,.8),(3,dut,.7),(4,dang,.9),(5,tak,.5),(6,dut,.9),(7,tak,.7)): b.add(f(v),t0+st*e8,0,.8)
        for k in range(8): b.add(hat(.9 if k%2 else .5),t0+k*e8,.2,.7)
        pat=('D.ttD.tdT.tdD.tt' if i%2==0 else 'D.tdT.tdDdTtdDTd') if gaya=='pantai' else ('DttdDtTdDttdTtTd' if i%2==0 else 'DtTdDtTdDDTtTTTd')
        for k,ch in enumerate(pat):
            f={'D':(dut,1),'t':(tak,.6),'T':(tak,1),'d':(dang,.75)}.get(ch)
            if f: h.add(f[0](f[1]),t0+k*s16,.12,.8)
        for k in range(16): h.add(tamb(1 if k%4==2 else .45),t0+k*s16,-.3,.8)
        if i%8==0: h.add(crash(),t0,0,.7)
        hit=((0,.8),(3,.8),(6,.5)) if i%2 else ((6,.5),(7,.5))
        if gaya!='pantai': hit=((0,.5),(1,.5),(3,1.2)) if i%2==0 else ((0,1.6),(4,.5),(5,.5),(6,.9))
        for st,d in hit:
            for nn in CH[c]: h.add(brass(hz(m(nn)+12),d*e8),t0+st*e8,.25,.55)
        if i%4==3:
            for k in range(8): h.add(tak(.5+.06*k,500+60*k),t0+(8+k)*s16,.3,.8)
    ld=lambda f,d:organ(f,d,1.5); br_=lambda f,d:brass(f,d,.9); A_,B_=tema
    if gaya=='pantai':
        mel(A_,0,e8,b,ld,.0,1.1); mel(A_,8,e8,b,suling,.05,1.15); mel(A_,8,e8,b,lambda f,d:bell(f,.7),.35,.5); mel(B_,16,e8,b,suling,.05,1.15); mel(B_,24,e8,b,ld,-.05,1.05); mel(B_,24,e8,b,lambda f,d:pluck(f,d,.8),.3,.6)
    else:
        mel(A_,0,e8,b,suling,.05,1.1); mel(A_,8,e8,b,br_,-.05,1.0,-12); mel(A_,8,e8,b,suling,.1,.7); mel(B_,16,e8,b,ld,-.05,1.15); mel(B_,24,e8,b,suling,.05,1.15); mel(B_,24,e8,b,br_,-.3,.6,-12)
    return rev(b.b,.14,.9),rev(h.b,.1,.6)
def dua(n1,n2,b,h): save(n1,b,.8); save(n2,h,.62)
if want('pantai'):
    A2="G5 2,E5 1,G5 2,A5 1,G5 2|E5 3,D5 1,C5 2,E5 2|A5 2,F5 1,A5 2,C6 1,A5 2|G5 4,r 1,G5 1,A5 1,B5 1|C6 2,B5 1,A5 1,G5 2,E5 2|A5 2,G5 1,E5 1,C5 2,E5 2|F5 1,G5 1,A5 2,C6 2,A5 2|B5 2,A5 1,G5 3,r 2"
    B2="C6 3,A5 1,F5 2,A5 2|B5 3,G5 1,D5 2,G5 2|B5 2,G5 1,E5 1,G5 2,B5 2|A5 2,C6 2,A5 2,E5 2|A5 1,C6 1,A5 1,F5 1,C6 2,A5 2|D6 2,B5 2,G5 2,A5 1,B5 1|C6 3,G5 1,E5 2,G5 2|C6 5,r 3"
    a_='C3 Am F3 G C3 Am F3 G'.split(); b_='F3 G Em Am F3 G C3 C3'.split(); dua('pantai_dasar','pantai_panas',*lagu(126,a_+a_+b_+b_,(A2,B2),'pantai'))
if want('rimba'):
    A3="E5 1,E5 1,G5 1,E5 1,B5 2,A5 1,G5 1|F#5 1,G5 1,E5 4,r 2|C6 2,B5 1,G5 1,E5 2,G5 2|A5 2,F#5 1,A5 1,D6 2,C6 1,A5 1|B5 3,G5 1,E5 2,G5 1,A5 1|B5 1,D6 1,B5 4,r 2|C6 1,B5 1,A5 1,G5 1,E5 2,C6 2|B5 2,A5 1,F#5 1,D#5 2,F#5 2"
    B3="A5 2,C6 1,A5 1,E6 2,C6 2|B5 2,G5 1,B5 1,E5 4|F#5 1,A5 1,B5 2,D#6 2,B5 2|E6 3,B5 1,G5 2,E5 2|C6 1,C6 1,A5 1,C6 1,E6 2,D6 2|C6 2,B5 1,G5 1,C6 2,E6 2|D#6 2,B5 1,A5 1,F#5 2,A5 2|B5 5,r 3"
    a_='Em Em C3 D Em Em C3 B'.split(); b_='Am Em B Em Am C3 B B'.split(); dua('rimba_dasar','rimba_panas',*lagu(148,a_+a_+b_+b_,(A3,B3),'tegang'))
