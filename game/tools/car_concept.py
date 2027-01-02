"""Khronos "Car Concept" modelini (CC-BY 4.0) sadeleştirip parça parça npz'e yazar. Blender'ın Python'uyla çalışır:
python -I car_concept.py CarConcept.gltf cikti.npz . Logolar alınmaz; tekerlekler convert_cars.py'de bizim jantlarla değişir."""
import bpy,sys,numpy as np
src,out=sys.argv[-2:]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src); R={}
def ratio(n,t,M0=''):
    if 'Wipers' in n and t>2000: return .05
    if n.startswith('Interior'): return max(.3,min(1,700/t)) if t>500 else .8
    if 'Interior' in n or 'Under' in n: return .4
    return max(.6 if 'Paint 1' in M0 else .4,min(1,900/t))
for o in list(bpy.data.objects):
    if o.type!='MESH' or any(k in o.name for k in('Emblem','License','Thread')): continue
    t=len(o.data.polygons); mats=[m.name if m else '' for m in o.data.materials]
    wheel=o.name.startswith('Wheel') or 'Tireside' in mats
    if not wheel:
        r=ratio(o.name,t,str(mats))
        if r<1:
            w=o.modifiers.new('w','WELD'); w.merge_threshold=1e-4
            d=o.modifiers.new('d','DECIMATE'); d.ratio=r
    ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); me=ev.to_mesh(); me.calc_loop_triangles(); L=len(me.loop_triangles)
    vi=np.empty(L*3,int); me.loop_triangles.foreach_get('vertices',vi); mi=np.empty(L,int); me.loop_triangles.foreach_get('material_index',mi); co=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',co)
    cn=np.empty(len(me.loops)*3); me.corner_normals.foreach_get('vector',cn); lp=np.empty(L*3,int); me.loop_triangles.foreach_get('loops',lp)
    M=np.array(o.matrix_world); v=co.reshape(-1,3)[vi]@M[:3,:3].T+M[:3,3]; n=cn.reshape(-1,3)[lp]@np.linalg.inv(M[:3,:3])
    A=np.array([[0,-1,0],[0,0,1],[-1,0,0]]); v=v@A.T; n=n@A.T
    for k in np.unique(mi):
        s=np.repeat(mi==k,3); R[f'{o.name}|{mats[k] if k<len(mats) else ""}']=np.c_[v[s],n[s]]
    ev.to_mesh_clear()
np.savez_compressed(out,**R); print('ÜÇGEN',sum(len(x) for k,x in R.items() if 'Wheel' not in k)//3)
