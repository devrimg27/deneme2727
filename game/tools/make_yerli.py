"""Kendi çizdiğimiz arabalar (carsdf.py ile). Kullanım: python make_yerli.py CIKTI_KLASORU sahin serce yirtici
Çıkan npz'leri convert_cars.py oyuna çevirir. Şahin, Serçe ve kamyonette hazır model kullanılmaz;
ölçüler dönemin arabalarının genel ölçüleridir, ayrıntılar açık lisanslı sokak fotoğraflarına bakılarak çizilir. Toros, LISANS.md'deki Renault 12 modelinden (r12.glb) sadeleştirilir, amblemleri atılır."""
import sys,os
import numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from carsdf import *

def sedan(o):
    """Üç hacimli dört kapılı gövde. o: ölçüler."""
    W,Py,HT,FR,RR=o['plan'],o['sect'],o['deck'],o['front'],o['rear']; Gz,Xf,Xr,Rf=o['gside'],o['wind'],o['back'],o['roof']; yb=o['belt']; af,ar,yw,Ra=o['af'],o['ar'],o['yw'],o['arch']
    def lower(x,y,z):
        a=np.abs(z); rho=np.minimum(np.hypot(x-af,y-yw),np.hypot(x-ar,y-yw)); lip=o.get('lip',.012)*np.exp(-(np.maximum(rho-Ra,0)/.035)**2)*step(y,.2,.3)
        side=(a-(W(x)+Py(y)+lip))*.97; top=(y-(HT(x)-o.get('crown',.035)*(z/.8)**2+o.get('ridge',.0)*step(o.get('rz',lambda x:.5+0*x)(x)-a,-.016,.016)*step(x,.5,.9)))*.98
        fr=x-(FR(y)-o.get('fcurve',.06)*(z/.8)**2-o.get('fcorner',.05)*np.maximum(a/.8-.72,0)**2*12); rr=RR(y)-x+o.get('rcurve',.05)*(z/.8)**2
        return rmax(.02,rmax(o['rs'],side,top),rmax(o['rc'],fr,rr*1.0)) if 0 else rmax(o['rt'],rmax(o['rc'],side,fr,rr),top,o['y0']-y)
    def green(x,y,z):
        a=np.abs(z); side=(a-(Gz(y)-o.get('gtaper',.03)*((x-o['gx'])/.9)**2))*.96; w=(x-(Xf(y)-o.get('wcurve',.10)*(z/.7)**2))*o['wn']; b=((Xr(y)+o.get('bcurve',.06)*(z/.7)**2)-x)*o['bn']; r=y-(Rf(x)-.03*(z/.6)**2)
        return np.maximum(rmax(o.get('ra',.05),rmax(.05,side,w,b),r),yb-.12-y)
    f=lambda x,y,z:rmin(.012,lower(x,y,z),green(x,y,z)); c=Car(f); c.lower=lower; c.green=green
    M=mesh(f,(o['x0'],o['y0']-.03,0-.0004),(o['x1'],o['top']+.04,1.0)); v,t=M
    # Ayna düzlemi: tam z=0'dan kes.
    _,M=split(M,lambda v:v[:,2]); v,t=M; keep=~(abs(v[t][:,:,2]).max(1)<1e-4); M=clean(v,t[keep])
    return c,M

def side_poly(p,r=.03): q=Poly(p,r); F=lambda v:np.maximum(q(v[:,0],v[:,1]),.35-v[:,2]); F.q=q; return F
def top_poly(p,r,y): q=Poly(p,r); F=lambda v:np.maximum(q(v[:,0],v[:,2]),y-v[:,1]); F.q=q; return F
def end_poly(p,r,sx,xmin): q=Poly(p,r); F=lambda v:np.maximum(q(v[:,2],v[:,1]),xmin-sx*v[:,0]); F.q=q; return F
sym=lambda p:p+[(-a,b) for a,b in p[::-1]]

def seal(c,name,path,w,h,**k): c.add(name,c.sweep(path,w,h,**k))
def liner(c,name,M,d=-.026,keep=4):
    a=thin(M,keep); v,t=a
    if len(t): n=grad(c.f,v); T=np.concatenate([(v+n*d)[t],-n[t]],2)[:,::-1]; c.add(name,T,True,{'doorr':'doorl'}.get(name.split('_')[0]) and name.replace('doorr','doorl') or name.replace('rearr','rearl'))

def arches(c,M,o):
    for ax in(o['af'],o['ar']):
        R=o['arch']; yw=o['yw']; F=lambda v:np.maximum(np.where(v[:,1]>yw,np.hypot(v[:,0]-ax,v[:,1]-yw),np.abs(v[:,0]-ax))-R,.42-v[:,2]); a,M=split(M,F)
        th=np.linspace(-.32,np.pi+.32,26); e=np.stack([ax+R*np.cos(th),yw+R*np.sin(th)],1); e[:,0]=np.clip(e[:,0],ax-R,ax+R)
        P=c.on('z',e[:,0],np.maximum(e[:,1],o['y0']+.02),c.lower); n=np.stack([-np.cos(th),-np.sin(th),0*th],1); I=P.copy(); I[:,2]=.42; A,B=np.c_[P-[0,0,.004],n],np.c_[I,n]
        T=np.concatenate([np.stack([A[:-1],A[1:],B[1:]],1),np.stack([A[:-1],B[1:],B[:-1]],1)]); c.add('trim|dark',face(T))
        m=np.array([ax,yw,.42,0,0,1.]); B=B.copy(); B[:,3:]=[0,0,1]; c.add('trim|dark',face(np.stack([np.tile(m,(len(B)-1,1)),B[:-1],B[1:]],1)))
        # kıvrık çamurluk ağzı
        c.add('body_paint',c.sweep(P,.016,.006,False,f=c.lower))
    return M

def windows(c,M,name,polys,mat,other,wmat='black',w=.018):
    """Yan camlar: kasadan keser, camı içeri koyar, fitilini geçer."""
    g=name.split('_')[0]
    for p in polys:
        F=side_poly(p,.028); a,_=split(M,F); _,M=split(M,F); a=thin(a)
        c.add(g+'_glass' if g!='body' else 'glass',c.skin(a,-.014),True,(other.split('_')[0]+'_glass') if other else None)
        q=F.q.path(.03); P=c.on('z',q[:,0],q[:,1]); gn=(g+'_trim|' if g!='body' else 'trim|'); T=c.sweep(P,w,.006); c.add(gn+wmat,T,True,other and other.split('_')[0]+'_trim|'+wmat)
        T=c.skirt(split(M,F)[1],.0) if 0 else None
        n=grad(c.f,P); A,B=np.c_[P,n],np.c_[P-n*.026,n]; i=np.arange(len(P)); j=(i+1)%len(P); m=P.mean(0); o=unit(m-P); A[:,3:]=B[:,3:]=o
        c.add(gn+'black',face(np.concatenate([np.stack([A[i],A[j],B[j]],1),np.stack([A[i],B[j],B[i]],1)])),True,other and other.split('_')[0]+'_trim|black')
    return M

def panel(c,M,name,F,keep=.12,other=None,wins=(),wmat='black',flange=.03,lin=None,gap=.0028):
    """Kapı, kaput, bagaj: keser, camlarını açar, kenarını ve içini kapatır."""
    a,_=split(M,lambda v:F(v)+gap); _,r=split(M,lambda v:F(v)-gap)
    z,_=split(M,lambda v:abs(F(v)+flange/2-.004)-flange/2)
    for p in wins: _,z=split(z,side_poly(p,.028))
    z=thin(z,3); c.add('body_paint',c.skin(z,-.02))
    c.add(name,c.skirt(thin(a),.02),True,other)
    if wins: a=windows(c,a,name,wins,None,other,wmat)
    a=thin(a); c.add(name,c.skin(a),True,other)
    if lin: liner(c,lin,a)
    return r

def slot(c,name,p,axis,r=.01,d=.0015,sx=1,xmin=0):
    """Yüzeyde ince koyu çizgi ya da leke (havalandırma, benzin kapağı)."""
def outline(c,name,p,axis,w,h,**k):
    P=c.on(axis,p[:,0],p[:,1]); c.add(name,c.sweep(P,w,h,**k))

def ribs(axis,step_,amp):
    def g(v,n): return unit(n+np.eye(3)[axis]*(amp*np.sign(np.sin(v[:,axis]*2*np.pi/step_))*abs(np.sin(v[:,axis]*2*np.pi/step_))**.6)[:,None])
    return g

def lens(c,name,box_,axis,d,wave=None,r=.008,nx=48,ny=10,other=None,mirror=True,f=None):
    """Yüzeyi izleyen far ya da stop camı. box_: (z0,y0,z1,y1)."""
    z0,y0,z1,y1=box_; a,b=np.linspace(z0,z1,nx+1),np.linspace(y0,y1,ny+1); A,B=np.meshgrid(a,b,indexing='ij'); P=c.on(axis,A.ravel(),B.ravel(),f or c.lower); n=grad(f or c.lower,P); V=P+n*d; N=n if wave is None else wave(P,n)
    # kenarları hafif yuvarlat
    e=np.minimum(np.minimum(A-z0,z1-A),np.minimum(B-y0,y1-B)).ravel(); q=np.clip(1-e/r,0,1); V=V-n*(q**2*r*.6)[:,None]
    o=np.stack([0*e,np.where((B.ravel()-(y0+y1)/2)>0,1,-1)*(np.minimum(B-y0,y1-B).ravel()<r*.7),np.where((A.ravel()-(z0+z1)/2)>0,1,-1)*(np.minimum(A-z0,z1-A).ravel()<r*.7)],1); N=unit(N+o*.8)
    G=np.c_[V,N].reshape(nx+1,ny+1,6); T=np.concatenate([np.stack([G[:-1,:-1],G[1:,:-1],G[1:,1:]],2).reshape(-1,3,6),np.stack([G[:-1,:-1],G[1:,1:],G[:-1,1:]],2).reshape(-1,3,6)]); c.add(name,face(T),mirror,other)

def headlamp(c,b,f=None,deep=.046,amp=.10,bulb=True):
    """Köşeli far: arkada parlak çanak, ortada ampul siperi, önde dikey yivli saydam cam."""
    f=f or c.lower; z0,y0,z1,y1=b; u,v=np.linspace(-1,1,25),np.linspace(-1,1,17); U,V=np.meshgrid(u,v,indexing='ij'); Z,Y=(z0+z1)/2+U*(z1-z0)/2,(y0+y1)/2+V*(y1-y0)/2
    P=c.on('x',Z.ravel(),Y.ravel(),f).reshape(25,17,3); P[...,0]-=.010+deep*((1-U**4)*(1-V**4))**.7; n=np.cross(np.gradient(P,axis=0),np.gradient(P,axis=1)); n=unit(n*np.sign(n[...,:1]+1e-9)); G=np.concatenate([P,n],2)
    c.add('lampr_lamp',face(np.concatenate([np.stack([G[:-1,:-1],G[1:,:-1],G[1:,1:]],2).reshape(-1,3,6),np.stack([G[:-1,:-1],G[1:,1:],G[:-1,1:]],2).reshape(-1,3,6)])),True,'lampl_lamp')
    m=P[12,8]
    if bulb: c.add('lampr_trim|chrome',lathe([(.030,.012),(.032,.022),(.026,.030),(0,.033)],m,[1,0,0],18),True,'lampl_trim|chrome'); c.add('lampr_trim|white',lathe([(.017,.030),(.010,.038),(0,.040)],m,[1,0,0],12),True,'lampl_trim|white')
    lens(c,'lampr_lens',b,'x',-.003,ribs(2,.016,amp),nx=int((z1-z0)/.004),ny=3,other='lampl_lens',f=f)

def bumper(c,o,y0,y1,out,sx,wrap,r=.018,mat='black',grp=None,groove=None,keep=.16,zlim=9,extra=None,gm='dark',tilt=0,hip=None,name=None,mouth=None,side=.55):
    """Gövde hattını izleyen tampon."""
    W=o['plan']; F=o['front'] if sx>0 else o['rear']; ym=(y0+y1)/2; base=float(F(ym)); fc=o.get('fcurve',.06) if sx>0 else o.get('rcurve',.05)
    def g(x,y,z):
        a=np.abs(z); s=a-(W(x)+out*side); e=sx*(x-base)+fc*(z/.8)**2-out*(1 if extra is None else extra(z))+tilt*np.maximum(y1-.12-y,0)+(0 if hip is None else .011*step(hip-y,-.006,.006)); q=rmax(.09,s,e); inn=rmax(.07,s+out*side+.035,e+out+.04)
        h=np.abs(y-ym)-(y1-y0)/2; k=rmax(r,q,h); 
        k=np.maximum(np.maximum(k,-inn),np.maximum(sx*(wrap-x),a-zlim))
        for z0,y0_,w_,h_ in mouth or (): k=rmax(.012,k,-rmax(.03,np.abs(a-z0)-w_,np.abs(y-y0_)-h_))
        return k
    lo=(min(wrap-.02,base-.2),y0-.03,-.0004) if sx>0 else (base-out-.05,y0-.03,-.0004); hi=(base+out+.05,y1+.03,1.0) if sx>0 else (wrap+.02,y1+.03,1.0)
    M=mesh(g,lo,hi,.009); _,M=split(M,lambda v:v[:,2]); v,t=M; M=clean(v,t[~(abs(v[t][:,:,2]).max(1)<1e-4)]); M=thin(M,1.5,g); c.add(name or ('bumperf' if sx>0 else 'bumperr')+'_trim|'+mat,c.skin(M,f=g))
    if groove: # ortadaki çizgi
        z=np.linspace(0,W(base)-.10,16); P=c.on('x' if sx>0 else '-x',z,np.full(16,groove),g); xs=np.linspace(P[-1,0]-sx*.12,wrap+sx*.01,8); Q=c.on('z',xs,np.full(8,groove),g); c.add(('bumperf' if sx>0 else 'bumperr')+'_trim|'+gm,c.sweep(np.r_[P,Q],.020,.004,False,f=g))
    return g

def wheels(c,o):
    for i,ax in enumerate((o['af'],o['ar'])): w=o['tw']; c.add('wheel',rbox([ax,o['tr'],o['track'][i]],[2*o['tr'],2*o['tr'],w]))

def handle(c,x,y,name,other,mat='black',L_=.13,flap=False):
    if flap: # yuvalı plastik kulp: siyah çerçeve, içinde çekilen dil
        p=c.on('z',np.array([x]),np.array([y]),c.lower)[0]; n=grad(c.lower,p[None])[0]; t='_trim|'; c.add(name+t+'black',rbox(p,[.118,.062,.012],.006,2),True,other+t+'black'); c.add(name+t+'dark',rbox(p+n*.0052+[0,-.010,0],[.098,.026,.004],.0015,1),True,other+t+'dark'); c.add(name+t+'black',rbox(p+n*.012+[0,.011,0],[.100,.026,.014],.006,2),True,other+t+'black'); return
    p=c.on('z',x,y,c.lower)[None][0] if np.ndim(x) else c.on('z',np.array([x]),np.array([y]),c.lower)[0]; n=grad(c.lower,p[None])[0]
    c.add(name+'_trim|'+mat,rbox(p+n*.026,[L_,.022,.014],.006,2),True,other+'_trim|'+mat)
    for q in(-1,1): c.add(name+'_trim|'+mat,rbox(p+n*.012+[q*(L_/2-.014),0,0],[.026,.028,.026],.006,1),True,other+'_trim|'+mat)
    c.add(name+'_trim|dark',rbox(p+n*.0015,[L_*.72,.036,.004],.0015,1),True,other+'_trim|dark')

def mirror_(c,at,name,other,sz=(.075,.105,.17),mat='black'):
    at=np.array(at); g=lambda x,y,z:rmax(.03,np.abs(y-at[1])-sz[1]/2,np.abs(z-at[2])-sz[2]/2,rmax(.05,(x-at[0])-sz[0]/2,-(x-at[0])-sz[0]/2))
    M=thin(mesh(g,at-np.array(sz)*.7,at+np.array(sz)*.7,.008),1.5,g); T=c.skin(M,f=g); c.add(name+'_trim|'+mat,T,True,other+'_trim|'+mat)
    c.add(name+'_trim|mirror',rbox(at-[sz[0]/2+.0005,0,0],[.004,sz[1]-.022,sz[2]-.024],.0015,1),True,other+'_trim|mirror')
    c.add(name+'_trim|'+mat,tube([at-[0,.01,sz[2]*.4],at-[-.01,.03,sz[2]*.4+.06]],[.02,.026],8),True,other+'_trim|'+mat)

def wiper(c,x,z,ang,L_=.42):
    p=c.on('y',np.array([x]),np.array([z]))[0]+[0,.012,0]; F=c.green; t=np.linspace(0,1,8); y=p[1]+.03+t*L_*np.sin(ang); zz=p[2]+t*L_*np.cos(ang); P=c.on('x',zz,y,F,d=.014); c.add('trim|black',tube(P,.0045,5),False); c.add('trim|black',tube([p,P[0]],[.012,.006],6),False)
    c.add('trim|black',c.sweep(P[2:]+0,.012,.006,False,f=F),False)

def klasik(o,d):
    """Şahin ve Serçe: gövde ölçüsü o, ayrıntılar d."""
    c,M=sedan(o); M=arches(c,M,o); yl=o['belt']
    for sx,ax,p,mn in((1,'x',sym(d['wf']),.2),(-1,'-x',sym(d['wr']),.7)):
        F=end_poly(p,.045,sx,mn); a,M=split(M,F); c.add('glass',c.skin(thin(a),-.008)); q=F.q.path(.03); q=q[q[:,0]>=-1e-6]
        k=np.argmax(np.linalg.norm(q-np.roll(q,1,0),axis=1)); q=np.roll(q,-k,0); P=c.on(ax,q[:,0],q[:,1],c.green); c.add('trim|rubber',c.sweep(P,.030,.009,False,f=c.green))
        n=grad(c.green,P); A,B=np.c_[P,n],np.c_[P-n*.03,n]; A[:,3:]=B[:,3:]=unit(P.mean(0)*[1,1,0]-P); c.add('trim|black',face(np.concatenate([np.stack([A[:-1],A[1:],B[1:]],1),np.stack([A[:-1],B[1:],B[:-1]],1)])))
    sm=d.get('seal','black')
    a,M=split(M,lambda v:np.maximum(v[:,1]-o['y0']-.066,abs(v[:,0])-(o['af']-o['arch'])-.03)); a=thin(a); c.add('trim|black',c.skin(a,.004)); c.add('trim|black',c.skirt(a,.02,d=.004))
    M=panel(c,M,'doorr_paint',side_poly(d['fd'],.02),.10,'doorl_paint',d['fw'],sm,lin='doorr_trim|cloth'); M=panel(c,M,'rearr_paint',side_poly(d['rd'],.02),.10,'rearl_paint',d['rw'],sm,lin='rearr_trim|cloth')
    if 'altb' in d: a,M=split(M,lambda v:np.maximum(v[:,1]-d['altb'],v[:,0]+1.5)); c.add('trim|black',c.skin(thin(a)))
    hx,hz,hy=d['hood']; q=Poly([(hx,-hz),(2.3,-hz),(2.3,hz),(hx,hz)],.03)
    M=panel(c,M,'hood_paint',lambda v:np.maximum(np.maximum(q(v[:,0],v[:,2]),hy-v[:,1]),v[:,1]-1.02),.10,lin='hood_trim|dark')
    tx,tz,ty,tz2,ty2=d['trunk']
    M=panel(c,M,'trunk_paint',lambda v:np.maximum(v[:,0]-tx,np.minimum(np.maximum(abs(v[:,2])-tz,ty-v[:,1]),np.maximum(abs(v[:,2])-tz2,ty2-v[:,1]))),.12,lin='trunk_trim|dark')
    # Ön yüz
    z1,z2,y0,y1=d['nose']; F=end_poly(sym([(0,y0),(z1,y0),(z2,y1),(0,y1)]),.006,1,1.5); a,M=split(M,F); a=thin(a); c.add('trim|black',c.skirt(a,.055)); c.add('trim|black',c.skin(a,-.055))
    zg=d['grille']; ys=np.arange(y0+.03,y1-.012,d.get('slat',.0262))
    for y in ys: P=c.on('x',np.linspace(0,zg,9),np.full(9,y),c.lower,d=-.014); c.add('trim|black',c.sweep(P,.007,.022,False,f=c.lower,sink=.012,sec=[(-1,0),(-.8,1),(.8,1),(1,0)]))
    for z in np.arange(0,zg-.03,d.get('bar',.14)): p_=c.on('x',np.array([z]),np.array([(y0+y1)/2]),c.lower,d=-.026)[0]; c.add('trim|black',rbox(p_,[.012,y1-y0-.02,.006],.002,1),z>0)
    for y in d.get('chrome',(y0+.006,y1-.0075)): P=c.on('x',np.linspace(0,zg if not d.get('ring') else z1,12),np.full(12,y),c.lower,d=-.004); c.add('trim|chrome',c.sweep(P,.009,.008,False,f=c.lower))
    headlamp(c,d['lamp']); zz=d['lamp'][0]-.007; p_=c.on('x',np.array([zz]),np.array([(y0+y1)/2]),c.lower,d=-.036)[0]; c.add('trim|black',rbox(p_,[.066,y1-y0-.006,.010],.003,1))
    for nm,bx,axis,wv,ot in d['lens']: lens(c,nm,bx,axis,-.005 if axis=='x' else .004,ribs(*wv),nx=48 if wv[0]==2 else 8,ny=5 if wv[0]==2 else 26,other=ot)
    # Arka lambaların yuvası
    a0,b0,a1,b1=d['tail']; F=end_poly([(a0,b0),(a1,b0),(a1,b1),(a0,b1)],.006,-1,1.7); a,M=split(M,F); a=thin(a); c.add('trim|black',c.skirt(a,.03)); c.add('trim|black',c.skin(a,-.03))
    bm=d.get('bumpmat','black')
    for sx,(y0_,y1_,out,wr,gr) in((1,d['bf']),(-1,d['br'])):
        g=bumper(c,o,y0_,y1_,out,sx,wr,groove=gr,mat=bm,gm=d.get('bumpline','dark'),tilt=d.get('tilt',0),hip=d.get('hip'),side=d.get('side',.55))
        if sx>0:
            for y,zm,h in d.get('slots',()): c.add('bumperf_trim|dark',c.sweep(c.on('x',np.linspace(0,zm,12),np.full(12,y),g),h,.004,False,n=[1,0,0]))
            if 'bind' in d: b=d['bind']; c.add('bumperf_trim|dark',c.sweep(c.on('x',np.linspace(b[0]-.012,b[2]+.012,6),np.full(6,(b[1]+b[3])/2),g),b[3]-b[1]+.02,.002,False,f=g)); lens(c,'bumperf_trim2|orange',b,'x',.006,ribs(1,.012,.3),nx=10,ny=16,f=g)
    ys=d['strip']
    for x0,x1,g in d['strips']:
        n=max(3,int(abs(x1-x0)/.08)); x=np.linspace(x0,x1,n); k='trim|' if g=='body' else g+'_trim|'; ot=None if g=='body' else g.replace('rr','rl')+'_trim|'
        if d.get('stripw',.052)>.03: c.add(k+'black',c.sweep(c.on('z',x,np.full(n,ys),c.lower),d.get('stripw',.052),.012,False,f=c.lower),True,ot and ot+'black')
        if d.get('stripchrome',1): c.add(k+'chrome',c.sweep(c.on('z',x,np.full(n,ys),c.lower),.007 if d.get('stripw',.052)>.03 else .014,.0135 if d.get('stripw',.052)>.03 else .006,False,f=c.lower),True,ot and ot+'chrome')
    hm=d.get('handle','black'); fl=d.get('flap',False); handle(c,d['hx'][0],d['hy'],'doorr','doorl',hm,flap=fl); handle(c,d['hx'][1],d['hy'],'rearr','rearl',hm,flap=fl)
    ay=c.on('y',np.array([1.02]),np.array([.60]),c.lower)[0]; c.add('trim|black',tube([ay-[0,.01,0],ay+[-.10,.24,.0],ay+[-.24,.56,0]],[.006,.0035,.0022],5),False)
    if 'vent' in d:
        a,_=split(M,side_poly(d['vent'],.01)); c.add('trim|black',c.skin(thin(a),.004)); V=np.array(d['vent'])
        for k in range(1,5): t=k/5; P=c.on('z',np.array([V[0,0]*(1-t)+V[3,0]*t,V[1,0]*(1-t)+V[2,0]*t]),np.array([V[0,1]*(1-t)+V[3,1]*t]*2),c.green); c.add('trim|dark',c.sweep(P,.008,.008,False,f=c.green))
    x=np.linspace(d['drip'][0],d['drip'][1],22); y=d['drip'][2]-.022*((x-o['gx'])/.6)**2; c.add('body_paint',c.sweep(c.on('z',x,y,c.green),.012,.010,False,f=c.green))
    mirror_(c,d['mirror'],'doorr','doorl',mat=d.get('mirrormat','black')); wx=d['wiper']; wiper(c,wx,-.42,.12); wiper(c,wx,.10,.12)
    r=o['ar']; e=o['x0']+.03; c.add('trim|steel',tube([[r-.05,.23,.42],[r-.75,.24,.42],[e,.235,.42]],.022,10),False); c.add('trim|dark',tube([[e+.07,.235,.42],[e-.001,.235,.42]],.018,8),False)
    c.add('trim|dark',rbox([-.15,.215,0],[3.4,.03,1.2],.01,1),False)
    hb=c.on('y',np.array([hx-.0]),np.array([0]),c.lower)[0,1]; fx=float(o['front'](.6))-.16; c.add('trim|dark',rbox([(hx+fx)/2,.40,0],[fx-hx,.03,1.24],.01,1),False); c.add('trim|dark',rbox([hx-.02,(.38+hb-.035)/2,0],[.03,hb-.415,1.3],.01,1),False); c.add('trim|dark',rbox([(hx+fx)/2,.60,.63],[fx-hx,.42,.02],.008,1))
    c.add('trim|dark',rbox([(tx+o['ar']-.85)/2,.45,0],[.75,.03,1.2],.01,1),False)
    q=Poly(d['cap'],.012).path(.03); c.add('trim|dark',c.sweep(c.on('z',q[:,0],q[:,1],c.lower),.005,.0025,f=c.lower),False)
    kit(c,o,d); a=thin(M); c.add('body_paint',c.skin(a)); liner(c,'trim|cloth',split(M,lambda v:yl-v[:,1])[0]); wheels(c,o)
    return c

def shape(c,name,g,lo,hi,h=.009,mirror=True):
    M=mesh(g,lo,hi,h)
    if lo[2]<=0: _,M=split(M,lambda v:v[:,2]); v,t=M; M=clean(v,t[~(abs(v[t][:,:,2]).max(1)<1e-4)])
    c.add(name,c.skin(thin(M,1.5,g),f=g),mirror)

def kit(c,o,d):
    """Modifiye parçaları. Her biri ayrı takılır: kiton spor ön tampon, kitdudak ön dudak, kityan marşpiyel, kitarka spor arka tampon,
    kitkanat bagaj kanadı, kitsis sis farı, kitpanjur arka cam panjuru, kitkas far kaşı, kithava kaput hava girişi."""
    k=d['kit']; fr=o['front']; fc=o.get('fcurve',.06); W=o['plan']; Y=o['y0']; B=float(fr((k['y1']+.17)/2)); out=k['out']
    # Spor ön tampon: gövde rengi, ortada büyük ızgaralı ağız, iki yanda hava girişi
    mid=(Y+.02+.345)/2; hh=(.345-Y-.02)/2; g=bumper(c,o,Y-.055,k['y1'],out,1,k['wf'],r=.030,name='kiton_paint',side=k.get('side',.55),mouth=[(0,mid,.44,hh),(.60,mid+.005,.085,hh-.014)],keep=.2)
    c.add('kiton_trim|dark',c.sweep(c.on('x',np.linspace(0,.70,16),np.full(16,mid),g,d=0)*[0,1,1]+np.c_[np.array([float(fr(mid))+out-.036-fc*(z/.8)**2-.45*max(z-.52,0)**2*3 for z in np.linspace(0,.70,16)]),np.zeros((16,2))],2*hh+.05,.004,False,n=[1,0,0]))
    X=lambda z:float(fr(mid))+out-.030-fc*(z/.8)**2-1.35*max(abs(z)-.52,0)**2
    for y in np.linspace(mid-hh+.012,mid+hh-.012,5): c.add('kiton_trim|black',tube([[X(z),y,z] for z in np.linspace(0,.69,12)],.0045,5))
    for z in np.arange(.045,.69,.045): c.add('kiton_trim|black',rbox([X(z),mid,z],[.006,2*hh,.006],.002,1))
    def split_(x,y,z): a=np.abs(z); e=x-(B+out+.035-fc*(z/.8)**2); return rmax(.006,rmax(.10,a-(W(x)+out*k.get('side',.55)+.012),e),np.abs(y-(Y-.058))-.009,k['wf']+.02-x)
    shape(c,'kiton_trim|black',split_,(1.4,Y-.09,-.0004),(2.4,Y-.03,1.0),.008)
    # Ön dudak: fabrika tamponunun altına
    def lip(x,y,z): a=np.abs(z); e=x-(B+k['lip']-fc*(z/.8)**2)+.25*(Y+.05-y)*-1; s_=a-(W(x)+.02); q=rmax(.10,s_,e); return rmax(.012,q,-(q+.06),np.abs(y-(Y-.012))-.055,k['wf']-x)
    shape(c,'kitdudak_trim|black',lip,(1.4,Y-.10,-.0004),(2.4,Y+.08,1.0))
    # Marşpiyel
    L_=o['af']-o['arch']-.012; m0=(o['af']+o['ar'])/2; L2=(o['af']-o['ar'])/2-o['arch']-.012
    def skirt_(x,y,z): return rmax(.016,np.abs(z-(W(x)-.022+.040*step(Y+.10-y,-.02,.10)))-.036,np.abs(y-(Y+.018))-.082,np.abs(x-m0)-L2)
    shape(c,'kityan_paint',skirt_,(-1.0,Y-.10,.55),(1.0,Y+.14,.98)); x=np.linspace(m0-L2+.05,m0+L2-.05,12); c.add('kityan_trim|black',tube(np.stack([x,0*x+Y-.056,W(x)+.028],1),.011,8))
    # Spor arka tampon, kanatçıklı difüzör, çift çıkış
    rb=float(o['rear']((k['r1']+.2)/2)); g=bumper(c,o,Y-.03,k['r1'],k['rout'],-1,k['wr'],r=.030,name='kitarka_paint',side=k.get('side',.55),mouth=[(0,Y+.02,.46,.085)])
    xb=rb-k['rout']; c.add('kitarka_trim|dark',rbox([xb+.075,Y+.045,0],[.02,.17,.96],.004,1,rot('z',-14)),False)
    for z in(0,.13,.26,.39): c.add('kitarka_trim|black',rbox([xb+.045,Y+.018,z],[.13,.115,.010],.003,1),z>0)
    for z in(.31,.42): c.add('kitarka_trim|chrome',lathe([(.030,.16),(.034,.10),(.034,-.03),(.038,-.035),(.036,-.04),(.029,-.036),(.028,.06)],[xb-.005,Y+.035,z],[1,0,0],18),False); c.add('kitarka_trim|dark',lathe([(.030,.05),(.0,.05)],[xb-.005,Y+.035,z],[1,0,0],14),False)
    # Kanat: iki ayak üstünde profil
    wx,wy,ws=k['wing']
    def wing(x,y,z): t=(x-wx)/.17; th=.020*np.sqrt(np.clip((1-t)*.5,0,1))*(1+.6*t)+.004; return rmax(.008,np.abs(y-(wy-.035*t+.02*t*t-.030*(z/ws)**4))-th,np.abs(x-wx)-.17,np.abs(z)-ws)
    shape(c,'kitkanat_paint',wing,(wx-.2,wy-.10,-.0004),(wx+.2,wy+.12,ws+.03),.007)
    dy=c.on('y',np.array([wx]),np.array([k['leg']]),c.lower)[0,1]; c.add('kitkanat_paint',rbox([wx+.02,(dy+wy)/2,k['leg']],[.13,wy-dy+.02,.024],.010,2)); c.add('kitkanat_trim2|red',rbox([wx-.172,wy+.042,0],[.010,.012,.34],.003,1),False)
    # Sarı sis farları
    for z in(k['fz'],k['fz']+.155):
        x=float(fr(.33))+max(out,k['lip'])-fc*(z/.8)**2-.9*max(z-.5,0)**2+.012+k.get('fx',0); y=k['fy']
        c.add('kitsis_trim|chrome',lathe([(.0,-.06),(.045,-.055),(.066,-.015),(.070,.012),(.062,.016)],[x,y,z],[1,0,0],22)); c.add('kitsis_trim2|yellow',lathe([(.063,.010),(.045,.019),(.02,.024),(.0,.025)],[x,y,z],[1,0,0],22)); c.add('kitsis_trim|black',rbox([x-.03,y+.075,z],[.03,.06,.02],.004,1))
    # Arka cam panjuru
    (x0,y0),(x1,y1),w0,w1=k['cam']; t_=unit(np.array([x1-x0,y1-y0,0.])); nn=np.array([-t_[1],t_[0],0]); nn=nn*np.sign(nn[1])
    for q in np.linspace(.04,.93,8):
        p=np.array([x0+(x1-x0)*q,y0+(y1-y0)*q,0])+nn*.050; w=w0+(w1-w0)*q; z=np.linspace(-w,w,13); P=np.tile(p,(13,1)); P[:,2]=z; P[:,0]+=k.get('cb',.06)*(z/.7)**2; c.add('kitpanjur_trim|black',c.sweep(P,.056,.006,False,n=unit(nn*.62-t_*.70),sec=[(-1,-1),(-1,1),(1,1),(1,-1),(-1,-1)]),False)
    for q in(-.62,0,.62): c.add('kitpanjur_trim|black',tube([[x0+k.get('cb',.06)*(q*w0/.7)**2,y0,q*w0]+nn*.030,[x1+k.get('cb',.06)*(q*w1/.7)**2,y1,q*w1]+nn*.030],.008,6),False)
    # Kaput hava girişi
    hx,hy=k['hood']; f=lambda x,y,z:rmax(.022,np.abs(z)-.175-.02*(x-hx),y-(hy(x)+.058*step(x,hx-.32,hx+.02)),x-(hx+.13-.4*np.maximum(y-hy(hx),0)),hy(x)-.03-y)
    M=mesh(f,(hx-.36,float(hy(hx+.1))-.06,-.0004),(hx+.17,float(hy(hx-.3))+.10,.23),.0075); _,M=split(M,lambda v:v[:,2]); v,t=M; M=clean(v,t[~(abs(v[t][:,:,2]).max(1)<1e-4)]); c.add('kithava_paint',c.skin(thin(M,1.2,f),f=f)); c.add('kithava_trim|dark',rbox([hx+.116,float(hy(hx+.12))+.027,0],[.02,.026,.29],.006,1),False)
    # Far kaşı
    if 'brow' in k:
        z0,z1,y0,y1=k['brow']; z=np.linspace(z0,z1,14); n=5; G=[]
        for i in range(n+1): y=y1+(y0+(1-(z-z0)/(z1-z0))*-k.get('slant',.03)-y1)*(1-i/n); G.append(np.c_[c.on('x',z,y,c.lower,d=.010),grad(c.lower,c.on('x',z,y,c.lower))])
        G=np.array(G); c.add('kitkas_paint',face(np.concatenate([np.stack([G[:-1,:-1],G[1:,:-1],G[1:,1:]],2).reshape(-1,3,6),np.stack([G[:-1,:-1],G[1:,1:],G[:-1,1:]],2).reshape(-1,3,6)]))); E=G[0]; J=E.copy(); J[:,0]-=.018; E=E.copy(); E[:,3:]=J[:,3:]=[0,-1,0]; c.add('kitkas_paint',face(np.concatenate([np.stack([E[:-1],E[1:],J[1:]],1),np.stack([E[:-1],J[1:],J[:-1]],1)])))

def sahin():
    af,ar=1.245,-1.245
    o=dict(af=af,ar=ar,yw=.30,arch=.335,y0=.19,x0=-2.3,x1=2.1,top=1.42,belt=.925,tr=.29,tw=.175,track=(.70,.69),rs=.03,rc=.055,rt=.026,crown=.032,ridge=.009,rz=lambda x:.55-.10*(x-.9),lip=.013,
        plan=C((-2.25,.755),(-1.8,.79),(-1.2,.81),(-.4,.818),(.6,.818),(1.3,.806),(1.8,.782),(2.1,.755)),
        sect=C((.15,-.075),(.24,-.045),(.34,-.018),(.50,-.004),(.62,.0),(.735,.0),(.752,-.004),(.80,-.012),(.86,-.026),(.95,-.05)),
        deck=C((-2.25,.925),(-1.9,.94),(-1.42,.952),(-1.2,.95),(-.6,.945),(.3,.94),(.86,.936),(1.2,.915),(1.6,.88),(1.95,.838),(2.05,.825)),
        front=C((.2,1.90),(.32,1.945),(.55,1.965),(.72,1.962),(.80,1.952),(.9,1.93)),rear=C((.2,-2.10),(.35,-2.16),(.55,-2.185),(.75,-2.185),(.95,-2.165)),
        gside=C((.80,.765),(.93,.748),(1.1,.695),(1.30,.622),(1.42,.572)),gx=-.2,wind=L((.80,1.12),(.93,.925),(1.36,.33),(1.45,.20)),back=L((.80,-1.60),(.93,-1.44),(1.34,-1.02),(1.45,-.91)),roof=C((-1.2,1.338),(-.7,1.378),(-.1,1.395),(.25,1.382),(.6,1.34)),wn=.59,bn=.70,ra=.055)
    r12,r9=(2,.012,.35),(1,.012,.3)
    d=dict(wf=[(0,.975),(.60,.975),(.655,.99),(.545,1.328),(.50,1.338),(0,1.345)],wr=[(0,.985),(.58,.985),(.625,1.0),(.525,1.303),(.48,1.313),(0,1.32)],
        fd=[(-.115,.262),(.845,.262),(.868,.55),(.868,.80),(.845,.925),(.79,.962),(.335,1.318),(.30,1.334),(-.115,1.345)],fw=[[(-.06,.972),(.70,.972),(.655,1.012),(.298,1.292),(-.06,1.306)]],
        rd=[(-.121,.262),(-.121,1.345),(-.80,1.332),(-.86,1.312),(-1.115,.965),(-1.12,.84),(-.965,.64),(-.90,.48),(-.885,.262)],rw=[[(-.172,.972),(-.172,1.306),(-.785,1.293),(-.80,1.285),(-.80,.972)],[(-.838,.975),(-.838,1.262),(-1.045,.975)]],
        hood=(.905,.655,.80),trunk=(-1.475,.64,.822,.310,.60),nose=(.747,.757,.585,.782),grille=.425,chrome=(.732,.773),lamp=(.440,.594,.652,.774),flap=True,stripchrome=0,tilt=.16,hip=.385,slots=((.33,.36,.012),(.305,.37,.012),(.28,.38,.012)),tail=(.318,.622,.757,.798),
        lens=[('trim2|orange',(.659,.594,.744,.774),'x',r9,None),('trim2|smoke',(.655,.630,.749,.790),'-x',r9,None),('brake_trim2|red',(.503,.630,.651,.790),'-x',r9,None),('reverse_trim2|smoke',(.326,.630,.499,.706),'-x',r9,None),('trim2|red',(.326,.710,.499,.790),'-x',r9,None)],
        side=.35,altb=.315,bf=(.205,.562,.070,1.60,None),br=(.290,.592,.070,-1.60,None),strip=.535,stripw=.05,strips=((-.10,.855,'doorr'),(-.93,-.135,'rearr')),hx=(-.005,-.86),hy=.838,drip=(.24,-.90,1.352),
        mirror=(.665,1.045,.845),wiper=.90,cap=[(-1.60,.70),(-1.47,.70),(-1.47,.83),(-1.60,.83)],kit=dict(side=.45,lip=.090,out=.070,y1=.562,wf=1.60,wr=-1.60,r1=.592,rout=.070,wing=(-2.02,1.13,.70),leg=.52,fz=.44,fy=.300,cam=((-1.44,.985),(-1.03,1.325),.60,.50),hood=(1.42,o['deck']),brow=(.432,.752,.735,.790)))
    return klasik(o,d)

def serce():
    af,ar=1.21,-1.21
    o=dict(af=af,ar=ar,yw=.295,arch=.325,y0=.20,x0=-2.17,x1=2.0,top=1.44,belt=.905,tr=.285,tw=.160,track=(.665,.65),rs=.03,rc=.060,rt=.034,crown=.045,ridge=0,lip=.014,fcurve=.045,rcurve=.05,
        plan=C((-2.15,.735),(-1.7,.775),(-1.1,.80),(-.3,.808),(.6,.806),(1.2,.795),(1.7,.772),(2.0,.750)),
        sect=C((.15,-.09),(.24,-.055),(.34,-.024),(.50,-.004),(.64,.0),(.74,-.003),(.795,-.006),(.806,-.016),(.86,-.030),(.95,-.06)),
        deck=C((-2.15,.895),(-1.8,.92),(-1.35,.935),(-1.1,.935),(-.5,.93),(.3,.925),(.8,.930),(1.2,.918),(1.6,.890),(1.88,.852),(2.0,.835)),
        front=C((.2,1.80),(.32,1.842),(.55,1.865),(.75,1.868),(.85,1.855),(.95,1.82)),rear=C((.2,-2.02),(.35,-2.07),(.55,-2.10),(.75,-2.10),(.95,-2.075)),
        gside=C((.78,.752),(.91,.738),(1.1,.690),(1.32,.622),(1.44,.578)),gx=-.2,gtaper=.028,wind=L((.78,.975),(.91,.815),(1.38,.32),(1.46,.235)),back=L((.78,-1.47),(.91,-1.355),(1.36,-1.03),(1.46,-.95)),roof=C((-1.2,1.362),(-.7,1.405),(-.15,1.422),(.25,1.405),(.6,1.36)),wn=.69,bn=.81,ra=.062,wcurve=.12,bcurve=.08)
    r12,r9=(2,.012,.35),(1,.012,.3)
    d=dict(wf=[(0,.962),(.585,.962),(.640,.978),(.548,1.342),(.50,1.355),(0,1.365)],wr=[(0,.972),(.565,.972),(.615,.988),(.535,1.318),(.49,1.332),(0,1.342)],
        fd=[(-.125,.262),(.80,.262),(.828,.55),(.828,.79),(.80,.895),(.735,.945),(.322,1.338),(.29,1.358),(-.125,1.372)],fw=[[(-.075,.952),(.655,.952),(.612,.992),(.285,1.312),(-.075,1.330)]],
        rd=[(-.131,.262),(-.131,1.372),(-.83,1.360),(-.885,1.335),(-1.085,.945),(-1.09,.83),(-.945,.63),(-.88,.48),(-.865,.262)],rw=[[(-.182,.952),(-.182,1.330),(-.80,1.320),(-.80,.952)],[(-.838,.955),(-.838,1.300),(-.862,1.29),(-1.022,.955)]],
        hood=(.875,.645,.80),trunk=(-1.385,.63,.80,.40,.56),nose=(.715,.722,.612,.800),grille=.500,slat=.0205,bar=.25,chrome=(),lamp=(.512,.622,.700,.790),bind=(.44,.418,.60,.468),tail=(.500,.525,.668,.765),
        lens=[('trim2|orange',(.508,.652,.661,.757),'-x',r9,None),('brake_trim2|red',(.508,.533,.661,.646),'-x',r9,None)],
        bf=(.372,.505,.090,1.525,None),br=(.372,.505,.085,-1.525,None),strip=.40,strips=(),hx=(-.01,-.83),hy=.775,drip=(.24,-.92,1.380),
        mirror=(.60,1.025,.835),wiper=.80,cap=[(-1.60,.66),(-1.47,.66),(-1.47,.79),(-1.60,.79)],kit=dict(lip=.075,out=.090,y1=.530,wf=1.53,wr=-1.53,r1=.515,rout=.085,wing=(-1.92,1.11,.68),leg=.50,fz=.40,fy=.300,cam=((-1.355,.970),(-1.04,1.350),.585,.50),cb=.08,hood=(1.32,o['deck']),brow=(.506,.716,.752,.806)))
    return klasik(o,d)

def yirtici():
    """Geniş çamurluklu, yüksek arazi kamyoneti."""
    af,ar,yw,R=1.62,-1.62,.42,.485
    W=C((-2.85,.905),(-2.2,.925),(-1.2,.935),(0,.935),(1.0,.935),(1.8,.920),(2.3,.880),(2.6,.835)); sect=C((.36,-.09),(.46,-.045),(.60,-.018),(.78,.0),(.90,-.012),(1.02,.0),(1.08,-.002),(1.14,-.016),(1.24,-.045))
    deck=C((-2.85,1.235),(-2.0,1.225),(-1.0,1.215),(.0,1.20),(.9,1.195),(1.3,1.205),(1.8,1.190),(2.25,1.160),(2.5,1.120)); FR=C((.4,2.34),(.55,2.42),(.75,2.46),(.98,2.468),(1.10,2.45),(1.22,2.39)); RR=C((.4,-2.74),(.6,-2.79),(1.0,-2.80),(1.2,-2.785))
    Gz=C((1.0,.875),(1.18,.855),(1.4,.800),(1.7,.715),(1.88,.655)); Xf=L((1.0,1.36),(1.18,1.115),(1.72,.40),(1.9,.16)); Xr=L((1.0,-1.02),(1.18,-1.00),(1.76,-.86),(1.9,-.82)); Rf=C((-1.1,1.795),(-.5,1.842),(0,1.855),(.3,1.845),(.7,1.80))
    def lower(x,y,z):
        a=np.abs(z); rho=np.minimum(np.hypot(x-af,y-yw),np.hypot(x-ar,y-yw)); lip=.030*np.exp(-(np.maximum(rho-R-.02,0)/.10)**2)*step(y,.4,.55)
        side=(a-(W(x)+sect(y)+lip))*.95; bul=.032*step(.44-a,-.045,.03)*step(x,.95,1.3); top=(y-(deck(x)-.04*(z/.9)**2+bul))*.96
        fr=x-(FR(y)-.10*(z/.9)**2-.9*np.maximum(a/.9-.62,0)**2); rr=RR(y)-x+.02*(z/.9)**2; q=rmax(.03,rmax(.07,side,fr,rr),top,.40-y)
        bed=np.maximum(np.maximum(np.abs(x+1.905)-.815,a-.755),.70-y); return np.maximum(q,-bed)
    def green(x,y,z):
        a=np.abs(z); side=(a-(Gz(y)-.03*((x+.1)/.95)**2))*.95; w=(x-(Xf(y)-.13*(z/.8)**2))*.60; b=((Xr(y)+.03*(z/.8)**2)-x)*.97; r=y-(Rf(x)-.035*(z/.7)**2); return np.maximum(rmax(.06,rmax(.06,side,w,b),r),1.03-y)
    f=lambda x,y,z:rmin(.012,lower(x,y,z),green(x,y,z)); c=Car(f); c.lower=lower; c.green=green
    o=dict(af=af,ar=ar,yw=yw,arch=R,y0=.41,plan=W,front=FR,rear=RR,fcurve=.10,rcurve=.02,tr=.42,tw=.285,track=(.865,.865),x0=-2.85)
    M=mesh(f,(-2.92,.36,-.0004),(2.56,1.92,1.05),.0155); _,M=split(M,lambda v:v[:,2]); v,t=M; M=clean(v,t[~(abs(v[t][:,:,2]).max(1)<1e-4)])
    # Kasa içi siyah kaplama
    B,M=split(M,lambda v:np.maximum(np.maximum(np.abs(v[:,0]+1.905)-.812,abs(v[:,2])-.752) if 0 else np.maximum(np.abs(v[:,0]+1.905)-.818,abs(v[:,2])-.758),np.maximum(v[:,1]-1.205,.69-v[:,1]))); vv,tt=thin(B); T=vv[tt]; n=unit(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0])); c.add('trim|liner',np.concatenate([T,np.repeat(n[:,None],3,1)],2))
    for k in range(10): c.add('trim|liner',rbox([-1.905,.706,-.68+k*.151],[1.60,.014,.05],.005,1),False)
    M=arches(c,M,o)
    for ax in(af,ar): # geniş siyah çamurluk
        th=np.linspace(.03,np.pi-.03,34); P=c.on('z',ax+(R+.062)*np.cos(th),yw+(R+.062)*np.sin(th),lower); P[:,2]=P[:,2]*.35+P[:,2].mean()*.65; T=c.sweep(P,.150,.050,False,n=[0,0,1.],sec=[(-1,-1.2),(-1,.55),(-.94,.85),(-.78,1.0),(-.45,.92),(0,.72),(.5,.42),(.9,.12),(1,-.5)],sink=.008); c.add('trim|black',T)
    for sx,ax,p,mn in((1,'x',sym([(0,1.255),(.68,1.255),(.745,1.275),(.635,1.735),(.58,1.752),(0,1.765)]),.2),(-1,'-x',sym([(0,1.30),(.62,1.30),(.665,1.32),(.60,1.70),(.55,1.72),(0,1.728)]),.55)):
        F0=end_poly(p,.05,sx,mn); F=(lambda v,F0=F0:np.maximum(F0(v),-1.3-v[:,0])) ; F.q=F0.q; a,M=split(M,F); c.add('glass',c.skin(thin(a),-.008)); q=F.q.path(.035); q=q[q[:,0]>=-1e-6]; k=np.argmax(np.linalg.norm(q-np.roll(q,1,0),axis=1)); q=np.roll(q,-k,0); P=c.on(ax,q[:,0],q[:,1],green); c.add('trim|rubber',c.sweep(P,.034,.006,False,f=green))
        n=grad(green,P); A,B=np.c_[P,n],np.c_[P-n*.03,n]; A[:,3:]=B[:,3:]=unit(P.mean(0)*[1,1,0]-P); c.add('trim|black',face(np.concatenate([np.stack([A[:-1],A[1:],B[1:]],1),np.stack([A[:-1],B[1:],B[:-1]],1)])))
    fd=[(.00,.50),(1.075,.50),(1.10,.75),(1.10,1.05),(1.06,1.18),(.96,1.245),(.40,1.690),(.34,1.735),(.00,1.755)]; fw=[[(.055,1.235),(.855,1.235),(.80,1.285),(.355,1.655),(.30,1.690),(.055,1.705)]]
    rd=[(-.007,.50),(-.007,1.755),(-.62,1.745),(-.70,1.71),(-.915,1.25),(-.93,1.16),(-1.00,.98),(-1.055,.80),(-1.055,.70),(-.98,.50)]; rw=[[(-.062,1.235),(-.062,1.705),(-.585,1.695),(-.645,1.665),(-.84,1.235)]]
    rd=[(-.007,.50),(-.007,1.755),(-.62,1.745),(-.70,1.71),(-.905,1.25),(-.925,1.10),(-.925,.80),(-.90,.50)]
    for q_,g in(([(.006,1.215),(.052,1.215),(.052,1.712),(.006,1.722)],'doorr'),([(-.060,1.215),(-.013,1.215),(-.013,1.722),(-.060,1.712)],'rearr')): a,_=split(M,side_poly(q_,.004)); c.add(g+'_trim|black',c.skin(thin(a),.0016),True,g.replace('rr','rl')+'_trim|black')
    a,_=split(M,side_poly([(1.16,1.035),(1.33,1.035),(1.40,1.105),(1.23,1.105)],.008)); c.add('trim|black',c.skin(thin(a),.006)); c.add('trim|black',c.skirt(thin(a),.008,d=.006))
    for k in range(3): c.add('trim|dark',c.sweep(c.on('z',np.linspace(1.195+.022*k,1.325+.022*k,5),np.full(5,1.052+.018*k),lower,d=.006),.007,.0012,False,f=lower))
    M=panel(c,M,'doorr_paint',side_poly(fd,.02),0,'doorl_paint',fw,lin='doorr_trim|cloth'); M=panel(c,M,'rearr_paint',side_poly(rd,.02),0,'rearl_paint',rw,lin='rearr_trim|cloth')
    q=Poly([(1.20,-.76),(2.9,-.76),(2.9,.76),(1.20,.76)],.04); M=panel(c,M,'hood_paint',lambda v:np.maximum(np.maximum(q(v[:,0],v[:,2]),1.090-v[:,1]),v[:,1]-1.27),lin='hood_trim|dark')
    M=panel(c,M,'body_paint',lambda v:np.maximum(np.maximum(abs(v[:,2])-.735,v[:,0]+2.71),.655-v[:,1]))
    # Kaput hava girişleri
    for z in(.24,): 
        a_=c.on('y',np.linspace(1.62,1.98,8),np.full(8,z),lower); c.add('hood_trim|black',c.sweep(a_,.11,.008,False,f=lower)); 
        for k in range(5): P=c.on('y',np.full(3,1.66+k*.065),np.linspace(z-.04,z+.04,3),lower,d=.006); c.add('hood_trim|dark',c.sweep(P,.022,.004,False,f=lower))
    # Ön yüz: büyük siyah ızgara, köşeli farlar
    F=end_poly(sym([(0,.735),(.50,.735),(.575,.80),(.585,1.070),(0,1.078)]),.018,1,1.9); a,M=split(M,F); a=thin(a); c.add('trim|black',c.skirt(a,.06)); c.add('trim|dark',c.skin(a,-.06))
    qv=F.q.path(.03); P=c.on('x',qv[:,0],qv[:,1],lower); c.add('trim|black',c.sweep(P,.030,.014,f=lower),False)
    SL=[(-1,-.8),(-.95,.7),(-.8,1),(.8,1),(.95,.7),(1,-.8)]
    for y,h,dd in((.985,.022,-.010),(.862,.022,-.010),(.790,.014,-.02),(1.045,.014,-.02),(.924,.090,-.030)): P=c.on('x',np.linspace(0,.565,12),np.full(12,y),lower,d=dd); c.add('trim|black',c.sweep(P,h,.022,False,f=lower,sec=SL))
    for z in np.arange(.0,.56,.110): p=c.on('x',np.array([z]),np.array([.924]),lower,d=-.004)[0]; c.add('trim|black',rbox(p,[.03,.098,.030],.006,2),z>0)
    for z in np.arange(.03,.56,.05):
        for y,h in((1.015,.052),(.826,.056),(.763,.04)): p=c.on('x',np.array([z]),np.array([y]),lower,d=-.034)[0]; c.add('trim|black',rbox(p,[.02,h,.008],.003,1))
    for z in(.0,.19,.38): p=c.on('x',np.array([z]),np.array([1.046]),lower,d=.004)[0]; c.add('trim2|orange',rbox(p,[.012,.012,.055],.004,1),z>0)
    # Far: dışta C biçimli gündüz ışığı, içeride üç mercek, önünde saydam cam
    F=end_poly([(.606,.800),(.800,.815),(.868,.850),(.872,1.020),(.840,1.050),(.606,1.066)],.014,1,1.6); a,M=split(M,F); a=thin(a); c.add('trim|black',c.skirt(a,.05)); c.add('trim|dark',c.skin(a,-.05)); c.add('lampr_lens',c.skin(a,-.002),True,'lampl_lens')
    for z,y,q in((.655,.985,.034),(.730,.985,.034),(.690,.895,.034),(.770,.905,.028)):
        p=c.on('x',np.array([z]),np.array([y]),lower,d=-.044)[0]; c.add('lampr_trim|chrome',lathe([(q+.006,.0),(q+.006,.020),(q,.022),(q-.004,.010)],p,[1,0,0],20),True,'lampl_trim|chrome'); c.add('lampr_lamp',lathe([(q-.002,.010),(q*.7,.020),(q*.35,.027),(0,.029)],p,[1,0,0],18),True,'lampl_lamp')
    t=np.r_[np.stack([np.linspace(.625,.825,9),np.linspace(1.044,1.032,9)],1),np.stack([np.full(7,.852),np.linspace(1.012,.868,7)],1),np.stack([np.linspace(.828,.625,9),np.linspace(.838,.822,9)],1)]; P=c.on('x',t[:,0],t[:,1],lower,d=-.018); c.add('lampr_lamp',c.sweep(P,.019,.012,False,f=lower),True,'lampl_lamp')
    # Arka lambalar
    F=end_poly([(.765,.76),(.930,.76),(.930,1.15),(.765,1.15)],.012,-1,2.73); a,M=split(M,F); a=thin(a); c.add('trim|black',c.skirt(a,.03)); c.add('trim|black',c.skin(a,-.03)); r9=ribs(1,.014,.20)
    lens(c,'trim2|smoke',(.770,.766,.870,1.144),'-x',-.006,None,nx=10,ny=20)
    for n_,b_ in(('brake_trim2|red',(.772,1.105,.868,1.142)),('brake_trim2|red',(.836,.96,.868,1.105)),('brake_trim2|red',(.772,.925,.868,.958)),('trim2|red',(.836,.81,.868,.925)),('trim2|red',(.772,.770,.868,.806)),('reverse_trim2|white',(.778,1.005,.828,1.092)),('trim2|orange',(.778,.830,.828,.905))): lens(c,n_,b_,'-x',.004,r9,nx=8,ny=10,r=.005)
    c.add('trim|black',rbox([RR(1.05)-.006,1.120,0],[.03,.125,.44],.014,2),False); c.add('trim|dark',rbox([RR(1.05)-.020,1.112,0],[.012,.050,.20],.005,1),False); c.add('trim2|red',rbox([RR(1.05)-.021,1.166,0],[.012,.014,.20],.004,1),False)
    # Tamponlar: çelik görünümlü, altında gümüş koruma
    def fb(x,y,z): a=np.abs(z); e=x-(FR(.62)+.085-.10*(z/.9)**2-1.1*np.maximum(a/.9-.55,0)**2-.35*np.maximum(.60-y,0)); q=rmax(.05,a-(W(x)+.012),e); return np.maximum(rmax(.022,q,np.abs(y-.605)-.110),np.maximum(-(q+.14),2.13-x))
    M2=mesh(fb,(2.0,.46,-.0004),(2.62,.75,1.0),.0105); _,M2=split(M2,lambda v:v[:,2]); v,t=M2; M2=thin(clean(v,t[~(abs(v[t][:,:,2]).max(1)<1e-4)]),1.5,fb); c.add('bumperf_trim|black',c.skin(M2,f=fb))
    P=c.on('x',np.linspace(0,.40,8),np.full(8,.60),fb); c.add('bumperf_trim|dark',c.sweep(P,.085,.003,False,f=fb))
    for k in(-1,0,1): P=c.on('x',np.linspace(0,.40,8),np.full(8,.60+k*.024),fb); c.add('bumperf_trim|black',c.sweep(P,.008,.010,False,f=fb))
    sk=lambda x,y,z:rmax(.010,fb(x,y,z)-.016,np.abs(y-(.512+.03*step(np.abs(z),.40,.50)))-.030,np.abs(z)-.60,2.2-x); shape(c,'bumperf_trim|silver',sk,(2.15,.46,-.0004),(2.64,.60,.64),.009)
    for z in(.50,): c.add('bumperf_trim|redp',tube([[2.40,.555,z-.035],[2.53,.555,z-.035],[2.555,.555,z],[2.53,.555,z+.035],[2.40,.555,z+.035]],.012,8))
    for z in(.655,): p=c.on('x',np.array([z]),np.array([.61]),fb)[0]; c.add('bumperf_trim|dark',lathe([(.048,.004),(.0,.004)],p,[1,0,-.25],16)); c.add('lampr_lamp',lathe([(.036,.006),(.02,.012),(0,.014)],p,[1,0,-.25],16),True,'lampl_lamp')
    def rb(x,y,z): a=np.abs(z); return rmax(.02,rmax(.05,a-(W(x)+.010),(RR(.6)-.115+.02*(z/.9)**2)-x),np.abs(y-.565)-.075,x+2.66)
    shape(c,'bumperr_trim|black',rb,(-3.0,.46,-.0004),(-2.6,.67,1.0),.0105)
    c.add('bumperr_trim|dark',rbox([-2.80,.645,0],[.17,.006,.70],.002,1),False); c.add('trim|steel',tube([[-2.0,.42,.50],[-2.70,.42,.55],[-2.86,.42,.58]],.036,12),False); c.add('trim|dark',tube([[-2.8,.42,.57],[-2.861,.42,.5805]],.030,10),False)
    a,M=split(M,lambda v:v[:,1]-.482); c.add('trim|black',c.skin(thin(a)))
    # Basamak, kasa kenarı, spor bar, tavan rayı
    c.add('trim|black',rbox([.03,.455,.935],[2.05,.05,.17],.02,2)); c.add('trim|dark',rbox([.03,.482,.945],[1.85,.006,.10],.002,1))
    c.add('trim|black',rbox([-1.90,1.228,.835],[1.76,.028,.125],.012,2)); c.add('trim|black',rbox([-2.755,1.232,0],[.06,.024,1.40],.010,1),False)
    c.add('trim|black',tube([[-1.17,1.225,.80],[-1.19,1.62,.70],[-1.24,1.72,.55],[-1.24,1.73,0.]],.034,12)); c.add('trim|black',tube([[-1.24,1.70,.60],[-1.65,1.40,.74],[-1.95,1.235,.81]],.030,10))
    c.add('trim|black',tube([[.22,1.835,.615],[.10,1.885,.605],[-.60,1.882,.605],[-.78,1.815,.61]],.014,8))
    # Yan kulplar, ayna, silecek
    handle(c,.10,1.075,'doorr','doorl','black',.17); handle(c,-.80,1.075,'rearr','rearl','black',.17)
    mirror_(c,(.80,1.345,1.045),'doorr','doorl',(.11,.165,.20)); wiper(c,1.13,-.55,.06,.55); wiper(c,1.13,.08,.06,.50)
    x=np.linspace(.03,1.07,8); 
    c.add('trim|dark',rbox([-.10,.44,0],[4.6,.05,1.3],.01,1),False); c.add('trim|dark',rbox([1.75,.62,0],[1.1,.03,1.3],.01,1),False); c.add('trim|dark',rbox([1.18,.85,0],[.03,.50,1.5],.01,1),False); c.add('trim|dark',rbox([1.75,.85,.73],[1.1,.42,.02],.008,1))
    # Modifiye takımı: tavan ışığı, ön koruma, şnorkel, çamurluk paçası
    def bar(x,y,z): return rmax(.012,np.abs(y-1.905)-.034,np.abs(x-(.33-.05*(z/.6)**2))-.036,np.abs(z)-.62)
    shape(c,'kitisik_trim|black',bar,(.2,1.85,-.0004),(.42,1.96,.66),.008)
    for k in range(9): z=.066+k*.063-.033; c.add('kitisik_lamp',rbox([.366-.05*(z/.6)**2+.001,1.905,z],[.008,.050,.054],.003,1)); 
    c.add('kitisik_trim|black',rbox([.30,1.862,.52],[.05,.07,.03],.008,1))
    c.add('kitkoruma_trim|black',tube([[2.45,.52,.36],[2.64,.62,.36],[2.66,.98,.355],[2.60,1.10,.33],[2.60,1.10,0]],.030,12)); c.add('kitkoruma_trim|black',tube([[2.64,.80,0],[2.64,.80,.36],[2.58,.80,.62],[2.40,.76,.86]],.026,10))
    for z in(.20,): c.add('kitkoruma_trim|black',lathe([(0,-.06),(.07,-.05),(.092,-.01),(.094,.012),(.085,.014)],[2.66,.955,z],[1,0,0],22)); c.add('kitkoruma_lamp',lathe([(.086,.010),(.06,.018),(0,.022)],[2.66,.955,z],[1,0,0],22))
    c.add('kitsnorkel_trim|black',tube([[1.45,1.10,.935],[1.15,1.17,.930],[1.02,1.26,.905],[.52,1.67,.790],[.44,1.84,.760],[.44,1.92,.760]],.034,12),False); c.add('kitsnorkel_trim|black',rbox([.455,1.955,.760],[.13,.10,.085],.02,2),False)
    for ax in(af,ar): c.add('kitpaca_trim|redp',rbox([ax-R-.045,.40,.865],[.010,.28,.27],.004,1))
    # Kasa kapağı: üç katlı branda
    for x in(-1.36,-1.90,-2.44): c.add('kitkapak_trim|black',rbox([x,1.262,0],[.532,.022,1.60],.010,2),False)
    c.add('kitkapak_trim|dark',rbox([-1.90,1.248,0],[1.62,.012,1.56],.004,1),False)
    a=thin(M); c.add('body_paint',c.skin(a)); liner(c,'trim|cloth',split(M,lambda v:np.maximum(1.16-v[:,1],-1.05-v[:,0]))[0]); wheels(c,o)
    return c

def toros():
    import carlib
    src=carlib.Src(f'{sys.argv[1]}/r12.glb'); K=1.51; c=Car(None); H=[]; X=[]
    for i,x in enumerate(src.items):
        if 'Tires' in x['mat']['name'] or i in(1,10,12,13,37,46,47): continue
        im=np.asarray(src.img(x['mat']['pbrMetallicRoughness']['baseColorTexture'])); t=x['i'].reshape(-1,3).astype(int)
        if i==21: # sağ arka çamurlukta delik var: kenarından ortasına yelpaze gibi kapatılır
            u_,wd=np.unique(x['v'].round(4),axis=0,return_inverse=True); wt=wd.ravel()[t]; e=np.concatenate([wt[:,[0,1]],wt[:,[1,2]],wt[:,[2,0]]]); src_=np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]); _,ii,ct=np.unique(np.sort(e,1),axis=0,return_inverse=True,return_counts=True)
            op=ct[ii.ravel()]==1; pv=x['v'][src_].mean(1)*K; near=op&(pv[:,0]>-1.70)&(pv[:,0]<-1.42)&(pv[:,1]>.40)&(pv[:,1]<.62)&(pv[:,2]>.62); sg=src_[near]; print('delik',near.sum(),pv[near].min(0).round(3) if near.any() else 0,pv[near].max(0).round(3) if near.any() else 0)
            if near.any(): h_=len(x['v']); a_=np.unique(sg); x=dict(x,v=np.r_[x['v'],x['v'][a_].mean(0)[None]],n=np.r_[x['n'],unit(x['n'][a_].mean(0))[None]],uv=np.r_[x['uv'],x['uv'][a_[:1]]]); t=np.r_[t,np.c_[sg[:,1],sg[:,0],np.full(len(sg),h_)]]
        uv=x['uv'][t].mean(1)%1; q=im[(uv[:,1]*(im.shape[0]-1)).astype(int),(uv[:,0]*(im.shape[1]-1)).astype(int)].astype(float)
        cl=dict(black=(36,36,36),chrome=(215,217,217),paint=(175,179,127),glass=(32,38,64),orange=(250,190,20),red=(225,0,0)); k=list(cl); w=np.argmin(np.linalg.norm(q[:,None]-np.array([cl[z] for z in k]),axis=2),1); v=x['v']*K-[0,0,-.012*K]
        if i in(21,45): w[(w!=k.index('paint'))&(w!=k.index('black'))]=k.index('paint')
        if i in(28,37): w[:]=9 if i==28 else k.index('chrome')
        if i in(27,40): w[:]=k.index('glass')
        if i in(34,36): w[w==k.index('paint')]=k.index('black')
        m_=v[t].mean(1); az=abs(m_[:,2])
        if i==21: # dokudaki toz lekeleri küçük parçalar bırakır; onlar boyadır. Izgaranın içi siyahtır.
            from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
            _,wd=np.unique(v.round(4),axis=0,return_inverse=True); wt=wd.ravel()[t]; b=np.where(w==k.index('black'))[0]; e=wt[b]; N=wt.max()+1; _,lb=connected_components(coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,2]])),shape=(N,N)),False); ar=np.linalg.norm(np.cross(v[t[b][:,1]]-v[t[b][:,0]],v[t[b][:,2]]-v[t[b][:,0]]),axis=1)/2; A=np.bincount(lb[e[:,0]],ar); w[b[A[lb[e[:,0]]]<.006]]=k.index('paint')
            w[(az>.62)&(m_[:,1]>.33)&(m_[:,0]<-1.3)]=k.index('paint'); w[(az<.60)&(m_[:,1]>.70)&(m_[:,0]>1.7)&(x['n'][t].mean(1)[:,1]>.3)]=k.index('paint')
        w[(az<.372)&(m_[:,0]>1.90)&(m_[:,1]>.575)&(m_[:,1]<.745)&(w==k.index('paint'))]=k.index('black')
        if i==21: w[(m_[:,0]>1.85)&(az>.385)&(m_[:,1]>.52)]=k.index('paint'); w[(np.minimum(np.hypot(m_[:,0]-1.21,m_[:,1]-.30),np.hypot(m_[:,0]+1.17,m_[:,1]-.30)+.03)<.375)&(az<.69)]=k.index('black')
        if i==26: print('plaka',m_[m_[:,0]>0].min(0) if (m_[:,0]>0).any() else None,m_.max(0),m_.min(0))
        for z in np.unique(w): X.append((i,'lamp' if z==9 else k[z],v,x['n'],t[w==z]))
    # Kapı çizgileri modelin kendi oluklarından okundu.
    fd=Poly([(-.158,.312),(.788,.318),(.790,.72),(.778,.79),(.715,.882),(.62,1.00),(.40,1.225),(.29,1.292),(.15,1.318),(-.187,1.334),(-.187,.905),(-.166,.872),(-.158,.65)]); rd=Poly([(-.162,.312),(-.162,.65),(-.170,.872),(-.215,.912),(-.236,1.336),(-.785,1.340),(-1.02,.965),(-1.052,.905),(-1.060,.80),(-1.035,.662),(-.975,.58),(-.84,.43),(-.80,.375),(-.772,.312)])
    F={'doorr':lambda v:np.maximum(fd(v[:,0],v[:,1]),.40-v[:,2]),'doorl':lambda v:np.maximum(fd(v[:,0],v[:,1]),.40+v[:,2]),'rearr':lambda v:np.maximum(rd(v[:,0],v[:,1]),.40-v[:,2]),'rearl':lambda v:np.maximum(rd(v[:,0],v[:,1]),.40+v[:,2]),
       'hood':lambda v:np.maximum.reduce([1.122-.030*(v[:,2]/.6)**2-v[:,0],abs(v[:,2])-.612,.772-v[:,1]]),'trunk':lambda v:np.maximum.reduce([v[:,0]+1.545,abs(v[:,2])-.612,.752-v[:,1]])}
    tri=lambda M:M[0][M[1]]
    for i,m,v,n,t in X:
        n=unit(n); small=i not in(21,45,27); v_,t_=(lambda A:(A[0],A[1]))(thin2(v,n,t,.0006 if i==21 else .0016 if i!=45 else .003,.010 if i==21 else .004 if small else .006))
        M=(v_,t_); g=None
        if i in(21,27,42,3,4,5,6,48,49,15,16,44):
            for name,f in F.items():
                if name in('hood','trunk') and i!=21: continue
                a,M=split(M,lambda v:f(v[:,:3]))
                if len(a[1]):
                    c.add(name+('_glass' if m=='glass' else '_paint' if m=='paint' else '_trim|'+m),tri(a),False)
                    if m=='paint' or name in('hood','trunk'): b=tri(a)[:,::-1].copy(); b[:,:,:3]-=b[:,:,3:]*.022; b[:,:,3:]*=-1; b=b if name!='hood' else b[b[:,0,4]<-.75]; c.add(name+('_trim|dark' if name in('hood','trunk') else '_trim|cloth'),b,False)
            if i==21 and m=='paint':
                b,_=split(M,lambda v:.93-v[:,1]); b=tri(b)[:,::-1].copy(); b[:,:,:3]-=b[:,:,3:]*.022; b[:,:,3:]*=-1; c.add('trim|cloth',b,False); H=M
        if not len(M[1]): continue
        T=tri(M); x0=T[:,:,0].mean()
        if m=='lamp': # farın içi: çanak, ampul, yivli cam
            q=T[T[:,:,2].mean(1)>0][:,:,:3].reshape(-1,3); q=q[q[:,0]>1.8]; k_=np.linalg.lstsq(np.c_[np.ones(len(q)),q[:,1],q[:,2],q[:,2]**2],q[:,0],rcond=None)[0]; lo,hi=q.min(0),q.max(0); f_=lambda x,y,z:x-(k_[0]+k_[1]*y+k_[2]*z+k_[3]*z*z)
            headlamp(c,(lo[2]+.008,lo[1]+.006,hi[2]-.008,hi[1]-.006),f_,.040); print('far',lo.round(3),hi.round(3))
        elif 0: c.add('lampr_lamp',T[T[:,:,2].mean(1)>0],False); c.add('lampl_lamp',T[T[:,:,2].mean(1)<=0],False)
        elif m=='red': c.add('brake_trim2|red',T,False)
        else: c.add('body_paint' if m=='paint' else 'glass' if m=='glass' else ('bumperf_' if x0>0 else 'bumperr_')+('trim2|orange' if m=='orange' else 'trim|'+m) if i in(22,23,24,25,26) or m=='orange' and x0>1.5 or m!='paint' and T[:,:,0].mean()>1.80 and T[:,:,1].mean()<.47 else 'trim|'+m,T,False)
    # Alt taban, motor bölmesi ve modifiye takımı
    v=np.concatenate([x[2] for x in X if x[0]==21]); 
    def ext(sel,k,sg): return float((v[sel][:,k]*sg).max()*sg)
    xs=np.arange(-2.1,2.05,.15); W=C(*[(x,ext((abs(v[:,0]-x)<.09)&(v[:,1]<.45),2,1)-.004) for x in xs if ((abs(v[:,0]-x)<.09)&(v[:,1]<.45)).any()]); ys=np.arange(.27,.75,.08); fr=C(*[(y,ext(abs(v[:,1]-y)<.05,0,1)) for y in ys]); rr=C(*[(y,ext(abs(v[:,1]-y)<.05,0,-1)) for y in ys])
    w0=float(np.median([W(x) for x in np.linspace(-.6,.6,9)])); W=C(*[(x,float(W(x)) if abs(x)>1.55 else w0) for x in xs])
    print('burun',[round(float(fr(y)),2) for y in ys],'kuyruk',[round(float(rr(y)),2) for y in ys],'en',[round(float(W(x)),2) for x in xs])
    o=dict(af=1.21,ar=-1.17,yw=.30,arch=.375,y0=.245,plan=W,front=fr,rear=rr,fcurve=.10,rcurve=.05,tr=.30,tw=.165,track=(.665,.655),x0=float(rr(.35))-.03)
    dk=v[(abs(v[:,0]+1.98)<.06)&(v[:,1]>.6)][:,1].max(); c.lower=lambda x,y,z:y-dk; c.green=c.lower; c.f=c.lower
    c.add('trim|dark',rbox([-.15,.225,0],[3.4,.03,1.2],.01,1),False); c.add('trim|dark',rbox([1.45,.42,0],[.75,.03,1.2],.01,1),False); c.add('trim|dark',rbox([1.06,.60,0],[.03,.42,1.25],.01,1),False); c.add('trim|dark',rbox([1.45,.60,.62],[.78,.30,.02],.008,1)); c.add('trim|dark',rbox([-1.75,.45,0],[.6,.03,1.1],.01,1),False)
    hd=v[(abs(v[:,2])<.12)&(v[:,1]>.7)]; hq=C(*[(x,float(hd[abs(hd[:,0]-x)<.12][:,1].max())) for x in(1.15,1.3,1.45,1.6,1.75)])
    kit(c,o,dict(kit=dict(lip=.075,out=.075,y1=.530,wf=1.60,wr=-1.56,r1=.515,rout=.075,wing=(-1.96,float(dk)+.20,.68),leg=.50,fz=.42,fy=.300,fx=.045,cam=((-1.52,.965),(-1.10,1.335),.58,.50),hood=(1.42,hq)))); wheels(c,o); return c

if __name__=='__main__':
    for n in sys.argv[2:]: globals()[n]().save(f'{sys.argv[1]}/{n}.npz')
