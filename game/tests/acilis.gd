extends Node
## Açılış ekranını gerçek akışla dener ve süresini ölçer. BOOT=1 ile çalıştır.
func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	var t := Time.get_ticks_msec()
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	for i in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/acilis.png")
	while m.booting:
		await get_tree().process_frame
	print("açılış ", Time.get_ticks_msec() - t, " ms, depo ", Kit.keep.size())
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/garaj.png")
	get_tree().quit()
