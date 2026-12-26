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
	return World.PARK[c.spot][4]

# --- İlan listesi ---
func market() -> void:
	_app("Elden Ele", "2. el araç ilanları")
	var tabs := []
	for t in [["al", "İlanlar (%d)" % Game.s.market.size()], ["sat", "Benimkiler (%d)" % Game.s.garage.size()]]:
		var b: Button = m.button(t[1], func():
			tab = t[0]
			m.go("market"), m.YELLOW if tab == t[0] else BEIGE)
		b.custom_minimum_size.y = 84
		tabs.append(b)
	m.body.add_child(m.row(tabs, 10))
	if tab == "sat":
		_mine()
		m.nav("market")
		return
	var sorts := []
	for i in 3:
		var b: Button = m.button(["Yeni", "Ucuzdan", "Az km"][i], func():
			order = i
			m.draw_screen(), m.PETROL if order == i else BEIGE)
		b.custom_minimum_size.y = 68
		b.add_theme_font_size_override("font_size", 28)
		sorts.append(b)
	m.body.add_child(m.row(sorts, 10))
	var list: Array = Game.s.market.duplicate()
	if order > 0:
		list.sort_custom(func(a, b): return a.ask < b.ask if order == 1 else a.km < b.km)
	if list.is_empty():
		m.body.add_child(m.label("Bugünlük ilan kalmadı. Günü bitir, yarın yenileri gelir."))
	for c in list:
		var v := _lines([m.label(m.model_name(c), 38, m.INK, true), m.label("%s, %s" % [m.km(c), String(c.color).to_lower()], 30, m.MUTED),
			m.label(Data.money(c.ask), 44, m.RED, true), m.label(Data.SELLERS[c.seller].name, 30, m.MUTED)])
		m.body.add_child(m.card([m.row([photo(c, Vector2(300, 192)), v], 22),
			m.button("Satıcı ilanı kaldırdı" if c.gone else ("İlana bak" if not c.loc else "İlana bak   (konum geldi)"), func(): m.go("ad", c), m.PETROL, not c.gone)]))
	m.nav("market")
	m.tip("market", "Necati Usta", "Beğendiğin ilana gir, satıcıya mesaj at, konumunu iste. Sonra yanına gidip arabaya kendi gözünle bak.\n\nEmekli ile memur çoğu zaman doğruyu söyler. Galericinin “kusursuz” dediği arabaya iki kere bak!")

## Senin arabaların: ilan ver, gelen teklifleri gör.
func _mine() -> void:
	if Game.s.garage.is_empty():
		m.body.add_child(m.label("Satacak araban yok. İlanlardan bir araba bul.", 36))
	for c in Game.s.garage:
		var v := _lines([m.label(m.model_name(c), 38, m.INK, true), m.label("%d beygir, %s" % [roundi(Game.power(c)), m.km(c)], 30, m.MUTED),
			m.label("İlanda: " + Data.money(c.listed) if c.listed > 0 else "İlanda değil", 34, m.GREEN if c.listed > 0 else m.MUTED, true)])
		var b: Button
		if c.listed > 0:
			b = m.button("%d teklif var" % c.buyers.size() if c.buyers.size() > 0 else "Teklif bekleniyor", func(): m.go("buyers", c), m.GREEN)
		else:
			b = m.button("İlan ver", func():
				m.offer_val = 0
				m.go("sell", c), m.PETROL)
		m.body.add_child(m.card([m.row([photo(c, Vector2(300, 192)), v], 22), m.row([b, m.button("Şasi sorgula", func(): open_vin(c), BEIGE)])]))

# --- İlan sayfası ---
func ad() -> void:
	var c: Dictionary = m.cur
	m.body.add_child(photo(c, Vector2(0, 520)))
	var small := []
	for a in [PI, PI / 2 + 0.6, -0.55]:
		var p := photo(c, Vector2(0, 190), a)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		small.append(p)
	m.body.add_child(m.row(small, 10))
	m.body.add_child(m.label("%s, %s" % [m.model_name(c), _boast(c)], 40, m.INK, true))
	m.body.add_child(m.row([m.label(Data.money(c.ask), 52, m.RED, true), m._right(m.label(street(c) if c.loc else "Konum: mesajla iste", 30, m.MUTED))]))
	var told: Array = c.told
	var d: Dictionary = Data.MODELS[c.model]
	var rows := []
	for q in [["İlan no", "%d" % (1048000 + int(c.id) * 37)], ["Yıl", str(c.year)], ["Kilometre", m.km(c)], ["Renk", c.color], ["Motor gücü", "%d beygir" % d.hp],
			["Çekiş", "Arkadan itiş" if d.drive == "R" else "Önden çekiş"], ["Vites", "Düz"], ["Hasar durumu", "Satıcı: " + ("hatasız" if told.is_empty() else Game.names(told))], ["Kimden", Data.SELLERS[c.seller].name]]:
		var a: Label = m.label(q[0], 31, m.MUTED)
		a.size_flags_stretch_ratio = 0.55
		rows.append(m.row([a, m.label(q[1], 31, m.INK, true)]))
	m.body.add_child(m.card(rows))
	m.body.add_child(m.card([m.label("Açıklama", 34, m.INK, true), m.label(Data.SELLERS[c.seller].line, 33)]))
	m.foot.add_child(m.button("Geri", func(): m.go("market"), m.PETROL))
	if c.vin_known:
		m.foot.add_child(m.button("Şasi sorgula", func(): open_vin(c), BEIGE))
	m.foot.add_child(m.button("Mesajlar" if not c.chat.is_empty() else "Mesaj at", func(): m.go("chat", c), m.GREEN))

func _boast(c: Dictionary) -> String:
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
	_app(Data.SELLERS[c.seller].name, "%s, %s" % [m.model_name(c), Data.money(c.ask)])
	if c.chat.is_empty() and typing == "":
		m.body.add_child(m.label("Aşağıdan bir mesaj seç, gönder.", 32, m.MUTED))
	for q in c.chat:
		_bubble(q[1], true)
		_bubble(q[2], false)
	if typing != "":
		_bubble(Data.ASKS[typing], true)
		_bubble("yazıyor...", false)
	if c.loc:
		m.body.add_child(m.row([m.button("Yol tarifi", func(): guide(c), m.YELLOW), m.button("Taksiyle git: %s" % Data.money(Game.TAXI), func(): taxi(c), BEIGE)]))
	var asked: Array = c.chat.map(func(q): return q[0])
	for id in Data.ASKS:
		if id in asked or typing != "":
			continue
		var b: Button = m.button(Data.ASKS[id], send.bind(c, id), Color("cfe3da"))
		b.custom_minimum_size.y = 80
		b.add_theme_font_size_override("font_size", 31)
		m.body.add_child(b)
	m.foot.add_child(m.button("İlana dön", func(): m.go("ad", c), m.PETROL))
	if c.vin_known:
		m.foot.add_child(m.button("Şasi sorgula", func(): open_vin(c), BEIGE))

func send(c: Dictionary, id: String) -> void:
	if typing != "":
		return
	typing = id
	m.draw_screen()
	_bottom()
	await get_tree().create_timer(0.9).timeout
	typing = ""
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
	o.set_goal(City.spot(c.spot).pos, "%s, %s" % [Data.SELLERS[c.seller].name, street(c)])
	o.enter()
	m.toast("Haritadaki mavi yolu izle: " + street(c), 3)

func taxi(c: Dictionary) -> void:
	if Game.s.cash < Game.TAXI:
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
