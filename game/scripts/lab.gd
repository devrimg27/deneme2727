class_name Lab
extends Node
## Gerçek telefon denemesi (Firebase Test Lab): oyun kendi kendine ölçüm yapar, araba sürer, sonucu kayda "LAB" satırlarıyla yazar, kapanır.
## Yalnız "lab" özelliğiyle çıkan deneme paketinde ya da LAB=1 ortamında çalışır; oyunculara giden pakette hiç açılmaz.

var m: Node

static func wanted() -> bool:
	return OS.has_feature("lab") or OS.get_environment("LAB") != ""

func say(s: String) -> void:
	for l in s.split("\n"):
		print("LAB|", l)

## Bu kadar saniye boyunca kare sürelerini toplar: ortalama hız, en kötü yüzde birin hızı, en uzun takılma.
func watch(what: String, secs: float) -> void:
	var all := PackedFloat32Array()
	var from := Time.get_ticks_usec()
	var last := from
	while last - from < secs * 1e6:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		all.append((now - last) / 1000.0)
		last = now
	all.sort()
	var late := 0.0 # 100 ms'yi aşan karelerde giden toplam süre
	for q in all:
		late += q if q > 100 else 0.0
	var worst := all[int(all.size() * 0.99)]
	say("%s: ortalama %.1f kare/sn, kötü an %.1f kare/sn, en uzun takılma %.0f ms, takılmaların toplamı %.0f ms, kademe %d" % [what, all.size() / secs, 1000.0 / maxf(worst, 0.1), all[-1], late, m.level + 1])

func run(main: Node) -> void:
	m = main
	var quick := 0.02 if OS.get_environment("LAB") != "" else 1.0
	get_viewport().gui_disable_input = true # deneme aracının rastgele dokunuşları ölçümü bozmasın
	var win := DisplayServer.window_get_size()
	say("Telefon: %s, Android %s, bellek %.1f GB, ekran %dx%d, kart %s" % [OS.get_model_name(), OS.get_version(), Kit.memory()[0] if OS.has_feature("mobile") else 16.0, win.x, win.y, RenderingServer.get_video_adapter_name()])
	say("Açılış: %.1f sn, seçilen kademe %d" % [Time.get_ticks_msec() / 1000.0, m.level + 1])
	say("Açılışın bölümleri (ms): %s" % str(m.boot_at))
	m.modal.visible = false
	Game.s.tips = ["welcome", "drive", "smoke", "walk"]
	var o := Olcum.run(m, 2) # telefon ısınmadan: eski ve yeni ayar dönüşümlü
	o.quick = 0.7 * quick
	while is_instance_valid(o):
		await get_tree().process_frame
	say(Olcum.last)
	m.modal.visible = false
	await watch("Garaj", 8 * quick)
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
	o = Olcum.run(m)
	o.quick = 0.7 * quick
	while is_instance_valid(o):
		await get_tree().process_frame
	say(Olcum.last)
	say("BITTI")
	await get_tree().create_timer(2.0 * quick).timeout
	get_tree().quit()
