class_name Lab
extends Node
## Gerçek telefon denemesi (Firebase Test Lab): oyun kendi kendine ölçüm yapar, araba sürer, sonucu kayda "LAB" satırlarıyla yazar, kapanır.
## Yalnız "lab" özelliğiyle çıkan deneme paketinde ya da LAB=1 ortamında çalışır; oyunculara giden pakette hiç açılmaz.

var m: Node

static func wanted() -> bool:
	return OS.has_feature("lab") or OS.get_environment("LAB") != ""

## Sanal telefonda oyun açılmaz, yalnız kapanma kaydı denenir: ilk açılışta oyun bilerek düşer, ikincide Android'in yazdığı sebep okunur.
static func sanal() -> bool:
	var model := OS.get_model_name().to_lower()
	if OS.get_name() != "Android" or not ("sdk" in model or "emulator" in model or "phone" in model or "cuttlefish" in model):
		return false
	print("LAB|Sanal telefon: %s, Android %s" % [OS.get_model_name(), OS.get_version()])
	print("LAB|Kapanma kaydı: [%s]" % Kit.last_end())
	if not FileAccess.file_exists("user://dustu"):
		FileAccess.open("user://dustu", FileAccess.WRITE).store_string("1")
		OS.crash("deneme: kapanma kaydı")
	print("LAB|BITTI")
	return true

func say(s: String) -> void:
	for l in s.split("\n"):
		print("LAB|", l)

## Bu kadar saniye boyunca kare sürelerini toplar: ortalama hız, en kötü yüzde birin hızı, en uzun takılma.
func watch(what: String, secs: float) -> void:
	var all := PackedFloat32Array()
	var from := Time.get_ticks_usec()
	var last := from
	_tap()
	while last - from < secs * 1e6:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		all.append((now - last) / 1000.0)
		if now - last > 120000:
			_late(what, last, now, last - from)
		last = now
	all.sort()
	var late := 0.0 # 100 ms'yi aşan karelerde giden toplam süre
	for q in all:
		late += q if q > 100 else 0.0
	var worst := all[int(all.size() * 0.99)]
	say("%s: ortalama %.1f kare/sn, kötü an %.1f kare/sn, en uzun takılma %.0f ms, takılmaların toplamı %.0f ms, kademe %d" % [what, all.size() / secs, 1000.0 / maxf(worst, 0.1), all[-1], late, m.level + 1])

## Takılan kare: ne kadarı hesap, ne kadarı çizim; o karede sahneye ne girdi, neredeydik.
var post_at := 0
var fresh := {}
func _tap() -> void:
	if post_at:
		return
	post_at = Time.get_ticks_usec()
	RenderingServer.frame_pre_draw.connect(func(): draw_at = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func():
		post_at = Time.get_ticks_usec()
		draw_us += post_at - draw_at)
	get_tree().node_added.connect(func(n: Node):
		var k: String = n.get_script().resource_path.get_file() if n.get_script() else n.get_class()
		fresh[k] = fresh.get(k, 0) + 1)

func _late(what: String, from: int, now: int, at: int) -> void:
	# process_frame karenin başında gelir: hesap = çizime kadar, çizim = çizimin kendisi, kalan = ekrana verme ve bekleme
	say("  takılma (%s, %.1f. sn): %d ms = hesap %d + çizim %d + kalan %d, yer %s, hız %.0f, giren %s" % [what, at / 1e6, (now - from) / 1000, (draw_at - from) / 1000, (post_at - draw_at) / 1000, (now - post_at) / 1000, str(m.drive.pos.round()) if m.drive else "-", m.drive.kmh() if m.drive else 0.0, fresh])
	fresh = {}

var draw_at := 0
var draw_us := 0

## Kabinden bakış: araba durur, yükler tek tek kapatılır. Araya "hepsi" girer ki ısınma belli olsun.
func cabin(c: Dictionary, quick: float) -> void:
	m.ctl.auto = true
	m.cabin = true
	_tap()
	fresh = {}
	var us := Time.get_ticks_usec()
	m.start_drive(c)
	say("Sürüşe geçiş: hazırlık %.0f ms" % ((Time.get_ticks_usec() - us) / 1000.0))
	for i in 5:
		us = Time.get_ticks_usec()
		await get_tree().process_frame
		say("Sürüşün %d. karesi: %.0f ms" % [i + 1, (Time.get_ticks_usec() - us) / 1000.0])
		if i == 0:
			_late("ilk kare", us, Time.get_ticks_usec(), 0)
	m.modal.visible = false
	m.pad.set_process(false)
	m.pad.gas = 0.0
	await watch("Kabin ısınma", 8 * quick)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Game.s.gfx = "sabit" # kademe kendiliğinden değişmesin
	m.quality(4)
	var car: Car = m.car_node
	# Aynı telefonda eskiyle yeni yan yana ölçülsün: arkayı eleyemeyen araba programları, tek tek çizilen düğmeler.
	var silen := func(on: bool):
		for q: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
			var s := q.material_override as ShaderMaterial
			if s and s.shader and (s.has_meta("yalin") or not on or not "_kabin" in s.shader.resource_path):
				var at := s.shader.resource_path.get_file().get_basename().trim_suffix("_kabin")
				if at in ["metal", "paint"]:
					if on:
						s.set_meta("yalin", true)
						s.shader = load("res://scripts/%s_kabin.gdshader" % at)
					elif s.has_meta("yalin"):
						s.remove_meta("yalin")
						s.shader = load("res://scripts/%s.gdshader" % at)
	var tek := func(on: bool):
		Tus.plain = on
		for b in m.ui.find_children("*", "Button", true, false):
			b.queue_redraw()
	# Telefon ısındıkça yavaşlar: yeni ile eski hep art arda ölçülür, sonunda ortalamalar karşılaştırılır.
	var steps := [["yeni", Callable(), Callable()],
		["eski", func(): silen.call(true); tek.call(true), func(): silen.call(false); tek.call(false)],
		["eski düğmeler", tek.bind(true), tek.bind(false)],
		["eski konsol", func(): car._konsol(false), func(): car._konsol(true)],
		["arayüz kapalı", func(): m.ui.visible = false, func(): m.ui.visible = true],
		["dışarıdan", func(): m.cabin = false, func(): m.cabin = true]]
	var sums := {}
	for tur in 6:
		for q in steps:
			if q[1].is_valid():
				q[1].call()
			await get_tree().create_timer(0.5 * quick).timeout
			var from := Time.get_ticks_usec()
			var n := 0
			draw_us = 0
			while Time.get_ticks_usec() - from < 1.6e6 * quick or n < 3:
				await get_tree().process_frame
				n += 1
			if tur > 0: # ilk turda programlar hazırlanır
				sums.get_or_add(q[0], []).append((Time.get_ticks_usec() - from) / 1000.0 / n)
			say("Kabin, %s: %.1f ms (çizim ve bekleme %.1f ms)" % [q[0], (Time.get_ticks_usec() - from) / 1000.0 / n, draw_us / 1000.0 / n])
			if q[2].is_valid():
				q[2].call()
	for k in sums:
		sums[k].sort()
		say("Ortanca, %s: %.1f ms" % [k, sums[k][sums[k].size() / 2]])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	Engine.max_fps = 30 if m.level == 4 else 60
	Game.s.gfx = "oto"

func run(main: Node) -> void:
	m = main
	var quick := 1.0 if OS.get_environment("LAB") == "" else maxf(0.02, float(OS.get_environment("LAB_HIZ")))
	get_viewport().gui_disable_input = true # deneme aracının rastgele dokunuşları ölçümü bozmasın
	var win := DisplayServer.window_get_size()
	say("Telefon: %s, Android %s, bellek %.1f GB, ekran %dx%d, kart %s" % [OS.get_model_name(), OS.get_version(), Kit.memory()[0] if OS.has_feature("mobile") else 16.0, win.x, win.y, RenderingServer.get_video_adapter_name()])
	say("Açılış: %.1f sn, seçilen kademe %d" % [Time.get_ticks_msec() / 1000.0, m.level + 1])
	say("Açılışın bölümleri (ms): %s" % str(m.boot_at))
	m.modal.visible = false
	Game.s.tips = ["welcome", "drive", "smoke", "walk"]
	var c := {"id": 900, "model": "sahin", "color": "Beyaz", "defects": [], "known": [], "plate": "34 LAB 34", "fuel": 60.0, "km": 84210, "paid": 1, "spent": 1, "listed": 0, "bay": 0, "buyers": [], "year": 1998}
	Game.s.garage = [c]
	for inside in [true, false]:
		m.ctl.auto = true
		m.cabin = inside
		m.start_drive(c)
		m.modal.visible = false
		m.pad.set_process(false)
		m.pad.gas = 0.5
		await watch("Sürüş, içeriden" if inside else "Sürüş, dışarıdan", 25 * quick)
	await cabin(c, quick)
	# Kare sınırı sürerken değişince telefon takılıyor mu?
	for k in [60, 30]:
		Engine.max_fps = k
		await watch("Kare sınırı %d olurken" % k, 4 * quick)
	# Yeni doğu yakası: köprü ve test pisti
	for q in [["Köprü", [976.5, 150.0, -PI / 2]], ["Test pisti", [1080.0, 129.0, 0.0]]]:
		m.start_drive(c, q[1])
		m.modal.visible = false
		m.pad.set_process(false)
		m.pad.gas = 0.35
		await watch(q[0], 9 * quick)
	m.pad.gas = 0.0
	say("Bellek: %d MB, doku %d MB" % [OS.get_static_memory_usage() / 1000000, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1000000.0])
	m.go("garage")
	await get_tree().create_timer(1.0 * quick).timeout
	var o := Olcum.run(m)
	o.quick = 0.7 * quick
	while is_instance_valid(o):
		await get_tree().process_frame
	say(Olcum.last)
	say("Önceki kapanma: " + Kit.last_end())
	say("BITTI")
	await get_tree().create_timer(2.0 * quick).timeout
	get_tree().quit()
