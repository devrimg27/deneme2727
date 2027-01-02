extends Node
## Oyun durumu ve kuralları. Arayüzden bağımsızdır, testler doğrudan bunu kullanır.

signal changed
## Oyun dünyasında olan şeyler: mesaj, geldi.
signal event(kind: String, data: Dictionary)

var SAVE := Kilit.at("kayit.json")
## Sağlam yazılmış son kopya: asıl dosya bozulursa buradan açılır. Birkaç dakikada bir ve gün bitince yenilenir.
var SPARE := Kilit.at("kayit.yedek.json")
const SPARE_EVERY := 180000 # ms
const START_CASH := 130000
const LOAN := 80000

var rng := RandomNumberGenerator.new()
var autosave := true
var s := {}

func _exit_tree() -> void:
	Car.finish()
	Kilit.settle()
	Kilit.clear_tests()

func _ready() -> void:
	rng.randomize()
	if not load_game():
		new_game()

## Sonradan eklenen alanlar: eski kayıtlara da aynen eklenir.
const FRESH := {"ilk": [], "time": 480.0, "tools": {}, "loan": {}, "chats": [], "next_chat": 1, "wrecks": [], "yard": {"day": 0, "cars": [], "kept": []}, "raf": [], "ister": [], "seref": "", "kacan": [], "saticilar": {}, "races": {"fun": 0, "bet": 0, "pink": 0}, "wins": 0, "raced": 0, "pist": 0.0, "level_seen": 1, "bank_bad": 0, "gifts": {}, "friends": [], "deals": [], "park": -1, "gal": 0, "trend": {}, "gal_day": 0, "staff": {}, "reviews": [], "soon": [], "votes": 0, "faith": {"day": 0, "done": [], "wudu": 0, "respect": 0, "streak": 0, "last": 0, "seen": 0, "dday": 0, "dua": [], "mday": 0, "mum": 0, "cami": 0, "kilise": 0}, "place": {"name": "Usta Garaj", "shut": false}, "book": {"last": null, "days": []}, "fiyat": {"until": 0, "renew": false, "plan": 0}, "story": {"at": 0, "day": 0, "picks": []}, "yol": Story.YOL, "is": Gunluk.START, "shop": Tamir.SHOP, "cases": [], "guide": -1, "love": Bonds.LOVE, "cafe": Bonds.CAFE, "aile": Aile.START, "vault": {}, "pack_wait": {}, "pack_on": [], "me": {"on": {}, "own": [], "kim": ""}, "sign": {"zemin": "stok", "yazi": "stok", "neon": false, "slogan": ""}, "card": {"theme": "petrol", "car": 0, "friends": []}}

func new_game() -> void:
	s = {"cash": START_CASH, "day": 1, "xp": 0, "rep": 50, "next_id": 1, "debt": 0, "sold": 0,
		"profit": 0, "market": [], "garage": [], "lots": [], "complaints": [], "tips": [], "sound": true, "ver": 9}
	s.merge(FRESH.duplicate(true))
	s.park = 0
	for i in 12:
		_market_day()
	_fill_market()
	commit()

func commit() -> void:
	_log("diger")
	Satici.scan()
	if autosave:
		save_game()
	changed.emit()

# --- Garajın adı, kapısı ve hesabı ---
const NAME_MAX := 20
const BOOK_DAYS := 30

## Hesap defteri: son yazılandan beri kasada ne değiştiyse bu kaleme geçer. days: [{d, k: {kalem: [giren, çıkan]}}]
func _log(cat: String) -> void:
	var k: Dictionary = s.book
	var was = k.last
	k.last = int(s.cash)
	if was == null or int(was) == int(s.cash):
		return
	var n := int(s.cash) - int(was)
	if k.days.is_empty() or int(k.days[-1].d) != int(s.day):
		k.days.append({"d": s.day, "k": {}})
		while k.days.size() > BOOK_DAYS:
			k.days.pop_front()
	var q: Array = k.days[-1].k.get_or_add(cat, [0, 0])
	q[0 if n > 0 else 1] += absi(n)

## Son gün sayısının toplamı: {kalem: [giren, çıkan]}
func book_sum(days: int) -> Dictionary:
	var r := {}
	for q in s.book.days:
		if q.d <= s.day - days:
			continue
		for c in q.k:
			var t: Array = r.get_or_add(c, [0, 0])
			t[0] += int(q.k[c][0])
			t[1] += int(q.k[c][1])
	return r

func place_name() -> String:
	return s.place.name

## Galerinin adını sahibi koyar; koyana kadar yalnız "Oto Galeri" yazar.
func gallery_name() -> String:
	var n: String = s.place.get("galeri", "")
	return n if n != "" and int(s.gal) > 0 else Data.PLACES.gallery

func name_of(id: String, other := "") -> String:
	return gallery_name() if id == "gallery" else (other if other != "" else Data.PLACES[id])

## Tabela yazısı: Türkçe büyük harf.
static func caps(t: String) -> String:
	return t.replace("i", "İ").replace("ı", "I").to_upper()

## Boş ad kabul edilmez; satır sonu ve fazla boşluk atılır.
func rename(t: String, key := "name") -> bool:
	var w := " ".join(t.replace("\n", " ").replace("\t", " ").strip_escapes().split(" ", false)).left(NAME_MAX).strip_edges()
	if w == "":
		return false
	s.place[key] = w
	commit()
	return true

func shut() -> bool:
	return s.place.shut

## Kapıda ya da bugün yolda olan alıcı varken kapatılamaz.
func shut_block() -> String:
	for q in s.chats:
		if not q.done and q.stage == "yolda" and q.b.get("eta", 0) < (s.day + 1) * 1440.0:
			return "%s %s. Önce onunla ilgilen." % [q.who, "kapıda" if q.b.get("here", false) else "yolda, geliyor"]
	return ""

func set_shut(v: bool) -> bool:
	if v and shut_block() != "":
		return false
	s.place.shut = v
	if not v:
		for c in s.garage:
			if not c.has("gal"):
				c["ping"] = maxf(c.get("ping", 0.0), now() + rng.randf_range(6, 25))
	commit()
	return true

# --- İlerleme ---
static func xp_for(l: int) -> int:
	return int(round(46.0 * pow(l - 1, 1.72)))

func level() -> int:
	var l := 1
	while l < Data.MAX_LEVEL and s.xp >= xp_for(l + 1):
		l += 1
	return l

func level_progress() -> float:
	if level() >= Data.MAX_LEVEL:
		return 1.0
	var a := xp_for(level())
	return float(s.xp - a) / float(xp_for(level() + 1) - a)

func rank() -> String:
	var r := ""
	for q in Data.RANKS:
		if level() >= q[0]:
			r = q[1]
	return r

func rent() -> int:
	return 600 + 400 * level() + 250 * maxi(0, int(s.get("park", 0)))

# --- Garaj ve galeri ---
## Garajdaki araba yeri: ikiyle başlar, oyuncu parasıyla genişletir (Data.GARAGE).
func slots() -> int:
	return 2 + s.park

## Garajın görünüm basamağı, 0-5. Yerinden çok araba varsa hepsi sığacak kadar büyüktür.
func stage() -> int:
	return clampi(maxi(slots(), s.garage.filter(func(c): return not c.has("out")).size()) - 2, 0, 5)

## Eski kayıtlarda yer seviyeyle açılırdı: kazanılmış yerler geri alınmaz.
func _old_park() -> int:
	return [5, 11, 17, 23, 29].filter(func(l): return level() >= l).size()

## Garajda yer tutanlar: galeride sergilenenler sayılmaz.
func housed() -> Array:
	return s.garage.filter(func(c): return not c.has("gal") and not c.get("emanet", false))

func full() -> bool:
	return housed().size() >= slots()

## Genişletme: "" olur, "son" en büyüğü, "seviye", "para".
func garage_block() -> String:
	if s.park >= Data.GARAGE.size():
		return "son"
	if level() < Data.GARAGE[s.park].level:
		return "seviye"
	return "para" if s.cash < Data.GARAGE[s.park].price else ""

func grow_garage() -> bool:
	if garage_block() != "":
		return false
	s.cash -= Data.GARAGE[s.park].price
	_log("yatirim")
	s.park += 1
	s.xp += 30
	commit()
	return true

func gallery_slots() -> int:
	return Data.GALLERY[s.gal - 1].slots if s.gal > 0 else 0

func shown() -> Array:
	return s.garage.filter(func(c): return c.has("gal"))

func gallery_block() -> String:
	if s.gal >= Data.GALLERY.size():
		return "son"
	if level() < Data.GALLERY[s.gal].level:
		return "seviye"
	return "para" if s.cash < Data.GALLERY[s.gal].price else ""

func grow_gallery() -> bool:
	if gallery_block() != "":
		return false
	s.cash -= Data.GALLERY[s.gal].price
	_log("yatirim")
	s.gal += 1
	if s.gal == 1:
		_hire()
	s.xp += 120
	commit()
	return true

## Galerideki boş yerin sırası ya da -1.
func free_stand() -> int:
	for i in gallery_slots():
		if not shown().any(func(c): return int(c.gal) == i):
			return i
	return -1

## Selim: ayda bir maaş alır. due: maaş günü, sold: bu ay sattığı, late: kaç gündür bekliyor, raise: aldığı zam, ask: istediği prim ya da zam.
const MONTH := 30
const GRACE := 5

func _hire() -> void:
	s.staff = {"due": s.day + MONTH, "sold": 0, "late": 0, "gone": false, "raise": 0.0, "ask": "", "asked": 0, "mood": 0, "months": 0}

func wages() -> int:
	return _round(Data.GALLERY[s.gal - 1].wage * (1.0 + s.staff.get("raise", 0.0)), 1000) if s.gal > 0 else 0

func bonus() -> int:
	return _round(wages() * 0.25, 1000)

func staffed() -> bool:
	return s.gal > 0 and not s.staff.get("gone", false)

func _selim(t: String) -> void:
	post("Galeri: Selim", t)

func _payday(news: Array) -> void:
	if s.gal < 1:
		return
	if s.staff.is_empty():
		_hire()
	var q: Dictionary = s.staff
	if q.gone:
		return
	if q.ask != "" and s.day - q.asked >= GRACE:
		answer_staff(false)
	var left: int = q.due - s.day
	if left in [3, 1]:
		_selim("Usta hayırlı işler. %s maaş günü: %s." % ["Üç gün sonra" if left == 3 else "Yarın", Data.money(wages())])
		news.append("%s Selim'in maaş günü: %s" % ["Üç gün sonra" if left == 3 else "Yarın", Data.money(wages())])
	if left > 0:
		return
	if pay_staff():
		news.append("Selim'in aylık maaşı ödendi: " + Data.money(wages()))
		return
	q.late = -left
	if q.late >= GRACE:
		q.gone = true
		q.mood = -1
		_selim("Usta kusura bakma, evde çoluk çocuk var. Ben işi bırakıyorum. Hakkını helal et.")
		news.append("Selim maaşını alamadığı için işi bıraktı! Galeride satış durdu.")
		return
	_selim(["Usta bugün maaş günüydü ama hesapta para yok galiba. Bekliyorum.", "Usta, maaş ne oldu?", "Usta iki gün oldu, ev kirası var. Böyle olmuyor.", "Usta gerçekten zordayım. Şu maaşı bir hallet.", "Usta yarın da yatmazsa ben bırakmak zorundayım."][q.late])
	news.append("Selim'in maaşı ödenemedi! %d gün içinde ödemezsen işi bırakır." % (GRACE - q.late))
	if q.late >= 2:
		q.mood = -1

## Maaş günü gelmişse öder. İyi satış yaptıysa Selim prim ya da zam ister.
func pay_staff() -> bool:
	var q: Dictionary = s.staff
	if not staffed() or q.due > s.day or s.cash < wages():
		return false
	s.cash -= wages()
	_log("maas")
	q.months += 1
	q.due = s.day + MONTH
	if q.late < 2:
		q.mood = maxi(q.mood, 0)
	q.late = 0
	if q.sold >= 3 + s.gal and q.ask == "":
		q.ask = "zam" if q.months % 2 == 0 and q.raise < 0.45 else "prim"
		q.asked = s.day
		_selim("Usta maaş yattı, sağ ol. Bu ay %d araba sattım; %s" % [q.sold, "bir prim yakışır: %s. Galerim sayfasından cevap ver." % Data.money(bonus()) if q.ask == "prim" else "maaşa yüzde 15 zam istesem? Galerim sayfasından cevap ver."])
	else:
		_selim("Maaş yattı usta, Allah bereket versin.")
	q.sold = 0
	commit()
	return true

func answer_staff(yes: bool) -> bool:
	var q: Dictionary = s.staff
	if q.get("ask", "") == "":
		return false
	if yes and q.ask == "prim":
		if s.cash < bonus():
			return false
		s.cash -= bonus()
		_log("maas")
	elif yes:
		q.raise += 0.15
	q.ask = ""
	q.mood = 1 if yes else -1
	_selim("Allah razı olsun usta! Daha çok satacağım." if yes else "Canın sağ olsun usta. Ne diyelim.")
	commit()
	return true

## İşi bırakan Selim, alacağı ödenince geri gelir.
func rehire() -> bool:
	if s.gal < 1 or not s.staff.get("gone", false) or s.cash < wages():
		return false
	s.cash -= wages()
	_log("maas")
	var r: float = s.staff.raise
	_hire()
	s.staff.raise = r
	_selim("Alacağım yattı, eyvallah usta. Yarın yok, bugün iş başındayım!")
	commit()
	return true

## Galerideki satış elemanı: ilandaki arabayı pazarlıkta en fazla yüzde beş inerek kendisi satar.
const COMMISSION := 0.03
func _salesman(c: Dictionary) -> void:
	if not staffed():
		return
	var mood: int = s.staff.get("mood", 0)
	var up := 1.04 + 0.01 * mood
	var b := _visit(c, 2)
	c["ping"] = now() + rng.randf_range(45, 130) * (1.0 - 0.2 * mood)
	if b.is_empty() or b.max * up < c.listed * 0.95:
		return
	b.offer = _round(minf(c.listed, b.max * up), 1000)
	if not s.staff.is_empty():
		s.staff.sold += 1
	var cut := _round(b.offer * COMMISSION, 100)
	c.spent += cut
	s.cash -= cut
	_log("maas")
	b.seen = c.defects.duplicate() if c.get("disclosed", false) else b.seen
	var n: String = Data.MODELS[c.model].name
	var p := sell(c, b)
	post("Galeri: Selim", "%s satıldı! %s verdi: %s. Payım %s. %s: %s" % [n, b.name, Data.money(b.offer), Data.money(cut), "Kâr" if p >= 0 else "Zarar", Data.money(absi(p))])

# --- Son alışverişler ---
## Defter: arabaya verilen, masrafı, eline geçen. how: "satış", "hurda", "banka", "yarış".
func _deal(c: Dictionary, got: int, how: String) -> void:
	s.deals.push_front({"id": int(c.id), "model": c.model, "year": c.year, "km": int(c.km), "paid": int(c.get("paid", 0)), "spent": int(c.get("spent", 0)), "got": got, "profit": got - int(c.get("paid", 0)) - int(c.get("spent", 0)), "how": how, "day": s.day, "fine": 0})
	while s.deals.size() > 10:
		s.deals.pop_back()

# --- Piyasa ---
## Modelin bugünkü rağbeti: -0.16 ile +0.16 arası, her gün biraz oynar.
func trend(model: String) -> float:
	return float(s.get("trend", {}).get(model, 0.0))

func _market_day() -> void:
	for k in Data.MODELS:
		s.trend[k] = snappedf(clampf(trend(k) * 0.93 + rng.randf_range(-0.045, 0.045), -0.16, 0.16), 0.001)

## Yaşlı ve çok kilometreli araba dururken de dert çıkarır.
func _aging(news: Array) -> void:
	for c in s.garage:
		if rng.randf() > 0.012 + 0.05 * clampf(c.km / 300000.0, 0, 1.4):
			continue
		# Yağ, lastik ve balata yolda aşınır (Bakim); bunlar dururken de çıkabilen arızalar.
		var d: String = ["electric", "gearbox", "gasket", "electric", "dirt"][rng.randi() % 5]
		if d in c.defects:
			continue
		c.defects.append(d)
		c.known.append(d)
		news.append("%s arıza çıkardı: %s. Değeri düştü." % [Data.MODELS[c.model].name, Data.DEFECTS[d].name.to_lower()])

func patience_max() -> int:
	return mini(4 + int(level() >= 4) + int(level() >= 9), 6)

## Bu seviyede açılan her şey: seviye yolu ve seviye atlama ekranı bunu yazar.
static func unlocks(l: int) -> Array:
	var out := []
	for k in Data.MODELS:
		if Data.MODELS[k].level == l and Data.common(k):
			out.append(["araba", "Yeni araba: " + Data.MODELS[k].name])
	for p in PLANS:
		if p.level == l:
			out.append(["yer", "Kaç Eder? uygulaması: %s paketi" % p.name])
	for u in Data.UNLOCKS.get(l, []):
		out.append(["yer", u])
	for q in [[Data.ITEMS, "alet", "Parçacıda: "], [Data.ENGINES, "motor", "Motor: "], [Data.EXHAUSTS, "motor", "Egzoz: "], [Data.SKINS, "boya", "Sticker: "]]:
		for k in q[0]:
			if q[0][k].level == l and l > 1 and not q[0][k].get("eski", false):
				out.append([q[1], q[2] + q[0][k].name])
	for k in Data.TUNES:
		var at: int = Data.TUNES[k].level.find(l)
		if at >= 0:
			out.append(["motor", Data.TUNES[k].steps[at]])
	return out

# --- Saat ---
## Şu an, oyunun başından beri geçen dakika.
func now() -> float:
	return s.day * 1440.0 + s.time

func weekday() -> int:
	return (s.day - 1) % 7

static func clock(t: float) -> String:
	var k := int(t) % 1440
	return "%02d:%02d" % [k / 60, k % 60]

func open(id: String) -> bool:
	if id == "race" and not weekday() in Data.RACE_DAYS:
		return false
	if id == "depot" and s.lots.is_empty():
		return false
	var h: Array = Data.HOURS.get(id, [0, 9999])
	return s.time >= h[0] and s.time < h[1]

func hours(id: String) -> String:
	var h: Array = Data.HOURS[id]
	return "%s ile %s arası açık" % [clock(h[0]), clock(h[1])]

func unlocked(id: String) -> bool:
	return level() >= Data.PLACE_LEVEL.get(id, 1)

## Satıcılar ayakta mı?
func awake_ok() -> bool:
	return open("seller")

## 0 gündüz, 1 gece.
func night() -> float:
	return clampf(smoothstep(1110.0, 1230.0, s.time) + 1.0 - smoothstep(330.0, 450.0, s.time), 0, 1)

const LATE := 1560.0 # 02:00, ayakta duramazsın

## Zaman akar; mesajlar ve gelen alıcılar buradan çıkar.
func tick(mins: float) -> void:
	while mins > 0:
		var d := minf(mins, 5.0)
		mins -= d
		s.time = minf(s.time + d, LATE)
		_threads()
		Tamir.step()
		Aile.step()

# --- Alet çantası ---
func has(id: String) -> bool:
	return int(s.tools.get(id, 0)) > 0

func buy_item(id: String) -> String:
	var q: Dictionary = Data.ITEMS[id]
	if level() < q.level:
		return "level"
	if has(id) and not q.has("uses"):
		return "have"
	if s.cash < q.price:
		return "cash"
	s.cash -= q.price
	_log("yatirim")
	s.tools[id] = int(s.tools.get(id, 0)) + q.get("uses", 1)
	s.xp += 5
	commit()
	return "ok"

## Kit bir kullanım azalır.
func use_kit(id: String) -> bool:
	if not has(id):
		return false
	s.tools[id] -= 1
	return true

## Bu işi garajda yapmak için eksik olan alet, yoksa "".
func missing(job: String) -> String:
	if job in Data.KIT_JOBS and has("tamir_kit"):
		return ""
	for k in Data.TOOLS.get(job, []):
		if not has(k):
			return k
	return ""

# --- Banka ---
func bank_limit() -> int:
	var trust: float = 0.6 + s.rep / 100.0 * 0.7 - 0.2 * s.bank_bad
	return maxi(0, int(round(24000.0 * pow(level(), 1.42) * trust / 5000.0) * 5000))

func bank_rate(days: int) -> float:
	return (0.17 - s.rep * 0.0009) * {7: 0.6, 14: 1.0, 30: 1.7}[days]

func take_loan(amount: int, days: int) -> bool:
	if not s.loan.is_empty() or amount <= 0 or amount > bank_limit():
		return false
	var total := int(ceil(amount * (1 + bank_rate(days)) / days)) * days
	s.loan = {"amount": amount, "left": total, "daily": total / days, "days": days, "missed": 0}
	s.cash += amount
	_log("banka")
	commit()
	return true

## Erken kapatınca kalan faizin yarısı silinir.
func close_cost() -> int:
	if s.loan.is_empty():
		return 0
	var total: float = s.loan.daily * s.loan.days
	var interest: float = (total - s.loan.amount) * s.loan.left / total
	return int(s.loan.left - interest * 0.5)

func close_loan() -> bool:
	if s.loan.is_empty() or not pay(close_cost()):
		return false
	s.loan = {}
	s.rep = mini(100, s.rep + 3)
	commit()
	return true

## Gün sonunda taksit. Üç kere ödenmezse banka bir arabayı alır.
func _instalment(news: Array) -> void:
	var l: Dictionary = s.loan
	if l.is_empty():
		return
	var due := mini(l.daily, l.left)
	if s.cash >= due:
		s.cash -= due
		_log("banka")
		l.left -= due
		news.append("Kredi taksidi ödendi: %s. Kalan: %s" % [Data.money(due), Data.money(l.left)])
		if l.left <= 0:
			s.loan = {}
			s.rep = mini(100, s.rep + 5)
			news.append("Kredin bitti! Banka sana daha çok güveniyor.")
		return
	l.missed += 1
	l.left += int(due * 0.1)
	s.rep = maxi(0, s.rep - 5)
	if l.missed < 3:
		news.append("Kredi taksidini ödeyemedin! Ceza işledi. Üçüncüde banka arabana el koyar. (%d/3)" % l.missed)
		return
	var best := {}
	for c in s.garage:
		if gifted(c) or c.has("tamir"):
			continue
		if best.is_empty() or real_value(c) > real_value(best):
			best = c
	l.missed = 0
	if best.is_empty():
		news.append("Banka el koyacak araba bulamadı, borcun sürüyor.")
		return
	var got := int(real_value(best) * 0.7)
	_deal(best, got, "banka")
	s.garage.erase(best)
	s.bank_bad = mini(2, s.bank_bad + 1)
	s.cash += maxi(0, got - l.left)
	_log("banka")
	l.left = maxi(0, l.left - got)
	if l.left == 0:
		s.loan = {}
	news.append("Banka %s aracına el koydu, borcundan %s düştü." % [Data.MODELS[best.model].name, Data.money(got)])

# --- Araçlar ---
## Paketten takılan özel parça ("engine", "exhaust", "rim" ya da TUNES adı) ya da "". Paket iade edilirse alttaki parça geri çalışır.
## "dene" işareti: satın almadan önce listede ne kazandıracağını göstermek için.
func special(c: Dictionary, key: String) -> String:
	var id := String(c.get("ozel", {}).get(key, ""))
	return id if id != "" and (c.has("dene") or Store.has(special_pack(key))) else ""

static func special_pack(key: String) -> String:
	return {"engine": "motor", "rim": "vitrin"}.get(key, "yukseltme")

## Paketten çıkan her parçanın ilk takılışı bedavadır, sonraki arabalarda oyun parasıyla takılır.
## Bu arabaya bir kere takılan (sökülse de) ve hediye gelen arabaya takılan hep bedavadır.
func pays(c: Dictionary, part: String) -> bool:
	return not gifted(c) and part in s.ilk and not part in c.get("takildi", [])

func _fitted_once(c: Dictionary, part: String) -> void:
	if not part in s.ilk:
		s.ilk.append(part)
	if not part in c.get_or_add("takildi", []):
		c.takildi.append(part)

## Sonraki arabaya takma ücreti: kattığı değerin beşte dördü. Takmak yine kazançlıdır ama para basmaz.
func special_cost(c: Dictionary, key: String, id: String) -> int:
	if not pays(c, key + ":" + id):
		return 0
	var bare := c.duplicate(true)
	bare.get("ozel", {}).erase(key)
	var base: float = Data.MODELS[c.model].base
	return maxi(_round(maxf(base * 0.01, (special_worth(with_special(bare, key, id)) - special_worth(bare)) * 0.8), 500), 500)

func _pay_part(c: Dictionary, k: int) -> bool:
	if s.cash < k:
		return false
	s.cash -= k
	c.spent = c.get("spent", 0) + k
	if k > 0:
		_log("modif")
	return true

## Özel parçayı takar (ilk seferi bedava, sonra special_cost); id "" ise söker. Alet ve seviye istemez, arabanın değerini artırır (special_worth).
func set_special(c: Dictionary, key: String, id: String) -> bool:
	cured = []
	if id != "" and not Store.has(special_pack(key)):
		return false
	var q: Dictionary = c.get_or_add("ozel", {})
	if id == "":
		if q.has(key):
			_fitted_once(c, key + ":" + String(q[key]))
		q.erase(key)
		relapse(c, key)
	else:
		if not _pay_part(c, special_cost(c, key, id)):
			return false
		_fitted_once(c, key + ":" + id)
		q[key] = id
		renew(c, key)
	commit()
	return true

## Yeni takılan parçanın yerine geçtiği eski parçanın derdi biter: motor değişince motor arızası, tampon değişince tampon.
const RENEWS := {"engine": ["oil", "gasket", "olu", "radiator"], "on": ["bumper", "bumper_off", "renk"], "tires": ["tires"], "tread": ["tires"], "brakes": ["brakes"], "rim": ["rims"], "ecu": ["electric"]}
## Son takılan parçayla biten dertler (ekranda söylenir).
var cured := []

func renew(c: Dictionary, what: String) -> Array:
	cured = []
	for d in RENEWS.get(what, []):
		if d in c.defects:
			cured.append(d)
		c.defects.erase(d)
		c.known.erase(d)
		c.get("parts", {}).erase(d)
	# Sökülebilen parça (paket, tampon): eskisi geri takılırsa derdi de geri gelir.
	c.get("dert", {}).erase(what)
	if not cured.is_empty() and (what in ["on", "arka"] or special(c, what) != ""):
		c.get_or_add("dert", {})[what] = cured.filter(func(d): return d != "renk")
	if what == "on":
		c.erase("tampon")
		c.erase("tampon_yeni")
	if what in ["on", "arka"] and "dent" in c.defects:
		# Tamponun kendi ezikleri eskisiyle gider; kaput ve çamurluğa işlemiş derin göçük kaportacının işidir.
		var side := 1.0 if what == "on" else -1.0
		c["dents"] = c.get("dents", []).filter(func(q): return q[0] * side < 1.0 or q[3] > 0.2)
		if c.dents.is_empty() and not c.has("tavan"):
			c.defects.erase("dent")
			c.known.erase("dent")
			cured.append("dent")
		elif what == "on":
			c["burun"] = true
	return cured

func relapse(c: Dictionary, what: String) -> void:
	for d in c.get("dert", {}).get(what, []):
		if not d in c.defects:
			c.defects.append(d)
			c.known.append(d)
	c.get("dert", {}).erase(what)

## Denemek için kopya: arabaya bu özel parça takılsa nasıl olur?
func with_special(c: Dictionary, key: String, id: String) -> Dictionary:
	var x := c.duplicate(true)
	x["dene"] = true
	for k in x.get("ozel", {}).keys():
		if special(c, k) == "":
			x.ozel.erase(k)
	x.get_or_add("ozel", {})[key] = id
	return x

func engine(c: Dictionary) -> String:
	var q := special(c, "engine")
	return q if Data.ENGINES.has(q) else c.get("engine", "stok")

func rim(c: Dictionary) -> String:
	var q := special(c, "rim")
	return q if Data.RIMS.has(q) else String(c.get("rim", "stok"))

## Özel motor takılıyken eski motorun yağ ve conta derdi yolda hissedilmez.
func sick(c: Dictionary, d: String) -> bool:
	return d in c.defects and special(c, "engine") == ""

## Suyunu kaçıran motor: conta yanık ya da kazada radyatör delinmiş.
func boils(c: Dictionary) -> bool:
	return sick(c, "gasket") or "radiator" in c.defects

## Çalışan kademe: özel parça üçüncü kademe sayılır.
func mod(c: Dictionary, id: String) -> int:
	return 3 if special(c, id) != "" else own_mod(c, id)

func own_mod(c: Dictionary, id: String) -> int:
	return int(c.get("mods", {}).get(id, 0))

func tune_cost(c: Dictionary, id: String, step: int) -> int:
	return int(round(Data.MODELS[c.model].base * Data.TUNES[id].cost[step] / 500.0) * 500)

## Takılı parçaların toplam bedeli.
func mods_cost(c: Dictionary) -> int:
	var t := rim_cost(c, String(c.get("rim", "stok"))) + stance_cost(c, "ride", c.get("ride", "stok")) + stance_cost(c, "tread", c.get("tread", "stok")) + exhaust_cost(c, c.get("exhaust", "stok")) + wrap_cost(c, c)
	for id in c.get("kit", []):
		t += kit_cost(c, id)
	if c.get("engine", "stok") != "stok":
		t += Data.ENGINES[c.engine].price
	for id in c.get("mods", {}):
		if Data.TUNES.has(id):
			for i in own_mod(c, id):
				t += tune_cost(c, id, i)
	if c.get("plate_style", "stok") != "stok":
		t += Data.PLATE_COST
	return t + glow_cost(c, GLOW, glow_of(c))

## Özel parçaların arabaya kattığı değer. Oranla çalışır: ucuz arabaya takınca para basılmaz.
## Altındaki oyun parçasının değeri de sayıldığı için aradaki fark eklenir (en az beşte ikisi).
func special_worth(c: Dictionary) -> int:
	var t := 0.0
	for k in c.get("ozel", {}):
		var id := special(c, k)
		if id == "":
			continue
		var under := 0.0
		var w := 0.0
		if Data.TUNES.has(k):
			w = Data.TUNES[k].ozel.worth
			for i in own_mod(c, k):
				under += tune_cost(c, k, i)
		elif k == "engine":
			# Arabanın kendi motorundan zayıf olan motor değer katmaz.
			w = Data.ENGINES[id].worth if Data.ENGINES[id].hp > base_hp({"model": c.model, "engine": c.get("engine", "stok")}) else 0.0
			under = Data.ENGINES[c.engine].price if c.get("engine", "stok") != "stok" else 0
		elif k == "exhaust":
			w = Data.EXHAUSTS[id].worth
			under = exhaust_cost(c, c.get("exhaust", "stok"))
		else:
			w = Data.RIMS[id].worth
			under = rim_cost(c, String(c.get("rim", "stok")))
		t += maxf(stock_value(c) * w * 0.4, stock_value(c) * w - under * 0.7)
	return _round(t, 500)

func exhaust(c: Dictionary) -> String:
	var q := special(c, "exhaust")
	return q if Data.EXHAUSTS.has(q) else c.get("exhaust", "stok")

func exhaust_cost(c: Dictionary, id: String) -> int:
	return _round(Data.MODELS[c.model].base * Data.EXHAUSTS[id].cost, 500)

static func _round(v: float, k: int) -> int:
	return int(round(v / k) * k)

func power(c: Dictionary) -> float:
	var k: float = 1.0 + Data.EXHAUSTS[exhaust(c)].power
	for id in ["ecu", "turbo"]:
		if mod(c, id) > 0:
			var q: Dictionary = Data.TUNES[id].ozel if special(c, id) != "" else Data.TUNES[id]
			var gain: Variant = q.turbo if q.has("turbo") and blown(c) else q.power
			k += gain if special(c, id) != "" else gain[mod(c, id) - 1]
	return base_hp(c) * k

## Motor turbolu mu: fabrikadan, sonradan takılan motorla ya da takılan turboyla.
func blown(c: Dictionary) -> bool:
	if mod(c, "turbo") > 0:
		return true
	if engine(c) != "stok":
		return Data.ENGINES[engine(c)].get("turbo", false)
	return Data.MODELS[c.get("swap", {}).get("model", c.model)].voice in ["dizel", "i4t"]

## Arabanın bugünkü ağırlığı: büyük motor burnu ağırlaştırır.
func kg(c: Dictionary) -> float:
	var q: Dictionary = Data.MODELS[c.model]
	var own: float = 90.0 + q.hp * 0.35
	var now := own
	if engine(c) != "stok":
		now = Data.ENGINES[engine(c)].kg
	elif c.has("swap"):
		now = 90.0 + Data.MODELS[c.swap.model].hp * 0.35
	return q.kg + maxf(0.0, now - own) + [0.0, 12.0, 20.0, 28.0][mod(c, "turbo")]

## Yol tutuşu: [100'den duruş (m), soğuk; üst üste frenden ısınınca; virajda tutuş (g)]. CarPhysics'in yaptığının kâğıt üstü hâli.
func handling(c: Dictionary) -> Array:
	var p := CarPhysics.new().setup(c)
	var out := []
	for heat in [0.0, 0.9]:
		var g: float = minf(p.mu * 0.94 * minf(1.0, p.stop * 0.95 / 0.94), p.brake_g(heat)) + 0.03
		out.append(27.78 * 27.78 / (2.0 * 9.81 * g) + 27.78 * 0.5 / p.bite)
	return out + [minf(p.mu * p.turn * 0.88, p.side / p.high * 0.92)]

func base_hp(c: Dictionary) -> float:
	if c.has("yadigar") and engine(c) == "stok" and not c.has("swap"):
		return 72.0 # dedenin elden geçirdiği motor: 45 beygirlik eşinden çok daha canlı
	return c.hp if c.has("hp") else float(Data.ENGINES[engine(c)].hp if engine(c) != "stok" else Data.MODELS[c.get("swap", {}).get("model", c.model)].hp)

## Motor bölmesinin büyüklüğü 1..3.
func bay(c: Dictionary) -> int:
	var q: Dictionary = Data.MODELS[c.model]
	return 1 if q.kg < 1000 else (2 if q.kg < 1350 and q.hp < 300 else 3)

func engines_for(c: Dictionary) -> Array:
	return Data.ENGINES.keys().filter(func(k): return not Data.ENGINES[k].has("pack") and Data.ENGINES[k].hp > Data.MODELS[c.model].hp and Data.ENGINES[k].size <= bay(c))

## Kâğıt üstünde hız: [0-100 saniye, son hız]. Motor listesindeki çubuklar için.
func figures(c: Dictionary) -> Array:
	var q: Dictionary = Data.MODELS[c.model]
	var w := kg(c)
	var tr: Dictionary = Data.TREADS[c.get("tread", "stok")]
	var p := power(c) * 745.7 * 0.85 * CarPhysics.pep(power(c), w)
	var cda := 1.0 if q.kg < 3000 and q.kg > 1700 else (3.2 if q.kg >= 3000 else 0.66)
	var grip: float = (CarPhysics.grip(c) + 0.07 * mod(c, "tires") + tr.mu) * 0.92 * 9.81 * (0.56 if q.drive == "R" else 0.5)
	var v := 0.5
	var t := 0.0
	while v < 27.8 and t < 60:
		v += (minf(p * 0.88 / tr.r / maxf(v, 4.0), grip * w) - 0.6 * cda * v * v - (0.118 + tr.roll * 9.81) * w) / w * 0.05
		t += 0.05
	return [t + 0.6, pow(p / (0.6 * cda), 1.0 / 3.0) * 3.6 * 0.97]

func clean_value(c: Dictionary) -> float:
	return stock_value(c) * swap_rate(c) * (Satici.RARE_RATE if c.has("nadir") else 1.0) + mods_cost(c) * 0.7 + special_worth(c)

## Çıkma motorun değere etkisi: güçlüsü biraz artırır, başka modelinki azıcık düşürür.
func swap_rate(c: Dictionary) -> float:
	var q: Dictionary = c.get("swap", {})
	if q.is_empty() or q.model == c.model:
		return 1.0
	return clampf(0.97 + 0.12 * log(float(Data.MODELS[q.model].hp) / Data.MODELS[c.model].hp) / log(2.0), 0.85, 1.1)

func stock_value(c: Dictionary) -> float:
	var base: float = Data.MODELS[c.model].base
	var y: Array = Data.MODELS[c.model].years
	return base * (0.55 + 0.45 * clampf((c.year - y[0]) / float(y[1] - y[0]), 0, 1)) * km_rate(c.km) * (1.0 + trend(c.model))

## Kilometre değeri belirler: 30 bindeki araba, 300 bindekinin neredeyse iki katı eder.
static func km_rate(km: float) -> float:
	return 1.28 * exp(-km / 460000.0)

## Kusurun bu arabadaki değer kaybı. Ezikte vuruğun sayısına ve derinliğine bakılır.
func loss(c: Dictionary, d: String) -> float:
	if d != "dent" or c.get("dents", []).is_empty() and not c.has("tavan"):
		return Data.DEFECTS[d].loss
	var t := 0.03
	for q in c.dents:
		t += 0.012 + float(q[3]) * 0.16
	for q in c.get("tavan", []):
		t += float(q) * 0.2
	return minf(t, 0.34)

func fix_rate(c: Dictionary, d: String) -> float:
	return loss(c, d) * 0.6 if d == "dent" else float(Data.DEFECTS[d].fix)

## Bu kadar vurulmuş araba onarılsa da izi kalır: boyalı görünür.
func scarred(c: Dictionary) -> bool:
	return loss(c, "dent") > 0.13 and "dent" in c.defects

## Kaç Eder? uygulaması: aylık paketler seviyeyle açılır. spread yanılma payı, top tanıdığı en yüksek model seviyesi.
const PLANS := [
	{"name": "Başlangıç", "level": 5, "fee": 25000, "spread": 0.12, "top": 10, "about": "Ucuz modelleri tanır, kaba bir aralık söyler."},
	{"name": "Esnaf", "level": 12, "fee": 75000, "spread": 0.05, "top": 99, "about": "Bütün arabaları tanır, dar bir aralık söyler."},
	{"name": "Usta", "level": 20, "fee": 200000, "spread": 0.01, "top": 99, "about": "Senin arabanın bildiğin kusurunu ve parçasını da hesaplar, ilanlardaki kelepirleri gösterir."}]
const MEMBER_DAYS := 30

func member() -> bool:
	return s.fiyat.until >= s.day

func plan() -> Dictionary:
	return PLANS[s.fiyat.plan]

func plan_fee(i: int) -> int:
	return PLANS[i].fee / 2 if Story.half_price() else PLANS[i].fee

## Aynı paketse yenilemeyi açar, başka paketse yeni bir ay başlatır.
func join(i: int) -> bool:
	if level() < PLANS[i].level:
		return false
	if member() and s.fiyat.plan == i:
		s.fiyat.renew = true
		commit()
		return true
	if not pay(plan_fee(i), "uyelik"):
		return false
	s.fiyat = {"until": s.day + MEMBER_DAYS - 1, "renew": true, "plan": i}
	commit()
	return true

## Kalan günler kullanılır, sonra yenilenmez.
func quit_member() -> void:
	s.fiyat.renew = false
	commit()

func _member_day(news: Array) -> void:
	if s.fiyat.until == 0 or member():
		return
	var fee := plan_fee(s.fiyat.plan)
	if s.fiyat.renew and pay(fee, "uyelik"):
		s.fiyat.until = s.day + MEMBER_DAYS - 1
		news.append("Kaç Eder? üyeliğin yenilendi: %s." % Data.money(fee))
	else:
		news.append("Kaç Eder? üyeliğin bitti." if not s.fiyat.renew else "Kaç Eder? üyeliğin bitti, yenilemeye paran yetmedi.")
		s.fiyat = FRESH.fiyat.duplicate()

## Bugünkü tahmini fiyat: [en az, en çok]. Paket modeli tanımıyorsa boş döner. c: Usta paketinde hesaplanan gerçek araba.
func estimate(model: String, year: int, km: int, c := {}) -> Array:
	var p := plan()
	if Data.MODELS[model].level > p.top:
		return []
	var v := stock_value({"model": model, "year": year, "km": km})
	if s.fiyat.plan == 2 and not c.is_empty():
		v = known_value(c)
	var off: float = (float(hash([model, year]) % 1000) / 1000.0 - 0.5) * p.spread
	return [_round(v * (1.0 - p.spread + off), 1000), _round(v * (1.0 + p.spread + off), 1000)]

## Usta paketi: bilinen değerine göre en ucuz ilanlar.
func bargains() -> Array:
	var out: Array = s.market.filter(func(c): return not c.gone and c.get("huy", "") != "kapora" and c.ask < known_value(c) * 0.97)
	out.sort_custom(func(a, b): return a.ask / known_value(a) < b.ask / known_value(b))
	return out.slice(0, 3)

# --- Kâr dengesi ---
## Alım satımda pay dardır: iyi bakan, iyi pazarlık eden kazanır, acele eden zarar eder. İlk iki satış alıştırmadır, biraz kolaydır.
func easy() -> bool:
	return s.sold < 2

func loss_of(c: Dictionary, only: Array) -> float:
	var t := 0.0
	for d in only:
		t += loss(c, d)
	return t

func real_value(c: Dictionary) -> float:
	return clean_value(c) * maxf(0.3, 1.0 - loss_of(c, c.defects)) * Bakim.rate(c)

## Oyuncunun bildiği kusurlara göre tahmini değer.
func known_value(c: Dictionary) -> float:
	return clean_value(c) * maxf(0.3, 1.0 - loss_of(c, c.known)) * Bakim.rate(c)

const WASH := 3000 # yıkamacının ücreti
const JETON := 750 # petrolde kendin yıkarsan
const GARAGE_WASH := 100 # garajda su ve köpük

func pay(n: int, cat := "diger") -> bool:
	if n < 0 or s.cash < n:
		return false
	s.cash -= n
	_log(cat)
	commit()
	return true

func fix_cost(c: Dictionary, d: String) -> int:
	return int(round(clean_value(c) * fix_rate(c, d) * (0.9 if Story.ally() == "cirak" else 1.0) / 100.0) * 100)

## Yeni arabalar az, eskiler çok yol yapmıştır ama herkes başka kullanır.
func _km(years: Array, _model: String) -> int:
	var old := clampf((2016 - years[1]) / 30.0, 0, 1)
	return int(clampf(rng.randfn(150 + 70 * old, 75), 18, 420)) * 1000 + rng.randi_range(0, 9) * 100

## Paketi alınmış, ilana düşebilecek özel modeller.
func pack_models() -> Array:
	return Data.MODELS.keys().filter(func(k): return Data.MODELS[k].get("pack", "") in s.pack_on and model_open(k))

## Alınan paketin arabaları hemen değil, 4-5 dakika oynadıktan sonra ilanlara düşmeye başlar. İlk ilanın arabasını döndürür.
func pack_tick(dt: float, calm := true) -> Dictionary:
	for id in ["efsane", "arazi"]:
		if not Store.has(id):
			s.pack_wait.erase(id)
			s.pack_on.erase(id)
		elif not id in s.pack_on:
			s.pack_wait[id] = float(s.pack_wait.get(id, rng.randf_range(240, 300))) - dt
			if s.pack_wait[id] <= 0 and calm:
				s.pack_wait.erase(id)
				s.pack_on.append(id)
				var l := pack_models().filter(func(k): return Data.MODELS[k].pack == id)
				var c := _pack_ad(l[rng.randi() % l.size()])
				if not c.is_empty():
					post("Elden Ele", "Yeni ilan: %s! %s. Kaçırma, ilanlara bak." % [Data.MODELS[c.model].name, Data.money(c.ask)])
				commit()
				return c
	return {}

## Satıcıların durduğu yerler. Yeni Şehir seviye 4'te hikâyeyle açılır; daha önce uzak gelmesin.
func places_open() -> Array:
	return range(World.PARK.size() if level() >= 4 else World.OLD_SPOTS)

## Paketi alanın ilanlarında her gün en az bir özel araba bulunur.
func pack_ads() -> void:
	var l := pack_models()
	if l.is_empty() or s.market.any(func(c): return c.model in l):
		return
	_pack_ad(l[rng.randi() % l.size()])

func _pack_ad(model: String) -> Dictionary:
	var c := make_car(model)
	var free: Array = places_open().filter(func(i): return not s.market.any(func(x): return int(x.spot) == i))
	if free.is_empty():
		return {}
	c.spot = free[rng.randi() % free.size()]
	s.market.append(c)
	return c

func make_car(want := "") -> Dictionary:
	var keys: Array = Data.MODELS.keys().filter(func(k): return Data.common(k) and Data.MODELS[k].level <= level())
	# Yeni açılan arabalar ilanlarda daha sık çıkar.
	if keys.size() > 5 and rng.randf() < 0.55:
		keys = keys.slice(-4)
	var model: String = keys[rng.randi() % keys.size()]
	# Paketi alınan özel modeller de ilanlara karışır.
	var extra := pack_models()
	if want != "":
		model = want
	elif not extra.is_empty() and rng.randf() < 0.07 * extra.size():
		model = extra[rng.randi() % extra.size()]
	var years: Array = Data.MODELS[model].years
	var cols: Array = Data.COLORS.keys()
	var c := {"id": s.next_id, "model": model, "year": rng.randi_range(years[0], years[1]),
		"km": _km(years, model), "color": cols[rng.randi() % cols.size()], "defects": [],
		"known": [], "checked": [], "seller": rng.randi() % Data.SELLERS.size(), "listed": 0, "buyers": [],
		"paid": 0, "spent": 0, "mods": {}, "fuel": rng.randi_range(12, 60), "mood": 3, "gone": false, "counter": 0,
		"plate": "%02d %s%s %d" % [rng.randi_range(1, 81), "ABCDEFGH"[rng.randi() % 8], "KLMNPRST"[rng.randi() % 8], rng.randi_range(100, 999)]}
	s.next_id += 1
	c.merge({"argued": [], "chat": [], "loc": false, "vin": _vin(), "vin_known": false, "q": {}, "dents": [], "spot": 0})
	for d in Data.DEFECTS:
		# Far ve tampon yalnızca sökülebilen modellerde bozulur.
		if d in ["lamp", "bumper"] and not CarMeta.M.get(model, {}).has("steer"):
			continue
		if rng.randf() < Data.DEFECTS[d].p:
			c.defects.append(d)
	c["huy"] = Satici.pick(c)
	# Kazıkçı satmadan önce bir güzel yıkatır.
	if c.huy == "kazikci" and rng.randf() < 0.6:
		c.defects.erase("dirt")
	var priced := 0.0
	for d in c.defects:
		if Data.DEFECTS[d].spot == "":
			c.known.append(d)
			priced += loss(c, d)
		elif Satici.tells(c, d):
			c.known.append(d)
			priced += loss(c, d)
		else:
			priced += loss(c, d) * (0.12 if c.huy == "kazikci" else 0.35)
	c["told"] = c.known.duplicate()
	if rng.randf() < 0.12:
		c.merge({"iki": ["tavan", "alt", "tavankaput"][rng.randi() % 3], "iki_renk": ["Sedef beyaz", "Siyah", "Gümüş"][rng.randi() % 3]}, true)
	Bakim.born(c)
	# Muayenesi bitmiş arabayı dürüst satıcı ucuza koyar, kazıkçı hiç anmaz.
	var ask := clean_value(c) * maxf(0.3, 1.0 - priced) * (1.0 if c.huy == "kazikci" else Bakim.rate(c)) * rng.randf_range(0.9, 1.15)
	c["ask"] = int(round(ask / 1000.0) * 1000)
	c["floor"] = ask * (rng.randf_range(0.86, 0.96) if easy() else rng.randf_range(0.87, 0.965))
	c["patience"] = Satici.patience(c)
	c["sabir"] = c.patience
	return c

func _vin() -> String:
	var t := "NM2"
	for i in 14:
		t += "ABCDEFGHJKLMNPRSTUVWXYZ0123456789"[rng.randi() % 33] if i < 8 else str(rng.randi() % 10)
	return t

## Seviye arttıkça ilan da çoğalır.
func listings() -> int:
	return mini(4 + level() / 5, 10)

func _fill_market() -> void:
	# Kaporası verilen araba yarına kadar bekler.
	s.market = s.market.filter(func(c): return int(c.get("held", 0)) >= int(s.day) and not c.gone)
	for i in range(s.market.size(), listings()):
		s.market.append(make_car())
	# Oyuncunun parasının yettiği en az bir ilan her gün bulunsun.
	for t in 60:
		if s.market.any(func(m): return m.ask <= s.cash * 0.95):
			break
		s.market[-1] = make_car()
	# Her satıcı mahallenin başka bir köşesinde bekler.
	var free: Array = places_open()
	if s["is"].kind == "yardim":
		free.erase(int(s["is"].spot)) # orada yolda kalan biri var
	for c in s.market:
		c.spot = free.pop_at(rng.randi() % free.size())
	pack_ads()
	Satici.spice()

## Telefon titrer; ayarlardan kapatılabilir.
func buzz(ms: int) -> void:
	if s.get("titre", true):
		Input.vibrate_handheld(ms)

func find(id: int, list: String) -> Dictionary:
	for c in s[list]:
		if int(c.id) == id:
			return c
	return {}

# --- Satın alma ---
func inspect(c: Dictionary, spot: String) -> Dictionary:
	if spot == "vin" and not spot in c.checked:
		# Numarayı okumak satıcıyı sıkmaz.
		c.checked.append(spot)
		c.vin_known = true
		commit()
		return {"found": [], "text": "Şasi no: %s\nTelefondan sorgulatabilirsin." % c.vin}
	if Data.NEEDS.has(spot) and not has(Data.NEEDS[spot]):
		return {"need": Data.NEEDS[spot]}
	if c.patience <= 0 or spot in c.checked:
		return {}
	c.patience -= 1
	c.checked.append(spot)
	Gunluk.mark("incele")
	var found := []
	for d in c.defects:
		if Data.DEFECTS[d].spot == spot:
			found.append(d)
			if not d in c.known:
				_discover(c, d)
	commit()
	return {"found": found, "text": Data.SPOTS[spot].ok if found.is_empty() else Data.SPOTS[spot].bad}

func _discover(c: Dictionary, d: String) -> void:
	c.known.append(d)

## Bulunan kusuru satıcının yüzüne söyle: fiyat o zaman iner. Her kusur bir kere işe yarar.
func argue(c: Dictionary, d: String) -> Dictionary:
	if c.gone or not d in c.known or d in c.argued:
		return {}
	c.argued.append(d)
	var told: bool = d in c.get("told", [])
	var honest: float = Satici.honest(c)
	var cut := int(round(clean_value(c) * loss(c, d) * ((0.08 if told else 0.46) if easy() else (0.05 if told else 0.42)) / 1000.0) * 1000)
	cut = mini(cut, int(maxf(0, c.floor - clean_value(c) * 0.2) / 1000.0) * 1000)
	c.floor -= cut
	if c.counter > 0:
		c.counter -= cut
	else:
		c.ask -= cut
	var n: String = Data.DEFECTS[d].name.to_lower()
	var lines := ["Evet, “%s” diye söylemiştim zaten. Hadi hatırın için azıcık kırayım." % n]
	if not told:
		lines = ["Nadir değil mi? Bana da öyle satmışlardı... Tamam, normalinin parasına al."] if d == "sahte" else (["“%s” mi? Vallahi haberim yoktu. Haklısın, düşeyim." % n, "Doğru diyorsun, bunu bilmiyordum. Masrafını düşelim."] if honest >= 0.5
			else ["Yok ya, o ufak bir şey abi... Tamam tamam, düşüyorum.", "Kim demiş? Hmm... Gördün demek. Peki, biraz iner.", "Onu sana söyleyecektim valla! Hadi fiyattan düşelim."])
	commit()
	return {"cut": cut, "text": lines[int(c.id + c.argued.size()) % lines.size()]}

# --- Mesajlaşma ve şasi sorgu ---
func message(c: Dictionary, id: String) -> String:
	var r := Satici.reply(c, id)
	r = r[0].to_upper() + r.substr(1)
	c.chat.append([id, Data.ASKS[id], r])
	commit()
	return r

func names(list: Array) -> String:
	return ", ".join(list.map(func(d): return String(Data.DEFECTS[d].name).to_lower()))

func query_cost(c: Dictionary, id: String) -> int:
	return Data.QUERY_ALL if id == "hepsi" else Data.QUERIES[id].cost

## Ücretli sorgu. Sonuç satırları c.q içinde kalır, çıkan kusurlar bulgulara eklenir.
func query(c: Dictionary, id: String) -> bool:
	if s.cash < query_cost(c, id) or c.q.has(id):
		return false
	s.cash -= query_cost(c, id)
	_log("tamir")
	for k in (Data.QUERIES.keys() if id == "hepsi" else [id]):
		if c.q.has(k):
			continue
		for d in Data.QUERIES[k].finds:
			if d in c.defects and not d in c.known and not _off_record(c, d):
				_discover(c, d)
		c.q[k] = _report(c, k)
	commit()
	return true

## Kaput boyası sanayide yapıldıysa kayda girmez.
func _off_record(c: Dictionary, d: String) -> bool:
	return d == "hood" and int(c.id) % 2 == 0

func _report(c: Dictionary, k: String) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash(c.vin + k)
	var y: int = mini(2024, maxi(int(c.year) + 1, 2008))
	var out := []
	match k:
		"hasar":
			for q in [["door", "kapı değişimi"], ["hood", "kaput boyası"], ["chassis", "şase doğrultma"], ["heavy", "AĞIR HASAR, araç perte çıkmış"]]:
				if q[0] in c.defects and not _off_record(c, q[0]):
					out.append("%d: %s, %s" % [r.randi_range(y, 2025), q[1], Data.money(r.randi_range(8, 60) * 1000)])
			if out.is_empty():
				out.append("Kayıtlı hasar yok. Kayda girmeyen boya olabilir, gözünle de bak.")
		"km":
			var top: int = int(c.km) + (r.randi_range(70, 160) * 1000 if "km" in c.defects else -r.randi_range(4, 15) * 1000)
			for i in 3:
				out.append("%d muayenesi: %s km" % [2021 + i * 2 - (1 if i == 2 else 0), Data.money(top * [0.72, 0.87, 1.0][i]).trim_suffix(" TL")])
			out.append("Bugün gösterge: %s km. %s" % [Data.money(c.km).trim_suffix(" TL"), "KİLOMETRE DÜŞÜRÜLMÜŞ!" if "km" in c.defects else "Kayıtlarla uyumlu."])
		"haciz":
			out.append("Trafik kaydında HACİZ var. Borç ödenmeden devir olmaz." if "lien" in c.defects else "Haciz, rehin, yakalama yok. Devre uygun.")
		"sahip":
			out.append("%d el değiştirmiş." % r.randi_range(2, 6))
			if c.has("nadir"):
				out.append("Özel seri kaydı YOK. Sıradan model, nadir diye satılıyor!" if "sahte" in c.defects else "Kayıtta doğrulandı: %s." % Satici.RARE[int(c.nadir)].to_lower())
			out.append("%d ile %d arası TİCARİ TAKSİ olarak çalışmış!" % [y, y + r.randi_range(2, 5)] if "taxi" in c.defects else "Hep hususi kullanılmış.")
	return out

func expert_cost(c: Dictionary) -> int:
	return maxi(2500, _round(c.ask * 0.025, 100))

func expertise(c: Dictionary) -> bool:
	if s.cash < expert_cost(c) or c.get("expert", false):
		return false
	s.cash -= expert_cost(c)
	_log("tamir")
	c["expert"] = true
	for d in c.defects:
		if not d in c.known and Data.DEFECTS[d].spot != "vin":
			_discover(c, d)
	commit()
	return true

func offer(c: Dictionary, amount: int) -> String:
	if c.gone:
		return "gone"
	if full():
		return "full"
	if amount > s.cash:
		return "cash"
	var target: int = c.counter if c.counter > 0 else c.ask
	if amount >= mini(int(c.floor), target) or amount >= target:
		_buy(c, amount)
		return "ok"
	c.mood -= 2 if amount < c.floor * 0.75 else 1
	if c.mood <= 0:
		c.gone = true
		commit()
		return "left"
	c.counter = int(round(maxf(c.floor, lerpf(target, c.floor, 0.5)) / 1000.0) * 1000)
	commit()
	return "counter"

func _buy(c: Dictionary, amount: int) -> void:
	s.cash -= amount
	_log("alim")
	c.paid = amount + int(c.get("verilen", 0))
	s.market.erase(c)
	if int(c.get("spot", 0)) == Yayla.SPOT:
		Yayla.bought(c)
	if not c.has("wreck"):
		Satici.bought(c, c.paid)
	c.erase("wreck")
	Bakim.handed(c)
	s.garage.append(c)
	s.xp += 10
	commit()

# --- Garaj ---
const CHECKUP := 1500
const MECHANIC_FINDS := ["exhaust", "engine", "wheels", "seat", "under"]

## Tamirci arabayı lifte alıp bakar: motor, şanzıman, yürüyen, şase. Boya ve elektronik ekspertizin işi.
func checkup(c: Dictionary) -> Array:
	if not pay(CHECKUP):
		return ["para"]
	var fresh := []
	for d in c.defects:
		if not d in c.known and Data.DEFECTS[d].spot in MECHANIC_FINDS:
			c.known.append(d)
			fresh.append(d)
	c["mastered"] = true
	commit()
	return fresh

## Senin arabanı ekspertize sokmak: her şey ortaya çıkar.
func own_expert(c: Dictionary) -> bool:
	if c.get("expert", false) or not pay(2500):
		return false
	c["expert"] = true
	for d in c.defects:
		if not d in c.known:
			c.known.append(d)
	commit()
	return true

## Elde yapılan bedava işler: yıkama, far ve jant parlatma.
func clean(c: Dictionary, d: String) -> void:
	c.defects.erase(d)
	c.known.erase(d)
	s.xp += 5
	Gunluk.mark("tamir")
	commit()

func repair(c: Dictionary, d: String) -> bool:
	var cost := fix_cost(c, d)
	if not d in c.defects or not d in c.known or Data.DEFECTS[d].fix <= 0 or s.cash < cost:
		return false
	s.cash -= cost
	_log("tamir")
	c.spent += cost
	mend(c, d)
	commit()
	return true

## Kusur gerçekten giderilir; parası ayrıca ödenmiştir.
func mend(c: Dictionary, d: String) -> void:
	if d == "dent" and scarred(c) and not "hood" in c.defects:
		c.defects.append("hood")
		c.known.append("hood")
	c.defects.erase(d)
	c.known.erase(d)
	Gunluk.mark("tamir")
	if d == "dent":
		c["dents"] = []
		c.erase("tavan")
		c.erase("burun")
	if d in ["renk", "bumper_off"]:
		c.erase("tampon")
	if d in ["bumper", "bumper_off"] and "dent" in c.defects:
		c["burun"] = true
	s.xp += 5

## Kendi elinle takınca işçilik ödemezsin. Çıkma parça ucuz ama her dört parçadan biri bozuk çıkar.
const BY_HAND := 0.6
const USED := 0.3
const USED_RISK := 0.25

func part_cost(c: Dictionary, d: String, used: bool) -> int:
	return maxi(100, _round(fix_cost(c, d) * (USED if used else BY_HAND), 100))

## Yedek parçacı sıfır, hurdacı çıkma satar. Parça o arabanın bagajında bekler.
func buy_part(c: Dictionary, d: String, used: bool, color := "") -> bool:
	var cost := part_cost(c, d, used)
	if not d in c.defects or c.get("parts", {}).has(d) or s.cash < cost:
		return false
	s.cash -= cost
	_log("tamir")
	c.spent += cost
	if used and d in ["bumper", "bumper_off"]:
		c["tampon_yeni"] = color if color != "" else donor(c).get("color", c.color)
	c.get_or_add("parts", {})[d] = "used" if used else "new"
	commit()
	return true

func hand_fix(c: Dictionary, d: String) -> String:
	if not d in c.defects or not c.get("parts", {}).has(d):
		return "part"
	var job: String = Data.DEFECTS[d].get("job", "")
	if missing(job) != "":
		return "tool"
	# Alet takımı yoksa tamir çantasından bir kullanım gider.
	if Data.TOOLS.get(job, []).any(func(k): return not has(k)):
		use_kit("tamir_kit")
	return "ok" if _put(c, d) else "bad"

## Parçayı takar; çıkma mekanik parça bozuk çıkabilir, kaporta parçası gözle görülür, bozuk çıkmaz.
func _put(c: Dictionary, d: String) -> bool:
	var used: bool = c.parts[d] == "used"
	c.parts.erase(d)
	s.xp += 10
	var ok: bool = not used or Data.DEFECTS[d].has("yard") or rng.randf() >= USED_RISK
	if ok:
		c.defects.erase(d)
		c.known.erase(d)
		if d == "dent":
			c["dents"] = []
			c.erase("tavan")
			c.erase("burun")
		if d in ["bumper", "bumper_off"]:
			_tone(c, String(c.get("tampon_yeni", c.color)) if used else "")
			if "dent" in c.defects:
				c["burun"] = true
	commit()
	return ok

## Çıkma tampon başka renkse boyanana kadar sırıtır.
func _tone(c: Dictionary, color: String) -> void:
	c.erase("tampon_yeni")
	for l in [c.defects, c.known]:
		l.erase("renk")
	c.erase("tampon")
	if color != "" and color != c.color and c.model in Data.PAINTED_NOSE:
		c["tampon"] = color
		c.defects.append("renk")
		c.known.append("renk")

## Alet yoksa bagajdaki parçayı Necati Usta takar, yalnız işçilik alır.
const FIT := 0.2
const FIT_BODY := 0.45 # kaporta ölçüye getirilir, boyanır

func fit_cost(c: Dictionary, d: String) -> int:
	return maxi(100, _round(fix_cost(c, d) * (FIT_BODY if d == "dent" else FIT), 100))

func fit(c: Dictionary, d: String) -> String:
	if not d in c.defects or not c.get("parts", {}).has(d):
		return "part"
	if s.cash < fit_cost(c, d):
		return "cash"
	s.cash -= fit_cost(c, d)
	_log("tamir")
	c.spent += fit_cost(c, d)
	return "ok" if _put(c, d) else "bad"

## Hurdalıkta bugün bu modelden sökülecek araba var mı? Her gün başka arabalar gelir.
func yard_has(model: String) -> bool:
	return Hurda.has(model)

## Parçanın söküleceği hurda: aynı model, rengi çoğunlukla başka. Yoksa boş döner.
func donor(c: Dictionary) -> Dictionary:
	return Hurda.donor(c.model)

## Bu hızın üstünde duvara dik vuran motor bir daha çalışmaz (m/sn, yaklaşık 70 km/sa).
const DEAD_AT := 19.0

## Önden çarpmanın kırdıkları. into: duvara dik hız (m/sn). Yeni kırılanların adını döndürür.
func smash(c: Dictionary, into: float) -> Array:
	var out := []
	var add := func(d: String) -> void:
		if not d in c.defects:
			c.defects.append(d)
			c.known.append(d)
			out.append(d)
	# Kimi modelde tampon ve far ayrı parça değildir: sallanmaz, kırılmaz ama sert vurunca tampon kopar.
	var apart: bool = not c.model in Data.SOLID_NOSE
	if into > 11:
		for d in ["bumper", "renk"]:
			c.defects.erase(d)
			c.known.erase(d)
			c.get("parts", {}).erase(d)
		add.call("bumper_off")
	elif into > 6 and apart and not "bumper_off" in c.defects:
		add.call("bumper")
	if into > 9 and apart:
		add.call("lamp")
	if into > 13:
		add.call("cam")
	if into > 14.5:
		add.call("radiator")
	if into > DEAD_AT:
		add.call("olu")
	return out

func rim_cost(c: Dictionary, id: String) -> int:
	return int(round(Data.MODELS[c.model].base * Data.RIMS[id].cost / 500.0) * 500)

func set_rim(c: Dictionary, id: String) -> bool:
	if s.cash < rim_cost(c, id):
		return false
	s.cash -= rim_cost(c, id)
	_log("modif")
	c.spent += rim_cost(c, id)
	c["rim"] = id
	c.get("ozel", {}).erase("rim")
	renew(c, "rim" if id != "stok" else "")
	commit()
	return true

## Havalı süspansiyonu taktırma ücreti (paketi olana).
func air_cost(c: Dictionary) -> int:
	return stance_cost(c, "ride", "hava") if pays(c, "ride:hava") else 0

## Yükseklik ("ride") ve lastik ölçüsü ("tread").
func stance_cost(c: Dictionary, key: String, id: String) -> int:
	return _round(Data.MODELS[c.model].base * (Data.RIDES if key == "ride" else Data.TREADS)[id].cost, 500)

func set_stance(c: Dictionary, key: String, id: String) -> bool:
	var k := stance_cost(c, key, id)
	if key == "ride" and Data.RIDES[id].has("pack"):
		if not body_pack(c):
			return false
		k = air_cost(c)
	if not _pay_part(c, k):
		return false
	for id_: String in [id, c.get(key, "stok")]:
		if key == "ride" and Data.RIDES[id_].has("pack"):
			_fitted_once(c, "ride:" + id_)
	c[key] = id
	renew(c, key if id != "stok" else "")
	commit()
	return true

## Havalı süspansiyon: 0 yerde, 1 yol, 2 havada. Bedavadır, istediği an basar.
func set_air(c: Dictionary, v: int) -> bool:
	if c.get("ride", "stok") != "hava" or c.get("air", 1) == v:
		return false
	c["air"] = clampi(v, 0, 2)
	commit()
	return true

## Gövdenin fabrika hâline göre yüksekliği ve sertlik farkı.
static func ride_y(c: Dictionary) -> float:
	return Data.AIR[c.get("air", 1)][1] if c.get("ride", "stok") == "hava" else Data.RIDES[c.get("ride", "stok")].y

static func ride_stiff(c: Dictionary) -> float:
	return Data.AIR[c.get("air", 1)][2] if c.get("ride", "stok") == "hava" else Data.RIDES[c.get("ride", "stok")].stiff

# --- Tampon, etek, kanat ---
static func kits_for(model: String) -> Array:
	var on: Array = CarMeta.M[model].get("kit", [])
	return Data.KITS.keys().filter(func(k): return k in on)

## Özel tampon paketi ya da arabanın kendi paketi alındıysa bütün parçalar ve havalı süspansiyon açılır.
func body_pack(c: Dictionary) -> bool:
	return Store.has("govde") or (Data.MODELS[c.model].has("pack") and model_open(c.model))

func kit_open(c: Dictionary, id: String) -> bool:
	return Data.KITS[id].has("cash") or body_pack(c)

## Parçanın oyundaki bedeli; arabanın değerine de bu sayılır.
func kit_cost(c: Dictionary, id: String) -> int:
	return _round(Data.MODELS[c.model].base * Data.KITS[id].cost, 500)

## Bu arabaya taktırma ücreti: paketi olana ilk seferi bedava.
func kit_fee(c: Dictionary, id: String) -> int:
	return kit_cost(c, id) if not body_pack(c) or pays(c, "kit:" + id) else 0

## Arabaya parça takılmış hâli: birlikte durmayanı indirir.
static func with_kit(on: Array, id: String) -> Array:
	return on.filter(func(k): return k != id and k != Data.KITS[id].get("clash", "")) + [id]

## Takar (parasını alır) ya da söker (bedava).
func set_kit(c: Dictionary, id: String, fit: bool) -> bool:
	var on: Array = c.get("kit", [])
	if fit == (id in on) or not id in kits_for(c.model) or (fit and not kit_open(c, id)):
		return false
	if fit:
		if not _pay_part(c, kit_fee(c, id)):
			return false
		if body_pack(c):
			_fitted_once(c, "kit:" + id)
		c["kit"] = with_kit(on, id)
		renew(c, id)
	else:
		if body_pack(c):
			_fitted_once(c, "kit:" + id)
		c["kit"] = on.filter(func(k): return k != id)
		relapse(c, id)
		cured = []
	commit()
	return true

# --- Paket arabaları ---
## Paketi alınmadıkça bu model ilana, mezada, yarışa düşmez.
func model_open(k: String) -> bool:
	return not Data.MODELS[k].has("pack") or Store.has(Data.MODELS[k].pack)

## Hikâyede kazanılan araba: pakete bağlı değildir, koleksiyona kalkmaz.
static func earned(c: Dictionary) -> bool:
	return c.has("yadigar") or c.has("emanet") or c.has("kazanc")

## Paketle gelen araba oyuncunundur: satılmaz, hurdaya verilmez, kaybedilmez.
static func gifted(c: Dictionary) -> bool:
	return c.get("gift", false)

func gift_of(model: String) -> Dictionary:
	for c in s.garage:
		if gifted(c) and c.model == model and not c.get("emanet", false):
			return c
	return {}

func _gift_car(model: String) -> Dictionary:
	var c := make_car()
	for k in ["skin", "skin1", "skin2"]:
		c.erase(k)
	c.merge(Data.GIFTS[model].duplicate(true), true)
	c.merge({"model": model, "gift": true, "defects": [], "known": [], "told": [], "dents": [], "mods": {}, "fuel": 100, "ask": 0, "floor": 0, "mastered": true, "vin_known": true, "air": 1, "paid": 0, "spent": 0}, true)
	return c

## Dedenin kırmızı Çekirge'si: hikâyenin sonunda gelir, hiç satılmaz.
func heirloom() -> void:
	if s.garage.any(func(c): return c.get("yadigar", false)):
		return
	var c := make_car("cekirge")
	for k in ["skin", "skin1", "skin2"]:
		c.erase(k)
	c.merge({"year": 1974, "km": 1974, "color": "Yarış kırmızısı", "rim": "klasik", "exhaust": "spor", "plate": "34 YDG 74", "gift": true, "yadigar": true, "defects": [], "known": [], "told": [], "dents": [], "mods": {}, "fuel": 100, "ask": 0, "floor": 0, "mastered": true, "vin_known": true, "air": 1, "paid": 0, "spent": 0}, true)
	s.garage.append(c)

## Koleksiyondan garaja getirir: "ok", "var", "full", "paket".
func bring(model: String) -> String:
	if not Data.GIFTS.has(model) or not Store.has(Data.MODELS[model].pack):
		return "paket"
	if not gift_of(model).is_empty():
		return "var"
	if full():
		return "full"
	s.garage.append(s.vault[model] if s.vault.has(model) else _gift_car(model))
	s.vault.erase(model)
	commit()
	return "ok"

## Garajda yer açar: araba olduğu gibi koleksiyonda bekler.
func put_away(c: Dictionary) -> bool:
	if not gifted(c) or not c in s.garage or earned(c) or c.has("tamir"):
		return false
	for k in ["out", "gal", "bay", "show"]:
		c.erase(k)
	s.garage.erase(c)
	s.vault[c.model] = c
	commit()
	return true

## İade edilen paketin arabası koleksiyona kalkar, bedava takılmış parçaları sökülür; paket geri gelirse yine takılır.
func check_gifts() -> bool:
	var gone: Array = s.garage.filter(func(c): return gifted(c) and not earned(c) and not Store.has(Data.MODELS[c.model].pack))
	for c in gone:
		put_away(c)
	for c in s.garage:
		for k in c.get("dert", {}).keys():
			if RENEWS.has(k) and not k in ["on", "arka"] and special(c, k) == "":
				relapse(c, k)
		if body_pack(c):
			continue
		if c.has("kit"):
			for k in c.kit:
				if not Data.KITS[k].has("cash"):
					relapse(c, k)
			c.kit = c.kit.filter(func(k): return Data.KITS[k].has("cash"))
		if Data.RIDES[c.get("ride", "stok")].has("pack"):
			c["ride"] = "stok"
	return not gone.is_empty()

## Bagaj ilk açıldığında bir kere bakılır: bazen eski sahibinden bir şey kalmıştır.
func trunk_find(c: Dictionary) -> int:
	if c.get("trunk", false):
		return -2
	c["trunk"] = true
	var i := -1
	if rng.randf() < 0.4:
		i = rng.randi() % Data.LOOT.size()
		if Data.LOOT[i][1] > 15000:
			i = 7
		s.cash += Data.LOOT[i][1]
		_log("diger")
	commit()
	return i

## Test sürüşü: satıcının sabrından iki hak yer, yoldayken belli olan kusurları ele verir.
const ROAD_FAULTS := ["gearbox", "oil", "brakes", "gasket", "tires", "electric"]

func can_test(c: Dictionary) -> bool:
	return c.patience >= 2 and not c.get("tested", false)

func start_test(c: Dictionary) -> bool:
	if not can_test(c):
		return false
	c.patience -= 2
	c["tested"] = true
	commit()
	return true

func feel(c: Dictionary) -> String:
	for d in ROAD_FAULTS:
		if d in c.defects and not d in c.known:
			_discover(c, d)
			commit()
			return d
	return ""

const REPAINT := 0.022
const FULL_TANK := 2500
## Çekici arabanın ağırlığına göre para alır; ters dönmüş arabayı vinçle çevirmek ayrıca ücretlidir.
const TOWS := [[1100, 6000], [1700, 7500], [2600, 9500], [99999, 14000]]
const CRANE := 2.0
## Taksimetre: açılış, metre başı ve indi bindi. Harita küçültülmüş şehirdir, metre ona göre yazar.
const TAXI := [120.0, 0.6, 200]
const PACE := 28.0 # arabayla bir oyun dakikasında gidilen metre

static func taxi_cost(far: float) -> int:
	return maxi(TAXI[2], _round(TAXI[0] + TAXI[1] * far, 10))

static func ride_min(far: float) -> int:
	return 3 + int(far / PACE)

## Sokaklar köşeli: kuş uçuşu değil, iki kenarın toplamı.
static func far_of(a: Vector3, b: Vector3) -> float:
	return absf(a.x - b.x) + absf(a.z - b.z)
const AUCTION_EVERY := 3

## Görünüm: renk, boya cinsi, sticker, iki sticker rengi ve kapı numarası.
const LOOK := {"color": "Beyaz", "finish": "parlak", "skin": "yok", "skin1": "Beyaz", "skin2": "Siyah", "num": 0, "iki": "yok", "iki_renk": "Siyah", "dov": "yok", "dov_yer": "kapi", "dov_boy": "orta", "dov_renk": "Siyah"}

func look_of(c: Dictionary) -> Dictionary:
	var q := LOOK.duplicate()
	for k in q:
		q[k] = c.get(k, q[k])
	if c.get("matte", false) and not c.has("finish"):
		q.finish = "mat"
	return q

func wrap_cost(c: Dictionary, look: Dictionary) -> int:
	var b: float = Data.MODELS[c.model].base
	return _round(b * (Data.SKINS[look.get("skin", "yok")].cost + Data.FINISHES[look.get("finish", "parlak")].cost + Boya.cost(look)), 100) + (1500 if int(look.get("num", 0)) > 0 else 0)

## Yeni görünümün bedeli: gövde rengi değişirse boya, desen değişirse sticker parası. Kendi tabancanla üçte biri.
func look_cost(c: Dictionary, look: Dictionary, home := false) -> int:
	var old := look_of(c)
	var t := 0.0
	if look.color != old.color or look.finish != old.finish:
		t += Data.MODELS[c.model].base * (REPAINT + Data.FINISHES[look.finish].cost)
	if look.skin != old.skin or look.skin1 != old.skin1 or look.skin2 != old.skin2:
		t += Data.MODELS[c.model].base * maxf(0.004, Data.SKINS[look.skin].cost)
	if look.iki != old.iki or look.iki_renk != old.iki_renk and look.iki != "yok":
		t += Data.MODELS[c.model].base * maxf(0.006, Boya.IKILI[look.iki].cost)
	if look.dov != old.dov or look.dov != "yok" and ["dov_yer", "dov_boy", "dov_renk"].any(func(k): return look[k] != old[k]):
		t += Data.MODELS[c.model].base * maxf(0.003, Boya.tattoo_cost(look)) # silmek de para
	if look.num != old.num:
		t += 1500
	return _round(t * (0.55 if home else 1.0), 100)

func set_look(c: Dictionary, look: Dictionary, home := false) -> bool:
	var cost := look_cost(c, look, home)
	if s.cash < cost:
		return false
	s.cash -= cost
	_log("modif")
	c.spent += cost
	if look.color != c.color or look.finish != look_of(c).finish:
		c["resprayed"] = true
	c.merge(look, true)
	_tone(c, "")
	c.erase("matte")
	s.xp += 8
	commit()
	return true

## Işık ve cam: neon, far rengi, cam rengi, cam yazısı.
const GLOW := {"neon": "yok", "neon_mode": "sabit", "far": "stok", "cam": "stok", "yazi": "", "yazi_renk": "stok", "yazi_yer": "arka"}

func glow_of(c: Dictionary) -> Dictionary:
	var q := GLOW.duplicate()
	for k in q:
		q[k] = c.get(k, q[k])
	return q

func has_neon(q: Dictionary) -> bool:
	return q.neon != "yok" or q.neon_mode == "gokkusagi"

## old'dan q'ya geçmenin bedeli. Sökmek ve neonun rengini değiştirmek bedava değil ama ucuzdur.
func glow_cost(c: Dictionary, old: Dictionary, q: Dictionary) -> int:
	var b: float = Data.MODELS[c.model].base
	var t := 0
	if has_neon(q) and not has_neon(old):
		t += maxi(4000, _round(b * 0.014, 500))
	elif has_neon(q) and (q.neon != old.neon or q.neon_mode != old.neon_mode):
		t += 1500
	if q.far != old.far and q.far != "stok":
		t += maxi(1500, _round(b * 0.004, 500))
	if q.cam != old.cam and q.cam != "stok":
		t += maxi(2000, _round(b * 0.006, 500))
	if q.yazi != "" and (q.yazi != old.yazi or q.yazi_renk != old.yazi_renk or q.yazi_yer != old.yazi_yer):
		t += 800
	return t

func set_glow(c: Dictionary, q: Dictionary) -> bool:
	var old := glow_of(c)
	q = GLOW.merged(q, true)
	q.yazi = Net.clean_name(q.yazi, Data.BANNER_MAX)
	if q.neon_mode == "gokkusagi" and old.neon_mode != "gokkusagi" and not Store.has("vitrin"):
		return false
	var cost := glow_cost(c, old, q)
	if s.cash < cost:
		return false
	s.cash -= cost
	_log("modif")
	c.spent += cost
	c.merge(q, true)
	commit()
	return true

## Kartta duran araba: seçilen, yoksa garajdaki en değerlisi.
func card_car() -> Dictionary:
	var best := {}
	for c in s.garage:
		if int(c.id) == int(s.card.car):
			return c
		if best.is_empty() or clean_value(c) > clean_value(best):
			best = c
	return best

# --- Gardırop, tabela ---
## Bir kere alınan kıyafet dolapta durur, sonra bedava giyilir.
func wear_cost(q: Dictionary) -> int:
	var t := 0
	for k in wear_new(q):
		var id: String = k.get_slice(":", 1)
		match k.get_slice(":", 0):
			"desen", "esarp_desen", "alt_desen": t += Data.PATTERNS[id].cost
			"kalip": t += Data.OUTFITS.kadin.ust.get(id, {"cost": 0}).cost
			"kalip_alt": t += Data.OUTFITS.kadin.alt.get(id, Data.OUTFITS.ortulu.alt.get(id, {"cost": 0})).cost
			"pelerin": t += Data.CAPES[id].cost
			"esarp_tip": t += Data.SCARVES[id].cost
			"bas": t += Data.HATS[id].cost
			"goz": t += Data.GLASSES[id].cost
			"sirt": t += Data.BACK_PRINT
			var x: t += Data.WARDROBE[x]
	return t

func wear_new(q: Dictionary) -> Array:
	q = Dress.PLAIN.merged(q, true)
	var out := []
	for k in ["ust", "alt", "ayak", "desen", "bas", "goz", "esarp", "kalip", "kalip_alt", "alt_desen", "esarp_tip", "esarp_desen", "pelerin"]:
		if q[k] != Dress.PLAIN[k]:
			out.append("%s:%s" % [k, q[k]])
	if q.sirt:
		out.append("sirt:1")
	return out.filter(func(x): return not x in s.me.own)

func wear(q: Dictionary) -> bool:
	var cost := wear_cost(q)
	for t in [[Data.HATS, q.bas], [Data.GLASSES, q.goz]]:
		if level() < t[0][t[1]].get("level", 1):
			return false
	if s.cash < cost:
		return false
	s.cash -= cost
	_log("diger")
	s.me.own.append_array(wear_new(q))
	s.me.on = q.duplicate()
	commit()
	return true

func sign_cost(q: Dictionary) -> int:
	var t := 0
	for k in ["zemin", "yazi"]:
		if q[k] != s.sign[k] and q[k] != "stok":
			t += Data.SIGN_COST[k]
	if q.neon and not s.sign.neon:
		t += Data.SIGN_COST.neon
	if q.slogan != s.sign.slogan and q.slogan != "":
		t += Data.SIGN_COST.slogan
	return t

func set_sign(q: Dictionary) -> bool:
	q.slogan = Net.clean_name(q.slogan, Data.SLOGAN_MAX)
	var cost := sign_cost(q)
	if s.cash < cost or q.neon and not s.sign.neon and level() < Data.NEON_SIGN_LEVEL:
		return false
	s.cash -= cost
	_log("yatirim")
	s.sign = q.duplicate()
	commit()
	return true

func set_plate(c: Dictionary, style: String, text: String) -> bool:
	text = text.strip_edges().to_upper().left(11)
	var cost := (Data.PLATE_COST if style != c.get("plate_style", "stok") else 0) + (Data.PLATE_TEXT if text != c.plate and text != "" else 0)
	if s.cash < cost:
		return false
	s.cash -= cost
	_log("modif")
	c.spent += cost
	c["plate_style"] = style
	if text != "":
		c.plate = text
	commit()
	return true

## Kendi garajında aletle takınca işçilik yok, tamircide yüzde yirmi işçilik var.
const LABOUR := 1.2

func _pay_mod(c: Dictionary, lv: int, price: float, home: bool) -> String:
	if level() < lv:
		return "level"
	var cost := _round(price * (1.0 if home else LABOUR), 500)
	if s.cash < cost:
		return "cash"
	s.cash -= cost
	_log("modif")
	c.spent += cost
	s.xp += 10
	return "ok"

func tune(c: Dictionary, id: String, home := false) -> String:
	var step := own_mod(c, id)
	if step >= Data.TUNES[id].steps.size():
		return "max"
	var r := _pay_mod(c, Data.TUNES[id].level[step], tune_cost(c, id, step), home)
	if r == "ok":
		c.get_or_add("mods", {})[id] = step + 1
		c.get("ozel", {}).erase(id)
		renew(c, id)
		commit()
	return r

func set_engine(c: Dictionary, id: String, home := false) -> String:
	if not id in engines_for(c) or c.get("engine", "stok") == id:
		return "max"
	var r := _pay_mod(c, Data.ENGINES[id].level, Data.ENGINES[id].price, home)
	if r == "ok":
		c["engine"] = id
		c.get("ozel", {}).erase("engine")
		renew(c, "engine")
		commit()
	return r

func set_exhaust(c: Dictionary, id: String, home := false) -> String:
	if c.get("exhaust", "stok") == id or Data.EXHAUSTS[id].has("pack"):
		return "max"
	var r := _pay_mod(c, Data.EXHAUSTS[id].level, exhaust_cost(c, id), home)
	if r == "ok":
		c["exhaust"] = id
		c.get("ozel", {}).erase("exhaust")
		cured = []
		commit()
	return r

## Günlük haklar (tow, fuel, boost, rent, tip): her biri oyun gününde bir kere. Store karşılığını alır, sonra use_gift çağırır.
func gift_left(id: String) -> bool:
	return int(s.gifts.get(id, 0)) < int(s.day)

func use_gift(id: String) -> void:
	s.gifts[id] = int(s.day)

## Çekicinin benzinliğe götürüp depoyu doldurması kaça gelir.
func rescue_gas(c: Dictionary, free_tow := false) -> int:
	return (0 if free_tow else tow_cost(c)) + int(ceilf((100.0 - float(c.fuel)) * FULL_TANK / 100.0))

## Çekicili araba pompada: para yetmezse beşte bir depo veresiye yazılır, kimse benzinlikte mahsur kalmaz.
func pump(c: Dictionary) -> int:
	var cost := refuel(c)
	if c.fuel < 20.0:
		var due := int(ceilf((20.0 - c.fuel) * FULL_TANK / 100.0))
		s.cash -= due
		c.spent += due
		_log("yol")
		c["fuel"] = 20.0
		commit()
		cost += due
	return cost

func refuel(c: Dictionary, gift := false) -> int:
	c["fuel"] = clampf(float(c.get("fuel", 30)), 0.0, 100.0)
	var need: float = 100.0 - c.fuel
	if gift:
		c["fuel"] = 100.0
		commit()
		return 0
	# Kasa eksideyse benzin alınmaz.
	if need <= 0 or s.cash <= 0:
		return 0
	var part := minf(1.0, s.cash / maxf(1.0, need * FULL_TANK / 100.0))
	var cost := mini(s.cash, int(ceilf(need * part * FULL_TANK / 100.0)))
	s.cash -= cost
	_log("yol")
	c["fuel"] = float(c.get("fuel", 30)) + need * part
	c.spent += cost
	commit()
	return cost

## Kilitlenmeyen fren (ABS) ve denge sistemi (ESP) hangi yıldan beri fabrikadan var? 0: hep vardı, yoksa hiç konmadı.
const ABS := {"fistik": 2008, "poyraz": 2001, "ruzgar": 0, "yayla": 0, "karayel": 0, "keci": 2003, "bozkir": 0, "atmaca": 1990, "lodos": 0, "kafile": 0, "minibus": 0, "doruk": 0, "kervan": 0, "akbaba": 1992, "makam": 0, "kasirga": 1998, "yirtici": 0, "simsek": 0, "kartalkaya": 0, "zirve": 0}
const ESP := {"fistik": 2012, "ruzgar": 2011, "yayla": 2007, "karayel": 2006, "keci": 2008, "bozkir": 2011, "lodos": 0, "kafile": 2012, "minibus": 2012, "doruk": 0, "kervan": 2006, "makam": 0, "yirtici": 0, "simsek": 0, "kartalkaya": 0, "zirve": 0}
static func has_aid(c: Dictionary, aid: Dictionary) -> bool:
	return aid.has(c.model) and int(c.get("year", Data.MODELS[c.model].years[1])) >= aid[c.model]

static func aids(c: Dictionary) -> String:
	var a := has_aid(c, ABS)
	return "ABS ve ESP var" if a and has_aid(c, ESP) else ("ABS var, ESP yok" if a else "ABS yok, teker kilitlenir")

## Sürülen arabanın kimliği ve yeri; yolda kalınca çekici oradan alır (ana sahne yazar).
static var driven := -1
static var drive_at := Vector2.ZERO

## Çekicinin garajdan arabaya yolu (m).
static func tow_far(c: Dictionary) -> float:
	var at := Vector2.ZERO
	if c.has("out"):
		at = Vector2(c.out[0], c.out[1])
	elif driven >= 0 and driven == int(c.get("id", -2)):
		at = drive_at
	else:
		return 0.0
	return far_of(Vector3(at.x, 0, at.y), Harita.home_pos())

const TOW_M := 4.0
static func tow_cost(c: Dictionary) -> int:
	# Ücret yakın yeri kapsar, sonrası metreyle artar.
	return _hook(c) + _round(maxf(0.0, tow_far(c) - 150.0) * TOW_M, 100)

static func _hook(c: Dictionary) -> int:
	var kg: float = Data.MODELS[c.model].kg if c.has("model") else 1200.0
	for q in TOWS:
		if kg <= q[0]:
			return q[1]
	return TOWS[-1][1]

static func crane_cost(c: Dictionary) -> int:
	return int(_hook(c) * CRANE)

## Kasa yetmezse çekici borca yazar; kimse yolda mahsur kalmaz.
var tow_min := 30
func tow(c: Dictionary) -> void:
	tow_min = 20 + int(tow_far(c) / PACE)
	s.cash -= tow_cost(c)
	_log("yol")
	commit()

## Araba devrildi: tavanı ezilir, ön camı kırılır. upside: tekerlerinin üstünde değil, vinç bekler.
func flip(c: Dictionary, upside: bool) -> void:
	for d in ["dent", "cam"]:
		if not d in c.defects:
			c.defects.append(d)
			c.known.append(d)
	if upside:
		c["ters"] = true
	commit()

## Vinç arabayı çevirir. Oyun ters dönmüş arabayla kapatılırsa ücret açılışta kesilir.
func lift(c: Dictionary, free_tow := false) -> int:
	var cost := crane_cost(c) + (0 if free_tow else tow_cost(c))
	c.erase("ters")
	s.cash -= cost
	_log("yol")
	commit()
	return cost

## Öne çıkan ilan: sıradaki üç alıcı hemen yazar. Fiyat uçuksa yine yazan olmaz.
func boost(c: Dictionary) -> void:
	c["boost"] = 3
	c["ping"] = now()
	commit()

## Sabah ödenen kiranın yarısı geri gelir.
func half_rent() -> int:
	s.cash += rent() / 2
	_log("kira")
	commit()
	return rent() / 2

## Satıştan sonra alıcının bahşişi.
func tip_of(price: int) -> int:
	return clampi(_round(price * 0.015, 250), 500, 7500)

func take_tip(price: int) -> int:
	s.cash += tip_of(price)
	_log("bahsis")
	commit()
	return tip_of(price)

## Test sürüşünde kaza: satıcı hasarı peşin alır ve biraz bozulur.
func test_crash(c: Dictionary) -> int:
	var cost := maxi(1000, fix_cost(c, "dent"))
	s.cash -= cost
	_log("tazminat")
	if not "dent" in c.defects:
		c.defects.append("dent")
		c.known.append("dent")
		c.told.append("dent")
		c.argued.append("dent")
		var cut := int(round(clean_value(c) * loss(c, "dent") / 1000.0) * 1000)
		c.floor -= cut
		c.ask -= cut
		if c.counter > 0:
			c.counter -= cut
	c.mood = maxi(1, c.mood - 1)
	commit()
	return cost

## Çarpma izi: arabanın kendi ekseninde yer ve derinlik. Aynı yere vurunca derinleşir.
func add_dent(c: Dictionary, at: Vector3, depth: float) -> void:
	var l: Array = c.get_or_add("dents", [])
	if at.x > 1.0:
		c.erase("burun")
	for q in l:
		if Vector3(q[0], q[1], q[2]).distance_to(at) < 0.35:
			q[3] = minf(0.46, maxf(q[3], depth) + 0.03)
			return
	if l.size() >= 8:
		l.pop_front()
	l.append([snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01), snappedf(depth, 0.01)])

## Tavan yere vurdu: at arabanın ekseninde değdiği yer, deep çökme (m). En çok yakın köşe çöker, sac öbürlerini de çeker.
func crush(c: Dictionary, at: Vector3, deep: float) -> void:
	var d: Dictionary = CarMeta.M[c.model]
	var l: Array = c.get_or_add("tavan", [0.0, 0.0, 0.0, 0.0])
	var most: float = minf(0.34, (d.top - Car.belt_of(d)) * 0.62)
	var fx := clampf((at.x - d.cabin_r) / (d.cabin_f - d.cabin_r), 0.0, 1.0)
	var fz := clampf(at.z / d.side * 0.5 + 0.5, 0.0, 1.0)
	for i in 4:
		var w := (fx if i < 2 else 1.0 - fx) * (fz if i % 2 else 1.0 - fz)
		# Ezildikçe direkler katlanır, daha zor ezilir.
		l[i] = snappedf(minf(most, float(l[i]) + deep * (0.12 + w * 1.3) * (1.0 - float(l[i]) / most)), 0.001)

func dent(c: Dictionary) -> void:
	if not "dent" in c.defects:
		c.defects.append("dent")
		c.known.append("dent")
		commit()

# --- Depo mezadı ---
func auction_in() -> int:
	return posmod(-s.day, AUCTION_EVERY)

func _make_lots() -> void:
	s["lots"] = []
	if auction_in() != 0 or not unlocked("depot"):
		return
	# Arada bir özel gece olur: depoların birinden nadir bir araba çıkar.
	var night := rng.randi_range(0, 4) if level() >= 8 and rng.randf() < 0.3 else -1
	var big := rng.randi_range(2, 4) if grand_in() == 0 else -1
	for i in rng.randi_range(5, 6):
		var l := {"n": 101 + i * 7, "car": {}, "loot": [], "done": false, "price": 0, "leader": "", "rivals": []}
		if i in [night, big] or rng.randf() < 0.75:
			l.car = _grand_car() if i == big else (make_car() if i != night else Satici.rare())
			l.car.known = l.car.defects.filter(func(d): return Data.DEFECTS[d].spot == "")
			if not "dirt" in l.car.defects:
				l.car.defects.append("dirt")
				l.car.known.append("dirt")
			l.car["seller"] = 0
		for k in rng.randi_range(1, 3) + int(l.car.is_empty()) * 2:
			l.loot.append(rng.randi() % Data.LOOT.size())
		var v := lot_value(l)
		l.price = int(round(maxf(1000, v * rng.randf_range(0.1, 0.22)) / 500.0) * 500)
		var order: Array = range(Data.RIVALS.size())
		for k in 3:
			var who: int = order.pop_at(rng.randi() % order.size())
			# Her rakip malı kendi gözüyle değerler; bütçesi baştan bellidir, oyuncuya göre değişmez.
			l.rivals.append({"id": who, "max": v * Data.RIVALS[who].nerve * rng.randf_range(0.72, 1.18)})
		s.lots.append(l)

## Büyük Mezat: ayda bir kadar olur, içinden Kartalkaya çıkar. Günü üç gün önceden duyurulur ki para hazırlansın.
func grand_in() -> int:
	return int(s.get("buyuk", 0)) - int(s.day) if int(s.get("buyuk", 0)) > 0 else -1

func _grand(news: Array) -> void:
	if level() < Data.MODELS.kartalkaya.level:
		return
	if grand_in() < 0:
		var wait := rng.randi_range(70, 90) if Yayla.owns("kartalkaya") else rng.randi_range(24, 36)
		s["buyuk"] = int(s.day) + wait
		s["buyuk"] += posmod(-int(s.buyuk), AUCTION_EVERY)
	if grand_in() == AUCTION_EVERY:
		news.append("BÜYÜK MEZAT üç gün sonra! Depolardan birinde tek elden çıkma bir Kartalkaya V8 varmış. Değeri %s dolayında, rakipler para topluyor." % Data.money(Data.MODELS.kartalkaya.base))
	elif grand_in() == 0:
		news.append("BÜYÜK MEZAT bugün! Kartalkaya V8 açık artırmada. Kaçıran en az bir ay bekler.")

func _grand_car() -> Dictionary:
	var c := make_car("kartalkaya")
	c.merge({"defects": [], "known": [], "told": [], "dents": [], "km": rng.randi_range(9, 28) * 1000, "color": ["Siyah", "Beyaz"][rng.randi() % 2]}, true)
	return c

func lot_value(l: Dictionary) -> float:
	var v := 0.0
	for i in l.loot:
		v += Data.LOOT[i][1]
	if not l.car.is_empty():
		v += real_value(l.car)
	return v

## Kapıdan görünen kadarıyla tahmin aralığı.
func lot_guess(l: Dictionary) -> Array:
	var lo := 1000.0
	var hi := 45000.0
	if not l.car.is_empty():
		lo += known_value(l.car) * 0.6
		hi += known_value(l.car)
	return [int(round(lo / 1000) * 1000), int(round(hi / 1000) * 1000)]

func bid_step(l: Dictionary) -> int:
	return maxi(500, int(round(l.price * 0.06 / 500.0) * 500))

## Bir rakibin hamlesi. call: 0 yeni teklif, 1 "satıyorum", 2 "satıyorum" ikinci kez.
func rival_bid(l: Dictionary, call: int) -> Dictionary:
	var order: Array = range(l.rivals.size())
	while not order.is_empty():
		var q: Dictionary = l.rivals[order.pop_at(rng.randi() % order.size())]
		var who: Dictionary = Data.RIVALS[q.id]
		var next: int = l.price + bid_step(l)
		if who.name == l.leader or next > q.max:
			continue
		if rng.randf() < (0.25 + who.late * 0.7 if call > 0 else 0.75 - who.late * 0.6):
			if rng.randf() < who.jump:
				next = mini(int(q.max), l.price + bid_step(l) * 3)
			l.price = int(round(next / 500.0) * 500)
			l.leader = who.name
			return who
	return {}

## big: gözdağı. Fiyatı çok yükseltir ama rakiplerin gözünü korkutabilir.
func my_bid(l: Dictionary, big: bool) -> bool:
	var next: int = l.price + bid_step(l) * (3 if big else 1)
	if next > s.cash or l.leader == "me" or full():
		return false
	l.price = next
	l.leader = "me"
	if big:
		for q in l.rivals:
			q.max *= rng.randf_range(0.86, 1.0)
	return true

func settle(l: Dictionary) -> Dictionary:
	l.done = true
	if l.leader != "me":
		commit()
		return {}
	var got := 0
	for i in l.loot:
		got += Data.LOOT[i][1]
	s.cash += got - l.price
	_log("depo")
	if not l.car.is_empty():
		l.car.paid = maxi(0, l.price - got)
		s.garage.append(l.car)
	s.xp += 15
	commit()
	return {"loot": got}

func list_car(c: Dictionary, price: int, honest: bool) -> void:
	if gifted(c):
		return
	c.listed = price
	c["disclosed"] = honest
	c.buyers = []
	c["ping"] = now() + rng.randf_range(8, 22)
	s.chats = s.chats.filter(func(q): return q.car != c.id)
	commit()

func unlist(c: Dictionary) -> void:
	c.listed = 0
	c.buyers = []
	s.chats = s.chats.filter(func(q): return q.car != c.id)
	commit()

# --- Yorumlar ---
## Son kırk yorumun ortalaması; hiç yorum yoksa 0.
func rating() -> float:
	var sum := 0.0
	for q in s.reviews:
		sum += q.stars
	return sum / s.reviews.size() if not s.reviews.is_empty() else 0.0

## Alıcıların güveni: -1.5 ile +0.9 arası. Az yorum az etkiler.
func trust() -> float:
	var n: int = s.reviews.size()
	return (rating() * n + 16.0) / (n + 4.0) - 4.0 - 0.25 * mini(2, guilty())

func _stars(c: Dictionary, b: Dictionary) -> int:
	var x := 4.3 - minf(1.2, loss_of(c, c.defects) * 2.5)
	if c.defects.is_empty():
		x += 0.4
	elif c.get("disclosed", false):
		x += 0.2
	else:
		x -= 0.3
	x += clampf((0.95 - b.offer / maxf(b.get("max", b.offer), 1.0)) * 4.0, -0.4, 0.4) + respect() * 0.003
	return clampi(roundi(x + rng.randf_range(-0.5, 0.5)), 2, 5)

# --- Trafik cezası ---
func ticket(kind: String, cost: int, text: String) -> void:
	s.cash -= cost
	_log("ceza")
	s.profit -= cost
	post("Trafik Şubesi", "%s Ceza: %s, hesabından kesildi." % [text, Data.money(cost)])
	commit()

# --- Mahkeme ---
## Bile bile saklanan kusuru alıcı sonradan ekspertizde görürse dava açar. Dosya s.cases içinde durur.
const COURT_DAYS := 3
## Vekil seçenekleri: kazanma, indirimli kapanma payı.
const COURT := {"avukat": [0.3, 0.45], "kendin": [0.08, 0.2]}

## Son on beş günde kaybedilen davalar: alıcılar duyar, güven düşer.
func guilty() -> int:
	return s.cases.filter(func(k): return k.stage == "kayip" and k.get("kind", "") == "" and int(s.day) - int(k.day) < 15).size()

func open_cases() -> Array:
	return s.cases.filter(func(k): return k.stage == "dava")

## Dava açılır. İstenen para arabanın fiyatını hiç bulmaz: en az yüzde 8'i, en çok yüzde 45'i.
func sue(k: Dictionary) -> Dictionary:
	var price: int = int(k.get("price", int(k.cost) * 5))
	var q := {"id": int(k.get("id", -1)), "who": k.who, "car": k.car, "price": price, "claim": _round(clampf(k.cost * 1.35, price * 0.08, price * 0.45), 500), "found": k.get("found", []), "day": s.day + COURT_DAYS, "stage": "dava", "side": "kendin", "told": false, "paid": 0}
	s.cases.push_front(q)
	while s.cases.size() > 12:
		s.cases.pop_back()
	s.rep = maxi(0, s.rep - 6)
	post(q.who, "%s ekspertize soktum%s. Bunu bile bile sakladın! Dava açtım, tazminat istiyorum: %s. Mahkemede görüşürüz." % [q.car, ", rapor elimde: " + names(q.found) if not q.found.is_empty() else ", kusurları tek tek çıktı", Data.money(q.claim)])
	return q

func settle_fee(q: Dictionary) -> int:
	return _round(q.claim * 0.7, 500)

func lawyer_fee(q: Dictionary) -> int:
	return maxi(5000, _round(q.claim * 0.12, 500))

func _fine(q: Dictionary, n: int) -> void:
	s.cash -= n
	_log("tazminat")
	s.profit -= n
	q.paid += n
	for x in s.deals:
		if int(x.id) == int(q.id):
			x.fine += n
			x.profit -= n

## Duruşmadan önce anlaşma: daha az öder, puan daha az düşer.
func make_peace(q: Dictionary) -> bool:
	if q.stage != "dava" or q.get("kind", "") == "satici" or s.cash < settle_fee(q):
		return false
	_fine(q, settle_fee(q))
	q.stage = "anlasma"
	q.told = true
	q.day = s.day
	if q.get("kind", "") != "yaya":
		_review(q.who, q.car, 2)
		s.rep = maxi(0, s.rep - 4)
	commit()
	return true

func hire_lawyer(q: Dictionary) -> bool:
	if q.stage != "dava" or q.side == "avukat" or s.cash < lawyer_fee(q):
		return false
	_fine(q, lawyer_fee(q))
	q.side = "avukat"
	commit()
	return true

# --- Yayaya çarpma ---
const HIT_FINE := 8000
const NAMES_HER := ["Fatma Hanım", "Ayşe Hanım", "Zehra Hanım", "Elif Hanım", "Hatice Hanım", "Derya Hanım"]
const NAMES_HIM := ["Mehmet Bey", "Hasan Bey", "Orhan Bey", "Kadir Bey", "Yusuf Bey", "İsmail Bey"]

## Bu hızla (km/sa) çarpılan insan ölür mü? 45'in altında ölmez.
func hit_kills(kmh: float) -> bool:
	return rng.randf() < clampf((kmh - 45.0) / 55.0, 0.0, 0.85)

## İstenen para: hıza ve seviyeye göre. Varlığının yarısını geçmez, oyuncu batmasın.
func hit_claim(kmh: float, dead: bool, fled: bool) -> int:
	var n := (90000.0 + kmh * 1500.0 if dead else 6000.0 + kmh * 450.0) * (1.0 + level() * 0.12) * (1.6 if fled else 1.0)
	var own := float(maxi(0, s.cash))
	for c in s.garage:
		own += float(c.get("paid", 0))
	return _round(minf(n, maxf(own * 0.5, 45000.0 if dead else 15000.0)), 500)

func sue_hit(who: String, kmh: float, dead: bool, fled: bool, c := {}) -> Dictionary:
	var q := {"id": -1, "kind": "yaya", "dead": dead, "who": who, "car": "", "price": 0, "claim": hit_claim(kmh, dead, fled), "found": [], "day": s.day + COURT_DAYS, "stage": "dava", "side": "kendin", "told": true, "paid": 0, "kmh": roundi(kmh)}
	# Trafik sigortası tazminatın çoğunu öder; kaçana ödemez.
	if not c.is_empty() and not fled and Bakim.valid(c, "sigorta"):
		q.claim = _round(q.claim * (1.0 - Bakim.COVER), 100)
		q["sigorta"] = true
	s.cases.push_front(q)
	while s.cases.size() > 12:
		s.cases.pop_back()
	s.rep = maxi(0, s.rep - (14 if dead else 6) - (8 if fled else 0))
	post("%s ailesi" % who if dead else who, ("Canımızı aldın. Dava açtık, kan parası istiyoruz: %s." if dead else "Bana çarptın, hastanelik oldum. Dava açtım, tazminat istiyorum: %s.") % Data.money(q.claim))
	commit()
	return q

## Duruşma günü: kazanılır, indirimle kapanır ya da kaybedilir (yüzde 10 mahkeme masrafıyla).
func _judge(q: Dictionary, news: Array) -> void:
	if q.get("kind", "") == "satici":
		Satici.judge(q, news)
		return
	var hit: bool = q.get("kind", "") == "yaya"
	var odds: Array = COURT[q.side] if not hit else {"avukat": [0.1, 0.6], "kendin": [0.03, 0.25]}[q.side]
	var r := rng.randf()
	q.told = false
	if r < odds[0]:
		q.stage = "kazandi"
		if hit:
			news.append("Mahkeme: %s davasında kusurun bulunmadı, para ödemiyorsun." % q.who)
			return
		_review(q.who, q.car, 2)
		news.append("Mahkeme: %s davayı kaybetti, tazminat ödemiyorsun. Ama yorumunu yazdı." % q.who)
		return
	var part: bool = r < odds[0] + odds[1]
	var n := _round(q.claim * (0.6 if part else 1.1), 500)
	_fine(q, n)
	q.stage = "kayip"
	if hit:
		s.rep = maxi(0, s.rep - 4)
		news.append("Mahkeme çarptığın %s davasında seni kusurlu buldu. Ödediğin %s: %s%s" % [q.who, "kan parası" if q.dead else "tazminat", Data.money(n), ", hâkim indirim yaptı." if part else ", masraflarla birlikte."])
		return
	_review(q.who, q.car, 1, true)
	s.rep = maxi(0, s.rep - (10 if part else 16))
	news.append("Mahkeme %s haklı buldu (%s). Ödediğin tazminat: %s%s" % [q.who, q.car, Data.money(n), ", hâkim indirim yaptı." if part else ", masraflarla birlikte."])

## lied: kusuru bile bile sakladın.
func _review(who: String, car: String, stars: int, lied := false) -> void:
	var kind = stars
	if stars == 5 and respect() >= 40 and rng.randf() < 0.55:
		kind = "inancli" if by_church() else "dindar"
	elif lied and respect() >= 15:
		kind = "yazik" if by_church() else "ayip"
		s.faith.respect = maxf(0, respect() - 25)
		s.rep = maxi(0, s.rep - 6)
	var t: String = Data.REVIEWS[kind][rng.randi() % Data.REVIEWS[kind].size()]
	s.reviews.push_front({"who": who, "car": car, "stars": stars, "text": t % car if "%s" in t else t, "day": s.day})
	s.votes += 1
	while s.reviews.size() > 40:
		s.reviews.pop_back()
	post("Yorumlar", "%s %d yıldız verdi: “%s”" % [who, stars, s.reviews[0].text])

## Memnun alıcı bazen üstünü almaz. Güvenilen, sevilen ustaya bahşiş daha sık ve daha çoktur.
func _thanks(c: Dictionary, b: Dictionary) -> void:
	if c.has("gal") or rng.randf() > 0.06 + respect() * 0.005 + maxf(0, trust()) * 0.12:
		return
	b["tip"] = clampi(_round(b.offer * 0.004 * (1.0 + respect() * 0.02), 50), 250, 7500)
	b["thanks"] = (["Senin gibi inançlı, sözü doğru insan az kaldı, üstü kalsın.", "Kilisede yan yana dua ettik, hakkını yemem. Bu da çocuklara.", "Kul hakkı gözeten usta, bu senin."] if by_church() else ["Senin gibi ehli Müslüman adam az kaldı, üstü kalsın.", "Camide yan yana saf tuttuk, hakkını yemem. Bu da çocuklara.", "Kul hakkı gözeten usta, bu senin."])[rng.randi() % 3] if respect() >= 40 and rng.randf() < 0.7 else ["Üstü kalsın usta.", "Dürüst davrandın, bu da çay parası.", "Uğraştın, emeğine sağlık."][rng.randi() % 3]
	s.cash += b.tip
	_log("bahsis")

# --- Cami ---
## Vakitler: ad, başladığı dakika.
const VAKIT := [["Öğle", 765], ["İkindi", 930], ["Akşam", 1125], ["Yatsı", 1215]]

## Mahallenin saygısı 0-100: camiye düzenli gidince yavaş yavaş artar, gitmeyince eksilmez.
func respect() -> float:
	return float(s.faith.respect)

## Şu anki vaktin sırası, öğleden önce -1.
func vakit() -> int:
	var i := -1
	for k in VAKIT.size():
		if s.time >= VAKIT[k][1]:
			i = k
	return i

func vakit_name(i: int) -> String:
	return "Cuma" if i == 0 and weekday() == 4 else VAKIT[i][0]

func prayed(i: int) -> bool:
	return s.faith.day == s.day and i in s.faith.done

func washed() -> bool:
	return s.faith.wudu == s.day

func wash_up() -> void:
	s.faith.wudu = s.day
	tick(5)
	commit()

## Namaz biter: yirmi dakika geçer. Vaktinde kılınan mahallede fark edilir; para ve seviye vermez.
func pray() -> void:
	var f: Dictionary = s.faith
	var i := vakit()
	if f.day != s.day:
		f.day = s.day
		f.done = []
	if i >= 0 and not i in f.done:
		f.done.append(i)
		f.cami += 1
		_devout(vakit_name(i) == "Cuma")
	tick(20)
	commit()

## Mahalle düzenli gideni fark eder: camiyle kilise bir sayılır, günde en çok dördü.
func _devout(big: bool) -> void:
	var f: Dictionary = s.faith
	if (f.done.size() if f.day == s.day else 0) + (f.dua.size() if f.dday == s.day else 0) > VAKIT.size():
		return
	if f.last != s.day:
		f.streak = f.streak + 1 if f.last == s.day - 1 else 1
		f.last = s.day
	f.respect = minf(100, respect() + 1.0 + 0.25 * mini(f.streak, 7) + (1.0 if big else 0.0))

# --- Kilise ---
## Günün dört bölümü: sabah, öğle, ikindi, akşam. Her bölümde bir dua sayılır.
func _part() -> int:
	return clampi(int((s.time - 540.0) / 195.0), 0, 3)

func worshipped() -> bool:
	return s.faith.dday == s.day and _part() in s.faith.dua

## Kilisede dua: yirmi dakika geçer; para ve seviye vermez.
func worship() -> void:
	var f: Dictionary = s.faith
	if f.dday != s.day:
		f.dday = s.day
		f.dua = []
	if not _part() in f.dua:
		f.dua.append(_part())
		f.kilise += 1
		_devout(weekday() == 6)
	tick(20)
	commit()

## Bugün yaktığın mumlar (mumlukta en çok on tanesi durur).
func candles() -> int:
	return int(s.faith.mum) if s.faith.mday == s.day else 0

func light_candle() -> void:
	s.faith.mum = mini(candles() + 1, 10)
	s.faith.mday = s.day
	tick(3)
	commit()

## Mahalle seni kiliseden mi tanıyor?
func by_church() -> bool:
	return int(s.faith.kilise) > int(s.faith.cami)

func charity(n: int) -> bool:
	if s.cash < n:
		return false
	s.cash -= n
	_log("sadaka")
	commit()
	return true

func _noticed() -> void:
	var list: Array = Data.RESPECT2 if by_church() else Data.RESPECT
	while s.faith.seen < list.size() and respect() >= list[s.faith.seen][0]:
		post(list[s.faith.seen][1], list[s.faith.seen][2])
		s.faith.seen += 1

## Alıcının ilk sözü: seni camiden ya da yorumlardan tanıyorsa söyler.
func _greeting(line: String) -> String:
	var n: int = s.reviews.size()
	if respect() >= 40 and rng.randf() < 0.3:
		if by_church():
			return ["Seni kiliseden tanırım usta, sözüne güvenirim.", "Mahallede inançlı, doğru insan diyorlar senin için, ona geldim."][rng.randi() % 2]
		return ["Seni camiden tanırım usta, sözüne güvenirim.", "Mahallede ehli Müslüman adam diyorlar senin için, ona geldim."][rng.randi() % 2]
	if guilty() > 0 and rng.randf() < 0.4:
		return "Seninle mahkemelik olan varmış, duydum. Ekspertize sokmadan almam."
	if n >= 5 and rating() >= 4.4 and rng.randf() < 0.3:
		return "Yorumlarını okudum, herkes memnun. Hayırlısı bakalım."
	if n >= 3 and rating() < 2.8 and rng.randf() < 0.5:
		return "Yorumların pek iç açıcı değil usta. İyice bakacağım."
	return line

## Fiyatı beğenen bir alıcı bulursa döndürür. Pahalı ilana kimse yazmaz.
func _visit(c: Dictionary, tries := 1) -> Dictionary:
	for i in tries:
		var b: Dictionary = Data.BUYERS[rng.randi() % Data.BUYERS.size()]
		var seen := []
		for d in c.defects:
			if c.disclosed and d in c.known or Data.DEFECTS[d].spot == "" or rng.randf() < b.eye:
				seen.append(d)
		var worth: float = clean_value(c) * maxf(0.3, 1.0 - loss_of(c, seen)) * b.mul * (rng.randf_range(0.88, 1.01) if easy() else rng.randf_range(0.87, 1.0)) * (1.0 + trust() * 0.025) * (1.01 if Bonds.glowing() else 1.0) * (1.02 if Story.ally() == "ortak" else 1.0) * (Gunluk.CHARM if Gunluk.charm() else 1.0)
		# Modifiyeyi herkes aynı görmez: meraklısı fazlasını verir, aile arabası arayan umursamaz.
		worth += (mods_cost(c) + special_worth(c)) * (b.tune - 0.75)
		if c.listed > worth * 1.3 or c.buyers.any(func(x): return x.name == b.name) or s.chats.any(func(x): return x.who == b.name and not x.done):
			continue
		var first := minf(c.listed, worth * rng.randf_range(0.84, 0.94))
		return {"name": b.name, "line": _greeting(b.line), "max": worth, "seen": seen, "offer": int(round(first / 1000.0) * 1000), "mood": b.mood}
	return {}

# --- Alıcılarla mesajlaşma ---
const MAX_CHATS := 3

func thread(id: int) -> Dictionary:
	for q in s.chats:
		if int(q.id) == id:
			return q
	return {}

func unread() -> int:
	return s.chats.filter(func(q): return q.new).size()

func _say(q: Dictionary, t: String, wait := false) -> void:
	q.log.append([false, t])
	q.new = true
	q.wait = wait
	q.t = now()
	event.emit("mesaj", q)

## Haber mesajı: banka, usta, yarışçılar.
func post(who: String, t: String) -> void:
	for q in s.chats:
		if q.who == who and q.car == -1:
			_say(q, t)
			return
	var q := {"id": s.next_chat, "who": who, "car": -1, "stage": "", "log": [], "wait": false, "t": now(), "new": true, "done": true}
	s.next_chat += 1
	s.chats.push_front(q)
	_say(q, t)

func _threads() -> void:
	var n := now()
	var day: bool = s.time >= 540 and s.time < 1260
	for c in s.garage.duplicate():
		if c.listed <= 0 or not day or n < c.get("ping", 0.0):
			continue
		if c.has("gal"):
			_salesman(c)
			continue
		if shut():
			continue
		if s.chats.filter(func(q): return q.car == c.id and not q.done).size() >= MAX_CHATS:
			c["ping"] = n + 20
			continue
		var up: bool = c.get("boost", 0) > 0
		var b := _visit(c, 4 if up else 1)
		var hot := clampf(known_value(c) / maxf(c.listed, 1), 0.7, 1.3)
		c["ping"] = n + rng.randf_range(16, 48) / hot / (0.8 + s.rep / 250.0 + trust() * 0.12)
		if up:
			c["boost"] = int(c.boost) - 1
			c["ping"] = n + 4
		if b.is_empty():
			c["cold"] = int(c.get("cold", 0)) + 1
			continue
		c["cold"] = 0
		var q := {"id": s.next_chat, "who": b.name, "car": c.id, "stage": "var", "log": [], "wait": true, "t": n, "new": true, "done": false, "b": b, "eta": 0.0}
		s.next_chat += 1
		s.chats.push_front(q)
		_say(q, ["Merhaba, %s duruyor mu?", "Selam, %s ilanı için yazdım. Satıldı mı?", "Kolay gelsin, %s hâlâ satılık mı?"][rng.randi() % 3] % Data.MODELS[c.model].name, true)
	for q in s.chats:
		if q.done:
			continue
		var c := find(q.car, "garage")
		if c.is_empty() or c.listed <= 0:
			q.done = true
			q.wait = false
		elif q.stage == "yolda" and n >= q.eta and not q.b.get("here", false) and shut():
			_lose(q, "Geldim ama garaj kapalıydı, geri döndüm.")
		elif q.stage == "yolda" and n >= q.eta and not q.b.get("here", false):
			q.b["here"] = true
			q.t = n
			_say(q, "Geldim, kapındayım.")
			event.emit("geldi", q)
		elif q.stage == "yolda" and q.b.get("here", false) and not q.b.get("came", false) and n - q.t > 150:
			_lose(q, "Kimse çıkmadı, bekledim gittim. Olmaz böyle.")
		elif q.wait and n - q.t > 110:
			_lose(q, ["Cevap gelmedi, başka araba buldum.", "İlgilenmiyorsunuz herhalde. İyi günler.", "Neyse, başkasıyla anlaştım."][rng.randi() % 3])
	while s.chats.size() > 24:
		s.chats.pop_back()

func _lose(q: Dictionary, t: String) -> void:
	var c := find(q.car, "garage")
	if not c.is_empty():
		c.buyers = c.buyers.filter(func(b): return b.name != q.who)
	q.done = true
	q.stage = "bitti"
	_say(q, t)

## Oyuncunun verebileceği cevaplar: [kimlik, yazı].
func replies(q: Dictionary) -> Array:
	var c := find(q.car, "garage")
	if q.done or not q.wait or c.is_empty():
		return []
	match q.stage:
		"var":
			return [["evet", "Duruyor, buyurun."], ["acele", "Duruyor ama arayanı çok, elinizi çabuk tutun."], ["yok", "Satıldı, kusura bakmayın."]]
		"masraf":
			var known: Array = c.known
			var out := [["durust", "Hatasız, boyasız." if known.is_empty() else "Açık konuşayım: %s." % names(known)]]
			if not known.is_empty():
				out.append(["sakla", "Hiçbir masrafı yok, tertemiz."])
			return out + [["gel", "Gelin, kendiniz bakın."]]
		"fiyat":
			var cut := _round(c.listed * 0.03, 1000)
			return [["sabit", "Fiyat son, pazarlık yok."], ["gelince", "Gelin görün, bir çayımı için, konuşuruz."], ["in", "Sizin için %s olur." % Data.money(c.listed - cut)]]
		"zaman":
			return [["olur", "Olur, bekliyorum."], ["sonra", "Bugün olmaz, yarın gelin."]]
	return []

func reply(q: Dictionary, id: String) -> void:
	var c := find(q.car, "garage")
	var text := ""
	for r in replies(q):
		if r[0] == id:
			text = r[1]
	if text == "" or c.is_empty():
		return
	var b: Dictionary = q.b
	q.log.append([true, text])
	q.wait = false
	q.new = false
	match id:
		"yok":
			q.done = true
			_say(q, "Hayırlı olsun, sağ olun.")
		"acele":
			if rng.randf() < 0.3:
				_lose(q, "Aceleye gelmem ben. Kalsın.")
			else:
				b.max *= 1.02
				_ask_next(q)
		"evet":
			_ask_next(q)
		"durust":
			for d in c.known:
				if not d in b.seen:
					b.seen.append(d)
					b.max -= clean_value(c) * loss(c, d) * 0.7
			b["told"] = true
			b.mood += 1
			b.offer = mini(b.offer, _round(b.max * 0.93, 1000))
			if b.max < c.listed * 0.62:
				_lose(q, "Dürüstlüğünüz için sağ olun ama bana göre değil.")
			else:
				_say(q, "Açık sözlüsünüz, sevdim. ")
				_come(q)
		"sakla":
			q["lied"] = true
			b.max *= 1.03
			_come(q)
		"gel":
			_come(q)
		"sabit":
			if rng.randf() < 0.35:
				_lose(q, "Pazarlıksız araba mı olur? Hayırlı işler.")
			else:
				b.offer = maxi(b.offer, _round(minf(b.max, c.listed) * 0.96, 1000))
				_come(q)
		"gelince":
			_come(q)
		"in":
			c.listed -= _round(c.listed * 0.03, 1000)
			b.mood += 1
			_come(q)
		"olur":
			_on_way(q, now() + rng.randi_range(5, 12) * 5)
		"sonra":
			if rng.randf() < 0.4:
				_lose(q, "Yarına kadar bekleyemem, kalsın.")
			else:
				_on_way(q, (s.day + 1) * 1440.0 + 570 + rng.randi_range(0, 12) * 10)
	commit()

func _ask_next(q: Dictionary) -> void:
	q.stage = "masraf" if rng.randf() < 0.55 else "fiyat"
	_say(q, {"masraf": ["Masrafı, boyası, değişeni var mı?", "Hatası var mı arabanın?"], "fiyat": ["Son ne olur?", "Pazarlık payı var mı?"]}[q.stage][rng.randi() % 2], true)

func _come(q: Dictionary) -> void:
	q.stage = "zaman"
	if s.time > 1200:
		_on_way(q, (s.day + 1) * 1440.0 + 570 + rng.randi_range(0, 12) * 10)
		return
	_say(q, ["Yakındayım, birazdan gelip bakayım mı?", "Tamam, bugün gelip göreyim. Müsait misiniz?"][rng.randi() % 2], true)

func _on_way(q: Dictionary, at: float) -> void:
	var c := find(q.car, "garage")
	q.stage = "yolda"
	q.eta = at
	q.b["eta"] = at
	c.buyers.append(q.b)
	_say(q, "Tamam, %s%s gibi oradayım." % ["yarın " if at >= (s.day + 1) * 1440.0 else "", clock(at)])

func counter_buyer(c: Dictionary, b: Dictionary, price: int) -> String:
	if price <= b.max:
		b.offer = price
		sell(c, b)
		return "ok"
	b.mood -= 1
	if b.mood <= 0:
		c.buyers.erase(b)
		_over(b)
		commit()
		return "left"
	b.offer = int(round(lerpf(b.offer, minf(b.max, price), 0.6) / 1000.0) * 1000)
	commit()
	return "counter"

func _over(b: Dictionary) -> void:
	for q in s.chats:
		if q.who == b.name and not q.done:
			q.done = true
			q.wait = false

## Alıcının gördüğü kusura cevap: itibarın iyiyse inanır, teklifini biraz yükseltir.
func reassure(c: Dictionary, b: Dictionary, d: String) -> Dictionary:
	# Aynı kusur bir alıcıya bir kere anlatılır.
	if d in b.get("answered", []) or not d in c.defects:
		return {"up": 0, "text": "Onu konuştuk ya abi."}
	b.get_or_add("answered", []).append(d)
	var gap: float = clean_value(c) * loss(c, d) * 0.4
	if rng.randf() < 0.3 + s.rep / 220.0 + trust() * 0.08:
		var up := int(minf(gap, maxf(0, c.listed - b.offer)) / 1000.0) * 1000
		b.offer += up
		b.max = maxf(b.max + gap * 0.5, b.offer)
		commit()
		return {"up": up, "text": ["Haklısın, o küçük iş. Biraz çıkayım.", "Dürüst adamsın, belli. Teklifimi artırıyorum.", "Tamam, onu ben hallederim."][int(c.id + b.answered.size()) % 3] if up > 0 else "Tamam, o konuda anlaştık."}
	if b.mood > 1 and rng.randf() < 0.4:
		b.mood -= 1
	commit()
	return {"up": 0, "text": ["Yok abi, ben anlarım bu işlerden.", "Bana masal anlatma ya!", "Sen öyle diyorsun ama usta öyle demez."][int(c.id + b.answered.size()) % 3]}

func profit_at(c: Dictionary, price: int) -> int:
	return price - int(c.paid) - int(c.spent)

## Alıcı neyi biliyor? İlana ya da mesaja dürüstçe yazdığın her kusuru, bir de gözle görüleni; ilandan sonra çıkanlar dahil.
func heard(c: Dictionary, b: Dictionary) -> Array:
	var fresh := []
	for d in c.defects:
		if not d in b.seen and (Data.DEFECTS[d].spot == "" or d in c.known and (c.get("disclosed", false) or b.get("told", false))):
			b.seen.append(d)
			fresh.append(d)
	return fresh

func sell(c: Dictionary, b: Dictionary) -> int:
	# Aynı arabanın parası iki kere alınmaz.
	if b.offer <= 0 or gifted(c) or find(int(c.id), "garage").is_empty():
		return 0
	var p := profit_at(c, b.offer)
	c.erase("dert")
	c.erase("ozel") # parça arabayla gider, paket oyuncuda kalır
	s.cash += b.offer
	_log("satis")
	s.profit += p
	s.sold += 1
	_deal(c, b.offer, "satış")
	s.xp += 25 + clampi(p / 1500, 0, 90)
	heard(c, b)
	var hidden: Array = c.defects.filter(func(d): return not d in b.seen)
	if hidden.is_empty():
		s.rep = mini(100, s.rep + 4)
		s.soon.append({"day": s.day + 1, "who": b.name, "car": Data.MODELS[c.model].name, "stars": _stars(c, b)})
		_thanks(c, b)
	else:
		# Bilerek sakladığın kusur tam, haberin olmayan yarım tazminat.
		var guilt := loss_of(c, hidden.filter(func(d): return d in c.known)) + 0.4 * loss_of(c, hidden.filter(func(d): return not d in c.known))
		s.complaints.append({"id": int(c.id), "day": s.day + 2, "who": b.name, "car": Data.MODELS[c.model].name, "price": b.offer, "found": hidden.slice(0, 3), "cost": int(clean_value(c) * guilt * 0.8), "lied": hidden.any(func(d): return d in c.known), "open": c.get("disclosed", false) or b.get("told", false)})
	if not hidden.any(func(d): return d in c.known):
		Gunluk.mark("sat")
	s.garage.erase(c)
	for q in s.chats:
		if q.car == c.id and not q.done:
			q.done = true
			q.wait = false
	commit()
	return p

# --- Gün ---
func next_day() -> Array:
	var news := []
	s.day += 1
	s.time = 480.0
	s.raced = 0
	s.cash -= rent()
	_log("kira")
	news.append("Dükkân kirası ödendi: " + Data.money(rent()))
	_payday(news)
	_market_day()
	_aging(news)
	Bakim.morning(news)
	Zirve.morning(news)
	_instalment(news)
	for k in s.complaints.duplicate():
		if k.day <= s.day:
			s.complaints.erase(k)
			var bad: bool = k.get("lied", true)
			# Bilerek saklanan kusur ekspertizde daha kolay ortaya çıkar ve mahkemelik olur.
			if rng.randf() >= (0.6 if bad else 0.55):
				_review(k.who, k.car, 4 if rng.randf() < 0.6 else 5)
			elif bad and k.cost > 0:
				var q := sue(k)
				news.append("%s sattığın %s için dava açtı! Duruşma %d. günde. Telefondaki Mahkeme sayfasına bak." % [q.who, q.car, q.day])
			elif not bad and k.get("open", false):
				# Bildiğini söylemişsin, gerisinden senin de haberin yokmuş: ne dava ne tazminat.
				_review(k.who, k.car, 3)
				news.append("%s, %s arabasında senin de bilmediğin bir kusur buldu: %s. Bildiğini dürüstçe yazdığın için dava açmadı. Satmadan önce ekspertize sokarsan bu da olmaz." % [k.who, k.car, names(k.get("found", []))])
			else:
				_review(k.who, k.car, 1 if bad else 2, bad)
				s.cash -= k.cost
				_log("tazminat")
				s.profit -= k.cost
				for q in s.deals:
					if int(q.id) == int(k.get("id", -1)):
						q.fine += k.cost
						q.profit -= k.cost
				s.rep = maxi(0, s.rep - 12)
				news.append("%s satıştan sonra kusur buldu (%s). Ödediğin tazminat: %s" % [k.who, k.car, Data.money(k.cost)])
	for q in open_cases():
		if q.day <= s.day:
			_judge(q, news)
	for q in s.soon.duplicate():
		if q.day <= s.day:
			s.soon.erase(q)
			_review(q.who, q.car, q.stars)
	_noticed()
	_member_day(news)
	Bonds.morning(news)
	Aile.morning(news)
	Gunluk.morning(news)
	_fill_market()
	Gunluk.advert()
	_grand(news)
	_make_lots()
	_make_wrecks()
	Hurda.morning(news)
	Lunapark.morning(news)
	Satici.morning(news)
	Tamir.morning(news)
	if not s.lots.is_empty():
		if s.lots.any(func(l): return l.car.has("nadir")):
			news.append("Bu mezat ÖZEL GECE: depoların birinde nadir bir araba varmış! Rakipler de duydu, para hazırla.")
		news.append("Bugün depo mezadı var! %d depo açılacak, %s." % [s.lots.size(), hours("depot")])
	if weekday() in Data.RACE_DAYS and unlocked("race"):
		news.append("Bu akşam yarış var! Saat 20:00'den sonra sahil yolunda.")
	for c in s.garage:
		# Dün gelip anlaşamayanlar gitti.
		for b in c.buyers.filter(func(x): return x.get("came", false)):
			_over(b)
			c.buyers.erase(b)
		c["ping"] = now() + rng.randf_range(62, 100)
		if c.listed > 0 and c.get("cold", 0) > 5:
			news.append("%s ilanına kimse yazmıyor. Fiyatı düşürmeyi dene." % Data.MODELS[c.model].name)
		c["cold"] = 0
	if shut() and s.garage.any(func(c): return c.listed > 0 and not c.has("gal")):
		news.append("Garajın kapalı, alıcı gelmiyor. Telefondaki Garajım sayfasından açabilirsin.")
	if s.debt > 0 and s.cash > s.debt + LOAN:
		s.cash -= s.debt
		_log("banka")
		news.append("Necati Usta'ya borcunu ödedin: " + Data.money(s.debt))
		s.debt = 0
	if s.garage.all(gifted) and s.cash < 90000:
		var loan: int = maxi(LOAN, 130000 - s.cash)
		s.cash += loan
		_log("banka")
		s.debt += loan
		news.append("Necati Usta sana %s borç verdi. Düştüğün yerden kalk!" % Data.money(loan))
		_fill_market()
	commit()
	if autosave and FileAccess.file_exists(SAVE):
		spare()
	return news

# --- Hurdacı ---
## Hurdacının kapısındaki iki pert araba: ucuz ama işi çok, kaydı ağır hasarlı.
const WRECK_LEVEL := 6

func _make_wrecks() -> void:
	s.wrecks = []
	if level() < WRECK_LEVEL:
		return
	for i in 2:
		var c := make_car()
		for d in ["heavy", "dent", "dirt"] + [["bumper", "oil", "brakes"], ["lamp", "gasket", "tires"]][rng.randi() % 2]:
			if not d in c.defects and not (d in ["lamp", "bumper"] and not CarMeta.M.get(c.model, {}).has("steer")):
				c.defects.append(d)
		c.known = c.defects.duplicate()
		c.told = c.known.duplicate()
		c["wreck"] = true
		c.ask = _round(real_value(c) * rng.randf_range(0.62, 0.8), 1000)
		c.seller = 1
		s.wrecks.append(c)

func buy_wreck(c: Dictionary) -> String:
	if not c in s.wrecks: # aynı hurda iki kez alınmaz
		return "yok"
	if full():
		return "full"
	if s.cash < c.ask:
		return "cash"
	s.wrecks.erase(c)
	_buy(c, c.ask)
	return "ok"

func can_scrap(list: Array) -> bool:
	return list.any(func(c): return Hurda.can_sell(c) and Hurda.fetch(c) == 0)

func scrap_price(c: Dictionary) -> int:
	return Hurda.worth(c)

func scrap(c: Dictionary, got := -1) -> void:
	if gifted(c):
		return
	var n := scrap_price(c) if got < 0 else got
	_deal(c, n, "hurda")
	s.profit += n - int(c.get("paid", 0)) - int(c.get("spent", 0))
	s.cash += n
	Hurda.keep(c)
	_log("hurda")
	s.garage.erase(c)
	s.chats = s.chats.filter(func(q): return q.car != c.id)
	s.xp += 5
	commit()

# --- Gece yarışları ---
const RACE_M := 402.0
const RACES_A_NIGHT := 4

## Pert kayıtlı, şasesi oynamış ya da dağılmış araba ruhsatına yarışamaz.
func is_wreck(c: Dictionary) -> bool:
	return "heavy" in c.defects or "chassis" in c.defects or loss_of(c, c.defects) > 0.45

func race_block(c: Dictionary, kind: String) -> String:
	if level() < Data.RACES[kind].level:
		return "Seviye %d olunca açılır." % Data.RACES[kind].level
	if s.raced >= RACES_A_NIGHT:
		return "Bu gecelik bu kadar, polis geliyor!"
	if "olu" in c.defects:
		return "Bu arabanın motoru çalışmıyor. Önce tamir ettir."
	if kind == "pink" and gifted(c):
		return "Paketle gelen arabanın ruhsatı devredilmez, o hep senin."
	if kind == "pink" and is_wreck(c):
		return "Pert kayıtlı ya da dağılmış arabanın ruhsatı kabul edilmez."
	if kind == "pink" and "lien" in c.defects:
		return "Hacizli arabanın ruhsatı devredilmez."
	if kind == "pink" and full():
		return "Kazanırsan koyacak yerin yok. Garajda yer aç."
	return ""

## Arabanın kusursuz sürüşle 400 metresi (saniye).
func quarter(c: Dictionary) -> float:
	var p := CarPhysics.new().setup(c)
	var t := 0.0
	while p.pos.x < RACE_M and t < 60:
		p.step(1.0 / 60, 1, 0, 0)
		t += 1.0 / 60
	return t

## Rakip hem arabanın orijinaline hem bugünkü hâline bakar: hiç güçlendirmeden geçemezsin, güçlendirdikçe o da hızlanır.
func make_rival(c: Dictionary, kind: String) -> Dictionary:
	var stock := {"model": c.model, "defects": [], "mods": {}}
	var a := quarter(stock)
	var b := minf(a, quarter(c))
	var goal: float = lerpf(a, b, 0.5) * ({"fun": 0.965, "bet": 0.955, "pink": 0.945}[kind] - 0.0012 * mini(s.wins, 30))
	var want := known_value(c)
	var keys: Array = Data.MODELS.keys().filter(func(k): return Data.MODELS[k].kg < 1800 and model_open(k))
	keys.sort_custom(func(x, y): return absf(Data.MODELS[x].base * 0.8 - want) < absf(Data.MODELS[y].base * 0.8 - want))
	var car := make_car()
	var who: Dictionary = Data.RACERS[rng.randi() % Data.RACERS.size()]
	var model: String = keys[rng.randi() % 3]
	var years: Array = Data.MODELS[model].years
	car.merge({"model": model, "year": rng.randi_range((years[0] + years[1]) / 2, years[1]), "defects": [], "known": [], "told": [], 
		"num": rng.randi_range(1, 99), "exhaust": ["spor", "cift", "titan"][rng.randi() % 3], "rim": Data.RIMS.keys()[rng.randi_range(1, 4)], "mods": {"tires": 1}}, true)
	car.merge(Boya.racer(rng), true)
	var lo := 20.0
	var hi := 1600.0
	for i in 9:
		car["hp"] = sqrt(lo * hi)
		if quarter(car) > goal:
			lo = car.hp
		else:
			hi = car.hp
	return {"who": who, "car": car, "time": quarter(car), "hp": roundi(power(car)), "react": rng.randf_range(0.12, 0.38)}

func bet_max() -> int:
	return maxi(0, _round(minf(s.cash * 0.5, 12000.0 * level()), 1000))

## Yarış bitti. Ruhsatınada kaybeden arabasını bırakır.
func finish_race(c: Dictionary, r: Dictionary, kind: String, bet: int, won: bool) -> int:
	var got := 0
	if kind == "dost":
		return 0
	s.raced += 1
	s.races[kind] += 1
	s.wins += int(won)
	s.xp += ({"fun": 20, "bet": 35, "pink": 80}[kind] if won else 6)
	s.rep = clampi(s.rep + (1 if won else 0), 0, 100)
	if won:
		Gunluk.mark("yaris")
	match kind:
		"fun":
			got = 400 * level() if won else 0
			s.cash += got
			_log("yaris")
		"bet":
			got = bet if won else -bet
			s.cash += got
			_log("yaris")
		"pink":
			if won:
				var x: Dictionary = r.car
				x["engine"] = "stok"
				x.erase("hp")
				x["paid"] = 0
				x["fuel"] = 40
				s.garage.append(x)
			else:
				_deal(c, 0, "yarış")
				s.garage.erase(c)
				s.chats = s.chats.filter(func(q): return q.car != c.id)
	commit()
	return got

# --- Kayıt ---
var spare_at := -SPARE_EVERY
func save_game() -> void:
	Kilit.later(SAVE, s, func():
		if Time.get_ticks_msec() - spare_at >= SPARE_EVERY:
			spare())

## Az önce sağlam yazılan kaydın kopyası. Kopya da önce yan dosyaya gider, yarım kalırsa eskisi durur.
func spare() -> void:
	if DirAccess.copy_absolute(SAVE, SPARE + ".tmp") == OK and DirAccess.rename_absolute(SPARE + ".tmp", SPARE) == OK:
		spare_at = Time.get_ticks_msec()

func load_game() -> bool:
	for p in [SAVE, SPARE]:
		if not FileAccess.file_exists(p):
			continue
		var d = Kilit.read(p)
		if _good(d):
			_open(d)
			return true
		# Bozuk dosya silinmez, incelenebilsin diye kenara konur.
		DirAccess.rename_absolute(p, p + ".bozuk")
	return false

static func _good(d) -> bool:
	return d is Dictionary and [d.get("cash"), d.get("xp"), d.get("day")].all(func(x): return x is float or x is int) and d.get("market") is Array and d.get("garage") is Array and (d.garage + d.market).all(func(c): return c is Dictionary and c.has("model"))

## Başka telefondan taşınan kayıt. Tanımadığı araba varsa almaz.
func import_save(d: Dictionary) -> bool:
	if not _good(d):
		return false
	for c in d.garage + d.market:
		if not c is Dictionary or not Data.MODELS.has(c.get("model")):
			return false
	_open(d)
	commit()
	return true

## Eski sürümün kaydını bugünkü sürüme getirir. Sürüm testleri: tests/eski
func _open(d: Dictionary) -> void:
	s = _ints(d)
	if int(s.get("ver", 0)) < 8:
		_upgrade()
	if int(s.ver) < 9:
		_upgrade9()
	var i := 0
	for c in s.garage + s.market + s.get("lots", []).map(func(l): return l.car).filter(func(x): return not x.is_empty()):
		c.merge({"mods": {}, "fuel": 40, "argued": [], "chat": [], "loc": false, "vin": _vin(), "vin_known": false, "q": {}, "dents": [], "told": c.known.duplicate(), "spot": i % World.PARK.size()})
		if c.get("ters", false): # ters dönmüşken kapatmak masraftan kurtarmaz
			c.erase("ters")
			if c in s.garage:
				s.cash -= crane_cost(c) + tow_cost(c)
		# Alıcıya gösterilirken kapanmışsa araba dükkâna döner.
		if c.get("show", false):
			c.erase("show")
			c.erase("out")
		i += 1
	# Mesajdaki alıcı ile kapıya gelen alıcı aynı kişi: kayıttan sonra yeniden bağlanır.
	for q in s.get("chats", []):
		var c := find(q.car, "garage")
		for k in (0 if c.is_empty() else c.buyers.size()):
			if c.buyers[k].name == q.who and q.has("b") and not q.done:
				c.buyers[k] = q.b
	s.merge({"lots": []})
	_fill(s, FRESH.duplicate(true))
	# Motor vinci artık yok: motor işini yalnız usta yapar, alanın parası geri verilir.
	if s.tools.has("vinc"):
		if int(s.tools.vinc) > 0:
			s.cash += 85000
			post("Yedek Parçacı", "Motor indirme işini artık yalnız usta yapıyor. Aldığın motor vincinin parası (85.000 TL) kasana geri yatırıldı.")
		s.tools.erase("vinc")
	if s.has("inbox9"):
		s.erase("inbox9")
		post("Mahkeme", "Açık davan düştü. Kusurunu yazan satıcıya yanlışlıkla dava açılıyordu, düzeltildi. Artık dürüst satana dava yok.")
	if s.park < 0:
		s.park = _old_park()
	if s.gal > 0 and s.staff.is_empty():
		_hire()

## Eski kayıtta olmayan alanları, iç içe olanlar dahil ekler; var olana dokunmaz.
static func _fill(d: Dictionary, fresh: Dictionary) -> void:
	for k in fresh:
		if not d.has(k):
			d[k] = fresh[k]
		elif d[k] is Dictionary and fresh[k] is Dictionary:
			_fill(d[k], fresh[k])

## 0.23 ve öncesi: dürüst satana da dava açılabiliyordu, yeni takılan parça eski arızayı silmiyordu.
func _upgrade9() -> void:
	s["ver"] = 9
	for k in s.get("complaints", []):
		k["lied"] = false
		k["open"] = true
	var old: int = s.get("cases", []).size()
	if old > 0:
		s.cases = s.cases.filter(func(k): return k.stage != "dava")
		if s.cases.size() < old:
			s.get_or_add("inbox9", true)
	for c in s.garage:
		var o: Dictionary = c.get("ozel", {})
		if o.has("engine") or c.get("engine", "stok") != "stok":
			renew(c, "engine")
		for k in ["tires", "brakes", "ecu"]:
			if o.has(k):
				renew(c, k)
		for k in c.get("kit", []):
			renew(c, k)
	cured = []

## 0.7 ve öncesi: seviye yolu uzadı, motor ve egzoz artık isimli.
func _upgrade() -> void:
	var old := 1 + int(floor(sqrt(float(s.get("xp", 0)) / 60.0)))
	s.xp = maxi(int(s.xp), xp_for(clampi(old * 3 - 2, 1, Data.MAX_LEVEL)))
	s["ver"] = 8
	s["level_seen"] = level()
	for c in s.garage:
		var m: Dictionary = c.get("mods", {})
		var ok := engines_for(c)
		if m.get("engine", 0) > 0 and not ok.is_empty():
			c["engine"] = ok[mini(m.engine - 1, ok.size() - 1)]
		if m.get("exhaust", 0) > 0:
			c["exhaust"] = ["spor", "cift"][mini(m.exhaust, 2) - 1]
		m.erase("engine")
		m.erase("exhaust")
		c.buyers = []

## JSON bütün sayıları ondalıklı okur, tam sayıları geri çevir.
func _ints(v):
	if v is Dictionary:
		for k in v:
			v[k] = _ints(v[k])
	elif v is Array:
		for i in v.size():
			v[i] = _ints(v[i])
	elif v is float and v == floor(v):
		return int(v)
	return v
