"""Sketchfab GLB'lerini oyunun ortak araba biçimine çevirir.
Kullanım: python3 -I convert_cars.py KAYNAK_KLASÖRÜ ../models
Ön +x, yer y=0. Marka rozetleri ve plakalar atılır, dokular küçültülür ve paylaşılır.
Parça adları: paint, hood, glass, lamp, trim, interior, wheel."""
import json,struct,sys,os,io,hashlib
import numpy as np
from PIL import Image
SRC,OUT=sys.argv[1:3]; os.makedirs(OUT,exist_ok=True); META={}
CT={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}

class Src:
    def __init__(s,f):
        b=open(f'{SRC}/{f}.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; s.g=json.loads(b[20:20+n]); s.b=b[28+n:]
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

def save(im,size,kind):
    im=im.resize((min(size,im.width),min(size,im.height)),Image.LANCZOS); h=hashlib.md5(im.tobytes()).hexdigest()[:8]; f=f'{kind}_{h}.jpg'
    if not os.path.exists(f'{OUT}/{f}'): im.save(f'{OUT}/{f}',quality=90,subsampling=0 if kind=='body' else 2)
    return f

def write(name,parts):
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
        g['materials'].append(m); k=len(g['meshes'])
        g['meshes'].append(dict(name=pn,primitives=[dict(material=k,indices=add(np.concatenate(I).astype(np.uint32),5125,'SCALAR'),attributes=dict(POSITION=add(V('v'),5126,'VEC3',True),NORMAL=add(V('n'),5126,'VEC3'),TEXCOORD_0=add(V('uv'),5126,'VEC2')))]))
        g['nodes'].append(dict(name=pn,mesh=k,translation=c.tolist())); g['scenes'][0]['nodes'].append(k)
    B+=b'\0'*(-len(B)%4); g['buffers']=[dict(byteLength=len(B))]
    for k in('textures','images'):
        if not g[k]: del g[k]
    j=json.dumps(g).encode(); j+=b' '*(-len(j)%4)
    open(f'{OUT}/{name}.glb','wb').write(b'glTF'+struct.pack('<II',2,28+len(j)+len(B))+struct.pack('<I',len(j))+b'JSON'+j+struct.pack('<I',len(B))+b'BIN\0'+B)

def wheels(parts):
    it,tx,m=parts.pop('wheel')
    for i,x in enumerate(it): parts['wheel%d'%i]=([x],tx,m,1)
    return parts

def pbr(r,m=0,c=(1,1,1,1)): return dict(pbrMetallicRoughness=dict(baseColorFactor=list(c),roughnessFactor=r,metallicFactor=m))
def glassy(a): return dict(alphaMode='BLEND',**pbr(.06,.2,(1,1,1,a)))
box=lambda it:(np.min([x['v'].min(0) for x in it],0),np.max([x['v'].max(0) for x in it],0))
def meta(name,parts):
    allv=[x for p in parts.values() for x in p[0]]; lo,hi=box(allv); wh=parts['wheel'][0]; w=np.concatenate([x['v'] for x in wh])
    fr=w[w[:,0]>w[:,0].mean()]; rr=w[w[:,0]<=w[:,0].mean()]; r=lambda x:round(float(x),3)
    d=dict(front=r(hi[0]),back=r(lo[0]),top=r(hi[1]),side=r(w[:,2].max()),axle_f=r((fr[:,0].min()+fr[:,0].max())/2),axle_r=r((rr[:,0].min()+rr[:,0].max())/2),wheel=r(fr[:,1].max()/2))
    gl=box(parts['glass'][0]); d['cabin_f']=r(gl[1][0]); d['cabin_r']=r(gl[0][0])
    if parts['hood'][0]: a,b=box(parts['hood'][0]); d['hood']=[r(a[0]),r(b[1])]
    META[name]=d; return d

# Kapı çizgisi (x,y), saat yönünün tersine dışbükey çokgen. Modelde kapı ayrı parça olmadığı için buradan kesilir.
DOORS=dict(cekirge=[(-.15,.27),(.79,.27),(.79,.74),(.47,1.22),(-.13,1.22)],
    poyraz=[(-.55,.27),(.72,.27),(.72,.82),(.45,1.06),(.1,1.26),(-.25,1.33),(-.52,1.33)],
    yoruk=[(-.17,.25),(.86,.25),(.87,.65),(.76,.9),(.28,1.29),(-.26,1.29)],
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
    s=Src(src); P={k:[] for k in('paint','hood','glass','lamp','trim','interior','wheel')}; T={}; plates=[]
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
        if k not in('paint','hood') and 'baseColorTexture' in pb: T[k]=('c',pb['baseColorTexture'])
    ao=np.asarray(s.img(T['paint'][1]).resize((1024,1024)))[:,:,0]; one=np.full_like(ao,255)
    body=save(Image.fromarray(np.dstack([ao,one,0*ao])),1024,'body')
    sz=dict(glass=1024,lamp=1024,trim2=1024,trim=1024,interior=512,wheel=512); tx={k:save(s.img(v[1]),sz[k],'tex') for k,v in T.items() if k in sz}
    parts=dict(paint=(P['paint'],body,pbr(.3)),hood=(P['hood'],body,pbr(.3)),glass=(P['glass'],tx.get('glass'),glassy(.8)),lamp=(P['lamp'],tx.get('lamp'),pbr(.1)),
        trim2=(P.get('trim2',[]),tx.get('trim2'),pbr(.2)),trim=(P['trim'],tx.get('trim'),pbr(.55,.1)),interior=(P['interior'],tx.get('interior'),pbr(.9)),wheel=(P['wheel'],tx.get('wheel'),pbr(.6,.1)))
    d=meta(name,parts); st=[x for x in P['interior'] if 'Steer' in x['name'].split('|')[0]][0]['v']; c=(st.min(0)+st.max(0))/2; ax=np.linalg.svd(st-st.mean(0),full_matrices=False)[2][2]; ax=ax*np.sign(ax[0])
    d['steer']=[round(float(q),3) for q in (*c,*ax)]; G=groups(parts,name); write(name,wheels(G)); print(sorted(G)); pl=[]
    for x in plates:
        a,b=box([x]); c=(a+b)/2; f=c[0]>0; pl.append([round(float(b[0]+.012 if f else a[0]-.012),3),round(float(c[1]),3),1 if f else -1])
    d['plates']=pl; print(name,d)

def pack(key,name):
    s=PACK; b=next(x for x in s.items if x['name'].lower().startswith((key+' body_body').lower())); c0=(b['v'].min(0)+b['v'].max(0))/2
    near=lambda x:np.linalg.norm(((x['v'].min(0)+x['v'].max(0))/2-c0)[[0,2]])
    it=[x for x in s.items if 'Cylinder' not in x['name'].split('|')[0] and 'Cylinder' not in x['mat']['name']]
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
    sat=np.ptp(u*12.+6,axis=1)/(u.max(1)*12+6); ok=(u.max(1)*12>30)&(sat>.45); dom=np.median(smp[(key_==u[ok][ct[ok].argmax()]).all(1)],0); ld=np.linalg.norm(dom)
    prj=a@dom/ld; off=np.linalg.norm(a-prj[...,None]*dom/ld,axis=2); mask=np.clip(1-(off/np.maximum(prj,20)-.18)/.15,0,1)*np.clip((prj/ld-.3)/.15,0,1)
    im=save(Image.fromarray(np.dstack([np.clip(prj/ld,0,1.0)*255,mask*255,a.mean(2)]).astype(np.uint8)),1024,'body')
    tex=lambda k,z:save(s.img(k[0]['mat']['pbrMetallicRoughness']['baseColorTexture']),z,'tex')
    gl=[x for x in mine if 'Glass' in x['mat']['name']]; op=[x for x in mine if 'Optics' in x['mat']['name']]
    parts=dict(paint=([b],im,pbr(.3)),hood=([],None,{}),glass=(gl,None,dict(alphaMode='BLEND',**pbr(.06,.2,(.05,.07,.08,.93)))),lamp=(op,tex(op,512),pbr(.1)),wheel=(wh,tex(wh,512),pbr(.5,.1)))
    d=meta(name,parts); write(name,wheels(parts)); d['plates']=[[d['front']+.005,.42,1],[d['back']-.005,.6,-1]]; print(name,'boya',dom.astype(int),'maske %.2f'%mask[uv[:,1],uv[:,0]].mean(),d)

for a in(('ukr','cekirge'),('milano','poyraz'),('fair','yoruk'),('kiri','lodos'),('lct','kervan')): zhabotinsky(*a)
for a in(('Compact','fistik'),('Hatchback','ruzgar'),('Wagon','yayla'),('Sedan','karayel'),('minivan','kafile'),('Coupe','atmaca'),('Pickup','bozkir'),('Sport','kasirga')):
    PACK=Src('pack'); pack(*a)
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
garage('garA')
