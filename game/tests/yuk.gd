extends Node
## Mahallede çizilen yük: her görüntü kademesinde sokaktan dört yöne bakar. SHOTS verilirse en ağır kareyi kaydeder.
func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	Game.s.time = 11 * 60
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	for i in 5:
		await get_tree().process_frame
	m.set_world("town")
	m.set_process(false)
	var vp := get_viewport()
	var most := OS.get_environment("KADEME")
	for lv in ([2, 3, 4] if most == "" else [int(most)]):
		m.quality(lv)
		var sum := [0, 0, 0, 0]
		var top := 0
		var at := ""
		var n := 0
		for p in World.PARK.slice(0, 40, 5):
			var o: Vector3 = m.town.town_pos(p[0], p[1])
			for k in 4:
				m.cam.global_transform = Transform3D(Basis.from_euler(Vector3(-0.08, k * PI / 2, 0)), o + Vector3(0, 2.6, 0))
				await get_tree().process_frame
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var q := []
				for t in [Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_TYPE_SHADOW]:
					for w in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
						q.append(vp.get_render_info(t, w))
				for i in 4:
					sum[i] += q[i]
				n += 1
				if q[1] + q[3] > top:
					top = q[1] + q[3]
					at = "%s yön %d" % [o, k]
					if OS.get_environment("SHOTS") != "":
						vp.get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/yuk_%d.png" % lv)
		print("YÜK kademe %d: çizim %d, üçgen %d bin; gölge çizim %d, üçgen %d bin; en ağır %d bin, %s" % [lv, sum[0] / n, sum[1] / n / 1000, sum[2] / n, sum[3] / n / 1000, top / 1000, at])
	get_tree().quit()
