extends Node
## Oyunun yediği hafızayı ölçer: açılıştan sonra garaj, mahalle ve tabela ekranı. BOOT=1 ile çalıştır.
var m
func rss() -> int:
	var out := []
	OS.execute("cat", ["/proc/%d/status" % OS.get_process_id()], out)
	for l in "".join(out).split("\n"):
		if l.begins_with("VmRSS"):
			return int(l.to_int() / 1024)
	return 0
func say(n: String) -> void:
	for i in 6:
		await get_tree().process_frame
	var g := func(k): return RenderingServer.get_rendering_info(k) / 1048576
	print("HAFIZA %-22s toplam %4d MB, oyunun kendisi %3d, resim %4d, şekil %3d, düğüm %d, nesne %d, yetim %d, çizim %d, üçgen %d bin" % [n, rss(), OS.get_static_memory_usage() / 1048576, g.call(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED), g.call(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	await say("başta")
	m = load("res://main.tscn").instantiate()
	add_child(m)
	var n := 0
	while m.booting or m.styler == null:
		await get_tree().process_frame
		n += 1
		if n % 12 == 0:
			print("  açılış %d: %d MB, oyunun kendisi %d, %s" % [n, rss(), OS.get_static_memory_usage() / 1048576, m.world_kind])
	await say("açılıştan sonra")
	m.set_world("town")
	await say("mahalle")
	m.go("room")
	await say("garaj")
	m.styler.open_sign()
	await say("tabela")
	var c := Data.SIGN_COLORS.keys()
	for i in 60:
		m.styler.draft.zemin = c[i % c.size()]
		m._keep_scroll()
		await get_tree().process_frame
		await get_tree().process_frame
		if i % 20 == 19:
			await say("tabela %d renk" % (i + 1))
	for i in 20:
		m.go("estate")
		await get_tree().process_frame
		m.styler.open_sign()
		await get_tree().process_frame
	await say("20 giriş çıkış")
	m.go("room")
	await say("garaja dönüş")
	get_tree().quit()
