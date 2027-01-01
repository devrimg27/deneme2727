extends Node3D
## Bütün harita taranır: her engelde görünen bir şey olmalı, tepede ayak çimene gömülmemeli.
var w
var sp
func low(mesh:Mesh)->PackedVector3Array:
	var out:=PackedVector3Array()
	var a:=mesh.get_faces()
	for i in range(0,a.size(),3):
		if minf(a[i].y,minf(a[i+1].y,a[i+2].y))<7.0: out.append(a[i]);out.append(a[i+1]);out.append(a[i+2])
	return out
func body(sh:Shape3D,t:Transform3D,n:String):
	var b:=PhysicsServer3D.body_create(); PhysicsServer3D.body_set_mode(b,PhysicsServer3D.BODY_MODE_STATIC); PhysicsServer3D.body_set_space(b,get_world_3d().space)
	PhysicsServer3D.body_add_shape(b,sh.get_rid()); PhysicsServer3D.body_set_state(b,PhysicsServer3D.BODY_STATE_TRANSFORM,t); PhysicsServer3D.body_set_collision_layer(b,1<<20); keep.append(sh); names[b]=n
var keep:=[]; var names:={}; var cache:={}
func shape(m:Mesh)->Shape3D:
	if not cache.has(m):
		var fs:=low(m)
		if fs.size()<3: cache[m]=null
		else:
			var s:=ConcavePolygonShape3D.new(); s.backface_collision=true; s.set_faces(fs); cache[m]=s
	return cache[m]
func _ready():
	w=World.new(); add_child(w); w.town(); w.doruk.bring()
	for i in 3: await get_tree().process_frame
	var nm:=0
	for m in w.find_children("*","MeshInstance3D",true,false):
		if m.mesh==null or m.cast_shadow==3 or String(m.name).begins_with("p_M") : continue
		var s=shape(m.mesh); if s: body(s,m.global_transform,String(m.name)); nm+=1
	for m in w.find_children("*","MultiMeshInstance3D",true,false):
		var mm:MultiMesh=m.multimesh
		if mm==null or mm.mesh==null: continue
		var s=shape(mm.mesh)
		if s: 
			if m.visibility_range_begin>0 or m.cast_shadow==3: continue
			var b:=PhysicsServer3D.body_create(); PhysicsServer3D.body_set_mode(b,PhysicsServer3D.BODY_MODE_STATIC); PhysicsServer3D.body_set_space(b,get_world_3d().space); PhysicsServer3D.body_set_collision_layer(b,1<<20); names[b]="mm "+(mm.mesh.resource_path+" "+str(m.position)); nm+=1
			PhysicsServer3D.body_set_state(b,PhysicsServer3D.BODY_STATE_TRANSFORM,Transform3D(Basis.IDENTITY,m.global_position))
			keep.append(s)
			for i in mm.instance_count: PhysicsServer3D.body_add_shape(b,s.get_rid(),Transform3D(Basis.IDENTITY,-m.global_position)*m.global_transform*mm.get_instance_transform(i))
	print("cisim ",nm," ",Time.get_ticks_msec())
	for i in 3: await get_tree().physics_frame
	sp=get_world_3d().direct_space_state
	var bx:=BoxShape3D.new(); var q:=PhysicsShapeQueryParameters3D.new(); q.shape=bx; q.collision_mask=1<<20
	var st:=0.7; var X0:=-288.0; var Z0:=-296.0; var nx:=int((1474.0-X0)/st); var nz:=int((400.0-Z0)/st)
	var v:=PackedByteArray(); v.resize(nx*nz)  # 0 bilinmiyor 1 gezilir 2 engel
	var s0:=int((0.0-Z0-28)/st)*nx+int((0.0-X0)/st); var sk:=PackedInt32Array([s0]); v[s0]=1
	var walk:=PackedInt32Array(); var wall:=PackedInt32Array()
	while sk.size()>0:
		var i:=sk[sk.size()-1]; sk.remove_at(sk.size()-1); walk.append(i)
		for d in [1,-1,nx,-nx]:
			var j:int=i+d
			if j<0 or j>=v.size() or v[j]!=0: continue
			var p:=Vector3(X0+(j%nx)*st,0,Z0+(j/nx)*st)
			if w._val(p)==2: v[j]=2; wall.append(j)
			elif not w.inside(p): v[j]=3
			else: v[j]=1; sk.append(j)
	print("gezilir ",walk.size()," sinir ",wall.size()," ",Time.get_ticks_msec())
	bx.size=Vector3(st+0.9,1.2,st+0.9)
	var bad := []
	for j in wall:
		var p := Vector3(X0 + (j % nx) * st, 0.95, Z0 + (j / nx) * st)
		if p.z > 103.0 or j % nx in [0, nx - 1] or j < nx: # deniz kenarı, taranan yerin ucu
			continue
		q.transform.origin = p
		if sp.intersect_shape(q, 1).is_empty():
			bad.append(p.snapped(Vector3.ONE * 0.1))
	print("  %s görünmez engel: %d %s" % ["tamam" if bad.size() < 4 else "HATA:", bad.size(), bad.slice(0, 6)])
	# Ters çizilmiş duvar: gezilen yerden bakınca önü değil yalnız arkası vardır, göze görünmez.
	var back := []
	var e := PhysicsRayQueryParameters3D.new()
	e.collision_mask = 1 << 20
	for j in wall:
		var p := Vector3(X0 + (j % nx) * st, 0.9, Z0 + (j / nx) * st)
		if p.z > 103.0:
			continue
		var front := false
		var any := false
		for d in [1, -1, nx, -nx]:
			if v[j + d] != 1:
				continue
			var from := Vector3(X0 + ((j + d) % nx) * st, 0.9, Z0 + ((j + d) / nx) * st)
			var g: float = maxf(0.0, w.ground(Vector3(from.x, 0, from.z))) # köprü yolunda göz de yukarıdadır
			for up in [g - 0.3, g, g + 0.7]:
				e.from = from + (from - p) * 0.4 + Vector3(0, up, 0)
				e.to = p + (p - from) * 1.6 + Vector3(0, up, 0)
				e.hit_back_faces = true
				any = any or not sp.intersect_ray(e).is_empty()
				e.hit_back_faces = false
				front = front or not sp.intersect_ray(e).is_empty()
		if any and not front:
			back.append(p.snapped(Vector3.ONE * 0.1))
			if OS.has_environment("OUT"):
				print("TERS %.1f %.1f" % [p.x, p.z])
	print("  %s ters duvar: %d %s" % ["tamam" if back.size() < 6 else "HATA:", back.size(), back.slice(0, 6)])
	var sunk := []
	var r := PhysicsRayQueryParameters3D.new()
	r.collision_mask = 1 << 20
	r.hit_back_faces = false
	for j in walk:
		var p := Vector3(X0 + (j % nx) * st, 0, Z0 + (j / nx) * st)
		if w._val(p) != 3:
			continue
		var g: float = w.ground(p)
		if g > 1.0:
			continue
		r.from = p + Vector3(0, g + 1.7, 0)
		r.to = p + Vector3(0, g - 1.0, 0)
		var h: Dictionary = sp.intersect_ray(r)
		if h and h.position.y - g > 0.4 and names.get(h.rid, "").begins_with("p_z"):
			sunk.append((p + Vector3(0, h.position.y - g, 0)).snapped(Vector3.ONE * 0.1))
	print("  %s tepede gömülen yer: %d %s" % ["tamam" if sunk.size() < 4 else "HATA:", sunk.size(), sunk.slice(0, 6)])
	var fine: bool = walk.size() > 800000 and bad.size() < 4 and back.size() < 6 and sunk.size() < 4
	print("ENGEL TAMAM" if fine else "ENGEL BOZUK")
	get_tree().quit(int(not fine))
