extends Node
## Sürüş görüntüleri ve ölçümleri. CAR: model, SHOTS: klasör, KUSUR: oil,gasket.
var m
func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	await frames(5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [OS.get_environment("SHOTS"), OS.get_environment("CAR"), n])
	RenderingServer.render_loop_enabled = false
func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	Game.rng.seed = 3
	RenderingServer.render_loop_enabled = false
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await frames(3)
	m.modal.visible = false
	Game.s.tips = ["welcome", "drive", "smoke", "walk"]
	var k := OS.get_environment("CAR")
	if "," in k:
		for q in k.split(","):
			OS.set_environment("CAR", q)
			var d := {"id": 800 + Data.MODELS.keys().find(q), "model": q, "color": "Turkuaz", "defects": Array(OS.get_environment("KUSUR").split(",", false)), "known": [], "plate": "34 A 34", "fuel": 60.0, "km": 84210, "paid": 1, "spent": 1, "listed": 0, "buyers": [], "year": 2015}
			Game.s.garage = [d]
			m.ctl.auto = true
			m.cabin = true
			m.start_drive(d, [m.world.town_pos(17, 22).x, m.world.town_pos(17, 22).z + 1.75, 0.0] if m.world_kind == "town" else [])
			m.pad.set_process(false)
			await frames(20)
			await snap("ic")
			if OS.get_environment("DIS") != "":
				m.cabin = false
				m.drive_cam = PI * 0.85
				m.pad.look = Vector2(0.85, 0)
				await frames(120)
				await snap("dis")
				m.pad.look = Vector2.ZERO
		get_tree().quit()
		return
	var c := {"id": 900, "model": k, "color": OS.get_environment("RENK") if OS.get_environment("RENK") != "" else Data.COLORS.keys()[3], "defects": Array(OS.get_environment("KUSUR").split(",", false)), "known": [], "plate": "34 USTA 34", "fuel": 60.0, "km": 84210, "paid": 1, "spent": 1, "listed": 0, "buyers": [], "year": 2015}
	Game.s.garage = [c]
	m.start_drive(c)
	m.modal.visible = false
	m.pad.set_process(false)
	m.town.city.traffic.clear()
	await frames(30)
	var only := OS.get_environment("ONLY")
	if only in ["", "ic"]:
		await snap("1_kapali")
		m.ctl.tap("motor")
		await frames(140)
		m.ctl.tap("beam"); m.ctl.tap("left"); m.ctl.tap("wipe")
		m.pad.gas = 1.0
		await frames(110)
		m.pad.gas = 0.4
		m.ctl.clock = 0.1; m.ctl.arm_t = 0.4
		await snap("2_ic")
	else:
		m.ctl.on = true
		m.pad.gas = 1.0
		await frames(110)
	m.pad.look = Vector2(0.45, 0.2)
	if only in ["", "ic"]:
		await snap("3_konsol")
	m.pad.look = Vector2.ZERO
	m.cabin = false
	var hit: Vector3 = m.world.town_pos(17, 22)
	m.drive.set_velocity(Vector2(17, 0)); m.drive.angle = 0; m.drive.yaw = 0; m.drive.pos = Vector2(hit.x, hit.z + 1.75)
	m.drive_cam = 0
	m.car_node.position = hit
	m.pad.gas = 1.0
	await frames(8)
	m.pad.gas = 0.0; m.pad.brake = 1.0; m.pad.steer = -0.25
	print("fren başı ", m.drive.kmh())
	await frames(50)
	print("kayma ", m.drive.slide, " hız ", m.drive.kmh(), " iz ", m.skid.multimesh.visible_instance_count)
	await snap("4_fren")
	m.pad.brake = 0.0; m.pad.steer = 0.0
	m.drive.set_velocity(Vector2.ZERO)
	m.pad.look = Vector2(0.9, 0)
	await frames(60)
	await snap("5_iz")
	print("çizim ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " üçgen ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " doku MB ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6)
	get_tree().quit()
