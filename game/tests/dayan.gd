extends Node
## Dayanıklılık: oyunun bütün dünyalarını tekrar tekrar gezer; hafıza büyüyor mu, bir karede ne kadar çiziliyor?
## BOOT=1 ile açılıştaki yüklemeyi de yapar. TUR = kaç tur.
var m

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func say(k: String) -> void:
	RenderingServer.render_loop_enabled = true
	await frames(3)
	var vp := get_viewport().get_viewport_rid()
	var r := func(t, w): return RenderingServer.viewport_get_render_info(vp, t, w)
	const V := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
	const G := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
	print("%-10s ram %4d MB  doku %4d MB  ağ %3d MB  düğüm %5d  yetim %4d  kaynak %5d | çizim %4d + gölge %4d, üçgen %4dk + %4dk" % [k, Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1e6,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		r.call(V, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), r.call(G, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), r.call(V, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000, r.call(G, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000])
	RenderingServer.render_loop_enabled = false

## İşlemci: çizim kapalıyken bir karelik oyun işlemi (ms).
func cpu(k: String, n := 400) -> void:
	var t := []
	for i in n:
		var a := Time.get_ticks_usec()
		await get_tree().process_frame
		t.append((Time.get_ticks_usec() - a) / 1000.0)
	t.sort()
	print("%-10s işlemci ort %.2f  orta %.2f  p95 %.2f  p99 %.2f  en çok %.1f ms" % [k, t.reduce(func(x, y): return x + y, 0.0) / n, t[n / 2], t[n * 95 / 100], t[n * 99 / 100], t[-1]])

## Kameranın gördüğü ağları türlerine göre sayar: [parça, üçgen].
func parts(k: String) -> void:
	await frames(2)
	var by := {}
	var cam: Camera3D = m.cam
	for n: GeometryInstance3D in m.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree():
			continue
		var box := n.global_transform * n.get_aabb()
		var d: float = cam.global_position.distance_to(box.get_center())
		if n.visibility_range_end > 0 and d > n.visibility_range_end or d < n.visibility_range_begin:
			continue
		var out_ := false
		for pl in cam.get_frustum():
			if pl.is_point_over(box.get_support(-pl.normal)):
				out_ = true
				break
		if out_:
			continue
		var kind := "?"
		var up: Node = n
		while up != m and up != null:
			if up.get_script():
				kind = up.get_script().get_global_name()
				if kind == "Car":
					kind += " sade" if up.lite else " ayrıntılı"
				break
			up = up.get_parent()
		if kind == "World":
			kind += " " + String(n.name).left(6).rstrip("0123456789_@")
			if n is MultiMeshInstance3D:
				kind = "sürü %s %d-%d" % [str(n.multimesh.mesh.get_aabb().size.snappedf(0.1)), n.visibility_range_begin, n.visibility_range_end]
			elif n is MeshInstance3D and String(n.name).begins_with("@"):
				kind = "ağ %s %s" % [n.get_parent().name, n.mesh.get_aabb().size.snappedf(1)]
		var calls := 1
		var tris := 0
		if n is MeshInstance3D and n.mesh:
			calls = n.mesh.get_surface_count()
			for i in calls:
				var l: int = n.mesh.surface_get_array_index_len(i) if n.mesh is ArrayMesh else 300
				tris += (l if l > 0 else 0) / 3
		elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
			calls = n.multimesh.mesh.get_surface_count()
			for i in calls:
				tris += n.multimesh.mesh.surface_get_array_index_len(i) / 3 * (n.multimesh.instance_count) if n.multimesh.mesh is ArrayMesh else 0
		var q: Array = by.get_or_add(kind, [0, 0, 0])
		q[0] += calls
		q[1] += tris
		q[2] += calls if n.cast_shadow != 0 else 0
	var l := by.keys()
	l.sort_custom(func(a, b): return by[a][0] > by[b][0])
	print(k, ": ", ", ".join(l.slice(0, 40).map(func(x): return "%s %d (%dk, gölge %d)" % [x, by[x][0], by[x][1] / 1000, by[x][2]])))

## Mahallede adsız ağların sahipleri.
func who() -> void:
	var by := {}
	for n: MeshInstance3D in m.town.find_children("@Mesh*", "MeshInstance3D", true, false) + m.town.find_children("_Mesh*", "MeshInstance3D", true, false):
		var up: Node = n.get_parent()
		var k := "%s %s" % [n.mesh.get_class(), n.mesh.get_aabb().size.snappedf(0.5)]
		by[k] = by.get(k, 0) + 1
	var l := by.keys()
	l.sort_custom(func(a, b): return by[a] > by[b])
	print("sahipsiz: ", l.slice(0, 30).map(func(k): return [k, by[k]]))

## Aynı görüntüyü farklı ayarlarla sayar.
func tries(k: String) -> void:
	var vp := get_viewport()
	for q in [[1.0, 210.0], [2.0, 210.0], [4.0, 210.0], [2.0, 60.0], [4.0, 45.0]]:
		vp.mesh_lod_threshold = q[0]
		m.sun.directional_shadow_max_distance = q[1]
		await say("%s %d/%d" % [k, q[0], q[1]])

func _ready() -> void:
	Game.autosave = false
	Game.rng.seed = 21
	Game.new_game()
	Game.s.xp = Game.xp_for(20)
	Game.s.level_seen = 20
	Game.s.story = {"at": 99, "day": 0}
	Game.s.cash = 5000000
	Game.s.garage = []
	for k in ["poyraz", "doruk", "atmaca"]:
		var c := Game.make_car()
		c.model = k
		c.fuel = 100
		Game.s.garage.append(c)
	RenderingServer.render_loop_enabled = false
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await frames(5)
	while m.booting:
		await frames(1)
	await say("açılış")
	for i in int(OS.get_environment("TUR")) if OS.has_environment("TUR") else 3:
		Game.s.time = 700 + i * 90 % 700
		m.modal.visible = false
		m.where = "in"
		m.go("room")
		await frames(30)
		await say("oda %d" % i)
		if OS.has_environment("AYRINTI"):
			await cpu("oda")
			await parts("oda")
		m.go("work", Game.s.garage[i % 3])
		await frames(20)
		await say("garaj")
		m.where = "in"
		m.start_drive(Game.s.garage[i % 3])
		m.modal.visible = false
		await frames(120)
		await say("sürüş")
		if OS.has_environment("AYRINTI"):
			await cpu("sürüş")
			var t0 := Time.get_ticks_usec()
			for z in 200:
				m.town.city.step(1 / 60.0, m.car_node.position)
			print("  şehir adımı %.2f ms" % ((Time.get_ticks_usec() - t0) / 200000.0))
			t0 = Time.get_ticks_usec()
			for z in 200:
				m._drive_step(1 / 60.0)
			print("  sürüş adımı (şehirle) %.2f ms" % ((Time.get_ticks_usec() - t0) / 200000.0))
			t0 = Time.get_ticks_usec()
			for z in 200:
				m._process(1 / 60.0)
			print("  bütün oyun kodu %.2f ms" % ((Time.get_ticks_usec() - t0) / 200000.0))
			await parts("sürüş")
			who()
		m.leave_car() if m.has_method("leave_car") else m.go("walk")
		await frames(60)
		await say("sokak " + m.screen)
		if OS.has_environment("AYRINTI"):
			await cpu("sokak")
			await parts("sokak")
			await tries("Y")
		m.go("market")
		await frames(20)
		await say("ilanlar")
		m.go("walk")
		m.harita.open()
		await frames(20)
		await say("harita")
		if OS.has_environment("AYRINTI"):
			await parts("harita")
		m.harita.close()
	get_tree().quit()
