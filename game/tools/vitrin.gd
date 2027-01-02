extends Node
## Kafe ve kuaför vitrinlerinin resmini çeker: SHOTS=env godot --rendering-driver opengl3 --fixed-fps 60 --resolution 1536x512 res://tools/vitrin.tscn
# Beklerken çizim kapalı; --fixed-fps 60 ile çalışır.
func _ready():
	RenderingServer.render_loop_enabled = false
	Game.autosave = false; Game.new_game(); Game.s.tips = ["welcome"]; Game.s.time = 800.0
	var m = load("res://main.tscn").instantiate(); add_child(m); m.modal.visible = false
	Game.s.love.met = true
	for k in ["kafe", "kuafor"]:
		m.go(k)
		if k == "kuafor": m.social._add("ece", Venue.CHAIR + Vector3(2.3, 0.2, 0), PI, Social.LAP)
		for f in 10: await get_tree().process_frame
		m.ui.visible = false; m.set_process(false)
		m.cam.fov = 42; m.cam.h_offset = 0; m.cam.v_offset = 0
		m.cam.look_at_from_position(Vector3(0, 1.55, 3.6 if k == "kafe" else 3.1), Vector3(0, 1.5, -3))
		RenderingServer.render_loop_enabled = true
		for f in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(OS.get_environment("SHOTS") + "/vitrin_%s.jpg" % k, 0.9)
		RenderingServer.render_loop_enabled = false
		m.ui.visible = true; m.set_process(true)
	get_tree().quit()
