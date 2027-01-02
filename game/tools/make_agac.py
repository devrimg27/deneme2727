"""Gerçek ağaçtan (Poly Haven tree_small_02, CC0) telefonluk ağaç: gövde ve dallar sadeleşir, yapraklar öbek öbek resme çekilir.
agac.npz: modelin köşe (co), üçgen (tr), malzeme (mi: 0 dal, 1 yaprak, 2 gövde) ve doku yeri (uv) dizileri.
python -I tools/make_agac.py <agac.npz> <doku klasörü> <hedef>"""
import bpy,sys,numpy as np,math,os,random
from mathutils import Vector,Matrix
from scipy.cluster.vq import kmeans2
NPZ,T,OUT=sys.argv[1:4]
Z=np.load(NPZ); co,tr,mi,uv=Z['co'],Z['tr'],Z['mi'],Z['uv']
# Model bir yana yatık: gövde kendi yerinde dik dursun, taç ortalansın ki duvara girmesin.
_c=co[tr[mi==1]].mean((0,1)); _g=co[np.unique(tr[mi==2])]; _z=[.0,.35,.65,.9]; _o=np.array([_g[abs(_g[:,2]-z)<.12][:,:2].mean(0) for z in _z])
_zz=np.array(_z+[_c[2],9.]); _xy=np.vstack([_o,_c[:2],_c[:2]]); co=co.copy()
for _i in (0,1): co[:,_i]-=np.interp(co[:,2],_zz,_xy[:,_i])
cen=co[tr].mean(1); lf=np.where(mi==1)[0]; br=np.where(mi!=1)[0]; SC=1.32
def cells(k,seed):
    s=np.random.default_rng(seed).choice(lf,60000); c,_=kmeans2(cen[s],k,seed=seed,minit='++')
    lab=np.concatenate([((cen[a][:,None]-c[None])**2).sum(2).argmin(1) for a in np.array_split(lf,60)])
    return c,lab
C,lab=cells(66,5); mid=C.mean(0)
rad=np.array([np.percentile(np.linalg.norm(cen[lf[lab==i]]-C[i],axis=1),92) for i in range(len(C))]); cnt=np.bincount(lab,minlength=len(C))
def frame(i):
    d=C[i]-(mid-[0,0,.5]); d=Vector(d).normalized(); z=d.cross(Vector((.31,.2,1))).normalized(); return d,z
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
def mat(n,d,a=None):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=1; b.inputs['Specular IOR Level'].default_value=0
    i=t.nodes.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(T+'/'+d); t.links.new(i.outputs[0],b.inputs['Base Color'])
    if a: j=t.nodes.new('ShaderNodeTexImage'); j.image=bpy.data.images.load(T+'/'+a); j.image.colorspace_settings.name='Non-Color'; t.links.new(j.outputs[0],b.inputs['Alpha'])
    return m
ms=[mat('b','tree_small_02_branch_diff_1k.jpg'),mat('l','tree_small_02_leaves_diff_1k.jpg','leaves_alpha.png')]
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1)
sc.render.engine='CYCLES'; sc.cycles.samples=32; sc.cycles.use_denoising=False; sc.cycles.transparent_max_bounces=24; sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'
sc.render.resolution_x=sc.render.resolution_y=512; sc.render.image_settings.color_mode='RGBA'
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'
pick=[i for i in np.argsort(-cnt/rad**1.5) if C[i][2]>mid[2]-.4][:12:3]; K=1.12
os.makedirs(OUT,exist_ok=True)
from PIL import Image
sheet=Image.new('RGBA',(1024,1024)); ar=np.linalg.norm(np.cross(co[tr[br]][:,1]-co[tr[br]][:,0],co[tr[br]][:,2]-co[tr[br]][:,0]),axis=1)
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
qk=np.unique(np.round(co/2e-4).astype(np.int64),axis=0,return_inverse=True)[1].ravel(); e0=qk[tr[br]]; g_=coo_matrix((np.ones(len(br)*2),(np.r_[e0[:,0],e0[:,1]],np.r_[e0[:,1],e0[:,2]])),shape=(len(co),)*2); lb=connected_components(g_,False)[1][e0[:,0]]
wgt=np.bincount(lb,weights=ar); ordr=np.argsort(-wgt); print('PARCA',(wgt>0).sum(),(wgt[ordr[:30]]/wgt.sum()).round(3),flush=True)
def keep(n): return br[np.isin(lb,ordr[:n])]
thin=br[ar<np.percentile(ar,72)]
# Yaprak yaprak ayır: resmin kenarını aşan yaprak bütünüyle çıkarılır, dal düz kesilmiş görünmez.
qa=np.unique(np.round(co/2e-4).astype(np.int64),axis=0,return_inverse=True)[1].ravel(); e1=qa[tr[lf]]
yl=connected_components(coo_matrix((np.ones(len(lf)*2),(np.r_[e1[:,0],e1[:,1]],np.r_[e1[:,1],e1[:,2]])),shape=(len(co),)*2),False)[1][e1[:,0]]
def sigan(s,i,grup=None):
    d,z=frame(i); x=d.cross(z); p=co[tr[s]]-C[i]; r=np.hypot(p@np.array(x),p@np.array(d)).max(1)>rad[i]*K*.97
    return s[~np.isin(grup,np.unique(grup[r]))] if grup is not None else s[~r]
for q,i in enumerate(pick):
    near=thin[np.linalg.norm(cen[thin]-C[i],axis=1)<rad[i]*.95]; s=np.concatenate([sigan(lf[lab==i],i,yl[lab==i]),sigan(near,i)])
    F=tr[s]; u,inv=np.unique(F,return_inverse=True); me=bpy.data.meshes.new('m'); me.from_pydata(co[u].tolist(),[],inv.reshape(-1,3).tolist())
    l=me.uv_layers.new(name='u'); l.data.foreach_set('uv',uv[s].reshape(-1)); me.polygons.foreach_set('material_index',(mi[s]==1).astype(np.int32))
    for m in ms: me.materials.append(m)
    o=bpy.data.objects.new('m',me); sc.collection.objects.link(o); d,z=frame(i); x=d.cross(z); cam.data.ortho_scale=rad[i]*2*K
    cam.matrix_world=Matrix.Translation(Vector(C[i])+z*5)@Matrix((x,d,z)).transposed().to_4x4()
    p=f'{OUT}/_k{q}.png'; sc.render.filepath=p; bpy.ops.render.render(write_still=True); sheet.paste(Image.open(p),(q%2*512,q//2*512)); os.remove(p); bpy.data.objects.remove(o); print('K',q,i,cnt[i],round(rad[i],2),flush=True)
# Saydam yerin rengi yaprağınki olsun: uzaktan bakınca siyah kenar çıkmaz.
a=np.asarray(sheet).astype(np.float32); al=a[...,3:]/255; from scipy.ndimage import gaussian_filter
acc=np.zeros_like(a[...,:3]); wt=np.zeros_like(al)
for g in (1,3,9,30): 
    acc+=np.stack([gaussian_filter(a[...,c]*al[...,0],g) for c in range(3)],-1)*10.**-g/10; wt+=gaussian_filter(al[...,0],g)[...,None]*10.**-g/10
rgb=np.where(al>.9,a[...,:3],acc/np.maximum(wt,1e-38)); Image.fromarray(np.concatenate([np.clip(rgb*[1.78,1.7,1.55],0,255),np.clip(a[...,3:]*1.25,0,255)],-1).astype(np.uint8)).save(OUT+'/yaprak.png')
def build(name,C,rad,cards,wood,big,seed,nb):
    br=keep(nb)
    R=random.Random(seed); V,F,U,N,M,Q=[],[],[],[],[],[]
    cc=Vector(C.mean(0)); H=max(np.linalg.norm(C-C.mean(0),axis=1))
    for o in [o for o in sc.objects if o.type=='MESH']: bpy.data.objects.remove(o)
    u,inv=np.unique(tr[br],return_inverse=True); me=bpy.data.meshes.new('g'); me.from_pydata(co[u].tolist(),[],inv.reshape(-1,3).tolist()); o=bpy.data.objects.new('g',me); sc.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o; m=o.modifiers.new('w','WELD'); m.merge_threshold=.0005; m=o.modifiers.new('d','DECIMATE'); m.ratio=wood/len(br)
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles()
    for t in e.loop_triangles:
        p=[e.vertices[i].co.copy() for i in t.vertices]; b=len(V); V+=p; F.append((b,b+1,b+2)); M.append(0)
        g=[math.atan2(q.y,q.x)/math.tau for q in p]; g=[x+1 if max(g)-x>.5 else x for x in g]; U+=[(x*2,q.z*SC/1.2) for x,q in zip(g,p)]; N+=[e.vertices[i].normal.copy() for i in t.vertices]; Q+=[(.75,.6,.5,1)]*3
    for i in range(len(C)):
        c=Vector(C[i]); d=(c-(cc-Vector((0,0,.5)))).normalized(); z=d.cross(Vector((.31,.2,1))).normalized(); x=d.cross(z); h=rad[i]*K*big; k=R.randrange(4); u0,v0=k%2*.5,1-(k//2+1)*.5; e_=.004
        rel=(c-cc); ao=min(1,max(.34,.42+.5*rel.length/H+.25*rel.z/H)); tn=R.uniform(.9,1.1)
        for j in range(cards):
            an=j*math.pi/2+R.uniform(-.35,.35); s=x*math.cos(an)+z*math.sin(an); t=d
            if j==2: t=(z*math.cos(an)-x*math.sin(an)); s=s
            if R.random()<.5: s=-s
            f=s.cross(t); off=f*R.uniform(-.12,.12)*h
            pts=[c+off+s*a_*h+t*b_*h for a_,b_ in((-1,-1),(1,-1),(1,1),(-1,1))]; b=len(V); V+=pts; F.append((b,b+1,b+2,b+3)); M.append(1)
            U+=[(u0+e_,v0+e_),(u0+.5-e_,v0+e_),(u0+.5-e_,v0+.5-e_),(u0+e_,v0+.5-e_)]; N+=[((p-cc).normalized()*.75+d*.45).normalized() for p in pts]; Q+=[(ao,tn,0,1)]*4
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(v*SC) for v in V],[],F); ul=me.uv_layers.new(name='u'); ca=me.color_attributes.new('c','FLOAT_COLOR','CORNER')
    for i in range(len(V)): ul.data[i].uv=U[i]; ca.data[i].color=Q[i]
    me.materials.append(bpy.data.materials.new('kabuk')); me.materials.append(bpy.data.materials.new('yaprak')); me.polygons.foreach_set('material_index',M); me.polygons.foreach_set('use_smooth',[True]*len(F)); me.normals_split_custom_set([tuple(v.normalized()) for v in N])
    bpy.data.objects.remove(o); o=bpy.data.objects.new(name,me); sc.collection.objects.link(o)
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/{name}.glb',export_yup=True,export_vertex_color='ACTIVE',export_animations=False); print('AGAC',name,sum(len(f)-2 for f in F),flush=True)
build('agac',C,rad,3,900,1.12,1,26); build('agac2',C*np.array([-1,1,1.12]),rad,3,760,1.12,2,22)
c2,l2=cells(20,3); r2=np.array([np.percentile(np.linalg.norm(cen[lf[l2==i]]-c2[i],axis=1),92) for i in range(20)]); build('agac_u',c2,r2,2,60,1.15,3,1)
