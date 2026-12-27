"""bake_env.gd'nin çektiği 6 kareyi tek geniş resme çevirir: python3 -I make_env.py KARELER ../env
Değer: (sRGB)^2.2 * 4 = ışık. Bulanık kopyalar mip katmanlarından gelir."""
import sys,numpy as np
from PIL import Image,ImageFilter
D,O=sys.argv[1:3]; W,H=1024,512
for k in('sokak','garaj','depo'):
    F={d:np.asarray(Image.open(f'{D}/{k}_{d}.png').convert('RGB')).astype(np.float32) for d in('px','nx','py','ny','pz','nz')}; n=F['px'].shape[0]
    u,v=np.meshgrid((np.arange(W)+.5)/W,(np.arange(H)+.5)/H); a=(u-.5)*2*np.pi; t=v*np.pi
    d=np.stack([np.sin(a)*np.sin(t),np.cos(t),-np.cos(a)*np.sin(t)],-1); out=np.zeros((H,W,3),np.float32)
    A=np.abs(d); m=A.argmax(-1); x,y,z=d[...,0],d[...,1],d[...,2]
    def put(sel,f,sx,sy,q):
        i=np.clip((sx/q*.5+.5)*n,0,n-1).astype(int); j=np.clip((.5-sy/q*.5)*n,0,n-1).astype(int); out[sel]=F[f][j[sel],i[sel]]
    put((m==0)&(x>0),'px',z,y,A[...,0]+1e-9); put((m==0)&(x<=0),'nx',-z,y,A[...,0]+1e-9)
    put((m==2)&(z>0),'pz',-x,y,A[...,2]+1e-9); put((m==2)&(z<=0),'nz',x,y,A[...,2]+1e-9)
    # yukarı bakarken üst: +z*-1 = kuzey (-z); aşağı bakarken üst: +z
    put((m==1)&(y>0),'py',-x*-1,-z,A[...,1]+1e-9); put((m==1)&(y<=0),'ny',-x,z,A[...,1]+1e-9)
    Image.fromarray(out.astype(np.uint8)).filter(ImageFilter.GaussianBlur(.6)).save(f'{O}/yansima_{k}.jpg',quality=88)
