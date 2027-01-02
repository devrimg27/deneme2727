class_name Yayla
## Dağdaki köy: kar yağınca Dede ahırından bir nadir araba çıkarır, zincirci açılır, yolda kalanlar yardım bekler.

const SPOT := -7 # ilan yeri numarası (City.spot): Dede'nin avlusu
const OPEN := 5 # bu seviyeden önce dağda satılık araba çıkmaz
const SNOWY := 0.22
const DEDE := "Hasan Dede"
const LINES := {
	"kar": ["Hoş geldin evlat! Kar yolu kapatınca kimse çıkmaz buraya, çıkana da kıymetlisini veririm.", "Ahırda yıllardır saklarım bunu. Zinciri takıp buraya çıkan, kıymetini de bilir.", "Gel evlat, ocak yanıyor. Arabaya da bak, kimseye göstermedim."],
	"yok": ["Hoş geldin evlat. Bugün satacak bir şeyim yok. Kar yağınca gel, ahırda ne var ne yok çıkarırım.", "Yol açıkken herkes geliyor, o zaman satmam. Ben karda çıkanı severim."],
	"satti": ["Bugünkünü aldın ya evlat! Yarın da kar tutarsa yine gel."],
	"ortu": ["Ahırın köşesinde örtülü duran mı? O benim Yaban'ım, kırk yıllık yol arkadaşım. Herkese vermem onu. Karda yolda kalana el uzatanı görürsem, o zaman konuşuruz."],
	"yaban": ["Gördüm evlat, karda kalanı yolda bırakmadın. Yaban'ı artık sana veririm. Ona benim gibi iyi bak."],
	"usta": ["Zincir taktın mı evlat? Arkadan itişliyse arka tekere, önden çekişliyse ön tekere takacaksın."],
}
const STUCK := ["Allah gönderdi seni! Teker patinaj çekiyor, yarım saattir buradayım.", "Zincirim yok, kaldım burada. Bir el atar mısın?"]
const THANKS := "Allah razı olsun, sen olmasan gece burada kalırdım!"

## Yaban: Dede'nin kendi arabası. Karda yardım eden, ondan araba almış, seviyesi yeten oyuncuya verilir; bir tanedir.
const TRUST := 8

static func trusted() -> bool:
	return Game.level() >= Data.MODELS.yaban.level and int(data().helped) >= TRUST and int(data().got) >= 1

static func owns(model: String) -> bool:
	return Game.s.garage.any(func(c): return c.model == model)

static func yaban_due() -> bool:
	return trusted() and not owns("yaban") and int(Game.s.day) > int(data().get("yaban", -99)) + 28

static func trust_note() -> String:
	var d := data()
	return "Yaban için Dede'nin istediği:\n%s Karda yardım ettiğin: %d / %d\n%s Ondan aldığın araba: %d / 1\n%s Seviye: %d / %d" % [_tick(int(d.helped) >= TRUST), mini(int(d.helped), TRUST), TRUST, _tick(int(d.got) >= 1), mini(int(d.got), 1), _tick(Game.level() >= Data.MODELS.yaban.level), Game.level(), Data.MODELS.yaban.level]

static func _tick(ok: bool) -> String:
	return "✓" if ok else "•"

## Dede'nin arabası satın alındı (Game.buy çağırır).
static func bought(c: Dictionary) -> void:
	data().got = int(data().got) + 1
	if c.model == "yaban":
		data()["yaban"] = int(Game.s.day)

static func data() -> Dictionary:
	return Game.s.get_or_add("yayla", {"day": 0, "got": 0, "helped": 0, "kurtar": {"day": 0, "done": []}, "zincir": []})

static func top() -> Vector3:
	var v := Vector3(DagData.VILLAGE.x, 0, DagData.VILLAGE.y)
	v.y = Dag.height(v)
	return v

static func snowy() -> bool:
	return Hava.snow_at(top()) > SNOWY

static func spot() -> Dictionary:
	var p := Vector3(DagData.DEDE.x, 0, DagData.DEDE.y)
	p.y = Dag.height(p)
	return {"pos": p, "angle": 0.6, "name": "Yayla Köyü"}

static func car() -> Dictionary:
	for c in Game.s.market:
		if int(c.spot) == SPOT and not c.gone:
			return c
	return {}

## Her karlı gün bir araba. Kar gün içinde tutarsa o an çıkar; gece yarısı ilanlarla birlikte gider.
static func offer() -> bool:
	var d := data()
	if int(d.day) == int(Game.s.day) or Game.level() < OPEN or not snowy():
		return false
	d.day = Game.s.day
	Game.s.market.append(make())
	Game.commit()
	return true

## Nadir ve ucuz: kimse karda yukarı çıkmadığı için. Fiyatı oyuncunun gücüne yakın seçilir, biraz da üstünü gösterir.
static func make() -> Dictionary:
	var g := Game.rng
	if yaban_due():
		var y := Game.make_car("yaban")
		y.merge({"huy": "durust", "who": DEDE, "yuz": "y6", "soz": LINES.yaban[0], "spot": SPOT, "loc": true, "km": 38000, "year": 1990, "defects": [], "known": [], "told": [], "dents": []}, true)
		y.ask = Game._round(Game.clean_value(y) * 0.9, 1000)
		y.floor = y.ask * 0.97
		y.patience = 7
		y.sabir = 7
		return y
	var rate := 0.76 if data().helped >= 3 else 0.82
	var keys: Array = Data.MODELS.keys().filter(func(k): return Data.common(k) and Data.MODELS[k].level <= Game.level() + 3)
	keys.sort_custom(func(a, b): return Data.MODELS[a].base < Data.MODELS[b].base)
	var can := keys.filter(func(k): return Data.MODELS[k].base * Satici.RARE_RATE * rate * 0.75 < Game.s.cash * 1.25)
	if can.size() < 3:
		can = keys.slice(0, 3)
	can = can.slice(-5)
	var c := Game.make_car(can[g.randi() % can.size()])
	c.merge({"nadir": g.randi() % Satici.RARE.size(), "huy": "durust", "who": DEDE, "yuz": "y6", "soz": LINES.kar[g.randi() % 3], "spot": SPOT, "loc": true, "km": g.randi_range(18, 62) * 1000}, true)
	for k in ["km", "taxi", "heavy", "chassis", "lien", "sahte"]:
		for l in ["defects", "known", "told"]:
			c[l].erase(k)
	for k in c.defects:
		if not k in c.known:
			c.known.append(k)
	c.told = c.known.duplicate()
	c.ask = Game._round(Game.clean_value(c) * maxf(0.4, 1.0 - Game.loss_of(c, c.told)) * rate, 1000)
	c.floor = c.ask * 0.95
	c.patience = 7
	c.sabir = 7
	return c

# --- Yolda kalanlar ---
static func stuck() -> Array:
	if not snowy():
		return []
	var q: Dictionary = data().kurtar
	if int(q.day) != int(Game.s.day):
		data().kurtar = {"day": Game.s.day, "done": []}
		q = data().kurtar
	var out := []
	var g := RandomNumberGenerator.new()
	g.seed = int(Game.s.day) * 977 + 5
	for i in 2:
		var s := place_stuck(Dag.road, 30 + g.randi_range(0, 40) + i * 85, g)
		if i in Array(q.done).map(func(x): return int(x)):
			continue
		s.merge({"i": i, "look": ["kemal", "mert"][i]})
		out.append(s)
	return out

## Yolun at. noktasında, kenara kaymış bir araba.
static func place_stuck(r: PackedVector3Array, at: int, g: RandomNumberGenerator) -> Dictionary:
	var m: String = ["fistik", "cekirge", "yoruk", "poyraz", "sahin", "toros"][g.randi() % 6]
	var side := 1.0 if g.randf() < 0.5 else -1.0
	var p := r[at]
	var f := r[at + 1] - p
	f.y = 0
	f = f.normalized()
	p += Vector3(-f.z, 0, f.x) * 2.6 * side
	p.y = Dag.height(p)
	return {"model": m, "pos": p, "angle": atan2(-f.z, f.x) + 0.35 * side, "side": Vector3(-f.z, 0, f.x) * side}

static func pay() -> int:
	return 1500 + Game.level() * 300

## Çekecek araban yanında mı? Boş dizgi: olur.
static func tow_block(p: Vector3) -> String:
	for c in Game.s.garage:
		if c.has("out") and Vector2(c.out[0] - p.x, c.out[1] - p.z).length() < 26.0:
			if Data.MODELS[c.model].get("four", false) or Hava.chained(c):
				return ""
			return "Senin araban da kayar. 4x4 ya da zincir takılı araba gerek."
	return "Önce arabanı yanına getir."

static func rescue(i: int) -> void:
	var d := data()
	d.kurtar.done.append(i)
	d.helped = int(d.helped) + 1
	Game.s.cash += pay()
	Game.s.xp += 15
	Game._log("diger")
	Game.tick(20)
	Game.commit()

# --- Sahne: Dede, komşular, yolda kalan arabalar ---
static func scene(city: City) -> void:
	var c := car()
	var key := "%d %s %s" % [int(Game.s.day), str(c.get("id", 0)), str(stuck().map(func(q): return q.i))]
	if city.hill == key:
		return
	city.hill = key
	for list in [city.parked, city.folk]:
		for q in list.filter(func(x): return x.has("dag")):
			city._drop(q)
			list.erase(q)
	var o := spot().pos as Vector3
	var add := func(p: Vector3, turn: float, look: String, pose: String, chat := -1) -> void:
		p.y = Dag.height(p)
		city.folk.append({"pos": p, "turn": turn, "look": look, "pose": pose, "chat": chat, "car": null, "man": null, "dag": true})
	if c.is_empty():
		add.call(o + Vector3(1.2, 0, 1.0), 1.0, "y6", "bekle")
	var v := top()
	add.call(v + Vector3(4.2, 0, -7.6), 2.4, "sultan", "", 901)
	add.call(v + Vector3(5.1, 0, -7.0), 2.4 - PI, "nurten", "", 902)
	add.call(Zincir.shop() + Vector3(1.9, 0, 0).rotated(Vector3.UP, DagData.SHOP.z), DagData.SHOP.z, "y10", "bekle")
	for q in stuck():
		var n := city._car(-700 - q.i, q.model, 3 + q.i * 4)
		city.parked.append({"c": n, "pos": q.pos, "angle": q.angle, "car": null, "man": null, "dag": true})
		add.call(q.pos + q.side * -2.3, atan2(q.side.x, q.side.z), q.look, "ara")
