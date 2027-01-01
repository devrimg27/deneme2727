extends "res://tests/garaj.gd"
## Telefon ve menüler oyuncuyu yerinden oynatmaz: sokakta ve tamircide her ekran açılır,
## her "Kapat / Geri / Çık" düğmesine ve telefonun geri tuşuna basılır, aynı yere dönülür.

const APPS := ["apps", "market", "msgs", "deals", "estate", "gallery", "bankapp", "road", "tools", "raceapp", "reviews", "hikaye", "zirve", "evrak", "hava", "hesap", "cokoyuncu", "store", "dava", "giyim", "kart", "friends", "fiyat", "sell", "buyers", "ad", "chat", "vin", "catalog"]
const OFF := ["Kapat", "Geri", "Telefonu kapat", "Çık", "Tamam", "İlana dön"]
var c: Dictionary
var other: Dictionary

func _off() -> Button:
	for b in m.foot.get_children() + m.body.find_children("*", "Button", true, false):
		if b is Button and b.text in OFF and not b.disabled:
			return b
	return null

func _open(id: String) -> void:
	match id:
		"fiyat": m.phone.open_price()
		"vin": m.phone.open_vin(other)
		"giyim": m.styler.open_wear()
		"ad", "chat": m.go(id, Game.s.market[0])
		"gallery":
			m.set_meta("gal_from", "apps")
			m.go(id)
		"sell", "buyers": m.go(id, other)
		_: m.go(id)

func _round(place: String, start: String, by_key: bool) -> void:
	for id in APPS:
		var p: Vector3 = m.outside.pos
		if id != "catalog":
			m.go("apps")
		_open(id)
		calm()
		await frames(2)
		var n := 0
		while m.screen != start and n < 7:
			var b := null if by_key else _off()
			if b:
				b.pressed.emit()
			else:
				m.back()
			calm()
			await frames(2)
			n += 1
		expect(m.screen == start and m.where == place and m.outside.pos.distance_to(p) < 0.5 and (place != "mech" or m.cur == c), "%s: %s %s ile kapanır, aynı yerde kalınır (%s, %s)" % [place, id, "geri tuşu" if by_key else "düğme", m.screen, m.where])
		if m.screen != start or m.where != place:
			return

func _ready() -> void:
	Game.autosave = false
	RenderingServer.render_loop_enabled = false
	Game.rng.seed = 5
	Game.new_game()
	Game.s.xp = Game.xp_for(30)
	Game.s.level_seen = 30
	Game.s.guide = 99
	Game.s.story = {"at": 99, "day": 0}
	Game.s.cash = 9000000
	Game.s.time = 660.0
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await frames(6)
	for i in 2:
		var k: Dictionary = Game.s.market[i + 1].duplicate(true)
		k.merge({"paid": 1000, "spent": 0, "listed": 0, "buyers": [], "fuel": 60.0}, true)
		k.defects = []
		k.known = []
		Game.s.garage.append(k)
	c = Game.s.garage[-2]
	other = Game.s.garage[-1]
	Game.list_car(other, 90000, true)
	# Sokakta, tamircinin kapısında
	m.outside.enter(m.outside.place_at("mechanic") + Vector3(0, 0, 1.4), PI)
	await frames(3)
	for k in [false, true]:
		await _round("out", "walk", k)
	m.keep_place()
	var at: Vector3 = m.outside.pos
	m.go("room")
	m.outside.reset()
	m.back_to_place()
	await frames(2)
	expect(m.screen == "walk" and m.outside.pos.distance_to(at) < 0.5, "sokakta kapanan oyun aynı yerden açılır")
	# Tamircide, liftte
	m.cur = c
	m.drive_to_mech()
	calm()
	await frames(3)
	for k in [false, true]:
		await _round("mech", "mechanic", k)
	m.keep_place()
	m.go("room")
	m.cur = {}
	m.back_to_place()
	await frames(2)
	expect(m.screen == "mechanic" and m.cur == c and m.where == "mech", "tamircide kapanan oyun tamircide açılır")
	expect(not Game.s.has("yer"), "yer bir kere kullanılır")
	# Tamircideyken evdeki arabanın alıcısını karşılar, tamirciye döner
	var b := {"name": "Kemal", "line": "", "max": 90000.0, "offer": 80000, "mood": 0, "seen": [], "here": true, "eta": Game.now()}
	other.buyers = [b]
	m.greet(other, b)
	await frames(2)
	m.visit.end()
	calm()
	await frames(2)
	expect(m.screen == "mechanic" and m.cur == c, "alıcıdan sonra tamirciye dönülür (%s)" % m.screen)
	# Yolda kapanırsa direksiyonda açılır
	m.leave_bay()
	calm()
	await frames(4)
	expect(m.screen == "drive", "tamirciden sürerek çıkılır")
	var d: Vector2 = m.drive.pos
	m.keep_place()
	m.go("room")
	m.back_to_place()
	calm()
	await frames(2)
	expect(m.screen == "drive" and m.drive.pos.distance_to(d) < 3.0 and int(m.cur.id) == int(c.id), "yolda kapanan oyun direksiyonda açılır")
	# Telefondan çağrılan çekici oyuncuyu taşımaz
	m.outside.get_out()
	await frames(2)
	at = m.outside.pos
	m.send_home(c)
	await frames(2)
	expect(m.screen == "walk" and not c.has("out") and m.outside.pos.distance_to(at) < 0.5, "çekici arabayı götürür, oyuncu yerinde kalır")
	print("YER TAMAM" if bad == 0 else "YER BOZUK %d" % bad)
	get_tree().quit(int(bad > 0))
