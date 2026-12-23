import os
import numpy as np, json, sys
from scipy.ndimage import gaussian_filter, zoom
from scipy.spatial import cKDTree
from scipy.interpolate import PchipInterpolator
from PIL import Image
rng=np.random.default_rng(11); N=1024; SRC=os.path.dirname(os.path.abspath(__file__))+'/'; OUT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/'
# ---------------------------------------------------------------- jalur (kura-kura)
P=[(-392.,-368.)]; th=0.0; marks={}
def total(): return sum(np.hypot(P[i+1][0]-P[i][0],P[i+1][1]-P[i][1]) for i in range(len(P)-1))
def S(L,ds=.5):
    n=int(round(L/ds)); 
    for _ in range(n): x,z=P[-1]; P.append((x+np.cos(th)*L/n,z+np.sin(th)*L/n))
def A(R,deg,ds=.5):  # deg>0 kanan
    global th
    L=R*abs(np.radians(deg)); n=max(2,int(round(L/ds))); d=np.radians(deg)/n
    for _ in range(n):
        x,z=P[-1]; c=2*R*np.sin(abs(d)/2); P.append((x+np.cos(th+d/2)*c,z+np.sin(th+d/2)*c)); th+=d
def M(k): marks[k]=total()
M('kebun'); S(66); A(85,-28); A(62,58); A(60,-62); S(12); A(42,56); A(46,-58); S(24); A(55,48); A(70,-14); S(26)
th=0.0 if abs(th)<.3 else th
M('kelok'); S(62); A(15.5,180); S(66); A(15,-180); S(74); A(14.5,180); S(84); A(14.5,-180); S(88); A(16,180)
M('hutan'); S(34); A(38,-34); A(34,72); A(33,-76); S(22); A(30,66); A(40,-72); S(30); A(36,64); A(34,-58); S(26); A(44,30); A(40,-22); S(20); A(27,-94); S(44); A(30,-84); th=0.0
M('jembatan'); S(26); M('deck0'); S(54); M('deck1'); S(18)
M('sawah'); A(105,-26); A(85,54); A(100,-46); S(34); A(80,34); A(70,-16); S(48); A(27,88); th=np.pi/2; S(40); A(25,90); th=np.pi
M('kampung'); S(58); A(13,-90); S(24); A(13,90); S(74); A(13,90); S(20); A(13,-90); S(52); A(17,-48); A(17,48); S(66); A(13,-90); S(36); A(13,90); S(120)
M('akhir')
p=np.array(P); s=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]; L=s[-1]
step=2.0; n=int(L/step)+1; SS=np.arange(n)*step; X=np.interp(SS,s,p[:,0]); Z=np.interp(SS,s,p[:,1])
X=gaussian_filter(X,1.0,mode='nearest'); Z=gaussian_filter(Z,1.0,mode='nearest')
print('L',round(L),{k:round(v) for k,v in marks.items()}); print('x',X.min(),X.max(),'z',Z.min(),Z.max(),'akhir',X[-1],Z[-1])
# jarak antar bagian jalan
t=cKDTree(np.c_[X,Z]); mn=99
for i in range(0,n,3):
    for j in t.query_ball_point([X[i],Z[i]],26):
        if abs(i-j)*step>70: mn=min(mn,np.hypot(X[i]-X[j],Z[i]-Z[j]))
print('jarak minimum antar jalur',mn)
m=marks
# ---------------------------------------------------------------- tinggi
hp=PchipInterpolator([0,60,m['kelok'],m['hutan'],m['hutan']+260,m['jembatan'],m['deck0'],m['deck1'],m['sawah'],m['kampung'],m['akhir']-150,m['akhir']],[150,149.5,137,84,66,51.5,50,50,49.5,30,21,20.6])
Y=hp(SS)
def bump(c,w,a): 
    global Y; Y=Y+a*np.exp(-((SS-c)/w)**2)
# gundukan "loncat" dan gelombang
kb=m['kebun']; ht=m['hutan']; sw=m['sawah']
bump(kb+150,10.5,2.0); bump(kb+174,14,-1.3); bump(kb+330,10.5,2.1); bump(kb+354,13,-1.2)
for c in (118,232,352,468): bump(ht+c,8.6,2.15); bump(ht+c+19,12,-1.2)
bump(sw+150,9,1.9); bump(sw+171,13,-1.1); bump(sw+300,9,1.9); bump(sw+320,12,-1.0)
Y=gaussian_filter(Y,1.2,mode='nearest')
print('kemiringan maks',np.abs(np.gradient(Y,step)).max())
T=np.c_[np.gradient(X),np.gradient(Z)]; T/=np.linalg.norm(T,axis=1)[:,None]; R=np.c_[-T[:,1],T[:,0]]
I=lambda q:int(np.clip(round(q/step),0,n-1))
at=lambda q,off:(X[I(q)]+R[I(q),0]*off,Z[I(q)]+R[I(q),1]*off)
yaw=lambda q:float(np.arctan2(T[I(q),0],T[I(q),1]))
ang=np.unwrap(np.arctan2(T[:,1],T[:,0])); curv=gaussian_filter(np.gradient(ang)/step,1.5)
# ---------------------------------------------------------------- tanah
xs=np.arange(N)-512.; gx,gz=np.meshgrid(xs,xs); q=np.c_[gx.ravel(),gz.ravel()]
fS=np.arange(0,SS[-1],.25); fX=np.interp(fS,SS,X); fZ=np.interp(fS,SS,Z); fY=np.interp(fS,SS,Y)
dist,idx=cKDTree(np.c_[fX,fZ]).query(q); dist=dist.reshape(N,N); hr=fY[idx].reshape(N,N); ss=fS[idx].reshape(N,N)
dd,ii=cKDTree(np.c_[X[::3],Z[::3]]).query(q,k=60); ww=1/(dd**2+60)**1.35; base=((Y[::3][ii]*ww).sum(1)/ww.sum(1)).reshape(N,N); base=gaussian_filter(base,3.5)
def noise(cells,seed,octs=4,per=.48):
    r=np.random.default_rng(seed); o=np.zeros((N,N)); a=1
    for k in range(octs):
        c=cells*2**k; g=r.standard_normal((c+3,c+3)); z=zoom(g,(N/c),order=3)[:N,:N]; o+=a*z; a*=per
    return o
sm=lambda a,b,x:(lambda k:k*k*(3-2*k))(np.clip((x-a)/(b-a),0,1))
h=base+noise(9,3)*12*sm(26,120,dist)+noise(40,5,3)*1.7*sm(7,34,dist)
# punggung gunung di tepi peta
edge=np.maximum(np.abs(gx),np.abs(gz)); south=sm(120,420,gz)
h+=(100-62*south)*sm(415,512,edge)*(0.62+.38*np.tanh(noise(11,9)))*sm(18,90,dist)
# tebing hutan
fo=(ss>ht)&(ss<m['jembatan']); h+=np.where(fo,1,0)*0
# sungai: dari air terjun ke selatan
bx,bz=at((m['deck0']+m['deck1'])/2,0)
rv=np.array([(bx-34,bz-78),(bx-20,bz-58),(bx+2,bz-32),(bx,bz),(bx-8,bz+40),(bx-52,bz+86),(bx-122,bz+118),(bx-168,bz+176),(bx-160,bz+280),(bx-120,bz+390),(bx-140,bz+500),(bx-130,bz+604)])
u=np.r_[0,np.cumsum(np.hypot(*np.diff(rv,axis=0).T))]; ru=np.arange(0,u[-1],2.0); rx=PchipInterpolator(u,rv[:,0])(ru); rz=PchipInterpolator(u,rv[:,1])(ru)
# sungai tidak boleh memotong jalan kampung: geser bila dekat
deckY=float(np.interp((m['deck0']+m['deck1'])/2,SS,Y))
riv_y=np.interp(ru,[0,30,80,150,260,360,u[-1]],[deckY-8,deckY-10,deckY-11.5,deckY-20,deckY-34,deckY-40,deckY-56])
rd,ri=cKDTree(np.c_[rx,rz]).query(q); rd=rd.reshape(N,N); ry=riv_y[ri].reshape(N,N)
rdroad=np.array([np.hypot(X-a,Z-b).min() for a,b in zip(rx,rz)])
# batasi: berhenti sebelum mendekati jalan lain
sroad=np.array([SS[np.hypot(X-a,Z-b).argmin()] for a,b in zip(rx,rz)])
bad=np.where((rdroad<24)&((sroad<m['deck0']-30)|(sroad>m['deck1']+30)))[0]; print('sungai dekat jalan lain di indeks',bad[:3],len(rx))
rend=(bad[0]-3 if len(bad) else len(rx)); 
if len(bad): rx,rz,riv_y,ru=rx[:rend],rz[:rend],riv_y[:rend],ru[:rend]; rd,ri=cKDTree(np.c_[rx,rz]).query(q); rd=rd.reshape(N,N); ry=riv_y[ri].reshape(N,N)
# jalan memotong tanah
kroad=sm(5.0,17,dist); deck=(ss>m['deck0']+1)&(ss<m['deck1']-1)
h=(hr-.0)*(1-kroad)+h*kroad
# jurang sungai
W=noise(30,77,2)*1.6
gorge=ry-1.4+sm(5.5,26,rd+W)*0
side=sm(5.0,21,rd+W); cut=(ry-1.5)*(1-side)+h*side
near=dist<7.5
h=np.where(near&~deck,h,np.minimum(h,cut))
# sawah: petak-petak datar mengikuti jalan, naik di utara dan turun di selatan
BW,SL_=7.6,25.0
fT=np.c_[np.gradient(fX),np.gradient(fZ)]; fT/=np.linalg.norm(fT,axis=1)[:,None]; idg=idx.reshape(N,N)
sgn=np.sign((gx-fX[idg])*(-fT[idg,1])+(gz-fZ[idg])*fT[idg,0]); sgn[sgn==0]=1
wob=noise(34,88,2)*1.1
def petak(dist,ss,wob,sgn):
    u=(dist-10.2+wob*.6)/BW; bi=np.floor(u); di=(u-bi)*BW
    def baris(b):
        sj=(ss+wob*3+np.sin(b*1.9+sgn)*8.0)/SL_; bj=np.floor(sj); dj=(sj-bj)*SL_; return bj,dj
    def tinggi(b):   # tinggi petak, landai halus di pematang antar kotak
        bj,dj=baris(b); f=bj-np.clip((.8-dj)/1.6,0,.5)+np.clip((.8-(SL_-dj))/1.6,0,.5)
        return np.interp((f+.5)*SL_,SS,Y)-.75+np.where(sgn<0,.95*(b+1),-.62*b)
    bj,dj=baris(bi); db=np.minimum(np.minimum(di,BW-di),np.minimum(dj,SL_-dj))
    w0=np.clip((.8-di)/1.6,0,.5)*(bi>0); w1=np.clip((.8-(BW-di))/1.6,0,.5)
    t0=tinggi(bi); terr=t0*(1-w0-w1)+tinggi(bi-1)*w0+tinggi(bi+1)*w1
    rata=np.interp((bj+.5)*SL_,SS,Y)-.75+np.where(sgn<0,.95*(bi+1),-.62*bi)
    return bi,bj,db,terr+.36*(1-np.clip((db-.5)/1.0,0,1)),rata
zS=(ss>m['sawah']+14)&(ss<m['kampung']-6)&(rd>30); nb=np.where(sgn<0,7,6)
bi,bj,db,terr,lvl=petak(dist,ss,wob,sgn)
inS=zS&(bi>=0)&(bi<nb); bund=db<1.0
kz=gaussian_filter(zS.astype(float),3); kr=kz*(1-sm(10.4,13,dist)); h=h*(1-kr)+(hr-.12*sm(5,9,dist))*kr   # bahu jalan rata, tidak menutupi sawah
mS=kz*sm(8.0,10.2,dist)*(1-sm(10.2+nb*BW-1,10.2+nb*BW+16,dist))
h=h*(1-mS)+terr*mS
maskS=mS; cid=(bi*1009+bj*31+np.where(sgn<0,7,3)).astype(int); rc=np.random.default_rng(99); typ={}
for c in np.unique(cid[inS]): typ[c]=rc.choice([0,1,2,3],p=[.22,.40,.30,.08])  # 0 genangan 1 padi muda 2 padi kuning 3 kering
kind_=np.full((N,N),-1); kind_[inS]=[typ[c] for c in cid[inS]]; flat=inS&(db>1.35)
# lahan datar kebun & pasar
def pad(cx,cz,r,y,f=20):
    global h; dd=np.hypot(gx-cx,gz-cz); k=sm(r,r+f,dd); h=np.where(dist<6,h,y*(1-k)+h*k)
pad(X[9],Z[9],25,Y[9]); mkS=SS[-1]-34; mk=at(mkS,0); pad(mk[0],mk[1],36,float(Y[I(mkS)]))
hh=gaussian_filter(h,.9); h=np.where((dist<7)|(mS>.6)|(rd<9),h,hh).astype(np.float32)
h.tofile(SRC+'height.raw')
# ---------------------------------------------------------------- cat tanah: 0 rumput 1 tanah 2 batu 3 rimbun
gyy,gxx=np.gradient(gaussian_filter(h,1.3)); slope=np.hypot(gxx,gyy); n1=noise(60,11,3); n2=noise(18,14,3)
baseid=np.zeros((N,N),np.uint32); lush=(n2>.35)&(dist>7); baseid[lush|((ss>ht-20)&(ss<m['jembatan']))]=3
blend=np.clip(1-sm(3.6,7.4,dist+n1*.8),0,1); over=np.ones((N,N),np.uint32)
rock=sm(.86,1.25,slope+n1*.06); useR=(rock>.02)&(dist>6.2)&~(maskS>.3); over[useR]=2; blend=np.where(useR,np.maximum(rock,0),blend)
rb=(rd<8.5)&(dist>5); over[rb]=2; blend=np.where(rb,np.clip(1.2-rd/9,0,1),blend)
over[inS]=1; baseid[inS]=0; blend=np.where(inS,np.where(bund,.25+.3*(n1>0),np.where(kind_==3,.85,np.where(kind_==2,.45,.7))),blend)
for cx,cz,r in [(X[9],Z[9],23),(mk[0],mk[1],35)]:
    b2=1-sm(r-6,r+3,np.hypot(gx-cx,gz-cz)+n1*2); over=np.where((b2>.02),1,over).astype(np.uint32); blend=np.maximum(blend,b2)
kpS=(ss>m['kampung'])&(dist<13); k2=(1-sm(8,14,dist+n1*1.5))*.8; blend=np.where(kpS&~useR,np.maximum(blend,k2),blend)
nav=((dist<26)&(slope<.85)&(rd>9)).astype(np.uint32)
ctl=(baseid<<27)|(over<<22)|((np.clip(blend,0,1)*255).astype(np.uint32)<<14)|(nav<<1); ctl.astype(np.uint32).tofile(SRC+'control.raw')
tint=np.clip(1+noise(22,31)*.055+noise(90,33,2)*.02,.8,1.15); warm=np.clip(noise(12,41)*.05,-.08,.08)
col=np.stack([np.clip(tint+warm,0,1.2)/1.2,tint/1.2,np.clip(tint-warm*1.2,0,1.2)/1.2,np.full((N,N),.5)],-1); (np.clip(col,0,1)*255).astype(np.uint8).tofile(SRC+'color.raw')
# peta campuran 4 tekstur + peta warna dengan bayangan lekuk, untuk shader ringan
W4=np.zeros((N,N,4)); yy_,xx_=np.mgrid[0:N,0:N]; bl=np.clip(blend,0,1)
np.add.at(W4,(yy_,xx_,baseid.astype(int)),1-bl); np.add.at(W4,(yy_,xx_,over.astype(int)),bl)
for k in range(4): W4[...,k]=gaussian_filter(W4[...,k],.7)
Image.fromarray((np.clip(W4/W4.sum(-1,keepdims=True),0,1)*255).astype(np.uint8),'RGBA').save(OUT+'assets/peta/kelok_splat.png')
cav=np.clip((h-gaussian_filter(h,9))*.05,-.16,.12)+np.clip((h-gaussian_filter(h,2.5))*.12,-.10,.10); hi=np.clip((h-60)/140,0,1)
gold=gaussian_filter(((kind_==2)&flat).astype(float),.8); grn=gaussian_filter(((kind_==1)&flat).astype(float),.8)
tn=np.stack([1+warm*1.1+cav+hi*.03,1+cav+noise(22,31)*.03,1-warm*1.3+cav+hi*.03],-1)*np.clip(1+noise(60,35,2)*.03,.9,1.1)[...,None]
tn=tn*(1-gold[...,None])+np.array([1.28,1.12,.62])*gold[...,None]; tn=tn*(1-grn[...,None]*.6)+np.array([.62,.95,.55])*grn[...,None]*.6
rm_=np.where(deck&(dist<9),0,1-sm(3.0,3.75,dist)); Image.fromarray(np.dstack([(np.clip(tn/1.35,0,1)*255),rm_*255]).astype(np.uint8),'RGBA').save(OUT+'assets/peta/kelok_tint.png')
gi=lambda v:int(np.clip(round(v+512),0,1023)); H=lambda x,z:float(h[gi(z),gi(x)]); Dd=lambda x,z:float(dist[gi(z),gi(x)]); SL=lambda x,z:float(slope[gi(z),gi(x)]); SR=lambda x,z:float(ss[gi(z),gi(x)]); RD=lambda x,z:float(rd[gi(z),gi(x)])
# ---------------------------------------------------------------- properti
kinds='tree pine palm banana tea bush rock house lamp rail post grass rice flower bamboo fence flag'.split(); props={k:[] for k in kinds}; occ=[]
grid={}
def put(x,z,r): occ.append((x,z,r)); grid.setdefault((int(x//12),int(z//12)),[]).append((x,z,r))
def far(x,z,r):
    a,b=int(x//12),int(z//12)
    for i in(-1,0,1):
        for j in(-1,0,1):
            for (c,d,e) in grid.get((a+i,b+j),()):
                if (x-c)**2+(z-d)**2<(r+e)**2: return False
    return True
v0,v1=m['kampung']+14,m['akhir']-92
# rumah: rapat ke jalan, dua sisi, tidak menutup tikungan
for sg in(-1,1):
    q_=v0
    while q_<v1:
        off=sg*rng.uniform(10.2,11.8); x,z=at(q_,off)
        if abs(Dd(x,z)-abs(off))<1.0 and SL(x,z)<.6 and far(x,z,4.3):
            props['house'].append([x,H(x,z),z,yaw(q_)+(np.pi/2 if sg>0 else -np.pi/2),int(rng.integers(0,4))]); put(x,z,4.6); q_+=rng.uniform(10.5,14)
        else: q_+=2.5
for q_,sg in ((m['kebun']+250,1),(m['hutan']+20,-1),(m['sawah']+215,1)):
    x,z=at(q_,9.5*sg); props['house'].append([x,H(x,z),z,yaw(q_)+(np.pi/2 if sg>0 else -np.pi/2),9]); put(x,z,4.5)
sd=1; q_=v0-10
while q_<m['akhir']-60:
    x,z=at(q_,4.7*sd)
    if far(x,z,.4): props['lamp'].append([x,H(x,z),z,yaw(q_)+(np.pi/2 if sd>0 else -np.pi/2)]); put(x,z,.5)
    sd=-sd; q_+=27
for q_ in (14,66,m['kebun']+246,m['kelok']+88,m['kelok']+205,m['kelok']+322,m['kelok']+445,m['kelok']+585,m['hutan']+22,m['jembatan']+16,m['deck1']+8,m['sawah']+212):
    c=curv[I(q_)]; sg=-1 if c>0.01 else 1; x,z=at(q_,4.9*sg); props['lamp'].append([x,H(x,z),z,yaw(q_)+(np.pi/2 if sg>0 else -np.pi/2)]); put(x,z,.5)
# pagar pembatas di luar tikungan
for i in range(12,n-60):
    if abs(curv[i])>.021 and SS[i]<m['kampung']-8:
        o=-np.sign(curv[i])*5.0; x,z=X[i]+R[i,0]*o,Z[i]+R[i,1]*o; props['rail'].append([x,H(x,z),z,float(np.arctan2(T[i,0],T[i,1]))]); put(x,z,.6)
for i in range(20,n-50,9):
    if abs(curv[i])<=.021 and SS[i]<m['kampung'] and not(m['deck0']-4<SS[i]<m['deck1']+4):
        for o in(-4.5,4.5): x,z=X[i]+R[i,0]*o,Z[i]+R[i,1]*o; props['post'].append([x,H(x,z),z,yaw(SS[i])])
ZC=dict(kebun=(0,m['kelok']),kelok=(m['kelok'],m['hutan']),hutan=(m['hutan'],m['jembatan']),jembatan=(m['jembatan'],m['sawah']),sawah=(m['sawah'],m['kampung']),kampung=(m['kampung'],m['akhir']))
def scatter(kind,num,dmin,dmax,smax,rad,zones=None,smin=.8,smax_=1.3,tries=60,hmin=-99,cond=None):
    c=0; t_=0
    while c<num and t_<num*tries:
        t_+=1
        if zones and dmax<70:
            zz=ZC[zones[rng.integers(len(zones))]]; x,z=at(rng.uniform(*zz),rng.uniform(dmin,dmax)*rng.choice([-1,1]))
        else: x,z=rng.uniform(-480,480,2)
        d_=Dd(x,z)
        if not(dmin<d_<dmax) or SL(x,z)>smax or RD(x,z)<9 or abs(x)>505 or abs(z)>505: continue
        s_=SR(x,z)
        if zones and not any(ZC[k][0]<=s_<=ZC[k][1] for k in zones): continue
        if np.hypot(x-X[9],z-Z[9])<31 or np.hypot(x-mk[0],z-mk[1])<44: continue
        if maskS[gi(z),gi(x)]>.4: continue
        if cond and not cond(x,z): continue
        if rad>0 and d_<60 and not far(x,z,rad): continue
        if rad>0 and d_<60: put(x,z,rad)
        props[kind].append([x,H(x,z)-.08,z,float(rng.uniform(0,6.28)),float(rng.uniform(smin,smax_))]); c+=1
scatter('tree',330,7.6,40,.9,1.5,['hutan'],.95,1.6); scatter('bamboo',120,7.6,30,.8,1.2,['hutan','jembatan','sawah'],.9,1.3)
scatter('pine',300,7.4,60,1.0,1.2,['kelok'],.8,1.4); scatter('pine',70,16,60,.9,1.3,['kebun'],.8,1.3)
scatter('pine',800,60,420,1.05,0,['kebun','kelok'],.9,1.6); scatter('tree',900,40,420,.95,0,['hutan','jembatan','sawah','kampung'],1.0,1.7)
scatter('palm',60,8,60,.6,1.0,['sawah'],.85,1.2); scatter('palm',70,13,60,.6,1.0,['kampung'],.85,1.2); scatter('banana',130,8,50,.7,1.0,['sawah','kampung','jembatan'],.8,1.25)
scatter('rock',150,6.4,40,1.3,.9,['kelok','hutan','jembatan'],.5,1.4); scatter('rock',160,40,300,1.6,0,None,.8,2.6)
scatter('bush',500,5.8,34,.9,.5,['kelok','hutan','jembatan','kampung'],.6,1.25); scatter('flower',420,5.4,16,.7,.3,['kebun','sawah','kampung','kelok'],.8,1.2)
scatter('grass',5200,4.3,15,1.0,0,['kebun','kelok','hutan','jembatan','sawah','kampung'],.7,1.35,12)
# kebun teh berbaris mengikuti jalan
for q_ in np.arange(56,m['kelok']+20,2.05):
    for off in np.arange(8.2,46,2.7):
        for sg in(-1,1):
            x,z=at(q_,off*sg)
            if abs(Dd(x,z)-off)<.9 and SL(x,z)<.62 and far(x,z,.35) and not(np.sin(q_/21.0+sg*1.3)>.965): props['tea'].append([x,H(x,z)-.06,z,yaw(q_),float(rng.uniform(.86,1.08))])
# padi berbaris
props['gold']=[]
for zi in range(1,N-1):
    for xi in range(1,N-1):
        if flat[zi,xi] and kind_[zi,xi] in(1,2) and flat[zi-1:zi+2,xi-1:xi+2].all():
            if (xi+zi)%2: continue
            if kind_[zi,xi]==1 and (xi%3==0): continue
            k='rice' if kind_[zi,xi]==1 else 'gold'; props[k].append([xi-512+.25*np.sin(zi*2.1),float(h[zi,xi]),zi-512+.25*np.cos(xi*1.7),float(rng.uniform(0,6.28)),float(rng.uniform(.88,1.14))])
# pagar kampung dan umbul-umbul
for sg in(-1,1):
    for q_ in np.arange(v0-6,v1+6,2.0):
        x,z=at(q_,7.0*sg)
        if abs(Dd(x,z)-7)<.5 and (int(q_/2)%7) not in(0,1) : props['fence'].append([x,H(x,z),z,yaw(q_)])
for q_ in np.arange(v0+8,m['akhir']-66,16.0): 
    a=at(q_,-5.4); b=at(q_,5.4)
    if abs(curv[I(q_)])<.02: props['flag'].append([X[I(q_)],float(Y[I(q_)]),Z[I(q_)],yaw(q_)])
# air sawah: kisi 0,5 m digabung per baris; tepinya tersembunyi di pematang
water=[]
zz,xx=np.where(inS); z0,z1,x0_,x1=zz.min()-2,zz.max()+3,xx.min()-2,xx.max()+3
up=lambda a,o=1:zoom(a[z0:z1,x0_:x1].astype(float),((2*(z1-z0)-1)/(z1-z0),(2*(x1-x0_)-1)/(x1-x0_)),order=o,grid_mode=False)
b2_,j2_,d2_,_,l2_=petak(up(dist),up(ss),up(wob),np.where(up(sgn)<0,-1.,1.))
i2=(up(zS)>.5)&(b2_>=0)&(b2_<np.where(up(sgn)<0,7,6))&(d2_>=.5)&(up(mS)>.97)
c2=np.where(i2,(b2_*1009+j2_*31+np.where(up(sgn)<0,7,3)).astype(int),-1)
wet=np.isin(c2,[c for c in typ if typ[c] in(0,1)]); c2=np.where(wet,c2,-1)
qd=np.where((c2[:-1,:-1]==c2[1:,:-1])&(c2[:-1,:-1]==c2[:-1,1:])&(c2[:-1,:-1]==c2[1:,1:]),c2[:-1,:-1],-1)
for zi in range(qd.shape[0]):
    xi=0
    while xi<qd.shape[1]:
        if qd[zi,xi]>=0:
            c=qd[zi,xi]; a0=xi
            while xi<qd.shape[1] and qd[zi,xi]==c: xi+=1
            water.append([round(x0_-512+a0*.5,2),round(z0-512+zi*.5,2),round(x0_-512+xi*.5,2),round(float(l2_[zi,a0]),3)])
        else: xi+=1
wet_=flat&((kind_==0)|(kind_==1))
# ---------------------------------------------------------------- isi permainan
holes=[]
for q_ in np.r_[np.arange(m['kebun']+110,m['kelok']-10,46),np.arange(m['kelok']+30,m['hutan']-20,64),np.arange(m['hutan']+24,m['jembatan']-30,25),np.arange(m['sawah']+40,m['kampung']-40,52)]:
    q_=float(q_+rng.uniform(-9,9)); o=float(rng.uniform(-2.3,2.3)); x,z=at(q_,o); holes.append([x,z,float(rng.uniform(.95,1.5)),float(rng.uniform(.15,.26)),q_,o])
bumps=[float(b) for b in (m['kampung']+34,m['kampung']+142,m['kampung']+262,m['kampung']+356,m['akhir']-118) if abs(curv[I(b)])<.02]; print('polisi tidur',len(bumps))
def cr(q_,kind,off=7.5): return {'s':float(q_),'a':[*map(float,at(q_,-off))],'b':[*map(float,at(q_+3,off))],'kind':kind}
K=m['kampung']
cross=[cr(m['kebun']+205,'ayam'),cr(m['kelok']+34,'ayam'),cr(m['hutan']+14,'ayam'),cr(m['sawah']+96,'bebek'),cr(m['sawah']+262,'bebek'),cr(m['sawah']+420,'bebek'),cr(K+20,'ayam',6.6),cr(K+58,'warga',6.4),cr(K+120,'warga',6.4),cr(K+160,'ayam',6.6),cr(K+236,'warga',6.4),cr(K+300,'ayam',6.6),cr(K+338,'warga',6.4),cr(K+392,'warga',6.4),cr(K+440,'ayam',6.6),cr(m['akhir']-140,'warga',6.4)]
def mz(q_): return {'s':float(q_),'p':[[*map(float,at(q_+dx,o))] for dx,o in((0,9),(4,-9),(9,10),(13,-10))]}
monk=[mz(m['kelok']+330),mz(m['hutan']+62),mz(m['hutan']+190),mz(m['hutan']+330),mz(m['hutan']+455),mz(m['sawah']+330)]
cows=[[float(m['sawah']+176),-.6],[float(m['sawah']+392),.8],[float(m['kebun']+300),.4]]
slides=[float(m['kelok']+150),float(m['kelok']+268),float(m['kelok']+392)]
straight=[i for i in range(I(K+60),I(m['akhir']-130)) if np.abs(curv[max(0,i-12):i+12]).max()<.012]; hj=float(SS[straight[len(straight)//2]]) if straight else float(K+140)
hx,hz=at(hj,3.0)
kapan=lambda q:float(round(q,1))
extra=dict(decks=[[kapan(m['deck0']),kapan(m['deck1']),'kayu']],bahaya=[[kapan(m['deck0']-14),'JEMBATAN SEMPIT']],debu=False,ronda=kapan(K+6),
 zona=[[kapan(m['kelok']),'KELOK SEMBILAN'],[kapan(ht),'HUTAN MONYET'],[kapan(m['jembatan']),'JEMBATAN TUA'],[kapan(sw),'SAWAH'],[kapan(K),'KAMPUNG']],
 aspal=[[0,0],[kapan(ht),0],[kapan(ht+14),1],[kapan(sw-4),1],[kapan(sw+10),0],[kapan(K+5.9),0],[kapan(K+6),2]],
 rambu=[[kapan(b-13),'POLISI TIDUR','e0a820',6.1] for b in bumps]+[[kapan(m['kelok']-26),'TIKUNGAN\nTAJAM','e0a820'],[kapan(ht+6),'AWAS\nMONYET','e8703a'],[kapan(m['jembatan']-22),'JEMBATAN\nMAKS 1 TON','d8483a'],[kapan(K-16),'KAMPUNG\nPELAN-PELAN','e0a820']]
  +[[km,'PASAR\n%s km'%str(round((mkS-km)/1000,1)).replace('.',','),'2f8f5e'] for km in (260,760,1360,1900)])
data=dict(**extra,length=float(SS[-1]),step=step,pts=np.c_[X,Y,Z].round(3).tolist(),marks={k:round(float(v),1) for k,v in m.items()},holes=holes,bumps=bumps,cross=cross,monkeys=monk,cows=cows,slides=slides,hajatan=[hx,H(hx,hz),hz,yaw(hj),hj],market=[float(mk[0]),float(Y[I(mkS)]),float(mk[1]),float(mkS)],
 river=np.c_[rx,riv_y,rz].round(2).tolist(),paddy=water,props={k:[[round(float(v),3) for v in r] for r in a] for k,a in props.items()})
json.dump(data,open(OUT+'data/kelok/world.json','w'),separators=(',',':'))
print({k:len(v) for k,v in props.items()},'petak air',len(water),'tinggi',h.min(),h.max(),'hajatan',hj-K)
# pratinjau
g2=np.gradient(gaussian_filter(h,1)); sh=np.clip(.62-(g2[1]*.55+g2[0]*.45),.15,1.1); c=np.stack([.35+.3*(h/150),.55+.1*(h/150),.33+.2*(h/150)],-1)*sh[...,None]
c[dist<3.8]=[.25,.25,.28]; c[rd<4]=[.3,.55,.8]; 
c[wet_]=c[wet_]*.5+np.array([.2,.35,.45]); c[(kind_==2)&flat]=[.85,.72,.3]
im=Image.fromarray((np.clip(c,0,1)*255).astype(np.uint8)); 
from PIL import ImageDraw; dr=ImageDraw.Draw(im)
for r in props['house']: dr.rectangle((r[0]+509,r[2]+509,r[0]+515,r[2]+515),fill=(220,90,50))
for kk,cl in(('tree',(30,80,30)),('pine',(20,70,60)),('tea',(60,170,60)),('palm',(120,170,40))):
    for r in props[kk]: dr.point((r[0]+512,r[2]+512),fill=cl)
for z_ in monk: dr.ellipse((z_['p'][0][0]+506,z_['p'][0][1]+506,z_['p'][0][0]+518,z_['p'][0][1]+518),outline=(255,120,0),width=2)
im.save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'prev.png'))
