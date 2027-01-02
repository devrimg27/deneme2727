"""Yol yamalarının kenarı: kalın siyah çerçeve yerine ince, kesik, tozlu bir ek izi. Yalnız yuzey.jpg'nin 16. katmanını değiştirir.
python -I tools/yol_yamasi.py <eski yuzey.jpg> <yeni yuzey.jpg>"""
import sys, numpy as np
from PIL import Image
im=Image.open(sys.argv[1]); qt=im.quantization; a=np.asarray(im.convert('RGB')).astype(float)/255; S=1024
base=np.asarray(Image.fromarray((a[:S]*255).astype('u1')).resize((512,512),Image.LANCZOS)).astype(float)/255
def noise(k,seed,n=4):
    g=np.random.default_rng(seed); o=np.zeros((512,512)); amp=1; t=0
    for i in range(n):
        o+=np.asarray(Image.fromarray((g.random((k,k))*255).astype('u1')).resize((512,512),Image.BICUBIC))/255*amp; t+=amp; amp/=2; k*=2
    return o/t
def sm(x,lo,hi): t=np.clip((x-lo)/(hi-lo),0,1); return t*t*(3-2*t)
def kare(r,seed,ton,iz):
    yy,xx=np.mgrid[0:512,0:512].astype(float); xx+=14*(noise(7,seed)-.5)+5*(noise(50,seed+1)-.5); yy+=14*(noise(7,seed+2)-.5)+5*(noise(50,seed+3)-.5)
    d=r-np.maximum(abs(xx-256),abs(yy-256))                       # içeride artı
    ic=sm(d,-3,5)[...,None]; n=noise(5,seed+4)[...,None]
    o=base*(1-ic)+base.mean()*ton*(.55+.45*base/base.mean())*(.88+.24*n)*ic
    k=np.exp(-(d/3.2)**2)*sm(noise(9,seed+5),.38,.62)*iz           # ek izi: ince ve yer yer kopuk
    o*=(1-k)[...,None]
    t=np.exp(-((d+9)/9)**2)*sm(noise(14,seed+6),.45,.7)*.14        # kenarda toplanan toz
    return o*(1-t[...,None])+np.array([.44,.42,.38])*t[...,None]
L=a[16*S:17*S].copy()
yy,xx=np.mgrid[0:512,0:512]; m=sm(np.hypot(xx-256,yy-256),121,127)[...,None]
L[:512,:512]=L[:512,:512]*(1-m)+kare(176,40,1.16,.45)*m            # rögarın beton çerçevesi
L[512:,512:]=kare(226,60,.74,.5)
a[16*S:17*S]=L; Image.fromarray((a.clip(0,1)*255+.5).astype('u1')).save(sys.argv[2],qtables=qt,subsampling=im.layer and 2)
