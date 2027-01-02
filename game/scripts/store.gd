extends Node
## Oyunun gerçek para tarafı: satın alınan haklar, reklam sıklığı ve ödüllü reklamlar.
## Mağaza ya da reklam eklentisi yoksa her şey sessizce kapalıdır; oyunda boş düğme kalmaz.

signal changed

## Ürün kimlikleri Play Console ve App Store Connect'teki ile aynı olmalı. Yayından sonra değişmez.
## Sıra, mağazadaki sıradır. gives: içindeki öteki paketler.
const ITEMS := {
	"motor": {"name": "Özel motor paketi", "tl": "199,99 TL", "kisa": "1000 beygire kadar üç özel motor", "about": "Üç özel motor. Her arabana takarsın, seviye ve alet istemez. İlk takılışı bedava, sonraki arabalarda oyun parasıyla."},
	"yukseltme": {"name": "Özel yükseltme paketi", "tl": "179,99 TL", "kisa": "Turbo, yazılım, fren, lastik, egzoz", "about": "Çift turbo, usta yazılımı, sakız lastik, seramik fren, pist amortisörü ve özel egzoz. İlk takılışı bedava, sonraki arabalarda oyun parasıyla."},
	"vitrin": {"name": "Özel jant ve boya paketi", "tl": "129,99 TL", "kisa": "Özel jantlar, parlak boyalar, neon", "about": "Üç özel jant, karbon fiber ve kristal pullu boya, gökkuşağı neon. Her jantın ilk takılışı bedava, sonraki arabalarda oyun parasıyla; boyanın yalnız oyundaki işçiliği ödenir."},
	"govde": {"name": "Özel tampon ve hava paketi", "tl": "169,99 TL", "kisa": "Spor tampon, kanat, havalı süspansiyon", "about": "Spor tampon, marşpiyel, difüzör, kanat ve düğmeyle inip kalkan havalı süspansiyon. Her arabanın ölçüsüne göre. İlk takılışı bedava, sonraki arabalarda oyun parasıyla."},
	"efsane": {"name": "Efsane arabalar paketi", "tl": "299,99 TL", "kisa": "Şahan, Toras ve Serçem garajında", "about": "Şahan, Toras ve Serçem ilanlara düşmeye başlar, alıp satarsın. Modifiyeli birer tanesi de garajına hediye!"},
	"arazi": {"name": "Arazi canavarı paketi", "tl": "199,99 TL", "kisa": "Dev lastikli Yırtıcı 4x4 garajında", "about": "Yırtıcı 4x4 ilanlara düşmeye başlar. Dev lastikli, ışık barlı, şnorkelli bir tanesi de garajına hediye!"},
	"hepsi": {"name": "Büyük usta paketi", "tl": "1.199,99 TL", "kisa": "Bütün paketler ve reklamsız oyun", "about": "Bütün özel paketler ve reklamsız oyun bir arada, ayrı ayrı almaktan ucuz.", "gives": ["motor", "yukseltme", "vitrin", "govde", "efsane", "arazi", "koleksiyon", "reklamsiz"]},
	"reklamsiz": {"name": "Reklamsız oyna", "tl": "349 TL", "kisa": "Araya giren reklam yok, haklar bedava", "about": "Araya giren reklamlar tamamen kalkar. Reklam izleyince verilen bütün haklar da reklamsız senin olur. Bir kere ödenir, hep geçerlidir."},
	"koleksiyon": {"name": "Koleksiyon paketi", "tl": "79,99 TL", "kisa": "Özel sticker, boya ve plakalar", "about": "Ebru, kilim ve yıldızlı gece sticker'ları, bukalemun boya, iki özel plaka. Yalnız görünüş; arabayı hızlandırmaz."},
}

## Haklar oyun kaydından ayrı durur: "Baştan başla" bunları silmez.
static var FILE := Kilit.at("haklar.json")
const QUIET_DAYS := 2       # ilk oyun günlerinde araya reklam girmez
const GAP := 360.0          # iki ara reklam arası en az saniye
const AFTER_REWARD := 180.0 # ödüllü reklam izleyene bu kadar süre ara reklam çıkmaz
const DAY_FULL := 8         # bir günde en çok ara reklam
const DAY_REWARD := 15      # bir günde en çok ödüllü reklam

var ads # Ads ya da testlerdeki sahtesi
var bill # Billing ya da testlerdeki sahtesi
var owned := []
var prices := {}
var today := {"date": "", "full": 0, "reward": 0}
var last_full := -INF
var last_reward := -INF
var busy := false
var said := "" # satın almanın son durumu, mağaza ekranı gösterir

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	setup(Ads.make(), Billing.make())

func setup(a, b) -> void:
	ads = a
	bill = b
	if ads:
		ads.off = has("reklamsiz")
		if not ads.off:
			ads.start()
	if bill:
		bill.prices.connect(func(p):
			prices = p
			changed.emit())
		bill.all_owned.connect(_sync)
		bill.bought.connect(_bought)
		bill.failed.connect(func(k):
			busy = false
			said = {"iptal": "Satın alma iptal edildi, para çekilmedi.", "bekliyor": "Ödeme bekliyor. Onaylanınca paket kendiliğinden açılır."}.get(k, "Mağazaya ulaşılamadı, biraz sonra yeniden dene.")
			changed.emit())
		bill.start(ITEMS.keys())

func _process(_dt: float) -> void:
	if bill:
		bill.poll()

func _notification(what: int) -> void:
	# Bekleyen ödeme oyun arkadayken onaylanmış olabilir.
	if what == NOTIFICATION_APPLICATION_RESUMED and bill and OS.get_name() == "Android":
		bill.restore()

# --- Haklar ---
func has(id: String) -> bool:
	return id in owned or owned.any(func(x): return id in ITEMS[x].get("gives", []))

func sells(id: String) -> bool:
	var gives: Array = ITEMS[id].get("gives", [])
	return prices.has(id) and not has(id) and (gives.is_empty() or not gives.all(has))

## Mağazasız deneme APK'sı: eskiden bedava açılmış paket kapatılabilir; yenisi ekrandan açılmaz. Play Store paketinde bu özellik yoktur.
func trial() -> bool:
	return bill == null and OS.has_feature("deneme")

func trial_set(id: String, on: bool) -> void:
	if not trial():
		return
	owned.erase(id)
	if on:
		owned.append(id)
	said = "Deneme için %s: %s" % ["açıldı" if on else "kapatıldı", ITEMS[id].name]
	_apply()

## Satın alma düğmesinin yazısı. Mağazasız deneme sürümünde kararlaştırılan fiyat (PARA.md) görünür; mağaza varsa fiyatı hep o söyler.
func price(id: String) -> String:
	return prices.get(id, ITEMS[id].tl if bill == null else "Satın al")

## Paketin içindekiler: [tür, kimlik, ad, açıklama]. tür: engine, exhaust, rim, TUNES adı, finish, skin, plate.
static func contents(id: String) -> Array:
	var out := []
	for q in [["engine", Data.ENGINES], ["rim", Data.RIMS], ["finish", Data.FINISHES], ["skin", Data.SKINS], ["plate", Data.PLATES], ["exhaust", Data.EXHAUSTS]]:
		for k in q[1]:
			if q[1][k].get("pack", "") == id:
				out.append([q[0], k, q[1][k].name, q[1][k].get("about", {"rim": "Özel jant", "finish": "Özel boya", "skin": "Sticker", "plate": "Özel plaka"}.get(q[0], ""))])
	for k in Data.MODELS:
		if Data.MODELS[k].get("pack", "") == id:
			out.append(["car", k, Data.MODELS[k].name, Data.MODELS[k].about + " %d beygir." % Data.MODELS[k].hp])
	if id == "vitrin":
		out.append(["info", "", "Gökkuşağı neon", "Araba altı neonu durmadan renk değiştirir. Her arabana takarsın."])
	if out.any(func(q): return q[0] == "car"):
		out.append(["info", "", "Hazır modifiyeli gelir", "Özel rengi, jantı, lastiği, parçaları takılı. Hepsini garajda istediğin gibi değiştirirsin."])
		out.append(["info", "", "Alıp satmaya başlarsın", "Bu modeller her gün ikinci el ilanlarına düşer: al, topla, kârla sat."])
	if id == "govde":
		out.append(["info", "", Data.RIDES.hava.name, Data.RIDES.hava.about])
		for k in Data.KITS:
			if not Data.KITS[k].has("cash"):
				out.append(["info", "", Data.KITS[k].name, Data.KITS[k].about])
	if id == "yukseltme":
		for k in ["turbo", "ecu", "tires", "brakes", "susp"]:
			out.append([k, "ozel", Data.TUNES[k].ozel.name, Data.TUNES[k].ozel.about])
	return out

func buy(id: String) -> void:
	if busy or not sells(id):
		return
	busy = true
	said = ""
	bill.buy(id)

func _bought(id: String) -> void:
	busy = false
	if not ITEMS.has(id):
		return
	if not has(id):
		owned.append(id)
		said = "Teşekkürler! %s artık senin." % ITEMS[id].name
	_apply()

## Google hesabındaki tam liste: iade edilen paket geri gider.
func _sync(list: Array) -> void:
	busy = false
	var now := list.filter(func(x): return ITEMS.has(x))
	if now == owned:
		return
	owned = now
	_apply()

func _apply() -> void:
	if ads:
		ads.off = has("reklamsiz")
		if not ads.off:
			ads.start()
	_save()
	changed.emit()

func _load() -> void:
	var d = Kilit.read(FILE)
	if d is Dictionary:
		owned = (d.owned if d.get("owned") is Array else []).filter(func(x): return ITEMS.has(x))
		today.merge(d.today if d.get("today") is Dictionary else {}, true)

func _save() -> void:
	if not Game.autosave:
		return
	Kilit.write(FILE, {"owned": owned, "today": today})

# --- Reklamlar ---
func _clock() -> float:
	return Time.get_ticks_msec() / 1000.0

func _count(k: String) -> int:
	var d := Time.get_date_string_from_system()
	if today.date != d:
		today = {"date": d, "full": 0, "reward": 0}
	return int(today[k])

func can_break() -> bool:
	return ads != null and not busy and not has("reklamsiz") and Game.s.day > QUIET_DAYS and _count("full") < DAY_FULL \
		and _clock() - last_full >= GAP and _clock() - last_reward >= AFTER_REWARD and ads.can("ara")

## Doğal molalarda (gün bitti, araba satıldı) çağrılır. Sırası değilse hemen devam eder.
func rest(then: Callable) -> void:
	if not can_break():
		if then.is_valid():
			then.call()
		return
	last_full = _clock()
	today.full = _count("full") + 1
	_show("ara", func(_won):
		if then.is_valid():
			then.call())

## Bu hak şu an sunulabilir mi? Reklamsız paketi olan izlemeden alır.
func can_gift(id: String) -> bool:
	if busy or not Game.gift_left(id):
		return false
	return has("reklamsiz") or ads != null and _count("reward") < DAY_REWARD and ads.can("odul")

func gift_text(what: String) -> String:
	return ("Hakkını kullan: " if has("reklamsiz") else "Reklam izle: ") + what

## done(verildi)
func gift(id: String, done: Callable) -> void:
	if not can_gift(id):
		done.call(false)
		return
	if has("reklamsiz"):
		Game.use_gift(id)
		done.call(true)
		return
	_show("odul", func(won):
		if won:
			last_reward = _clock()
			today.reward = _count("reward") + 1
			_save()
			Game.use_gift(id)
		done.call(won))

func _show(kind: String, done: Callable) -> void:
	busy = true
	_save()
	AudioServer.set_bus_mute(0, true)
	ads.show(kind, func(won):
		busy = false
		AudioServer.set_bus_mute(0, false)
		done.call(won))
