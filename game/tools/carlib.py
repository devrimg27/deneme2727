"""Araba dönüştürücünün geometri yardımcıları: yuvarlatma, iç mekân oturtma, jant ve lastik üretimi."""
import json,struct,io
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter

def norm(a): return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-9)

def smooth(x,passes=2,ang=5.0,minlen=.035,feat=True):
    """Köşeli hatları yuvarlatır: normali değişen kenarlar PN eğrisiyle, keskin çizgiler Catmull-Rom ile bölünür.
    Bölme kararı kenarın konumuna bağlıdır, bu yüzden parçalar arasında yarık açılmaz."""
    for _ in range(passes):
        V,N,U,I=x['v'],x['n'],x['uv'],x['i'].reshape(-1,3).astype(int)
        u,g=np.unique((V/2e-4).round().astype(np.int64),axis=0,return_inverse=True); g=g.ravel()
        P=np.zeros((len(u),3)); P[g]=V
        T=g[I]; ok=(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2]); I,T=I[ok],T[ok]
        a=np.r_[I[:,0],I[:,1],I[:,2]]; b=np.r_[I[:,1],I[:,2],I[:,0]]
        ga,gb=g[a],g[b]; sw=ga>gb; lo=np.where(sw,gb,ga); hi=np.where(sw,ga,gb); nl=np.where(sw[:,None],N[b],N[a]); nh=np.where(sw[:,None],N[a],N[b])
        key=lo*len(u)+hi; uk,inv,cnt=np.unique(key,return_inverse=True,return_counts=True); inv=inv.ravel(); E=len(uk)
        def spread(q):
            m=np.zeros((E,3)); np.add.at(m,inv,q); m/=cnt[:,None]; d=np.zeros(E); np.maximum.at(d,inv,np.linalg.norm(q-m[inv],axis=1)); return m,d
        ml,dl=spread(nl); mh,dh=spread(nh); hard=(cnt!=2)|(dl>.03)|(dh>.03)
        e0,e1=uk//len(u),uk%len(u); p0,p1=P[e0],P[e1]; d=p1-p0; L=np.linalg.norm(d,axis=1); ml,mh=norm(ml),norm(mh)
        mid=(p0+p1)/2; w0=(d*ml).sum(1); w1=-(d*mh).sum(1); off=-(w0[:,None]*ml+w1[:,None]*mh)/8
        cosn=(ml*mh).sum(1); split=(~hard)&(cosn<np.cos(np.radians(ang)))&(cosn>.1)&(L>minlen)
        lim=L*.12; ol=np.linalg.norm(off,axis=1); off*=np.minimum(1,lim/np.maximum(ol,1e-9))[:,None]; M=mid+off*split[:,None]
        if feat:
            # Keskin çizgiler: iki ucu da tek yoldan devam ediyorsa eğri kabul edilir.
            h=np.flatnonzero(hard); nb={}
            for k in h: nb.setdefault(e0[k],[]).append(e1[k]); nb.setdefault(e1[k],[]).append(e0[k])
            for k in h:
                i,j=e0[k],e1[k]
                if L[k]<minlen or len(nb[i])>2 or len(nb[j])>2: continue
                di=d[k]/L[k]; c=[]; pi=pj=None
                for s,o in((i,j),(j,i)):
                    r=[q for q in nb[s] if q!=o]
                    if r:
                        t=P[s]-P[r[0]]; ln=np.linalg.norm(t); cs=(t/max(ln,1e-9))@(di if s==i else -di); c.append(cs)
                        if cs<.72 or ln>4*L[k] or ln<L[k]*.25: r=[]
                    q=P[r[0]] if r else None
                    if s==i: pi=q
                    else: pj=q
                if not c or max(np.arccos(np.clip(c,-1,1)))<np.radians(7): continue
                a_=pi if pi is not None else 2*P[i]-P[j]; b_=pj if pj is not None else 2*P[j]-P[i]
                m=(9*(P[i]+P[j])-a_-b_)/16; o=m-mid[k]; ln=np.linalg.norm(o); M[k]=mid[k]+o*min(1,.12*L[k]/max(ln,1e-9)); split[k]=True
        if not split.any(): break
        nV,nN,nU=[V],[N],[U]; n0=len(V); mids={}
        sp=split[inv]; F=len(I); em=np.stack([np.arange(F),np.arange(F)+F,np.arange(F)+2*F],1); S=sp[em]
        # Her yarım kenarın orta noktası: konum ortak, normal ve doku kendi tarafından.
        q=np.flatnonzero(sp); ia,ib=a[q],b[q]; pa,pb=V[ia],V[ib]; na,nb_=N[ia],N[ib]; dd=pb-pa; hh=na+nb_
        vv=2*(dd*hh).sum(1)/np.maximum((dd*dd).sum(1),1e-12); n110=norm(hh-vv[:,None]*dd); nm=norm(na*.25+nb_*.25+n110*.5); nm=np.where(hard[inv[q]][:,None],norm(hh),nm)
        idx=np.full(3*F,-1); idx[q]=n0+np.arange(len(q)); nV.append(M[inv[q]]); nN.append(nm); nU.append((U[ia]+U[ib])/2)
        m0,m1,m2=idx[em].T; i0,i1,i2=I.T; c=S.sum(1); out=[I[c==0]]
        k=c==3; out+=[np.stack(t,1)[k] for t in((i0,m0,m2),(m0,i1,m1),(m2,m1,i2),(m0,m1,m2))]
        VV=np.concatenate(nV)
        for r in range(3):
            i,j,l=(i0,i1,i2)[r],(i0,i1,i2)[(r+1)%3],(i0,i1,i2)[(r+2)%3]; ma,mb,mc=(m0,m1,m2)[r],(m0,m1,m2)[(r+1)%3],(m0,m1,m2)[(r+2)%3]
            k=(c==1)&S[:,r]; out+=[np.stack(t,1)[k] for t in((i,ma,l),(ma,j,l))]
            k=(c==2)&~S[:,r]; out+=[np.stack((mc,mb,l),1)[k]]; sh=np.linalg.norm(VV[i]-VV[mb],axis=1)<np.linalg.norm(VV[j]-VV[mc],axis=1)
            out+=[np.stack(t,1)[k&s] for t,s in(((i,j,mb),sh),((i,mb,mc),sh),((i,j,mc),~sh),((j,mb,mc),~sh))]
        A=np.c_[VV,np.concatenate(nN),np.concatenate(nU)].round(6); f=np.concatenate(out).ravel(); un,ii=np.unique(A[f],axis=0,return_inverse=True)
        x=dict(x,v=un[:,:3],n=un[:,3:6],uv=un[:,6:],i=ii.ravel().astype(np.uint32))
    return x

def pieces(x):
    """Birbirine değen üçgen kümeleri: üçgen başına küme numarası."""
    u,g=np.unique((x['v']/2e-4).round().astype(np.int64),axis=0,return_inverse=True); t=g.ravel()[x['i'].reshape(-1,3).astype(int)]; l=np.arange(len(u))
    while True:
        o=l.copy(); m=l[t].min(1)
        for k in range(3): np.minimum.at(l,t[:,k],m)
        l=l[l]
        if (l==o).all(): return np.unique(l[t[:,0]],return_inverse=True)[1].ravel()

def pick(x,mask): return dict(x,i=x['i'].reshape(-1,3)[mask].ravel())

def refit(it,fx,fy,fz):
    """Parça parça doğrusal esnetme: her eksen için (kaynak noktalar, hedef noktalar)."""
    out=[]
    for x in it:
        v=np.stack([np.interp(x['v'][:,k],*f) for k,f in enumerate((fx,fy,fz))],1); I=x['i'].reshape(-1,3).astype(int)
        s=np.stack([(np.interp(x['v'][:,k]+.02,*f)-np.interp(x['v'][:,k]-.02,*f))/.04 for k,f in enumerate((fx,fy,fz))],1)
        out.append(dict(x,v=v,n=norm(x['n']/np.maximum(s,.2))))
    return out

# --- Jant ve lastik --- yarıçapı 1, genişliği 1 olan ortak tekerlek; dışı +z.
class Mesh:
    def __init__(s): s.v=[];s.n=[];s.u=[];s.c=[];s.i=[]
    def add(s,v,n,u,c,i):
        o=sum(map(len,s.v)); s.v.append(np.asarray(v,float)); s.n.append(norm(np.asarray(n,float))); s.u.append(np.asarray(u,float)); s.c.append(np.broadcast_to(np.asarray(c,float),(len(v),4)).copy()); s.i.append(np.asarray(i).reshape(-1,3)+o)
    def lathe(s,prof,col,seg=40,uv=None,soft=True,a0=0,a1=2*np.pi):
        """prof: (r,z) dizisi; dışarı bakan yüz sıra yönünün sağında."""
        P=np.array(prof,float); K=len(P); t=norm(np.diff(P,axis=0)); fn=np.stack([t[:,1],-t[:,0]],1); a=np.linspace(a0,a1,seg+1); ca,sa=np.cos(a),np.sin(a)
        segs=[(k,k+1) for k in range(K-1)]
        for k,(p,q) in enumerate(segs):
            n0=n1=fn[k]
            if soft:
                if k>0 and fn[k-1]@fn[k]>.6: n0=norm(fn[k-1]+fn[k])
                if k<K-2 and fn[k+1]@fn[k]>.6: n1=norm(fn[k+1]+fn[k])
            v=[];n=[];u=[]
            for (r,z),m,w in((P[p],n0,0),(P[q],n1,1)):
                v.append(np.stack([r*ca,r*sa,np.full_like(a,z)],1)); n.append(np.stack([m[0]*ca,m[0]*sa,np.full_like(a,m[1])],1))
                uu=np.full((len(a),2),-9.) if uv is None else np.stack([-a/(2*np.pi)*uv[0],np.full_like(a,uv[1][p+w])],1); u.append(uu)
            j=np.arange(seg); A,B,C,D=j,j+1,j+seg+1,j+seg+2
            c=col[k] if isinstance(col,list) else col
            s.add(np.concatenate(v),np.concatenate(n),np.concatenate(u),c,np.stack([np.stack([A,C,B],1),np.stack([B,C,D],1)],1))
    def bar(s,ang,pts,col,side=None,bev=.3):
        """Kol: pts satırları (r, yan kayma, genişlik, z üst, kalınlık)."""
        P=np.array(pts,float); c0,s0=np.cos(ang),np.sin(ang); e=np.array([c0,s0,0]); f=np.array([-s0,c0,0]); z=np.array([0,0,1.]); side=side or col; L=[]
        for r,o,w,h,t in P:
            m=e*r+f*o; b=bev*min(w,t)
            L.append([m-f*w/2+z*(h-t),m-f*w/2+z*(h-b),m-f*(w/2-b)+z*h,m+f*(w/2-b)+z*h,m+f*w/2+z*(h-b),m+f*w/2+z*(h-t)])
        L=np.array(L)
        for k in range(5):
            A,B=L[:,k],L[:,k+1]; t=np.gradient(A,axis=0); n=np.cross(t,B-A); n=norm(n); 
            if n[0]@(((A+B)/2-L.mean(1))[0])<0: n=-n
            m=len(P); v=np.r_[A,B]; q=np.arange(m-1); T=np.stack([np.stack([q,q+1,q+m],1),np.stack([q+m,q+1,q+m+1],1)],1).reshape(-1,3)
            g=np.cross(v[T[0,1]]-v[T[0,0]],v[T[0,2]]-v[T[0,0]])
            if g@n[0]<0: T=T[:,::-1]
            s.add(v,np.r_[n,n],np.full((2*m,2),-9.),side if k in(0,4) else col,T)
    def done(s,mirror=False):
        v,n,u,c,i=map(np.concatenate,(s.v,s.n,s.u,s.c,s.i))
        # Üçgen yönünü normale göre düzelt (glTF: saat yönünün tersi).
        g=np.cross(v[i[:,1]]-v[i[:,0]],v[i[:,2]]-v[i[:,0]]); w=(g*n[i].mean(1)).sum(1)<0; i[w]=i[w][:,::-1]
        if mirror: v=v*[1,1,-1]; n=n*[1,1,-1]; i=i[:,::-1]; u=np.where(u<-8.9,u,u*[-1,1])
        return dict(v=v,n=n,uv=u,c=c,i=i.ravel().astype(np.uint32))

RUB=(.030,.030,.032,0.); 
def tyre(M,rim,seg=48):
    """rim: jant yarıçapı oranı. Diş dokusu v 0..0.5, yanak dokusu v 0.5..1."""
    h=1-rim; side=[(rim-.012,.40),(rim+.01,.475),(rim+h*.22,.515),(rim+h*.5,.535),(rim+h*.78,.51),(1-.028,.462),(1-.008,.42)]
    V=[.98,.95,.85,.74,.62,.53,.51]
    M.lathe(side[::-1],(1,1,1,0),seg,(2,V[::-1]))
    M.lathe([(r,-z) for r,z in side],(1,1,1,0),seg,(2,V))
    tr=[(1-.008,-.42)]; 
    for g in(-.22,0,.22): tr+=[(1,g-.035),(1-.03,g-.028),(1-.03,g+.028),(1,g+.035)]
    tr+=[(1-.008,.42)]; tr=np.array(tr); tr=[tuple(x) for x in tr]
    M.lathe(tr,(1,1,1,0),seg,(10,[(z+.42)/.84*.5 for r,z in tr]),soft=False)

def barrel(M,rim,lip,face,dark,back=-.42,seg=48):
    M.lathe([(rim-.008,.41),(rim+.012,.445),(rim-.012,.455),(rim-.035,.44),(rim-.05,.40),(rim-.055,face)],lip,seg)
    M.lathe([(rim-.055,face),(rim-.075,back)],dark,seg)
    M.lathe([(rim-.075,back),(.10,back+.02)],(.02,.02,.022,0.),24)

def disc(M,rim):
    r=rim*.80; z=-.02
    M.lathe([(r,z-.04),(r,z)],(.35,.35,.36,.6),40); M.lathe([(r,z),(r*.58,z)],(.42,.42,.43,.75),40); M.lathe([(r*.58,z),(r*.55,z+.08),(.1,z+.08)],(.09,.09,.09,.2),28)

def hub(M,z,r,col,cap,bolts=5,br=.0):
    M.lathe([(r,z-.06),(r*.96,z-.01),(r*.85,z)],col,28); M.lathe([(r*.85,z),(.055,z)],col,28)
    M.lathe([(.062,z-.01),(.058,z+.018),(.045,z+.026),(.0,z+.028)],cap,20)
    for k in range(bolts):
        a=k*2*np.pi/bolts+.3; cx,cy=np.cos(a)*r*.62,np.sin(a)*r*.62; m=Mesh(); m.lathe([(.022,z-.01),(.022,z+.012),(.0,z+.014)],(.25,.25,.26,.7),6)
        v,n,u,c,i=map(np.concatenate,(m.v,m.n,m.u,m.c,m.i)); M.add(v+[cx,cy,0],n,u,c,i)

def rim(style):
    M=Mesh(); al=(.80,.81,.83,.85); dk=(.10,.10,.11,.45); tau=2*np.pi
    if style=='celik':      # sac jant, krom göbek kapağı
        R=.60; tyre(M,R); barrel(M,R,(.62,.63,.65,.5),.14,(.12,.12,.12,.2)); g=(.60,.61,.63,.35)
        M.lathe([(R-.05,.14),(R*.86,.10),(R*.76,.20),(R*.60,.26),(R*.52,.20)],g,44)
        for k in range(10):
            a=k*tau/10; M.bar(a,[(R*.66,0,.085,.262,.03),(R*.735,0,.085,.232,.03)],(.015,.015,.015,0.),bev=.2)
        M.lathe([(R*.52,.2),(R*.50,.30),(R*.42,.36),(R*.2,.40),(0,.41)],(.9,.9,.92,.98),40)
    elif style=='is':       # iş kamyoneti: gri sac, açık bijon
        R=.60; tyre(M,R); g=(.42,.43,.45,.25); barrel(M,R,g,.05,(.1,.1,.1,.1)); M.lathe([(R-.05,.05),(R*.84,-.02),(R*.72,.14),(R*.5,.17),(.16,.13)],g,44)
        for k in range(8): M.bar(k*tau/8,[(R*.70,0,.09,.165,.03),(R*.80,0,.10,.09,.03)],(.012,.012,.012,0.),bev=.2)
        hub(M,.22,.17,(.3,.3,.31,.3),(.5,.5,.5,.6),6)
    elif style=='kapak':    # plastik jant kapağı
        R=.62; tyre(M,R); g=(.62,.64,.66,.42); barrel(M,R,g,.32,dk); disc(M,R)
        M.lathe([(R-.05,.36),(R*.86,.385),(R*.80,.36)],g,48)
        for k in range(7): M.bar(k*tau/7+.2,[(R*.18,0,.13,.42,.10),(R*.4,0,.155,.425,.10),(R*.65,0,.2,.41,.10),(R*.86,0,.27,.375,.08)],g,bev=.25)
        M.lathe([(R*.30,.39),(R*.27,.435),(R*.12,.45),(0,.45)],g,36); M.lathe([(R*.86,.18),(.0,.18)],(.02,.02,.02,0.),24)
    elif style=='sahan':    # gri plastik kapak: kenarda ince uzun delikler, ortada bijon izleri
        R=.62; tyre(M,R); g=(.60,.61,.62,.12); barrel(M,R,g,.32,dk)
        M.lathe([(R-.05,.36),(R*.90,.395),(R*.62,.425),(R*.50,.405),(R*.30,.41),(0,.415)],g,56)
        for k in range(16): a=k*tau/16; M.bar(a,[(R*.66,0,.060,.424,.02),(R*.88,0,.080,.402,.02)],(.02,.02,.02,0.),bev=.2)
        M.lathe([(R*.24,.40),(R*.225,.430),(0,.436)],(.52,.53,.54,.2),30)
        for k in range(4): m=Mesh(); m.lathe([(.040,.400),(.036,.420),(0,.418)],(.05,.05,.05,.1),14); v,n,u,c,i=map(np.concatenate,(m.v,m.n,m.u,m.c,m.i)); a=k*tau/4+.4; M.add(v+[np.cos(a)*R*.40,np.sin(a)*R*.40,0],n,u,c,i)
    elif style=='yirtici':  # mat siyah, altı çatal kol
        R=.55; tyre(M,R); g=(.075,.077,.082,.35); barrel(M,R,g,.05,(.02,.02,.02,.1)); disc(M,R)
        for k in range(6):
            for q in(-1,1): M.bar(k*tau/6+.1,[(.09,q*.030,.07,.31,.14),(R*.42,q*.040,.062,.355,.13),(R*.70,q*.085,.066,.36,.12),(R*.97,q*.130,.085,.33,.10)],g,(.10,.10,.11,.4))
        hub(M,.31,.15,g,(.05,.05,.055,.3),6)
    elif style=='beskol':   # beş kollu hafif alaşım
        R=.66; tyre(M,R); barrel(M,R,al,.05,dk); disc(M,R)
        for k in range(5): M.bar(k*tau/5+.3,[(.10,0,.17,.30,.16),(R*.35,0,.165,.345,.16),(R*.6,0,.155,.36,.15),(R*.8,0,.165,.355,.14),(R*.97,0,.215,.33,.12)],al,(.45,.46,.48,.7))
        hub(M,.31,.17,al,(.12,.12,.13,.5))
    elif style=='cift':     # beş çift ince kol
        R=.68; tyre(M,R); barrel(M,R,al,.05,dk); disc(M,R)
        for k in range(5):
            for q in(-1,1): M.bar(k*tau/5+.1,[(.09,q*.055,.075,.30,.14),(R*.4,q*.065,.07,.345,.13),(R*.7,q*.095,.066,.36,.12),(R*.97,q*.135,.085,.335,.10)],al,(.4,.41,.43,.7))
        hub(M,.31,.16,al,(.7,.7,.72,.9))
    elif style=='turbin':   # kıvrık çok kol
        R=.72; tyre(M,R); g=(.55,.56,.60,.85); barrel(M,R,al,.05,dk); disc(M,R)
        for k in range(14): M.bar(k*tau/14,[(.10,0,.055,.29,.12),(R*.35,.02,.055,.34,.11),(R*.65,.075,.052,.365,.10),(R*.97,.17,.07,.34,.09)],g,(.2,.2,.22,.6))
        hub(M,.31,.16,g,(.8,.8,.82,.95))
    elif style=='klasik':   # örgü tel jant, parlak derin dudak
        R=.64; tyre(M,R); g=(.88,.88,.9,.97); barrel(M,R,g,-.05,(.5,.5,.52,.8)); disc(M,R)
        for k in range(12):
            for q in(-1,1): M.bar(k*tau/12+(.13 if q>0 else 0),[(.12,-q*.05,.03,.30 if q>0 else .27,.05),(R*.5,q*.02,.026,.27 if q>0 else .25,.04),(R*.93,q*.10,.03,.10,.04)],g,(.5,.5,.52,.8))
        hub(M,.32,.15,g,(.9,.9,.92,.98),0)
    elif style=='pist':     # yarış: altı kol, derin dudak, bronz
        R=.75; tyre(M,R); g=(.50,.34,.16,.8); barrel(M,R,(.85,.85,.87,.95),-.10,dk); disc(M,R)
        for k in range(6):
            M.bar(k*tau/6,[(.10,0,.12,.26,.14),(R*.35,0,.10,.28,.13),(R*.55,0,.10,.26,.12)],g,(.2,.13,.06,.6))
            for q in(-1,1): M.bar(k*tau/6,[(R*.5,q*.02,.075,.268,.11),(R*.75,q*.085,.066,.22,.10),(R*.955,q*.15,.08,.12,.09)],g,(.2,.13,.06,.6))
        hub(M,.28,.15,g,(.75,.1,.08,.6))
        for k in range(24): M.bar(k*tau/24,[(R-.10,0,.014,.0,.02),(R-.075,0,.014,.0,.02)],(.8,.8,.82,.9))
    elif style=='kral':     # altın: on çatal kol, çok derin parlak dudak
        R=.76; tyre(M,R); g=(.83,.58,.17,.97); barrel(M,R,(.92,.70,.28,.99),-.16,(.30,.20,.05,.7)); disc(M,R)
        for k in range(10):
            M.bar(k*tau/10,[(.10,0,.085,.25,.12),(R*.42,0,.07,.27,.11)],g,(.35,.22,.05,.8))
            for q in(-1,1): M.bar(k*tau/10,[(R*.38,q*.012,.045,.265,.09),(R*.68,q*.055,.040,.19,.08),(R*.95,q*.105,.05,.03,.07)],g,(.35,.22,.05,.8))
        hub(M,.27,.15,g,(.95,.95,.97,.98))
        for k in range(30): M.bar(k*tau/30,[(R-.10,0,.016,-.05,.02),(R-.07,0,.016,-.05,.02)],(.95,.95,.97,.98))
    elif style=='neon':     # ince ışıklı kollar, siyah gövde
        R=.74; tyre(M,R); g=(.03,.03,.035,.5); n=(.0,.42,1.,.05); barrel(M,R,g,.02,(.02,.02,.025,.3)); disc(M,R)
        for k in range(7):
            M.bar(k*tau/7,[(.10,0,.15,.28,.14),(R*.4,.02,.12,.33,.13),(R*.75,.07,.10,.34,.12),(R*.97,.12,.13,.31,.10)],g)
            M.bar(k*tau/7,[(R*.24,.004,.030,.335,.03),(R*.4,.02,.030,.352,.03),(R*.75,.07,.030,.362,.03),(R*.95,.117,.034,.335,.03)],n,bev=.2)
        M.lathe([(R-.012,.462),(R-.030,.468),(R-.046,.458)],n,48); hub(M,.30,.16,g,n)
    elif style=='elmas':    # elmas kesim: iç içe geçen parlak yüzeyler
        R=.77; tyre(M,R); g=(.93,.95,1.,.99); barrel(M,R,g,.0,(.10,.11,.14,.6)); disc(M,R)
        for k in range(8):
            for q in(-1,1): M.bar(k*tau/8,[(.09,-q*.05,.05,.31,.13),(R*.40,q*.075,.062,.36,.13),(R*.70,-q*.04,.055,.35,.11),(R*.97,q*.13,.07,.32,.09)],g,(.45,.50,.62,.95),bev=.5)
        hub(M,.33,.16,g,(.25,.55,.95,.9))
    return M

def caliper():
    M=Mesh()
    for a in np.linspace(-.42,.42,6): M.bar(np.pi+a,[(.30,0,.10,.10,.24),(.42,0,.12,.13,.27),(.54,0,.125,.10,.24)],(.45,.05,.04,.25))
    return M

def tyre_tex(path):
    W,H=1024,512; im=Image.new('L',(W*2,H*2),20); d=ImageDraw.Draw(im); r=np.random.default_rng(3); W2,H2=W*2,H*2
    # Diş: üst yarı (v 0..0.5). Eğik kılcal kanallar.
    d.rectangle([0,0,W2,H2//2],fill=44)
    for k in range(8):
        x=k*W2//8
        for a,b,s in((0,.22,70),(.27,.48,-50),(.52,.73,50),(.78,1,-70)):
            for q in(0,W2//16): d.line([(x+q,a*H2/2),(x+q+s,b*H2/2)],fill=10,width=26 if q==0 else 9); d.line([(x+q-W2,a*H2/2),(x+q+s-W2,b*H2/2)],fill=10,width=26)
    # Yanak: alt yarı; v=0.51 omuz, v=0.98 jant.
    d.rectangle([0,H2//2,W2,H2],fill=38)
    y=lambda v:int(v*H2)
    for v,c,w in((.955,20,10),(.935,60,6),(.60,24,8),(.575,58,5)): d.line([(0,y(v)),(W2,y(v))],fill=c,width=w)
    for k in range(128): d.line([(k*W2/128,y(.51)),(k*W2/128,y(.555))],fill=16,width=6)
    f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',118); f2=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',62)
    for t,x,ff,c in(('USTA SPORT',90,f,96),('185/65 R15 88T',1180,f2,80),('TUBELESS',1180+0,f2,0)):
        if c: 
            l=Image.new('L',(900,170),0); ImageDraw.Draw(l).text((10,10),t,font=ff,fill=255); im.paste(c,(x,y(.70)),l)
    a=np.asarray(im.resize((W,H),Image.LANCZOS)).astype(float); a+=r.normal(0,3,a.shape); Image.fromarray(np.clip(a,0,255).astype(np.uint8)).convert('RGB').save(path,quality=88)


CT={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}

class Src:
    def __init__(s,f):
        b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; s.g=json.loads(b[20:20+n]); s.b=b[28+n:]
        s.items=[]; 
        for r in s.g['scenes'][0]['nodes']: s.walk(r,np.eye(4),'')
    def acc(s,i):
        a=s.g['accessors'][i]; v=s.g['bufferViews'][a['bufferView']]; t=CT[a['componentType']]; c=NC[a['type']]
        o=v.get('byteOffset',0)+a.get('byteOffset',0); sz=np.dtype(t).itemsize*c; st=v.get('byteStride') or sz
        raw=np.frombuffer(s.b,np.uint8,count=st*(a['count']-1)+sz,offset=o)
        ix=np.arange(a['count'])[:,None]*st+np.arange(sz); return raw[ix].copy().view(t).reshape(a['count'],c)
    def mat(s,n):
        if 'matrix' in n: return np.array(n['matrix'],float).reshape(4,4).T
        m=np.eye(4); x,y,z,w=n.get('rotation',[0,0,0,1])
        m[:3,:3]=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])@np.diag(n.get('scale',[1,1,1]))
        m[:3,3]=n.get('translation',[0,0,0]); return m
    def walk(s,i,m,path):
        n=s.g['nodes'][i]; m=m@s.mat(n); path+='/'+n.get('name','')
        if 'mesh' in n:
            for p in s.g['meshes'][n['mesh']]['primitives']:
                A=p['attributes']; v=s.acc(A['POSITION']).astype(float); v=(np.c_[v,np.ones(len(v))]@m.T)[:,:3]
                no=s.acc(A['NORMAL']).astype(float)@np.linalg.inv(m[:3,:3]); no/=np.maximum(np.linalg.norm(no,axis=1,keepdims=True),1e-9)
                mt=s.g['materials'][p['material']]; pb=mt.get('pbrMetallicRoughness',{}); tx=pb.get('baseColorTexture') or mt.get('occlusionTexture')
                uv=s.acc(A['TEXCOORD_%d'%(tx or {}).get('texCoord',0)]).astype(float) if 'TEXCOORD_0' in A else np.zeros((len(v),2))
                k=(tx or {}).get('extensions',{}).get('KHR_texture_transform')
                if k:
                    c,sn=np.cos(k.get('rotation',0)),np.sin(k.get('rotation',0)); u=uv*k.get('scale',[1,1])
                    uv=np.c_[c*u[:,0]+sn*u[:,1],-sn*u[:,0]+c*u[:,1]]+k.get('offset',[0,0])
                idx=s.acc(p['indices']).ravel().astype(np.uint32) if 'indices' in p else np.arange(len(v),dtype=np.uint32)
                if np.linalg.det(m[:3,:3])<0: idx=idx.reshape(-1,3)[:,::-1].ravel()
                s.items.append(dict(name=n.get('name','')+'|'+path,mat=mt,v=v,n=no,uv=uv,i=idx))
        for c in n.get('children',[]): s.walk(c,m,path)
    def img(s,t):
        x=s.g['images'][s.g['textures'][t['index']]['source']]; v=s.g['bufferViews'][x['bufferView']]; o=v.get('byteOffset',0)
        return Image.open(io.BytesIO(s.b[o:o+v['byteLength']])).convert('RGB')
