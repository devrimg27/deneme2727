"""Araba gövdesini formülle çizen araç: gövde bir uzaklık alanıdır (sdf), köşeleri gerçek yarıçapla yuvarlanır,
sonra kapı, kaput, cam gibi parçalara kesilir. Birim metre, ön +x, üst +y, sağ +z. Yarısı çizilir, aynalanır."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from skimage.measure import marching_cubes
from shapely.geometry import Polygon

def C(*p):
    """Noktalardan geçen yumuşak eğri; dışarıda düz gider."""
    x,y=np.array(sorted(p),float).T; f=PchipInterpolator(x,y); return lambda t:f(np.clip(t,x[0],x[-1]))
def L(*p):
    x,y=np.array(sorted(p),float).T; return lambda t:np.interp(t,x,y)
def rmax(r,*f):
    a=f[0]
    for b in f[1:]: a=np.minimum(-r,np.maximum(a,b))+np.sqrt(np.maximum(r+a,0)**2+np.maximum(r+b,0)**2)
    return a
def rmin(r,a,b): return -rmax(r,-a,-b)
def bump(x,c,w): return np.exp(-((x-c)/w)**2)
def step(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def unit(a): return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-12)

def grad(f,v,h=6e-4):
    o=np.eye(3)*h; return unit(np.stack([f(*(v+o[k]).T)-f(*(v-o[k]).T) for k in range(3)],1))
def stick(f,v,d=0,n=3):
    for _ in range(n):
        g=np.stack([f(*(v+o).T)-f(*(v-o).T) for o in np.eye(3)*6e-4],1)/1.2e-3
        v=v-g*((f(*v.T)-d)/np.maximum((g*g).sum(1),.2))[:,None]
    return v
def mesh(f,lo,hi,h=.0125):
    """Alanın sıfır yüzeyi: (nokta, üçgen)."""
    lo,hi=np.array(lo,float),np.array(hi,float); k=np.ceil((hi-lo)/h).astype(int)+1; ax=[lo[i]+h*np.arange(k[i]) for i in range(3)]
    g=np.meshgrid(*ax,indexing='ij'); q=f(*g).astype(np.float32); v,t,_,_=marching_cubes(q,0); v=v*h+lo; v=stick(f,v); a=v[t]
    if ((np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0])*grad(f,a.mean(1))).sum(1)<0).mean()>.5: t=t[:,::-1]
    return clean(v,t)
def clean(v,t):
    u,ii=np.unique(v.round(6),axis=0,return_inverse=True); t=ii.ravel()[t]; t=t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])]
    k,jj=np.unique(t,return_inverse=True); return u[k],jj.reshape(-1,3)

def split(M,F):
    """Ağı F(v)=0 çizgisinden böler: (F<0 içi, dışı)."""
    v,t=M; q=F(v); q=np.where(abs(q)<1e-5,1e-5,q); s=q[t]; out=[]
    e={}; V=[v]; base=len(v)
    ed=np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]); ed.sort(axis=1); ed=np.unique(ed,axis=0); m=ed[(q[ed[:,0]]<0)!=(q[ed[:,1]]<0)]
    k=(q[m[:,0]]/(q[m[:,0]]-q[m[:,1]]))[:,None]; P=np.r_[v,v[m[:,0]]*(1-k)+v[m[:,1]]*k]; key={(a,b):base+i for i,(a,b) in enumerate(m)}
    g=lambda a,b:key[(a,b) if a<b else (b,a)]
    for sgn in(1,-1):
        w=(s*sgn)<0; n=w.sum(1); T=[t[n==3]]; X=[]
        for tri,ww in zip(t[(n==1)|(n==2)],w[(n==1)|(n==2)]):
            i=int(np.argmax(ww)) if ww.sum()==1 else int(np.argmin(ww)); a,b,c=tri[i],tri[(i+1)%3],tri[(i+2)%3]
            if ww.sum()==1: X.append((a,g(a,b),g(a,c)))
            else: X+=[(g(a,b),b,c),(g(a,b),c,g(a,c))]
        if X: T.append(np.array(X))
        T=np.concatenate(T); out.append(clean(P,T) if len(T) else (np.zeros((0,3)),np.zeros((0,3),int)))
    return out

class Poly:
    """Köşesi yuvarlak çokgen; uzaklığı içeride eksidir."""
    def __init__(s,p,r=0,grow=0):
        g=Polygon(p); g=g.buffer(-r,join_style=2).buffer(r,quad_segs=8) if r else g
        if grow: g=g.buffer(grow,quad_segs=6)
        s.g=g; s.p=np.array(g.exterior.coords)[:-1]
        if Polygon(s.p).exterior.is_ccw is False: s.p=s.p[::-1]
    def off(s,d): return Poly(s.p,0,d)
    def __call__(s,a,b):
        q=np.stack([a,b],1); A=s.p; B=np.roll(A,-1,0); d=np.full(len(q),1e9); ins=np.zeros(len(q),bool)
        for p0,p1 in zip(A,B):
            e=p1-p0; w=q-p0; k=np.clip((w@e)/max(e@e,1e-12),0,1); d=np.minimum(d,((w-k[:,None]*e)**2).sum(1))
            c=(p0[1]>q[:,1])!=(p1[1]>q[:,1]); 
            if p0[1]!=p1[1]: ins^=c&(q[:,0]<(p1[0]-p0[0])*(q[:,1]-p0[1])/(p1[1]-p0[1])+p0[0])
        return np.where(ins,-1,1)*np.sqrt(d)
    def path(s,h=.02):
        o=[]
        for a,b in zip(s.p,np.roll(s.p,-1,0)):
            n=max(1,int(np.ceil(np.linalg.norm(b-a)/h))); o+= [a+(b-a)*k/n for k in range(n)]
        return np.array(o)

ERR=[.0011,.016]  # izin verilen sapma (m), normalin ağırlığı
def thin(M,keep=1,f=None):
    """Üçgen azaltır. Hem biçim hem ışığın yüzeyde kayışı korunur; keep büyüdükçe sadeleşme artar."""
    v,t=M
    return _thin(v,grad(f or FIELD[0],v),t,ERR[0]*keep,ERR[1],v)
def _thin(v,n,t,err,wn,full):
    import meshoptimizer as mo, ctypes as ct; from meshoptimizer._loader import lib
    if len(t)<12: return full,t
    n=np.ascontiguousarray(n,np.float32); out=np.zeros(t.size,np.uint32); I=t.astype(np.uint32).ravel(); V=np.ascontiguousarray(v,np.float32); w=np.full(3,wn,np.float32); g=lib.meshopt_simplifyWithAttributes; g.argtypes=None; g.restype=ct.c_size_t; z=ct.c_size_t; q=lambda a:ct.c_void_p(a.ctypes.data)
    k=g(q(out),q(I),z(len(I)),q(V),z(len(V)),z(12),q(n),z(12),q(w),z(3),None,z(12),ct.c_float(err),ct.c_uint(mo.SIMPLIFY_ERROR_ABSOLUTE),None)
    return clean(full,out[:k].reshape(-1,3).astype(int))
def thin2(v,n,t,err=.0012,w=.012):
    """Hazır model için: v nokta, n normal."""
    M,_=clean(np.c_[v,n],t); t=_; return _thin(M[:,:3],M[:,3:],t,err,w,M)
FIELD=[None]

def rim_edges(M,sym=True):
    """Açık kenarlar (yönlü). Ayna düzlemindekiler sayılmaz."""
    v,t=M; e=np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]); k=np.sort(e,1); u,ii,c=np.unique(k,axis=0,return_inverse=True,return_counts=True); e=e[c[ii.ravel()]==1]
    if sym: e=e[~((abs(v[e[:,0],2])<2e-3)&(abs(v[e[:,1],2])<2e-3))]
    return e

class Car:
    """parts: ad -> üçgen çorbası (n,3,6). Ad: grup_malzeme|renk."""
    def __init__(s,f): s.f=f; s.parts={}; FIELD[0]=f
    def add(s,name,tri,mirror=True,other=None):
        """mirror: z'yi çevirip karşı tarafa da koyar; other: karşı tarafın adı."""
        tri=np.asarray(tri,float)
        if not len(tri): return
        s.parts.setdefault(name,[]).append(tri)
        if mirror: m=tri[:,::-1]*[1,1,-1,1,1,-1]; s.parts.setdefault(other or name,[]).append(m)
    def skin(s,M,d=0,f=None,wave=None):
        v,t=M; f=f or s.f; n=grad(f,v); p=v+n*d
        if wave: n=wave(v,n)
        return np.concatenate([p[t],n[t]],2)
    def skirt(s,M,depth,f=None,d=0,sym=True,flip=False):
        """Parça kenarını içeri kıvırır: panel araları gerçek derinlikte görünür."""
        v,_=M; e=rim_edges(M,sym); n=grad(f or s.f,v); a,b=v[e[:,0]]+n[e[:,0]]*d,v[e[:,1]]+n[e[:,1]]*d; na,nb=n[e[:,0]],n[e[:,1]]
        o=unit(np.cross(b-a,(na+nb)/2)); c,g=a-na*depth,b-nb*depth
        if flip: T=[(a,b,g),(a,g,c)]; o=-o
        else: T=[(b,a,c),(b,c,g)]
        return np.concatenate([np.concatenate([np.stack(q,1),np.repeat(o[:,None],3,1)],2) for q in T])
    def on(s,axis,a,b,f=None,far=None,d=0):
        """İki koordinatı verilen noktanın yüzeydeki yeri. axis: 'z' yandan, 'x' önden, '-x' arkadan, 'y' üstten."""
        f=f or s.f; a,b=np.broadcast_arrays(np.asarray(a,float),np.asarray(b,float)); k={'z':2,'x':0,'-x':0,'y':1}[axis]; sg=-1 if axis=='-x' else 1
        t=np.full(a.shape,sg*(far or {2:1.3,0:3.2,1:2.4}[k])); P=lambda:{2:np.stack([a,b,t],-1),0:np.stack([t,b,a],-1),1:np.stack([a,t,b],-1)}[k]
        for _ in range(90): t=t-sg*np.clip(f(*P().T),-.05,.08)*.75
        return P()+(grad(f,P())*d if d else 0)
    def sweep(s,p,w,h,closed=True,n=None,sec=None,f=None,sink=.002):
        """Yüzey üstünde yol boyunca fitil. w genişlik, h yükseklik."""
        p=np.asarray(p,float); n=grad(f or s.f,p) if n is None else np.broadcast_to(np.asarray(n,float),p.shape)
        t=unit(np.roll(p,-1,0)-np.roll(p,1,0)) if closed else unit(np.gradient(p,axis=0)); b=unit(np.cross(t,n))
        sec=np.array(sec if sec is not None else [(-1,0),(-.92,.55),(-.6,.95),(0,1),(.6,.95),(.92,.55),(1,0)],float); q=sec*[w/2,h]; tq=np.gradient(q,axis=0); nq=unit(np.stack([-tq[:,1],tq[:,0]],1)); 
        if (nq*(q-q.mean(0))).sum()<0: nq=-nq
        V=p[:,None]+b[:,None]*q[None,:,:1]+n[:,None]*(q[None,:,1:]-sink); N=b[:,None]*nq[None,:,:1]+n[:,None]*nq[None,:,1:]; A=np.concatenate([V,N],2)
        i=np.arange(len(p) if closed else len(p)-1); j=(i+1)%len(p); T=[]
        for k in range(len(sec)-1): T+=[np.stack([A[i,k],A[j,k],A[j,k+1]],1),np.stack([A[i,k],A[j,k+1],A[i,k+1]],1)]
        return face(np.concatenate(T))
    def region(s,name,M,F,d=0,keep=.2,skirt=0,mirror=True,other=None,flange=0,gap=.0025,flat=None,wave=None):
        """M'den F<0 bölgesini ayırıp parçaya koyar, kalanı döndürür. flange: kalanın altında kenar boyunca kapı kasası."""
        a,_=split(M,lambda v:F(v)+gap); _,r=split(M,lambda v:F(v)-gap)
        if flange:
            z,_=split(M,lambda v:abs(F(v)+flange/2-.004)-flange/2); z=thin(z,.3); s.add(flat or 'body_paint',s.skin(z,-.018),mirror)
        a=thin(a,keep); s.add(name,s.skin(a,d,wave=wave),mirror,other)
        if skirt: s.add(name,s.skirt(a,skirt,d=d),mirror,other)
        return r
    def solid(s,name,f,lo,hi,h=.01,keep=.25,mirror=True,other=None):
        M=thin(mesh(f,lo,hi,h),1,f); s.add(name,s.skin(M,f=f),mirror,other)
    def save(s,out):
        np.savez_compressed(out,**{k:np.concatenate(v).astype(np.float32) for k,v in s.parts.items()})
        print(out.split('/')[-1],'ÜÇGEN',sum(len(x) for v in s.parts.values() for x in v),{k:sum(len(x) for x in v) for k,v in s.parts.items()})

def face(T):
    """Üçgen yönünü normaline uydurur."""
    w=(np.cross(T[:,1,:3]-T[:,0,:3],T[:,2,:3]-T[:,0,:3])*T[:,:,3:].sum(1)).sum(1)<0; T=T.copy(); T[w]=T[w][:,::-1]; return T
def rbox(c,sz,r=.004,seg=2,R=None):
    """Kenarı yuvarlak kutu."""
    c,e=np.array(c,float),np.array(sz,float)/2; r=min(r,e.min()*.98); q=np.r_[-e.max()*0-1,1]; T=[]
    a=np.linspace(-1,0,seg+1); g=np.r_[a,-a[::-1]]; hi=np.r_[np.zeros(seg+1),np.ones(seg+1)]*2-1
    for ax in range(3):
        for sg in(1,-1):
            U,W=np.meshgrid(np.arange(len(g)),np.arange(len(g)),indexing='ij'); n=np.zeros((*U.shape,3)); n[...,ax]=sg; n[...,(ax+1)%3]=np.tan(g[U]*np.pi/4); n[...,(ax+2)%3]=np.tan(g[W]*np.pi/4); n=unit(n)
            p=np.zeros_like(n); p[...,ax]=sg*(e[ax]-r); p[...,(ax+1)%3]=hi[U]*(e[(ax+1)%3]-r); p[...,(ax+2)%3]=hi[W]*(e[(ax+2)%3]-r); A=np.concatenate([p+n*r,n],2)
            T+=[np.stack([A[:-1,:-1],A[1:,:-1],A[1:,1:]],2).reshape(-1,3,6),np.stack([A[:-1,:-1],A[1:,1:],A[:-1,1:]],2).reshape(-1,3,6)]
    T=np.concatenate(T); T=T[np.linalg.norm(np.cross(T[:,1,:3]-T[:,0,:3],T[:,2,:3]-T[:,0,:3]),axis=1)>1e-9]
    if R is not None: T=np.concatenate([T[:,:,:3]@np.array(R).T,T[:,:,3:]@np.array(R).T],2)
    T[:,:,:3]+=c; return face(T)
def rot(ax,d):
    a=np.radians(d); c,s=np.cos(a),np.sin(a); return np.array({'z':[[c,-s,0],[s,c,0],[0,0,1]],'y':[[c,0,s],[0,1,0],[-s,0,c]],'x':[[1,0,0],[0,c,-s],[0,s,c]]}[ax])
def tube(p,r,n=8,cap=True):
    """Yol boyunca boru."""
    p=np.array(p,float); r=np.broadcast_to(r,len(p)); t=unit(np.gradient(p,axis=0)); u=unit(np.cross(t[0],[0,1,0] if abs(t[0][1])<.9 else [1,0,0])); F=[]
    for q in t: u=unit(u-q*(u@q)); F.append((u,np.cross(q,u)))
    a=np.linspace(0,2*np.pi,n+1); N=np.array([[f[0]*np.cos(x)+f[1]*np.sin(x) for x in a] for f in F]); V=p[:,None]+N*r[:,None,None]; A=np.concatenate([V,N],2)
    T=[np.stack([A[:-1,:-1],A[1:,:-1],A[1:,1:]],2).reshape(-1,3,6),np.stack([A[:-1,:-1],A[1:,1:],A[:-1,1:]],2).reshape(-1,3,6)]
    if cap:
        for k,sg in((0,-1),(-1,1)):
            nn=np.tile(t[k]*sg,(n,1)); o=np.c_[np.tile(p[k],(n,1)),nn]; T.append(np.stack([o,np.c_[V[k,:-1],nn],np.c_[V[k,1:],nn]],1))
    return face(np.concatenate(T))
def lathe(prof,c,axis,n=24,frac=1,a0=0):
    """(yarıçap, eksen boyu) kesitini döndürür."""
    P=np.array(prof,float); d=np.gradient(P,axis=0); nr=unit(np.stack([d[:,1],-d[:,0]],1)); ax=unit(np.array(axis,float)); u=unit(np.cross(ax,[0,1,0] if abs(ax[1])<.9 else [1,0,0])); w=np.cross(ax,u); a=a0+np.linspace(0,2*np.pi*frac,n+1)
    e=np.cos(a)[:,None]*u+np.sin(a)[:,None]*w; V=np.array(c)+e[:,None]*P[None,:,:1]+ax*P[None,:,1:]; N=e[:,None]*nr[None,:,:1]+ax*nr[None,:,1:]; A=np.concatenate([V,N],2)
    T=np.concatenate([np.stack([A[:-1,:-1],A[1:,:-1],A[1:,1:]],2).reshape(-1,3,6),np.stack([A[:-1,:-1],A[1:,1:],A[:-1,1:]],2).reshape(-1,3,6)]); T=T[np.linalg.norm(np.cross(T[:,1,:3]-T[:,0,:3],T[:,2,:3]-T[:,0,:3]),axis=1)>1e-10]; return face(T)
