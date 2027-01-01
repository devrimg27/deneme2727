class_name Satici
## Arabayı sana satanlar: dürüstü, bilmeyeni, yarım söyleyeni, kazıkçısı ve kaporayı alıp kaçanı.
## Kim olduğu hiçbir yerde yazmaz; sözünden, acelesinden, yıldızından anlaşılır.

## İlandaki satıcının huyu, dürüstlüğüne göre: [dürüstlük en az, {huy: ağırlık}]
const TABLE := [[0.8, {"durust": 0.88, "bilmeyen": 0.12}], [0.5, {"durust": 0.35, "bilmeyen": 0.45, "yarim": 0.2}], [0.0, {"durust": 0.12, "yarim": 0.45, "kazikci": 0.43}]]
const MOOD := {"durust": 1, "bilmeyen": 0, "yarim": 0, "kazikci": -1}
const TEA := 50
## Satıcıların yıldızı: [ortalama, kaç kişi]. Senin verdiklerin üstüne eklenir.
const STARS := [[4.8, 31], [2.7, 58], [4.0, 9], [4.6, 22], [3.3, 40], [4.3, 17]]
## Siteye yeni üye olanlar: kimi kaçacak, kimi sahiden ucuza veriyor.
const FRESH_NAMES := ["Onur K.", "Sefa B.", "Tolga A.", "Burcu T.", "Kaan D.", "Esra Y.", "Volkan S.", "Hilal G."]
const LINES := {
	"acil": ["Hastane masrafı çıktı, acil nakit lazım. Gelen gelsin baksın, hiçbir şey saklamam.", "Tayinim çıktı, pazartesi gidiyorum. Ucuza veriyorum, yeter ki gitsin.", "Yeni araba geldi, buna yerim kalmadı. Alan kazanır."],
	"kapora": ["Yurt dışına taşınıyorum, yok pahasına. Çok arayan var, kaporayı atan alır.", "Doktordan, garaj arabası. Bu fiyata bir daha bulamazsın, elini çabuk tut.", "Acil satılık, sıfır ayarında. Kapora gönderene ayırırım."],
	"nadir": ["Koleksiyoncudan. Ne olduğunu bilen alsın.", "Babamdan kaldı, yılda bir kere çalıştırdık. Kıymetini bilene gider."],
}
const RARE := ["100 adet üretilen özel seri", "İlk sahibinden, garajda saklanmış", "Fabrika çıkışı özel renk ve döşeme"]
const RARE_RATE := 1.45
const SUE_FEE := 2000

# --- İlanlar ---
## İlk arabasını satana kadar kimse oyuncuyu kandırmaz.
static func rookie() -> bool:
	return Game.s.sold < 1

static func honest(c: Dictionary) -> float:
	return Data.SELLERS[c.seller].honest

static func mood(c: Dictionary) -> String:
	return c.get("huy", "durust" if honest(c) >= 0.5 else "yarim")

static func pick(c: Dictionary) -> String:
	if rookie():
		return "durust"
	for q in TABLE:
		if honest(c) >= q[0]:
			var r := Game.rng.randf()
			for k in q[1]:
				# Kazıkçı acemiyi az bulur, tanındıkça çoğalır.
				var w: float = q[1][k] * (clampf(0.35 + Game.level() * 0.08, 0.0, 1.0) if k == "kazikci" else 1.0)
				r -= w
				if r < 0:
					return k
			return q[1].keys()[0]
	return "durust"

## Bu huydaki adam bu kusuru baştan söyler mi?
static func tells(c: Dictionary, d: String) -> bool:
	match c.huy:
		"durust":
			return Game.rng.randf() < 0.95
		"bilmeyen":
			return Game.rng.randf() < 0.35
		"yarim": # küçüğünü söyler, büyüğünü yutar
			return Data.DEFECTS[d].loss < 0.07
	return false

static func patience(c: Dictionary) -> int:
	return clampi(Game.patience_max() + int(MOOD.get(mood(c), 0)), 3, 7)

static func who(c: Dictionary) -> String:
	return c.get("who", Data.SELLERS[c.seller].name)

static func look(c: Dictionary) -> String:
	return c.get("yuz", City.LOOKS[int(c.seller) % City.LOOKS.size()])

static func line(c: Dictionary) -> String:
	return c.get("soz", Data.SELLERS[c.seller].line)

## "★ 4,6 (23 yorum)"
static func stars(c: Dictionary) -> String:
	if c.has("yuz"):
		return "Köyün en yaşlısı"
	if c.has("who"):
		return "Yeni üye, yorumu yok"
	var q: Array = STARS[c.seller]
	var mine: Array = Game.s.saticilar.get(str(c.seller), [0, 0])
	return "%s yıldız (%d yorum)" % [("%.1f" % ((q[0] * q[1] + mine[0] * 4.0) / (q[1] + mine[1] * 4.0))).replace(".", ","), q[1] + mine[1]]

## Günün ilanlarına acil satanı, nadir arabayı ve kaporacıyı karıştırır. Yerler dağıtıldıktan sonra çağrılır.
static func spice() -> void:
	if rookie():
		return
	var g := Game.rng
	var open: Array = Game.s.market.filter(func(c): return not c.has("held") and not Data.MODELS[c.model].has("pack"))
	if not open.is_empty() and g.randf() < 0.16:
		_hurry(open[g.randi() % open.size()])
	open = open.filter(func(c): return not c.has("who"))
	if open.size() > 2 and Game.level() >= 6 and g.randf() < 0.07:
		var old: Dictionary = open[g.randi() % open.size()]
		var c := rare()
		c.spot = old.spot
		Game.s.market[Game.s.market.find(old)] = c
	if Game.level() >= 3 and g.randf() < 0.17:
		Game.s.market.append(trap())

## Sahiden ucuza veren: dürüsttür, kusurunu da söyler.
static func _hurry(c: Dictionary) -> void:
	c["huy"] = "durust"
	c["who"] = FRESH_NAMES[Game.rng.randi() % FRESH_NAMES.size()]
	c["soz"] = LINES.acil[Game.rng.randi() % 3]
	for d in c.defects:
		if not d in c.known:
			c.known.append(d)
	c.told = c.known.duplicate()
	c.ask = Game._round(minf(c.ask, Game.real_value(c)) * Game.rng.randf_range(0.7, 0.8), 1000)
	c.floor = c.ask * 0.95
	c.patience = patience(c)

## Kapora tuzağı: araba yoktur. Ucuz, az kilometreli, kusursuz; şasi, fotoğraf, yer vermez.
static func trap() -> Dictionary:
	var g := Game.rng
	var keys: Array = Data.MODELS.keys().filter(func(k): return not Data.MODELS[k].has("pack") and Data.MODELS[k].level <= Game.level() + 2)
	var c := Game.make_car(keys.slice(-5)[g.randi() % mini(5, keys.size())])
	c.merge({"huy": "kapora", "who": FRESH_NAMES[g.randi() % FRESH_NAMES.size()], "soz": LINES.kapora[g.randi() % 3], "defects": [], "known": [], "told": [], "km": g.randi_range(14, 58) * 1000, "dents": []}, true)
	c.ask = Game._round(Game.clean_value(c) * g.randf_range(0.5, 0.64), 1000)
	c.floor = float(c.ask)
	return c

## Nadir araba: pahalıdır, az düşer. Kimi taklittir; şasi sorgusu ele verir.
static func rare() -> Dictionary:
	var g := Game.rng
	var keys: Array = Data.MODELS.keys().filter(func(k): return not Data.MODELS[k].has("pack") and Data.MODELS[k].level <= Game.level())
	var c := Game.make_car(keys.slice(-6)[g.randi() % mini(6, keys.size())])
	c["nadir"] = g.randi() % RARE.size()
	c["soz"] = LINES.nadir[g.randi() % 2]
	c.km = g.randi_range(6, 34) * 1000
	for d in ["km", "taxi", "heavy", "chassis"]:
		for k in ["defects", "known", "told"]:
			c[k].erase(d)
	if mood(c) in ["yarim", "kazikci"] and g.randf() < 0.75 or g.randf() < 0.1:
		c.defects.append("sahte")
	var lost := Game.loss_of(c, c.told)
	c.ask = Game._round(Game.clean_value(c) * maxf(0.4, 1.0 - lost) * g.randf_range(1.0, 1.16), 1000)
	c.floor = c.ask * g.randf_range(0.9, 0.97)
	return c

static func badge(c: Dictionary) -> String:
	return "NADİR: " + RARE[int(c.nadir)] if c.has("nadir") and not "sahte" in c.known else ("Nadir diye satılıyor ama taklit" if c.has("nadir") else "")

# --- Mesajlar ---
static func reply(c: Dictionary, id: String) -> String:
	var h := mood(c)
	match id:
		"var":
			match h:
				"kapora":
					_want(c)
					return "Duruyor ama on kişi aradı. %s kapora atarsan sana ayırırım." % Data.money(c.kapora)
				"kazikci":
					return "Duruyor abi ama iki kişi yolda, elini çabuk tut."
				"yarim":
					return "Duruyor, çok arayan var ama."
			return "Duruyor, buyur."
		"kusur":
			c["sordun"] = true
			var t := Game.names(c.told)
			if h == "kapora":
				return "Kusursuz! Doktordan, kapalı garaj arabası."
			if c.told.is_empty():
				return {"durust": "Hatasız, boyasız. İstersen ekspertize de götür, çekinmem.", "bilmeyen": "Benim bildiğim yok. Ama ben arabadan anlamam, aldığımda böyleydi."}.get(h, "Hatasız boyasız tramersiz, kusursuz abi. Tek kelimeyle bebek!")
			return {"durust": "Dürüst olayım: %s. Bildiğim bu kadar.", "bilmeyen": "%s var. Başka varsa da ben anlamam, aldığımda böyleydi.", "yarim": "Ufak tefek: %s. Gerisini gelince görürsün."}.get(h, "%s var, onun dışında tertemiz abi.") % t
		"son":
			if h == "kapora":
				return "Zaten yarı fiyatına veriyorum. Pazarlık yok, kaporayı atan alır."
			var cut := int(round(c.ask * 0.02 / 1000.0) * 1000)
			c.ask -= cut
			return "Telefonda pazarlık olmaz. Hadi %s olsun, gerisini gelince konuşuruz." % Data.money(c.ask)
		"sasi":
			if h == "kapora":
				return "Şasiyi kaporadan sonra atarım, kötüye kullanan oluyor."
			if h == "kazikci" or h == "yarim" and int(c.id) % 2 == 0:
				return "Telefonda vermem abi, gelince camın önünden okursun."
			c.vin_known = true
			return "Tabii: %s" % c.vin
		"foto":
			return _photo(c, h)
		"konum":
			if h == "kapora":
				_want(c)
				return "Şu an şehir dışındayım. %s kapora at, akşama araba kapında." % Data.money(c.kapora)
			c.loc = true
			var at := "Attım konumu: %s. Arabanın başındayım, bekliyorum." % City.spot(c.spot).name
			if h == "durust" and int(c.id) % 4 == 0 and not rookie():
				_want(c)
				at += " Bugün gelemezsen %s kapora at, yarına kadar tutarım. Arabanın parasından düşerim." % Data.money(c.kapora)
			return at
	return ""

static func _want(c: Dictionary) -> void:
	if not c.has("kapora"):
		c["kapora"] = clampi(Game._round(c.ask * (0.05 if mood(c) == "kapora" else 0.02), 500), 1000, 60000)

static func _photo(c: Dictionary, h: String) -> String:
	match h:
		"kapora":
			return "Telefonun kamerası bozuk, ilandakiler yeter işte."
		"kazikci":
			return "Şarjım bitiyor abi. Gelince görürsün, resimden araba mı alınır?"
		"yarim":
			return "Kaputu çektim, tertemiz. Gösterge karanlık çıkmış, gelince bakarsın."
	for d in c.defects:
		if not d in c.known and Data.DEFECTS[d].spot in ["engine", "hood", "wheels", "under", "obd"]:
			Game._discover(c, d)
			return "Çektim, attım. Ben anlamam, sen bak. (Fotoğrafta gördün: %s)" % Game.names([d])
	return "Çektim, attım: motor, gösterge, altı. Hepsi gün ışığında, net."

# --- Kapora ---
static func send_deposit(c: Dictionary) -> String:
	var n: int = c.get("kapora", 0)
	if n <= 0 or c.has("verilen"):
		return ""
	if Game.s.cash < n:
		return "cash"
	Game.s.cash -= n
	Game._log("alim")
	c["verilen"] = n
	if mood(c) == "kapora":
		c["kacti"] = true
		c.chat.append(["kapora", "%s kapora gönderdim." % Data.money(n), "Bu kullanıcı seni engelledi. İlan yayından kalktı."])
		Game.s.kacan.push_front({"who": who(c), "car": Data.MODELS[c.model].name, "n": n, "day": Game.s.day, "state": ""})
		while Game.s.kacan.size() > 8:
			Game.s.kacan.pop_back()
	else:
		c["held"] = int(Game.s.day) + 1
		c.ask -= n
		c.floor -= n
		c.chat.append(["kapora", "%s kapora gönderdim." % Data.money(n), "Geldi, hayırlı olsun. Yarın akşama kadar kimseye vermem, seni bekliyorum."])
	Game.commit()
	return "kacti" if c.has("kacti") else "ok"

## Savcılığa şikâyet: kimi zaman yakalanır, para geri gelir.
static func report(q: Dictionary) -> bool:
	if q.state != "":
		return false
	q.state = "sikayet"
	q["until"] = int(Game.s.day) + Game.rng.randi_range(2, 4)
	Game.commit()
	return true

static func morning(news: Array) -> void:
	for q in Game.s.kacan:
		if q.state == "sikayet" and int(q.until) <= int(Game.s.day):
			if Game.rng.randf() < 0.4:
				q.state = "yakalandi"
				Game.s.cash += q.n
				Game._log("diger")
				news.append("Kaporanı alıp kaçan %s yakalandı! %s geri geldi." % [q.who, Data.money(q.n)])
			else:
				q.state = "bulunamadi"
				news.append("Kaporanı alıp kaçan %s bulunamadı. Hesap sahteymiş, para gitti." % q.who)

# --- Başında ---
## Satıcının gönlünü almak: bir kere çay, bir kere güzel söz. "" ise olmadı.
static func sweeten(c: Dictionary, how: String) -> String:
	if how in c.get("gonul", []) or how == "cay" and Game.s.cash < TEA:
		return ""
	c.get_or_add("gonul", []).append(how)
	var t := ""
	if how == "cay":
		Game.s.cash -= TEA
		Game._log("diger")
		c.patience += 1
		t = "Eyvallah, içim ısındı. Bak bakalım, acelem yok."
	elif mood(c) == "kazikci":
		t = "Lafla peynir gemisi yürümez. Alacak mısın almayacak mısın?"
	else:
		c.patience += 1
		t = ["Sağ ol, gözüm gibi baktım.", "Güzel konuştun, bak bakalım biraz daha."][int(c.id) % 2]
	Game.commit()
	return t

## Sabrı azaldıkça söyledikleri.
static func grumble(c: Dictionary) -> String:
	if c.patience <= 0:
		return "Yeter gari, alacaksan al!"
	if c.patience == 1:
		return "Son bir yere daha bak, başka baktırmam."
	if c.patience == 2:
		return {"kazikci": "Abi ne bakıyorsun, temiz diyoruz işte!"}.get(mood(c), "Çok baktın be, karar ver artık.")
	return ""

static func face(c: Dictionary) -> String:
	return "Sıkıldı, baktırmıyor" if c.patience <= 0 else ("Canı sıkılıyor" if c.patience <= 2 else ("Acelesi var gibi" if mood(c) == "kazikci" else "Keyfi yerinde"))

## Ekspertize götürmek isteyince: kazıkçı önce yan çizer, üstelersen gelir.
static func dodge(c: Dictionary) -> String:
	if mood(c) != "kazikci" or c.has("kacamak"):
		return ""
	c["kacamak"] = true
	Game.commit()
	return "Ekspertize ne gerek var, bana güvenmiyor musun? Vaktim de yok." 

# --- Satın aldıktan sonra ---
static func bought(c: Dictionary, paid: int) -> void:
	c["from"] = {"who": who(c), "seller": int(c.seller), "huy": mood(c), "day": int(Game.s.day), "price": paid, "left": c.defects.filter(func(d): return not d in c.known), "found": [], "proof": c.get("sordun", false), "called": false, "sued": false, "stars": 0}
	for k in ["who", "soz", "gonul", "kacamak", "held", "kapora", "verilen", "sordun"]:
		c.erase(k)

## Sonradan ortaya çıkan gizli kusurları satıcının hesabına yazar. Her kayıtta çağrılır.
static func scan() -> void:
	for c in Game.s.garage:
		if c.has("from"):
			for d in c.from.left:
				if d in c.known and d in c.defects and not d in c.from.found:
					c.from.found.append(d)
					c.from["zarar"] = int(c.from.get("zarar", 0)) + Game._round(Game.clean_value(c) * Game.loss(c, d), 500)

static func cheated(c: Dictionary) -> bool:
	return c.has("from") and not c.from.found.is_empty()

## Arayıp hesabını sormak. Bir kere açar. {text, back}
static func call_up(c: Dictionary) -> Dictionary:
	var q: Dictionary = c.from
	if q.called:
		return {}
	q.called = true
	var r := Game.rng.randf()
	var part := 0.0
	var t := "Aradığınız kişiye şu an ulaşılamıyor. Numaranı engellemiş."
	match q.huy:
		"durust":
			part = 0.6
			t = "Vallahi bilmiyordum, mahcup oldum. Masrafının çoğunu göndereyim, hakkını helal et."
		"bilmeyen":
			part = 0.35 if r < 0.6 else 0.0
			t = "Ben anlamam ki arabadan... Haklısın, bir kısmını karşılayayım." if part > 0 else "Ben de öyle almıştım, bilemedim. Elimden bir şey gelmez kardeşim."
		"yarim":
			part = 0.25 if r < 0.5 else 0.0
			t = "Tamam uzatma, biraz atayım da kapansın bu iş." if part > 0 else "Söylemiştim ya sana! Söylemedim mi? Eh, bakıp alsaydın."
	var back := Game._round(int(q.get("zarar", 0)) * part, 500)
	if back > 0:
		q["iade"] = back
		Game.s.cash += back
		Game._log("tamir")
		c.spent = maxi(0, int(c.spent) - back)
	Game.commit()
	return {"text": t, "back": back}

static func rate(c: Dictionary, n: int) -> bool:
	if int(c.from.stars) > 0:
		return false
	c.from.stars = n
	var k := str(int(c.from.seller))
	var q: Array = Game.s.saticilar.get(k, [0, 0])
	Game.s.saticilar[k] = [int(q[0]) + n, int(q[1]) + 1]
	Game.commit()
	return true

static func can_sue(c: Dictionary) -> bool:
	return cheated(c) and not c.from.sued and not c.from.has("iade")

static func sue(c: Dictionary) -> bool:
	if not can_sue(c) or not Game.pay(SUE_FEE, "tazminat"):
		return false
	c.from.sued = true
	Game.s.cases.push_front({"id": int(c.id), "kind": "satici", "huy": c.from.huy, "proof": c.from.proof, "who": c.from.who, "car": Data.MODELS[c.model].name, "price": int(c.from.price), "claim": maxi(2000, Game._round(int(c.from.zarar) * 1.15, 500)), "found": c.from.found.duplicate(), "day": int(Game.s.day) + Game.COURT_DAYS, "stage": "dava", "side": "kendin", "told": true, "paid": 0})
	while Game.s.cases.size() > 12:
		Game.s.cases.pop_back()
	Game.commit()
	return true

static func odds(q: Dictionary) -> float:
	return clampf({"kazikci": 0.55, "yarim": 0.45, "bilmeyen": 0.25, "durust": 0.15}.get(q.huy, 0.3) + (0.2 if q.proof else 0.0) + (0.2 if q.side == "avukat" else 0.0), 0.0, 0.95)

static func judge(q: Dictionary, news: Array) -> void:
	q.told = false
	if Game.rng.randf() < odds(q):
		q.stage = "kazandi"
		q.paid = q.claim
		Game.s.cash += q.claim
		Game._log("tazminat")
		for x in Game.s.deals:
			if int(x.id) == int(q.id):
				x.profit += q.claim
		news.append("Mahkeme seni haklı buldu! %s, %s için %s tazminat ödedi." % [q.who, q.car, Data.money(q.claim)])
	else:
		q.stage = "red"
		news.append("Mahkeme %s davanı reddetti: “Bilerek sakladığı kanıtlanamadı.”%s" % [q.who, "" if q.proof else " Almadan önce kusurunu mesajla sorarsan elinde kanıt olur."])

## Satıcının yüzü: sabrı azaldıkça asılır.
class Yuz extends Control:
	var left := 5
	var full := 5
	func _init() -> void:
		custom_minimum_size = Vector2(62, 62)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var k := clampf(float(left) / maxf(1, full), 0, 1)
		var at := Vector2(31, 31)
		draw_circle(at, 29, Color("d9523f").lerp(Color("f5b81c"), minf(1, k * 2)).lerp(Color("6fbf73"), maxf(0, k * 2 - 1)))
		for x in [-10, 10]:
			draw_circle(at + Vector2(x, -7), 4, Color("22282a"))
			if k < 0.45:
				draw_line(at + Vector2(x * 1.7, -19), at + Vector2(x * 0.5, -14), Color("22282a"), 3.5)
		var pts := PackedVector2Array()
		for i in 9:
			var u := (i - 4) / 4.0
			pts.append(at + Vector2(u * 13, 12 + (k - 0.5) * 12 * (1 - u * u)))
		draw_polyline(pts, Color("22282a"), 4, true)
