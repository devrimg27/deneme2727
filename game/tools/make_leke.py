# Leke dokusu: kırmızı saçak akıntısı, yeşil duvar dibi sıçraması, mavi pencere altı akıntısı. Kaynak: ambientCG (CC0) Leaking001-009.
from PIL import Image
import numpy as np, sys, os
SEHIR=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','models','sehir')
D=sys.argv[1]+'/'   # indirilip açılan ambientCG klasörleri (Leaking001_1K-JPG.zip -> Leaking001/)
def o(i): return np.asarray(Image.open(D+'%s/%s_1K-JPG_Opacity.jpg'%(i,i)).convert('L')).astype('f')/255
def fit(a,w,h): return np.asarray(Image.fromarray((a*255).astype('u1')).resize((w,h),Image.LANCZOS)).astype('f')/255
N=1024
r=np.zeros((N,N),'f')
a=np.concatenate([fit(o('Leaking001'),512,N),fit(o('Leaking004')[:,::-1],512,N)],1)
b=np.concatenate([fit(o('Leaking005'),1024,N)],1)
r=np.clip(a*.9+b*.35,0,1)
# iki parçanın eki yumuşasın
def seam(m,at,w=40):
    m=np.roll(m,-at+w,1); t=np.linspace(0,1,2*w)[None]; mir=m[:,:2*w][:,::-1]; k=1-np.abs(t*2-1); m[:,:2*w]=m[:,:2*w]*(1-k*.5)+mir*k*.5; return np.roll(m,at-w,1)
r=seam(seam(r,512),0)
g=np.zeros((N,N),'f'); s=np.concatenate([fit(o('Leaking007'),512,N),fit(o('Leaking008'),512,N)],1); g=seam(seam(np.maximum(s,.8*np.roll(fit(o('Leaking009'),1024,N),300,1)),512),0)
sl=[fit(o(i),256,N) for i in('Leaking003','Leaking005','Leaking001','Leaking004')]
x=np.linspace(-1,1,256)[None]; edge=.25+.75*np.abs(x)**3   # su denizliğin iki ucundan süzülür
v=np.linspace(0,1,N)[:,None]
# yalnız birkaç belirgin akıntı kalsın; zemini sıfır olsun ki pencere genişliğinde kesilince dörtgen görünmesin
rng=np.random.default_rng(5); env=np.zeros((1,N),'f'); X=np.arange(N)
for c in rng.uniform(0,N,34):
    d=np.abs(X-c); d=np.minimum(d,N-d); env[0]=np.maximum(env[0],rng.uniform(.4,1)*np.exp(-(d/rng.uniform(4,13))**2))
L=1-np.clip(v/np.clip(.35+.65*env,0,1),0,1)**2
bb=np.clip(np.concatenate(sl,1)*1.6+.25,0,1)*env*L
im=np.stack([r,g,bb],2)
Image.fromarray((np.clip(im,0,1)*255).astype('u1')).save(os.path.join(SEHIR,'leke.jpg'),quality=90)
