"""Sketchfab GLB'lerini oyunun ortak araba biçimine çevirir.
Kullanım: python3 -I convert_cars.py KAYNAK_KLASÖRÜ ../models
Ön +x, yer y=0. Marka rozetleri ve plakalar atılır, dokular küçültülür ve paylaşılır.
Parça adları: paint, hood, glass, lamp, trim, interior, wheel."""
import json,struct,sys,os,io,hashlib
import numpy as np
from PIL import Image
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import carlib
from carlib import smooth,pieces,pick,refit,norm
SRC,OUT=sys.argv[1:3]; os.makedirs(OUT,exist_ok=True); META={}
Src=lambda f:carlib.Src(f'{SRC}/{f}.glb')

def save(im,size,kind):
    im=im.resize((min(size,im.width),min(size,im.height)),Image.LANCZOS); h=hashlib.md5(im.tobytes()).hexdigest()[:8]; f=f'{kind}_{h}.jpg'
    if not os.path.exists(f'{OUT}/{f}'): im.save(f'{OUT}/{f}',quality=90,subsampling=0 if kind=='body' else 2)
    return f

def write(name,parts,colors=False):
    """parts: ad -> (öğeler, doku, malzeme)"""
    g=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[])],nodes=[],meshes=[],materials=[],accessors=[],bufferViews=[],textures=[],images=[]); B=b''
    def add(a,t,ty,mm=False):
        nonlocal B
        B+=b'\0'*(-len(B)%4); g['bufferViews'].append(dict(buffer=0,byteOffset=len(B),byteLength=a.nbytes)); B+=a.tobytes()
        d=dict(bufferView=len(g['bufferViews'])-1,componentType=t,count=len(a) if ty!='SCALAR' else a.size,type=ty)
        if mm: d['min']=a.min(0).tolist(); d['max']=a.max(0).tolist()
        g['accessors'].append(d); return len(g['accessors'])-1
    for pn,(it,tex,mat,*org) in parts.items():
        if not it: continue
        off=0; I=[]
        for x in it: I.append(x['i']+off); off+=len(x['v'])
        c=(np.min([x['v'].min(0) for x in it],0)+np.max([x['v'].max(0) for x in it],0))/2 if org else np.zeros(3)
        V=lambda k:(np.concatenate([x[k] for x in it])-(c if k=='v' else 0)).astype(np.float32)
        m=dict(name=pn,doubleSided=False,**mat); 
        if tex:
            if tex not in [i['uri'] for i in g['images']]: g['images'].append(dict(uri=tex)); g['textures'].append(dict(source=len(g['images'])-1))
            m['pbrMetallicRoughness']['baseColorTexture']=dict(index=[i['uri'] for i in g['images']].index(tex))
        mr=m.pop('mr',None)
        if mr:
            if mr not in [i['uri'] for i in g['images']]: g['images'].append(dict(uri=mr)); g['textures'].append(dict(source=len(g['images'])-1))
            m['pbrMetallicRoughness']['metallicRoughnessTexture']=dict(index=[i['uri'] for i in g['images']].index(mr))
        g['materials'].append(m); k=len(g['meshes'])
        g['meshes'].append(dict(name=pn,primitives=[dict(material=k,indices=add(np.concatenate(I).astype(np.uint32),5125,'SCALAR'),attributes=dict(POSITION=add(V('v'),5126,'VEC3',True),NORMAL=add(V('n'),5126,'VEC3'),TEXCOORD_0=add(V('uv'),5126,'VEC2'),**(dict(COLOR_0=add(np.concatenate([x['c'] for x in it]).astype(np.float32),5126,'VEC4')) if colors else {})))]))
        g['nodes'].append(dict(name=pn,mesh=k,translation=c.tolist())); g['scenes'][0]['nodes'].append(k)
    B+=b'\0'*(-len(B)%4); g['buffers']=[dict(byteLength=len(B))]
    for k in('textures','images'):
        if not g[k]: del g[k]
    j=json.dumps(g).encode(); j+=b' '*(-len(j)%4)
    open(f'{OUT}/{name}.glb','wb').write(b'glTF'+struct.pack('<II',2,28+len(j)+len(B))+struct.pack('<I',len(j))+b'JSON'+j+struct.pack('<I',len(B))+b'BIN\0'+B)

def pbr(r,m=0,c=(1,1,1,1)): return dict(pbrMetallicRoughness=dict(baseColorFactor=list(c),roughnessFactor=r,metallicFactor=m))
def glassy(a): return dict(alphaMode='BLEND',**pbr(.06,.2,(1,1,1,a)))
box=lambda it:(np.min([x['v'].min(0) for x in it],0),np.max([x['v'].max(0) for x in it],0))
# Her arabanın kendi jantı
RIM=dict(yaban='klasik',kartalkaya='elmas',zirve='yirtici',cekirge='celik',fistik='kapak',poyraz='beskol',yoruk='klasik',ruzgar='cift',yayla='beskol',karayel='cift',bozkir='is',firtina='altin',atmaca='yildiz',lodos='turbin',kafile='kapak',kervan='is',kasirga='pist',simsek='kanat',doruk='cift',keci='is',makam='klasik',minibus='celik',akbaba='pist',sahin='sahan',toros='kapak',serce='celik',yirtici='yirtici')
def both(name,parts):
    """Yakın model (oynayan parçalar ayrı) ve trafik için birleşik sade model."""
    write(name,{k:v for k,v in parts.items() if k!='wheel'}); L={}
    for k,v in parts.items():
        q=k.split('_')
        if k=='wheel': continue
        L.setdefault(k if q[0] in('brake','reverse') else q[-1],[[],*v[1:]])[0].extend(v[0])
    write(name+'_s',{k:tuple(v) for k,v in L.items()})

def meta(name,parts):
    allv=[x for p in parts.values() for x in p[0]]; lo,hi=box(allv); wh=parts['wheel'][0]; w=np.concatenate([x['v'] for x in wh])
    fr=w[w[:,0]>w[:,0].mean()]; rr=w[w[:,0]<=w[:,0].mean()]; r=lambda x:round(float(x),3)
    d=dict(front=r(hi[0]),back=r(lo[0]),top=r(hi[1]),side=r(w[:,2].max()),axle_f=r((fr[:,0].min()+fr[:,0].max())/2),axle_r=r((rr[:,0].min()+rr[:,0].max())/2),wheel=r(fr[:,1].max()/2))
    d['wheels']=[[r(q) for q in (sum(box([x]))/2)] for x in wh]; a,b=box([max(wh,key=lambda x:box([x])[1][1]-box([x])[0][1])]); d['tyre']=[r((b[1]-a[1])/2),r(b[2]-a[2])]; d['rim']=RIM[name]
    gl=box(parts['glass'][0]); d['cabin_f']=r(gl[1][0]); d['cabin_r']=r(gl[0][0])
    if parts['hood'][0]: a,b=box(parts['hood'][0]); d['hood']=[r(a[0]),r(b[1])]
    META[name]=d; return d

# Kapı çizgisi (x,y), saat yönünün tersine dışbükey çokgen. Modelde kapı ayrı parça olmadığı için buradan kesilir.
DOORS=dict(cekirge=[(-.15,.27),(.79,.27),(.79,.74),(.47,1.22),(-.13,1.22)],
    poyraz=[(-.55,.27),(.72,.27),(.72,.82),(.45,1.06),(.1,1.26),(-.25,1.33),(-.52,1.33)],
    yoruk=[(-.17,.25),(.86,.25),(.87,.65),(.76,.9),(.28,1.29),(-.26,1.29)],
    sahin=[(-.115,.262),(.86,.262),(.86,.87),(.79,.962),(.33,1.33),(-.115,1.345)],serce=[(-.125,.262),(.82,.262),(.82,.86),(.735,.945),(.31,1.35),(-.125,1.372)],
    toros=[(-.17,.31),(.79,.31),(.79,.80),(.40,1.22),(.10,1.32),(-.17,1.335)],yirtici=[(0,.50),(1.09,.50),(1.09,1.12),(.96,1.245),(.36,1.73),(0,1.755)],
    lodos=[(-.17,.28),(.97,.28),(1.09,.93),(.72,1.19),(.36,1.36),(-.25,1.42)],
    kervan=[(1.36,1.0),(2.55,1.0),(2.66,1.3),(2.46,2.12),(1.36,2.12)])

def cut(x,nrm,d):
    """Öğeyi nrm.v>=d düzlemiyle ikiye böler: (içeride, dışarıda)."""
    A=np.c_[x['v'],x['n'],x['uv']][x['i'].reshape(-1,3)]; h=A[:,:,:3]@nrm-d; I=[A[(h>=0).all(1)]]; O=[A[(h<0).all(1)]]
    for t,k in zip(A,h):
        if (k>=0).all() or (k<0).all(): continue
        for keep,out in((k>=0,I),(k<0,O)):
            p=[]
            for a in range(3):
                b=(a+1)%3
                if keep[a]: p.append(t[a])
                if keep[a]!=keep[b]: p.append(t[a]+(t[b]-t[a])*(k[a]/(k[a]-k[b])))
            out.append(np.array([[p[0],p[j],p[j+1]] for j in range(1,len(p)-1)]))
    def mk(l):
        q=np.concatenate([z.reshape(-1,3,8) for z in l]).reshape(-1,8)
        if not len(q): return None
        u,inv=np.unique(q.round(6),axis=0,return_inverse=True); return dict(x,v=u[:,:3],n=u[:,3:6],uv=u[:,6:],i=inv.ravel().astype(np.uint32))
    return mk(I),mk(O)

def door(items,poly,sd,z):
    """Çokgenin içinde ve |z|>z kalan kısmı kapıya ayırır."""
    inn,rest=[],[]
    P=[(np.array([0,0,sd],float),z)]
    for (ax,ay),(bx,by) in zip(poly,poly[1:]+poly[:1]):
        n=np.array([ay-by,bx-ax,0],float); P.append((n,n[0]*ax+n[1]*ay))
    for x in items:
        for n,d in P:
            if x is None: break
            x,o=cut(x,n,d)
            if o: rest.append(o)
        if x: inn.append(x)
    return inn,rest

def groups(parts,name):
    """paint/glass/trim... kovalarını oynayan parçalara böler: grup_malzeme."""
    side=max(np.abs(x['v'][:,2]).max() for x in parts['paint'][0]); out={}; hinge={}
    if name=='kervan': side=1.0
    for k,(it,tx,m) in parts.items():
        if k in('wheel',): out[k]=(it,tx,m); continue
        G={}
        for x in it:
            n=x['name'].split('|')[0].lower(); g=''
            if '_hood_' in n: g='hood'
            elif 'reardoor' in n: g='rear'+('l' if (x['v'][:,2].min()+x['v'][:,2].max())<0 else 'r')
            elif 'trunk' in n: g='trunk'
            elif 'bumper' in n: g='bumperf' if x['v'][:,0].mean()>0 else 'bumperr'
            elif 'steering' in n or 'steernig' in n: g='steer'
            elif 'brakelights' in n or 'backlights' in n: g='brake'
            elif 'reverse' in n: g='reverse'
            elif k=='lamp':
                for q,sd in zip(cut(x,np.array([0,0,1.]),0),'rl'):
                    if q: G.setdefault('lamp'+sd,[]).append(q)
                continue
            G.setdefault(g,[]).append(x)
        if k in('paint','glass','trim','interior'):
            for g,sd in(('doorr',1),('doorl',-1)):
                a,b=door(G.get('',[]),DOORS[name],sd,side-dict(paint=.36,glass=.36,trim=.3,interior=.2)[k]); G['']=b
                if a: G[g]=a
        for g,l in G.items():
            if l: out[(g+'_' if g else '')+('paint' if k=='hood' else k)]=(l,tx,m)
    return out

def zhabotinsky(src,name):
    s=Src(src); P={k:[] for k in('paint','hood','glass','lamp','trim','interior','wheel')}; T={}; R={}; plates=[]
    for x in s.items:
        m=x['mat']['name']; n=x['name'].split('|')[0]; pb=x['mat'].get('pbrMetallicRoughness',{})
        if 'Numberplate' in m: plates.append(x); continue
        if 'badge' in m.lower() or 'Rollcage' in n or 'Badge' in n: continue
        k='hood' if 'Bodymat' in m or 'bodymat' in m else None
        if k: k='hood' if '_Hood_' in n else 'paint'; T['paint']=('ao',x['mat']['occlusionTexture'])
        elif 'Transperent' in m: k='lamp' if 'eadlight' in n else 'glass'
        elif 'Lights_and_Glass' in m: k='lamp' if 'eadlight' in n else 'trim2'
        elif 'BOTTOM' in m: k='trim'
        elif 'Interior' in m: k='interior'
        elif 'Tire' in m: k='wheel'
        else: raise SystemExit('bilinmeyen '+m)
        P.setdefault(k,[]).append(x)
        if k not in('paint','hood') and 'baseColorTexture' in pb: T[k]=('c',pb['baseColorTexture']); R[k]=pb.get('metallicRoughnessTexture')
    ao=np.asarray(s.img(T['paint'][1]).resize((1024,1024)))[:,:,0]; one=np.full_like(ao,255)
    body=save(Image.fromarray(np.dstack([ao,one,0*ao])),1024,'body')
    for k in P:
        if k!='wheel': P[k]=[smooth(x,2 if k in('paint','hood') else 1,feat=k in('paint','hood','glass','interior')) for x in P[k]]
    sz=dict(lamp=1024,trim2=1024,trim=2048,interior=1024); tx={k:save(s.img(v[1]),sz[k],'tex') for k,v in T.items() if k in sz}
    mr=lambda k,z=512: dict(mr=save(s.img(R[k]),z,'mr')) if R.get(k) else {}
    parts=dict(paint=(P['paint'],body,pbr(.3)),hood=(P['hood'],body,pbr(.3)),glass=(P['glass'],None,glassy(.4)),lamp=(P['lamp'],tx.get('lamp'),pbr(.1)),
        trim2=(P.get('trim2',[]),tx.get('trim2'),pbr(.2)),trim=(P['trim'],tx.get('trim'),dict(pbr(1,1),**mr('trim',1024))),interior=(P['interior'],tx.get('interior'),dict(pbr(1,1),**mr('interior'))),wheel=(P['wheel'],None,pbr(.6,.1)))
    d=meta(name,parts); st=[x for x in P['interior'] if 'Steer' in x['name'].split('|')[0]][0]['v']; c=(st.min(0)+st.max(0))/2; ax=np.linalg.svd(st-st.mean(0),full_matrices=False)[2][2]; ax=ax*np.sign(ax[0])
    d['steer']=[round(float(q),3) for q in (*c,*ax)]; G=groups(parts,name); both(name,G); print(sorted(G)); pl=[]
    for x in plates:
        a,b=box([x]); c=(a+b)/2; f=c[0]>0; pl.append([round(float(b[0]+.012 if f else a[0]-.012),3),round(float(c[1]),3),1 if f else -1])
    d['plates']=pl; print(name,d)

def slab(lo,hi):
    lo,hi=np.array(lo,float),np.array(hi,float); V=[];N=[]
    for ax in range(3):
        for sg in(1,-1):
            n=np.zeros(3); n[ax]=sg; u=np.roll(n,1)*sg; w=np.cross(n,u); c=(lo+hi)/2; e=(hi-lo)/2
            for a,b in((-1,-1),(1,-1),(1,1),(-1,1)): V.append(c+(n+u*a+w*b)*e); N.append(n)
    return dict(name='ek',v=np.array(V),n=np.array(N),uv=np.zeros((24,2)),i=np.array([[k,k+1,k+2,k,k+2,k+3] for k in range(0,24,4)],np.uint32).ravel())

def longer(x0,x1,add):
    """x0 ile x1 arasını uzatır; tekerlekler ve burun biçimini korur."""
    f=lambda x:x+np.clip((x-x0)/(x1-x0),0,1)*add-add/2
    return lambda v:np.c_[f(v[:,0]),v[:,1],v[:,2]]
def taller(y0,k):
    return lambda v:np.c_[v[:,0],np.where(v[:,1]>y0,y0+(v[:,1]-y0)*k,v[:,1]),v[:,2]]
def fender(d,wide,drop):
    """Çamurlukları şişirir, gövdeyi yere yaklaştırır."""
    def g(v):
        b=sum(np.exp(-((v[:,0]-a)/.42)**2) for a in(d['axle_f'],d['axle_r']))*np.clip((1.0-v[:,1])/.4,0,1)*np.clip((np.abs(v[:,2])-.45)/.2,0,1)
        return np.c_[v[:,0],v[:,1]-drop,v[:,2]+np.sign(v[:,2])*wide*b]
    return g

def pack(key,name,morphs=(),extra=None):
    s=PACK; b=next(x for x in s.items if x['name'].lower().startswith((key+' body_body').lower())); c0=(b['v'].min(0)+b['v'].max(0))/2
    near=lambda x:np.linalg.norm(((x['v'].min(0)+x['v'].max(0))/2-c0)[[0,2]])
    it=[x for x in s.items if 'Cylinder' not in x['name'].split('|')[0] and 'Cylinder' not in x['mat']['name'] and not (x['name'].startswith('Wheel') and '_Body_' in x['name'].split('|')[0])]
    bodies=[x for x in it if '_Body_' in x['name'].split('|')[0]]
    def own(x):
        c=(x['v'].min(0)+x['v'].max(0))/2; return min(bodies,key=lambda q:np.linalg.norm(((q['v'].min(0)+q['v'].max(0))/2-c)[[0,2]])) is b
    mine=[x for x in it if own(x)]; wh=[x for x in mine if x['name'].startswith('Wheel')]; assert len(wh)==4,(name,len(wh))
    c=np.array([(x['v'].min(0)+x['v'].max(0))/2 for x in wh]); mid=c.mean(0); q=c-mid
    ax=max((q[i]-q[j] for i in range(4) for j in range(4) if i!=j),key=lambda d:-abs(abs(d@(-mid*[1,0,1]/np.linalg.norm(mid[[0,2]])))-np.linalg.norm(d))-(0 if np.linalg.norm(d)>2 else 9))
    ax=ax*[1,0,1]; ax/=np.linalg.norm(ax); 
    if ax@(-mid)<0: ax=-ax
    side=np.cross(ax,[0,1,0]); R=np.array([ax,[0,1,0],side]); lo=min(x['v'][:,1].min() for x in wh); org=np.array([mid[0],lo,mid[2]])
    for x in mine: x['v']=(x['v']-org)@R.T; x['n']=x['n']@R.T
    bx=[(b['v'].min(0)[0]+b['v'].max(0)[0])/2,0,0]
    for x in mine: x['v']=x['v']-bx
    im=s.img(b['mat']['pbrMetallicRoughness']['baseColorTexture']).resize((1024,1024)); a=np.asarray(im).astype(float)
    # Boya rengi: UV alanında en sık görülen canlı renk.
    uv=(b['uv']%1*1023).astype(int); smp=a[uv[:,1],uv[:,0]]; key_=(smp//12).astype(int); u,ct=np.unique(key_,axis=0,return_counts=True)
    if name=='doruk':
        # Bu gövde siyah boyalı gelir, renkten ayrılmaz: boyanan yerler dokudaki bölgelerinden bulunur (768'lik ızgara, dolu rengi).
        v=a.mean(2); mask=np.zeros((1024,1024)); sh=np.ones((1024,1024));
        for x0,y0,x1,y1,ref in((570,160,768,585,30),(300,290,572,518,30),(66,158,570,290,9),(0,515,768,768,12),(80,345,215,600,14)):
            q=np.s_[int(y0*4/3):int(y1*4/3),int(x0*4/3):int(x1*4/3)]; mask[q]=np.clip((60-v[q])/20,0,1)*np.clip((v[q]-1)/3,0,1); sh[q]=np.clip(v[q]/ref,.3,1)
        for x0,y0,x1,y1 in((212,656,390,748),(400,660,535,748),(562,664,702,742),(0,660,130,768),(130,690,285,768),(436,25,690,60)): mask[int(y0*4/3):int(y1*4/3),int(x0*4/3):int(x1*4/3)]=0
        dom=np.array([30,30,30.]); im=save(Image.fromarray(np.dstack([sh*255,mask*255,v]).astype(np.uint8)),1024,'body')
    else:
        sat=np.ptp(u*12.+6,axis=1)/(u.max(1)*12+6); ok=(u.max(1)*12>(30 if name!='keci' else 20))&(sat>.45); dom=np.median(smp[(key_==u[ok][ct[ok].argmax()]).all(1)],0); ld=np.linalg.norm(dom)
        prj=a@dom/ld; off=np.linalg.norm(a-prj[...,None]*dom/ld,axis=2); mask=np.clip(1-(off/np.maximum(prj,20)-.18)/.15,0,1)*np.clip((prj/ld-.3)/.15,0,1)
        im=save(Image.fromarray(np.dstack([np.clip(prj/ld,0,1.0)*255,mask*255,a.mean(2)]).astype(np.uint8)),1024,'body')
    tex=lambda k,z:save(s.img(k[0]['mat']['pbrMetallicRoughness']['baseColorTexture']),z,'tex')
    gl=[x for x in mine if 'Glass' in x['mat']['name']]; op=[x for x in mine if 'Optics' in x['mat']['name']]
    b2,seat=cabin(name,b,gl); b2=smooth(b2,2); gl=[smooth(x,1) for x in gl]; op=[smooth(x,1) for x in op]
    parts=dict(paint=([b2],im,pbr(.3)),hood=([],None,{}),glass=(gl,None,glassy(.4)),lamp=(op,tex(op,512),pbr(.1)),wheel=(wh,None,pbr(.5,.1)),**seat[0])
    for f in morphs:
        if isinstance(f,tuple): f=f[0](meta(name,parts),*f[1:]); lowered=True
        for kk,p_ in parts.items():
            for x in p_[0]:
                if kk=='wheel': c=(x['v'].min(0)+x['v'].max(0))/2; q=f(c[None])[0]; q[1]=c[1]; x['v']=x['v']-c+q
                elif not x.get('ok_')==id(f): x['v']=f(x['v']); x['ok_']=id(f)
        z=np.array([seat[1][:3]]); seat[1][:3]=[round(float(q),3) for q in f(z)[0]]
    if extra: parts['e_trim']=([slab(*q) for q in extra(meta(name,parts))],None,pbr(.45,0,(.012,.012,.014,1)))
    d=meta(name,parts); d['steer']=seat[1]; both(name,parts); d['plates']=[[d['front']+.005,.42,1],[d['back']-.005,.6,-1]]; print(name,'boya',dom.astype(int),'maske %.2f'%mask[uv[:,1],uv[:,0]].mean(),d)

def see(E,C,tri):
    """E noktasından C noktalarına giden ışın engelsiz mi."""
    ok=np.ones(len(C),bool); a=tri[:,0]; e1=tri[:,1]-a; e2=tri[:,2]-a; tv=E-a; q=np.cross(tv,e1); tt=(e2*q).sum(1)
    for k,c in enumerate(C):
        d=c-E; h=np.cross(d,e2); det=(e1*h).sum(1); det=np.where(abs(det)<1e-12,1e-12,det); u=(tv*h).sum(1)/det; v=(q@d)/det; w=tt/det
        ok[k]=not ((u>-1e-4)&(v>-1e-4)&(u+v<1.0001)&(w>1e-3)&(w<.985)).any()
    return ok

DONOR=None
def donor():
    """Poyraz'ın iç mekânı: kendi içi modellenmemiş arabalara ölçüsüne göre oturtulur."""
    global DONOR
    if DONOR: return DONOR
    s=Src('milano'); it=[x for x in s.items if 'Interior' in x['mat']['name'] and 'Rollcage' not in x['name']]; pb=it[0]['mat']['pbrMetallicRoughness']
    body=next(x for x in it if 'nterior_UCB' in x['name'].split('|')[0]); st=next(x for x in it if 'Steer' in x['name'].split('|')[0]); p=pieces(body); I=body['i'].reshape(-1,3).astype(int); P=[]
    for k in range(p.max()+1):
        v=body['v'][I[p==k].ravel()]; lo,hi=v.min(0),v.max(0); kind='shell' if (p==k).sum()>1000 else('drop' if lo[1]>1.2 or hi[0]<-1.17 else('rear' if hi[0]<-.45 else 'front')); P.append((kind,pick(body,p==k)))
    DONOR=(P,st,save(s.img(pb['baseColorTexture']),1024,'tex'),save(s.img(pb['metallicRoughnessTexture']),512,'mr')); return DONOR

def fit(st,front,rear,roof,wide,base,floor=.24):
    """st: direksiyon merkezi, front: ön koltuk sırtının (arka x, üst y), rear: arka koltuk ya da arka duvar x, base: ön cam dibi x."""
    P,sw,tx,mr=donor(); two=rear is None; xs=([-1.15,-.41,.247,.91],[rear if not two else front[0]-.55,front[0],st[0],base-.02])
    ys=([.25,.832,1.05,1.39],[floor,st[1],max(front[1],st[1]+.1),roof-.03]); zs=([-.73,-.325,0,.325,.73],[-wide,st[2],0,-st[2],wide]); out=[]
    for kind,x in P:
        if kind=='drop' or two and kind=='rear': continue
        if kind=='shell':
            x=cut(x,np.array([0,-1.,0]),-.875)[0]
            if two:
                x=cut(x,np.array([1.,0,0]),-.62)[0]
        out.append(x)
    if two: # tek sıra koltuk: arkasına düz duvar
        a,b_=.25,.9; z=.7; out.append(dict(out[0],v=np.array([[-.6,a,-z],[-.6,a,z],[-.6,b_,z],[-.6,b_,-z]]),n=np.array([[1.,0,0]]*4),uv=np.array([[.06,.9]]*4),i=np.array([0,1,2,0,2,3],np.uint32)))
    seat=refit(out,xs,ys,zs); r=[x for x in seat]; w=refit([sw],xs,ys,zs)
    # Direksiyon yuvarlak kalsın: yerinde eşit ölçekle konur.
    c0=(sw['v'].min(0)+sw['v'].max(0))/2; w=[dict(sw,v=(sw['v']-c0)+st)]; ax=np.linalg.svd(sw['v']-sw['v'].mean(0),full_matrices=False)[2][2]; ax=ax*np.sign(ax[0])
    m=dict(pbr(1,1),mr=mr); return dict(interior=([smooth(x,1) for x in r],tx,m),steer_interior=([smooth(x,1) for x in w],tx,m)),[round(float(q),3) for q in (*st,*ax)]

def cabin(name,b,gl):
    """Gövdeyle bir modellenmiş kaba iç mekânı söker, yerine gerçek iç mekân koyar."""
    I=b['i'].reshape(-1,3).astype(int); p=pieces(b); cnt=np.bincount(p); info=[]
    for k in range(len(cnt)): v=b['v'][I[p==k].ravel()]; info.append((cnt[k],v.min(0),v.max(0)))
    wk=next(k for k,(c,lo,hi) in enumerate(info) if c==60 and hi[2]<0); lo,hi=info[wk][1:]; st=(lo+hi)/2; top=b['v'][:,1].max()
    kill={wk}; seats=[]
    for k,(c,lo,hi) in enumerate(info):
        if c in(18,20,14,16,22,24,30) and lo[0]>-1.7 and hi[0]<st[0]+.4 and lo[1]>st[1]-.3 and hi[1]<top-.04 and np.abs([lo[2],hi[2]]).max()<abs(b['v'][:,2]).max()*.9 and hi[1]-lo[1]>.12:
            kill.add(k)
            if hi[0]<st[0]-.2: seats.append((lo,hi))
    fr=max(seats,key=lambda q:q[0][0]); rr=min(seats,key=lambda q:q[0][0]); rear=rr[0][0] if fr[0][0]-rr[0][0]>.4 else None
    GT=np.concatenate([x['v'][x['i'].reshape(-1,3).astype(int)] for x in gl]); f=GT.reshape(-1,3); gp=[(lambda q:[z['v'][z['i'].reshape(-1,3).astype(int)[q==k].ravel()] for k in range(q.max()+1)])(pieces(z)) for z in gl]; f=np.concatenate([v for l in gp for v in l if v[:,1].max()>top-.3]); front=f[(np.abs(f[:,2])<.45)&(f[:,0]>st[0]-.2)]; base=front[front[:,1].argmin()][0]
    T=b['v'][I]; C=T.mean(1); N=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); body=~np.isin(p,list(kill)); occ=np.concatenate([T[body],GT]); vis=np.zeros(len(I),bool)
    side=np.abs(b['v'][:,2]).max()
    for E in([st[0]-.45,st[1]+.24,st[2]],[st[0]-.45,st[1]+.24,-st[2]],[fr[0][0]+.05,top-.1,0],[(rr[0][0]+fr[0][0])/2,top-.12,0],[st[0]+.05,st[1]+.2,0]):
        E=np.array(E,float); c=np.flatnonzero(body&~vis&(C[:,1]<st[1]+.13)&((E-C)*N).sum(1).__gt__(0)&(C[:,0]<base+.05)&(np.abs(C[:,2])<side*.93)); vis[c[see(E,C[c],occ)]]=True
    V=np.concatenate([T[body&~vis].reshape(-1,3),C[body&~vis]]); wide=9
    for a in np.arange(rr[0][0],base-.1,.15):
        for y in np.arange(.4,st[1],.12):
            q=V[(abs(V[:,0]-a)<.3)&(abs(V[:,1]-y)<.12)]
            if len(q)>3: wide=min(wide,np.abs(q[:,2]).max())
    wide-=.055
    x=pick(b,body&~vis); print('en',wide.round(2),side.round(2)); deck=C[vis&(norm(N)[:,1]>.7)][:,1]; print(name,'söküldü',vis.sum(),'direksiyon',st.round(2),'ön koltuk',fr[0][0].round(2),'arka',rear,'cam dibi',base.round(2),'tabla',np.median(deck).round(2) if len(deck) else None)
    return x,fit(st,(fr[0][0],fr[1][1]),rear,top,wide,base,.24 if name!='bozkir' else .42)

def firtina():
    """130: parça adları farklı. Tekerlekler modele gömülü, onların yerine kendi jantımız gelir."""
    s=Src('130'); R=np.array([[0,0,1.],[0,1,0],[-1,0,0]]); K={}
    for x in s.items:
        n=x['name'].split('|')[0]
        if not n.startswith('body_'): continue
        x['v']=x['v']@R.T; x['n']=norm(x['n']@R.T); K[x['mat']['name']]=x
    a=np.concatenate([x['v'] for x in K.values()]); k=1.48; 
    if np.ptp(a[:,0])>50: k=1.48/100
    for x in K.values(): x['v']=x['v']*k+[0,.387,0]
    wh=[]; q=K['tire']; I=q['i'].reshape(-1,3).astype(int); c=q['v'][I].mean(1)
    for sx in(1,-1):
        for sz in(1,-1): wh.append(pick(q,(np.sign(c[:,0])==sx)&(np.sign(c[:,2])==sz)))
    for w in wh: i=w['i'].astype(int); w['v'],w['n'],w['uv'],w['i']=w['v'][i],w['n'][i],w['uv'][i],np.arange(len(i),dtype=np.uint32)
    print('firtina',{n:(len(x['i'])//3,x['v'].min(0).round(2).tolist(),x['v'].max(0).round(2).tolist()) for n,x in K.items()})
    def t(n,z,m,**kw): im=s.img(K[n]['mat']['pbrMetallicRoughness']['baseColorTexture']); return ([smooth(K[n],1)],save(im,z,'tex'),pbr(*m))
    f=lambda n,m,c: ([smooth(K[n],1)],None,pbr(m[0],m[1] if len(m)>1 else 0,(*c,1)))
    white=save(Image.fromarray(np.dstack([np.full((8,8),255,np.uint8)]*2+[np.zeros((8,8),np.uint8)])),8,'body')
    K['glass']['v']=K['glass']['v']+K['glass']['n']*.002
    st=np.array([.40,.83,-.35]); seat=fit(st,(-.38,1.02),None,1.30,.72,.68,.22)
    # Göğsün önü: motor bölmesi içeriden görünmesin.
    q=np.array([[.70,.2,-.74],[.70,.2,.74],[.70,.93,.74],[.70,.93,-.74]]); K['material_4']=dict(K['material_4']); m4=K['material_4']; o=len(m4['v'])
    m4['v']=np.r_[m4['v'],q]; m4['n']=np.r_[m4['n'],np.array([[-1.,0,0]]*4)]; m4['uv']=np.r_[m4['uv'],np.zeros((4,2))]; m4['i']=np.r_[m4['i'],np.array([0,1,2,0,2,3],np.uint32)+o].astype(np.uint32)
    P=dict(paint=([smooth(K['body'],2)],white,pbr(.3)),hood=([smooth(K['body2'],2)],white,pbr(.3)),glass=([smooth(K['window'],1)],None,glassy(.4)),lamp=t('lens',512,(.1,)),
        a_trim=f('material',(.5,),(.02,.02,.022)),b_trim=f('material_4',(.9,),(.008,.008,.008)),c_trim=f('chrome',(.1,1),(.75,.75,.77)),d_trim=f('line',(.8,),(.01,.01,.01)),e_trim=t('duct',256,(.4,)),f_trim=t('doorknob',256,(.2,.6)),wheel=(wh,None,pbr(.5)),**seat[0])
    d=meta('firtina',P); d['steer']=seat[1]; d['plates']=[[2.235,.46,1],[-2.1,.66,-1]]; print(d); W=P.pop('wheel'); h=P.pop('hood'); P['hood_paint']=h; both('firtina',P)

def concept():
    """Şimşek: tools/car_concept.py çıktısından."""
    Z=np.load(f'{SRC}/simsek.npz'); P={}; wh=[]
    COL={'Paint 2':('trim',.15,(.012,.012,.014)),'Mechanical':('b_trim',.5,(.05,.05,.052)),'Hardware':('c_trim',.3,(.45,.45,.46),1),'Mirror':('d_trim',.05,(.8,.8,.82),1),'Interior 1':('interior',.6,(.012,.012,.013)),
        'Interior 2':('interior',.6,(.012,.012,.013)),'Panel':('interior',.6,(.012,.012,.013)),'Floormat':('interior',.6,(.012,.012,.013)),'Interior 3':('r_interior',.5,(.16,.006,.004)),'Dashboard':('interior',.6,(.012,.012,.013)),
        'Signallight':('trim2',.2,(.55,.16,.01)),'Brakelight':('brake_trim2',.2,(.5,.01,.008)),'Headlight':('lamp',.1,(.7,.7,.72)),'':('e_trim',.6,(.015,.015,.016))}
    for k in Z.files:
        n,m=k.split('|'); q=Z[k]; u,ii=np.unique(q.round(5),axis=0,return_inverse=True); x=dict(name=n,v=u[:,:3],n=norm(u[:,3:]),uv=np.zeros((len(u),2)),i=ii.ravel().astype(np.uint32))
        if 'Tire' in m: wh.append(x); continue
        if n.startswith('Wheel'): continue
        g='doorl_' if 'DoorL' in n else 'doorr_' if 'DoorR' in n else 'hood_' if n.startswith('BodyHood') and 'Under' not in n else 'steer_' if 'SteeringWheel' in n or 'SteeringHandle' in n else ''
        if m.startswith('Paint 1'): kind,mt='paint',pbr(.3)
        elif m=='Glass': kind,mt='glass',glassy(.4)
        else: c=next(v for p,v in COL.items() if p and m.startswith(p)) if any(p and m.startswith(p) for p in COL) else COL['']; kind=c[0]; mt=pbr(c[1],c[3] if len(c)>3 else 0,(*c[2],1))
        if n.startswith('Interior') and kind=='e_trim': kind='e_interior'; mt=pbr(.6,0,(.02,.02,.022,1))
        if kind=='lamp':
            for h,sd in zip(cut(x,np.array([0,0,1.]),0),'rl'): P.setdefault('lamp%s_lamp'%sd,([],None,mt))[0].append(h)
            continue
        if g and '_' in kind and not kind.startswith('brake'): key=g+kind.replace('_','')[:1]+'_'+kind.split('_')[1]
        else: key=g+kind
        P.setdefault(key,([],None,mt))[0].append(x)
    white=save(Image.fromarray(np.dstack([np.full((8,8),255,np.uint8)]*2+[np.zeros((8,8),np.uint8)])),8,'body')
    for k in list(P):
        if k.endswith('paint'): P[k]=(P[k][0],white,P[k][2])
    r=[]
    for sx in(1,-1):
        for sz in(1,-1):
            a=np.concatenate([x['v'] for x in wh if np.sign(x['v'][:,0].mean())==sx and np.sign(x['v'][:,2].mean())==sz]); r.append((sx,sz,(a.min(0)+a.max(0))/2,np.ptp(a[:,1])/2,np.ptp(a[:,2])))
    R_=min(q[3] for q in r); W=min(q[4] for q in r); low=min(q[2][1]-q[3] for q in r); print('şimşek teker',R_,W,low); W=.27
    for v in P.values():
        for x in v[0]: x['v']=x['v']-[0,low,0]
    W4=[]
    for sx in(1,-1):
        c=np.mean([np.abs(q[2]) for q in r if q[0]==sx],0)
        for sz in(1,-1): m=np.array([sx*c[0],R_,sz*c[2]]); W4.append(dict(v=np.array([m-[R_,R_,W/2],m+[R_,R_,W/2]])))
    d=meta('simsek',dict(paint=P['paint'],glass=P['glass'],hood=P['hood_paint'],wheel=(W4,))); st=np.concatenate([x['v'] for x in P['steer_interior'][0]]); ax=np.array([.93,-.36,0]); c=(st.min(0)+st.max(0))/2
    d['steer']=[round(float(q),3) for q in(*c,*ax)]; d['plates']=[[d['front']+.01,.30,1],[d['back']-.01,.62,-1]]; print(d,{k:sum(len(x['i'])//3 for x in v[0]) for k,v in P.items()}); both('simsek',P)

# Kendi çizdiğimiz arabaların malzemeleri: renk, pürüz, metal. Hepsi tek dokuda durur, araba az parçayla çizilir.
PAL=dict(black=((30,30,32),.55,0),rubber=((16,16,16),.75,0),dark=((8,8,8),.95,0),liner=((22,22,23),.9,0),chrome=((214,217,222),.20,.62),steel=((150,150,154),.35,1),silver=((178,180,184),.4,.8),red=((112,4,5),.15,0),orange=((205,84,4),.15,0),white=((222,222,222),.15,0),yellow=((236,178,30),.12,0),smoke=((56,24,22),.10,0),mirror=((225,228,232),.04,1),cloth=((92,86,78),.95,0),redp=((160,14,12),.4,0),piyano=((14,14,16),.10,0))
def drawn(name,seat,door_z=.22):
    """tools/make_yerli.py çıktısı. seat: fit() ölçüleri."""
    Z=np.load(f'{SRC}/{name}.npz'); P={}; wh=[]; ks=list(PAL)
    im=np.repeat(np.repeat(np.array([[PAL[k][0] for k in ks]],np.uint8),16,0),32,1); mr=np.repeat(np.repeat(np.array([[[255,round(PAL[k][1]*255),round(PAL[k][2]*255)] for k in ks]],np.uint8),16,0),32,1)
    tx,mx=save(Image.fromarray(im),1024,'body').replace('body','body'),save(Image.fromarray(mr),1024,'body'); white=save(Image.fromarray(np.dstack([np.full((8,8),255,np.uint8)]*2+[np.zeros((8,8),np.uint8)])),8,'body')
    for k in Z.files:
        n,m=(k.split('|')+[''])[:2]; q=Z[k].reshape(-1,6).astype(float)
        if n=='wheel':
            for sx in(1,-1):
                for sz in(1,-1): v=q[(np.sign(q[:,0])==sx)&(np.sign(q[:,2])==sz)]; wh.append(dict(v=v[:,:3]))
            continue
        u,ii=np.unique(q.round(5),axis=0,return_inverse=True); uv=np.zeros((len(u),2))
        if m: uv[:]=[(ks.index(m)+.5)/len(ks),.5]
        kind=n.split('_')[-1]; n=n.replace('body_paint','paint').replace('trim2','trim'); mt=pbr(.3) if kind=='paint' else glassy(.4) if kind=='glass' else pbr(.08,.55,(.90,.92,.94,1)) if kind=='lamp' else glassy(.15) if kind=='lens' else dict(pbr(1,1),mr=mx)
        P.setdefault(n,([],white if kind=='paint' else tx if m else None,mt))[0].append(dict(name=n,v=u[:,:3],n=norm(u[:,3:]),uv=uv,i=ii.ravel().astype(np.uint32)))
    it,ax=fit(np.array(seat[0]),*seat[1:]); side=max(np.abs(x['v'][:,2]).max() for x in P['doorr_paint'][0]); I,t2,m2=it['interior']
    for g,sd in(('doorr',1),('doorl',-1)):
        a,I=door(I,DOORS[name],sd,side-door_z)
        if a: P[g+'_interior']=(a,t2,m2)
    P['interior']=(I,t2,m2); P['steer_interior']=it['steer_interior']
    M={k:v for k,v in P.items() if not k.startswith('kit')}
    d=meta(name,dict(M,glass=(sum((v[0] for k,v in M.items() if k.endswith('glass')),[]),),hood=P['hood_paint'],wheel=(wh,))); d['steer']=ax
    d['plates']=[[seat_ for seat_ in q] for q in PLATE[name]]
    if name=='toros': d['plate_on']=[2.075,.468] # spor tampon takılınca plaka ağzın üstüne çıkar
    print(name,d); write(name,P); L={}
    for k,v in P.items(): L.setdefault(k if k.startswith('kit') or k.split('_')[0] in('brake','reverse','lampl','lampr') and not k.endswith(('lens','trim')) else k.split('_')[-1],[[],*v[1:]])[0].extend(v[0])
    write(name+'_s',{k:tuple(v) for k,v in L.items()})
PLATE=dict(sahin=[[2.043,.475,1],[-2.205,.71,-1]],serce=[[1.965,.44,1],[-2.12,.645,-1]],toros=[[1.995,.355,1],[-2.13,.60,-1]],yirtici=[[2.565,.655,1],[-2.93,.565,-1]])
def yerli():
    drawn('sahin',([.40,.86,-.35],(-.42,1.10),-1.15,1.38,.70,.80)); drawn('serce',([.36,.86,-.34],(-.45,1.10),-1.10,1.40,.69,.72)); drawn('toros',([.33,.86,-.34],(-.48,1.10),-1.15,1.38,.70,.70)); drawn('yirtici',([.50,1.18,-.40],(-.35,1.45),-.86,1.83,.80,.98,.56))

ARAZI=dict(yaban=(([.40,1.10,-.40],(-.30,1.20),-1.22,1.91,.74,.86,.44),[(0,.505),(.985,.505),(.985,1.135),(.93,1.215),(.70,1.845),(0,1.870)],[[2.195,.475,1],[-2.37,.47,-1]]),
    kartalkaya=(([.38,1.15,-.42],(-.32,1.20),-1.26,1.87,.77,.92,.44),[(0,.475),(.965,.475),(.965,1.175),(.98,1.255),(.505,1.810),(.465,1.832),(0,1.836)],[[2.395,.735,1],[-2.415,.92,-1]]),
    zirve=(([.42,1.31,-.41],(-.30,1.34),-1.26,2.09,.77,.90,.46),[(0,.675),(1.005,.675),(1.005,1.335),(.98,1.415),(.74,2.025),(0,2.051)],[[2.385,.700,1],[-2.56,.775,-1]]))
def arazi():
    """tools/make_arazi.py çıktısı: çok nadir üç arazi arabası."""
    for n,(seat,dr,pl) in ARAZI.items():
        DOORS[n]=dr; PLATE[n]=pl; drawn(n,seat[:6],seat[6])

def rims():
    """Ortak jantlar: r sağ, l sol taraf."""
    carlib.tyre_tex(f'{OUT}/lastik.jpg'); m=dict(pbr(.85,.1))
    S=dict(celik='celik',**{'is':'is'},kapak='kapak',beskol='beskol',cift='cift',turbin='turbin',klasik='klasik',pist='pist',yildiz='beskol',altin='klasik',kanat='turbin',kral='kral',neon='neon',elmas='elmas',sahan='sahan',yirtici='yirtici')
    for n,st in S.items():
        M=carlib.rim(st); q={}
        for sd in'rl':
            x=M.done(sd=='l'); c=x['c']
            if n=='altin': g=(c[:,3]>.7)&(np.hypot(x['v'][:,0],x['v'][:,1])<.56); c[g,:3]*=[.86,.62,.22]
            if n=='yildiz': c[c[:,3]>.6,:3]*=[.32,.33,.35]
            if n=='kanat': c[(c[:,3]>.7),:3]*=[.25,.26,.28]
            q[sd]=([x],'lastik.jpg',m)
        write('jant_'+n,q,True)
    x=carlib.caliper().done(); write('kaliper',dict(k=([x],None,m)),True)

def new_ones():
    global PACK
    def rack(d): # tavan çıtaları ve bagaj sepeti
        t=d['top']; a,b=d['cabin_r']+.5,d['cabin_f']-1.05; w=d['side']-.33
        return [((a,t+.05,s_*w-.02),(b,t+.08,s_*w+.02)) for s_ in(1,-1)]+[((a+(b-a)*i/5-.02,t+.05,-w),(a+(b-a)*i/5+.02,t+.075,w)) for i in range(6)]+[((x,t-.05,s_*w-.015),(x+.04,t+.05,s_*w+.015)) for s_ in(1,-1) for x in(a+.1,b-.15)]
    def wing(d): # kanat, ön dudak, yan etek
        x=d['back']; t=d['top']; s_=d['side']
        return [((x+.02,t-.16,-s_+.12),(x+.34,t-.13,s_-.12))]+[((x+.12,.78,q-.02),(x+.26,t-.14,q+.02)) for q in(-.5,.5)]+[((x+.0,t-.24,q-.012),(x+.38,t-.06,q+.012)) for q in(-s_+.12,s_-.12)]+[((d['front']-.3,.13,-s_+.22),(d['front']-.02,.16,s_-.22))]+[((d['axle_r']+.42,.13,q-.05),(d['axle_f']-.42,.19,q+.05)) for q in(-s_+.04,s_-.04)]
    for k in(('SUV','doruk',(),None),('Offroad','keci',(),rack),('Sedan','makam',(longer(-.55,.35,.62),),None),('minivan','minibus',(longer(-.8,.45,.95),taller(1.0,1.32)),None),('Coupe','akbaba',((fender,.07,.045),),wing)):
        PACK=Src('pack'); pack(*k)

if __name__=='__main__' and len(sys.argv)<4 or 'araba' in sys.argv[3:]:
    for a in(('ukr','cekirge'),('milano','poyraz'),('fair','yoruk'),('kiri','lodos'),('lct','kervan')): zhabotinsky(*a)
    for a in(('Compact','fistik'),('Hatchback','ruzgar'),('Wagon','yayla'),('Sedan','karayel'),('minivan','kafile'),('Coupe','atmaca'),('Pickup','bozkir'),('Sport','kasirga')):
        PACK=Src('pack'); pack(*a)
    new_ones(); firtina(); concept(); yerli(); arazi(); rims()
    open(f'{OUT}/../scripts/car_meta.gd','w').write('class_name CarMeta\n## tools/convert_cars.py üretir, elle değiştirme.\nconst M := '+json.dumps(META,indent=1)+'\n')

def garage(src):
    """EugeneUA garajı: eşyalar 11x11 m odaya dağıtılır, duvara göre adlandırılır (kamera arkada kalan duvarı gizler)."""
    s=Src(src); k=1.2; O={}
    for x in s.items: O.setdefault(x['name'].split('|')[0].replace('Object_',''),[]).append(x)
    def R(*a): return [str(i) for r in a for i in (range(r[0],r[1]+1) if isinstance(r,tuple) else [r])]
    back=lambda v:np.c_[v[:,0]*k,v[:,1]*k,(v[:,2]+4.3)*k-5.45]
    right=lambda v:np.c_[5.45-(3.6-v[:,0])*k,v[:,1]*k,v[:,2]*k+6]
    left=lambda v:np.c_[(v[:,0]+3.98)*k-5.45,v[:,1]*k,v[:,2]*k]
    def at(cx,cz,nx,nz): return lambda v:np.c_[(v[:,0]-cx)*k+nx,v[:,1]*k,(v[:,2]-cz)*k+nz]
    drop=('-1.001','-1.002','material_29','cronka_koleso','koleso','material_21','material_35')
    G=[('back',back,R(14,16,20,26,28,40,42,241,(243,269),271,275,128,130,(311,325))),('right',right,R(4,6,8,10,12,273)),
       ('left',left,R((327,341))),('left',at(-1.5,2.5,-4.95,1.6),R(235)),('left',at(-.8,3.1,-4.4,3.9),R((154,164))),
       ('corner',at(.85,-.5,3.3,-3.2),R(50,52,54,56,58,60,62,64,68,70,72,74,76,78,90,96,110,201,211,213,215,221,227,229,233))]
    P={}; mats={}
    for wall,f,ids in G:
        for i in ids:
            for x in O.get(i,[]):
                m=x['mat']['name']
                if m in drop: continue
                x['v']=f(x['v']); P.setdefault((wall,m),[]).append(x)
    parts={}
    for (w,m),it in P.items():
        t=it[0]['mat'].get('pbrMetallicRoughness',{}).get('baseColorTexture'); mt=pbr(.7,.05); tx=None
        if t and it[0]['mat'].get('alphaMode')=='BLEND':
            x=s.g['images'][s.g['textures'][t['index']]['source']]; v=s.g['bufferViews'][x['bufferView']]; o=v.get('byteOffset',0)
            im=Image.open(io.BytesIO(s.b[o:o+v['byteLength']])).convert('RGBA'); im.thumbnail((256,256)); tx='garaj_zincir.png'; im.save(f'{OUT}/{tx}'); mt=dict(alphaMode='MASK',**mt)
        elif t: tx=save(s.img(t),512,'tex')
        else: mt=pbr(.7,.05,(.12,.12,.12,1))
        parts['%s_%d'%(w,len(parts))]=(it,tx,mt)
    write('garaj',parts)
    print('garaj',sum(len(x['i'])//3 for p in parts.values() for x in p[0]),'üçgen',len(parts),'parça')
if 'yeni' in sys.argv[3:]: new_ones(); json.dump(META,open(f'{OUT}/meta.json','w'))
if 'yerli' in sys.argv[3:]: yerli(); json.dump(META,open(f'{OUT}/yerli.json','w')); rims()
if 'arazi' in sys.argv[3:]: META.clear(); arazi(); json.dump(META,open(f'{OUT}/arazi.json','w'))
if 'jant' in sys.argv[3:]: rims()
if 'garaj' in sys.argv[3:]: garage('garA')
