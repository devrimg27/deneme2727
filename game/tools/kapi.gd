extends Node
## Garaj kapısından görünen resimleri üretir: P=0..5 garajın içi, P=6 içeriden sokak. SHOTS klasörüne png yazar (1280x478).
## Kamera kapı düzleminin gerisinde durur, yakın kesme düzlemi tam kapıdadır: duvar görünmez, kapı çerçevesi resme tam oturur.
const W := 9.0
const H := 3.36

func _ready() -> void:
	Game.autosave = false
	seed(5)
	Game.rng.seed = 5
	Game.new_game()
	Game.s.tips = ["welcome", "walk", "drive", "garage", "market"]
	Game.s.time = 720.0
	var p := int(OS.get_environment("P"))
	Game.s.place.name = " " # oyuncunun verdiği ad resimde yazmaz
	Game.s.park = mini(p, 5)
	Game.s.xp = Game.xp_for(25)
	Game.s.level_seen = 25
	for id in Data.ITEMS:
		Game.s.tools[id] = 9
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	m.quality(0)
	m.modal.visible = false
	m.go("room")
	var w: World = m.world
	var at := Vector3(clampf(-1.5, w.lo.x + W / 2, w.hi.x - W / 2), 1.6, Decor.FRONT - 0.3)
	if p == 6:
		m.outside.enter(m.outside.at_garage() + Vector3(0, 0, 3), 0)
		w = m.world
		at = w.town_pos(World.GARAGE.x, World.GARAGE.y) + Vector3(-1.5, 1.6, 4.4)
	for i in 30:
		await get_tree().process_frame
	m.process_mode = Node.PROCESS_MODE_DISABLED
	for n in m.find_children("*", "CanvasLayer", true, false) + m.find_children("*", "Control", true, false):
		n.visible = false
	for h in m.find_children("*", "Skeleton3D", true, false):
		h.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	var d := 7.0
	cam.position = at + Vector3(0, 0, d if p < 6 else -d)
	cam.rotation.y = 0.0 if p < 6 else PI
	cam.set_frustum(H, Vector2(0, H / 2 - 1.6), d, 400)
	cam.make_current()
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/k%d.png" % p)
	get_tree().quit()
