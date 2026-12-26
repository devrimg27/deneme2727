extends Node
## Oyun durumu ve kuralları. Arayüzden bağımsızdır, testler doğrudan bunu kullanır.

signal changed

const SAVE := "user://kayit.json"
const RENT := 2000
const START_CASH := 300000
const LOAN := 150000

var rng := RandomNumberGenerator.new()
var autosave := true
var s := {}

func _ready() -> void:
	rng.randomize()
	if not load_game():
		new_game()

func new_game() -> void:
	s = {"cash": START_CASH, "day": 1, "xp": 0, "rep": 50, "next_id": 1, "debt": 0, "sold": 0,
		"profit": 0, "market": [], "garage": [], "complaints": [], "tips": [], "sound": true}
	_fill_market()
	commit()

func commit() -> void:
	if autosave:
		save_game()
	changed.emit()

# --- İlerleme ---
func level() -> int:
	return 1 + int(floor(sqrt(float(s.xp) / 60.0)))

func xp_for(l: int) -> int:
	return 60 * (l - 1) * (l - 1)

func level_progress() -> float:
	var a := xp_for(level())
	return float(s.xp - a) / float(xp_for(level() + 1) - a)

func rent() -> int:
	return RENT * level()

func slots() -> int:
	return 2 + int(level() >= 3) + int(level() >= 5)

func patience_max() -> int:
	return mini(4 + int(level() >= 2) + int(level() >= 4), 6)

# --- Araçlar ---
func clean_value(c: Dictionary) -> float:
	var base: float = Data.MODELS[c.model].base
	var y: Array = Data.MODELS[c.model].get("years", [2000, 2016])
	return base * (0.55 + 0.45 * (c.year - y[0]) / float(y[1] - y[0])) * (1.15 - 0.35 * c.km / 400000.0)

func loss_of(c: Dictionary, only: Array) -> float:
	var t := 0.0
	for d in only:
		t += Data.DEFECTS[d].loss
	return t

func real_value(c: Dictionary) -> float:
	return clean_value(c) * maxf(0.3, 1.0 - loss_of(c, c.defects))

## Oyuncunun bildiği kusurlara göre tahmini değer.
func known_value(c: Dictionary) -> float:
	return clean_value(c) * maxf(0.3, 1.0 - loss_of(c, c.known))

func fix_cost(c: Dictionary, d: String) -> int:
	return int(round(clean_value(c) * Data.DEFECTS[d].fix / 100.0) * 100)

func make_car() -> Dictionary:
	var keys: Array = Data.MODELS.keys().filter(func(k): return Data.MODELS[k].level <= level())
	var model: String = keys[rng.randi() % keys.size()]
	var years: Array = Data.MODELS[model].get("years", [2000, 2016])
	var cols: Array = Data.COLORS.keys()
	var c := {"id": s.next_id, "model": model, "year": rng.randi_range(years[0], years[1]),
		"km": rng.randi_range(80, 380) * 1000, "color": cols[rng.randi() % cols.size()], "defects": [],
		"known": [], "checked": [], "seller": rng.randi() % Data.SELLERS.size(), "listed": 0, "buyers": [],
		"paid": 0, "spent": 0, "mood": 3, "gone": false, "counter": 0,
		"plate": "%02d %s%s %d" % [rng.randi_range(1, 81), "ABCDEFGH"[rng.randi() % 8], "KLMNPRST"[rng.randi() % 8], rng.randi_range(100, 999)]}
	s.next_id += 1
	for d in Data.DEFECTS:
		if rng.randf() < Data.DEFECTS[d].p:
			c.defects.append(d)
	var honest: float = Data.SELLERS[c.seller].honest
	var priced := 0.0
	for d in c.defects:
		if Data.DEFECTS[d].spot == "":
			c.known.append(d)
			priced += Data.DEFECTS[d].loss
		elif rng.randf() < honest:
			c.known.append(d)
			priced += Data.DEFECTS[d].loss
		else:
			priced += Data.DEFECTS[d].loss * 0.35
	c["told"] = c.known.duplicate()
	var ask := clean_value(c) * maxf(0.3, 1.0 - priced) * rng.randf_range(0.92, 1.08)
	c["ask"] = int(round(ask / 1000.0) * 1000)
	c["floor"] = ask * rng.randf_range(0.85, 0.95)
	c["patience"] = patience_max()
	return c

func _fill_market() -> void:
	s.market = []
	for i in 5:
		s.market.append(make_car())
	# Oyuncunun parasının yettiği en az bir ilan her gün bulunsun.
	for t in 40:
		if s.market.any(func(m): return m.ask <= s.cash):
			break
		s.market[0] = make_car()

func find(id: int, list: String) -> Dictionary:
	for c in s[list]:
		if int(c.id) == id:
			return c
	return {}

# --- Satın alma ---
func inspect(c: Dictionary, spot: String) -> Dictionary:
	if c.patience <= 0 or spot in c.checked:
		return {}
	c.patience -= 1
	c.checked.append(spot)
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
	c.floor -= clean_value(c) * Data.DEFECTS[d].loss * 0.6

func expert_cost(c: Dictionary) -> int:
	return int(round(c.ask * 0.03 / 100.0) * 100)

func expertise(c: Dictionary) -> bool:
	if s.cash < expert_cost(c) or c.get("expert", false):
		return false
	s.cash -= expert_cost(c)
	c["expert"] = true
	for d in c.defects:
		if not d in c.known:
			_discover(c, d)
	commit()
	return true

func offer(c: Dictionary, amount: int) -> String:
	if c.gone:
		return "gone"
	if s.garage.size() >= slots():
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
	c.paid = amount
	s.market.erase(c)
	s.garage.append(c)
	s.xp += 10
	commit()

# --- Garaj ---
## Usta aracı lifte alır ve gizli kalan her şeyi çıkarır. Ücretsizdir.
func master_check(c: Dictionary) -> Array:
	var fresh := []
	for d in c.defects:
		if not d in c.known:
			c.known.append(d)
			fresh.append(d)
	c["mastered"] = true
	commit()
	return fresh

func repair(c: Dictionary, d: String) -> bool:
	var cost := fix_cost(c, d)
	if not d in c.defects or Data.DEFECTS[d].fix < 0 or s.cash < cost:
		return false
	s.cash -= cost
	c.spent += cost
	c.defects.erase(d)
	c.known.erase(d)
	s.xp += 5
	commit()
	return true

func list_car(c: Dictionary, price: int, honest: bool) -> void:
	c.listed = price
	c["disclosed"] = honest
	c.buyers = []
	_visit(c, 1)
	commit()

func unlist(c: Dictionary) -> void:
	c.listed = 0
	c.buyers = []
	commit()

## İlan günü en çok bir kişi arar, asıl kalabalık ertesi gün gelir.
func _visit(c: Dictionary, tries := 0) -> void:
	if tries == 0:
		tries = 2 + int(s.rep >= 60) + int(s.rep >= 80)
	for i in tries:
		if c.buyers.size() >= 3:
			return
		var b: Dictionary = Data.BUYERS[rng.randi() % Data.BUYERS.size()]
		var seen := []
		for d in c.defects:
			if c.disclosed or Data.DEFECTS[d].spot == "" or rng.randf() < b.eye:
				seen.append(d)
		var worth: float = clean_value(c) * maxf(0.3, 1.0 - loss_of(c, seen)) * b.mul * rng.randf_range(0.92, 1.03)
		if c.listed > worth * 1.3 or c.buyers.any(func(x): return x.name == b.name):
			continue
		var first := minf(c.listed, worth * rng.randf_range(0.86, 0.95))
		c.buyers.append({"name": b.name, "line": b.line, "max": worth, "seen": seen,
			"offer": int(round(first / 1000.0) * 1000), "mood": 2})

func counter_buyer(c: Dictionary, b: Dictionary, price: int) -> String:
	if price <= b.max:
		b.offer = price
		sell(c, b)
		return "ok"
	b.mood -= 1
	if b.mood <= 0:
		c.buyers.erase(b)
		commit()
		return "left"
	b.offer = int(round(lerpf(b.offer, minf(b.max, price), 0.6) / 1000.0) * 1000)
	commit()
	return "counter"

func profit_at(c: Dictionary, price: int) -> int:
	return price - int(c.paid) - int(c.spent)

func sell(c: Dictionary, b: Dictionary) -> int:
	var p := profit_at(c, b.offer)
	s.cash += b.offer
	s.profit += p
	s.sold += 1
	s.xp += 25 + clampi(p / 2000, 0, 60)
	var hidden: Array = c.defects.filter(func(d): return not d in b.seen)
	if hidden.is_empty():
		s.rep = mini(100, s.rep + 4)
	else:
		s.complaints.append({"day": s.day + 2, "who": b.name, "car": Data.MODELS[c.model].name,
			"cost": int(clean_value(c) * loss_of(c, hidden) * 0.8)})
	s.garage.erase(c)
	commit()
	return p

# --- Gün ---
func next_day() -> Array:
	var news := []
	s.day += 1
	s.cash -= rent()
	news.append("Dükkân kirası ödendi: " + Data.money(rent()))
	for k in s.complaints.duplicate():
		if k.day <= s.day:
			s.complaints.erase(k)
			if rng.randf() < 0.6:
				s.cash -= k.cost
				s.rep = maxi(0, s.rep - 12)
				news.append("%s sakladığın kusuru buldu (%s). Ödediğin tazminat: %s" % [k.who, k.car, Data.money(k.cost)])
	_fill_market()
	for c in s.garage:
		if c.listed > 0:
			var before: int = c.buyers.size()
			_visit(c)
			if c.buyers.size() > before:
				news.append("%s için yeni alıcı var." % Data.MODELS[c.model].name)
			elif c.buyers.is_empty():
				news.append("%s için kimse gelmedi. Fiyatı düşürmeyi dene." % Data.MODELS[c.model].name)
	if s.debt > 0 and s.cash > s.debt + LOAN:
		s.cash -= s.debt
		news.append("Necati Usta'ya borcunu ödedin: " + Data.money(s.debt))
		s.debt = 0
	if s.garage.is_empty() and s.cash < 120000:
		var loan: int = maxi(LOAN, 200000 - s.cash)
		s.cash += loan
		s.debt += loan
		news.append("Necati Usta sana %s borç verdi. Düştüğün yerden kalk!" % Data.money(loan))
		_fill_market()
	commit()
	return news

# --- Kayıt ---
func save_game() -> void:
	var f := FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(s))
	f.close()
	DirAccess.rename_absolute(SAVE + ".tmp", SAVE)

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if typeof(d) != TYPE_DICTIONARY or not d.has("cash") or not d.has("market"):
		return false
	s = _ints(d)
	return true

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
