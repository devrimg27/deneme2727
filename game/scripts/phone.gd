class_name Phone
extends Node
## Telefon: ilan sitesi, ilan sayfası, satıcıyla mesajlaşma ve şasi sorgu.

var m: Node
var tab := "al"
var order := 0
var typing := ""
var vin_from := "market"
const BEIGE := Color("e6d9b8")

func _app(title: String, sub: String) -> void:
	m.body.add_child(m.card([m.row([m.label(title, 44, m.CREAM, true), m._right(m.label(sub, 28, m.CREAM))])], Color("1f5a63")))

func photo(c: Dictionary, size: Vector2, ang := 0.0) -> TextureRect:
	var t := TextureRect.new()
	t.custom_minimum_size = size
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._thumb(c, t, ang)
	return t

func _lines(items: Array) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in items:
		v.add_child(i)
	return v

func street(c: Dictionary) -> String:
	return City.spot(c.spot).name

# --- Ana ekran ---
func apps() -> void:
	m.body.add_child(m.row([m.label(Game.clock(Game.s.time), 84, m.INK, true), m._right(m.label("%s\n%d. gün" % [Data.DAYS[Game.weekday()], Game.s.day], 34, m.MUTED))]))
	var n := Game.unread()
	var list := [["ilan", "İlanlar", Color("f5b81c"), func(): _tab("al")], ["satis", "Satışlarım", Color("2f7d4f"), func(): _tab("sat")], ["mesaj", "Mesajlar" + (" (%d)" % n if n > 0 else ""), Color("2f6fd0"), func(): m.go("msgs")],
		["defter", "Alım satım defteri", Color("2b3a40"), func(): m.go("deals")], ["garaj", "Garajım" + (" (kapalı)" if Game.shut() else ""), Color("a8452c"), func(): m.go("estate")],
		["galeri", "Galerim", Color("17262b"), func():
			m.set_meta("gal_from", "apps")
			m.go("gallery")],
		["harita", "Harita", Color("1f8a8f"), func(): m.harita.open()], ["banka", "Banka", Color("123a6b"), func(): m.go("bankapp")], ["yol", "Seviye yolu", Color("c4402c"), func(): m.go("road")],
		["alet", "Aletlerim", Color("7a4d2a"), func(): m.go("tools")], ["bayrak", "Yarışlar", Color("5b2a9c"), func(): m.go("raceapp")], ["ayar", "Ayarlar", Color("5a6468"), m.settings], ["fiyat", "Kaç Eder?", Color("0f8a5f"), open_price],
		["giysi", "Gardırop", Color("b0417c"), m.styler.open_wear], ["dunya", "Çok oyunculu", Color("3a1d6e"), func(): m.go("cokoyuncu")],
		["kitap", "Yadigâr", Color("8d1c22"), func(): m.go("hikaye")], ["dag", "Zirve", Color("2c5d7a"), func(): m.go("zirve")], ["ruhsat", "Evrak" + (" (!)" if Bakim.on() and Game.s.garage.any(func(c): return not c.get("emanet", false) and not Bakim.missing(c).is_empty()) else ""), Color("1b6b5a"), func(): m.go("evrak")], ["terazi", "Mahkeme" + (" (%d)" % Game.open_cases().size() if not Game.open_cases().is_empty() else ""), Color("4b3a5e"), func(): m.go("dava")],
		["h_" + Hava.now_kind(), "Hava %d°" % roundi(Hava.degrees()), Color("3f7fb0"), func(): m.go("hava")], ["mesaj", "Bize yaz", Color("c4402c"), Bildir.open.bind(m)]]
	m.body.add_child(m.gold("Mağaza: özel motorlar ve paketler", func():
		m.set_meta("store_from", "apps")
		m.go("store")))
	var open: Button = m.button("Aç", func(): m.go("reviews"), BEIGE)
	open.size_flags_horizontal = Control.SIZE_FILL
	open.custom_minimum_size = Vector2(170, 88)
	m.body.add_child(m.card([m.row([stars(Game.rating(), 44), _lines([m.label("Müşteri yorumları", 34, m.INK, true), m.label("%s puan, %d yorum" % [score(), Game.s.votes] if Game.s.votes > 0 else "Henüz yorum yok", 28, m.MUTED)]), open])]))
	if Bonds.love().met:
		var go: Button = m.button("Aç", func(): m.go("sevgili"), Color("f3cfd2"))
		go.size_flags_horizontal = Control.SIZE_FILL
		go.custom_minimum_size = Vector2(170, 88)
		m.body.add_child(m.card([m.row([_lines([m.label(Bonds.love().name, 34, m.INK, true), Social.meter(m, Bonds.love_title(), Bonds.love().pts)]), go])]))
	for i in range(0, list.size(), 3):
		var r := []
		for q in list.slice(i, i + 3):
			var b: Button = m.button("", q[3], q[2])
			b.custom_minimum_size = Vector2(0, 208)
			b.set_meta("tag", q[1])
			var g := Glyph.new()
			g.kind = q[0]
			g.badge = n if q[1].begins_with("Mesajlar") else (Game.open_cases().size() if q[0] == "terazi" else 0)
			g.font = m.bold
			g.mouse_filter = Control.MOUSE_FILTER_IGNORE
			g.set_anchors_preset(Control.PRESET_FULL_RECT)
			b.add_child(g)
			var l: Label = m.label(q[1], 28, m.INK, true)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var v := _lines([b, l])
			v.add_theme_constant_override("separation", 2)
			r.append(v)
		while r.size() < 3:
			var gap := Control.new()
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.append(gap)
		m.body.add_child(m.row(r, 18))
	m.foot.add_child(m.button("Telefonu kapat", m.home, m.PETROL))
	m.tip("market", "Necati Usta", "Her şey telefonda! İlanlara bak, beğendiğin satıcıya mesaj at, konumunu iste. Bir arabanın kaç para ettiğini kimse sana söylemez, benzer ilanlara bak, öğren. Kendi arabanı ilana koyunca da alıcılar gündüz sana yazar, geceleyin kimse yazmaz.")

## Yıldızlar: yarım puanlar yarım dolar.
class Stars extends Control:
	var n := 0.0
	func _draw() -> void:
		var r := size.y / 2
		for i in 5:
			var c := Vector2(r + i * size.y * 1.02, r)
			for q in [[1.0, Color("d8cdb4")], [clampf(n - i, 0, 1), Color("f0a81c")]]:
				if q[0] <= 0.05:
					continue
				if q[0] >= 1.0:
					draw_colored_polygon(_star(c, r), q[1])
				else:
					for t in Geometry2D.intersect_polygons(_star(c, r), PackedVector2Array([c + Vector2(-r, -r), c + Vector2(-r + 2 * r * q[0], -r), c + Vector2(-r + 2 * r * q[0], r), c + Vector2(-r, r)])):
						draw_colored_polygon(t, q[1])
	func _star(c: Vector2, r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k in 10:
			pts.append(c + Vector2.from_angle(-PI / 2 + k * PI / 5) * (r * (0.98 if k % 2 == 0 else 0.42)))
		return pts

func stars(n: float, h: float) -> Control:
	var x := Stars.new()
	x.n = n
	x.custom_minimum_size = Vector2(h * 5.1, h)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return x

func score() -> String:
	return ("%.1f" % Game.rating()).replace(".", ",")

# --- Mahkeme ---
## Evrak: arabaların muayenesi ve trafik sigortası.
func papers() -> void:
	_app("Evrak", "Muayene ve sigorta")
	if not Bakim.on():
		m.body.add_child(m.label("Seviye %d olunca polis muayene ve sigorta sormaya başlar. Şimdiden yaptırabilirsin." % Bakim.LEVEL, 30, m.MUTED))
	var any := false
	for c in Game.s.garage:
		if c.get("emanet", false):
			continue
		any = true
		var rows := [m.row([photo(c, Vector2(230, 148)), _lines([m.label(m.model_name(c), 36, m.INK, true), m.label("Muayene: " + Bakim.text(c, "muayene"), 29, m.GREEN if Bakim.valid(c, "muayene") else m.RED, true), m.label("Sigorta: " + Bakim.text(c, "sigorta"), 29, m.GREEN if Bakim.valid(c, "sigorta") else m.RED, true)])], 18)]
		if Bakim.left(c, "sigorta") < 10:
			rows.append(m.button("Sigorta yaptır, %d gün: %s" % [Bakim.INSURE_DAYS, Data.money(Bakim.premium(c))], func():
				if Bakim.insure(c):
					m.play("cash")
					m.toast("Sigorta yapıldı.")
				else:
					m.toast("Paran yetmiyor.")
				m.draw_screen(), m.YELLOW))
		if Bakim.left(c, "muayene") < 10:
			rows.append(m.label("Muayene için arabayı ekspertize sür: %s." % Data.money(Bakim.INSPECT), 28, m.MUTED))
		m.body.add_child(m.card(rows))
	if not any:
		m.body.add_child(m.label("Araban yok.", 34))
	m.foot.add_child(m.button("Geri", func(): m.go("apps"), m.PETROL))
	m.tip("evrak", "Necati Usta", "Her arabanın muayenesi ve sigortası olur evlat. Muayenesi bitik arabayı alıcı ucuza ister, polis de ceza yazar. Sigorta birine çarparsan tazminatın çoğunu öder, ama kaçarsan ödemez.")

const PARTS := ["Gece", "Sabah", "Öğlen", "Akşam"]
## Hava durumu: şimdi, yolun hâli, önümüzdeki üç gün. Uzak günün tahmini daha çok şaşar.
func weather() -> void:
	_app("Hava", "%s, %d. gün" % [Hava.SEASONS[Hava.season()], Game.s.day])
	var k := Hava.now_kind()
	var big := Glyph.new()
	big.kind = "h_" + k
	big.font = m.bold
	big.custom_minimum_size = Vector2(190, 150)
	var warn := Hava.warn()
	m.body.add_child(m.card([m.row([big, _lines([m.label("%d°" % roundi(Hava.degrees()), 84, m.INK, true), m.label(Hava.NAMES[k], 38, m.INK, true), m.label(warn if warn != "" else "Yollar kuru", 30, m.RED if warn != "" else m.GREEN, true)])], 24)]))
	for d in 4:
		var day := int(Game.s.day) + d
		var cells := []
		for p in 4:
			if d == 0 and p < Hava.part_at(Game.s.time):
				continue
			var f := Hava.forecast(day, p)
			var g := Glyph.new()
			g.kind = "h_" + f[2]
			g.font = m.bold
			g.custom_minimum_size = Vector2(0, 92)
			var a: Label = m.label(PARTS[p], 26, m.MUTED)
			var b: Label = m.label("%d°" % f[1], 34, m.INK, true)
			for l in [a, b]:
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cells.append(_lines([a, g, b]))
		if not cells.is_empty():
			m.body.add_child(m.card([m.label(["Bugün", "Yarın"][d] if d < 2 else Data.DAYS[(day - 1) % 7], 32, m.INK, true), m.row(cells, 8)]))
	m.body.add_child(m.label("Tahmindir, uzak günlerde şaşabilir.", 26, m.MUTED))
	m.foot.add_child(m.button("Geri", func(): m.go("apps"), m.PETROL))

func account() -> void:
	var c: Dictionary = m.cur
	if not Satici.cheated(c):
		m.go("market")
		return
	var q: Dictionary = c.from
	_app("Satıcıyla hesap", q.who)
	m.body.add_child(m.card([m.label(m.model_name(c), 38, m.INK, true), m.label("%d. gün %s ödedin." % [q.day, Data.money(q.price)], 30, m.MUTED),
		m.label("Sana söylemediği: " + Game.names(q.found), 32, m.RED, true), m.label("Zararın: %s" % Data.money(q.get("zarar", 0)), 32)]))
	if has_meta("sesi") and get_meta("sesi")[0] == c.id:
		_bubble(get_meta("sesi")[1], false)
	if not q.called:
		m.body.add_child(m.card([m.label("Telefon aç", 34, m.INK, true), m.label("Bir kere açar. Dürüst adam masrafını paylaşır. Başka gizli kusur var mı diye önce ustaya baktırmak iyi olur.", 29, m.MUTED), m.button("Ara, hesabını sor", func():
			var r := Satici.call_up(c)
			set_meta("sesi", [c.id, r.text])
			m.play("cash" if r.back > 0 else "bad")
			if r.back > 0:
				m.toast("%s geri gönderdi." % Data.money(r.back), 3)
			m.draw_screen(), m.YELLOW)]))
	elif q.has("iade"):
		m.body.add_child(m.label("%s geri aldın, hesap kapandı." % Data.money(q.iade), 32, m.GREEN, true))
	if Satici.can_sue(c):
		m.body.add_child(m.card([m.label("Dava aç", 34, m.INK, true), m.label(("Kusurunu mesajla sormuştun, yazışma elinde kanıt." if q.proof else "Almadan önce kusurunu mesajla sormamışsın, kanıtın zayıf.") + " Duruşma %d gün sonra." % Game.COURT_DAYS, 29, m.MUTED), m.button("Dava aç: %s masraf" % Data.money(Satici.SUE_FEE), func():
			if Satici.sue(c):
				m.play("good")
				m.go("dava")
			else:
				m.toast("Paran yetmiyor."), m.PETROL)]))
	if int(q.stars) == 0:
		var bs := []
		for n in [1, 2, 3, 4, 5]:
			bs.append(m.button(str(n), func():
				Satici.rate(c, n)
				m.play("click")
				m.toast("%d yıldız verdin." % n)
				m.draw_screen(), m.YELLOW))
		m.body.add_child(m.card([m.label("Satıcıya yıldız ver", 34, m.INK, true), m.row(bs, 8)]))
	m.foot.add_child(m.button("Geri", func(): m.go("market"), m.PETROL))

## Kaporayı alıp kaçanlar.
func _runaways() -> void:
	for q in Game.s.kacan:
		var rows := [m.row([m.label(q.who, 38, m.INK, true), m._right(m.label(Data.money(q.n), 40, m.GREEN if q.state == "yakalandi" else m.RED, true))]), m.label("%s için kaporanı alıp kaçtı, %d. gün." % [q.car, q.day], 29, m.MUTED)]
		if q.state == "":
			rows.append(m.button("Savcılığa şikâyet et", func():
				if Satici.report(q):
					m.play("good")
					m.toast("Dilekçen alındı. Birkaç güne haber gelir.", 3)
				m.draw_screen(), m.YELLOW))
		else:
			rows.append(m.label({"sikayet": "Şikâyetin inceleniyor.", "yakalandi": "Yakalandı, paran geri geldi.", "bulunamadi": "Bulunamadı, hesap sahteymiş."}[q.state], 30, m.GREEN if q.state == "yakalandi" else m.MUTED, true))
		m.body.add_child(m.card(rows, Color("fffdf7")))

func court() -> void:
	_app("Mahkeme", "%d açık dava" % Game.open_cases().size() if not Game.open_cases().is_empty() else "Açık dava yok")
	_runaways()
	if Game.s.cases.is_empty() and Game.s.kacan.is_empty():
		m.body.add_child(m.label("Kusuru bile bile saklarsan alıcı arabayı sonradan ekspertize sokabilir. Kusuru görürse dava açar, tazminat ister, puanın da düşer. Dürüst satana dava açılmaz.\n\nHaksız yere yayaya çarparsan da dava açılır: yaralanırsa tazminat, ölürse ailesine kan parası ödersin.", 34))
	for q in Game.s.cases:
		var live: bool = q.stage == "dava"
		var hit: bool = q.get("kind", "") == "yaya"
		var ours: bool = q.get("kind", "") == "satici" # davayı biz açtık
		var rows := [m.row([m.label(q.who, 38, m.INK, true), m._right(m.label(Data.money(q.claim if live else q.paid), 40, m.GREEN if ours else (m.RED if live or q.paid > 0 else m.GREEN), true))]),
			m.label("Davayı sen açtın: %s, %s ödemiştin" % [q.car, Data.money(q.price)], 29, m.MUTED) if ours else
			m.label("%s, %s satmıştın" % [q.car, Data.money(q.price)] if not hit else ("Trafik kazası: %d ile çarptın, %s" % [q.kmh, "kurtarılamadı" if q.dead else "yaralandı"]), 29, m.MUTED)]
		if not q.found.is_empty():
			rows.append(m.label(("Senden gizlediği: " if ours else "Ekspertiz raporu: ") + Game.names(q.found), 30))
		if live:
			rows.append(m.label("Duruşma %d. günde (%d gün kaldı). %s" % [q.day, q.day - Game.s.day, "Avukatın hazır." if q.side == "avukat" else ("Dosyan %s." % ("sağlam, yazışman var" if q.proof else "zayıf, avukat iyi gelir") if ours else "Şu an kendini savunacaksın, şansın az.")], 30, m.INK, true))
			var bs := [m.button(("Kan parasını öde: %s" if hit and q.dead else "Anlaş: %s öde") % Data.money(Game.settle_fee(q)), func():
				if Game.make_peace(q):
					m.play("cash")
					m.toast("Aile helallik verdi, dava düştü." if hit and q.dead else "Anlaştınız, dava düştü.")
				else:
					m.toast("Paran yetmiyor.")
				m.draw_screen(), m.YELLOW)] if not ours else []
			if q.side != "avukat":
				bs.append(m.button("Avukat tut: %s" % Data.money(Game.lawyer_fee(q)), func():
					if Game.hire_lawyer(q):
						m.play("cash")
						m.toast("Avukat dosyayı aldı. Kazanma şansın arttı.")
					else:
						m.toast("Paran yetmiyor.")
					m.draw_screen(), m.PETROL))
			if not bs.is_empty():
				rows.append(m.row(bs))
		elif ours:
			rows.append(m.label("Kazandın, tazminatın ödendi." if q.stage == "kazandi" else "Mahkeme davanı reddetti.", 30, m.GREEN if q.stage == "kazandi" else m.MUTED, true))
		else:
			rows.append(m.label({"kazandi": "Davayı kazandın. Avukat dışında bir şey ödemedin." if q.side == "avukat" else "Davayı kazandın.", "kayip": "Davayı kaybettin." if hit else "Davayı kaybettin. Son günlerde alıcılar sana daha az güveniyor.", "anlasma": "Mahkemeye gitmeden anlaştınız."}[q.stage], 30, m.GREEN if q.stage == "kazandi" else m.MUTED, true))
		m.body.add_child(m.card(rows, Color("fbe9e4") if live else Color("fffdf7")))
	m.foot.add_child(m.button("Geri", func(): m.go("apps"), m.PETROL))

# --- Yadigâr: büyük hikâyenin defteri ---
func saga() -> void:
	var at := int(Story.saga().at)
	_app("Yadigâr", "Dedenin arabası")
	var stop := Story.stop()
	if not stop.is_empty():
		var c: Dictionary = Story.SAGA[stop.i]
		m.body.add_child(m.card([m.label(c.title, 38, m.INK, true), m.label(c.call, 31), m.button("Yol tarifi", func(): m.harita.show_place("hikaye"), m.YELLOW)], Color("fff3cf")))
	elif at < Story.SAGA.size():
		var need: int = Story.SAGA[at].level
		m.body.add_child(m.label("Sıradaki haber %s." % ("ilk arabanı satınca gelecek" if Game.s.sold < 1 else ("seviye %d olunca gelecek" % need if Game.level() < need else "yarın gelecek")), 33, m.MUTED, true))
	var got := Story.parts()
	if not got.is_empty():
		m.body.add_child(m.card([m.label("Bulduğun parçalar", 32, m.INK, true), m.label("• " + "\n• ".join(got), 31)], Color("eef6ea")))
	var ally := Story.ally()
	if ally != "":
		m.body.add_child(m.card([m.label("Tayfun", 32, m.INK, true), m.label({"cirak": "Yanında çırak: bütün tamirler %10 ucuz.", "ortak": "Ortağın: onun müşterileri de geliyor, alıcılar %2 fazla veriyor."}[ally], 31)], Color("e6f0fb")))
	for i in range(at - 1, -1, -1):
		var c: Dictionary = Story.SAGA[i]
		var k := int(Story.saga().picks[i])
		m.body.add_child(m.card([m.label("%d. %s" % [i + 1, c.title], 36, m.INK, true), m.label(Story.text(i), 29), m.label("Sen: “%s”" % c.picks[k][0], 29, Color("2f6fd0"), true), m.label(c.picks[k][1], 29)]))
	m.foot.add_child(m.button("Geri", func(): m.go("apps"), m.PETROL))

## Zirve: dağdaki arabanın defteri.
func summit() -> void:
	_app("Zirve", "Doruk'un tepesindeki araba")
	var at := Zirve.step()
	if Game.level() < Zirve.OPEN:
		m.body.add_child(m.card([m.label("Dağın tepesinde bir araba", 38, m.INK, true), m.label("Doruk'un tepesinde, karın altında yıllardır bekleyen bir arazi arabası var. Satılık değil, parayla alınmıyor: kazanılıyor. Hikâyesi seviye %d olunca başlar. Şimdi seviye %d'desin." % [Zirve.OPEN, Game.level()], 31)], Color("e6f0fb")))
	elif Zirve.done():
		m.body.add_child(m.card([m.label("Zirve senin", 38, m.INK, true), m.label("On iki adımın hepsi bitti. Bu arabadan şehirde bir tane var, o da sende.", 31)], Color("eef6ea")))
	else:
		var q: Dictionary = Zirve.STEPS[at]
		var no := Zirve.block()
		var rows := [m.label("%d / %d   %s" % [at + 1, Zirve.STEPS.size(), q.title], 38, m.INK, true), m.label(q.hint, 31)]
		if q.has("cost"):
			rows.append(m.label("Tutarı: " + Data.money(q.cost), 31, m.INK, true))
		if no != "" and not no.begins_with("Bunun için") and at != 2:
			rows.append(m.label(no, 31, Color("a8452c"), true))
		if not Zirve.stop().is_empty():
			rows.append(m.button("Yol tarifi", func(): m.harita.show_place("zirve"), m.YELLOW))
		m.body.add_child(m.card(rows, Color("fff3cf")))
	for i in range(at - 1, -1, -1):
		m.body.add_child(m.card([m.label("✓ %d. %s" % [i + 1, Zirve.STEPS[i].title], 34, m.INK, true), m.label(Zirve.STEPS[i].text, 28)]))
	m.foot.add_child(m.button("Geri", func(): m.go("apps"), m.PETROL))

## Alıcıların yazdıkları.
func reviews() -> void:
	_app("Müşteri yorumları", "%d yorum" % Game.s.votes)
	var l: Array = Game.s.reviews
	if l.is_empty():
		m.body.add_child(m.label("Senden araba alan herkes sana yıldız verip yorum yazar. Kusuru söyle, temiz araba sat, makul fiyat iste: puanın yükselir. Kusur saklarsan ortaya çıkınca herkes okur.", 34))
	else:
		m.body.add_child(m.row([m.label(score(), 84, m.INK, true), stars(Game.rating(), 58)]))
		var r := Game.rating()
		m.body.add_child(m.label("Alıcılar sana güveniyor: daha çok yazıyor, biraz daha iyi veriyorlar." if r >= 4.3 else ("Puanın fena değil. Dürüst satışla yükselir." if r >= 3.5 else "Puanın düşük! Alıcılar çekiniyor, az yazıyor ve az veriyor."), 31, m.GREEN if r >= 4.3 else (m.MUTED if r >= 3.5 else m.RED)))
		for k in [5, 4, 3, 2, 1]:
			var n: int = l.filter(func(q): return q.stars == k).size()
			var b: ProgressBar = m._bar(Color("f0a81c"), 18)
			b.value = float(n) / l.size()
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.size_flags_stretch_ratio = 6
			m.body.add_child(m.row([m.label(str(k), 28, m.MUTED, true), b, m._right(m.label(str(n), 28, m.MUTED))], 10))
	for q in l:
		m.body.add_child(m.card([m.row([m.label(q.who, 35, m.INK, true), stars(q.stars, 34)]), m.label("“%s”" % q.text, 32), m.label("%s, %d. gün" % [q.car, q.day], 26, m.MUTED)], Color("fffdf7") if q.stars > 2 else Color("fbe9e4")))
	var w := Game.respect()
	if w >= Data.RESPECT[0][0]:
		m.body.add_child(m.label("Mahalle: “%s”" % (["İnancı sağlam, sözüne güvenilir insan.", "Kiliseye gelip giden, düzgün insan.", "Kilisede görüyoruz, Allah kabul etsin."] if Game.by_church() else ["Ehli Müslüman, sözüne güvenilir adam.", "Camiye gelip giden, düzgün adam.", "Camide görüyoruz, Allah kabul etsin."])[0 if w >= 75 else (1 if w >= 40 else 2)], 31, m.GREEN, true))
	m.foot.add_child(m.button("Geri", m.back, m.PETROL))

func _tab(t: String) -> void:
	tab = t
	m.go("market")

class Glyph extends Control:
	## Hava simgesi: güneş, bulut, damla, kar tanesi.
	func _sky(c: Vector2, k: String) -> void:
		var pale := get_parent() is Button # renkli düğmenin üstünde açık, beyaz kartta koyu çizilir
		var cloud := Color("f4f1e8") if pale else Color("8fa0ab")
		if k in ["acik", "parcali"]:
			var o := c + (Vector2(-18, -14) if k == "parcali" else Vector2.ZERO)
			for i in 8:
				draw_line(o + Vector2.from_angle(i * PI / 4) * 32, o + Vector2.from_angle(i * PI / 4) * 44, Color("f5b81c"), 6, true)
			draw_circle(o, 25, Color("f5b81c"))
		if k != "acik":
			var o := c + Vector2(4, 4 if k in ["parcali", "bulut"] else -12)
			for q in [[-24, 4, 18], [0, -8, 25], [25, 3, 19]]:
				draw_circle(o + Vector2(q[0], q[1]), q[2], cloud)
			draw_rect(Rect2(o + Vector2(-26, 2), Vector2(53, 20)), cloud)
		if k in ["yagmur", "saganak"]:
			for i in 3 if k == "yagmur" else 5:
				var x := -22.0 + i * (22.0 if k == "yagmur" else 11.0)
				draw_line(c + Vector2(x + 5, 18), c + Vector2(x - 3, 40), Color("bfe3ff") if pale else Color("2f6fd0"), 5, true)
		if k in ["kar", "tipi"]:
			for i in 3 if k == "kar" else 5:
				draw_circle(c + Vector2(-22.0 + i * (22.0 if k == "kar" else 11.0), 24 + (i % 2) * 14), 5.5, Color.WHITE if pale else Color("6fa8d8"))
		if k == "sis":
			for i in 3:
				draw_line(c + Vector2(-34 + i * 6, 18 + i * 11), c + Vector2(30 + i * 4, 18 + i * 11), cloud, 6, true)

	var kind := ""
	var badge := 0
	var font: Font
	func _draw() -> void:
		var c := size / 2
		var w := Color("fff6e5")
		var r := func(x: float, y: float, a: float, b: float, col := Color("fff6e5"), rad := 8):
			var s := StyleBoxFlat.new()
			s.bg_color = col
			s.set_corner_radius_all(rad)
			draw_style_box(s, Rect2(c + Vector2(x, y), Vector2(a, b)))
		match kind:
			"ilan", "satis":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-34, -8), c + Vector2(-20, -36), c + Vector2(20, -36), c + Vector2(36, -8)]), w)
				r.call(-60, -10, 120, 34, w, 14)
				for x in [-34, 34]:
					draw_circle(c + Vector2(x, 24), 16, Color("17262b"))
					draw_circle(c + Vector2(x, 24), 7, w)
				if kind == "satis":
					draw_circle(c + Vector2(48, -34), 24, Color("f5b81c"))
					draw_string(font, c + Vector2(24, -24), "TL", HORIZONTAL_ALIGNMENT_CENTER, 48, 28, Color("17262b"))
			"mesaj":
				r.call(-54, -42, 108, 70, w, 22)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-30, 20), c + Vector2(-2, 24), c + Vector2(-34, 50)]), w)
				for x in [-24, 0, 24]:
					draw_circle(c + Vector2(x, -7), 7, Color("2f6fd0"))
			"harita":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-32, -10), c + Vector2(32, -10), c + Vector2(0, 50)]), w)
				draw_circle(c + Vector2(0, -16), 35, w)
				draw_circle(c + Vector2(0, -16), 14, Color("1f8a8f"))
			"banka":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-58, -18), c + Vector2(0, -50), c + Vector2(58, -18)]), w)
				for x in [-44, -16, 12, 36]:
					r.call(x - 2, -10, 14, 40, w, 2)
				r.call(-58, 34, 116, 12, w, 3)
			"fiyat":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-54, 0), c + Vector2(-14, -40), c + Vector2(56, -40), c + Vector2(56, 40), c + Vector2(-14, 40)]), w)
				draw_circle(c + Vector2(-22, 0), 9, Color("0f8a5f"))
				draw_string(font, c + Vector2(-10, 18), "TL?", HORIZONTAL_ALIGNMENT_CENTER, 62, 42, Color("0f8a5f"))
			"yol":
				for i in 4:
					r.call(-56 + i * 29, 30 - i * 24, 24, 20 + i * 24, w if i < 3 else Color("f5b81c"), 5)
			"alet":
				r.call(-10, -14, 20, 66, w, 8)
				draw_arc(c + Vector2(0, -26), 22, 0.2, PI - 0.2 + PI * 0.0, 20, w, 15)
				draw_arc(c + Vector2(0, -26), 22, PI * 0.95, PI * 1.25, 12, w, 15)
				draw_arc(c + Vector2(0, -26), 22, -PI * 0.25, PI * 0.05, 12, w, 15)
			"bayrak":
				r.call(-48, -48, 9, 100, w, 3)
				for y in 4:
					for x in 6:
						draw_rect(Rect2(c + Vector2(-38 + x * 15, -46 + y * 15), Vector2(15, 15)), w if (x + y) % 2 else Color("17262b"))
			"defter":
				r.call(-40, -50, 80, 100, w, 8)
				for i in 4:
					r.call(-28, -36 + i * 21, 30, 8, Color("8a8478"), 3)
					r.call(8, -36 + i * 21, 22, 8, Color("2f7d4f") if i % 3 else Color("c4402c"), 3)
			"garaj":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-60, -14), c + Vector2(0, -50), c + Vector2(60, -14)]), w)
				r.call(-50, -14, 100, 62, w, 3)
				for i in 4:
					r.call(-34, -2 + i * 13, 68, 7, Color("a8452c"), 2)
			"galeri":
				r.call(-62, -40, 124, 20, Color("f5b81c"), 4)
				r.call(-56, -20, 112, 62, w, 3)
				r.call(-34, 8, 68, 20, Color("17262b"), 8)
				r.call(-18, -6, 36, 18, Color("17262b"), 7)
				for x in [-20, 20]:
					draw_circle(c + Vector2(x, 28), 9, Color("f5b81c"))
			"giysi":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-22, -46), c + Vector2(22, -46), c + Vector2(62, -20), c + Vector2(46, 8), c + Vector2(34, 0), c + Vector2(34, 50), c + Vector2(-34, 50), c + Vector2(-34, 0), c + Vector2(-46, 8), c + Vector2(-62, -20)]), w)
				draw_circle(c + Vector2(0, -46), 14, Color("b0417c"))
			"dunya":
				draw_circle(c + Vector2(0, 8), 44, w)
				for x in [16, 44]:
					draw_set_transform(c + Vector2(0, 8), 0, Vector2(x / 44.0, 1))
					draw_arc(Vector2.ZERO, 43, 0, TAU, 40, Color("3a1d6e"), 5, true)
				draw_set_transform(Vector2.ZERO)
				for y in [-10, 26]:
					draw_line(c + Vector2(-40, y), c + Vector2(40, y), Color("3a1d6e"), 5)
				r.call(-size.x / 2 + 8, -size.y / 2 + 8, 132, 38, Color("f5b81c"), 12)
				draw_string(font, Vector2(8, 36), "YAKINDA", HORIZONTAL_ALIGNMENT_CENTER, 132, 26, Color("17262b"))
			"h_acik", "h_parcali", "h_bulut", "h_yagmur", "h_saganak", "h_kar", "h_tipi", "h_sis":
				_sky(c, kind.trim_prefix("h_"))
			"kitap":
				for x in [-1, 1]:
					draw_colored_polygon(PackedVector2Array([c + Vector2(x * 3, -30), c + Vector2(x * 56, -42), c + Vector2(x * 56, 34), c + Vector2(x * 3, 46)]), w)
					for i in 3:
						draw_line(c + Vector2(x * 14, -16 + i * 18), c + Vector2(x * 44, -23 + i * 18), Color("8d1c22"), 5)
			"dag":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-58, 42), c + Vector2(-8, -44), c + Vector2(20, 2), c + Vector2(30, -12), c + Vector2(60, 42)]), w)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-28, -10), c + Vector2(-8, -44), c + Vector2(12, -11), c + Vector2(2, -2), c + Vector2(-8, -14), c + Vector2(-18, 0)]), Color("8fc4e6"))
			"ruhsat":
				r.call(-34, -46, 68, 92, w, 8)
				for y in [-28, -12, 4]:
					r.call(-22, y, 44, 7, Color("1b6b5a"), 3)
				draw_circle(c + Vector2(14, 28), 10, Color("c4402c"))
			"terazi":
				r.call(-5, -46, 10, 88, w, 3)
				r.call(-30, 40, 60, 10, w, 4)
				draw_line(c + Vector2(-48, -32), c + Vector2(48, -32), w, 8)
				for x in [-44, 44]:
					draw_line(c + Vector2(x, -32), c + Vector2(x - 17, 8), w, 3)
					draw_line(c + Vector2(x, -32), c + Vector2(x + 17, 8), w, 3)
					draw_colored_polygon(PackedVector2Array([c + Vector2(x - 24, 8), c + Vector2(x + 24, 8), c + Vector2(x + 13, 24), c + Vector2(x - 13, 24)]), w)
			"ayar":
				for i in 8:
					draw_line(c, c + Vector2.from_angle(i * TAU / 8) * 46, w, 17)
				draw_circle(c, 34, w)
				draw_circle(c, 14, Color("5a6468"))
		if badge > 0:
			draw_circle(Vector2(size.x - 24, 24), 27, Color("e2352b"))
			draw_string(font, Vector2(size.x - 51, 36), str(badge), HORIZONTAL_ALIGNMENT_CENTER, 54, 34, Color.WHITE)

# --- Mesajlar ---
var open_t := {}

func msgs() -> void:
	_app("Mesajlar", "%d okunmamış" % Game.unread())
	var any := false
	for q in Game.s.chats:
		any = true
		var last: String = q.log[-1][1] if not q.log.is_empty() else ""
		var c := Game.find(q.car, "garage")
		var b: Button = m.button("Oku" if not q.wait else "Cevapla", func():
			open_t = q
			m.go("thread"), m.GREEN if q.wait else (m.YELLOW if q.new else BEIGE))
		b.size_flags_horizontal = Control.SIZE_FILL
		b.custom_minimum_size = Vector2(210, 88)
		m.body.add_child(m.card([m.row([_lines([m.label(("● " if q.new else "") + q.who, 35, m.INK if not q.done or q.new else m.MUTED, true), m.label(("%s: " % Data.MODELS[c.model].name if not c.is_empty() else "") + (last if last.length() < 64 else last.left(62) + "..."), 28, m.MUTED)]), b])], Color("fff3cf") if q.new else Color("fffdf7")))
	for c in Game.s.market:
		if not c.chat.is_empty() and not c.gone:
			any = true
			var b: Button = m.button("Aç", func(): m.go("chat", c), BEIGE)
			b.size_flags_horizontal = Control.SIZE_FILL
			b.custom_minimum_size = Vector2(210, 88)
			m.body.add_child(m.card([m.row([_lines([m.label(Satici.who(c), 35, m.INK, true), m.label("Satıcı, %s: %s" % [Data.MODELS[c.model].name, c.chat[-1][2].left(48)], 28, m.MUTED)]), b])]))
	if not any:
		m.body.add_child(m.label("Henüz mesaj yok. Bir arabanı ilana koy, alıcılar sabah dokuzla akşam dokuz arasında yazar.", 34))
	m.foot.add_child(m.button("Geri", func(): m.go("apps"), m.PETROL))

func thread() -> void:
	var q := open_t
	if q.is_empty() or not q in Game.s.chats:
		msgs()
		return
	q.new = false
	var c := Game.find(q.car, "garage")
	_app(q.who, "" if c.is_empty() else "%s, %s" % [Data.MODELS[c.model].name, Data.money(c.listed)])
	for l in q.log:
		_bubble(l[1], l[0])
	if Game.shut() and not q.done:
		m.body.add_child(m.label("Garajın kapalı! Alıcı gelmeden açmalısın.", 30, m.RED, true))
	for r in Game.replies(q):
		var b: Button = m.button(r[1], func(): answer(q, r[0]), Color("cfe3da"))
		b.custom_minimum_size.y = 80
		b.add_theme_font_size_override("font_size", 31)
		m.body.add_child(b)
	if q.stage == "yolda" and not q.done and not c.is_empty():
		if q.b.get("here", false):
			m.body.add_child(m.button("Kapıya çık, karşıla", func(): m.greet(c, q.b), m.GREEN))
		else:
			m.body.add_child(m.label("%s gelecek." % Game.clock(q.eta), 32, m.GREEN, true))
	m.foot.add_child(m.button("Mesajlar", func(): m.go("msgs"), m.PETROL))
	_bottom()

func answer(q: Dictionary, id: String) -> void:
	Game.reply(q, id)
	m.play("mesaj")
	q.new = false
	if m.screen == "thread":
		m.draw_screen()

# --- Banka ve yarış uygulaması ---
func bankapp() -> void:
	_app("Mahalle Bankası", "Hesabım")
	m.places._pair("Hesabında", Data.money(Game.s.cash), m.GREEN if Game.s.cash >= 0 else m.RED)
	m.places._pair("Günlük kira", Data.money(Game.rent()))
	if Game.s.debt > 0:
		m.places._pair("Necati Usta'ya borcun", Data.money(Game.s.debt), m.RED)
	var l: Dictionary = Game.s.loan
	if not l.is_empty():
		m.places._pair("Kalan kredi", Data.money(l.left), m.RED)
		m.places._pair("Günlük taksit", Data.money(l.daily))
	elif Game.unlocked("bank"):
		m.places._pair("Çekebileceğin kredi", Data.money(Game.bank_limit()))
	m.body.add_child(m.label("Kredi için şubeye git: garajın sağındaki bina. %s." % Game.hours("bank") if Game.unlocked("bank") else "Banka seviye 3 olunca sana kredi verir.", 32, m.MUTED))
	m.foot.add_child(m.button("Geri", func(): m.go("apps"), m.PETROL))
	if Game.unlocked("bank"):
		m.foot.add_child(m.button("Yol tarifi", func(): m.harita.show_place("bank"), m.YELLOW))

## Modelin rağbeti: fiyatı bugün normalin ne kadar üstünde ya da altında.
func rate(model: String) -> String:
	var t := roundi(Game.trend(model) * 100)
	return "Rağbet normal" if absi(t) < 2 else ("▲ %%%d aranıyor" % t if t > 0 else "▼ %%%d düşük" % -t)

func rate_ink(model: String) -> Color:
	var t := Game.trend(model)
	return m.MUTED if absf(t) < 0.015 else (m.GREEN if t > 0 else m.RED)

## Son on araba: kaça alındı, ne masraf edildi, kaça gitti, ne kaldı.
func deals() -> void:
	var l: Array = Game.s.deals
	_app("Alım satım defteri", "Son %d araç" % l.size() if not l.is_empty() else "Boş")
	var sum := 0
	for q in l:
		sum += int(q.profit)
	if l.is_empty():
		m.body.add_child(m.label("Henüz araba satmadın. Sattığın son 10 araba, kârı ya da zararıyla burada yazar.", 36))
	else:
		m.body.add_child(m.row([m.label("Son %d araçtan %s" % [l.size(), "kârın" if sum >= 0 else "zararın"], 34, m.INK, true), m._right(m.label(Data.money(absi(sum)), 46, m.GREEN if sum >= 0 else m.RED, true))]))
	for q in l:
		var good: bool = q.profit >= 0
		var how: String = {"satış": "Satıldı", "hurda": "Hurdaya verildi", "banka": "Banka el koydu", "yarış": "Yarışta kaybedildi"}.get(q.how, "Satıldı")
		var rows := [m.row([m.label("%d %s" % [q.year, Data.MODELS[q.model].name], 38, m.INK, true), m._right(m.label(("+" if good else "-") + Data.money(absi(q.profit)), 42, m.GREEN if good else m.RED, true))]),
			m.label("%s, %d. gün, %s" % [how, q.day, Data.money(q.km).replace(" TL", " km")], 28, m.MUTED),
			m.row([m.label("Aldığın\n" + Data.money(q.paid), 29), m.label("Masrafı\n" + Data.money(q.spent), 29), m.label("Eline geçen\n" + Data.money(q.got), 29)])]
		if q.fine > 0:
			rows.append(m.label("Sakladığın kusur için ödediğin tazminat: " + Data.money(q.fine), 28, m.RED))
		m.body.add_child(m.card(rows, Color("eef6ea") if good else Color("fbe9e4")))
	m.body.add_child(m.label("Bugüne kadar %d araç, toplam %s %s" % [Game.s.sold, "kâr" if Game.s.profit >= 0 else "zarar", Data.money(absi(Game.s.profit))], 32, m.MUTED))
	m.foot.add_child(m.button("Geri", m.back, m.PETROL))

func _steps(list: Array, at: int, unit: String) -> void:
	for i in list.size():
		var q: Dictionary = list[i]
		var t: String = "Alındı" if i < at else (Data.money(q.price) if Game.level() >= q.level else "Seviye %d" % q.level)
		m.body.add_child(m.card([m.row([m.label(q.name, 34, m.INK, true), m._right(m.label(t, 34, m.GREEN if i < at else (m.RED if i == at else m.MUTED), true))]), m.label(unit % (q.slots if q.has("slots") else i + 3), 28, m.MUTED)], Color("eef6ea") if i < at else Color("fffdf7")))

## Garaj: kaç araba sığar, büyütmek kaça.
const BOOK := {"satis": "Araba satışı", "hurda": "Hurdaya satış", "bahsis": "Bahşişler", "depo": "Depo mezadı", "yaris": "Yarışlar", "alim": "Araba alımı", "tamir": "Tamir, parça, yıkama", "modif": "Modifiye ve boya", "kira": "Kira", "maas": "Selim'in maaşı ve payı", "yatirim": "Büyütme ve alet", "yol": "Benzin, çekici, taksi", "pist": "Test pisti", "tazminat": "Tazminat ve hasar", "ceza": "Trafik cezaları", "banka": "Kredi ve borç", "sadaka": "Sadaka", "gezme": "Kafe ve gezme", "aile": "Düğün, ev ve aile", "uyelik": "Uygulama üyeliği", "diger": "Diğer"}
var span := 1

## Garaj yönetimi: kapı, hesap, arabalar, tabela, büyütme.
func estate() -> void:
	_app(Game.place_name(), "%d/%d araba" % [Game.housed().size(), Game.slots()])
	# Kapı
	var shut := Game.shut()
	m.body.add_child(m.card([m.row([_lines([m.label("Garaj kapalı" if shut else "Garaj açık", 40, m.RED if shut else m.GREEN, true)]), _wide(m.button("Garajı aç" if shut else "Garajı kapat", func():
		if Game.set_shut(not shut):
			m.play("good")
			m.toast("Garaj açıldı, hayırlı işler!" if shut else "Garaj kapandı. Açana kadar yeni alıcı gelmez.", 3)
			m.draw_screen()
		else:
			m.toast(Game.shut_block(), 3), m.GREEN if shut else m.PETROL))]),
		m.label("Kapalıyken yeni alıcı yazmaz ve gelmez, kira yine ödenir. Galerin çalışmaya devam eder." if shut else "Gündüz ilandaki arabaların için alıcı gelir.", 28, m.MUTED)], Color("fbe9e4") if shut else Color("fffdf7")))
	_ledger()
	_fixed()
	# Arabalar
	var cars := Game.housed()
	var cost := 0
	for c in cars:
		cost += int(c.paid + c.spent)
	m.body.add_child(m.row([m.label("Garajdaki arabalar", 36, m.INK, true), m._right(m.label("Toplam maliyeti " + Data.money(cost), 28, m.MUTED))]))
	if cars.is_empty():
		m.body.add_child(m.label("Garaj boş.", 30, m.MUTED))
	for c in cars:
		var state := "İlanda: " + Data.money(c.listed) if c.listed > 0 else "Satışta değil"
		m.body.add_child(m.card([m.row([photo(c, Vector2(200, 128)), _lines([m.label(m.model_name(c), 32, m.INK, true), m.label("Maliyeti %s" % Data.money(int(c.get("paid", 0)) + int(c.get("spent", 0))), 26, m.MUTED), m.label(state, 28, m.GREEN if c.listed > 0 else m.MUTED, true)]), _wide(m.button("Bak", m.to_car.bind(c), BEIGE), 150)], 16)]))
	# Tabela
	var e := LineEdit.new()
	e.text = Game.place_name()
	e.placeholder_text = "Garajının adı"
	e.max_length = Game.NAME_MAX
	m.field(e)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var save := func():
		if e.text.strip_edges() == Game.place_name():
			return
		if Game.rename(e.text):
			m.play("good")
			m.toast("Yeni tabelan asıldı: " + Game.caps(Game.place_name()), 3)
			m.draw_screen()
		else:
			m.toast("Bir ad yazmalısın.")
	e.text_submitted.connect(func(_t): save.call())
	m.body.add_child(m.card([m.label("Garajın adı", 36, m.INK, true), m.row([e, _wide(m.button("Değiştir", save, m.YELLOW), 220)]), m.label("En çok %d harf. Tabelada bu yazar." % Game.NAME_MAX, 26, m.MUTED)], Color("e3efe6")))
	m.body.add_child(m.button("Tabelayı süsle: renk, neon, alt yazı", m.styler.open_sign, m.YELLOW))
	# Büyütme
	var why := Game.garage_block()
	m.body.add_child(m.label("Büyütme", 36, m.INK, true))
	m.body.add_child(m.label("Garajını genişlettikçe daha çok araba sığar, içi ve dış cephesi de yenilenir. Her adım günlük kirayı 250 TL artırır.", 30, m.MUTED))
	_steps(Data.GARAGE, Game.s.park, "%d araba sığar")
	m.foot.add_child(m.button("Geri", m.back, m.PETROL))
	if why != "son":
		var q: Dictionary = Data.GARAGE[Game.s.park]
		m.foot.add_child(m.button("Genişlet: %s" % Data.money(q.price) if why != "seviye" else "Seviye %d olunca" % q.level, func():
			if Game.garage_block() == "para":
				m.toast("Paran yetmiyor.")
			elif Game.grow_garage():
				m.play("cash")
				m.toast("Garaj yenilendi! Artık %d araba sığıyor, git bir bak." % Game.slots(), 3)
				m.draw_screen(), m.GREEN, why != "seviye"))

func _wide(b: Button, w := 300) -> Button:
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size = Vector2(w, 88)
	return b

## Gelir ve gider, kalem kalem.
func _ledger() -> void:
	var tabs := []
	for q in [[1, "Bugün"], [7, "7 gün"], [30, "30 gün"]]:
		var b: Button = m.button(q[1], func():
			span = q[0]
			m._keep_scroll(), m.YELLOW if span == q[0] else BEIGE)
		b.custom_minimum_size.y = 76
		tabs.append(b)
	var sum := Game.book_sum(span)
	var gain := 0
	var cost := 0
	for k in sum:
		gain += sum[k][0]
		cost += sum[k][1]
	var net := gain - cost
	var list := [m.row([m.label("Gelir gider", 36, m.INK, true), m._right(m.label("%s%s" % ["+" if net > 0 else "", Data.money(net)], 38, m.GREEN if net >= 0 else m.RED, true))]), m.row(tabs, 10)]
	for side in 2:
		list.append(m.row([m.label(["Giren", "Çıkan"][side], 32, m.INK, true), m._right(m.label(Data.money([gain, cost][side]), 32, [m.GREEN, m.RED][side], true))]))
		var keys: Array = sum.keys().filter(func(k): return sum[k][side] > 0)
		keys.sort_custom(func(x, y): return sum[x][side] > sum[y][side])
		for k in keys:
			list.append(m.row([m.label("   " + BOOK.get(k, "Diğer"), 28, m.MUTED), m._right(m.label(Data.money(sum[k][side]), 28, m.INK))]))
	if sum.is_empty():
		list.append(m.label("Henüz hareket yok.", 28, m.MUTED))
	m.body.add_child(m.card(list))
	m.body.add_child(m.button("Sattığın arabaların kâr zararı", func(): m.go("deals"), BEIGE))

## Bekleyen sabit giderler.
func _fixed() -> void:
	var list := [m.label("Düzenli giderler", 36, m.INK, true), m.row([m.label("Kira, her sabah", 30), m._right(m.label(Data.money(Game.rent()), 30, m.INK, true))])]
	if Game.staffed():
		list.append(m.row([m.label("Selim'in maaşı, %d gün sonra" % maxi(0, Game.s.staff.due - Game.s.day), 30), m._right(m.label(Data.money(Game.wages()), 30, m.INK, true))]))
	if Game.member() and Game.s.fiyat.renew:
		list.append(m.row([m.label("Kaç Eder? üyeliği, %d gün sonra" % (Game.s.fiyat.until - Game.s.day + 1), 30), m._right(m.label(Data.money(Game.plan_fee(Game.s.fiyat.plan)), 30, m.INK, true))]))
	if not Game.s.loan.is_empty():
		list.append(m.row([m.label("Kredi taksidi, her sabah", 30), m._right(m.label(Data.money(mini(Game.s.loan.daily, Game.s.loan.left)), 30, m.INK, true))]))
	m.body.add_child(m.card(list))

# --- Kaç Eder? ---
## Uygulamada yazılı araba.
var query := {}

func ask_price(c: Dictionary) -> Button:
	return m.button("Kaç eder?", open_price.bind(c), Color("bfe3d2"))

func open_price(c := {}) -> void:
	m.set_meta("price_from", m.screen)
	m.set_meta("plans", false)
	if not c.is_empty():
		query = {"model": c.model, "year": int(c.year), "km": int(c.km), "c": c}
	elif query.is_empty():
		query = {"model": "cekirge", "year": 1980, "km": 150000, "c": {}}
	m.go("fiyat")

func leave_price() -> void:
	if m.get_meta("plans", false) and Game.member():
		m.set_meta("plans", false)
		m.draw_screen()
	else:
		m.go(m.get_meta("price_from", "apps"))

func price_app() -> void:
	_app("Kaç Eder?", Game.plan().name + " paketi" if Game.member() else "Araba fiyat rehberi")
	m.foot.add_child(m.button("Geri", leave_price, m.PETROL))
	if Game.member() and not m.get_meta("plans", false):
		_price_form()
	else:
		_plans()

func _plans() -> void:
	m.body.add_child(m.label("Deniz'in uygulaması. Markayı, yılı ve kilometreyi seçersin, arabanın bugün kaç para ettiğini söyler. Her paket 30 gün geçerlidir ve kendisi yenilenir.", 31))
	if Story.half_price():
		m.body.add_child(m.label("Deniz'in hediyesi: hepsi sana yarı fiyat.", 31, m.GREEN, true))
	for i in Game.PLANS.size():
		var p: Dictionary = Game.PLANS[i]
		var rows := [m.row([m.label(p.name, 38, m.INK, true), m._right(m.label(Data.money(Game.plan_fee(i)) + " / ay", 32, m.RED, true))]), m.label(p.about, 29, m.MUTED)]
		if Game.level() < p.level:
			rows.append(m.label("Seviye %d olunca açılır." % p.level, 31, m.MUTED, true))
		elif Game.member() and Game.s.fiyat.plan == i:
			rows.append(m.label("Bu pakettesin.", 31, m.GREEN, true))
		else:
			rows.append(m.button("%s paketini al" % p.name, func():
				if Game.join(i):
					m.play("cash")
					m.set_meta("plans", false)
					m.draw_screen()
				else:
					m.toast("Paran yetmiyor."), m.GREEN))
		m.body.add_child(m.card(rows, Color("fffdf7") if Game.level() >= p.level else Color("e9e2d0")))

func _price_form() -> void:
	var keys: Array = Data.MODELS.keys().filter(Game.model_open)
	var step := func(n: int):
		query.model = keys[posmod(keys.find(query.model) + n, keys.size())]
		query.c = {}
		var y: Array = Data.MODELS[query.model].years
		query.year = clampi(query.year, y[0], y[1])
		m.draw_screen()
	var title: Label = m.label(Data.MODELS[query.model].name, 40, m.INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.body.add_child(m.row([m._small("Önceki", step.bind(-1)), title, m._small("Sonraki", step.bind(1))]))
	var price: Label = m.label("", 46, m.GREEN, true)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var note: Label = m.label("", 28, m.MUTED)
	var show := func():
		var e := Game.estimate(query.model, query.year, query.km, query.c)
		price.text = "Bu modeli tanımıyor" if e.is_empty() else "%s ile %s arası" % [Data.money(e[0]).trim_suffix(" TL"), Data.money(e[1])]
		note.text = "Daha pahalı modeller için Esnaf paketi lazım." if e.is_empty() else ("Bildiğin kusurlar ve takılı parçalar hesaba katıldı. " if Game.s.fiyat.plan == 2 and not query.c.is_empty() else "Kusursuz hâli için. Kusuru varsa daha ucuz eder. ") + rate(query.model) + "."
	var years: Array = Data.MODELS[query.model].years
	for q in [["year", "Yıl", years[0], years[1], 1, func(x): return str(x)], ["km", "Kilometre", 0, 450000, 1000, func(x): return Data.money(x).replace(" TL", " km")]]:
		var l: Label = m.label(q[5].call(query[q[0]]), 36, m.INK, true)
		var sl := HSlider.new()
		sl.name = q[0]
		sl.min_value = q[2]
		sl.max_value = q[3]
		sl.step = q[4]
		sl.value = query[q[0]]
		m._slider(sl)
		sl.value_changed.connect(func(x):
			query[q[0]] = int(x)
			query.c = {}
			l.text = q[5].call(int(x))
			show.call())
		m.body.add_child(m.row([m.label(q[1], 32, m.MUTED), m._right(l)]))
		m.body.add_child(m.row([m._small("Azalt", func(): sl.value -= sl.step), sl, m._small("Artır", func(): sl.value += sl.step)]))
	show.call()
	m.body.add_child(m.card([m.label("Tahmini fiyat", 30, m.MUTED), price, note]))
	if Game.s.fiyat.plan == 2:
		var list := Game.bargains()
		m.body.add_child(m.label("Bugünün kelepirleri" if not list.is_empty() else "Bugün ilanlarda kelepir yok.", 34, m.INK, true))
		for c in list:
			var b: Button = m.button("İlana bak", func(): m.go("ad", c), BEIGE)
			b.size_flags_horizontal = Control.SIZE_FILL
			b.custom_minimum_size = Vector2(200, 88)
			m.body.add_child(m.card([m.row([_lines([m.label(m.model_name(c), 33, m.INK, true), m.label(Data.money(c.ask), 30, m.RED)]), b])]))
	var left: int = Game.s.fiyat.until - Game.s.day + 1
	m.body.add_child(m.label("Üyelik: %d gün kaldı, %s" % [left, "sonra yenilenir." if Game.s.fiyat.renew else "yenilenmeyecek."], 29, m.MUTED))
	m.body.add_child(m.row([m.button("Paketler", func():
		m.set_meta("plans", true)
		m.draw_screen(), BEIGE), m.button("İptal et" if Game.s.fiyat.renew else "Yenilemeyi aç", func():
		if Game.s.fiyat.renew:
			Game.quit_member()
		else:
			Game.join(Game.s.fiyat.plan)
		m.draw_screen(), BEIGE)], 12))

## Galeri: satın alma, büyütme, sergideki arabaların fiyatı.
func gallery() -> void:
	var g: int = Game.s.gal
	_app(Game.gallery_name(), "%d/%d araba sergide" % [Game.shown().size(), Game.gallery_slots()] if g > 0 else "Satılık")
	var why := Game.gallery_block()
	if g == 0:
		m.body.add_child(m.label("Cadde üstünde koca bir cam salon! Alırsan arabaları burada sergilersin, satış elemanın Selim alıcılarla kendisi ilgilenir. Sen gezerken araba satılır.", 34))
		m.body.add_child(m.label("Selim ayda bir maaş (%s) ve sattığı arabadan yüzde 3 pay alır." % Data.money(Data.GALLERY[0].wage), 30, m.MUTED))
	else:
		_selim()
	for c in Game.shown():
		var v := _lines([m.label(m.model_name(c), 36, m.INK, true), m.label("Maliyetin %s" % Data.money(c.paid + c.spent), 28, m.MUTED), m.label("Fiyatı: " + Data.money(c.listed) if c.listed > 0 else "Fiyat vermedin, satılmaz!", 32, m.GREEN if c.listed > 0 else m.RED, true)])
		m.body.add_child(m.card([m.row([photo(c, Vector2(250, 160)), v], 20), m.row([m.button("Fiyat ver" if c.listed <= 0 else "Fiyatı değiştir", func():
			m.offer_val = int(c.listed)
			m.go("sell", c), m.YELLOW), m.button("Garaja getirt: %s" % Data.money(Game.tow_cost(c)), func():
			if Game.full():
				m.toast("Garajda yer yok.")
			elif Game.pay(Game.tow_cost(c), "yol"):
				m.send_home(c)
			else:
				m.toast("Çekiciye paran yetmiyor."), BEIGE)])]))
	if g > 0:
		var e := LineEdit.new()
		e.text = Game.s.place.get("galeri", "")
		e.placeholder_text = "Galerinin adı"
		e.max_length = Game.NAME_MAX
		m.field(e)
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var save := func():
			if Game.rename(e.text, "galeri"):
				Ic.rename(m.get_tree())
				m.play("good")
				m.toast("Galerinin tabelası değişti: " + Game.caps(Game.gallery_name()), 3)
				m.draw_screen()
			else:
				m.toast("Bir ad yazmalısın.")
		e.text_submitted.connect(func(_t): save.call())
		m.body.add_child(m.card([m.label("Galerinin adı", 36, m.INK, true), m.row([e, _wide(m.button("Değiştir", save, m.YELLOW), 220)]), m.label("İstediğin adı koy, tabelada ve haritada o yazar.", 26, m.MUTED)], Color("e3efe6")))
	_steps(Data.GALLERY, g, "%d araba sergilenir")
	m.foot.add_child(m.button("Geri", m.back, m.PETROL))
	if why != "son":
		var q: Dictionary = Data.GALLERY[g]
		m.foot.add_child(m.button("%s: %s" % ["Satın al" if g == 0 else "Büyüt", Data.money(q.price)] if why != "seviye" else "Seviye %d olunca" % q.level, func():
			if Game.gallery_block() == "para":
				m.toast("Paran yetmiyor.")
			elif Game.grow_gallery():
				m.play("cash")
				m.toast("Hayırlı olsun! Galeri artık senin. Adını aşağıdan koy." if Game.s.gal == 1 else "Galeri büyüdü!", 4)
				m.draw_screen(), m.GREEN, why != "seviye"))

## Selim'in maaşı, isteği ve keyfi.
func _selim() -> void:
	var q: Dictionary = Game.s.staff
	if q.is_empty():
		return
	if q.gone:
		m.body.add_child(m.card([m.label("Selim işi bıraktı", 36, m.RED, true), m.label("Maaşını alamadı. Alacağını ödersen geri gelir. O yokken galeride araba satılmaz.", 30), m.button("Alacağını öde, geri çağır: " + Data.money(Game.wages()), func():
			if Game.rehire():
				m.play("cash")
				m.draw_screen()
			else:
				m.toast("Paran yetmiyor."), m.GREEN)], Color("fbe9e4")))
		return
	var left: int = q.due - Game.s.day
	var rows := [m.row([m.label("Selim, satış elemanı", 36, m.INK, true), m._right(m.label(["Keyfi yok", "İyi", "Çok memnun"][q.mood + 1], 30, [m.RED, m.MUTED, m.GREEN][q.mood + 1], true))]),
		m.label("Aylık maaşı %s. %s" % [Data.money(Game.wages()), "Maaş gününe %d gün var." % left if left > 0 else "Maaşı gecikti!"], 30, m.INK if left > 0 else m.RED),
		m.label("Bu ay %d araba sattı." % q.sold, 28, m.MUTED)]
	if left <= 0:
		rows.append(m.button("Maaşını şimdi öde: " + Data.money(Game.wages()), func():
			if Game.pay_staff():
				m.play("cash")
				m.draw_screen()
			else:
				m.toast("Paran yetmiyor."), m.GREEN))
	if q.ask != "":
		rows.append(m.label("Senden prim istiyor: %s" % Data.money(Game.bonus()) if q.ask == "prim" else "Maaşına yüzde 15 zam istiyor.", 32, m.INK, true))
		rows.append(m.row([m.button("Ver", func():
			if Game.answer_staff(true):
				m.play("cash")
				m.draw_screen()
			else:
				m.toast("Paran yetmiyor."), m.GREEN), m.button("Şimdi olmaz", func():
			Game.answer_staff(false)
			m.draw_screen(), BEIGE)]))
	m.body.add_child(m.card(rows))

func raceapp() -> void:
	_app("Gece Yarışları", "%d galibiyet" % Game.s.wins)
	var next := 0
	while not posmod(Game.weekday() + next, 7) in Data.RACE_DAYS:
		next += 1
	m.body.add_child(m.label("Çarşamba, cuma ve pazar akşamı, 20:00 ile 01:00 arası sahil yolunda.", 34))
	m.body.add_child(m.label("Bu akşam yarış var!" if next == 0 else "Sıradaki yarış: %s" % Data.DAYS[posmod(Game.weekday() + next, 7)], 38, m.GREEN if next == 0 else m.INK, true))
	for k in Data.RACES:
		var q: Dictionary = Data.RACES[k]
		var open: bool = Game.level() >= q.level
		m.body.add_child(m.card([m.row([m.label(q.name, 36, m.INK if open else m.MUTED, true), m._right(m.label("açık" if open else "Seviye %d" % q.level, 30, m.GREEN if open else m.RED, true))]), m.label(q.about, 30, m.MUTED)]))
	m.body.add_child(m.label("Orijinal arabayla kimseyi geçemezsin. Motor, turbo, egzoz ve lastik şart; rakipler de her yarışta hızlanır.", 31, m.RED))
	m.body.add_child(m.button("Arkadaş yarışı", func():
		m.set_meta("friends_from", "")
		m.go("friends"), m.GREEN))
	m.foot.add_child(m.button("Geri", func(): m.go("apps"), m.PETROL))
	if Game.unlocked("race"):
		m.foot.add_child(m.button("Yol tarifi", func(): m.harita.show_place("race"), m.YELLOW))

# --- Arkadaş yarışı ---
func friends() -> void:
	_app("Arkadaş yarışı", "%d kayıt" % Game.s.friends.size())
	m.body.add_child(m.label("Arkadaşının gönderdiği mesajı kopyala, aşağıdaki düğmeye bas. Onun kaydına karşı yarışırsın; para ve araba gitmez.", 32))
	m.body.add_child(m.button("Kopyaladığım kodu ekle", _paste, m.YELLOW))
	m.body.add_child(m.label("Adın", 28, m.MUTED))
	var e := LineEdit.new()
	e.text = Net.me().name
	e.placeholder_text = "Adın (arkadaşın bunu görür)"
	e.max_length = 16
	m.field(e)
	e.text_changed.connect(Net.set_name)
	m.body.add_child(e)
	for q in Game.s.friends:
		var r := Net.rival(q)
		if r.is_empty():
			continue
		m.body.add_child(m.card([m.row([_lines([m.label(r.who.name, 36, m.INK, true), m.label("%s   %.2f sn" % [Data.MODELS[r.car.model].name, r.time], 29, m.MUTED)]), m._fit(m.button("Yarış", _pick_car.bind(r), m.GREEN))])]))
	if Game.s.friends.is_empty():
		m.body.add_child(m.label("Kendi kodun için bir gece yarışı yap; bitince \"Arkadaşına meydan oku\" çıkar.", 30, m.MUTED))
	m.foot.add_child(m.button("Geri", m.back, m.PETROL))

func _paste() -> void:
	var q: Dictionary = Net.link.fetch("yaris")
	if q.is_empty() or Net.rival(q).is_empty():
		m.toast("Panoda yarış kodu yok. Mesajın tamamını kopyaladığından emin ol.", 3.2)
		return
	Game.s.friends = Game.s.friends.filter(func(x): return x.id != q.id or x.data.get("model") != q.data.get("model"))
	Game.s.friends.push_front(q)
	Game.s.friends = Game.s.friends.slice(0, 12)
	Game.commit()
	m.play("good")
	m.draw_screen()

func _pick_car(r: Dictionary) -> void:
	var mine: Array = Game.s.garage.filter(func(c): return not c.has("out"))
	if mine.is_empty():
		m.toast("Yarışmak için garajında bir araba olmalı.", 3)
		return
	if mine.size() == 1:
		m.race.friend(mine[0], r)
		return
	var list := []
	for c in mine:
		list.append(["%s, %d beygir" % [m.model_name(c), roundi(Game.power(c))], func(): m.race.friend(c, r)])
	m.ask("Hangi arabayla?", "", list)

# --- Mağaza (gerçek para) ---
func store() -> void:
	_app("Mağaza", "gerçek para")
	_said()
	for id in Store.ITEMS:
		var q: Dictionary = Store.ITEMS[id]
		var have := Store.has(id)
		m.body.add_child(m.card([m.label(("✓ " if have else "") + q.name, 40, m.GREEN if have else m.INK, true), m.label(q.about, 30, m.MUTED),
			m.button("Senin, içine bak", m.open_pack.bind(id), m.GREEN) if have else m.gold("İçine bak: " + Store.price(id), m.open_pack.bind(id))], m.GOLD_CARD if id in ["motor", "yukseltme", "vitrin", "govde", "efsane", "arazi", "hepsi"] else Color("fffdf7")))
	m.body.add_child(m.label("Ödemeyi %s alır. Oyun parası gerçek parayla satılmaz." % ("App Store" if OS.get_name() == "iOS" else "Google Play"), 28, m.MUTED))
	if Store.bill:
		m.body.add_child(m.button("Satın aldıklarımı geri yükle", func():
			Store.bill.restore()
			m.toast("Hesabındaki satın alımlar sorgulandı.", 3), BEIGE))
	m.foot.add_child(m.button("Geri", func(): m.go(m.get_meta("store_from", "apps")), m.PETROL))

func _said() -> void:
	if Store.said != "":
		m.body.add_child(m.label(Store.said, 32, m.GREEN if Store.said.begins_with("Teş") or Store.said.begins_with("Den") else m.RED, true))

## Satın alma sayfası: paketin içinde ne varsa tek tek yazar, motor ve egzoz dinlenir.
func pack(id: String) -> void:
	var q: Dictionary = Store.ITEMS[id]
	_app(q.name, "senin" if Store.has(id) else "gerçek para")
	_said()
	m.body.add_child(m.label(q.about, 32))
	var c: Dictionary = m.cur if m.cur in Game.s.garage else {"id": 1, "model": "ruzgar", "defects": [], "mods": {}}
	for k in [id] + q.get("gives", []):
		var list := Store.contents(k)
		if k != id:
			m.body.add_child(m.label(("✓ " if Store.has(k) else "") + Store.ITEMS[k].name, 36, Color("9a6a0c"), true))
			if list.is_empty():
				m.body.add_child(m.label(Store.ITEMS[k].about, 29, m.MUTED))
		for x in list:
			var a := [m.label("★ " + x[2], 35, m.INK, true), m.label(x[3] + (", %d beygir" % Data.ENGINES[x[1]].hp if x[0] == "engine" else ""), 29, m.MUTED)]
			if x[0] in ["engine", "exhaust"]:
				m.body.add_child(m.card([m.row([_lines(a), m._small("Dinle", func(): m.voice.demo(Game.with_special(c, x[0], x[1])))])], m.GOLD_CARD))
			elif x[0] == "car":
				var g: Dictionary = Data.GIFTS[x[1]].duplicate(true)
				g.merge({"id": 7000 + Data.MODELS.keys().find(x[1]), "model": x[1], "defects": [], "mods": {}, "air": 0})
				var p := photo(g, Vector2(300, 192))
				var rows := [m.row([p, _lines(a)], 22)]
				if Store.has(k):
					rows.append(_bring_b(x[1]))
				m.body.add_child(m.card(rows, m.GOLD_CARD))
			else:
				m.body.add_child(m.card(a, m.GOLD_CARD))
	if id in ["efsane", "arazi"]:
		m.body.add_child(m.label("Bir kere ödenir, hep senin kalır; oyuna baştan başlasan da silinmez. Aldıktan 4-5 dakika sonra bu modeller ikinci el ilanlarına düşmeye başlar: alır, toplar, satarsın. Yanında hediye gelen modifiyeli araba ise hep senindir, o satılmaz; garajda yer lazımsa koleksiyona kaldırırsın.", 28, m.MUTED))
	else:
		m.body.add_child(m.label("Bir kere ödenir, hep senin kalır; oyuna baştan başlasan da silinmez. Özel parçalar arabanın değerini artırır. Her parçanın ilk takılışı bedava, sonraki arabalarında oyun parasıyla takılır; aynı arabada söküp takmak hep bedava. Paketle gelen hediye arabada hiç ücret ödemezsin.", 28, m.MUTED))
	if id == "hepsi" and not Store.has(id) and q.gives.any(Store.has):
		m.body.add_child(m.label("Dikkat: bazı paketler zaten senin. Büyük paketin fiyatından düşülmez.", 30, m.RED, true))
	m.foot.add_child(m.button("Geri", m.back, m.PETROL))
	if Store.trial():
		m.foot.add_child(m.button("Denemeyi kapat", Store.trial_set.bind(id, false), BEIGE) if id in Store.owned else m.button("Bedava dene", Store.trial_set.bind(id, true), m.GREEN, not Store.has(id)))
	elif Store.has(id):
		m.foot.add_child(m.button("Senin", Callable(), m.GREEN, false))
	elif not Store.sells(id):
		m.foot.add_child(m.button("Mağazaya bağlanılamadı", Callable(), m.GREEN, false))
	else:
		m.foot.add_child(m.button("Açılıyor..." if Store.busy else "Satın al: " + Store.price(id), func():
			Store.buy(id)
			m.draw_screen(), m.GREEN, not Store.busy))

## Paketle gelen arabayı garaja getirir ya da nerede olduğunu gösterir.
func _bring_b(model: String) -> Button:
	if not Game.gift_of(model).is_empty():
		if m.where != "in":
			return m.button("Garajında duruyor", func(): m.harita.show_place("garaj"), m.GREEN)
		return m.button("Garajında, git", m.to_car.bind(Game.gift_of(model)), m.GREEN)
	return m.button("Garajıma getir", _bring.bind(model), m.YELLOW)

func _bring(model: String) -> void:
	match Game.bring(model):
		"ok":
			m.play("cash")
			m.toast("%s garajında! Hayırlı olsun." % Data.MODELS[model].name, 3)
			m.draw_screen()
		"full":
			m.toast("Garajda yer yok. Bir araba sat ya da garajını genişlet, araban seni bekler.", 3.4)

# --- İlan listesi ---
func market() -> void:
	_app("Elden Ele", "2. el araç ilanları")
	var tabs := []
	for t in [["al", "İlanlar (%d)" % Game.s.market.filter(func(c): return not c.has("yuz")).size()], ["sat", "Benimkiler (%d)" % Game.s.garage.size()]]:
		var b: Button = m.button(t[1], func():
			tab = t[0]
			m.go("market"), m.YELLOW if tab == t[0] else BEIGE)
		b.custom_minimum_size.y = 84
		tabs.append(b)
	m.body.add_child(m.row(tabs, 10))
	if tab == "sat":
		if Game.shut():
			m.body.add_child(m.card([m.label("Garajın kapalı, alıcı gelmez.", 32, m.RED, true), m.button("Garajı aç", func():
				Game.set_shut(false)
				m.draw_screen(), m.GREEN)], Color("fbe9e4")))
		_mine()
		m.nav("market")
		return
	# İlk arabada para az: önce ucuz ilanlar gelsin.
	if m.guide.active() and Game.s.guide <= 3 and not m.has_meta("cheap"):
		m.set_meta("cheap", true)
		order = 1
	var sorts := []
	for i in 3:
		var b: Button = m.button(["Yeni", "Ucuzdan", "Az km"][i], func():
			order = i
			m.draw_screen(), m.PETROL if order == i else BEIGE)
		b.custom_minimum_size.y = 68
		b.add_theme_font_size_override("font_size", 28)
		sorts.append(b)
	m.body.add_child(m.row(sorts, 10))
	var list: Array = Game.s.market.filter(func(c): return not c.has("yuz")) # Dede ilan vermez
	if order > 0:
		list.sort_custom(func(a, b): return a.ask < b.ask if order == 1 else a.km < b.km)
	if list.is_empty():
		m.body.add_child(m.label("Bugünlük ilan kalmadı. Yarın sabah yenileri gelir."))
	for c in list:
		var v := _lines([m.label(m.model_name(c), 38, m.INK, true), m.label("%s, %s" % [m.km(c), String(c.color).to_lower()], 30, m.MUTED),
			m.label(Data.money(c.ask), 44, m.RED, true), m.row([m.label("%s, %s" % [Satici.who(c), Satici.stars(c).to_lower()], 27, m.MUTED), m._right(m.label(rate(c.model), 28, rate_ink(c.model), true))])])
		if c.has("nadir"):
			v.add_child(m.label(Satici.badge(c), 27, Color("b8860b"), true))
		m.body.add_child(m.card([m.row([photo(c, Vector2(300, 192)), v], 22),
			m.button("Satıcı ilanı kaldırdı" if c.gone else ("İlana bak" if not c.loc else "İlana bak   (konum geldi)"), func(): m.go("ad", c), m.PETROL, not c.gone)]))
	m.nav("market")
	m.tip("ads", "Necati Usta", "Beğendiğin ilana gir, satıcıya mesaj at, konumunu iste. Sonra yanına gidip arabaya kendi gözünle bak.\n\nEmekli ile memur çoğu zaman doğruyu söyler. Galericinin “kusursuz” dediği arabaya iki kere bak! Satıcının yıldızına da bak.\n\nFotoğraf atmayan, şasi vermeyen, yerini söylemeyip kapora isteyen varsa kaç!")

## Senin arabaların: ilan ver, gelen teklifleri gör.
func _mine() -> void:
	if Game.s.garage.is_empty():
		m.body.add_child(m.label("Satacak araban yok. İlanlardan bir araba bul.", 36))
	for c in Game.s.garage:
		var v := _lines([m.label(m.model_name(c), 38, m.INK, true), m.label("%d beygir, %s" % [roundi(Game.power(c)), m.km(c)], 30, m.MUTED),
			m.label("İlanda: " + Data.money(c.listed) if c.listed > 0 else "İlanda değil", 34, m.GREEN if c.listed > 0 else m.MUTED, true)])
		var b: Button
		if Game.gifted(c):
			b = m.button("Emanet araba, ustanın" if c.get("emanet", false) else "Hediye araban, satılmaz", Callable(), m.PETROL, false)
		elif c.has("tamir"):
			b = m.button("Necati Usta'da, önce onu al", Callable(), m.PETROL, false)
		elif c.listed > 0:
			b = m.button("%d alıcı geliyor" % c.buyers.size() if c.buyers.size() > 0 else "İlanda, bekleniyor", func(): m.go("buyers", c), m.GREEN)
		else:
			b = m.button("İlan ver", func():
				m.offer_val = 0
				m.go("sell", c), m.PETROL)
		m.body.add_child(m.card([m.row([photo(c, Vector2(300, 192)), v], 22), m.row([b, m.button("Şasi sorgula", func(): open_vin(c), BEIGE)])] + ([m.button("Satıcı kusur gizlemiş: hesabını sor", func(): m.go("hesap", c), m.RED)] if Satici.cheated(c) else [])))

# --- İlan sayfası ---
func ad() -> void:
	var c: Dictionary = m.cur
	m.body.add_child(photo(c, Vector2(0, 400)))
	var small := []
	for a in [PI, PI / 2 + 0.6, -0.55]:
		var p := photo(c, Vector2(0, 150), a)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		small.append(p)
	m.body.add_child(m.row(small, 10))
	m.body.add_child(m.label("%s, %s" % [m.model_name(c), _boast(c)], 40, m.INK, true))
	if c.has("nadir"):
		m.body.add_child(m.label(Satici.badge(c), 34, Color("b8860b"), true))
	m.body.add_child(m.row([m.label(Data.money(c.ask), 52, m.RED, true), m._right(m.label(street(c) if c.loc else "Konum: mesajla iste", 30, m.MUTED))]))
	var told: Array = c.told
	var d: Dictionary = Data.MODELS[c.model]
	var rows := []
	for q in [["İlan no", "%d" % (1048000 + int(c.id) * 37)], ["Yıl", str(c.year)], ["Kilometre", m.km(c)], ["Renk", c.color], ["Motor gücü", "%d beygir" % d.hp],
			["Çekiş", "Arkadan itiş" if d.drive == "R" else "Önden çekiş"], ["Vites", "Düz"], ["Fren", Game.aids(c)], ["Hasar durumu", "Satıcı: " + ("hatasız" if told.is_empty() else Game.names(told))], ["Muayene", Bakim.ad_text(c)], ["Kimden", Satici.who(c)], ["Puanı", Satici.stars(c)], ["Piyasa", rate(c.model)]]:
		var a: Label = m.label(q[0], 31, m.MUTED)
		a.size_flags_stretch_ratio = 0.55
		rows.append(m.row([a, m.label(q[1], 31, m.INK, true)]))
	m.body.add_child(m.card(rows))
	m.body.add_child(m.card([m.label("Açıklama", 34, m.INK, true), m.label(Satici.line(c), 33)]))
	m.foot.add_child(m.button("Geri", func(): m.go("market"), m.PETROL))
	if c.vin_known:
		m.foot.add_child(m.button("Şasi sorgula", func(): open_vin(c), BEIGE))
	m.foot.add_child(m.button("Mesajlar" if not c.chat.is_empty() else "Mesaj at", func(): m.go("chat", c), m.GREEN))

func _boast(c: Dictionary) -> String:
	if c.has("who"):
		return ["acil", "kelepir", "ihtiyaçtan", "bugün gider"][int(c.id) % 4]
	if Data.SELLERS[c.seller].honest < 0.5:
		return ["hastasına", "dosta gider", "böylesi yok", "kaçmaz"][int(c.id) % 4]
	return ["sahibinden", "temiz kullanılmış", "ihtiyaçtan", "aile arabası"][int(c.id) % 4]

# --- Mesajlaşma ---
func _bubble(t: String, mine: bool) -> void:
	var p: PanelContainer = m.card([m.label(t, 34)], Color("d5ecc9") if mine else Color.WHITE)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio = 4
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.body.add_child(m.row([gap, p] if mine else [p, gap], 0))

func chat() -> void:
	var c: Dictionary = m.cur
	_app(Satici.who(c), "%s, %s" % [m.model_name(c), Data.money(c.ask)])
	if c.chat.is_empty() and typing == "":
		m.body.add_child(m.label("Aşağıdan bir mesaj seç, gönder.", 32, m.MUTED))
	for q in c.chat:
		_bubble(q[1], true)
		_bubble(q[2], false)
	if typing != "":
		_bubble(Data.ASKS[typing], true)
		_bubble("yazıyor...", false)
	if c.has("kacti"):
		m.body.add_child(m.card([m.label("Dolandırıldın! %s gitti." % Data.money(c.verilen), 34, m.RED, true), m.label("Arabasını göstermeyen, şasisini vermeyen birine kapora gönderilmez. Şikâyet edersen belki yakalanır.", 30), m.button("Şikâyet sayfası", func(): m.go("dava"), m.YELLOW)], Color("fbe9e4")))
	elif c.has("kapora") and not c.has("verilen"):
		m.body.add_child(m.button("Kapora gönder: %s" % Data.money(c.kapora), deposit.bind(c), Color("e6d9b8")))
	if c.loc:
		m.body.add_child(m.row([m.button("Yol tarifi", func(): guide(c), m.YELLOW), m.button("Taksiyle git: %s" % Data.money(Game.taxi_cost(Game.far_of(m.outside.here(), City.spot(c.spot).pos))), func(): taxi(c), BEIGE)]))
	var asked: Array = c.chat.map(func(q): return q[0])
	for id in Data.ASKS:
		if id in asked or typing != "" or c.has("kacti"):
			continue
		var b: Button = m.button(Data.ASKS[id], send.bind(c, id), Color("cfe3da"))
		b.custom_minimum_size.y = 80
		b.add_theme_font_size_override("font_size", 31)
		m.body.add_child(b)
	m.foot.add_child(m.button("İlana dön", func(): m.go("ad", c), m.PETROL))
	if c.vin_known:
		m.foot.add_child(m.button("Şasi sorgula", func(): open_vin(c), BEIGE))

func deposit(c: Dictionary) -> void:
	m.ask("Kapora gönder", "%s, %s hesabına gidecek. Arabayı görmeden gönderilen para geri gelmeyebilir." % [Data.money(c.kapora), Satici.who(c)], [["Vazgeç", Callable()], ["Gönder", func():
		match Satici.send_deposit(c):
			"cash":
				m.toast("Paran yetmiyor.")
			"kacti":
				m.play("bad")
			"ok":
				m.play("cash")
		m.draw_screen()
		_bottom()]])

func send(c: Dictionary, id: String) -> void:
	if typing != "":
		return
	typing = id
	m.draw_screen()
	_bottom()
	await get_tree().create_timer(0.9).timeout
	typing = ""
	if not Game.awake_ok():
		m.toast("%s bu saatte uyuyor. Sabah sekizden sonra yaz." % Satici.who(c), 3)
		if m.screen == "chat":
			m.draw_screen()
		return
	Game.message(c, id)
	m.play("mesaj")
	if m.screen == "chat" and m.cur == c:
		m.draw_screen()
		_bottom()

func _bottom() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	m.scroll.scroll_vertical = 99999

func guide(c: Dictionary) -> void:
	var o: Outside = m.outside
	o.set_goal(City.spot(c.spot).pos, "%s, %s" % [Satici.who(c), street(c)])
	o.enter()
	m.toast("Haritadaki mavi yolu izle: " + street(c), 3)

func taxi(c: Dictionary) -> void:
	if Game.s.cash < Game.taxi_cost(Game.far_of(m.outside.here(), City.spot(c.spot).pos)):
		m.toast("Taksiye paran yetmiyor.")
		return
	m.outside.taxi(City.spot(c.spot).pos, street(c))

# --- Şasi sorgu ---
func open_vin(c: Dictionary) -> void:
	vin_from = m.screen
	m.go("vin", c)

func vin() -> void:
	var c: Dictionary = m.cur
	_app("Şasi Sorgu", "Resmî kayıtlar")
	var mine: bool = c in Game.s.garage
	if not c.vin_known and not mine:
		m.body.add_child(m.label("Şasi numarası lazım. Satıcıdan iste ya da arabanın camının önünden oku.", 34))
	else:
		m.body.add_child(m.card([m.label("Şasi no", 28, m.MUTED), m.label(c.vin, 42, m.INK, true), m.label(m.model_name(c), 30, m.MUTED)], Color.WHITE))
		var docs := [m.label("Muayene ve sigorta", 36, m.INK, true)]
		for k in ["muayene", "sigorta"]:
			docs.append(m.row([m.label(k.capitalize(), 31, m.MUTED), m._right(m.label(Bakim.text(c, k), 31, m.GREEN if Bakim.valid(c, k) else m.RED, true))]))
		if not Bakim.valid(c, "muayene"):
			docs.append(m.label("Muayenesiz araba ceza yer, satarken de ucuza gider.", 28, m.MUTED))
		m.body.add_child(m.card(docs))
		if c.q.size() < Data.QUERIES.size() - 1:
			m.body.add_child(m.button("Hepsini sorgula: %s" % Data.money(Data.QUERY_ALL), _ask.bind(c, "hepsi"), m.YELLOW))
		for id in Data.QUERIES:
			var q: Dictionary = Data.QUERIES[id]
			if c.q.has(id):
				var bad: bool = q.finds.any(func(d): return d in c.defects and not Game._off_record(c, d))
				var items := [m.label(q.name, 36, m.RED if bad else m.GREEN, true)]
				for l in c.q[id]:
					items.append(m.label(l, 31))
				m.body.add_child(m.card(items))
			else:
				var b: Button = m.button(Data.money(q.cost), _ask.bind(c, id), m.PETROL)
				b.size_flags_horizontal = Control.SIZE_FILL
				b.custom_minimum_size = Vector2(220, 88)
				m.body.add_child(m.card([m.row([_lines([m.label(q.name, 36, m.INK, true), m.label(q.about, 28, m.MUTED)]), b])]))
	m.foot.add_child(m.button("Geri", back_vin, m.PETROL))

func back_vin() -> void:
	if vin_from == "haggle" and m.outside.talk.is_empty():
		vin_from = "market"
	m.go(vin_from)

func _ask(c: Dictionary, id: String) -> void:
	var n: int = c.known.size()
	if Game.query(c, id):
		m.play("bad" if c.known.size() > n else "good")
		m.draw_screen()
		if c.known.size() > n:
			m.toast("Kayıtlarda bir şey çıktı! Bulgularına eklendi.", 3)
	else:
		m.toast("Paran yetmiyor.")
