class_name Bonds
## Sevgili ve kafe dostluğu: kurallar ve konuşmalar. Durum Game.s.love ve Game.s.cafe içindedir.

const LOVE := {"met": false, "name": "Elif", "pts": 0, "next": 0, "state": "", "paid": false, "done": [], "asked": [], "gift": false, "glow": 0, "ring": false, "engaged": false, "dates": 0}
const CAFE := {"pts": 0, "talk": 0, "ate": 0, "asked": [], "deal": {}, "next": 2, "bought": 0, "hint": 0}
## [puan, unvan]
const LOVE_STEPS := [[0, "Yeni tanıştınız"], [15, "Birbirinizi tanıyorsunuz"], [35, "Sevgilisiniz"], [70, "Ciddi ilişki"]]
const CAFE_STEPS := [[0, "Müşteri"], [12, "Tanıdık"], [35, "Dost"], [70, "Aileden biri"]]
const EVERY := 3 # Nazar'da üç günde bir
const READY := 780 # 13:00
const HAIR := 1500
const FLOWER := 500
const RING := 150000
const MENU := [["Çay", 40, 1], ["Türk kahvesi", 120, 1], ["Latte ve kruvasan", 260, 2], ["Pasta", 320, 2], ["Kahvaltı tabağı", 550, 2]]
const SPOTS := {"sahil": "Sahil", "park": "Çeşme Meydanı", "kafe": "Züleyha Sare Kafe"}

## [soru, [[cevap, puan, karşılık], ...]]
const TALKS := [
	["Bütün gün arabalarla uğraşıyorsun, sıkılmıyor musun?", [["Her arabanın bir hikâyesi var, onu seviyorum.", 4, "Ne güzel anlattın, gözlerin parlıyor."], ["Seni görünce hepsini unutuyorum.", 3, "Hemen de lafı bana getirdin!"], ["Para var işin ucunda.", 0, "Hım, anladım."]]],
	["Küçükken ne olmak istiyordun?", [["Tamirci! Oyuncaklarımı hep söküp takardım.", 4, "Demek o zamandan belliymiş."], ["Pilot, ama uçaktan korkuyorum.", 3, "Ha ha, dünyada ilk olurdun!"], ["Hatırlamıyorum.", 0, "Hiç mi hatırlamıyorsun?"]]],
	["Annem seni merak ediyor, bir gün tanışır mısınız?", [["Çok isterim, elim boş da gelmem.", 5, "Çok sevinecek, sağ ol."], ["Olur ama biraz heyecanlanırım.", 3, "Merak etme, seni sever."], ["Daha erken bence.", 0, "Peki, sen bilirsin."]]],
	["Sence en önemli şey ne, bir insanda?", [["Dürüstlük. Gerisi hallolur.", 5, "Ben de öyle düşünüyorum."], ["Güler yüz.", 3, "Güzel cevap, sende var ondan."], ["İyi araba kullanması.", 1, "Ha ha, tam senlik cevap."]]],
	["Müşterilerden biri seni çok kızdırdı mı hiç?", [["Kızdım ama sustum. Kalp kırmak kolay.", 4, "Sabırlı olman çok hoş."], ["Kızdım, sonra çay ısmarladım barıştık.", 4, "İşte bu! Çay her şeyi çözer."], ["Kapıyı gösterdim!", 0, "Aa, biraz sert olmuş."]]],
	["Saçım nasıl olmuş? Nazar abla kısaltalım dedi.", [["Çok yakışmış, yüzün açılmış.", 4, "Teşekkür ederim, içim rahatladı."], ["Sana her hâli yakışıyor.", 3, "Sağ ol, tatlısın."], ["Değişiklik mi var?", -1, "Fark etmedin mi yani?"]]],
	["Hafta sonu ne yapsak?", [["Sahilde yürür, balık ekmek yeriz.", 4, "Harika fikir, denizi özledim."], ["Sen ne istersen onu yapalım.", 3, "Peki, bir düşüneyim!"], ["İşim var galiba.", -1, "Yine mi iş?"]]],
	["Bir araba alsam bana ne önerirsin?", [["Küçük ve sağlam bir şey, kendim bakarım.", 4, "O zaman bakım da benden kurtuldu!"], ["Önce birlikte bakalım, acele etmeyelim.", 4, "Ustayla araba bakmak, ne şans."], ["En hızlısını!", 1, "Ben trafikte kırkla gidiyorum ama."]]],
	["Bugün çok yoruldum aslında.", [["Anlat bakalım, dinliyorum.", 5, "Böyle dinlemen bile iyi geldi."], ["Gel oturalım, bir çay içelim.", 4, "Tam ihtiyacım olan şey."], ["Ben de yoruldum.", 0, "İkimiz de yorgunuz desene."]]],
	["Mahalleli seni konuşuyor, haberin var mı?", [["İyi konuşuyorlarsa ne mutlu bana.", 4, "İyi konuşuyorlar, merak etme."], ["Senin yanında olduğum içindir.", 3, "Ay, kızarttın beni."], ["Ne derlerse desinler.", 1, "Biraz umursa bence."]]],
	["Çocukluğundan özlediğin bir şey var mı?", [["Dedemin arabasında radyo dinlemek.", 5, "Çok güzel bir anı bu."], ["Mahallede top oynamak.", 4, "Ben de ip atlamayı özledim."], ["Yok, şimdi iyiyim.", 1, "O da güzel tabii."]]],
	["Benimle ilgili en sevdiğin şey ne?", [["Yanında kendim olabiliyorum.", 5, "Bunu duymak çok güzel."], ["Gülüşün.", 4, "Bak, yine güldürdün."], ["Düşünmem lazım.", -1, "Düşün bakalım sen."]]],
	["İleride nasıl bir ev istersin?", [["Küçük bahçeli, bir de garajı olsun.", 4, "Garaj şart tabii! Bahçe benim ama."], ["Deniz gören bir ev.", 4, "Sabah kahvesi deniz karşısında, tamam."], ["Garajda yatıyorum, fark etmez.", 1, "Ha ha, orayı değiştireceğiz!"]]],
	["Beni ilk gördüğünde ne düşündün?", [["Kalbim biraz hızlandı, saklayamam.", 5, "Benimki de hızlanmıştı."], ["Ne kadar güler yüzlü biri dedim.", 4, "Sen de çok kibardın."], ["Kuaför pahalıymış dedim.", 0, "Ha ha, olmadı bu!"]]]]

const CHATS := [
	["Hoş geldin! Yeni açtım burayı, nasıl buldun?", [["Eline sağlık, çok sıcak bir yer olmuş.", 4, "Sağ ol, her köşesini kendim yaptım."], ["Çay güzelse yine gelirim.", 2, "Çayıma güveniyorum!"], ["Biraz pahalı.", 0, "Malzemenin iyisini alıyorum ama."]]],
	["Garaj işleri nasıl gidiyor?", [["Dürüst olunca ağır ama sağlam gidiyor.", 4, "Benim işim de öyle, müşteri lezzeti unutmuyor."], ["Şükür, dönüyor.", 3, "Çok şükür, bereketi olsun."], ["Sorma, zarar ettim.", 2, "Olur öyle, bir kahve iç kendine gel."]]],
	["Pastayı annemin tarifiyle yapıyorum, bir tat bakalım.", [["Ellerine sağlık, annene selam söyle.", 5, "Söylerim, çok sevinir."], ["Gerçekten güzelmiş.", 3, "Afiyet olsun!"], ["Ben tatlı sevmem.", 0, "Aa, o zaman tuzlu yapayım sana."]]],
	["Buraya hep hâli vakti yerinde insanlar geliyor, hepsi arabasından konuşuyor.", [["Satmak isteyen olursa beni ansın.", 4, "Aklımda, ilk seni ararım."], ["Ne arabalar vardır kim bilir.", 3, "Bir görsen, kapının önü galeri gibi."], ["Zengin işi.", 1, "Hepsi iyi insanlar vallahi."]]],
	["Bugün garson gelmedi, tek başıma kaldım.", [["Bardakları ben toplayayım.", 5, "Ayy, çok sağ ol, hayatımı kurtardın."], ["Kolay gelsin, acelem yok benim.", 3, "Sağ ol anlayışın için."], ["Çayım gecikmesin de.", -1, "Peki, getiriyorum."]]],
	["Neden herkes sana güveniyor biliyor musun?", [["Kusuru saklamam, ondandır.", 5, "Aynen öyle. Ben de müşterilerime seni anlatıyorum."], ["Güler yüzden galiba.", 3, "O da var tabii."], ["Benden iyisi yok!", 0, "Ha ha, mütevazılık da çok."]]],
	["Kafeyi büyütsem mi, ne dersin?", [["Önce hesabını yap, yavaş yavaş büyü.", 5, "Esnaf aklı işte, doğru söylüyorsun."], ["Büyüt, ben de yardım ederim.", 4, "Sözünü unutmam bak!"], ["Boş ver.", 0, "Hayal kurdurmuyorsun ki."]]],
	["Arkadaşlarım araba alırken hep kandırılıyor.", [["Bana gönder, bedavaya bakarım.", 5, "Çok iyisin, söyleyeceğim onlara."], ["Ekspertizsiz almasınlar.", 3, "Not ettim bunu."], ["Onlar da dikkat etsin.", 0, "Herkes anlamıyor ki."]]],
	["Seninle konuşmak iyi geliyor, abim gibi oldun.", [["Ne zaman istersen buradayım.", 5, "Bilmek yetiyor, sağ ol."], ["Sen de bizim mahallenin kızısın.", 4, "Mahalle gibisi yok."], ["Eyvallah.", 2, "Eyvallah!"]]]]

const FOLK := ["Doktor Aslı Hanım", "Mimar Kerem Bey", "Avukat Sevda Hanım", "Fabrikatör Nihat Bey", "Diş hekimi Pınar Hanım", "Otelci Rauf Bey", "Pilot Demir Bey"]
const WHY := ["yenisini aldı, bunu bir an önce elden çıkarmak istiyor", "yurt dışına taşınıyor, acele satıyor", "evin önünde yer kalmadı, satacak", "artık kullanmıyor, garajda yatıyor", "çocuk olunca aile arabasına geçti"]
const LUX := ["firtina", "atmaca", "lodos", "doruk", "akbaba", "makam", "kasirga", "karayel", "yayla"]

static func love() -> Dictionary:
	return Game.s.love

static func cafe() -> Dictionary:
	return Game.s.cafe

static func _step(list: Array, pts: float) -> int:
	var r := 0
	for i in list.size():
		if pts >= list[i][0]:
			r = i
	return r

static func love_step() -> int:
	return _step(LOVE_STEPS, love().pts)

static func love_title() -> String:
	return "Evlisiniz" if Aile.married() else "Nişanlısınız" if love().engaged else LOVE_STEPS[love_step()][1]

static func cafe_step() -> int:
	return _step(CAFE_STEPS, cafe().pts)

static func cafe_title() -> String:
	return CAFE_STEPS[cafe_step()][1]

static func _add(q: Dictionary, n: int) -> void:
	q.pts = clampi(int(q.pts) + n, 0, 100)

static func with_me() -> bool:
	return love().state == "yanimda"

static func at_salon() -> bool:
	return love().state == "kuafor" and Game.open("kuafor")

## Kuaförde tanışma: bugün hemen gezilebilir.
static func meet() -> void:
	var l := love()
	l.met = true
	l.state = "kuafor"
	l.next = Game.s.day + EVERY
	Game.s.xp += 10
	Game.commit()

static func rename(t: String) -> bool:
	var w := " ".join(t.replace("\n", " ").strip_escapes().split(" ", false)).left(14).strip_edges()
	if w == "":
		return false
	for q in Game.s.chats:
		if q.who == love().name and q.car == -1:
			q.who = w
	love().name = w
	Game.commit()
	return true

static func pay_hair() -> bool:
	var l := love()
	if l.paid or not Game.pay(HAIR, "gezme"):
		return false
	l.paid = true
	_add(l, 3)
	Game.commit()
	return true

static func pick_up() -> void:
	var l := love()
	l.state = "yanimda"
	l.done = []
	l.gift = false
	Game.commit()

static func flower() -> bool:
	var l := love()
	if l.gift or not Game.pay(FLOWER, "gezme"):
		return false
	l.gift = true
	_add(l, 2)
	Game.commit()
	return true

## Sorulmamış bir soru; hepsi bitince baştan.
static func ask(q: Dictionary, list: Array, tries := 0) -> int:
	var left := range(list.size()).filter(func(i): return not i in q.asked.map(func(x): return int(x)))
	if left.is_empty():
		q.asked = []
		return ask(q, list, 1)
	var i: int = left[0] if q == cafe() and tries == 0 else left[Game.rng.randi() % left.size()]
	q.asked.append(i)
	return i

static func answer(pts: int) -> void:
	_add(love(), ceili(pts / 2.0))

## Buluşma bitti: bir yerde bir kere puan verir, moral yarına kadar sürer.
static func date_done(spot: String) -> void:
	var l := love()
	if not spot in l.done:
		l.done.append(spot)
		_add(l, 1)
	l.dates += 1
	l.glow = Game.s.day + 1
	Game.s.xp += 8
	Game.tick(30)
	Game.commit()

static func take_home() -> void:
	var l := love()
	l.state = ""
	l.paid = false
	l.next = maxi(l.next, Game.s.day + 2)
	Game.commit()

static func glowing() -> bool:
	return love().glow >= Game.s.day

static func buy_ring() -> bool:
	var l := love()
	if l.ring or love_step() < 3 or not Game.pay(RING, "gezme"):
		return false
	l.ring = true
	Game.commit()
	return true

static func propose() -> bool:
	var l := love()
	if not l.ring or l.engaged:
		return false
	l.engaged = true
	l.pts = 100
	Game.s.xp += 120
	Game.post("Züleyha Sare", "Duydum, nişanlanmışsınız! Çok mutlu oldum. Pasta benden, ikinizi de bekliyorum.")
	Game.post("Bakkal Hüseyin", "Hayırlı olsun evlat! Allah tamamına erdirsin.")
	Game.commit()
	return true

# --- Kafe ---
static func order(i: int) -> bool:
	var q: Array = MENU[i]
	if not Game.pay(q[1], "gezme"):
		return false
	if cafe().ate != Game.s.day:
		cafe().ate = Game.s.day
		_add(cafe(), q[2])
	Game.tick(15)
	Game.commit()
	return true

## Sevgiliye ısmarlama.
static func treat(i: int) -> bool:
	if not Game.pay(MENU[i][1] * 2, "gezme"):
		return false
	_add(love(), MENU[i][2])
	Game.commit()
	return true

static func can_chat() -> bool:
	return cafe().talk != Game.s.day

static func chatted(pts: int) -> void:
	cafe().talk = Game.s.day
	_add(cafe(), ceili((pts + 1) / 2.0))
	Game.tick(10)
	Game.commit()

## Lüks araba fırsatı: keseye göre, değerinin altında. Dostluk arttıkça ucuzlar ve kusurların hepsi söylenir.
static func make_deal() -> void:
	var purse: float = maxf(Game.s.cash, 250000.0) * 1.1
	var pool: Array = LUX.filter(func(k): return Data.MODELS[k].level <= Game.level() + 8)
	pool.append_array(["karayel", "yayla"])
	pool.sort_custom(func(a, b): return Data.MODELS[a].base < Data.MODELS[b].base)
	var fit := pool.filter(func(k): return Data.MODELS[k].base * 0.75 <= purse)
	var k: String = pool[0] if fit.is_empty() else fit[maxi(0, fit.size() - 1 - Game.rng.randi() % 3)]
	var c := Game.make_car()
	c.model = k
	var y: Array = Data.MODELS[k].years
	c.year = Game.rng.randi_range(int(lerpf(y[0], y[1], 0.5)), y[1])
	c.km = Game.rng.randi_range(40, 120) * 1000
	c.hp = 0
	c.erase("hp")
	var ok := ["dirt", "fog", "rims", "tires", "brakes", "lamp", "oil"]
	ok.shuffle()
	c.defects = ok.slice(0, Game.rng.randi_range(0, 2))
	c.told = c.defects.duplicate() if cafe_step() >= 2 or c.defects.size() < 2 else c.defects.slice(0, 1)
	c.known = c.told.duplicate()
	var off := 0.08 + 0.04 * cafe_step()
	c.ask = Game._round(Game.real_value(c) * (1.0 - off), 1000)
	c["kafe"] = true
	cafe().deal = {"c": c, "who": FOLK[Game.rng.randi() % FOLK.size()], "why": WHY[Game.rng.randi() % WHY.size()], "until": Game.s.day + 2}

static func deal_buy() -> String:
	var q: Dictionary = cafe().deal
	if q.is_empty():
		return "yok"
	if Game.full():
		return "full"
	if Game.s.cash < q.c.ask:
		return "cash"
	cafe().deal = {}
	cafe().bought += 1
	_add(cafe(), 3)
	Game._buy(q.c, q.c.ask)
	Game.commit()
	return "ok"

static func deal_no() -> void:
	cafe().deal = {}
	Game.commit()

## Her sabah.
static func morning(news: Array) -> void:
	var l := love()
	# Yeni oyuncuyu iki dükkân sırayla davet eder.
	if cafe().hint < 2:
		cafe().hint += 1
		if cafe().hint == 1 and not l.met:
			Game.post("Nazar", "Hayırlı işler komşu! Ben Nazar, garajının hemen arkasındaki bayan kuaförüyüm. Bir ara uğra, tanıştırmak istediğim biri var.")
		elif cafe().hint == 2 and cafe().talk == 0:
			Game.post("Züleyha Sare", "Merhaba! Çeşme Meydanı'nın karşısında kafe açtım. Bir çayımı içmeye gel, tanışalım. Müşterilerimin arabaları da pek güzel, bilgin olsun.")
	if l.state == "yanimda":
		take_home()
	elif l.state == "kuafor":
		l.state = ""
		if l.dates > 0:
			_add(l, -1)
		Game.post(l.name, "Dün gelemedin galiba, taksiyle döndüm. Başka zamana artık.")
	if Aile.married() or Aile.planned():
		l.next = Game.s.day + 1 # artık kuaförde değil, evde ya da düğün telaşında
	elif l.met and Game.s.day >= l.next:
		l.next = Game.s.day + EVERY
		l.state = "kuafor"
		l.paid = false
		Game.post(l.name, ["Bugün Nazar'da saçımı yaptırıyorum, 13:00'te biter. Beni alır mısın?", "Nazar ablanın yanındayım bugün. 13:00'ten sonra gelirsen gezeriz.", "Bugün kuaför günüm! 13:00'te çıkarım, gelirsen çok sevinirim."][Game.rng.randi() % 3])
	var k := cafe()
	if not k.deal.is_empty() and Game.s.day > k.deal.until:
		Game.post("Züleyha Sare", "%s arabayı başkasına sattı. Haber gelirse yine ilk sana söylerim." % k.deal.who)
		k.deal = {}
	if cafe_step() >= 1 and k.deal.is_empty() and Game.s.day >= k.next:
		k.next = Game.s.day + Game.rng.randi_range(5, 7) - cafe_step()
		make_deal()
		Game.post("Züleyha Sare", "Kafeye gelen %s %s. %s, temiz araba. Satın almak ister misin? Gel, kapının önünde bak." % [k.deal.who, k.deal.why, Data.MODELS[k.deal.c.model].name])
		news.append("Züleyha Sare sana uygun fiyatlı bir araba buldu: %s." % Data.MODELS[k.deal.c.model].name)
