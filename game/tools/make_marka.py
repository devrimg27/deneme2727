"""Logo ve simge: tools/logo_kaynak.png (oyun sahibinin verdiği resim) zemininden ayrılır, simge aynı arabadan kurulur.
game klasöründe: python -I tools/make_marka.py   (opencv-python-headless ister)"""
import cv2, numpy as np
SRC = "tools/logo_kaynak.png"
im=cv2.imread(SRC); H,W=im.shape[:2]
f=im.astype(np.float32)
# Zemin yumuşaktır, logo keskin: ayrıntısı olan yerler kesin logo.
g=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY); lap=np.abs(cv2.Laplacian(cv2.GaussianBlur(g,(3,3),0),cv2.CV_32F))
e=(cv2.GaussianBlur(lap,(0,0),2)>5).astype('uint8')
fill=cv2.morphologyEx(e,cv2.MORPH_CLOSE,np.ones((25,25),'uint8'))
n,l,st,_=cv2.connectedComponentsWithStats(fill); k=1+np.argmax(st[1:,4]); s=(l==k).astype('uint8')
c,_=cv2.findContours(s,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE); s=np.zeros_like(s); cv2.drawContours(s,c,-1,1,-1)
d9=cv2.morphologyEx(e,cv2.MORPH_CLOSE,np.ones((7,7),'uint8')); sure=cv2.erode(s,np.ones((71,71),'uint8'))|(cv2.erode(d9,np.ones((9,9),'uint8'))&s); far=cv2.dilate(s,np.ones((9,9),'uint8'))
m=np.full((H,W),cv2.GC_BGD,'uint8'); m[far>0]=cv2.GC_PR_BGD; m[(s>0)&(d9>0)]=cv2.GC_PR_FGD; m[(s>0)&(d9==0)]=cv2.GC_PR_BGD; m[sure>0]=cv2.GC_FGD
cv2.setRNGSeed(1)
cv2.grabCut(im,m,None,np.zeros((1,65)),np.zeros((1,65)),4,cv2.GC_INIT_WITH_MASK)
a=np.isin(m,(1,3)).astype('uint8')
a=cv2.morphologyEx(a,cv2.MORPH_OPEN,np.ones((5,5),'uint8'))
n,l,st,_=cv2.connectedComponentsWithStats(a); a=(l==1+np.argmax(st[1:,4])).astype('uint8')
c,_=cv2.findContours(a,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE); a=np.zeros_like(a); cv2.drawContours(a,c,-1,1,-1)
al=np.clip((cv2.GaussianBlur(a.astype(np.float32),(0,0),1.6)-.35)/.45,0,1)
CUT=np.dstack([im,(al*255).astype('uint8')])

# --- Simge ---
c=CUT.astype(np.float32); N=1024
def over(bg,im,a): return bg*(1-a[...,None])+im*a[...,None]
yy,xx=np.mgrid[0:N,0:N].astype(np.float32)
r=np.hypot((xx-512)/620,(yy-470)/600); k=np.clip(1-r,0,1)[...,None]
bg=np.array([28,17,9.])*(1-k)+np.array([112,66,28.])*k
warm=np.exp(-(((xx-512)/400)**2+((yy-520)/330)**2))[...,None]; bg=bg*(1-.55*warm)+np.array([14,98,226.])*.55*warm
gl=np.exp(-(((xx-512)/430)**2+((yy-800)/110)**2))[...,None]; bg=bg+gl*np.array([8,70,190.])*.5
fg=np.zeros((N,N,4),np.float32)
def put(im,a):
    A=fg[...,3]; o=a+A*(1-a); 
    fg[...,:3]=np.where(o[...,None]>0,(im*a[...,None]+fg[...,:3]*(A*(1-a))[...,None])/np.maximum(o,1e-6)[...,None],0); fg[...,3]=o
def aa(poly):
    m=np.zeros((N,N),'uint8'); cv2.fillPoly(m,[np.int32(np.array(poly)*16)],255,cv2.LINE_AA,4); return m.astype(np.float32)/255
# Araba ve gösterge
x0,x1,y0,y1=385,1130,34,412; s=float(1.14); w=int((x1-x0)*s); h=int((y1-y0)*s)
p=cv2.resize(c[y0:y1,x0:x1],(w,h),interpolation=cv2.INTER_CUBIC).clip(0,255)
b=cv2.GaussianBlur(p,(0,0),1.2); p[...,:3]=(p[...,:3]*1.35-b[...,:3]*.35).clip(0,255)
X=int(88); Y=int(330)
Px,Py=np.meshgrid(np.arange(w)/s+x0,np.arange(h)/s+y0)
# yalnız gösterge dairesi ve araba kalsın, anahtar ve piston gitsin
arc=np.hypot((Px-808)/1.0,(Py-338)/1.0)
car=np.zeros((h,w),'uint8')
P=[(395,420),(388,335),(405,300),(440,268),(456,250),(455,226),(480,219),(520,222),(528,238),(600,176),(690,160),(850,160),(930,178),(985,235),(990,222),(1040,224),(1050,240),(1045,252),(1070,270),(1108,300),(1124,340),(1120,420)]
cv2.fillPoly(car,[np.int32([((a-x0)*s,(b-y0)*s) for a,b in P])],255,cv2.LINE_AA)
car=cv2.GaussianBlur(car.astype(np.float32)/255,(0,0),1.5)
g=np.clip((299-arc)/1.5+.5,0,1)
def place(a,flip=False):
    L=np.zeros((N,N,3),np.float32); A=np.zeros((N,N),np.float32); y=Y+h-2 if flip else Y
    k=min(h,N-y); im,aa_=(p[::-1],a[::-1]) if flip else (p,a)
    L[y:y+k,X:X+w]=im[:k,:,:3]; A[y:y+k,X:X+w]=aa_[:k]; return L,A
base=p[...,3]/255

# Altın ok: arabanın altından geçip sağda yükselir
def bez(p,u): 
    a,b,c,d=[np.array(q,float) for q in p]; u=u[:,None]
    return (1-u)**3*a+3*(1-u)**2*u*b+3*(1-u)*u*u*c+u**3*d
CP=[(330,640),(640,640),(800,520),(838,300)]
u=np.linspace(0,1,160); q=bez(CP,u); d=np.gradient(q,axis=0); d/=np.linalg.norm(d,axis=1)[:,None]; n=np.stack([-d[:,1],d[:,0]],1)
wd=62+0*u
def arrow(g):
    e=q[-1]; dd=d[-1]; nn=n[-1]; hw=138+g*1.5; hl=170+g*1.6; b=e-dd*g*.6
    pts=list(q+n*(wd+g)[:,None])+[b+nn*hw, b+dd*(hl+g*.6), b-nn*hw]+list((q-n*(wd+g)[:,None])[::-1])
    return aa(pts)
col=lambda *v: np.ones((N,N,3),np.float32)*np.array(v,np.float32)
put(*place(base*g)); A0=arrow(26); put(col(6,6,8),cv2.GaussianBlur(A0,(0,0),1)); put(col(20,22,170),arrow(16)); put(col(8,8,10),arrow(8))
A1=arrow(0); dist=cv2.distanceTransform((A1>.5).astype('uint8'),cv2.DIST_L2,5)
hs=cv2.GaussianBlur(np.minimum(dist,22),(0,0),4); gx=cv2.Sobel(hs,cv2.CV_32F,1,0,scale=.125); gy=cv2.Sobel(hs,cv2.CV_32F,0,1,scale=.125)
lit=np.clip(.5+(gx*.55+gy*.85)*.6,0,1); v=np.clip((yy-300)/560,0,1)
lo=np.array([10,105,205.]); mi=np.array([30,185,250.]); hi=np.array([190,245,255.])
G=np.where((lit<.5)[...,None],lo*.6+(mi-lo*.6)*(lit*2)[...,None],mi+(hi-mi)*((lit-.5)*2)[...,None])*(1.06-.28*v)[...,None]
put(G.clip(0,255).astype(np.float32),A1)
# Islak zeminde yansıma ve araba en önde
Lr,Ar=place(base*car,True); fade=np.clip(1-(yy-(Y+h))/150,0,1)**1.6*.5; put(cv2.GaussianBlur(Lr,(0,0),3),Ar*fade)
sil=place(base*car)[1]; blk=np.clip(cv2.GaussianBlur(cv2.dilate(sil,np.ones((17,17),'uint8')),(0,0),1.5),0,1); blk[Y+h:]=0
put(col(5,5,6),blk); put(*place(base*car))
line=np.exp(-((yy-(Y+h))/5)**2)*np.clip(1-np.abs(xx-512)/500,0,1)**.5; put(col(60,190,255),line*.95)
F=np.dstack([fg[...,:3],fg[...,3]*255]).clip(0,255)
fgi=F.astype('uint8')
sh=cv2.GaussianBlur(np.roll(fg[...,3],14,0),(0,0),18)*.6
full=over(over(bg,np.zeros_like(bg),sh),fg[...,:3],fg[...,3]).clip(0,255).astype('uint8')
bgi=bg.clip(0,255).astype('uint8')
def small(q,k): return cv2.resize(q,(k,k),interpolation=cv2.INTER_AREA)
W_=lambda n,q: cv2.imwrite(n,q,[cv2.IMWRITE_PNG_COMPRESSION,9])
W_('icon1024.png',full); W_('icon512.png',small(full,512)); W_('icon.png',small(full,192))
# Android simgeyi yuvarlak da kesebilir: ön katman ortadaki güvenli alana sığar.
k=256; pre=fgi.astype(np.float32); pre[...,:3]*=pre[...,3:]/255; q=small(pre,k); q[...,:3]/=np.maximum(q[...,3:]/255,1e-3)
f4=np.zeros((432,432,4),'uint8'); o=(432-k)//2; f4[o-6:o-6+k,o:o+k]=q.clip(0,255); W_('icon_fg.png',f4); W_('icon_bg.png',small(bgi,432))

# Oyundaki logo: boşluksuz, 1100 piksel. Açılış resminde biraz pay bırakılır.
ys,xs=np.where(CUT[...,3]>8); L=CUT[ys.min():ys.max()+1,xs.min():xs.max()+1].astype(np.float32); L[...,:3]*=L[...,3:]/255
def fit(w):
    r=cv2.resize(L,(w,round(L.shape[0]*w/L.shape[1])),interpolation=cv2.INTER_AREA); r[...,:3]/=np.maximum(r[...,3:]/255,1e-3); return r.clip(0,255).astype('uint8')
W_('kapak/logo.png',fit(1100)); a=fit(1060); s_=np.zeros((640,1100,4),'uint8'); y=(640-a.shape[0])//2; s_[y:y+a.shape[0],20:1080]=a; W_('kapak/splash.png',s_)
# Google Play kapak resmi: 1024 x 500
b=cv2.GaussianBlur(cv2.resize(cv2.imread(SRC),(1024,683))[90:590],(0,0),60).astype(np.float32)*.45; a=fit(820).astype(np.float32); y=(500-a.shape[0])//2; al=a[...,3:]/255; b[y:y+a.shape[0],102:922]=b[y:y+a.shape[0],102:922]*(1-al)+a[...,:3]*al
W_('tools/magaza_kapak.png',b.clip(0,255).astype('uint8'))
