class_name Aile
## Düğün, ortak ev ve çocuk: kurallar ve sözler. Durum Game.s.aile içindedir; sahneler Yuva ve Dugun'dedir.

const START := {"tier": -1, "wed": 0, "step": 0, "car": 0, "asked": false, "married": 0, "gift": 0, "own": false, "due": 0, "ate": 0, "flower": 0, "talk": 0, "done": [], "slept": 0, "visited": 0,
	"bread": "", "bread_day": 0, "sulk": "", "year": 0, "play": 0, "visit": 0, "help": 0, "out": 0, "cash": 0, "baby": {"state": "", "day": 0, "kim": "", "name": ""}}
## Düğünün boyu: masraf ve davetli. Takı masrafın bir kısmını geri getirir, kârı yoktur.
const TIERS := [
	{"name": "Sade nikâh", "cost": 75000, "guests": 40, "about": "Yakın akraba ve komşular, pasta ve çay."},
	{"name": "Salon düğünü", "cost": 250000, "guests": 150, "about": "Mahalle davetli. Yemek, müzik, halay."},
	{"name": "Dillere destan düğün", "cost": 650000, "guests": 400, "about": "Bütün şehir davetli, yıllarca konuşulur."}]
const WAIT := 3 # düğüne kadar gün
const DECOR := 2500 # gelin arabasının süsü
const OPEN := [780, 1380] # düğün salonu, düğün günü
const RENT := 25000
const PRICE := 1200000
const MONTH := 28
const BREAD := 30
const MORNING := 720
const BOUQUET := 500
const PEACE := 3000
const YEAR := 10000
const CHILD_AFTER := 5
const BIRTH := 30000
const GROW := 12
const POCKET := 200

const HOME_TALKS := [
	["Bugün ne yapalım, dışarı mı çıksak evde mi kalsak?", [["Seninle evde çay içelim.", 4, "En güzeli. Çayı koyuyorum hemen."], ["Sahile inelim, hava güzel.", 4, "Hemen hazırlanıyorum!"], ["İşim çok bu aralar.", 0, "Peki, kendini de yorma ama."]]],
	["Komşular seni sordu, arabalarına bakar mıymışsın.", [["Bakarım tabii, komşu sayılır.", 4, "Söylerim, çok sevinirler."], ["Uğrasınlar, çayımız var.", 4, "Ben de kek yaparım o zaman."], ["Randevu alsınlar.", 1, "Sen de tam esnaf oldun!"]]],
	["Salona yeni bir şey alsak mı, ne dersin?", [["Sen seç, zevkine güveniyorum.", 4, "O zaman hafta sonu bakmaya gideriz."], ["Birlikte bakalım.", 5, "İşte duymak istediğim buydu."], ["Böyle de iyi.", 1, "Doğru, fazla eşyaya gerek yok."]]],
	["Annem hafta sonu yemeğe bekliyor bizi.", [["Gideriz, tatlısını da ben alırım.", 5, "Annem seni benden çok sevecek bu gidişle."], ["Olur, özledim onu.", 4, "O da seni özlemiş."], ["Başka zaman olsa?", 0, "Peki, söylerim. Üzülür biraz."]]],
	["Garaj nasıl gidiyor, yoruluyor musun?", [["Yoruluyorum ama eve gelince geçiyor.", 5, "Ne güzel söyledin, sağ ol."], ["İyi gidiyor, çok şükür.", 4, "Çok şükür, bereketi bol olsun."], ["Sorma, çok yoğunum.", 1, "Otur biraz, ayaklarını uzat."]]],
	["Düğün fotoğraflarına bakıyordum, ne güzel gündü.", [["Hayatımın en güzel günüydü.", 5, "Benim de. Her gün aklımda."], ["Halayda ayağıma basmıştın.", 4, "Ha ha! O sendin, ben değil!"], ["Fotoğrafçı iyiydi.", 1, "Ha ha, bir o mu kaldı aklında?"]]]]
const SAY := {
	"gunaydin": ["Günaydın! Kahvaltı hazır, çay demlendi.", "Günaydın! Yumurtanı nasıl istersin?"],
	"hosgeldin": ["Hoş geldin! Yorulmuşsundur, geç otur.", "Hoş geldin! Ben de seni bekliyordum.", "Hoş geldin! Yemek ocakta, birazdan hazır."],
	"afiyet": ["Afiyet olsun! Hayırlı işler, akşama bekliyorum.", "Afiyet olsun! Bugün işin rast gitsin."],
	"ekmek": ["Ekmeği unutmamışsın! Sofra hazır, hemen oturalım."],
	"ekmek_var": ["Bu akşam ekmek lazım, unutma olur mu?"],
	"cicek": ["Bana mı? Çok güzel, hemen vazoya koyuyorum."],
	"kus": ["Bugün pek konuşasım yok."],
	"barisma": ["Tamam, barıştık. Ama bir daha unutma, olur mu?"],
	"yil": ["Hatırladın! İyi ki seninle evlenmişim."],
	"cocuk_evet": ["Ben de çok istiyorum! Evimiz iyice şenlenir."],
	"mujde": ["Sana bir müjdem var: bebeğimiz oluyor!"],
	"isim": ["Hoş geldin bebek! Adını ne koyalım?"],
	"uyuyor": ["Sessiz ol, bebek yeni uyudu."],
	"ilk": ["Burası artık bizim yuvamız. Hayırlı olsun bize."],
	"iyi_geceler": ["İyi geceler, yarın güzel bir gün olacak."]}
const NIKAH := [
	["bekir", "Değerli misafirler, hoş geldiniz! Bugün iki güzel insanın en mutlu günü."],
	["bekir", "Hiç kimsenin etkisi altında kalmadan, kendi isteğinizle evlenmeyi kabul ediyor musunuz?"]]
const EVET := "Evet! Kabul ediyorum!"
const KARAR := "Ben de sizi belediye başkanımızın verdiği yetkiyle karı koca ilan ediyorum. Mutluluklar!"
const TAKI := [["riza", "Allah bir yastıkta kocatsın."], ["zuleyha", "Çok mutlu olun! Pasta benden demiştim, sözümü tuttum."], ["nazar", "Maşallah, nazar değmesin size!"], ["haydar", "Hayırlı olsun! Bu da bizden, güle güle harcayın."], ["nurten", "Yuvanız şen olsun, çocuklar!"], ["necati", "Evlat, bugün seninle gurur duydum. Al bakalım, ustandan."]]
const KID := ["Baba, bana da araba tamir etmeyi öğretir misin?", "Baba, ben büyüyünce yarışçı olacağım!", "Bugün okulda herkese bizim garajı anlattım.", "Baba, bir tur atalım mı, ne olur!", "Ben saydım, tam kırmızı araba en hızlısı.", "Bana tornavidayı ver, ben tutarım!"]
const KID_PLAY := ["Yaşasın! Baba, bir daha!"]
const KID_GARAGE := ["Baba, sana yardıma geldim! Bu arabayı ben yıkadım, bak ne güzel parlıyor."]
const KID_HI := ["Baba, okul bitti, sana yardıma geldim! Ne yapalım?"]
const KID_THANKS := ["Teşekkür ederim baba! Dondurma alacağım."]

static func data() -> Dictionary:
	return Game.s.aile

static func planned() -> bool:
	return data().wed > 0 and data().married == 0

static func today() -> bool:
	return planned() and data().wed == Game.s.day

## Düğün günü, damatlık ve gelinlik üstünüzdeyken.
static func dressed() -> bool:
	return today() and data().step == 1

static func married() -> bool:
	return data().married > 0

static func days() -> int:
	return Game.s.day - int(data().married)

static func hall_open() -> bool:
	return today() and Game.s.time >= OPEN[0] and Game.s.time < OPEN[1]

static func can_plan() -> bool:
	return Bonds.love().engaged and not married() and not planned()

static func plan(i: int) -> String:
	if not can_plan():
		return "yok"
	if not Game.pay(TIERS[i].cost, "aile"):
		return "cash"
	data().tier = i
	data().wed = Game.s.day + WAIT
	data().step = 0
	data().asked = false
	data().car = 0
	Game.post(Bonds.love().name, "Salonu tuttuk, davetiyeler basıldı! Düğünümüz %d. gün, %s. Çok heyecanlıyım." % [data().wed, Data.DAYS[(Game.weekday() + WAIT) % 7]])
	Game.post("Nazar", "Düğün günü sabahtan dükkâna gel, hazırlık bende. Oradan birlikte salona geçersiniz.")
	Game.commit()
	return "ok"

static func decorate(c: Dictionary) -> bool:
	if not Game.pay(DECOR, "aile"):
		return false
	data().car = int(c.id)
	data().asked = true
	Game.commit()
	return true

static func is_bridal(c: Dictionary) -> bool:
	return today() and int(c.get("id", -1)) == int(data().car) and int(data().car) > 0

## Nazar'dan birlikte çıkılır.
static func fetch() -> void:
	data().step = 1
	Bonds.love().state = "yanimda"
	Bonds.love().done = Bonds.SPOTS.keys()
	Game.commit()

## Takılar: mahallede ne kadar seviliyorsan o kadar. Hiçbir zaman masrafı aşmaz.
static func gifts() -> int:
	var k := 0.6 + 0.0015 * Game.respect() + 0.03 * clampf(Game.rating(), 0.0, 5.0) + (0.04 if int(data().car) > 0 else 0.0)
	return Game._round(TIERS[data().tier].cost * minf(k, 0.94), 500)

static func marry() -> int:
	if not today():
		return 0
	var got := gifts()
	var a := data()
	a.married = Game.s.day
	a.gift = got
	a.step = 2
	a.due = Game.s.day + MONTH
	a.slept = Game.s.day
	Game.s.cash += got
	Game._log("aile")
	Game.s.xp += 300
	var l := Bonds.love()
	l.state = ""
	l.pts = 100
	l.glow = Game.s.day + 3
	Game.post("Bakkal Hüseyin", "Ne güzel düğündü evlat, hâlâ ayaklarım ağrıyor halaydan. Bir yastıkta kocayın!")
	Game.commit()
	return got

# --- Ev ---
static func glow(n := 1) -> void:
	Bonds.love().glow = maxi(Bonds.love().glow, Game.s.day + n)

static func add(n: int) -> void:
	Bonds._add(Bonds.love(), n)

static func breakfast_on() -> bool:
	return married() and data().sulk == "" and Game.s.time < MORNING and data().ate != Game.s.day

static func breakfast() -> bool:
	if not breakfast_on():
		return false
	data().ate = Game.s.day
	add(1)
	glow()
	Game.s.xp += 5
	Game.tick(25)
	Game.commit()
	return true

static func buy_home() -> bool:
	if data().own or not married() or not Game.pay(PRICE, "yatirim"):
		return false
	data().own = true
	Game.s.xp += 150
	glow(2)
	add(5)
	Game.commit()
	return true

static func buy_bread() -> bool:
	if data().bread != "istedi" or not Game.pay(BREAD, "aile"):
		return false
	data().bread = "var"
	Game.commit()
	return true

static func give_bread() -> bool:
	if data().bread != "var":
		return false
	data().bread = ""
	add(3)
	glow()
	Game.s.xp += 8
	Game.commit()
	return true

static func flowers() -> bool:
	if data().flower == Game.s.day or data().sulk != "" or not Game.pay(BOUQUET, "aile"):
		return false
	data().flower = Game.s.day
	add(2)
	Game.commit()
	return true

static func make_up() -> bool:
	if data().sulk == "" or not Game.pay(PEACE, "aile"):
		return false
	data().sulk = ""
	add(4)
	Game.commit()
	return true

## Evlilik yıl dönümü: her 28 günde bir (oyunun bir yılı).
static func anniversary() -> bool:
	return married() and days() > 0 and days() % MONTH == 0 and data().year != Game.s.day

static func celebrate() -> bool:
	if not anniversary() or not Game.pay(YEAR, "aile"):
		return false
	data().year = Game.s.day
	data().sulk = ""
	add(8)
	glow(3)
	Game.s.xp += 60
	Game.commit()
	return true

static func can_talk() -> bool:
	return married() and data().sulk == "" and data().talk != Game.s.day

static func talk() -> int:
	var left := range(HOME_TALKS.size()).filter(func(i): return not i in data().done.map(func(x): return int(x)))
	if left.is_empty():
		data().done = []
		left = range(HOME_TALKS.size())
	var i: int = left[Game.rng.randi() % left.size()]
	data().done.append(i)
	return i

static func talked(pts: int) -> void:
	data().talk = Game.s.day
	add(ceili(pts / 2.0))
	glow()
	Game.tick(20)
	Game.commit()

static func can_go_out() -> bool:
	return married() and data().out != Game.s.day and not Bonds.with_me()

static func go_out() -> void:
	data().out = Game.s.day
	Bonds.pick_up()

static func visited() -> void:
	data().visited = Game.s.day
	Game.commit()

# --- Çocuk ---
static func baby() -> Dictionary:
	return data().baby

static func can_child() -> bool:
	return married() and baby().state == "" and days() >= CHILD_AFTER and Bonds.love().pts >= 60 and data().sulk == ""

static func want_child() -> bool:
	if not can_child():
		return false
	baby().state = "istek"
	baby().day = Game.s.day + 2
	Game.commit()
	return true

static func child_name(t: String) -> bool:
	var w := " ".join(t.replace("\n", " ").strip_escapes().split(" ", false)).left(14).strip_edges()
	if w == "" or not baby().state in ["bebek", "cocuk"]:
		return false
	baby().name = w
	Game.commit()
	return true

static func has_kid() -> bool:
	return baby().state == "cocuk"

static func can_play() -> bool:
	return baby().state in ["bebek", "cocuk"] and data().play != Game.s.day

static func play() -> bool:
	if not can_play():
		return false
	data().play = Game.s.day
	glow()
	Game.s.xp += 10
	Game.tick(30)
	Game.commit()
	return true

## Çocuk bugün garajda mı?
static func kid_here() -> bool:
	return has_kid() and data().visit == Game.s.day and Game.s.time >= 900 and Game.s.time < 1140

## Garaja gelince kirli bir arabayı yıkar. Yıkadığı araba döner, yoksa boş.
static func kid_help() -> Dictionary:
	if not kid_here() or data().help == Game.s.day:
		return {}
	data().help = Game.s.day
	for c in Game.s.garage:
		if not c.has("out") and "dirt" in c.defects:
			c.defects.erase("dirt")
			c.known.erase("dirt")
			Game.commit()
			return c
	Game.commit()
	return {}

static func pocket() -> bool:
	if data().cash == Game.s.day or not Game.pay(POCKET, "aile"):
		return false
	data().cash = Game.s.day
	glow()
	Game.commit()
	return true

## Gün içinde: akşamüstü ekmek mesajı.
static func step() -> void:
	if not Game.s.has("aile"):
		return
	var a := data()
	if a.married > 0 and a.bread == "" and a.bread_day == Game.s.day and Game.s.time >= 960 and a.sulk == "":
		a.bread = "istedi"
		Game.post(Bonds.love().name, ["Akşama gelirken ekmek alır mısın?", "Ekmek bitmiş, gelirken iki ekmek alır mısın?", "Yemeği yaptım ama evde ekmek yok. Gelirken al, olur mu?"][Game.rng.randi() % 3])

## Her sabah.
static func morning(news: Array) -> void:
	var a := data()
	var l := Bonds.love()
	if planned():
		if a.wed < Game.s.day:
			a.wed = Game.s.day + 1
			a.step = 0
			a.asked = false
			a.car = 0
			add(-6)
			Game.post(l.name, "Dün salonda seni bekledim... Herkese hastalandı dedim, düğünü yarına aldırdım. Ne olur bu sefer gel.")
			news.append("Düğününe gitmedin! Yarına ertelendi.")
		elif a.wed == Game.s.day:
			Game.post(l.name, "Bugün düğünümüz var! Nazar'ın dükkânında hazırlanıyoruz, seni bekliyorum. Salon 13:00'te açılıyor.")
			news.append("BUGÜN DÜĞÜNÜN VAR! Önce Nazar'ın kuaförüne git. İstersen arabanı da süsle.")
		elif a.wed - Game.s.day == 1:
			news.append("Düğününe bir gün kaldı.")
	if not married():
		return
	var d := days()
	if Game.s.day >= int(a.due) and not a.own:
		a.due = Game.s.day + MONTH
		Game.s.cash -= RENT
		Game._log("aile")
		news.append("Evin kirası ödendi: " + Data.money(RENT))
	# Dün eksik kalanlar.
	if a.bread != "":
		if a.bread == "istedi":
			add(-2)
			Game.post(l.name, "Dün ekmeksiz kaldık, komşudan aldım. Canın sağ olsun.")
		a.bread = ""
	if (d - 1) > 0 and (d - 1) % MONTH == 0 and a.year != Game.s.day - 1:
		a.sulk = "yil"
		l.glow = 0
		add(-8)
		Game.post(l.name, "Dün evlilik yıl dönümümüzdü... Ben bütün gün bekledim.")
		news.append("Dün evlilik yıl dönümünüzdü, unuttun. %s küstü!" % l.name)
	if Game.s.day - maxi(int(a.visited), int(a.married)) == 4:
		add(-3)
		Game.post(l.name, "Kaç gündür garajda kalıyorsun, ev çok sessiz. Bu akşam gelir misin?")
	if d > 0 and d % MONTH == 0:
		news.append("Bugün özel bir gün... Takvime bir bak istersen.")
	elif d > 0 and d % MONTH == MONTH - 2:
		Game.post("Züleyha Sare", "Aman unutma, iki gün sonra evlilik yıl dönümünüz! %s çok belli etmez ama bekler." % l.name)
	a.bread_day = Game.s.day if d > 0 and a.sulk == "" and Game.s.day - int(a.bread_day) >= 2 and Game.rng.randf() < 0.5 else a.bread_day
	# Çocuk.
	var b := baby()
	match b.state:
		"istek":
			if Game.s.day >= b.day:
				b.state = "yolda"
				b.day = Game.s.day + 9
				glow(2)
				Game.post(l.name, "Akşam erken gel, sana güzel bir haberim var!")
				news.append("%s sana bir haber verecek, eve uğra." % l.name)
		"yolda":
			if Game.s.day >= b.day:
				b.state = "bebek"
				b.day = Game.s.day + GROW
				b.kim = ["kiz", "oglan"][Game.rng.randi() % 2]
				Game.s.cash -= BIRTH
				Game._log("aile")
				Game.s.xp += 200
				glow(3)
				Game.post("Nazar", "Gözünüz aydın! Nazar boncuğunu hazırladım, beşiğine takarsınız.")
				news.append("BEBEĞİNİZ OLDU! Nur topu gibi bir %s. Beşik ve hastane: %s. Eve git, adını koy." % [{"kiz": "kızınız", "oglan": "oğlunuz"}[b.kim], Data.money(BIRTH)])
			elif b.day - Game.s.day == 2:
				Game.post(l.name, "Az kaldı! Beşiği salona kurdum, gelince bak.")
		"bebek":
			if Game.s.day >= b.day:
				b.state = "cocuk"
				if b.name == "":
					b.name = {"kiz": "Zeynep", "oglan": "Yusuf"}[b.kim]
				news.append("%s büyüdü, artık yürüyor ve konuşuyor! Bazı günler okuldan sonra garaja uğrar." % b.name)
		"cocuk":
			if Game.s.day - int(a.visit) >= 2 and Game.rng.randf() < 0.45:
				a.visit = Game.s.day
