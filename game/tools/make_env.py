"""bake_env.gd'nin çektiği 6 kareyi tek geniş resme çevirir: python3 -I make_env.py KARELER ../env
Değer: (sRGB)^2.2 * 4 = ışık. Bulanık kopyalar mip katmanlarından gelir."""
import sys,numpy as np
from PIL import Image,ImageFilter
D,O=sys.argv[1:3]; W,H=1024,512
for k in sys.argv[3:] or('sokak','garaj','depo'):
    F={d:np.asarray(Image.open(f'{D}/{k}_{d}.png').convert('RGB')).astype(np.float32) for d in('px','nx','py','ny','pz','nz')}; n=F['px'].shape[0]
    u,v=np.meshgrid((np.arange(W)+.5)/W,(np.arange(H)+.5)/H); a=(u-.5)*2*np.pi; t=v*np.pi
    d=np.stack([np.sin(a)*np.sin(t),np.cos(t),-np.cos(a)*np.sin(t)],-1); out=np.zeros((H,W,3),np.float32)
    A=np.abs(d); m=A.argmax(-1); x,y,z=d[...,0],d[...,1],d[...,2]
    def put(sel,f,sx,sy,q):
        i=np.clip((sx/q*.5+.5)*n,0,n-1).astype(int); j=np.clip((.5-sy/q*.5)*n,0,n-1).astype(int); out[sel]=F[f][j[sel],i[sel]]
    put((m==0)&(x>0),'px',z,y,A[...,0]+1e-9); put((m==0)&(x<=0),'nx',-z,y,A[...,0]+1e-9)
    put((m==2)&(z>0),'pz',-x,y,A[...,2]+1e-9); put((m==2)&(z<=0),'nz',x,y,A[...,2]+1e-9)
    # yukarı bakarken üst: +z*-1 = kuzey (-z); aşağı bakarken üst: +z
    put((m==1)&(y>0),'py',-x,-z,A[...,1]+1e-9); put((m==1)&(y<=0),'ny',-x,z,A[...,1]+1e-9)
    if k=='sokak':
        # Çekim koyu lacivert gök verir; gözün gördüğü gök daha açık ve solgundur.
        q=(out/255)**2.2; g=q.mean(-1,keepdims=True); s=np.clip((out[...,2:]-out[...,:1]*1.15)/60,0,1)*(v[...,None]<.5); q=(q*(1-s)+(q*.5+g*.5)*1.9*s+.012*s)
        q=q/(1+1.1*q); out=np.clip(q**(1/2.2),0,1)*255 # güneşli bulut boyayı beyaza boğmasın
    Image.fromarray(out.astype(np.uint8)).filter(ImageFilter.GaussianBlur(.6)).save(f'{O}/yansima_{k}.jpg',quality=88)
