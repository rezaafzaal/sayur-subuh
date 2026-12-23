import os
# Tekstur tanah tambahan: pasir, abu, basal, semen, humus
import re
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'gen_tex.py')).read()
exec(src[:src.index('# rumput')])
which=None
# pasir pantai dengan riak angin
i=mix((226,200,148),(240,220,172),fn(40,51)); h=fn(26,52)*.4
rip=np.sin((yy*1.0+22*(fn(30,53)-.5)*2+xx*.12)*2*np.pi/ (M/22.0)); i+= (rip[...,None]*5.5)*np.array([1,.95,.8]); h+=rip*.10
strokes(i,h,420,[(232,206,156),(246,228,184),(216,190,140)],(20,46),(3,7),54,(0.05,.16),(.2,.45)); strokes(i,h,130,[(250,244,228),(190,164,120),(214,150,120)],(2,5),(2,4),55,None,(.7,.95),(.7,1.)); save('pasir',i,h,.97,1.3)
# abu vulkanik
i=mix((112,106,106),(142,134,130),fn(34,61)); h=fn(18,62)*.5
strokes(i,h,620,[(104,98,98),(128,121,118),(152,144,138)],(18,40),(5,11),63,(0,.6),(.2,.45)); strokes(i,h,260,[(84,78,80),(166,158,150)],(6,14),(2,4),64,None,(.35,.65)); strokes(i,h,170,[(70,64,66),(96,90,90),(178,170,162)],(3,8),(3,7),65,None,(.7,.95),(.8,1.)); save('abu',i,h,.97,1.8)
# basal: batu hitam bersudut
r=np.random.default_rng(71); pts=r.uniform(0,M,(90,2)); sh=r.uniform(0,1,90); pt=np.concatenate([pts+[a*M,b*M] for a in(-1,0,1) for b in(-1,0,1)]); wob=np.dstack([xx+22*(fn(16,72)-.5),yy+22*(fn(16,73)-.5)]).reshape(-1,2)
d,k=cKDTree(pt).query(wob,k=2); e=(d[:,1]-d[:,0]).reshape(M,M); c=sh[k[:,0]%90].reshape(M,M); gd=((wob[:,1]-pt[k[:,0],1])/40).reshape(M,M)
i=mix((58,54,58),(96,90,92),np.clip(c*.7+.15-gd*.28,0,1)); ed=np.clip(1-e/5,0,1); i=i*(1-ed[...,None]*.45); hi=np.clip(1-np.abs(e-8)/4,0,1)*np.clip(-gd+.2,0,1); i+=hi[...,None]*20; h=np.clip(e/22,0,1)*.7+c*.3; save('basal',i,h,.85,2.2)
# trotoar: ubin beton
T=M/8.0; ux=np.floor(xx/T); uy=np.floor(yy/T); hs=lambda a,b:np.modf(np.abs(np.sin(a*12.98+b*78.2)*43758.5))[0]; tone=hs(ux%8,uy%8)
i=mix((168,164,158),(192,187,178),np.clip(fn(20,81)*.6+tone*.4,0,1)); gx=np.minimum(xx%T,T-xx%T); gy=np.minimum(yy%T,T-yy%T); gp=np.clip(1-np.minimum(gx,gy)/2.6,0,1); i=i*(1-gp[...,None]*.34); h=(1-gp)*.6+tone*.2+fn(6,82)*.2
strokes(i,h,240,[(158,153,146),(202,197,188),(146,150,140)],(8,22),(2,5),83,None,(.12,.3)); save('semen',i,h,.93,1.6)
# humus hutan: tanah gelap dan daun gugur
i=mix((86,68,48),(112,88,58),fn(32,91)); h=fn(18,92)*.5
strokes(i,h,600,[(78,62,44),(104,82,54),(70,80,46)],(14,30),(4,9),93,None,(.25,.5)); strokes(i,h,620,[(150,104,54),(176,130,64),(120,72,42),(96,112,56),(196,160,84)],(5,11),(2.4,4.6),94,None,(.55,.9),(.5,1.)); save('humus',i,h,.97,2.0)
s=Image.new('RGB',(1280,512))
for a,n in enumerate(['pasir','abu','basal','semen','humus']): s.paste(Image.open(OUT+n+'_a.png').convert('RGB').resize((256,256)),(a*256,0)); s.paste(Image.open(OUT+n+'_n.png').convert('RGB').resize((256,256)),(a*256,256))
s.save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'tex2.png'))
