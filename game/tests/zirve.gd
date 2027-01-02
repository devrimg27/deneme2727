extends Node
## Zirve'nin on iki adımı baştan sona: her adımın engeli, parası, beklemesi, haritası, sahnesi ve son tırmanış. SHOTS: klasör verilirse resim de çeker.
var bad := 0
var m
var out := OS.get_environment("SHOTS")

func expect(ok: bool, what: String) -> void:
	print("  tamam  " if ok else "HATA: ", what)
	bad += int(not ok)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func snap(n: String) -> void:
	if out == "":
		return
	# Çizim yalnız resim anında açık: --fixed-fps ister, GPU parçacığı olursa kaldırılmalı.
	RenderingServer.render_loop_enabled = true
	for i in 8:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/zirve_%s.png" % [out, n])
	RenderingServer.render_loop_enabled = false

func day(n: int, kar := 0.0) -> void:
	Game.s.day = n
	Hava.data().kar = kar

## Durağın yanında ayak basılır yer.
func _free(p: Vector3) -> Vector3:
	for i in 24:
		var q := p + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12) * (1.5 if i < 12 else 3.0)
		if not m.world.blocked(q, 0.3) and m.town.city.thing_at(q, 0.3).is_empty():
			return q
	return Vector3.ZERO

## Durağa git, düğmeyi gör, konuş.
func meet(n: String) -> bool:
	var p: Vector3 = Zirve.where(Zirve.step())
	var at := _free(p)
	m.town.city.sync()
	m.outside.enter(at, atan2(p.x - at.x, p.z - at.z))
	await frames(120)
	if Zirve.live() and Zirve.STEPS[Zirve.step()].look != "" and Zirve.step() != 6:
		expect(m.town.city.folk.any(func(x): return x.has("zirve") and x.man and x.pos.distance_to(p) < 4.0), "%s durağında biri bekler" % n)
	var h := Zirve.near(m.outside.pos)
	if h.is_empty():
		print(p, m.outside.pos)
		return false
	m.outside._context()
	await snap(n)
	m.outside.act_do.call()
	await frames(3)
	var open: bool = m.modal.visible
	await snap(n + "_soz")
	m.modal.visible = false
	return open

func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	RenderingServer.render_loop_enabled = out == ""
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await frames(3)
	m.modal.visible = false
	Game.s.tips = ["welcome", "drive", "smoke", "walk", "haggle"]
	Game.s.story.at = Story.CHAPTERS.size()
	Game.s.cash = 5000000
	Game.s.xp = Game.xp_for(9)
	m.outside.enter(Vector3(0, 0, 5), 0)
	await frames(5)
	var w: World = m.town
	w.doruk.bring()
	day(23)
	expect(not Zirve.live() and Zirve.stop().is_empty(), "seviye 34'ten önce başlamaz")
	expect(Zirve.near(Zirve.station()) == ["kap", {}] and await meet("erken"), "karakoldaki adam herkesle konuşur")
	expect(Zirve.step() == 0 and not Zirve.act(), "erken konuşmak ilerletmez")
	Game.s.xp = Game.xp_for(34)
	Game.s.level_seen = 34
	var news := []
	Zirve.morning(news)
	expect(news.size() == 1, "mektup gelir")
	for i in Zirve.STEPS.size():
		if Zirve.STEPS[i].at != "tas":
			expect(_free(Zirve.where(i)) != Vector3.ZERO, "%s ayak basılır yerde" % Zirve.STEPS[i].title)
	expect(await meet("0_davet") and Zirve.act() and Zirve.step() == 1, "1. davet")
	# Kar nöbeti
	expect(Zirve.block() != "" and not Zirve.act(), "nöbet bitmeden geçilmez")
	expect(Zirve.stuck().is_empty(), "yazın yolda kalan yok")
	var days := 0
	while int(Zirve.data().n) < Zirve.WATCH and days < 30:
		day(36 + days, 0.7)
		days += 1
		for q in Zirve.stuck():
			expect(Dag.val(q.pos) in [0, 3] and Dag.doruk(q.pos), "kalan yolda durur")
			if days == 1 and q.i == 0:
				Zirve.scene(w.city)
				m.outside.enter(q.pos + q.side * -5.0 + Vector3(3, 0, 0), atan2(q.side.x, q.side.z))
				await frames(40)
				await snap("1_kalan")
			Zirve.rescue(q.i)
	expect(days == 5, "nöbet en az beş karlı gün sürer (%d)" % days)
	expect(Zirve.act() and Zirve.step() == 2, "2. nöbet")
	# Tepedeki araba
	expect(Zirve.block() != "", "arabasız tepede iş yapılmaz")
	var c := Game.make_car("keci")
	c["out"] = [Zirve.shelter().x + 6, Zirve.shelter().z + 9, 0.0]
	Game.s.garage.append(c)
	w.city.sync()
	expect(await meet("2_tepe") and Zirve.act() and Zirve.step() == 3, "3. tepedeki araba")
	# Kayalar
	day(40, 0.5)
	expect(not Zirve.rocky() and not Zirve.act() and Zirve.stop().is_empty(), "kışın kaya kaldırılmaz")
	day(43)
	w.city.sync()
	expect(Hava.season() == 2 and w.doruk.heaps.size() == 3, "ilkbaharda üç yığın düşer")
	var hit: Vector3 = Zirve.rocks()[0][0]
	expect(w.city.thing_at(hit, 0.3).size() > 0, "kayaya çarpılır")
	var r := w.doruk.rd
	var lane := 0
	for q in Zirve.rocks():
		var i := Dag.at(q[0])
		var f := (r[i + 1] - r[i]).normalized()
		var s := Vector3(-f.z, 0, f.x)
		for side in [-2.0, 2.0]:
			var ok := true
			for k in range(-4, 5):
				ok = ok and w.city.thing_at(r[i] + s * side + f * k, 1.0).is_empty()
			lane += int(ok)
	expect(lane == 3, "her yığının yanından geçilir (%d)" % lane)
	for k in 3:
		expect(await meet("3_kaya%d" % k), "kayanın yanında düğme çıkar")
		expect(Zirve.act(), "yığın kalkar")
		w.city.sync()
		expect(w.doruk.heaps.size() == 2 - k, "kalan %d" % (2 - k))
	expect(Zirve.step() == 4, "4. yol açıldı")
	# Vinç, motor, şanzıman
	var cash: int = Game.s.cash
	expect(await meet("4_vinc") and Zirve.act() and Game.s.cash == cash - 450000, "5. vinç parası")
	expect(Zirve.waiting() == 3 and not Zirve.act() and Zirve.stop().is_empty() and Zirve.near(Zirve.where(5)).is_empty(), "vinç üç gün sürer")
	day(46)
	news = []
	Zirve.morning(news)
	expect(news.size() == 1, "vinç haberi")
	w.city.sync()
	expect(Zirve.wreck()[0] == Zirve.bay()[0], "araba karakolun önünde")
	expect(Dag.val(Zirve.bay()[0]) != 0, "asfaltın dışında durur")
	m.outside.enter(Zirve.station() + Vector3(0, 0, 7).rotated(Vector3.UP, DorukData.SHOP.z), DorukData.SHOP.z + PI)
	await frames(40)
	await snap("5_indi")
	expect(Zirve.act() and Zirve.step() == 6, "6. motor ısmarlandı")
	expect(Zirve.waiting() == 0 and Zirve.block() != "", "şanzıman için Dede'nin güveni gerek")
	Yayla.data().helped = Yayla.TRUST
	expect(await meet("6_dede") and Zirve.act() and Zirve.step() == 7, "7. şanzıman")
	expect(Zirve.waiting() == 21, "motor üç haftada gelir")
	day(67)
	expect(await meet("7_usta") and Zirve.act(), "8. motor takılıyor")
	expect(await meet("8_lastik") and Zirve.act() and Zirve.step() == 9, "9. lastikler beklerken alınır")
	expect(Zirve.waiting() == 10, "ikisi bitmeden boyanmaz")
	day(77)
	expect(await meet("9_boya") and Zirve.act("Yarış kırmızısı"), "10. boya")
	day(83)
	expect(Zirve.step() == 10 and not Zirve.act(), "karsız gün son tırmanış olmaz")
	day(93, 0.8)
	expect(await meet("10_son") and Zirve.act() and Zirve.step() == 10, "11. Zirve verilir")
	var z := Zirve.car()
	expect(z.color == "Yarış kırmızısı" and Game.gifted(z) and Game.earned(z) and not Game.put_away(z), "satılmaz, koleksiyona kalkmaz")
	expect(not Game.check_gifts() and z in Game.s.garage, "paket denetimi Zirve'yi almaz")
	w.city.sync()
	await frames(20)
	await snap("10_verildi")
	# Süre dolarsa yeniden denenir
	var late := ""
	for i in 300:
		late = Zirve.drive(z, Zirve.station(), 1.0)
		if late != "":
			break
	expect(late == "gec" and Zirve.step() == 10 and Zirve.left() < 0, "süre dolunca yarıda kalır")
	z.out = [0.0, 0.0, 0.0]
	z.defects = ["dirt"]
	expect(Zirve.act() and z.defects.is_empty() and absf(z.out[0] - Zirve.bay()[0].x) < 0.1 and Game.s.garage.filter(func(x): return x.model == "zirve").size() == 1, "yeniden denenir, araba bir tane kalır")
	await _climb(z)
	m.go("walk")
	m.modal.visible = false
	expect(Zirve.step() == 11 and await meet("11_anahtar") and Zirve.act() and Zirve.done(), "12. Zirve senin")
	expect(Zirve.stop().is_empty() and Zirve.near(Zirve.station()).size() == 2, "bitince karakol durur")
	m.go("zirve")
	await frames(3)
	await snap("telefon")
	var old: Dictionary = Game.s.duplicate(true)
	old.erase("zirve")
	Game.s = old
	expect(Zirve.step() == 0, "eski kayıt baştan başlar")
	print("ZİRVE TAMAM" if bad == 0 else "ZİRVE BOZUK %d" % bad)
	get_tree().quit(int(bad > 0))

## Karda, Zirve'nin kendisiyle: süre yeter mi?
func _climb(z: Dictionary) -> void:
	var all := _line(m.town.doruk.rd, Vector2(827.9, -184))
	var pts := all.slice(Dag.at(Zirve.station()) + 1)
	Zirve.data().merge({"day": Game.s.day, "done": [0, 1]}, true)
	m.start_drive(z, z.out)
	m.modal.visible = false
	m.pad.set_process(false)
	m.town.city.traffic.clear()
	m.ctl.tap("motor")
	await frames(120)
	m.drive.mode = 1
	var t := [0.0]
	var hits := []
	var got: bool = await follow(pts, 36.0, Zirve.LIMIT + 5, func():
		t[0] += 1.0 / 60
		if z.dents.size() > hits.size():
			hits.append([m.drive.pos.round(), roundi(m.drive.kmh())])
			print(hits, z.dents, m.town.city.around(m.car_node.position, 9.0).map(func(q): return [q.pos, q.get("c", {}).get("model", q.get("look", ""))]))
		if int(t[0] * 60) % 600 == 0:
			print("    %.0f sn %s %.0f km/s %d ezik %s" % [t[0], m.drive.pos.round(), m.drive.kmh(), z.dents.size(), m.modal.visible])
		if absf(t[0] - 60.0) < 0.01:
			snap("10_yolda")
		m.town.city.traffic.clear()
		return Zirve.step() == 11)
	expect(got and z.dents.is_empty(), "karda süresi içinde tepeye varılır: %.0f sn, yer %s, %d ezik" % [t[0], m.drive.pos.round(), z.dents.size()])
	m.modal.visible = false
	await snap("10_tepe")

func follow(pts: Array, speed: float, secs: float, stop: Callable) -> bool:
	var i := 0
	for f in int(secs * 60):
		var p := Vector2(m.drive.pos)
		while i < pts.size() - 1 and p.distance_to(pts[i]) < 9.0:
			i += 1
		var d := (pts[i] - p) as Vector2
		var err := wrapf(-d.angle() - m.drive.angle, -PI, PI)
		m.pad.steer = clampf(-err * 2.2, -1, 1)
		var want := speed * clampf(1.15 - absf(err) * 1.4, 0.35, 1.0)
		m.pad.gas = clampf((want - m.drive.kmh()) * 0.12, 0, 1)
		m.pad.brake = clampf((m.drive.kmh() - want - 6) * 0.06, 0, 0.8)
		await get_tree().process_frame
		if stop.call():
			return true
	return false

func _line(r: PackedVector3Array, from: Vector2) -> Array:
	var pts := [from]
	for i in range(2, r.size() - 4):
		var t := ((r[i + 1] - r[i]) * Vector3(1, 0, 1)).normalized()
		pts.append(Vector2(r[i].x - t.z * 1.9, r[i].z + t.x * 1.9))
	return pts
