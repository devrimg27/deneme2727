"""Oyundaki bitmiş araba modellerinin dış hattını ölçüp üstüne oturan modifiye parçaları çizer: models/kit_AD.glb
Kullanım: python3 -I make_kits.py ../models ../models ad ad...   (ad verilmezse hepsi)
Parçalar: kitdudak ön dudak, kityan yan etek, kitdifuzor arka difüzör, kitkanat kanat, kithava kaput hava girişi, kitsis sis farı."""
import sys,os,json
import numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
NAMES=sys.argv[3:]; sys.argv=sys.argv[:3]+['-']
import carlib,convert_cars as cc
from carsdf import unit,face,rbox,rot,tube,lathe
from scipy.spatial import ConvexHull
from scipy.ndimage import gaussian_filter1d
OUT=cc.OUT; R=np.random.default_rng(3)
CARS=['cekirge','poyraz','yoruk','lodos','kervan','fistik','ruzgar','yayla','karayel','kafile','atmaca','bozkir','kasirga','firtina','simsek','doruk','keci','makam','minibus','akbaba']

def dots(T,step=.018):
    """Yüzeye eşit sıklıkta nokta serper."""
    a=np.linalg.norm(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]),axis=1)/2; n=int(a.sum()/step**2); k=R.choice(len(T),n,p=a/a.sum()); u,v=R.random((2,n)); f=u+v>1; u[f],v[f]=1-u[f],1-v[f]
    return np.r_[T[k,0]+(T[k,1]-T[k,0])*u[:,None]+(T[k,2]-T[k,0])*v[:,None],T.reshape(-1,3)]
def ring(P,close,n=64):
    """Plandaki dış hattın yarısı (z>=0), burundan yana. close: +1 ön, -1 arka."""
    q=np.r_[P[:,[0,2]],P[:,[0,2]]*[1,-1]]; h=q[ConvexHull(q).vertices]; h=np.r_[h,h[:1]]; d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(h,axis=0),axis=1))]; t=np.linspace(0,d[-1],1200)[:-1]; h=np.c_[np.interp(t,d,h[:,0]),np.interp(t,d,h[:,1])]
    h=h[h[:,1]>=0]; a=np.arctan2(h[:,1],(h[:,0]-(h[:,0]*close).min()*close)*close); h=h[np.argsort(a)]; h[0,1]=0; d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(h,axis=0),axis=1))]; t=np.linspace(0,d[-1],n)
    h=np.c_[np.interp(t,d,h[:,0]),np.interp(t,d,h[:,1])]; m=np.r_[h[:0:-1]*[1,-1],h]; m=gaussian_filter1d(m,1.6,axis=0,mode='nearest'); return m
def loft(path,y,sec):
    """Plandaki hat boyunca kesit: sec (dışa, yukarı) kapalı çokgen."""
    t=unit(np.gradient(path,axis=0)); o=np.c_[t[:,1],-t[:,0]]; o*=np.sign((o*(path-path.mean(0))).sum())
    A=np.stack([np.c_[path[:,0]+o[:,0]*a,np.broadcast_to(y,len(path))+b,path[:,1]+o[:,1]*a] for a,b in sec],1); T=[]; k=len(sec)
    for i in range(k):
        p,q=A[:,i],A[:,(i+1)%k]; e=np.subtract(sec[(i+1)%k],sec[i]); nn=unit(np.array([e[1],-e[0]])); mid=(np.add(sec[i],sec[(i+1)%k])/2)-np.mean(sec,0); nn=nn if nn@mid>0 else -nn; N=np.c_[o[:,0]*nn[0],np.full(len(o),nn[1]),o[:,1]*nn[0]]; a=np.c_[p,N]; b=np.c_[q,N]
        T+=[np.stack([a[:-1],a[1:],b[1:]],1),np.stack([a[:-1],b[1:],b[:-1]],1)]
    for e_,s_ in((0,-1),(-1,1)):
        c=A[e_].mean(0); n=np.array([t[e_][0],0,t[e_][1]])*s_; T.append(np.array([[np.r_[c,n],np.r_[A[e_][i],n],np.r_[A[e_][(i+1)%k],n]] for i in range(k)]))
    return face(np.concatenate(T))
def wing(x,y,w,ch,tilt=.12,th=.020,arch=.02,n=15):
    """Kanat profili, iki uçta yanak."""
    s=np.linspace(0,1,9); up=np.c_[-s*ch,th*(1.6*np.sqrt(s*(1.02-s)))+.004]; lo=np.c_[-s[::-1]*ch,-th*.7*np.sqrt(s[::-1]*(1.02-s[::-1]))]; pr=np.r_[up,lo]; c,q=np.cos(tilt),np.sin(tilt); pr=np.c_[pr[:,0]*c,pr[:,1]-pr[:,0]*q]; e=np.roll(pr,-1,0)-np.roll(pr,1,0); nr=unit(np.c_[e[:,1],-e[:,0]]); nr*=np.sign((nr*(pr-pr.mean(0))).sum())
    z=np.linspace(-w,w,n); A=np.array([np.c_[x+pr[:,0]-.05*(q_/w)**2,y+pr[:,1]-arch*(q_/w)**2,np.full(len(pr),q_),nr,0*pr[:,0]] for q_ in z]); B=np.roll(A,-1,1); T=[np.stack([A[:-1],A[1:],B[1:]],2).reshape(-1,3,6),np.stack([A[:-1],B[1:],B[:-1]],2).reshape(-1,3,6)]
    return face(np.concatenate(T))

def kit(name):
    s=json.loads((t:=open(f'{os.path.dirname(os.path.abspath(__file__))}/../scripts/car_meta.gd').read())[t.index('{'):])[name]; src=carlib.Src(f'{OUT}/{name}.glb'); body=[]; hood=[]
    for x in src.items:
        n=x['name'].split('|')[0]; tri=x['v'][x['i'].reshape(-1,3)]
        if n.startswith(('steer','door')) and 'paint' not in n and 'trim' not in n or n.endswith('interior'): continue
        body.append(tri)
        if n.startswith('hood') or n=='paint': hood.append(tri)
    B=dots(np.concatenate(body)); H=dots(np.concatenate(hood)); w=s['wheel']; af,ar=s['axle_f'],s['axle_r']; P={}
    B=B[(abs(B[:,2])<s['side']+.12)]
    def add(k,T): P.setdefault(k,[]).append(T)
    def band(lo,hi,sel): return B[sel&(B[:,1]>lo)&(B[:,1]<hi)]
    # Ön dudak
    for sg,ax in((1,af),(-1,ar)):
        zone=(B[:,0]*sg>ax*sg+w+.06); q=B[zone&(abs(B[:,2])<s['side'])]; edge=q[q[:,0]*sg>q[:,0].max()*sg-.35 if sg>0 else q[:,0]<q[:,0].min()+.35]; y0=np.quantile(edge[:,1],.02); y0=min(max(y0,.11),.42)
        p=ring(band(y0-.02,y0+.13,zone),sg); tip=p[np.abs(p[:,1]).argmin(),0]
        if sg>0:
            add('kitdudak_trim|black',loft(p,y0,[(.050,-.020),(.050,-.006),(.012,.030),(.010,.085),(-.05,.085),(-.10,-.020)])); add('kitdudak_paint',loft(p,y0,[(.0535,-.0075),(.048,.002),(.0145,.034),(.0145,.026),(.046,-.006)]))
            k=len(p)
            for i in(int(k*.20),int(k*.80)): add('kitdudak_trim|black',rbox([p[i,0]+.0,y0+.035,p[i,1]*1.03],[.14,.075,.010],.003,1,None))
            # Sis farı: dudağın üstünde iki yanda
            for z in(-1,1):
                zz=z*min(s['side']*.55,.47); yy=y0+.155; f=band(yy-.05,yy+.05,zone&(abs(B[:,2]-zz)<.05)); f=f if len(f) else band(yy-.1,yy+.1,zone&(abs(B[:,2]-zz)<.1)); c=[f[:,0].max()+.012,yy,zz]
                add('kitsis_trim|chrome',lathe([(0,-.05),(.035,-.045),(.048,-.012),(.051,.008),(.046,.011)],c,[1,0,0],20)); add('kitsis_trim|yellow',lathe([(.047,.007),(.034,.013),(.016,.017),(0,.018)],c,[1,0,0],20)); add('kitsis_trim|black',rbox([c[0]-.05,c[1]-.02,c[2]],[.09,.03,.03],.006,1))
        else:
            add('kitdifuzor_trim|black',loft(p,y0,[(.030,-.030),(.030,.0),(.010,.030),(.008,.075),(-.05,.075),(-.10,-.030)])); h=min(s['side']*.55,.48)
            add('kitdifuzor_trim|dark',rbox([tip+.075,y0-.012,0],[.26,.012,2*h],.003,1,None))
            for z in np.linspace(-h,h,7): add('kitdifuzor_trim|black',rbox([tip+.045,y0-.028,z],[.22,.085,.010],.003,1))
            for z in(-1,1):
                for d in(0,.10): c=[tip-.012,y0+.032,z*(h+.10)-z*d]; add('kitdifuzor_trim|chrome',lathe([(.028,.16),(.033,.10),(.033,-.03),(.037,-.035),(.035,-.04),(.028,-.036),(.027,.06)],c,[1,0,0],18)); add('kitdifuzor_trim|dark',lathe([(.029,.03),(0,.03)],c,[-1,0,0],14))
    # Yan etek
    x0,x1=ar+w+.09,af-w-.09; X=np.linspace(x0,x1,16)
    zone=(B[:,0]>x0-.03)&(B[:,0]<x1+.03)&(abs(B[:,2])>s['side']*.6); y0=max(.10,np.median([band(0,9,zone&(abs(B[:,0]-x)<.06))[:,1].min() for x in X])); C=band(y0-.01,y0+.12,zone)
    Z=gaussian_filter1d(np.array([abs(C[abs(C[:,0]-x)<.10][:,2]).max() for x in X]),1.5,mode='nearest')
    for sg in(1,-1):
        p=np.c_[X,Z*sg]
        def bar(sec,yy=y0):
            A=np.stack([np.c_[X,np.full(16,yy)+b,(Z+a)*sg] for a,b in sec],1); T=[]; k=len(sec)
            for i in range(k):
                e=np.subtract(sec[(i+1)%k],sec[i]); nn=unit(np.array([e[1],-e[0]])); mid=(np.add(sec[i],sec[(i+1)%k])/2)-np.mean(sec,0); nn=nn if nn@mid>0 else -nn; N=np.tile([0,nn[1],nn[0]*sg],(16,1)); a,b=np.c_[A[:,i],N],np.c_[A[:,(i+1)%k],N]; T+=[np.stack([a[:-1],a[1:],b[1:]],1),np.stack([a[:-1],b[1:],b[:-1]],1)]
            for j,n in((0,-1),(-1,1)): c=np.r_[A[j].mean(0),n,0,0]; T.append(np.array([[c,np.r_[A[j,i],n,0,0],np.r_[A[j,(i+1)%k],n,0,0]] for i in range(k)]))
            return face(np.concatenate(T))
        add('kityan_paint',bar([(.030,-.012),(.026,.030),(.008,.085),(-.03,.085),(-.03,-.012)])); add('kityan_trim|black',bar([(.050,-.026),(.050,-.012),(-.04,-.012),(-.04,-.026)]))
        add('kityan_trim|black',rbox([x0+.03,y0+.02,(Z[0]+.034)*sg],[.10,.09,.010],.003,1,rot('z',0)))
    # Kanat: bagajı olanda ayaklı, arkası dik olanda tavan ucunda
    mid=B[(abs(B[:,2])<.30)]; top=lambda x,d=.03:(lambda q:q.max() if len(q) else 0)(mid[abs(mid[:,0]-x)<d][:,1]); back=s['back']; tail=top(back+.16,.05); W=s['side']
    if name in('firtina','akbaba','simsek','kasirga'): pass # fabrikadan kanatlı ya da kanat oturmaz
    elif name=='bozkir': # kamyonette tavanın arka ucu
        e=s['cabin_r']+.02; y=top(e+.10); add('kitkanat_paint',wing(e+.10,y+.040,W*.62,.24,.10)); [add('kitkanat_trim|black',rbox([e+.03,y+.018,z],[.12,.05,.03],.006,1)) for z in(-.35,.35)]
    elif max(tail,top(back+.55,.05)*.88)>s['top']*.78: # tavan kanadı
        e=next(x for x in np.arange(back,0,.02) if top(x,.02)>s['top']*.93); y=top(e+.06); roof=B[(abs(B[:,0]-e-.06)<.05)&(B[:,1]>y-.10)]; ww=min(np.quantile(abs(roof[:,2]),.98),W*.8)-.03
        add('kitkanat_paint',wing(e+.10,y+.036,ww,.30,.02,.024,.030)); [add('kitkanat_paint',rbox([e+.06,y+.012,z],[.10,.07,.05],.012,1)) for z in(-ww*.62,0,ww*.62)]; add('kitkanat_trim|red',rbox([e-.200,y+.036,0],[.012,.012,.30],.003,1))
        for z in(-1,1): add('kitkanat_trim|black',rbox([e-.055,y+.012,z*(ww+.002)],[.30,.075,.012],.004,1))
    else:
        x=back+.33; y=tail+.15; tw=B[(abs(B[:,0]-x+.1)<.06)&(B[:,1]>tail-.10)]; ww=np.quantile(abs(tw[:,2]),.98)+.01; add('kitkanat_paint',wing(x,y,ww,.28,.13,.022,.028)); add('kitkanat_trim|red',rbox([x-.285,y+.036,0],[.012,.012,.32],.003,1))
        for z in(-ww*.68,ww*.68):
            q=B[(abs(B[:,2]-z)<.05)&(abs(B[:,0]-x+.12)<.05)][:,1].max(); add('kitkanat_paint',rbox([x-.12,(q+y)/2,z],[.12,y-q+.03,.022],.008,1)); 
        for z in(-1,1): add('kitkanat_trim|black',rbox([x-.15,y-.015,z*(ww+.004)],[.30,.10,.012],.004,1))
    # Kaput hava girişi
    hx=s['hood'][0]+(s['front']-s['hood'][0])*.42 if 'hood' in s else s['front']-.72; q=H[(abs(H[:,2])<.16)&(H[:,1]<(s['hood'][1]+.12 if 'hood' in s else s['top']*.80))]; xs=np.linspace(hx-.20,hx+.16,9); near=[q[abs(q[:,0]-x)<.04][:,1] for x in xs]
    line=np.polyfit(xs,[h.max() for h in near],1) if all(len(h) for h in near) else [9,0]; hy=np.polyval(line,xs)
    if abs(line[0])<.32 and max(abs(hy-[h.max() for h in near]))<.03 and name!='cekirge':
        z=np.linspace(-1,1,13); G=np.array([[[x,h+(.066*(max(0,(x-xs[0])/(xs[-1]-xs[0])))**.7)*(1-abs(k)**6)-.006*(abs(k)>.95),k*.17] for k in z] for x,h in zip(xs,hy)]); n=np.cross(np.gradient(G,axis=1),np.gradient(G,axis=0)); n=unit(n)*np.sign(n[...,1:2]+1e-9); A=np.concatenate([G,n],2)
        add('kithava_paint',face(np.concatenate([np.stack([A[:-1,:-1],A[1:,:-1],A[1:,1:]],2).reshape(-1,3,6),np.stack([A[:-1,:-1],A[1:,1:],A[:-1,1:]],2).reshape(-1,3,6)])))
        F=A[-1].copy(); F[:,3:]=[1,0,0]; D=F.copy(); D[:,1]=hy[-1]-.004; F[:,0]-=.012; D[:,0]-=.012; add('kithava_trim|dark',face(np.r_[np.stack([F[:-1],F[1:],D[1:]],1),np.stack([F[:-1],D[1:],D[:-1]],1)]))
        E=A[-1].copy(); add('kithava_trim|black',tube(E[:,:3],.006,6))
    return P

def out(name,P):
    ks=list(cc.PAL); Q={}
    im=np.repeat(np.repeat(np.array([[cc.PAL[k][0] for k in ks]],np.uint8),16,0),32,1); mr=np.repeat(np.repeat(np.array([[[255,round(cc.PAL[k][1]*255),round(cc.PAL[k][2]*255)] for k in ks]],np.uint8),16,0),32,1)
    I=cc.Image.fromarray; tx,mx=cc.save(I(im),1024,'body'),cc.save(I(mr),1024,'body'); white=cc.save(I(np.dstack([np.full((8,8),255,np.uint8)]*2+[np.zeros((8,8),np.uint8)])),8,'body')
    for k,T in P.items():
        n,m=(k.split('|')+[''])[:2]; q=np.concatenate(T).reshape(-1,6); u,ii=np.unique(q.round(5),axis=0,return_inverse=True); uv=np.zeros((len(u),2))
        if m: uv[:]=[(ks.index(m)+.5)/len(ks),.5]
        Q.setdefault(n,([],tx if m else white,dict(cc.pbr(1,1),mr=mx) if m else cc.pbr(.3)))[0].append(dict(name=n,v=u[:,:3],n=unit(u[:,3:]),uv=uv,i=ii.ravel().astype(np.uint32)))
    cc.write('kit_'+name,Q); print(name,sum(len(x) for T in P.values() for x in T),sorted({k.split('_')[0] for k in P}),flush=True)
for n in NAMES or CARS: out(n,kit(n))
# Her modele hangi parçaların takıldığı arabanın ölçü dosyasına yazılır.
f=os.path.dirname(os.path.abspath(__file__))+'/../scripts/car_meta.gd'; t=open(f).read(); i=t.index('{'); M=json.loads(t[i:])
for n in M:
    g=[x for x in(f'{OUT}/kit_{n}.glb',f'{OUT}/{n}.glb') if os.path.exists(x)]; M[n]['kit']=sorted({x['name'].split('_')[0][3:] for x in carlib.Src(g[0]).items if x['name'].startswith('kit')})
open(f,'w').write(t[:i]+json.dumps(M,indent=1)+'\n')
