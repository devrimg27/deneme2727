"""Park etmiş motosiklet ve scooter: Mint (mint.gg, CC0) modelinden yakın ve uzak hâl.
python -I tools/make_motor.py <model.glb> <hedef> <ad> <yakın üçgen> <uzak üçgen> <doku boyu>"""
import bpy,sys,os,numpy as np
src,out,name,near,far,px=sys.argv[1:7]; near=int(near);far=int(far);px=int(px)
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src)
ms=[o for o in bpy.data.objects if o.type=='MESH']; bpy.ops.object.select_all(action='DESELECT')
for o in ms: o.select_set(True)
bpy.context.view_layer.objects.active=ms[0]
if len(ms)>1: bpy.ops.object.join()
hi=bpy.context.view_layer.objects.active; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
print('MAT',[(m.name,[ (n.image.name,tuple(n.image.size)) for n in m.node_tree.nodes if n.type=='TEX_IMAGE']) for m in hi.data.materials],len(hi.data.polygons))
_v=np.array([v.co for v in hi.data.vertices]); _m=(_v.min(0)+_v.max(0))/2
hi.data.transform(__import__('mathutils').Matrix.Translation((-_m[0],-_m[1],-_v.min(0)[2])))
def dec(n,nm):
    o=hi.copy(); o.data=hi.data.copy(); o.name=nm; o.data.name=nm; bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active=o
    w=o.modifiers.new('w','WELD'); w.merge_threshold=.0004
    d=o.modifiers.new('d','DECIMATE'); d.ratio=n/len(hi.data.polygons); 
    for m in ('w','d'): bpy.ops.object.modifier_apply(modifier=m)
    for p in o.data.polygons: p.use_smooth=True
    try: o.data.set_sharp_from_angle(angle=.75)
    except Exception as e: print('E',e)
    return o
for nm,n in ((name,near),(name+'_u',far)):
    o=dec(n,nm); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    for im in bpy.data.images:
        if im.size[0]>px: im.scale(px,px)
    bpy.ops.export_scene.gltf(filepath=f'{out}/{nm}.glb',use_selection=True,export_animations=False,export_image_format='JPEG',export_jpeg_quality=88,export_materials='NONE' if nm.endswith('_u') else 'EXPORT'); v=np.array([v.co for v in o.data.vertices]); print('COP',nm,len(o.data.polygons),v.min(0).round(2),v.max(0).round(2),os.path.getsize(f'{out}/{nm}.glb')//1024)
