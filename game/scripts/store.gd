extends Node
## Oyunun gerçek para tarafı: satın alınan haklar, reklam sıklığı ve ödüllü reklamlar.
## Mağaza ya da reklam eklentisi yoksa her şey sessizce kapalıdır; oyunda boş düğme kalmaz.

signal changed

## Ürün kimlikleri Play Console ve App Store Connect'teki ile aynı olmalı. Yayından sonra değişmez.
const ITEMS := {
	"reklamsiz": {"name": "Reklamsız oyna", "about": "Araya giren reklamlar tamamen kalkar. Reklam izleyince verilen bütün haklar da reklamsız senin olur. Bir kere ödenir, hep geçerlidir."},
	"koleksiyon": {"name": "Koleksiyon paketi", "about": "Ebru, kilim ve yıldızlı gece sticker'ları, bukalemun boya, iki özel plaka. Yalnız görünüş; arabayı hızlandırmaz."},
}

## Haklar oyun kaydından ayrı durur: "Baştan başla" bunları silmez.
const FILE := "user://haklar.json"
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
	return id in owned

func sells(id: String) -> bool:
	return prices.has(id) and not has(id)

## Mağaza ekranı yalnız satacak ya da gösterecek bir şey varken açılır.
func open() -> bool:
	return not prices.is_empty() or not owned.is_empty()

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
	var d = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if d is Dictionary:
		owned = Array(d.get("owned", [])).filter(func(x): return ITEMS.has(x))
		today.merge(d.get("today", {}), true)

func _save() -> void:
	if not Game.autosave:
		return
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"owned": owned, "today": today}))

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
