import os
# Tekstur tanah bergaya lukisan: sapuan kuas berulang tanpa sambungan
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
OUT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/'+'assets/tex/'; M=512
yy,xx=np.mgrid[0:M,0:M].astype(float)
def fn(sig,sd):
    g=gaussian_filter(np.random.default_rng(sd).standard_normal((M,M)),sig,mode='wrap'); return (g-g.min())/(g.max()-g.min())
def strokes(img,hgt,n,cols,L,W,seed,ang=None,alpha=(.35,.8),hh=(.3,1.)):
    r=np.random.default_rng(seed)
    for k in range(n):
        cx,cy=r.uniform(0,M,2); l=r.uniform(*L); w=r.uniform(*W); a=r.uniform(0,np.pi) if ang is None else r.normal(*ang); c=np.array(cols[r.integers(len(cols))],float)*r.uniform(.93,1.07); al=r.uniform(*alpha)
        R=int(l+3); ys=np.arange(int(cy)-R,int(cy)+R+1); xs=np.arange(int(cx)-R,int(cx)+R+1); X,Y=np.meshgrid(xs-cx,ys-cy); u=X*np.cos(a)+Y*np.sin(a); v=-X*np.sin(a)+Y*np.cos(a)
        taper=np.clip(1-(u/l)**2,0,1)**.6; m=np.clip((w*taper-np.abs(v))/1.4+.5,0,1)*(np.abs(u)<l)*al
        iy=ys%M; ix=xs%M; g=np.ix_(iy,ix); img[g]=img[g]*(1-m[...,None])+c*m[...,None]; h=r.uniform(*hh); hgt[g]=hgt[g]*(1-m)+h*m
def save(name,img,hgt,rough,bump):
    h=(hgt-hgt.min())/(hgt.max()-hgt.min()); Image.fromarray(np.dstack([np.clip(img,0,255),h*255]).astype(np.uint8)).save(OUT+name+'_a.png')
    hs=gaussian_filter(h,1.0,mode='wrap'); gy=np.roll(hs,-1,0)-np.roll(hs,1,0); gx=np.roll(hs,-1,1)-np.roll(hs,1,1); v=np.dstack([-gx*bump,gy*bump,np.ones_like(h)]); v/=np.linalg.norm(v,axis=2,keepdims=True)
    Image.fromarray(np.dstack([(v*.5+.5)*255,np.full((M,M),rough*255)]).astype(np.uint8)).save(OUT+name+'_n.png')
mix=lambda a,b,t:np.array(a,float)*(1-t[...,None])+np.array(b,float)*t[...,None]
# rumput
i=mix((78,134,62),(98,156,70),fn(30,1)); h=fn(14,2)*.4
strokes(i,h,900,[(70,124,60),(88,146,66),(106,164,74)],(18,34),(4,8),3,(np.pi/2,.5),(.25,.5)); strokes(i,h,1700,[(120,178,80),(134,190,86),(82,140,62),(62,114,56)],(9,17),(1.6,3.2),4,(np.pi/2,.45),(.4,.8)); save('grass',i,h,.96,1.6)
# rimbun
i=mix((52,104,62),(66,122,62),fn(34,11)); h=fn(14,12)*.4
strokes(i,h,900,[(46,96,60),(62,116,62),(76,132,66)],(16,30),(5,10),13,None,(.25,.5)); strokes(i,h,1500,[(88,146,70),(102,156,76),(44,90,58),(124,138,66)],(7,14),(2,4),14,None,(.4,.75)); save('lush',i,h,.96,1.6)
# tanah
i=mix((150,114,74),(174,136,92),fn(36,21)); h=fn(20,22)*.5
strokes(i,h,700,[(140,100,70),(166,122,84),(182,140,98)],(20,44),(5,11),23,(0,.5),(.2,.45)); strokes(i,h,420,[(190,150,108),(132,94,66)],(8,18),(2,4),24,(0,.6),(.3,.6)); 
r=np.random.default_rng(25)
strokes(i,h,150,[(196,176,150),(168,150,130),(120,92,70)],(3,7),(3,6),26,None,(.7,.95),(.8,1.)); save('dirt',i,h,.97,1.8)
# batu bersudut
r=np.random.default_rng(31); pts=r.uniform(0,M,(110,2)); sh=r.uniform(0,1,110); pt=np.concatenate([pts+[a*M,b*M] for a in(-1,0,1) for b in(-1,0,1)]); wob=np.dstack([xx+18*(fn(16,32)-.5),yy*1.0+18*(fn(16,33)-.5)]).reshape(-1,2)
d,k=cKDTree(pt).query(wob,k=2); e=(d[:,1]-d[:,0]).reshape(M,M); c=sh[k[:,0]%110].reshape(M,M); gdir=((wob[:,1]-pt[k[:,0],1])/40).reshape(M,M)
i=mix((106,112,114),(156,160,154),np.clip(c*.7+.15-gdir*.28,0,1)); ed=np.clip(1-e/5,0,1); i=i*(1-ed[...,None]*.33); hi=np.clip(1-np.abs(e-8)/4,0,1)*np.clip(-gdir+.2,0,1); i+=hi[...,None]*22; h=np.clip(e/22,0,1)*.7+c*.3
strokes(i,h,260,[(134,140,112),(120,130,100)],(8,18),(3,7),34,(0,.6),(.15,.4)); save('rock',i,h,.9,2.2)
# derau aspal & air
g=np.dstack([fn(3,41),fn(9,42),fn(24,43)]); Image.fromarray((g*255).astype(np.uint8)).save(OUT+'noise.png')
s=Image.new('RGB',(1024,512)); 
for a,n in enumerate(['grass','lush','dirt','rock']): s.paste(Image.open(OUT+n+'_a.png').convert('RGB').resize((256,256)),(a*256,0)); s.paste(Image.open(OUT+n+'_n.png').convert('RGB').resize((256,256)),(a*256,256))
s.save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'tex.png'))
