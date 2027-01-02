class_name Places
extends Node
## Mahalledeki işyerleri: yedek parçacı, banka, tamirci, ekspertiz, hurdacı; bir de alet dolabı ve seviye yolu.

var m: Node
var pick := ""
var amount := 0
var days := 14
var report := {}
var back_to := Callable()
var folk: Human
const BEIGE := Color("e6d9b8")

func head(t: String, right := "", c := Color.TRANSPARENT) -> void:
	var l: Label = m.label(t, 44, m.INK, true)
	if right == "":
		m.body.add_child(l)
		return
	m.body.add_child(m.row([l, m._right(m.label(right, 38, m.GREEN if c == Color.TRANSPARENT else c, true))]))

func note(t: String, c = null, s := 32) -> void:
	m.body.add_child(m.label(t, s, c if c != null else m.INK))

## Dükkânda duran esnaf.
func clerk(look: String, at: Vector3, turn: float) -> void:
	if is_instance_valid(folk):
		folk.queue_free()
	folk = Human.new().build(look)
	m.world.add_child(folk)
	folk.position = at
	folk.rotation.y = turn

## Esnaf sesli konuşur; ağzı söz bitene kadar oynar.
var chat_t := 0.0
func tell(s: String, who: String) -> void:
	chat_t = Konus.say(s, who, m.screen)
	folk.talking = 1.0

func step(dt: float) -> void:
	chat_t -= dt
	if is_instance_valid(folk):
		if chat_t <= 0:
			folk.talking = maxf(0, folk.talking - dt * 3)
		folk.step(dt)
	var cam: Camera3D = m.cam
	var to: Vector3 = Vector3(0, 1.65, 2.9)
	var at := Vector3(0, 1.25, -3)
	if m.screen == "scrap":
		to = Vector3(3.4, 1.75, 5.6)
		at = Vector3(1.2, 0.95, -0.6)
	elif m.screen == "bank":
		to = Vector3(0, 1.75, 1.7)
		at = Vector3(0, 1.45, -2.5)
	cam.fov = 52
	var x := Transform3D(Basis.IDENTITY, to).looking_at(at)
	cam.global_transform = cam.global_transform.interpolate_with(x, minf(1, dt * 5)) if cam.global_position.distance_to(to) < 6 else x
	m.frame(5.0)
	if m.screen == "parts" and items.has(pick):
		for k in items:
			items[k].rotation.y = lerp_angle(items[k].rotation.y, items[k].rotation.y + dt * 1.2 if k == pick else 0.0, 1.0 if k == pick else minf(1, dt * 5))

# --- Oto yedek parça ---
var items := {}

func parts() -> void:
	if m.world_kind != "shop":
		m.show_car({})
		m.set_world("shop")
		items = {}
		pick = ""
		var i := 0
		for id in Data.ITEMS:
			var n := Node3D.new()
			m.world.add_child(n)
			Shop.item(n, id)
			n.position = Vector3(-1.25 + (i % 3) * 0.76, 2.37 - (i / 3) * 0.78, -3.3)
			n.scale = Vector3.ONE * (0.75 if id in ["kriko", "anahtar", "tabanca"] else 1.1)
			items[id] = n
			i += 1
		clerk("bekir", Vector3(1.12, 0, -2.3), -0.25)
		tell("Hoş geldin usta! Ne lazımsa rafta var.", "bekir")
	m.pin_clear()
	for id in items:
		var q: Dictionary = Data.ITEMS[id]
		var own := Game.has(id) and not q.has("uses")
		m._pin("Sende var" if own else ("Seviye %d" % q.level if Game.level() < q.level else Data.money(q.price)), items[id].position + Vector3(0, -0.09, 0.4), Color("9fd0ae") if own else (Color("c9c6bb") if Game.level() < q.level else m.YELLOW), choose.bind(id))
	head("Oto Yedek Parça", Data.money(Game.s.cash))
	if pick == "":
		note("“Hoş geldin! Raftan ne lazımsa dokun, göstereyim.”")
	else:
		var q: Dictionary = Data.ITEMS[pick]
		var left := "  (elinde %d kullanım var)" % Game.s.tools[pick] if q.has("uses") and Game.has(pick) else ""
		var own := Game.has(pick) and not q.has("uses")
		var b: Button = m.button("Sende var" if own else ("Seviye %d olunca" % q.level if Game.level() < q.level else "Al: " + Data.money(q.price)), buy, m.GREEN, not own and Game.level() >= q.level)
		m.body.add_child(m.card([m.label(q.name + left, 38, m.INK, true), m.label(q.about, 32), b]))
	_spares()
	m.foot.add_child(m.button("Çık", leave, m.PETROL))
	m.tip("parts", "Yedek Parçacı", "Boya ölçüm cihazı, arıza cihazı, far kiti, yıkama pompası... Hepsi burada. Aletin olursa işi kendi garajında yaparsın, para cebinde kalır.")

func choose(id: String) -> void:
	pick = id
	m.play("click")
	m.draw_screen()

func buy() -> void:
	match Game.buy_item(pick):
		"ok":
			m.play("cash")
			m.toast(Data.ITEMS[pick].name + " senin oldu!")
		"cash":
			m.toast("Paran yetmiyor.")
		"have":
			m.toast("Bundan zaten var.")
	m.draw_screen()

## Arabalarına lazım olan sıfır parçalar. Çıkması hurdalıkta, arabanın üstünden sökülür.
func _spares() -> void:
	var any := false
	for c in Game.s.garage:
		for d in c.known:
			if not d in c.defects or not (Data.DEFECTS[d].has("job") or Data.DEFECTS[d].has("yard")) or c.get("parts", {}).has(d):
				continue
			if not any:
				any = true
				note("Arabalarına sıfır parça", m.INK, 36)
			var b: Button = m.button(Data.money(Game.part_cost(c, d, false)), func():
				if Game.buy_part(c, d, false):
					m.play("cash")
					m.toast("Parça %s bagajına kondu. Garajda takarsın." % Data.MODELS[c.model].name)
				else:
					m.toast("Paran yetmiyor.")
				m.draw_screen(), m.PETROL)
			_row(Data.DEFECTS[d].name, Data.MODELS[c.model].name, b)
	if any and Game.missing("lamp") != "":
		note("Far, tampon, balata ve lastiği tamir çantasıyla kendin takarsın. Motoru yalnız usta indirir.", m.MUTED, 28)

func _row(a: String, b: String, x: Button) -> void:
	x.size_flags_horizontal = Control.SIZE_FILL
	x.custom_minimum_size = Vector2(290, 88)
	m.body.add_child(m.card([m.row([m.phone._lines([m.label(a, 35, m.INK, true), m.label(b, 28, m.MUTED)]), x])]))

func leave() -> void:
	if back_to.is_valid():
		var cb := back_to
		back_to = Callable()
		cb.call()
	else:
		m.outside.enter()

# --- Banka ---
func bank() -> void:
	if m.world_kind != "bank":
		m.show_car({})
		m.set_world("bank")
		clerk("y3", Vector3(-0.62, 0, -2.35), 0.1)
		tell("Hoş geldiniz, buyurun. Size nasıl yardımcı olabilirim?", "y3")
		amount = 0
	head("Mahalle Bankası", Data.money(Game.s.cash))
	var l: Dictionary = Game.s.loan
	if not l.is_empty():
		var total: int = l.daily * l.days
		note("Kredin sürüyor. Her gece hesabından taksit çekilir.")
		var bar: ProgressBar = m._bar(m.GREEN, 24)
		bar.value = 1.0 - float(l.left) / maxf(total, 1)
		m.body.add_child(bar)
		_pair("Kalan borç", Data.money(l.left))
		_pair("Günlük taksit", Data.money(l.daily))
		if l.missed > 0:
			note("Ödenmeyen taksit: %d. Üçüncüde banka arabana el koyar!" % l.missed, m.RED)
		m.body.add_child(m.button("Hepsini bugün kapat: " + Data.money(Game.close_cost()), func():
			if Game.close_loan():
				m.play("cash")
				m.toast("Kredi kapandı, itibarın arttı.")
			else:
				m.toast("Paran yetmiyor.")
			m.draw_screen(), m.YELLOW))
	else:
		var top := Game.bank_limit()
		if amount <= 0 or amount > top:
			amount = Game._round(top * 0.6, 5000)
		note("Sana verebileceğimiz en çok kredi: %s. Seviyen ve itibarın arttıkça büyür." % Data.money(top))
		var big: Label = m.label("", 64, m.INK, true)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var cost: Label = m.label("", 32, m.MUTED)
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var upd := func(x):
			amount = int(x)
			big.text = Data.money(x)
			var daily := int(ceil(amount * (1 + Game.bank_rate(days)) / days))
			cost.text = "Günde %s, toplam %s" % [Data.money(daily), Data.money(daily * days)]
		var sl := HSlider.new()
		sl.min_value = 5000
		sl.max_value = maxi(10000, top)
		sl.step = 5000
		m._slider(sl)
		sl.value = amount
		sl.value_changed.connect(upd)
		upd.call(sl.value)
		m.body.add_child(big)
		m.body.add_child(sl)
		m.body.add_child(cost)
		var ds := []
		for d in [7, 14, 30]:
			var b: Button = m.button("%d gün\nfaiz %%%d" % [d, roundi(Game.bank_rate(d) * 100)], func():
				days = d
				m.draw_screen(), m.YELLOW if d == days else BEIGE)
			b.add_theme_font_size_override("font_size", 30)
			ds.append(b)
		m.body.add_child(m.row(ds, 10))
		m.foot.add_child(m.button("Krediyi çek", func():
			if Game.take_loan(amount, days):
				m.play("cash")
				tell("Krediniz hesabınızda. Taksitleri unutmayın lütfen.", "y3")
				m.toast("%s hesabında. Taksidi unutma!" % Data.money(amount), 3)
				m.draw_screen(), m.GREEN))
	m.foot.add_child(m.button("Çık", leave, m.PETROL))

func _pair(a: String, b: String, c = null) -> void:
	m.body.add_child(m.row([m.label(a, 33, m.MUTED), m._right(m.label(b, 38, c if c != null else m.INK, true))]))

# --- Tamirci ---
## İş bitene kadar saat ilerler; perde iner kalkar.
func work_time(mins: int, text: String, then: Callable) -> void:
	Game.tick(mins)
	m.curtain("%s\n%s" % [text, Game.clock(Game.s.time)], then)

## Seçilen işler, ustası ve kimin arabası olduğu.
var picked := []
var pick_of := -1
var offered := [] # daha önce listeye çıkan işler: yeni çıkan iş seçili gelir
var kalfa := false

func mechanic() -> void:
	var c: Dictionary = m.cur
	m.in_bay(c)
	head("Necati Usta", Data.money(Game.s.cash))
	note("%s   %d beygir" % [m.model_name(c), roundi(Game.power(c))], m.MUTED, 30)
	var got_ := Hurda.claim()
	if not got_.is_empty():
		m.toast("Rafındaki parça işe yarıyor: %s." % ", ".join(got_).to_lower(), 4)
	var all := Tamir.jobs(c)
	if pick_of != int(c.id):
		c.erase("takas")
		pick_of = int(c.id)
		picked = []
		offered = []
		kalfa = false
	picked = picked.filter(func(d): return d in all) + all.filter(func(d): return not d in offered and not d in picked)
	offered = all.duplicate()
	if c.has("takas"):
		picked = picked.filter(func(d): return not d in Hurda.P.motor.fix) + ["takas"]
	if not c.get("mastered", false):
		m.body.add_child(m.button("Lifte al, her yerine bak: " + Data.money(Game.CHECKUP), func():
			var got := Game.checkup(c)
			if got == ["para"]:
				m.toast("Paran yetmiyor.")
				return
			picked += got.filter(func(d): return d in Tamir.jobs(c))
			work_time(30, "Usta arabanın altına girdi", func():
				m.draw_screen()
				m.ask("Usta baktı", "Mekanikte gizli kusur yok, sağlam araba." if got.is_empty() else "Şunları buldum evlat: %s." % Game.names(got), [["Tamam", Callable()]])), m.YELLOW))
	if all.is_empty():
		note("Bilinen bir arıza yok." if c.get("mastered", false) else "Gözle görünen bir arıza yok. Emin olmak için lifte aldır.")
	elif picked.is_empty():
		note("Hiç iş seçmedin.", m.MUTED, 30)
	else:
		_offer(c)
	if not all.is_empty():
		note("Yapılacak işler: dokun, seç ya da çıkar", m.INK, 34)
	for d in all:
		if not (c.has("takas") and d in Hurda.P.motor.fix):
			_job(c, d)
	_service(c)
	_engines_in_hand(c)
	m.body.add_child(m.button("Modifiye: motor, egzoz, boya", func(): m.go("work"), m.GREEN))
	if Game.level() < 6:
		note("Oyun parasıyla alınan parçalar seviye 6'da açılmaya başlar.", m.MUTED, 28)
	m.foot.add_child(m.button("Arabayı al, çık", m.leave_bay, m.PETROL))
	if m.towed:
		m.foot.add_child(m.button("Çekici eve götürsün", m.leave_bay.bind(true), BEIGE))
	m.tip("mechanic", "Necati Usta", "Hoş geldin evlat! Yapılacak işleri seç, arabayı bana bırak. Küçük iş aynı gün biter, motor inerse iki gün sürer. Bitince ararım, gelir kapıdan alırsın.\n\nAcelen varsa ekspres yaparım ama pahalıdır.")

## Bekletmeden yapılan bakım: yağ, lastik, balata.
func _service(c: Dictionary) -> void:
	var b := Bakim.of(c)
	var todo: Array = Bakim.PARTS.keys().filter(func(k): return Bakim.can(c, k))
	if todo.is_empty():
		return
	note("Bakım: beklerken yapılır", m.INK, 34)
	for k in todo:
		_row(Bakim.PARTS[k].name, "Kalan ömrü %%%d, %s. Süre: %d dakika" % [roundi(b[k]), Bakim.word(b[k]).to_lower(), 20 if k == "yag" else 40], m.button("Yenile: " + Data.money(Bakim.cost(c, k)), func():
			if not Bakim.renew(c, k):
				m.toast("Paran yetmiyor.")
				return
			m.play("ratchet")
			work_time(20 if k == "yag" else 40, "Usta bakımını yapıyor", func():
				m.play("good")
				m.draw_screen()), m.YELLOW if b[k] <= Bakim.LOW else BEIGE))

## "Elimde motor var, bunu tak": hurdalıktan alınan motorlar ustada bekler, yalnız işçilik ödenir.
func _engines_in_hand(c: Dictionary) -> void:
	var list := Hurda.motors_for(c)
	if list.is_empty():
		var idle: Array = Game.s.raf.filter(func(q): return q.key == "motor" and not q.get("bad", false))
		if not idle.is_empty():
			note("Buradaki %s bu arabaya olmaz: %s." % [Hurda.raf_name(idle[0]), "üstünde başka motor takılı" if Game.engine(c) != "stok" else Hurda.fits(idle[0].model, c)], m.MUTED, 28)
		return
	note("Elimde motor var, bunu tak", m.INK, 34)
	for q in list:
		var on: bool = c.get("takas", {}) == q
		var x := c.duplicate()
		x["takas"] = q
		_row(Hurda.raf_name(q), "%d beygir, %s. %s   Süre: %s" % [Data.MODELS[q.model].hp, m.km(q), ("Tekliyordu, yorgun." if q.tired else "Dinledin, sağlam.") if q.heard else "Dinlemedin, usta da bilmiyor.", Tamir.long(["takas"])], m.button(("✓ " if on else "") + Data.money(Hurda.labour(x)), func():
			c.erase("takas")
			if not on:
				c["takas"] = q
				picked = picked.filter(func(d): return not d in Hurda.P.motor.fix)
			else:
				offered = offered.filter(func(d): return not d in Hurda.P.motor.fix)
			m.play("click")
			m.draw_screen(), m.GREEN if on else BEIGE))
		if Hurda.fits(q.model, c) == "uyar":
			note("Başka modelin motoru: takoz, tesisat ve egzoz bağlantısı değişir, o yüzden işçiliği fazla.", m.MUTED, 27)
	note("Eski motorun sana kalır, istersen Şeref'e satarsın.", m.MUTED, 27)

func _job(c: Dictionary, d: String) -> void:
	var on: bool = d in picked
	var q: Dictionary = Data.DEFECTS[d]
	var mine: bool = c.get("parts", {}).has(d)
	var b: Button = m.button(("✓ " if on else "") + Data.money(Tamir.cost(c, d)), func():
		if on:
			picked.erase(d)
		else:
			picked.append(d)
		m.play("click")
		m.draw_screen(), m.GREEN if on else BEIGE)
	var about := "Değere etkisi: -%s   Süre: %s" % [Data.money(roundf(Game.clean_value(c) * Game.loss(c, d) / 1000) * 1000), Tamir.long([d])]
	if mine:
		about = "%s parça elinde, usta yalnız işçilik alır.   Süre: %s" % ["Çıkma" if c.parts[d] == "used" else "Sıfır", Tamir.long([d])]
	_row(q.name, about, b)
	if q.has("yard") and not mine:
		note("Ucuzu: Hurdacı Şeref'te aynı modelden çıkması %s, taktırması %s." % [Data.money(Game.part_cost(c, d, true)), Data.money(Game.fit_cost(c, d))], m.MUTED, 27)

## Seçilen işlerin üç yolu: usta, kalfa, ekspres.
func _offer(c: Dictionary) -> void:
	var at := Tamir.finish_at(picked, Game.now())
	var who := []
	for k in [["Necati Usta\nişi sağlam", false], ["Kalfa Serkan\n%30 ucuz, riskli", true]]:
		var b: Button = m.button(k[0], func():
			kalfa = k[1]
			m.play("click")
			m.draw_screen(), m.YELLOW if kalfa == k[1] else BEIGE)
		b.add_theme_font_size_override("font_size", 29)
		who.append(b)
	var rows := [m.row(who, 10)]
	if kalfa:
		rows.append(m.label("Kalfanın işi bazen birkaç gün sonra geri teper.", 28, m.RED))
	var full := Tamir.full()
	rows.append(m.button("Bırak: %s\n%s hazır" % [Data.money(Tamir.price(c, picked, "kalfa" if kalfa else "normal")), Tamir.when(at)], _leave_it.bind(c), m.GREEN, not full))
	if full:
		rows.append(m.label("Ustaların hepsi dolu. Bir araba bitsin ya da atölyeyi büyüt.", 28, m.RED))
	rows.append(m.button("Ekspres: %s\nbekle, hemen bitsin" % Data.money(Tamir.price(c, picked, "ekspres")), _express.bind(c), m.RED))
	m.body.add_child(m.card(rows, Color("fff3cf")))

func _leave_it(c: Dictionary) -> void:
	var away: bool = m.towed
	match Tamir.drop(c, picked, kalfa):
		"para":
			m.toast("Paran yetmiyor.")
			return
		"dolu":
			m.toast("Ustaların hepsi dolu.")
			return
	m.play("cash")
	m.show_car({})
	m.towed = false
	m.cur = {}
	if m.town:
		m.town.city.skip = -1
	if away and m.tow_from == "in":
		m.go("room")
	else:
		m.outside.enter(m.outside.place_at("mechanic") + Vector3(0, 0, 1.4), PI)
	var say_ := "%s bende kalsın. %s gel, hazır olur. Bitince telefon ederim." % [Data.MODELS[c.model].name, _cap(Tamir.when(c.tamir.ready))]
	var bs := []
	if Tamir.loaner().is_empty():
		bs.append(["Emanet araba ver usta", func():
			Tamir.lend()
			if m.town:
				m.town.city.sync()
			m.toast("Beyaz Yörük tamirhanenin önünde, anahtarı üstünde. Çizersen parasını alır!", 4)])
	m.ask("Necati Usta", say_, bs + [["Sağ ol usta", Callable()]])
	Konus.say(say_, "necati", "usta")

func _cap(t: String) -> String:
	return Game.caps(t.left(1)) + t.substr(1)

func _express(c: Dictionary) -> void:
	var ds := picked.duplicate()
	var bad := Tamir.express(c, ds)
	if bad == ["para"]:
		m.toast("Paran yetmiyor.")
		return
	m.play("ratchet")
	m.forget(c)
	work_time([25, 45, 70][Tamir.weight(ds)], "Bütün ekip senin arabanda", func():
		m.play("bad" if not bad.is_empty() else "good")
		m.car_node.refresh(c)
		m.draw_screen()
		m.toast("Çıkma parça bozuk çıktı: %s. Yenisini almak lazım." % Game.names(bad) if not bad.is_empty() else ("Bitti! Ama tamponun rengi tutmuyor, boyatırsan belli olmaz." if "renk" in c.defects else "Bitti! Araban hazır."), 3.5))

## Yürüyerek gelince: içerideki arabalar, kalan süre, atölyeyi büyütme.
func workshop() -> void:
	head("Necati Usta Tamirhane", Data.money(Game.s.cash))
	var here: Array = Game.s.garage.filter(func(c): return c.has("tamir"))
	note("%d ustadan %d tanesi çalışıyor.   %s" % [Tamir.slots(), Tamir.busy().size(), Game.hours("mechanic")], m.MUTED, 29)
	for c in here:
		var t: Dictionary = c.tamir
		var rows := [m.row([m.phone.photo(c, Vector2(250, 160)), m.phone._lines([m.label(m.model_name(c), 36, m.INK, true), m.label(Game.names(t.jobs), 27, m.MUTED), m.label("Hazır! Kapının önünde." if t.done else _cap(Tamir.when(t.ready)) + " hazır", 32, m.GREEN if t.done else m.RED, true)])], 20)]
		if t.done:
			rows.append(m.button("Arabamı al, sür", func():
				m.outside.ride_from(c), m.GREEN))
		else:
			var bar: ProgressBar = m._bar(m.YELLOW, 20)
			bar.value = clampf(inverse_lerp(t.t0, t.ready, Game.now()), 0.02, 1.0)
			rows.append(bar)
			var fee := Tamir.rush_cost(c)
			rows.append(m.button("Acelem var, şimdi bitir: " + Data.money(fee), func():
				if not Tamir.rush(c, fee):
					m.toast("Paran yetmiyor.")
					return
				m.play("ratchet")
				m.forget(c)
				work_time(30, "Bütün ekip senin arabanda", func():
					m.play("good")
					m.town.city.sync()
					m.draw_screen()), BEIGE))
		m.body.add_child(m.card(rows))
	if here.is_empty():
		note("“Hoş geldin evlat! Arabanı getir de bir bakalım.”")
	var home: Array = Game.s.garage.filter(func(c): return not c.has("out"))
	if not home.is_empty():
		note("Garajdaki arabanı çekici getirsin", m.INK, 34)
	for c in home:
		_row(Data.MODELS[c.model].name, "%d bilinen kusur" % Tamir.jobs(c).size() if not Tamir.jobs(c).is_empty() else "Bakıma gelsin", m.button(Data.money(Game.tow_cost(c)), func():
			if Game.pay(Game.tow_cost(c), "yol"):
				m.tow_to_mech(c)
			else:
				m.toast("Paran yetmiyor."), m.PETROL))
	if Tamir.lv() < Tamir.UP.size():
		var q: Dictionary = Tamir.UP[Tamir.lv()]
		var why := Tamir.grow_block()
		m.body.add_child(m.card([m.label("Ustaya ortak ol: " + q.name, 36, m.INK, true), m.label(q.about, 29, m.MUTED), m.button("Seviye %d olunca" % q.level if why == "seviye" else "Büyüt: " + Data.money(q.price), func():
			if Tamir.grow():
				m.play("good")
				m.toast(q.name + " geldi!", 3)
				m.draw_screen()
			else:
				m.toast("Paran yetmiyor."), m.YELLOW, why != "seviye")], Color("fff3cf")))
	m.foot.add_child(m.button("Çık", func(): m.go("walk"), m.PETROL))

# --- Ekspertiz ---
## Rapor: üstten araba şeması, boyalı ve değişen yerler renkli.
func show_report(c: Dictionary, then: Callable) -> void:
	report = c
	back_to = then
	work_time(45, "Araba ekspertizde", func():
		m.play("good")
		m.go("report"))

func draw_report() -> void:
	var c := report
	m.set_world("town")
	head("Ekspertiz raporu", Game.clock(Game.s.time), m.MUTED)
	note("%s   %s   Şasi: %s" % [m.model_name(c), m.km(c), c.vin], m.MUTED, 28)
	var g := Scheme.new()
	g.custom_minimum_size = Vector2(0, 430)
	g.bad = c.defects.filter(func(d): return d in c.known)
	g.font = m.bold
	m.body.add_child(g)
	var rows := []
	for q in [["Kaporta ve boya", ["hood", "door", "dent", "rust", "bumper", "bumper_off", "renk", "lamp", "cam"]], ["Motor", ["oil", "gasket", "radiator", "olu"]], ["Vites ve yürüyen", ["gearbox", "brakes", "tires"]], ["Şase", ["chassis"]], ["Elektronik", ["electric", "km"]]]:
		var bad: Array = q[1].filter(func(d): return d in g.bad)
		rows.append(m.row([m.label(q[0], 32, m.INK, true), m._right(m.label("Sorunsuz" if bad.is_empty() else Game.names(bad), 30, m.GREEN if bad.is_empty() else m.RED, true))]))
	m.body.add_child(m.card(rows))
	note("Ağır hasar, haciz ve taksi kaydı burada çıkmaz; onlar için şasi sorgula.", m.MUTED, 28)
	m.foot.add_child(m.button("Tamam", leave, m.GREEN))

class Scheme extends Control:
	var bad := []
	var font: Font
	func _draw() -> void:
		var k := minf(size.x / 900.0, 1.0)
		var o := Vector2(size.x / 2 - 380 * k, 215)
		var ok := Color("cfe6d3")
		var red := Color("e2553d")
		var blue := Color("4f8fd8")
		var part := func(r: Rect2, c: Color, t: String):
			var b := StyleBoxFlat.new()
			b.bg_color = c
			b.set_corner_radius_all(18)
			b.set_border_width_all(4)
			b.border_color = Color("17262b")
			var q := Rect2(o + r.position * k, r.size * k)
			draw_style_box(b, q)
			draw_string(font, q.position + Vector2(0, q.size.y / 2 + 9), Dil.c(t), HORIZONTAL_ALIGNMENT_CENTER, q.size.x, 24, Color("17262b"))
		part.call(Rect2(0, -100, 60, 200), red if "bumper" in bad or "bumper_off" in bad else ok, "")
		part.call(Rect2(66, -100, 190, 200), blue if "hood" in bad else ok, "Boyalı" if "hood" in bad else "Kaput")
		part.call(Rect2(262, -88, 90, 176), red if "cam" in bad else Color("b9c9d2"), "Cam")
		part.call(Rect2(358, -80, 170, 160), ok, "Tavan")
		part.call(Rect2(534, -88, 70, 176), Color("b9c9d2"), "")
		part.call(Rect2(610, -100, 150, 200), ok, "Bagaj")
		var worn: bool = "tires" in bad or "brakes" in bad
		for s in [-1, 1]:
			var y: float = -196 if s < 0 else 106
			part.call(Rect2(66, y, 190, 90), red if "dent" in bad and s > 0 else ok, "Ezik" if "dent" in bad and s > 0 else "Çamurluk")
			part.call(Rect2(262, y, 160, 90), red if "door" in bad and s > 0 else ok, "Değişen" if "door" in bad and s > 0 else "Kapı")
			part.call(Rect2(428, y, 160, 90), ok, "Kapı")
			part.call(Rect2(594, y, 166, 90), ok, "Çamurluk")
			if "rust" in bad:
				draw_rect(Rect2(o + Vector2(262, y + (-8 if s < 0 else 90)) * k, Vector2(326, 9) * k), Color("8a4a1c"))
			for x in [160, 660]:
				draw_circle(o + Vector2(x, y + (8 if s < 0 else 82)) * k, 21 * k, red if worn else Color("2c3336"))
		if "chassis" in bad:
			draw_line(o + Vector2(80, 0) * k, o + Vector2(740, 0) * k, red, 10)

# --- Hurdacı ---
## Hurdalıkta bir hurdanın başına geçmek.
func look_wreck(q: Dictionary) -> void:
	if q.car == null:
		return
	m.world.yard.focus = q
	if q.car.lite:
		m.world.yard.body(q, false)
	var side: Vector3 = (m.outside.pos - q.pos).normalized()
	m.yaw = atan2(side.z, side.x)
	m.pitch = 0.5
	m.pinch = 1.0
	m.auto_turn = false
	m.go("hurda")

func _yard_open() -> bool:
	if Game.unlocked("scrap") and Game.open("scrap"):
		return true
	m.toast("Şeref ortada yok. %s." % Game.hours("scrap") if Game.unlocked("scrap") else "Şeref seni daha tanımıyor. Seviye %d olunca gel." % Data.PLACE_LEVEL.scrap, 3)
	return false

func leave_wreck() -> void:
	var q: Dictionary = m.world.yard.focus if m.world.yard else {}
	if not q.is_empty() and is_instance_valid(q.car):
		q.car.close_all()
	if m.world.yard:
		m.world.yard.focus = {}
	m.go("walk")

func wreck_sheet() -> void:
	var q: Dictionary = m.world.yard.focus
	var w: Dictionary = q.w
	var n: Car = q.car
	head(Data.MODELS[w.model].name, Data.money(Game.s.cash))
	m.foot.add_child(m.button("Geri", leave_wreck, m.PETROL))
	if q.whole:
		note("%s, %s. Pert kayıtlı, komple satılık." % [m.model_name(w), m.km(w)], m.MUTED, 30)
		note(Game.names(w.known.filter(func(d): return d != "heavy")), m.RED, 30)
		m.body.add_child(m.button("Al, çekici garaja götürsün: %s" % Data.money(w.ask), func():
			if _yard_open():
				_wreck(w), m.GREEN))
		return
	note("%s, %s, %s. Parçaya ya da listeye dokun." % [m.model_name(w), m.km(w), String(w.color).to_lower()], m.MUTED, 29)
	# Sana lazım olanlar üstte.
	var order: Array = Hurda.P.keys().filter(func(k): return _wants(w, k))
	for k in order + Hurda.P.keys().filter(func(k): return not k in order):
		var gone: bool = Hurda.sold(w, k)
		var own := [] if k == "motor" or gone else Hurda.need(w.model, k)
		var t := ""
		if gone:
			t = "Sökülmüş"
		elif not own.is_empty():
			t = "Sana lazım: %s" % Data.MODELS[own[0].model].name
		elif k == "motor":
			t = _motor_word(w)
		if not gone:
			_row(Hurda.P[k].name, t, m.button(Data.money(Hurda.price(w, k)), want_part.bind(k), m.GREEN if not own.is_empty() else BEIGE))
			if k in ["kaput", "tampon", "far", "cam", "kapi", "teker", "motor"]:
				m._pin(Hurda.P[k].name, n.chassis.to_global(Hurda.anchor(n, k)), m.GREEN if not own.is_empty() else m.YELLOW, want_part.bind(k))
		elif k in ["motor", "kaput", "kapi", "tampon"]:
			note("%s sökülmüş." % Hurda.P[k].name, m.MUTED, 27)
	m.tip("hurda", "Hurdacı Şeref", "Gez, bak, beğendiğin hurdanın üstünden parçanı seç. Kaporta parçası gözle görülür ama motor aldatır: almadan önce akü bağlayıp dinle!\n\nHurdalar her gün değişir, bugün gördüğün yarın gitmiş olabilir.")

func _wants(w: Dictionary, k: String) -> bool:
	return k != "motor" and not Hurda.sold(w, k) and not Hurda.need(w.model, k).is_empty()

func _motor_word(w: Dictionary) -> String:
	if not w.motor.heard:
		return "%s, sesi dinlenmedi" % m.km(w.motor)
	return "Basmıyor, yatak sarmış" if w.motor.dead else ("Tekliyor, yorgun motor" if w.motor.tired else "Dinledin: tıkır tıkır çalışıyor")

## Arabanın üstüne dokununca hangi parçaya denk geldiyse o sorulur.
func tap_wreck(p: Vector2) -> void:
	var q: Dictionary = m.world.yard.focus
	if q.is_empty() or q.whole or q.car == null:
		return
	m.car_node = q.car
	q.car.solid()
	await get_tree().physics_frame
	if m.screen != "hurda" or not is_instance_valid(q.car):
		return
	var h: Dictionary = m.pick(p)
	m.car_node = null
	if h.is_empty():
		return
	var k := Hurda.part_of(q.car, h)
	if k == "kaput" and Hurda.sold(q.w, k):
		k = "motor"
	if Hurda.sold(q.w, k):
		m.toast("%s sökülmüş, yerinde yok." % Hurda.P[k].name)
	else:
		want_part(k)

func want_part(k: String) -> void:
	if not _yard_open():
		return
	var q: Dictionary = m.world.yard.focus
	var w: Dictionary = q.w
	m.play("click")
	if k == "motor":
		_want_motor(q)
		return
	var own := Hurda.need(w.model, k)
	var model: String = Data.MODELS[w.model].name
	var t := ""
	if own.is_empty():
		t = "Arabalarından hiçbirinin şu an buna ihtiyacı yok. Alırsan rafında bekler; %s lazım olunca takılır." % ("aynı boy bir arabaya" if k == "teker" else "bir %s" % model)
	else:
		t = "%s arabana uyar. Parça bagajına konur." % Data.MODELS[own[0].model].name
		if k in ["tampon", "kaput", "kapi"] and w.color != own[0].color:
			t += " Rengi %s, seninkine uymaz%s." % [String(w.color).to_lower(), "; sonra boyatırsın" if k == "tampon" else ", usta takarken boyar"]
	if k in ["vites", "fren", "teker", "beyin"]:
		t += "\n\nİçi görünmez: çıkma mekanik parçanın dörtte biri bozuk çıkar."
	m.ask("%s %s" % [model, Hurda.P[k].name.to_lower()], t, [["Sök, al: %s" % Data.money(Hurda.price(w, k)), func():
		_taken(Hurda.buy(w, k), q, k, "%s %s." % [Hurda.P[k].name, "bagajında, garajda ya da ustada takılır" if not own.is_empty() else "rafında"])], ["Kalsın", Callable()]])

func _taken(r: String, q: Dictionary, k: String, t: String) -> void:
	if r == "ok":
		_took(q, k, t)
	elif r == "cash":
		m.toast("Paran yetmiyor.")

func _took(q: Dictionary, k: String, t: String) -> void:
	m.play("cash")
	work_time(Hurda.P[k].mins, "%s sökülüyor" % Hurda.P[k].name, func():
		m.play("clunk")
		m.world.yard.body(q, false)
		m.draw_screen()
		m.toast(t, 4))

func _want_motor(q: Dictionary) -> void:
	var w: Dictionary = q.w
	q.car.open_hood(true)
	var model: String = Data.MODELS[w.model].name
	var rows := []
	for c in Game.s.garage:
		if c.has("emanet"):
			continue
		var f := Hurda.fits(w.model, c)
		rows.append("%s: %s" % [Data.MODELS[c.model].name, "aynı motor, direkt takılır" if f == "ayni" else ("uyar, takoz ve tesisat değişir, işçiliği fazla" if f == "uyar" else f)])
	var t := "%d beygir, %s. %s.\n\n" % [Data.MODELS[w.model].hp, m.km(w.motor), _motor_word(w) if w.motor.heard else "Dinlemeden alırsan yorgun çıkabilir"]
	t += "\n".join(rows.slice(0, 5)) if not rows.is_empty() else "Takacak araban yok, rafında bekler."
	var free := Hurda.truck()
	t += "\n\nMotor ağırdır, bagaja girmez. " + ("Kamyonetin kapıda, kasasına atıp ustaya bırakırsın." if free else "Çekici %s'ye Necati Usta'ya götürür." % Data.money(Hurda.TOW))
	var bs := [["Al: %s" % Data.money(Hurda.motor_price(w.model) + (0 if free else Hurda.TOW)), func():
		_taken(Hurda.buy_motor(w), q, "motor", "%s motoru Necati Usta'da. Arabanı götür, “elimde motor var” de." % model)]]
	if not w.motor.heard:
		bs.append(["Akü bağla, dinle", func():
			w.motor.heard = true
			Game.tick(10)
			Game.commit()
			if w.motor.dead:
				m.play("bad")
			else:
				m.voice.bench(w.model, w.motor.tired)
			m.draw_screen()
			m.toast("Marş basıyor ama motor dönmüyor, yatak sarmış." if w.motor.dead else ("Tekliyor, devri oynuyor: yorgun motor bu!" if w.motor.tired else "Düzgün çalışıyor, sesi temiz."), 5)])
	bs.append(["Kalsın", Callable()])
	m.ask("%s motoru" % model, t, bs)

## Aradığın model: geldiyse nerede olduğu, gelmediyse "gelince ara".
func _wanted() -> void:
	var seen := {}
	for c in Game.s.garage:
		if seen.has(c.model) or c.has("emanet"):
			continue
		seen[c.model] = true
		var n: String = Data.MODELS[c.model].name
		var w := Hurda.donor(c.model)
		if not w.is_empty():
			var ks: Array = Hurda.P.keys().filter(func(k): return _wants(w, k))
			_row("Bahçede %s var" % n, "Sana lazım: " + ", ".join(ks.map(func(k): return Hurda.P[k].name.to_lower())) if not ks.is_empty() else "Başına git, parçasını seç", m.button("Göster", func():
				_point(w.id)
				m.outside.enter(), m.GREEN))
		elif c.model in Game.s.ister:
			_row("%s bekleniyor" % n, "Gelince Şeref arayacak", m.button("Vazgeç", func():
				Game.s.ister.erase(c.model)
				m.draw_screen(), BEIGE))
		else:
			_row("Bugün %s yok" % n, "Yarın yine bak ya da haber bırak", m.button("Gelince ara", func():
				Game.s.ister.append(c.model)
				Game.commit()
				m.draw_screen(), m.YELLOW))

func _point(id: int) -> void:
	var i := 2
	for w in Hurda.cars():
		if int(w.id) == id and i < Hurda.SLOTS.size():
			m.outside.set_goal(Hurda.AT + Vector3(Hurda.SLOTS[i][0], 0, Hurda.SLOTS[i][1]), Data.MODELS[w.model].name)
		i += 1

## Elindeki çıkma parçalar: Şeref geri alır.
func _shelf() -> void:
	Hurda.claim()
	if Game.s.raf.is_empty():
		return
	note("Elindeki çıkma parçalar", m.INK, 36)
	for q in Game.s.raf:
		_row(Hurda.raf_name(q), ("Necati Usta'da duruyor" if not q.get("bad", false) else "Eski motorun, bozuk") if q.key == "motor" else "Rafında duruyor", m.button("Sat: " + Data.money(Hurda.raf_price(q)), func():
			Hurda.sell_part(q)
			m.play("cash")
			m.draw_screen(), BEIGE))

## Şeref'le araba pazarlığı.
func _bargain(c: Dictionary) -> void:
	var q := Hurda.offer(c)
	var far := Hurda.fetch(c)
	var good := Hurda.count(c)
	var fine: Array = good.slice(1).filter(func(r): return r[2]).map(func(r): return "%s +%s" % [r[0], Data.money(r[1])])
	var rows := [m.row([m.label(m.model_name(c), 36, m.INK, true), m._right(m.label(Data.money(q.price), 42, m.GREEN, true))]),
		m.label("%s: %s" % [good[0][0], Data.money(good[0][1])], 28, m.MUTED),
		m.label("Sağlam: " + ", ".join(fine) if not fine.is_empty() else "Sağlam parçası yok.", 28, m.MUTED)]
	if far > 0:
		rows.append(m.label("Araba burada değil: çekici için %s düşer. Kendin getirirsen düşmez." % Data.money(far), 28, m.RED))
	rows.append(m.row([m.button("Son fiyat" if q.done else "Biraz daha ver", func():
		if Hurda.ask_more(c):
			m.play("good")
			tell(["Haydi senin hatırın için biraz daha koydum.", "Yahu iliğimi kuruttun! Al şu fiyata."][mini(int(q.n) - 1, 1)], "y10")
		else:
			tell("Son sözüm bu. İster ver, ister verme.", "y10")
		m.draw_screen(), BEIGE, not q.done), m.button("Sat: %s" % Data.money(maxi(0, q.price - far)), func():
		m.ask("Emin misin?", "%s hurdalıkta kalacak, bir daha geri gelmez. Birkaç gün bahçede durur, sonra preslenir." % m.model_name(c), [["Kalsın", Callable()], ["Sat", func():
			Hurda.sell(c)
			if m.cur == c:
				m.cur = {}
			if m.outside.city():
				m.outside.city().sync()
			m.play("cash")
			tell("Hayrını gör!", "y10")
			m.draw_screen()]]), m.RED)], 14))
	m.body.add_child(m.card(rows))

func scrap() -> void:
	if m.world_kind != "scrap":
		m.show_car({})
		m.set_world("scrap")
		clerk("y10", Vector3(-1.5, 0, 1.7), 0.7)
		wreck = null
	_wreck_out()
	head("Hurdacı Şeref", Data.money(Game.s.cash))
	note("“Kilosuna bakarım ben! Pert arabam da var, çıkma parçam da.”   %s" % Game.hours("scrap"), m.MUTED, 30)
	if Game.s.wrecks.is_empty():
		note("Bugünlük pert araba kalmadı.")
	for c in Game.s.wrecks:
		m.body.add_child(m.card([m.row([m.phone.photo(c, Vector2(300, 192)), m.phone._lines([m.label(m.model_name(c), 38, m.INK, true), m.label("Pert kayıtlı. " + Game.names(c.known.filter(func(d): return d != "heavy")), 27, m.RED), m.label(Data.money(c.ask), 42, m.INK, true)])], 22),
			m.button("Al, çekici garaja götürsün: %s" % Data.money(c.ask), _wreck.bind(c), m.PETROL)]))
	_wanted()
	_shelf()
	var home: Array = Game.s.garage.filter(Hurda.can_sell)
	if not home.is_empty():
		note("Arabanı Şeref'e sat", m.INK, 36)
		note("Galericiden de alıcıdan da az verir ama her hâliyle alır. Sağlam parçası çok olana fazla öder.", m.MUTED, 28)
	for c in home:
		_bargain(c)
	m.foot.add_child(m.button("Çık", leave, m.PETROL))

## Ortada bugünün ilk pert arabası, o satılınca sıradaki durur; hiç yoksa parça sökülen araba.
var wreck: Car
var wreck_id := -1
func _wreck_out() -> void:
	var c: Dictionary = Game.s.wrecks[0] if not Game.s.wrecks.is_empty() else {}
	if c.is_empty() and not m.cur.is_empty() and Game.yard_has(m.cur.model):
		c = Game.donor(m.cur)
	var id: int = c.get("id", -1) if not c.is_empty() else -1
	if is_instance_valid(wreck) and id == wreck_id:
		return
	if is_instance_valid(wreck):
		wreck.queue_free()
	wreck = null
	wreck_id = id
	if not c.is_empty():
		wreck = Car.new().build(c)
		m.world.add_child(wreck)
		wreck.refresh(c)
		wreck.position = Vector3(0.6, 0, -0.9)
		wreck.rotation.y = -0.5

func _wreck(c: Dictionary) -> void:
	match Game.buy_wreck(c):
		"ok":
			m.play("cash")
			if m.screen == "hurda":
				leave_wreck()
			else:
				m.draw_screen()
			m.toast("%s garajında. Epey işi var!" % m.model_name(c), 3)
		"full":
			m.toast("Garaj dolu.")
		"cash":
			m.toast("Paran yetmiyor.")

# --- Alet dolabı ---
func tools() -> void:
	head("Aletlerin", "%d/%d" % [Data.ITEMS.keys().filter(func(k): return Game.has(k)).size(), Data.ITEMS.size()])
	for id in Data.ITEMS:
		var q: Dictionary = Data.ITEMS[id]
		var on := Game.has(id)
		var t: String = ("Var" if not q.has("uses") else "%d kullanım" % Game.s.tools[id]) if on else ("Seviye %d" % q.level if Game.level() < q.level else Data.money(q.price))
		m.body.add_child(m.card([m.row([m.phone._lines([m.label(q.name, 35, m.INK if on else m.MUTED, true), m.label(q.about, 28, m.MUTED)]), _tag(t, m.GREEN if on else m.MUTED)])], Color("fffdf7") if on else Color("efe6d2")))
	note("Eksikleri oto yedek parçacıdan alırsın, yerini haritada görürsün.", m.MUTED, 29)
	# Garajdaki dolaptan açıldıysa garaja, telefondan açıldıysa telefona döner.
	if m.prev == "room":
		m.foot.add_child(m.button("Kapat", m.home, m.PETROL))
	else:
		m.foot.add_child(m.button("Geri", func(): m.go("apps"), m.PETROL))

func _tag(t: String, c: Color) -> Label:
	var l: Label = m._right(m.label(t, 30, c, true))
	l.size_flags_stretch_ratio = 0.42
	return l

# --- Seviye yolu ---
func road() -> void:
	var lv := Game.level()
	head("Seviye %d: %s" % [lv, Game.rank()], "İtibar %d" % Game.s.rep)
	var bar: ProgressBar = m._bar(m.YELLOW, 24)
	bar.value = Game.level_progress()
	m.body.add_child(bar)
	if lv < Data.MAX_LEVEL:
		note("Sonraki seviyeye %d puan. Araba al, topla, sat, yarış kazan." % (Game.xp_for(lv + 1) - Game.s.xp), m.MUTED, 29)
	for l in range(lv, Data.MAX_LEVEL + 1) + range(1, lv):
		if l == 1 and lv > 1:
			head("Geçtiğin seviyeler")
		var open: bool = l <= lv
		var rows := [m.label("Seviye %d" % l + ("   açık" if open else ""), 34, m.GREEN if open else (m.RED if l == lv + 1 else m.MUTED), true)]
		for u in Game.unlocks(l):
			rows.append(m.label("• " + u[1], 30, m.INK if l <= lv + 1 else m.MUTED))
		m.body.add_child(m.card(rows, Color("e3f0de") if open else (Color("fff3cf") if l == lv + 1 else Color("efe6d2"))))
	m.foot.add_child(m.button("Geri", func(): m.go("apps"), m.PETROL))
