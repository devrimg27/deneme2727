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
		"profit": 0, "market": [], "garage": [], "lots": [], "complaints": [], "tips": [], "sound": true}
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
func mod(c: Dictionary, id: String) -> int:
	return int(c.get("mods", {}).get(id, 0))

func tune_cost(c: Dictionary, id: String, step: int) -> int:
	return int(round(Data.MODELS[c.model].base * Data.TUNES[id].cost[step] / 500.0) * 500)

## Takılı parçaların toplam bedeli.
func mods_cost(c: Dictionary) -> int:
	var t := rim_cost(c, String(c.get("rim", "stok")))
	for id in c.get("mods", {}):
		for i in mod(c, id):
			t += tune_cost(c, id, i)
	return t

func power(c: Dictionary) -> float:
	var k := 1.0
	for id in ["engine", "turbo", "exhaust"]:
		if mod(c, id) > 0:
			k += Data.TUNES[id].power[mod(c, id) - 1]
	return Data.MODELS[c.model].hp * k

func clean_value(c: Dictionary) -> float:
	return stock_value(c) + mods_cost(c) * 0.75

func stock_value(c: Dictionary) -> float:
	var base: float = Data.MODELS[c.model].base
	var y: Array = Data.MODELS[c.model].years
	return base * (0.55 + 0.45 * clampf((c.year - y[0]) / float(y[1] - y[0]), 0, 1)) * (1.15 - 0.35 * c.km / 400000.0)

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

const WASH := 2500 # yıkamacının ücreti
const JETON := 300 # kendin yıkarsan

func pay(n: int) -> bool:
	if s.cash < n:
		return false
	s.cash -= n
	commit()
	return true

func fix_cost(c: Dictionary, d: String) -> int:
	return int(round(clean_value(c) * Data.DEFECTS[d].fix / 100.0) * 100)

func make_car() -> Dictionary:
	var keys: Array = Data.MODELS.keys().filter(func(k): return Data.MODELS[k].level <= level())
	var model: String = keys[rng.randi() % keys.size()]
	var years: Array = Data.MODELS[model].years
	var cols: Array = Data.COLORS.keys()
	var c := {"id": s.next_id, "model": model, "year": rng.randi_range(years[0], years[1]),
		"km": rng.randi_range(80, 380) * 1000, "color": cols[rng.randi() % cols.size()], "defects": [],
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

func _vin() -> String:
	var t := "NM2"
	for i in 14:
		t += "ABCDEFGHJKLMNPRSTUVWXYZ0123456789"[rng.randi() % 33] if i < 8 else str(rng.randi() % 10)
	return t

const LISTINGS := 8

func _fill_market() -> void:
	s.market = []
	for i in LISTINGS:
		s.market.append(make_car())
	# Oyuncunun parasının yettiği en az bir ilan her gün bulunsun.
	for t in 40:
		if s.market.any(func(m): return m.ask <= s.cash):
			break
		s.market[0] = make_car()
	# Her satıcı mahallenin başka bir köşesinde bekler.
	var free: Array = range(World.PARK.size())
	for c in s.market:
		c.spot = free.pop_at(rng.randi() % free.size())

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

## Bulunan kusuru satıcının yüzüne söyle: fiyat o zaman iner. Her kusur bir kere işe yarar.
func argue(c: Dictionary, d: String) -> Dictionary:
	if c.gone or not d in c.known or d in c.argued:
		return {}
	c.argued.append(d)
	var told: bool = d in c.get("told", [])
	var honest: float = Data.SELLERS[c.seller].honest
	var cut := int(round(clean_value(c) * Data.DEFECTS[d].loss * (0.08 if told else 0.5) / 1000.0) * 1000)
	cut = mini(cut, int(maxf(0, c.floor - clean_value(c) * 0.2) / 1000.0) * 1000)
	c.floor -= cut
	if c.counter > 0:
		c.counter -= cut
	else:
		c.ask -= cut
	var n: String = Data.DEFECTS[d].name.to_lower()
	var lines := ["Evet, “%s” diye söylemiştim zaten. Hadi hatırın için azıcık kırayım." % n]
	if not told:
		lines = (["“%s” mi? Vallahi haberim yoktu. Haklısın, düşeyim." % n, "Doğru diyorsun, bunu bilmiyordum. Masrafını düşelim."] if honest >= 0.5
			else ["Yok ya, o ufak bir şey abi... Tamam tamam, düşüyorum.", "Kim demiş? Hmm... Gördün demek. Peki, biraz iner.", "Onu sana söyleyecektim valla! Hadi fiyattan düşelim."])
	commit()
	return {"cut": cut, "text": lines[int(c.id + c.argued.size()) % lines.size()]}

# --- Mesajlaşma ve şasi sorgu ---
func message(c: Dictionary, id: String) -> String:
	var honest: float = Data.SELLERS[c.seller].honest
	var r := ""
	match id:
		"var":
			r = "Duruyor, buyur." if honest >= 0.5 else "Duruyor abi ama çok arayan var, elini çabuk tut."
		"kusur":
			var hidden: Array = c.told
			if hidden.is_empty():
				r = "Hatasız, boyasız. Gönül rahatlığıyla gel bak." if honest >= 0.5 else "Hatasız boyasız tramersiz, kusursuz abi. Tek kelimeyle bebek!"
			else:
				r = "Dürüst olayım: %s. Bildiğim bu kadar." % names(hidden) if honest >= 0.5 else "%s var, onun dışında tertemiz abi." % names(hidden)
		"son":
			var cut := int(round(c.ask * 0.02 / 1000.0) * 1000)
			c.ask -= cut
			r = "Telefonda pazarlık olmaz. Hadi %s olsun, gerisini gelince konuşuruz." % Data.money(c.ask)
		"sasi":
			if honest >= 0.5:
				c.vin_known = true
				r = "Tabii: %s" % c.vin
			else:
				r = "Telefonda vermem abi, gelince camın önünden okursun."
		"konum":
			c.loc = true
			r = "Attım konumu: %s. Arabanın başındayım, bekliyorum." % World.PARK[c.spot][4]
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
			out.append("%d ile %d arası TİCARİ TAKSİ olarak çalışmış!" % [y, y + r.randi_range(2, 5)] if "taxi" in c.defects else "Hep hususi kullanılmış.")
	return out

func expert_cost(c: Dictionary) -> int:
	return int(round(c.ask * 0.03 / 100.0) * 100)

func expertise(c: Dictionary) -> bool:
	if s.cash < expert_cost(c) or c.get("expert", false):
		return false
	s.cash -= expert_cost(c)
	c["expert"] = true
	for d in c.defects:
		if not d in c.known and Data.DEFECTS[d].spot != "vin":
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
	if d == "dent":
		c["dents"] = []
	s.xp += 5
	commit()
	return true

## Kendi elinle takınca işçilik ödemezsin. Çıkma parça daha ucuz ama her dört parçadan biri bozuk çıkar.
const BY_HAND := 0.6
const USED := 0.3
const USED_RISK := 0.25

func part_cost(c: Dictionary, d: String, used: bool) -> int:
	return int(round(fix_cost(c, d) * (USED if used else BY_HAND) / 100.0) * 100)

func hand_fix(c: Dictionary, d: String, used: bool) -> String:
	var cost := part_cost(c, d, used)
	if not d in c.defects or s.cash < cost:
		return "cash"
	s.cash -= cost
	c.spent += cost
	s.xp += 8
	var ok := not used or rng.randf() >= USED_RISK
	if ok:
		c.defects.erase(d)
		c.known.erase(d)
	commit()
	return "ok" if ok else "bad"

func rim_cost(c: Dictionary, id: String) -> int:
	return int(round(Data.MODELS[c.model].base * Data.RIMS[id].cost / 500.0) * 500)

func set_rim(c: Dictionary, id: String) -> bool:
	if s.cash < rim_cost(c, id):
		return false
	s.cash -= rim_cost(c, id)
	c.spent += rim_cost(c, id)
	c["rim"] = id
	commit()
	return true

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
	commit()
	return i

## Test sürüşü: satıcının sabrından iki hak yer, yoldayken belli olan kusurları ele verir.
const ROAD_FAULTS := ["gearbox", "oil", "brakes"]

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

const REPAINT := 0.025
const FULL_TANK := 2500
const TOW := 2500
const TAXI := 150
const AUCTION_EVERY := 3

func repaint_cost(c: Dictionary) -> int:
	return int(round(Data.MODELS[c.model].base * REPAINT / 500.0) * 500)

func repaint(c: Dictionary, color: String, matte: bool) -> bool:
	if s.cash < repaint_cost(c):
		return false
	s.cash -= repaint_cost(c)
	c.spent += repaint_cost(c)
	c.color = color
	c["matte"] = matte
	c["resprayed"] = true
	s.xp += 5
	commit()
	return true

## Kademe kademe takılır. İkinci kademe 2., üçüncü kademe 4. seviyede açılır.
func tune_lock(step: int) -> int:
	return [1, 2, 4][step]

func tune(c: Dictionary, id: String) -> String:
	var step := mod(c, id)
	if step >= Data.TUNES[id].steps.size():
		return "max"
	if level() < tune_lock(step):
		return "level"
	var cost := tune_cost(c, id, step)
	if s.cash < cost:
		return "cash"
	s.cash -= cost
	c.spent += cost
	if not c.has("mods"):
		c["mods"] = {}
	c.mods[id] = step + 1
	s.xp += 8
	commit()
	return "ok"

func refuel(c: Dictionary) -> int:
	var need := 100.0 - float(c.get("fuel", 30))
	var part := minf(1.0, s.cash / maxf(1.0, need * FULL_TANK / 100.0))
	var cost := int(ceilf(need * part * FULL_TANK / 100.0))
	s.cash -= cost
	c["fuel"] = float(c.get("fuel", 30)) + need * part
	c.spent += cost
	commit()
	return cost

func tow() -> void:
	s.cash -= TOW
	commit()

## Test sürüşünde kaza: satıcı hasarı peşin alır ve biraz bozulur.
func test_crash(c: Dictionary) -> int:
	var cost := maxi(1000, fix_cost(c, "dent"))
	s.cash -= cost
	if not "dent" in c.defects:
		c.defects.append("dent")
		c.known.append("dent")
		c.told.append("dent")
		c.argued.append("dent")
		var cut := int(round(clean_value(c) * Data.DEFECTS.dent.loss / 1000.0) * 1000)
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
	for q in l:
		if Vector3(q[0], q[1], q[2]).distance_to(at) < 0.35:
			q[3] = minf(0.3, maxf(q[3], depth) + 0.03)
			return
	if l.size() >= 8:
		l.pop_front()
	l.append([snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01), snappedf(depth, 0.01)])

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
	if auction_in() != 0:
		return
	for i in rng.randi_range(5, 6):
		var l := {"n": 101 + i * 7, "car": {}, "loot": [], "done": false, "price": 0, "leader": "", "rivals": []}
		if rng.randf() < 0.75:
			l.car = make_car()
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
	if next > s.cash or l.leader == "me" or s.garage.size() >= slots():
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
	if not l.car.is_empty():
		l.car.paid = maxi(0, l.price - got)
		s.garage.append(l.car)
	s.xp += 15
	commit()
	return {"loot": got}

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
		if c.listed > (worth + mods_cost(c) * (b.tune - 0.75)) * 1.3 or c.buyers.any(func(x): return x.name == b.name):
			continue
		# Modifiyeyi herkes aynı görmez: meraklısı fazlasını verir, aile arabası arayan umursamaz.
		worth += mods_cost(c) * (b.tune - 0.75)
		var first := minf(c.listed, worth * rng.randf_range(0.86, 0.95))
		c.buyers.append({"name": b.name, "line": b.line, "max": worth, "seen": seen,
			"offer": int(round(first / 1000.0) * 1000), "mood": b.mood})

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

## Alıcının gördüğü kusura cevap: itibarın iyiyse inanır, teklifini biraz yükseltir.
func reassure(c: Dictionary, b: Dictionary, d: String) -> Dictionary:
	b.get_or_add("answered", []).append(d)
	var gap: float = clean_value(c) * Data.DEFECTS[d].loss * 0.4
	if rng.randf() < 0.3 + s.rep / 220.0:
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
	_make_lots()
	if auction_in() == 0:
		news.append("Bugün depo mezadı var! %d depo açılacak. Haritadan mezat deposuna git." % s.lots.size())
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
	var i := 0
	for c in s.garage + s.market + s.get("lots", []).map(func(l): return l.car).filter(func(x): return not x.is_empty()):
		c.merge({"mods": {}, "fuel": 40, "argued": [], "chat": [], "loc": false, "vin": _vin(), "vin_known": false, "q": {}, "dents": [], "told": c.known.duplicate(), "spot": i % World.PARK.size()})
		# Alıcıya gösterilirken kapanmışsa araba dükkâna döner.
		if c.get("show", false):
			c.erase("show")
			c.erase("out")
		i += 1
	s.merge({"lots": []})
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
