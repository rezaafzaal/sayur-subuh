import os
# Pustaka pembuat peta: jalur, tinggi, tanah, cat, properti. Dipakai gen_peta.py
import numpy as np, json
from scipy.ndimage import gaussian_filter, zoom
from scipy.spatial import cKDTree
from scipy.interpolate import PchipInterpolator
from PIL import Image, ImageDraw
N=1024; SRC=os.path.dirname(os.path.abspath(__file__))+'/'; OUT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/'
sm=lambda a,b,x:(lambda k:k*k*(3-2*k))(np.clip((x-a)/(b-a),0,1))
def noise(cells,seed,octs=4,per=.48):
    r=np.random.default_rng(seed); o=np.zeros((N,N)); a=1
    for k in range(octs):
        c=cells*2**k; g=r.standard_normal((c+3,c+3)); z=zoom(g,(N/c),order=3)[:N,:N]; o+=a*z; a*=per
    return o
class Jalur:
    """kura-kura: S(lurus) A(radius,derajat) M(tanda)"""
    def __init__(s,arah=0.0): s.P=[(0.,0.)]; s.th=arah; s.m={}; s.L=0.
    def S(s,L,ds=.5):
        n=int(round(L/ds))
        for _ in range(n): x,z=s.P[-1]; s.P.append((x+np.cos(s.th)*L/n,z+np.sin(s.th)*L/n))
        s.L+=L; return s
    def A(s,R,deg,ds=.5):   # deg>0 kanan
        L=R*abs(np.radians(deg)); n=max(2,int(round(L/ds))); d=np.radians(deg)/n
        for _ in range(n):
            x,z=s.P[-1]; c=2*R*np.sin(abs(d)/2); s.P.append((x+np.cos(s.th+d/2)*c,z+np.sin(s.th+d/2)*c)); s.th+=d
        s.L+=L; return s
    def M(s,k): s.m[k]=s.L; return s
    def ke(s,deg,R):        # belok ke arah mutlak (0 timur, 90 selatan) lewat sisi terdekat
        d=(deg-np.degrees(s.th)+180)%360-180
        if abs(d)>.5: s.A(R,d)
        s.th=np.radians(deg); return s
class Peta:
    def __init__(s,id,jl,seed=11,geser=None,tex=('grass','dirt','rock','lush')):
        s.id=id; s.m=jl.m; s.rng=np.random.default_rng(seed); s.seed=seed; s.tex=list(tex)
        p=np.array(jl.P); c=(p.min(0)+p.max(0))/2 if geser is None else np.array(geser); p=p-c
        q=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]; s.step=2.0; s.n=int(q[-1]/2.0)+1; s.SS=np.arange(s.n)*2.0
        s.X=gaussian_filter(np.interp(s.SS,q,p[:,0]),1.0,mode='nearest'); s.Z=gaussian_filter(np.interp(s.SS,q,p[:,1]),1.0,mode='nearest')
        print(id,'L',round(q[-1]),{k:round(v) for k,v in s.m.items()},'x',round(s.X.min()),round(s.X.max()),'z',round(s.Z.min()),round(s.Z.max()))
        t=cKDTree(np.c_[s.X,s.Z]); mn=(999,0,0)
        for i in range(0,s.n,3):
            for j in t.query_ball_point([s.X[i],s.Z[i]],40):
                if abs(i-j)*2>90:
                    d=np.hypot(s.X[i]-s.X[j],s.Z[i]-s.Z[j])
                    if d<mn[0]: mn=(d,i*2,j*2)
        print('jarak minimum antar jalur %.0f di s=%d dan %d'%mn)
        T=np.c_[np.gradient(s.X),np.gradient(s.Z)]; s.T=T/np.linalg.norm(T,axis=1)[:,None]; s.R=np.c_[-s.T[:,1],s.T[:,0]]
        s.curv=gaussian_filter(np.gradient(np.unwrap(np.arctan2(s.T[:,1],s.T[:,0])))/2.0,1.5)
        s.L=float(s.SS[-1]); s.props={}; s.grid={}; s.decks=[]; s.data={}
    I=lambda s,q:int(np.clip(round(q/2.0),0,s.n-1))
    def at(s,q,off): i=s.I(q); return (float(s.X[i]+s.R[i,0]*off),float(s.Z[i]+s.R[i,1]*off))
    def yaw(s,q): i=s.I(q); return float(np.arctan2(s.T[i,0],s.T[i,1]))
    # ---- tinggi jalan
    def tinggi(s,ks,ys,bumps=(),halus=1.2):
        Y=PchipInterpolator(ks,ys)(s.SS)
        for c,w,a in bumps: Y=Y+a*np.exp(-((s.SS-c)/w)**2)
        s.Y=gaussian_filter(Y,halus,mode='nearest'); cr=-(np.roll(s.Y,2)-2*s.Y+np.roll(s.Y,-2))/16.0
        g=np.abs(np.gradient(s.Y,2.0)); print('kemiringan maks %.2f di %d, puncak maks %.3f di %d'%(g.max(),g.argmax()*2,cr[4:-4].max(),cr[4:-4].argmax()*2+8))
        print('puncak:',[(i*2,round(float(cr[i]),3)) for i in range(4,s.n-4) if cr[i]>.018 and cr[i]>=cr[i-3:i+4].max()]); print('curam:',[(i*2,round(float(g[i]),2)) for i in range(4,s.n-4) if g[i]>.33 and g[i]>=g[i-6:i+7].max()]); return s.Y
    # ---- medan dasar
    def medan(s,bukit=12,dekat=26,jauh=120,sel=9,kecil=1.7,tepi=100,tepi_dari=415,k_ruas=60):
        xs=np.arange(N)-512.; s.gx,s.gz=np.meshgrid(xs,xs); q=np.c_[s.gx.ravel(),s.gz.ravel()]
        s.fS=np.arange(0,s.L,.25); s.fX=np.interp(s.fS,s.SS,s.X); s.fZ=np.interp(s.fS,s.SS,s.Z); s.fY=np.interp(s.fS,s.SS,s.Y)
        d,i=cKDTree(np.c_[s.fX,s.fZ]).query(q); s.dist=d.reshape(N,N); s.idx=i.reshape(N,N); s.hr=s.fY[s.idx]; s.ss=s.fS[s.idx]
        fT=np.c_[np.gradient(s.fX),np.gradient(s.fZ)]; fT/=np.linalg.norm(fT,axis=1)[:,None]
        s.sgn=np.sign((s.gx-s.fX[s.idx])*(-fT[s.idx,1])+(s.gz-s.fZ[s.idx])*fT[s.idx,0]); s.sgn[s.sgn==0]=1
        dd,ii=cKDTree(np.c_[s.X[::3],s.Z[::3]]).query(q,k=k_ruas); w=1/(dd**2+60)**1.35; base=((s.Y[::3][ii]*w).sum(1)/w.sum(1)).reshape(N,N); s.base=gaussian_filter(base,3.5)
        s.h=s.base+noise(sel,s.seed+3)*bukit*sm(dekat,jauh,s.dist)+noise(40,s.seed+5,3)*kecil*sm(7,34,s.dist)
        s.edge=np.maximum(np.abs(s.gx),np.abs(s.gz)); s.h+=tepi*sm(tepi_dari,512,s.edge)*(.62+.38*np.tanh(noise(11,s.seed+9)))*sm(18,90,s.dist)
        s.rd=np.full((N,N),999.)
    def iris(s,a=5.0,b=17.0,celah=()):
        k=sm(a,b,s.dist); s.deck=np.zeros((N,N),bool)
        for d in s.decks: s.deck|=(s.ss>d[0]+1)&(s.ss<d[1]-1)
        for c in celah: s.deck|=(s.ss>c[0])&(s.ss<c[1])
        s.h=s.hr*(1-k)+s.h*k
    def sungai(s,titik,ys,lebar=(5.0,21),dasar=1.5,seed=77,rapat=2.0,sempit=0.0):
        """parit sungai melewati titik-titik; jalan tetap utuh kecuali di jembatan"""
        rv=np.array(titik,float); u=np.r_[0,np.cumsum(np.hypot(*np.diff(rv,axis=0).T))]; ru=np.arange(0,u[-1],rapat)
        rx=PchipInterpolator(u,rv[:,0])(ru); rz=PchipInterpolator(u,rv[:,1])(ru); ry=PchipInterpolator(u,ys)(ru)
        rd,ri=cKDTree(np.c_[rx,rz]).query(np.c_[s.gx.ravel(),s.gz.ravel()]); rd=rd.reshape(N,N); y=ry[ri].reshape(N,N)
        W=noise(30,seed,2)*1.6; side=sm(lebar[0],lebar[1],rd+W); cut=(y-dasar)*(1-side)+s.h*side
        near=s.dist<7.5; s.h=np.where(near&~s.deck,s.h,np.minimum(s.h,cut)); s.rd=np.minimum(s.rd,rd); return np.c_[rx,ry,rz]
    def rata(s,cx,cz,r,y,f=20):
        dd=np.hypot(s.gx-cx,s.gz-cz); k=sm(r,r+f,dd); s.h=np.where(s.dist<6,s.h,y*(1-k)+s.h*k)
    def pasar(s,jarak=34,r=36):
        s.mkS=s.L-jarak; s.mk=s.at(s.mkS,0); s.rata(s.X[9],s.Z[9],25,s.Y[9]); s.rata(s.mk[0],s.mk[1],r,float(s.Y[s.I(s.mkS)]))
    def selesai_tinggi(s,tetap=None):
        hh=gaussian_filter(s.h,.9); keep=(s.dist<7)|(s.rd<9)
        if tetap is not None: keep|=tetap
        s.h=np.where(keep,s.h,hh).astype(np.float32); s.h.tofile(SRC+'height.raw')
        gy,gx=np.gradient(gaussian_filter(s.h,1.3)); s.slope=np.hypot(gx,gy)
    # ---- cat: bobot 4 tekstur
    def cat_dasar(s,tebing=2,tepi_jalan=1,rimbun=3,batas_rimbun=.35,miring=(.86,1.25)):
        n1=s.n1=noise(60,s.seed+11,3); n2=s.n2=noise(18,s.seed+14,3); s.W=np.zeros((N,N,4)); s.W[...,0]=1
        if rimbun is not None: s.timpa(rimbun,sm(batas_rimbun-.12,batas_rimbun+.12,n2)*(s.dist>7))
        s.timpa(tepi_jalan,1-sm(3.6,7.4,s.dist+n1*.8))
        s.timpa(tebing,sm(miring[0],miring[1],s.slope+n1*.06)*(s.dist>6.2))
        s.timpa(tebing,np.where((s.rd<8.5)&(s.dist>5),np.clip(1.2-s.rd/9,0,1),0))
        for cx,cz,r in [(s.X[9],s.Z[9],23),(s.mk[0],s.mk[1],35)]: s.timpa(tepi_jalan,1-sm(r-6,r+3,np.hypot(s.gx-cx,s.gz-cz)+n1*2))
    def timpa(s,k,a):
        a=np.clip(a,0,1)[...,None]; s.W=s.W*(1-a); s.W[...,k]+=a[...,0]
    def simpan_cat(s,warna=(1,1,1),hangat=1.0,extra=None):
        W=np.stack([gaussian_filter(s.W[...,k],.7) for k in range(4)],-1)
        Image.fromarray((np.clip(W/W.sum(-1,keepdims=True),0,1)*255).astype(np.uint8),'RGBA').save(OUT+'assets/peta/%s_splat.png'%s.id)
        h=s.h; warm=np.clip(noise(12,s.seed+41)*.05,-.08,.08)*hangat
        cav=np.clip((h-gaussian_filter(h,9))*.05,-.16,.12)+np.clip((h-gaussian_filter(h,2.5))*.12,-.10,.10)
        tn=np.stack([1+warm*1.1+cav,1+cav+noise(22,s.seed+31)*.03,1-warm*1.3+cav],-1)*np.clip(1+noise(60,s.seed+35,2)*.03,.9,1.1)[...,None]*np.array(warna)
        if extra is not None: tn=extra(tn)
        rm=np.where(s.deck&(s.dist<9),0,1-sm(3.0,3.75,s.dist))
        Image.fromarray(np.dstack([(np.clip(tn/1.35,0,1)*255),rm*255]).astype(np.uint8),'RGBA').save(OUT+'assets/peta/%s_tint.png'%s.id)
        nav=((s.dist<26)&(s.slope<.85)&(s.rd>9)&~getattr(s,'larang',np.zeros((N,N),bool))).astype(np.uint32); ((1<<22)|(nav<<1)).astype(np.uint32).tofile(SRC+'control.raw')
        np.full((N,N,4),[212,212,212,127],np.uint8).tofile(SRC+'color.raw')
    # ---- pembacaan titik
    def _g(s,v): return int(np.clip(round(v+512),0,1023))
    def H(s,x,z): return float(s.h[s._g(z),s._g(x)])
    def Dd(s,x,z): return float(s.dist[s._g(z),s._g(x)])
    def SL(s,x,z): return float(s.slope[s._g(z),s._g(x)])
    def SR(s,x,z): return float(s.ss[s._g(z),s._g(x)])
    def RD(s,x,z): return float(s.rd[s._g(z),s._g(x)])
    def isi(s,x,z,r): s.grid.setdefault((int(x//12),int(z//12)),[]).append((x,z,r))
    def jauh(s,x,z,r):
        a,b=int(x//12),int(z//12)
        for i in(-1,0,1):
            for j in(-1,0,1):
                for (c,d,e) in s.grid.get((a+i,b+j),()):
                    if (x-c)**2+(z-d)**2<(r+e)**2: return False
        return True
    def taruh(s,k,x,z,yaw,*ekor,r=0,dy=0.0):
        s.props.setdefault(k,[]).append([x,s.H(x,z)+dy,z,yaw,*ekor])
        if r>0: s.isi(x,z,r)
    def sebar(s,kind,num,dmin,dmax,smax,rad,zona=None,smin=.8,smax_=1.3,tries=60,cond=None,sisi=None,dy=-.08,rdmin=9):
        c=0; t=0; rng=s.rng; zona=zona or [(0,s.L)]
        while c<num and t<num*tries:
            t+=1
            if dmax<70:
                zz=zona[rng.integers(len(zona))]; sd=sisi if sisi else rng.choice([-1,1]); x,z=s.at(rng.uniform(*zz),rng.uniform(dmin,dmax)*sd)
            else: x,z=rng.uniform(-480,480,2)
            if abs(x)>505 or abs(z)>505: continue
            d=s.Dd(x,z)
            if not(dmin<d<dmax) or s.SL(x,z)>smax or s.RD(x,z)<rdmin: continue
            q=s.SR(x,z)
            if not any(a<=q<=b for a,b in zona): continue
            if sisi and s.sgn[s._g(z),s._g(x)]!=sisi: continue
            if np.hypot(x-s.X[9],z-s.Z[9])<31 or np.hypot(x-s.mk[0],z-s.mk[1])<44: continue
            if cond and not cond(x,z): continue
            if rad>0 and d<60 and not s.jauh(x,z,rad): continue
            if rad>0 and d<60: s.isi(x,z,rad)
            s.props.setdefault(kind,[]).append([x,s.H(x,z)+dy,z,float(rng.uniform(0,6.28)),float(rng.uniform(smin,smax_))]); c+=1
        return c
    def pagar(s,batas=.021,off=5.0,a=24,b=None,kecuali=()):
        for i in range(int(a/2),s.n-50):
            q=s.SS[i]
            if b and q>b: break
            if any(x<q<y for x,y in kecuali): continue
            if abs(s.curv[i])>batas: o=-np.sign(s.curv[i])*off; x,z=s.X[i]+s.R[i,0]*o,s.Z[i]+s.R[i,1]*o; s.props.setdefault('rail',[]).append([float(x),s.H(x,z),float(z),float(np.arctan2(s.T[i,0],s.T[i,1]))]); s.isi(x,z,.6)
    def patok(s,jarak=9,batas=.021,b=None,kecuali=()):
        for i in range(20,s.n-50,jarak):
            q=s.SS[i]
            if abs(s.curv[i])<=batas and not(b and q>b) and not any(x-4<q<y+4 for x,y,*_ in s.decks) and not any(x<q<y for x,y in kecuali):
                for o in(-4.5,4.5): x,z=s.at(q,o); s.taruh('post',x,z,s.yaw(q))
    def lampu(s,qs,off=4.7):
        sd=1
        for q in qs:
            x,z=s.at(q,off*sd)
            if s.jauh(x,z,.4): s.taruh('lamp',x,z,s.yaw(q)+(np.pi/2 if sd>0 else -np.pi/2),r=.5)
            sd=-sd
    def lubang(s,qs,r=(.95,1.5),d=(.15,.26),lat=2.3):
        o=[]
        for q in qs:
            q=float(q+s.rng.uniform(-9,9)); a=float(s.rng.uniform(-lat,lat)); x,z=s.at(q,a)
            if any(b[0]-4<q<b[1]+4 for b in s.decks): continue
            o.append([x,z,float(s.rng.uniform(*r)),float(s.rng.uniform(*d)),q,a])
        return o
    def seberang(s,q,kind,off=7.5,maju=3): return {'s':float(q),'a':[*map(float,s.at(q,-off))],'b':[*map(float,s.at(q+maju,off))],'kind':kind}
    def kawanan(s,q): return {'s':float(q),'p':[[*map(float,s.at(q+dx,o))] for dx,o in((0,9),(4,-9),(9,10),(13,-10))]}
    def simpan(s,**kw):
        k=lambda v:float(round(v,1))
        d=dict(length=s.L,step=2.0,pts=np.c_[s.X,s.Y,s.Z].round(3).tolist(),marks={a:k(v) for a,v in s.m.items()},decks=[[k(x[0]),k(x[1]),*x[2:]] for x in s.decks],
            holes=[],bumps=[],cross=[],monkeys=[],cows=[],slides=[],zona=[],aspal=[[0,0]],rambu=[],bahaya=[],tanah=[],tex=s.tex,
            market=[float(s.mk[0]),float(s.Y[s.I(s.mkS)]),float(s.mk[1]),float(s.mkS)],props={a:[[round(float(v),3) for v in r] for r in q] for a,q in s.props.items()})
        d.update(kw); json.dump(d,open(OUT+'data/%s/world.json'%s.id,'w'),separators=(',',':'))
        print({a:len(v) for a,v in s.props.items()},'tinggi %.0f..%.0f'%(s.h.min(),s.h.max()))
    def gambar(s,air=None,extra=None):
        h=s.h; g=np.gradient(gaussian_filter(h,1)); sh=np.clip(.62-(g[1]*.55+g[0]*.45),.15,1.1); hn=(h-h.min())/(h.max()-h.min())
        W=s.W/s.W.sum(-1,keepdims=True); warna={'grass':(.45,.62,.36),'dirt':(.62,.48,.34),'rock':(.56,.58,.58),'lush':(.30,.48,.30),'pasir':(.88,.78,.56),'abu':(.40,.38,.38),'semen':(.60,.60,.62),'basal':(.24,.22,.23)}
        c=sum(W[...,k:k+1]*np.array(warna.get(s.tex[k],(.5,.5,.5))) for k in range(4))*(sh*(.75+.4*hn))[...,None]
        if air is not None: c[air]=[.25,.5,.7]
        c[s.dist<3.8]=[.2,.2,.24]; c[(s.dist<3.8)&s.deck]=[.7,.5,.3]
        im=Image.fromarray((np.clip(c,0,1)*255).astype(np.uint8)); dr=ImageDraw.Draw(im)
        for r in s.props.get('house',[]): dr.rectangle((r[0]+509,r[2]+509,r[0]+515,r[2]+515),fill=(220,90,50))
        for kk,cl in(('tree',(30,80,30)),('jungle',(20,60,20)),('pine',(20,70,60)),('palm',(120,170,40)),('mati',(90,60,50)),('batu_hitam',(20,20,20))):
            for r in s.props.get(kk,[]): dr.point((r[0]+512,r[2]+512),fill=cl)
        for q in range(0,int(s.L),200): x,z=s.at(q,0); dr.text((x+516,z+506),str(q),fill=(255,255,0))
        if extra: extra(dr)
        im.save(SRC+'pratinjau_%s.png'%s.id)
