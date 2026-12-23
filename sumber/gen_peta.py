import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from pp import *
kp=lambda v:float(round(float(v),1))
ANGKOT,MOTOR,TRUK,BECAK=7,8,13,14

# ====================================================================== Tanjakan Jantungan
def tanjakan():
    J=Jalur(0.0)
    J.M('kebun').S(70).ke(-20,110).S(52).ke(16,95).S(62).M('punggung').ke(-18,110).S(84).ke(14,85).S(70).ke(-12,80).S(56).ke(8,90).S(48).ke(90,34).S(92).ke(180,36)
    J.M('balik').S(66).ke(204,85).S(66).ke(160,80).S(84).ke(182,90).M('jembatan').S(150).ke(164,95).S(56).ke(200,72).S(52).ke(180,80).S(26).ke(90,34).S(88).ke(0,36)
    J.M('turunan').S(62).ke(-22,90).S(70).ke(20,74).S(66).ke(-14,84).S(92).ke(18,62).S(58).ke(-8,62).S(50).ke(0,90).M('desa').S(200).M('akhir')
    p=Peta('tanjakan',J,seed=21); m=p.m; g0=m['jembatan']+96; g1=g0+9.0
    # puncak dan lembah bergantian; kontrol tinggi di setiap titik
    pk=[(0,112),(60,112)]; r=np.random.default_rng(5); puncak=[]; lok=[]; s=118
    while s<m['desa']-95:
        if not(g0-150<s<g1+95): lok.append(s)
        s+=r.uniform(118,150)
    turun=(112-46)/len(lok); dasar=112; lewat=False
    for i,a in enumerate(lok):
        if a>g0 and not lewat:      # ancang-ancang, bibir, celah, dan pendaratan
            d=dasar; lewat=True; pk+=[(g0-128,d-1.5),(g0-76,d-4.5),(g0-34,d-3.2),(g0,d+1.6),(g1,d+.2),(g1+38,d-5.0),(g1+84,d-6)]; dasar-=4
        atas=dasar+r.uniform(5,8); bawah=dasar-turun-r.uniform(.5,2); pk+=[(a,atas),(a+r.uniform(58,66),bawah)]; puncak.append(a); dasar-=turun
    pk+=[(m['desa'],44),(m['desa']+60,42),(m['akhir'],41)]; pk.sort()
    p.tinggi([a for a,_ in pk],[b for _,b in pk],[(a,9.2,r.uniform(2.2,2.9)) for a in puncak],halus=1.0)
    p.medan(bukit=10,dekat=60,jauh=170,sel=9,kecil=1.6,tepi=70,tepi_dari=430)
    # punggung gunung: tanah jatuh di kiri kanan jalan
    n=noise(14,63,3); desa=p.ss>m['desa']-30
    p.h-=(40-30*gaussian_filter(desa.astype(float),14))*sm(9,95,p.dist)*(1+.22*np.tanh(n)); p.h+=noise(24,64,3)*4*sm(20,70,p.dist)
    p.iris(5,15,celah=[(g0,g1)])
    gx,gz=p.at((g0+g1)/2,0); i=p.I(g0); T=p.R[i]; yg=float(p.Y[i])
    p.sungai([(gx-T[0]*L,gz-T[1]*L) for L in(-240,-120,-40,0,40,120,240)],[yg-34,yg-28,yg-19,yg-16,yg-19,yg-28,yg-36],lebar=(1.2,8.5),dasar=0,seed=88)
    kor=(p.dist<9)&(p.ss>g0-1.0)&(p.ss<g1+1.0); 
    p.pasar(); p.selesai_tinggi(); p.cat_dasar(batas_rimbun=.55,miring=(.95,1.35)); p.simpan_cat(warna=(.97,1.0,1.05))
    Zg=[(m['kebun'],m['desa'])]
    for q in np.arange(m['desa']+14,m['akhir']-92,13.5):
        for sg in(-1,1):
            x,z=p.at(q+p.rng.uniform(-2,2),sg*p.rng.uniform(10.2,11.6))
            if p.SL(x,z)<.6 and p.jauh(x,z,4.3): p.taruh('house',x,z,p.yaw(q)+(np.pi/2 if sg>0 else -np.pi/2),int(p.rng.integers(0,4)),r=4.6)
    for q,sg in((m['punggung']+30,1),(m['balik']+150,-1),(m['turunan']+260,1)):
        x,z=p.at(q,9.5*sg); p.taruh('house',x,z,p.yaw(q)+(np.pi/2 if sg>0 else -np.pi/2),9,r=4.5)
    cel=[(g0-14,g1+14)]
    p.lampu([14,60,m['punggung']+24,m['balik']+144,g0-30,g1+30,m['turunan']+254]+list(np.arange(m['desa']-6,m['akhir']-60,27)))
    p.pagar(batas=.0085,kecuali=cel,b=m['desa']); p.patok(kecuali=cel,b=m['desa'])
    # kebun sayur berbaris di lereng dekat jalan
    for a,b,k in((60,330,'kubis'),(m['punggung']+60,m['punggung']+330,'jagung'),(m['balik']+40,m['balik']+250,'kubis'),(m['turunan']+30,m['turunan']+240,'jagung'),(m['turunan']+330,m['desa']-10,'kubis')):
        for q in np.arange(a,b,1.15 if k=='kubis' else 1.0):
            for off in np.arange(7.6,19 if k=='kubis' else 17,1.5 if k=='kubis' else 1.6):
                for sg in(-1,1):
                    x,z=p.at(q,off*sg)
                    if abs(p.Dd(x,z)-off)<.7 and p.SL(x,z)<.95 and p.jauh(x,z,.4) and not(np.sin(q/17.0+sg)>.93): p.taruh(k,x,z,float(p.rng.uniform(0,6.28)),float(p.rng.uniform(.8,1.15)),dy=-.04)
    p.sebar('pine',240,8,60,1.1,1.3,Zg,.8,1.4,rdmin=6); p.sebar('pine',950,60,400,1.2,0,Zg,.9,1.7); p.sebar('tree',300,40,400,1.0,0,[(m['turunan'],m['akhir'])],1,1.6)
    p.sebar('rock',220,6.5,40,1.4,.9,Zg,.5,1.5,rdmin=4); p.sebar('rock',160,40,300,1.7,0,None,.8,2.8); p.sebar('bush',330,5.8,34,1.0,.5,None,.6,1.25); p.sebar('flower',420,5.4,16,.9,.3,None,.8,1.2); p.sebar('grass',4200,4.3,15,1.1,0,None,.7,1.35,12)
    for q,sg in((m['punggung']+190,1),(m['turunan']+130,-1)): x,z=p.at(q,sg*30); p.taruh('menara',x,z,0.,1.0)
    for q in np.arange(m['desa']+14,m['akhir']-66,16.0): i=p.I(q); p.props.setdefault('flag',[]).append([float(p.X[i]),float(p.Y[i]),float(p.Z[i]),p.yaw(q)])
    holes=p.lubang(np.r_[np.arange(180,g0-140,58),np.arange(g1+110,m['desa']-30,54)])
    cross=[p.seberang(m['punggung']+36,'ayam'),p.seberang(m['balik']+156,'ayam'),p.seberang(m['turunan']+264,'ayam'),p.seberang(m['desa']+30,'ayam',6.6),p.seberang(m['desa']+70,'warga',6.4)]
    pn=[a for a in puncak if a<m['desa']-30]
    p.simpan(holes=holes,cross=cross,monkeys=[p.kawanan(q) for q in(m['punggung']+250,m['balik']+60,m['turunan']+170,m['turunan']+420)],cows=[[kp(m['balik']+120),.6]],slides=[kp(m['punggung']+300)],
        zona=[[kp(m['punggung']),'PUNGGUNG BUKIT'],[kp(m['balik']),'KEBUN KUBIS'],[kp(g0-90),'JEMBATAN PUTUS'],[kp(m['turunan']),'TURUNAN REM BLONG'],[kp(m['desa']),'KAMPUNG BAWAH']],
        rambu=[[kp(a-46),'PUNCAK\nPELAN','e0a820'] for a in pn[1::2]]+[[kp(g0-112),'JEMBATAN PUTUS\nMIN 50 KM/JAM','d8483a',6.0],[kp(g0-58),'JANGAN\nNGEREM!','d8483a',6.0],[kp(m['turunan']+20),'AWAS\nREM PANAS','d8483a'],[kp(m['desa']-18),'KAMPUNG\nPELAN-PELAN','e0a820']]+[[km,'PASAR\n%s km'%str(round((p.mkS-km)/1000,1)).replace('.',','),'2f8f5e'] for km in(320,900,1500)],
        celah=[[kp(g0),kp(g1)]],lompat=[[kp(g0-100),kp(g1+2),15.8]],loncatan=[[kp(g0-6),kp(g1+30)]],gas=[[kp(g0-70),'JEMBATAN PUTUS, GAS!']],rem=True,
        lalin=[[60,kp(g0-150)],[kp(g1+130),kp(m['desa']-20)]],kendaraan=[TRUK,TRUK,TRUK,ANGKOT,MOTOR],ronda=kp(m['desa']+6),aspal=[[0,0],[kp(m['balik']),0],[kp(m['balik']+12),1],[kp(m['turunan']-12),1],[kp(m['turunan']),0]],langit=[1,0,0,0,0,0])
    p.gambar(extra=lambda d:[d.ellipse((p.at(a,0)[0]+508,p.at(a,0)[1]+508,p.at(a,0)[0]+516,p.at(a,0)[1]+516),outline=(255,0,0)) for a in pn])

# ====================================================================== Pesisir Angin
def pantai():
    J=Jalur(0.0)
    J.M('kebun').S(62).ke(56,44).S(36).ke(-22,44).S(30).M('nelayan').ke(46,48).S(40).ke(-66,40).S(60).ke(4,40).S(10).M('ombak1').S(92).ke(66,40).S(42).ke(-58,38).S(34).M('muara').S(62).ke(6,40).S(10)
    J.M('tanjung').ke(-66,40).S(56).ke(-4,34).S(14).ke(-84,32).S(48).ke(-134,34).S(44).ke(-62,36).S(40).ke(-140,34).S(40)
    J.M('ombak2').ke(-180,44).S(92).ke(-112,42).S(58).ke(-240,40).S(30).M('gumuk').S(36).ke(-150,42).S(30).M('laguna').S(56).ke(-108,42).S(48).ke(-238,42).S(44).ke(-182,50).M('ombak3').S(96).ke(-180,60)
    J.M('desa').S(188).M('akhir')
    p=Peta('pantai',J,seed=33,tex=('grass','pasir','rock','lush')); m=p.m
    m1=m['muara']+8; m2=m['laguna']+8; p.decks=[[m1,m1+46,'beton'],[m2,m2+36,'beton']]
    ob=[(m['ombak1']+6,m['ombak1']+88),(m['ombak2']+34,m['ombak2']+118),(m['ombak3']+2,m['ombak3']+90)]
    tj=m['tanjung']; r=np.random.default_rng(8)
    ks=[0,60,m['nelayan'],m['nelayan']+150,ob[0][0]-30,ob[0][0],ob[0][1],ob[0][1]+40,m1-24,m1,m1+46,m1+70,tj+30,tj+120,tj+230,tj+330,tj+400,ob[1][0]-20,ob[1][0],ob[1][1],ob[1][1]+40,m['gumuk'],m['gumuk']+60,m2-16,m2,m2+36,m2+60,ob[2][0]-20,ob[2][0],ob[2][1],ob[2][1]+36,m['akhir']]
    ys=[6,5.6,4.2,4.6,3.2,1.75,1.75,3.4,3.6,3.9,3.9,3.6,5,12,17,15,7,2.6,1.75,1.75,3.6,5,7.5,3.9,3.9,3.9,3.6,2.6,1.75,1.75,3.6,4.8]
    p.tinggi(ks,ys,[(m['nelayan']+70,9,1.1),(m['nelayan']+220,9,1.2),(m['gumuk']+30,9,1.6),(m['gumuk']+66,8.5,1.9),(m['gumuk']+104,9,1.6),(tj+150,10,1.6),(tj+262,10,1.7),(ob[1][1]+60,9,1.3)],halus=1.1)
    p.medan(bukit=9,dekat=24,jauh=110,sel=9,kecil=1.5,tepi=0)
    # daratan di kiri, laut di kanan
    laut=p.sgn>0; w=20+7*noise(22,71,2); w=np.clip(w,13,34)+46*sm(m['desa']+10,m['desa']+50,p.ss)
    for a,b in ob: k=np.exp(-(np.maximum(np.maximum(a-p.ss,p.ss-b),0)/26.0)**2); w=w*(1-k)+9.5*k
    k=sm(tj+60,tj+150,p.ss)*(1-sm(tj+320,tj+400,p.ss)); w=w*(1-k)+15*k       # tanjung: tebing
    turun=sm(0,1,(p.dist-6.5)/np.maximum(w-6.5,1)); pantai_h=p.hr*(1-turun)+(-.35)*turun; dalam=-.35-5.2*sm(0,46,p.dist-w)
    p.h=np.where(laut,np.where(p.dist<w,pantai_h,dalam)+noise(60,72,2)*.18*sm(8,14,p.dist),p.h)
    dar=~laut; tengah=sm(60,150,p.dist); p.h=np.where(dar,np.maximum(p.h,1.6)+tengah*(11+noise(8,73)*9),p.h)
    p.iris(5,13)
    for a,L in ((m1,46),(m2,36)):
        c=p.at(a+L/2,0); i=p.I(a+L/2); R=p.R[i]; p.sungai([(c[0]+R[0]*v,c[1]+R[1]*v) for v in(70,30,0,-34,-74,-104)],[-4.4,-3.4,-2.8,-2.4,-1.8,-.6],lebar=(L*.5-13,L*.5+2),dasar=0,seed=int(a))
    p.rd=np.where(p.h<.1,np.minimum(p.rd,4),p.rd)
    p.pasar(); p.selesai_tinggi(); p.cat_dasar(batas_rimbun=.45,miring=(.95,1.4))
    psr=np.maximum(np.where(laut,1-sm(-1.5,5.5,p.h-2.2-p.n1*.5)*(p.dist>4),0),1-sm(.8,2.3,p.h+p.n1*.4)); p.timpa(1,np.maximum(psr,np.where(laut&(p.dist<40),.92,0)*(p.slope<.7)))
    gm=np.exp(-((p.ss-m['gumuk']-66)/60)**2)*(p.dist<60); p.timpa(1,gm*1.3)
    p.larang=p.h<.5
    p.simpan_cat(warna=(.95,.94,.93),hangat=1.3)
    # peta kedalaman untuk warna air dan buih
    dl=np.clip((gaussian_filter(p.h,1.0)+6.0)/8.0,0,1); Image.fromarray((dl*255).astype(np.uint8)).save(OUT+'assets/peta/pantai_dalam.png')
    rng=p.rng
    def rumah(a,b,jr=13.5,sisi=(-1,)):
        for q in np.arange(a,b,jr):
            for sg in sisi:
                x,z=p.at(q+rng.uniform(-2,2),sg*rng.uniform(10.4,12.4))
                if p.SL(x,z)<.6 and p.H(x,z)>1.2 and p.jauh(x,z,4.4): p.taruh('house',x,z,p.yaw(q)+(np.pi/2 if sg>0 else -np.pi/2),int(rng.integers(0,4)),r=4.7)
    rumah(m['nelayan']+16,m['nelayan']+150); rumah(m['desa']+30,m['akhir']-92,13.5,(-1,1))
    for q,sg in((m['ombak1']-30,-1),(m['ombak2']-14,-1),(m['laguna']-40,-1)): x,z=p.at(q,9.6*sg); p.taruh('house',x,z,p.yaw(q)+(np.pi/2 if sg>0 else -np.pi/2),9,r=4.5)
    p.lampu([14,58]+list(np.arange(m['nelayan']+10,m['nelayan']+200,30))+[m['ombak1']-34,m1-10,m1+56,tj+40,m['ombak2']-18,m['laguna']-44,m2+46]+list(np.arange(m['desa']-6,m['akhir']-60,27)))
    jb=[(m1-8,m1+54),(m2-8,m2+44)]
    p.pagar(batas=.018,b=m['desa'],kecuali=jb+[(a-10,b+10) for a,b in ob]); 
    for q in np.arange(tj+70,tj+350,2.0):
        x,z=p.at(q,5.0)
        if p.jauh(x,z,.5) : p.taruh('rail',x,z,p.yaw(q),r=.6)
    p.patok(b=m['desa'],kecuali=jb)
    dr=lambda x,z:p.H(x,z)>1.3
    # pohon kelapa mengapit jalan, makin rapat di darat
    p.sebar('palm',230,7.5,34,.7,1.2,None,.8,1.3,cond=dr,rdmin=0); p.sebar('palm',420,34,240,.8,0,None,.9,1.5,cond=lambda x,z:p.H(x,z)>1.4,rdmin=0)
    p.sebar('pandan',170,7,40,.9,1.0,None,.7,1.3,cond=lambda x,z:p.H(x,z)>.9,rdmin=0); p.sebar('banana',70,9,50,.7,1.0,[(m['nelayan'],m['nelayan']+220),(m['desa'],m['akhir'])],.8,1.2,cond=dr,sisi=-1)
    p.sebar('tree',260,45,300,.9,0,None,.9,1.5,cond=lambda x,z:p.H(x,z)>5,rdmin=0); p.sebar('bush',260,6,40,.9,.5,None,.6,1.2,cond=dr,rdmin=0); p.sebar('flower',260,5.4,18,.7,.3,None,.8,1.2,cond=dr,rdmin=0); p.sebar('grass',3400,4.4,17,.9,0,None,.7,1.3,16,cond=lambda x,z:p.H(x,z)>2.0,rdmin=0)
    p.sebar('karang',90,9,60,2.5,1.4,None,.5,1.5,cond=lambda x,z:-1.6<p.H(x,z)<1.0,sisi=1,rdmin=0); p.sebar('karang',46,8,26,3,1.3,[(tj+60,tj+380)],.8,1.9,cond=lambda x,z:p.H(x,z)<6,sisi=1,rdmin=0); p.sebar('rock',60,7,50,1.4,1,None,.5,1.3,cond=dr,rdmin=0)
    p.sebar('perahu',26,10,26,.5,2.8,[(m['nelayan'],m['nelayan']+240),(m['ombak2']+130,m['gumuk']),(m['desa']-60,m['desa']+60)],.85,1.15,cond=lambda x,z:.25<p.H(x,z)<2.6,sisi=1,rdmin=0)
    p.sebar('payung',30,8,20,.5,1.6,[(m['nelayan']+150,m['ombak1']),(m['ombak1']+100,m['muara']-10),(m['laguna']+50,m['ombak3'])],.9,1.1,cond=lambda x,z:.5<p.H(x,z)<3.4,sisi=1,rdmin=0)
    for q in list(np.arange(tj+20,tj+400,16))+list(np.arange(m['gumuk']-20,m['gumuk']+150,18)):
        for sg in(-1,1):
            x,z=p.at(q,sg*6.6)
            if p.H(x,z)>1 and p.jauh(x,z,.4): p.taruh('kincir',x,z,p.yaw(q)+float(rng.uniform(-.5,.5)),float(rng.uniform(.8,1.1)),r=.4)
    for q in np.arange(m['desa']+14,m['akhir']-66,16.0): i=p.I(q); p.props.setdefault('flag',[]).append([float(p.X[i]),float(p.Y[i]),float(p.Z[i]),p.yaw(q)])
    holes=p.lubang(np.r_[np.arange(150,m1-40,64),np.arange(m1+90,m2-40,60),np.arange(m2+80,m['desa']-30,60)])
    psr=[(m['nelayan']+236,m['nelayan']+262),(m['gumuk']+14,m['gumuk']+44),(m['gumuk']+80,m['gumuk']+110),(m['ombak2']+214,m['ombak2']+246),(m['laguna']+70,m['laguna']+96)]
    cross=[p.seberang(m['nelayan']+60,'ayam'),p.seberang(m['nelayan']+130,'warga',6.4),p.seberang(m['ombak1']-36,'ayam'),p.seberang(m['ombak1']+120,'penyu',9,1),p.seberang(tj-20,'penyu',9,1),p.seberang(m['ombak2']+170,'penyu',9,1),p.seberang(m['laguna']+110,'penyu',9,1),p.seberang(m['desa']+34,'ayam',6.6),p.seberang(m['desa']+72,'warga',6.4)]
    for c in cross:
        if c['kind']=='penyu': c['a'],c['b']=c['b'],c['a']       # penyu naik dari laut
    p.simpan(guncang=2.4,holes=holes,cross=cross,monkeys=[p.kawanan(q) for q in(m['nelayan']+190,tj+90,m['gumuk']+10,m['laguna']-60)],cows=[],
        zona=[[kp(m['nelayan']),'KAMPUNG NELAYAN'],[kp(m['ombak1']),'PANTAI OMBAK'],[kp(m['muara']),'MUARA'],[kp(tj),'TANJUNG ANGIN'],[kp(m['ombak2']),'JALAN PASANG'],[kp(m['gumuk']),'GUMUK PASIR'],[kp(m['laguna']),'LAGUNA'],[kp(m['desa']),'PASAR PESISIR']],
        rambu=[[kp(a-26),'AWAS\nOMBAK','2f6fa8',6.0] for a,b in ob]+[[kp(q-70),'PENYU\nMENYEBERANG','2f8f5e',6.0] for q in(m['ombak1']+120,m['ombak2']+170)]+[[kp(tj+12),'ANGIN\nKENCANG','d8483a',6.0],[kp(m['gumuk']-22),'PASIR\nLICIN','e0a820',6.0],[kp(m['desa']-18),'KAMPUNG\nPELAN-PELAN','e0a820']]+[[km,'PASAR\n%s km'%str(round((p.mkS-km)/1000,1)).replace('.',','),'2f8f5e'] for km in(340,980,1560)],
        tanah=[[kp(a),kp(b),'pasir'] for a,b in psr],ombak=[[kp(a),kp(b),round(i*3.1,1)] for i,(a,b) in enumerate(ob)],bahaya=[[kp(a-2),'OMBAK'] for a,b in ob]+[[kp(q),'PENYU'] for q in(m['ombak1']+120,tj-20,m['ombak2']+170,m['laguna']+110)],
        angin=[[0,kp(tj),.8],[kp(tj),kp(tj+480),1.35],[kp(tj+480),kp(m['desa']),1.0]],laut=True,tanah_c='d9bd88',debu_jalan=[.42,'dcc592'],
        lalin=[[60,kp(m1-14)],[kp(m1+64),kp(ob[1][0]-20)],[kp(ob[1][1]+20),kp(m2-14)],[kp(m2+60),kp(m['desa']-20)]],kendaraan=[ANGKOT,MOTOR,MOTOR,BECAK],ronda=kp(m['desa']+6),langit=[.8,0,1,0,0,0])
    p.gambar(air=p.h<0,extra=lambda d:[d.line([(p.at(q,0)[0]+512,p.at(q,0)[1]+512) for q in np.arange(a,b,6)],fill=(255,60,60),width=5) for a,b in ob])

# ====================================================================== Rimba Lumpur
def rimba():
    J=Jalur(0.0)
    J.M('kebun').S(60).ke(30,52).S(30).ke(-26,48).S(34).ke(16,50).S(20).M('hutan').ke(-34,40).S(34).ke(24,38).S(32).ke(-18,46).S(46).ke(30,40).S(20).ke(-14,44).S(40).ke(8,50).S(24).M('sungai1').S(36).ke(-22,44).S(26).ke(56,34).S(24).ke(112,34).S(38).ke(76,34).S(28).ke(140,32).S(22)
    J.M('rawa').ke(192,40).S(34).ke(158,38).S(36).ke(206,38).S(36).ke(168,40).S(44).ke(198,42).S(26).M('sungai2').S(40).ke(208,40).S(30).ke(150,34).S(34).ke(100,32).S(28).ke(130,34).S(26).ke(62,32).S(26)
    J.M('goa').ke(-10,40).S(40).ke(24,40).S(38).ke(-24,40).S(46).ke(20,42).S(40).ke(-12,46).S(40).ke(0,70)
    J.M('desa').S(172).M('akhir')
    p=Peta('rimba',J,seed=47,tex=('grass','humus','rock','lush')); m=p.m; r=np.random.default_rng(9)
    c1=m['sungai1']+18; c2=m['sungai2']+18; f1,f2=40.,27.
    p.tinggi([0,60,m['hutan'],400,c1-60,c1-11,c1+11,c1+60,m['rawa'],m['rawa']+150,c2-60,c2-11,c2+11,c2+60,m['goa']-60,m['goa']+40,m['goa']+230,m['desa'],m['desa']+60,m['akhir']],
        [66,65.5,60,52,45,f1,f1,44,41,36,33,f2,f2,32,38,35,25,15,14.2,14],
        [(a,8.0,h) for a,h in((190,1.3),(345,1.5),(480,1.6),(575,1.4),(738,1.4),(880,1.6),(1030,1.3),(1125,1.5),(1225,1.3),(1400,1.6),(1505,1.7),(1660,1.5),(1748,1.7),(1860,1.6),(1955,1.4))],halus=1.0)
    p.medan(bukit=15,dekat=16,jauh=80,sel=13,kecil=2.2,tepi=80,tepi_dari=420)
    kn=noise(26,48,3); p.h+=(np.abs(kn)*5.5-1)*sm(9,30,p.dist)*(p.ss<m['desa']-20)
    p.iris(4.6,12)
    C1=np.array(p.at(c1,0)); C2=np.array(p.at(c2,0)); R1=p.R[p.I(c1)]; R2=p.R[p.I(c2)]
    D1=C1+R1*62+np.array([-26,4]); D2=C2-R2*56+np.array([10,0])
    # sungai 1 dari utara ke telaga, sungai 2 dari telaga ke kolam
    s1=[C1-R1*250+np.array([30,0]),C1-R1*170+np.array([-14,0]),C1-R1*95+np.array([18,0]),C1-R1*36,C1,C1+R1*30,D1]
    L1=float(np.hypot(*(np.diff(np.array(s1),axis=0).T)).sum())
    a1=p.sungai(s1,[f1+22,f1+14,f1+6,f1+1.2,f1+.42,f1-.4,f1-2.2],lebar=(4.6,17),dasar=1.1,seed=81)
    s2=[D1+np.array([-22,2]),D1+np.array([-70,12]),C2+R2*92+np.array([84,-6]),C2+R2*46+np.array([14,0]),C2+R2*22,C2,C2-R2*26,D2]
    a2=p.sungai(s2,[f1-2.2,f1-3.4,f2+5,f2+2.2,f2+1.0,f2+.42,f2-.4,f2-2.0],lebar=(4.6,17),dasar=1.1,seed=82)
    dan=[]
    for c,rr,y in((D1,25,f1-2.2),(D2,20,f2-2.0)):
        d=np.hypot(p.gx-c[0],p.gz-c[1])+noise(40,83,2)*2; p.h=np.where(p.dist>8,np.minimum(p.h,y-2.4+np.clip((d-rr*.55)/(rr*.45),0,None)**1.6*2.4),p.h); p.rd=np.minimum(p.rd,np.maximum(d-rr+6,0)); dan.append([round(float(c[0]),1),round(float(c[1]),1),rr+7.0,round(y,2)])
    p.pasar(); p.selesai_tinggi(tetap=(p.rd<11)); p.cat_dasar(rimbun=3,batas_rimbun=-.2,miring=(.95,1.5))
    dt=(p.ss<m['desa']-10); p.timpa(1,np.where(dt,(.55+.5*np.tanh(p.n1*1.6))*sm(7,12,p.dist)*(1-.55*sm(40,90,p.dist)),0)*(p.slope<1.1)); p.timpa(3,np.where(p.rd<13,.6,0)*(p.rd>7))
    p.simpan_cat(warna=(.92,.98,.92),hangat=.8)
    rng=p.rng; Zh=[(m['kebun']+40,m['desa']-10)]
    for q in np.arange(m['desa']+20,m['akhir']-92,13.5):
        for sg in(-1,1):
            x,z=p.at(q+rng.uniform(-2,2),sg*rng.uniform(10.2,11.8))
            if p.SL(x,z)<.7 and p.jauh(x,z,4.3): p.taruh('house',x,z,p.yaw(q)+(np.pi/2 if sg>0 else -np.pi/2),int(rng.integers(0,4)),r=4.6)
    for q,sg in((m['hutan']-40,1),(m['goa']+130,-1)): x,z=p.at(q,9.6*sg); p.taruh('house',x,z,p.yaw(q)+(np.pi/2 if sg>0 else -np.pi/2),9,r=4.5)
    p.lampu([14,58,m['hutan']-46,m['goa']+124]+list(np.arange(m['desa']-6,m['akhir']-60,27)))
    kering=lambda x,z:p.RD(x,z)>10
    p.sebar('jungle',330,7.4,38,1.1,2.3,Zh,.75,1.25,cond=kering); p.sebar('jungle',560,38,230,1.3,0,None,.9,1.5,cond=kering)
    p.sebar('tree',150,7.6,30,1.0,1.5,Zh,.9,1.5,cond=kering); p.sebar('bamboo',150,7.2,26,1.0,1.2,Zh,.9,1.4,cond=kering); p.sebar('banana',90,7.2,24,.9,1.0,Zh,.8,1.2,cond=kering); p.sebar('palm',40,8,60,.8,1.1,[(m['desa']-60,m['akhir'])],.85,1.2)
    p.sebar('pakis',1100,5.4,24,1.2,.35,Zh,.7,1.5); p.sebar('jamur',170,5.4,16,1.0,.3,Zh,.8,1.8); p.sebar('kayu',46,8,24,.8,1.8,Zh,.7,1.1); p.sebar('bush',420,5.6,28,1.1,.5,None,.7,1.4); p.sebar('rock',150,6.4,34,1.4,.9,Zh,.6,1.6,rdmin=2); p.sebar('grass',3600,4.2,14,1.1,0,None,.8,1.6,12)
    p.sebar('rock',46,5.5,60,3,.8,[(c1-50,c1+50),(c2-50,c2+50)],.5,1.2,cond=lambda x,z:p.RD(x,z)<8,rdmin=0)
    for q in np.arange(m['desa']+14,m['akhir']-66,16.0): i=p.I(q); p.props.setdefault('flag',[]).append([float(p.X[i]),float(p.Y[i]),float(p.Z[i]),p.yaw(q)])
    lum=[(285,308),(425,452),(770,796),(925,956),(1060,1090),(1165,1195),(1425,1452),(1550,1580),(1690,1722),(1800,1830),(1905,1930)]
    ai=[(c1-9,c1+9),(c2-9,c2+9)]
    rin=[[kp(q),o,1.7,.62,'pohon'] for q,o in((380,-2.2),(535,2.2),(702,-2.2),(842,2.2),(1008,-2.2),(1243,2.2),(1482,-2.2),(1640,2.2),(1766,-2.2),(1882,2.2))]
    holes=p.lubang([q for q in np.arange(110,m['desa']-20,33) if not any(a-8<q<b+8 for a,b in lum+ai) and not any(abs(q-t)<17 for t in(380,535,702,842,1008,1243,1482,1640,1766,1882))],r=(.95,1.6),d=(.17,.30))
    cross=[p.seberang(m['hutan']-46,'ayam'),p.seberang(500,'babi',11),p.seberang(815,'babi',11),p.seberang(1140,'babi',11),p.seberang(1600,'babi',11),p.seberang(1735,'babi',11),p.seberang(1850,'babi',11),p.seberang(m['desa']+34,'ayam',6.6),p.seberang(m['desa']+74,'warga',6.4)]
    p.simpan(holes=holes,cross=cross,monkeys=[p.kawanan(q) for q in(330,600,890,1100,1380,1665,1780)],cows=[],
        zona=[[kp(m['hutan']),'RIMBA'],[kp(m['sungai1']-10),'SUNGAI DERAS'],[kp(m['rawa']),'RAWA LUMPUR'],[kp(m['goa']),'LEMBAH BABI HUTAN'],[kp(m['desa']),'KAMPUNG TEPI HUTAN']],
        rambu=[[kp(a-24),'LUMPUR\nJANGAN BERHENTI','8a5a34',5.4] for a,b in lum[::3]]+[[kp(q-34),'SUNGAI\nDERAS','2f6fa8',5.4] for q in(c1,c2)]+[[kp(468),'AWAS\nBABI HUTAN','e8703a',5.4],[kp(1618),'AWAS\nBABI HUTAN','e8703a',5.4],[kp(m['desa']-18),'KAMPUNG\nPELAN-PELAN','e0a820']]+[[km,'PASAR\n%s km'%str(round((p.mkS-km)/1000,1)).replace('.',','),'2f8f5e',5.4] for km in(236,870,1535)],
        tanah=[[kp(a),kp(b),'lumpur'] for a,b in lum]+[[kp(a),kp(b),'air'] for a,b in ai],arus=[[kp(ai[0][0]),kp(ai[0][1]),1.0],[kp(ai[1][0]),kp(ai[1][1]),-1.0]],hanyut=[[kp(c1),1.0],[kp(c2),-1.0]],
        gas=[[kp(a-3),'LUMPUR, GAS TERUS'] for a,b in lum],bahaya=[[kp(a-3),'SUNGAI'] for a,b in ai],rintang=rin,
        rivers=[[q for q in a.round(2).tolist()] for a in(a1,a2)],terjun=[True,False],danau=dan,aspal=[[0,3],[kp(m['desa']-6),3],[kp(m['desa']+4),2]],tanah_c='6b4e35',debu=True,guncang=2.8,
        lalin=[[80,kp(c1-60)],[kp(c1+60),kp(c2-60)],[kp(c2+60),kp(m['desa']-20)]],kendaraan=[MOTOR],ronda=kp(m['desa']+6),langit=[1,0,0,0,0,0],jalur=[[0,kp(m['desa']),-.6]])
    p.gambar(air=(p.rd<4),extra=lambda d:[d.line([(p.at(q,0)[0]+512,p.at(q,0)[1]+512) for q in np.arange(a,b+4,4)],fill=(150,90,40),width=6) for a,b in lum])

# ====================================================================== Kota Subuh
def kota():
    J=Jalur(0.0)
    R=12.5
    J.M('kebun').S(62).ke(26,60).S(24).ke(0,60).S(40).M('gapura').S(66).A(R,90).S(58).A(R,-90).M('pasarbunga').S(150).A(R,-90).S(52).A(R,90)
    J.M('pecinan').S(196).A(R,90).S(66).A(R,90).M('banjir').S(118).A(R,-90).S(40).A(R,90).S(150).A(R,-90).M('stasiun').S(62).A(R,-90)
    J.S(210).A(R,90).S(44).A(R,-90).M('alun').S(120).A(R,90).S(50).A(R,-90)
    J.M('desa').S(150).M('akhir')
    p=Peta('kota',J,seed=53,tex=('grass','semen','rock','lush')); m=p.m; X0=100.0
    rs=[int(q) for q in p.SS if 190<q<p.L-60 and abs(p.X[p.I(q)]-X0)<1.0 and abs(p.T[p.I(q),0])>.98]; rs=[q for i,q in enumerate(rs) if i==0 or q-rs[i-1]>20]; print('rel di',rs)
    bj=(m['banjir']+12,m['banjir']+72); bc=sum(bj)/2; hump=m['stasiun']+172
    p.tinggi([0,55,130,m['gapura'],m['gapura']+50,p.L],[25,24.6,17,11.5,10,10],[(bc,24,-1.15),(hump,18.5,5.4)],halus=1.0); p.Y=np.asarray(p.Y)
    p.medan(bukit=9,dekat=120,jauh=300,sel=13,kecil=.8,tepi=60,tepi_dari=430)
    kt=(p.ss>m['gapura']+20)&(p.dist<110); a=sm(70,125,p.dist); datar=10.0; mk=(p.ss>m['gapura']+20); p.h=np.where(mk,datar*(1-a)+p.h*a,p.h)
    p.iris(4.7,11)
    zc=[float(p.Z[p.I(q)]) for q in rs]; za,zb=min(zc)-160,max(zc)+165; jl=np.hypot(0,zb-za)
    w=sm(3,9,np.abs(p.gx-X0)); inr=(p.gz>za-12)&(p.gz<zb+12); p.h=np.where(inr&(p.dist>4.5),10.0*(1-w)+p.h*w,p.h)
    p.pasar(); p.selesai_tinggi(); p.cat_dasar(tepi_jalan=1,rimbun=3,batas_rimbun=.45,miring=(1.0,1.5))
    dalam=(p.ss>m['gapura']+10)&(p.ss<p.L-60); p.timpa(1,np.where(dalam,1-sm(30,44,p.dist+p.n1*7),0)); p.timpa(1,np.where(p.dist<7.5,1,0)*(p.ss>m['gapura'])); p.timpa(0,np.where(dalam&(p.dist>9)&(p.n2>.62),.9,0)); p.timpa(2,np.where(inr,1-sm(2.4,3.6,np.abs(p.gx-X0)),0)*.7)
    p.simpan_cat(warna=(.93,.95,1.0),hangat=.5)
    rng=p.rng; lm=[m['pasarbunga']+80,m['pecinan']+158,m['stasiun']-122,m['alun']+66]; ph=[0.0,6.3,2.4,10.1]; L=[]
    for q in lm:
        l=48
        while l>24 and min(p.Dd(*p.at(q,sg*l)) for sg in(-1,1))<l-3: l-=2
        L.append(l)
    print('lampu merah',[(round(q),l) for q,l in zip(lm,L)])
    simp=lambda q,g=9.6:any(abs(q-a)<g for a in lm); rl=lambda q,g=8.6:any(abs(q-a)<g for a in rs)
    dgang=lambda x,z:any(abs((x-p.X[p.I(q)])*p.T[p.I(q),0]+(z-p.Z[p.I(q)])*p.T[p.I(q),1])<8.6 and abs((x-p.X[p.I(q)])*p.R[p.I(q),0]+(z-p.Z[p.I(q)])*p.R[p.I(q),1])<l+4 for q,l in zip(lm,L))
    UK=[(8.4,7.6),(8.4,7.6),(8.4,7.6),(11.0,7.8),(9.0,8.6),(8.2,7.4)]
    def bangun(q,sg,off,v,cek):
        x,z=p.at(q,sg*off)
        if p.Dd(x,z)<cek or abs(x-X0)<8.5 or dgang(x,z) or not p.jauh(x,z,UK[v][0]*.5+.05): return False
        if any(p.Dd(*[c+e for c,e in zip((x,z),(dx,dz))])<cek-4.6 for dx in(-4,4) for dz in(-4,4)): return False
        p.taruh('gedung',x,z,p.yaw(q)+(np.pi/2 if sg>0 else -np.pi/2),v,r=UK[v][0]*.5); return True
    for sg in(-1,1):
        q=m['gapura']+22.0
        while q<p.L-96:
            v=int(rng.choice([0,1,2,3,4,5],p=[.24,.24,.24,.09,.06,.13])); g=UK[v][0]
            c=np.abs(p.curv[max(0,p.I(q-g*.5-1)):p.I(q+g*.5+1)+1]).max()
            if c>.012 or simp(q,g*.5+5.4) or rl(q,g*.5+4.4): q+=1.0; continue
            q+=(g+.12) if bangun(q,sg,7.3+UK[v][1]*.5,v,9.6) else 1.0
    for sg in(-1,1):
        for lap,(lo,hi) in enumerate(((21.5,25),(33,40),(50,64))):
            q=m['gapura']+rng.uniform(20,30)
            while q<p.L-70:
                v=int(rng.choice([0,1,2,4,5],p=[.2,.24,.16,.16,.24])); bangun(q,sg,rng.uniform(lo,hi),v,lo-2); q+=rng.uniform(9.5,13)+lap*3
    p.lampu([14,58,120]+[q for q in np.arange(m['gapura']+8,p.L-60,25) if not simp(q,9) and not rl(q,8)])
    qs=[q for q in np.arange(m['gapura']+20,p.L-70,27) if not simp(q,9) and not rl(q,8)]
    for i,q in enumerate(qs):
        x,z=p.at(q+6,-5.9 if i%2 else 5.9); p.taruh('kabel',x,z,p.yaw(q+6)+np.pi/2,r=.6)
    for k,n,off in(('tong',46,(5.0,6.6)),('pot',70,(5.2,6.8)),('gerobak',22,(5.9,6.7))):
        i=0; t=0
        while i<n and t<n*30:
            t+=1; q=rng.uniform(m['gapura']+24,p.L-74); sg=rng.choice((-1,1)); x,z=p.at(q,sg*rng.uniform(*off))
            if simp(q,8) or rl(q,7) or p.Dd(x,z)<4.9 or not p.jauh(x,z,1.2 if k=='gerobak' else .6): continue
            p.taruh(k,x,z,p.yaw(q)+(np.pi/2 if sg>0 else -np.pi/2),r=1.2 if k=='gerobak' else .6); i+=1
    luar=lambda x,z:p.SR(x,z)<m['gapura']+10 or p.Dd(x,z)>66; aman=lambda x,z:abs(x-X0)>7 and not dgang(x,z)
    p.sebar('tree',46,5.6,7.2,.9,1.2,[(m['gapura']+20,p.L-80)],.6,.85,cond=aman); p.sebar('tree',240,40,230,1.2,0,None,.8,1.5,cond=lambda x,z:luar(x,z) and aman(x,z)); p.sebar('palm',70,30,200,1.0,0,None,.9,1.3,cond=lambda x,z:luar(x,z) and aman(x,z)); p.sebar('bamboo',40,8,34,1.0,1.2,[(0,m['gapura']-10)],.9,1.3); p.sebar('banana',36,7,24,.9,1.0,[(0,m['gapura']-10)],.8,1.2)
    p.sebar('bush',220,6,70,1.1,.5,None,.6,1.1,cond=aman); p.sebar('grass',1500,4.4,26,1.1,0,[(0,m['gapura']+10)],.7,1.3,12); p.sebar('flower',220,4.6,12,1.1,0,[(0,m['gapura'])],.8,1.3)
    for q in np.arange(m['desa']+14,p.L-66,16.0): i=p.I(q); p.props.setdefault('flag',[]).append([float(p.X[i]),float(p.Y[i]),float(p.Z[i]),p.yaw(q)])
    zb_=[m['pasarbunga']+36,m['stasiun']-72,m['stasiun']+236,m['alun']+24,m['desa']+26]; bm=[m['pasarbunga']+18,m['pecinan']+62,m['stasiun']-88,m['stasiun']+106,m['alun']+12,m['desa']+12]
    pr=[(m['pasarbunga']+112,1.9),(m['pecinan']+36,-1.9),(m['banjir']-52,1.9),(m['stasiun']-140+34,-1.9),(m['stasiun']+34,1.9),(m['alun']-34,-1.9),(m['alun']+96,1.9)]
    holes=p.lubang([q for q in(70,104,146,m['pasarbunga']+14,m['pasarbunga']+58,m['pecinan']+66,m['pecinan']+128,m['banjir']+88,m['stasiun']-30,m['stasiun']+98,m['alun']+44,m['alun']+108)],r=(.9,1.35),d=(.14,.24))
    ya=float(p.Y[p.I(bj[0])]); air=float(min(p.Y[p.I(bj[0])],p.Y[p.I(bj[1])]))-.02; print('banjir air %.2f dasar %.2f'%(air,p.Y[p.I(bc)]))
    p.simpan(guncang=3.0,holes=holes,cross=[p.seberang(118,'ayam'),*[p.seberang(q,'warga',6.6,0) for q in zb_],p.seberang(m['pecinan']+20,'warga',6.6),p.seberang(m['banjir']-40,'ayam',6.4)],monkeys=[],cows=[],bumps=[kp(q) for q in bm],
        zona=[[kp(m['gapura']),'KOTA SUBUH'],[kp(m['pecinan']-4),'JALAN PERTOKOAN'],[kp(m['banjir']-2),'KAMPUNG BANJIR'],[kp(m['stasiun']),'DEKAT STASIUN'],[kp(m['desa']),'PASAR KOTA']],
        rambu=[[kp(q-36),'AWAS\nKERETA','d83a2e',5.6] for q in rs]+[[kp(bj[0]-20),'BANJIR','2f6fa8',5.6],[kp(m['gapura']-56),'KOTA\n0,1 km','2f8f5e',5.4]]+[[km,'PASAR\n%s km'%str(round((p.mkS-km)/1000,1)).replace('.',','),'2f8f5e',5.6] for km in(260,900)],
        tanah=[[kp(bj[0]+6),kp(bj[1]-6),'air']],genangan=[[kp(bj[0]-6),kp(bj[1]+6),round(air,2)]],bahaya=[[kp(q-7),'LAMPU MERAH'] for q in lm]+[[kp(q-7),'REL KERETA'] for q in rs]+[[kp(bj[0]+4),'BANJIR']],
        lampu_merah=[[kp(q),f,l] for q,f,l in zip(lm,ph,L)],zebra=[kp(q) for q in zb_],trotoar=[[kp(m['gapura']+12),kp(bj[0]-4)],[kp(bj[1]+4),kp(p.L-74)]],gapura=[[kp(m['gapura']+4),'KOTA SUBUH']],
        rel=dict(a=[X0,round(za,1)],b=[X0,round(zb,1)],l=round(jl,1),s=[kp(q) for q in rs],c=[round(z-za,1) for z in zc]),rintang=[[kp(q),o,1.6,.7,'proyek'] for q,o in pr],
        aspal=[[0,3],[kp(70),1],[kp(m['gapura']),0],[kp(m['pasarbunga']-6),2],[kp(m['pecinan']-20),0],[kp(m['banjir']-14),1],[kp(m['stasiun']),0],[kp(m['desa']-6),2]],lalin=[[kp(m['gapura']+20),kp(p.L-128)]],kendaraan=[ANGKOT,MOTOR,MOTOR,BECAK,TRUK,ANGKOT,MOTOR],langit=[.45,0,0,.30,.17,.08],ronda=kp(m['desa']+48))
    p.gambar(extra=lambda d:[[d.rectangle((q[0]+509,q[2]+509,q[0]+515,q[2]+515),fill=[(230,150,130),(120,200,190),(240,210,120),(60,180,110),(150,165,190),(215,185,210)][q[4]]) for q in p.props['gedung']],d.line((X0+512,za+512,X0+512,zb+512),fill=(230,230,230),width=2),[d.line([(p.at(q,-l)[0]+512,p.at(q,-l)[1]+512),(p.at(q,l)[0]+512,p.at(q,l)[1]+512)],fill=(255,80,60),width=3) for q,l in zip(lm,L)]])

# ====================================================================== Lereng Merapi
def lahar():
    J=Jalur(0.0)
    J.M('kebun').S(62).ke(20,72).S(44).ke(-18,66).S(50).M('lereng').ke(26,58).S(50).ke(-22,54).S(52).ke(18,60).S(48).ke(-26,50).S(44).ke(22,48).S(40).ke(90,28).S(48).ke(172,30)
    J.M('kawah').S(46).ke(206,52).S(52).ke(158,50).S(56).ke(198,54).S(54).ke(164,52).S(58).ke(192,56).S(44).ke(236,50).S(24).ke(160,34).S(30).ke(90,32).S(26).ke(12,32)
    J.M('retakan').S(60).ke(0,90).S(150).M('lahar').ke(26,54).S(46).ke(-24,48).S(52).ke(20,52).S(52).ke(-10,56).S(46).ke(0,80)
    J.M('desa').S(172).M('akhir')
    p=Peta('lahar',J,seed=61,tex=('abu','basal','rock','humus')); m=p.m; r=np.random.default_rng(12); g0=1662.0; g1=g0+8.0; d0=66.0
    pc=[152,300,418,548,676,858,975,1096,1212,1338,1450,1846,1958,2052]
    p.tinggi([0,60,m['lereng'],520,m['kawah'],1100,1400,g0-150,g0-128,g0-76,g0-34,g0,g1,g1+38,g1+84,m['lahar']+60,1960,m['desa'],m['desa']+60,m['akhir']],
        [128,127.4,121,113,103,92,80,d0+1.5,d0-1.5,d0-4.5,d0-3.2,d0+1.6,d0+.2,d0-5,d0-6,56,49,42,40.5,40],[(a,9.0,r.uniform(1.9,2.6)) for a in pc],halus=1.0)
    p.medan(bukit=16,dekat=22,jauh=110,sel=12,kecil=2.6,tepi=100,tepi_dari=425)
    kn=noise(22,64,3); p.h+=(np.abs(kn)*7-1.5)*sm(10,34,p.dist)*(p.ss<m['desa']-20)
    p.iris(4.8,14,celah=[(g0,g1)])
    gx,gz=p.at((g0+g1)/2,0); T=p.R[p.I(g0)]; yg=float(p.Y[p.I(g0)]); lv=[]
    # rekahan menyala yang memotong jalan
    lv.append((p.sungai([(gx-T[0]*L,gz-T[1]*L) for L in(-92,-58,-28,0,24,34)],[yg-18,yg-13,yg-10.5,yg-9.5,yg-9.2,yg-9.0],lebar=(1.0,7.0),dasar=1.2,seed=88),1.0))
    lv.append((p.sungai([(-228,-34),(-150,-28),(-70,-40),(10,-30),(90,-38),(170,-30),(196,-30)],[103.5,103,102.4,101.6,100.8,100,99.8],lebar=(4.2,16),dasar=1.3,seed=89),1.0))
    lv.append((p.sungai([(-505,128),(-400,140),(-300,170),(-190,186),(-60,160),(70,150),(190,172),(300,186)],[78,72,64,55,45,38,31,28],lebar=(5.0,20),dasar=1.6,seed=90),1.3))
    # aliran lava yang menyusur dekat jalan, supaya kelihatan dari kabin
    for u,v_,o,sd in((322,590,15.5,91),(1000,1185,16.5,92),(1560,1636,-15.0,93),(1766,1882,16.0,94)):
        qs=np.arange(u,v_+1,18.0); w_=[o+2.2*np.sin(q/23.0) for q in qs]; ys=np.minimum.accumulate([float(p.Y[p.I(q)])-2.5 for q in qs]); lv.append((p.sungai([p.at(q,e) for q,e in zip(qs,w_)],ys,lebar=(2.6,8.5),dasar=.9,seed=sd,sempit=0),1.0))
    p.pasar(); p.selesai_tinggi(tetap=(p.rd<9)); p.cat_dasar(tebing=2,tepi_jalan=1,rimbun=1,batas_rimbun=.25,miring=(1.0,1.6))
    p.timpa(1,np.clip(1.25-p.rd/11,0,1)*(p.dist>4.5)); p.timpa(3,np.where((p.ss<m['lereng']-60)|(p.ss>m['desa']-40),(.5+.5*np.tanh(p.n2*2))*sm(7,12,p.dist),0))
    p.simpan_cat(warna=(.92,.90,.92),hangat=1.0)
    rng=p.rng; Zh=[(m['lereng']-20,m['desa']-20)]
    for q in np.arange(m['desa']+20,m['akhir']-92,13.5):
        for sg in(-1,1):
            x,z=p.at(q+rng.uniform(-2,2),sg*rng.uniform(10.2,11.6))
            if p.SL(x,z)<.7 and p.jauh(x,z,4.3): p.taruh('house',x,z,p.yaw(q)+(np.pi/2 if sg>0 else -np.pi/2),int(rng.integers(0,4)),r=4.6)
    for q,sg in((112,-1),(128,1),(168,-1),(m['lereng']+6,1)):
        x,z=p.at(q,10.6*sg)
        if p.SL(x,z)<.9 and p.jauh(x,z,4.3): p.taruh('house',x,z,p.yaw(q)+(np.pi/2 if sg>0 else -np.pi/2),int(rng.integers(0,4)),r=4.6)
    p.lampu([14,58,104,140,176]+list(np.arange(m['desa']-6,m['akhir']-60,27))); cel=[(g0-16,g1+16)]
    p.pagar(batas=.013,kecuali=cel,b=m['desa']); p.patok(kecuali=cel,b=m['desa'])
    ok=lambda x,z:p.RD(x,z)>6
    p.sebar('mati',420,6.6,70,1.2,1.0,Zh,.8,1.7,cond=ok); p.sebar('mati',420,70,300,1.4,0,None,1.0,2.0,cond=ok); p.sebar('batu_hitam',150,7.4,40,1.6,1.3,Zh,.5,1.4,rdmin=5); p.sebar('batu_hitam',190,40,260,2.0,0,None,1.0,3.4,rdmin=5)
    p.sebar('bara',120,7.4,60,1.8,.8,Zh,.4,1.1,rdmin=3,dy=-.25); p.sebar('bara',130,3,200,3,0,None,.6,1.6,cond=lambda x,z:p.RD(x,z)<13,rdmin=4,dy=-.3)
    p.sebar('ilalang',1500,4.4,20,1.2,0,[(0,m['lereng']),(m['desa']-60,m['akhir'])],.7,1.3,12); p.sebar('ilalang',700,4.6,14,1.1,0,Zh,.5,1.0,12); p.sebar('tree',46,8,60,1.0,1.4,[(0,m['lereng']-40),(m['desa']-30,m['akhir'])],.8,1.3); p.sebar('banana',30,7,24,.9,1.0,[(0,m['lereng']-40)],.8,1.2); p.sebar('rock',150,6,40,1.5,.8,None,.5,1.4,rdmin=4)
    for q in np.arange(m['desa']+14,m['akhir']-66,16.0): i=p.I(q); p.props.setdefault('flag',[]).append([float(p.X[i]),float(p.Y[i]),float(p.Z[i]),p.yaw(q)])
    lum=[(1893,1919)]; rin=[(388,-2.2),(742,2.2),(925,-2.2),(1166,2.2),(1404,-2.2),(2006,2.2)]
    holes=p.lubang([q for q in np.arange(200,m['desa']-20,39) if not(g0-150<q<g1+60) and not any(a-8<q<b+8 for a,b in lum) and not any(abs(q-t)<17 for t,_ in rin)],r=(.95,1.6),d=(.16,.28))
    p.simpan(holes=holes,cross=[p.seberang(118,'warga',6.6),p.seberang(150,'ayam'),p.seberang(m['desa']+30,'ayam',6.6),p.seberang(m['desa']+66,'warga',6.4)],monkeys=[],cows=[],
        zona=[[kp(m['lereng']),'LERENG MERAPI'],[kp(m['kawah']),'HUJAN BATU API'],[kp(m['retakan']),'REKAHAN LAVA'],[kp(m['lahar']),'JALUR LAHAR'],[kp(m['desa']),'POS PENGUNGSIAN']],
        rambu=[[kp(m['lereng']-16),'KAWASAN\nRAWAN BENCANA','d83a2e',5.8],[kp(m['kawah']-8),'JALUR\nEVAKUASI','2f8f5e',5.6],[kp(g0-112),'JALAN REKAH\nMIN 50 KM/JAM','d8483a',6.0],[kp(g0-58),'JANGAN\nNGEREM!','d8483a',6.0],[kp(1868),'LAHAR\nGAS TERUS','8a5a34',5.6],[kp(m['desa']-18),'POS AMAN\nPELAN-PELAN','e0a820']]+[[km,'PASAR\n%s km'%str(round((p.mkS-km)/1000,1)).replace('.',','),'2f8f5e'] for km in(330,1010,1490)],
        celah=[[kp(g0),kp(g1),'lava']],lompat=[[kp(g0-100),kp(g1+2),15.8]],loncatan=[[kp(g0-6),kp(g1+30)]],gas=[[kp(g0-70),'JALAN REKAH, GAS!']]+[[kp(a-3),'LAHAR, GAS TERUS'] for a,b in lum],tanah=[[kp(a),kp(b),'lumpur'] for a,b in lum],
        rintang=[[kp(q),o,1.7,.6,'pohon'] for q,o in rin],lava=[[np.round(a,2).tolist(),float(l)] for a,l in lv],kejar=dict(s0=70.0,akhir=kp(m['desa']-30)),api=[[kp(m['lereng']+40),kp(g0-170),6.2],[kp(g1+70),kp(m['desa']-30),5.0]],
        aspal=[[0,1],[kp(m['kawah']),1],[kp(m['desa']),0]],tanah_c='4a4242',debu_jalan=[.72,'6e6765'],debu=True,lalin=[[-10,-5]],langit=[.0,1,0,.42,.13,.04])
    p.gambar(extra=lambda d:[[d.line([(a[0]+512,a[2]+512) for a in L],fill=(255,110,30),width=9) for L,_ in lv],[d.ellipse((p.at(a,0)[0]+508,p.at(a,0)[1]+508,p.at(a,0)[0]+516,p.at(a,0)[1]+516),outline=(255,255,0)) for a in pc]])

if __name__=='__main__': globals()[sys.argv[1]]()
