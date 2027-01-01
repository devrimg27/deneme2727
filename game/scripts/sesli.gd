class_name Sesli
## Kayıtlı konuşmalar: her kişinin kendi sesi vardır, sözler önceden seslendirilmiştir (tools/ses_listesi.gd + tools/seslendir.py).
## İçinde isim ya da fiyat geçen sözün isimsiz söylenişi çalınır; kaydı olmayanı telefonun kendi sesi okur.

const DIR := "res://audio/ses/"
## görünüş -> ses. Alıcıyla pazarlıkta (BUYER) altı ana ses kullanılır, çünkü kusur sözleri onlarda kayıtlıdır.
const VOICE := {"necati": "necati", "y10": "seref", "riza": "riza", "y6": "riza", "cengiz": "cengiz", "mert": "mert", "tolga": "mert", "y4": "mert", "y5": "mert",
	"haydar": "haydar", "bekir": "bekir", "kemal": "kemal", "y7": "kemal", "y8": "kemal", "nurten": "nurten", "sultan": "nurten", "y1": "nurten", "ece": "ece", "y3": "elif", "y2": "zuleyha", "y9": "nazar", "emre": "emre", "gelin_elif": "elif", "damat_emre": "emre", "damat": "mert", "gelin_kadin": "ece", "gelin_ortulu": "ece", "kiz": "cocuk", "oglan": "cocuk"}
const BUYER := {"riza": "kemal", "y6": "haydar", "cengiz": "kemal", "bekir": "haydar", "y10": "haydar", "y3": "nurten", "y2": "ece", "y9": "ece"}
const BUY_VOICES := ["kemal", "mert", "haydar", "nurten", "ece"]

## [kalıp, söylenişi]: değişen kısmı olan sözler.
const RULES := [
	["^O paraya olmaz\\. .* olsun, hayırlı olsun!$", "O paraya olmaz. Şuna ver, hayırlı olsun!"],
	["Son ne olur\\? Ben .* veririm\\.$", "Son ne olur? Benim teklifim bu."],
	["^.* olsun, daha çıkmam\\.$", "Bu kadar olsun, daha çıkmam."],
	["^Evet, .* diye söylemiştim zaten\\.", "Evet, onu söylemiştim zaten."],
	["^.* mi\\? Vallahi haberim yoktu\\.", "Öyle mi? Vallahi haberim yoktu."],
	["^.* bende kalsın\\. .* hazır olur\\. Bitince telefon ederim\\.$", "Araba bende kalsın. Bitince telefon ederim, gelir alırsın."],
	["^Alo evlat, .* elimde\\. Açınca bir arıza daha gördüm: .*\\. Yapayım mı\\?$", "Alo evlat, araban elimde. Açınca bir arıza daha gördüm. Yapayım mı?"],
	["^Alo evlat! .* hazır, kapının önünde seni bekliyor\\.", "Alo evlat! Araban hazır, kapının önünde seni bekliyor."],
	["Yalnız çıkma parça bozuk çıktı, .* duruyor\\.$", "Yalnız çıkma parça bozuk çıktı."],
	["^Alo! Beklediğin .* geldi, hurdalıkta duruyor\\.", "Alo! Beklediğin araba geldi, hurdalıkta duruyor."],
	["Bak, .* de demin seni soruyordu\\.$", "Bak, içeride biri de demin seni soruyordu."],
	["^Hoş geldin! .* seni bekliyordu, saçı da pek güzel oldu\\.$", "Hoş geldin! Seni bekliyordu, saçı da pek güzel oldu."],
	["^Hoş geldin! .* saçı 13:00'te biter\\.", "Hoş geldin! Saçı öğlen birde biter."],
	["^Hoş geldin! .* seni bekliyordu, işini de yeni bitirdi\\.$", "Hoş geldin! Seni bekliyordu, işini de yeni bitirdi."],
	["^Hoş geldin! .* işi 13:00'te biter\\.", "Hoş geldin! İşi öğlen birde biter."],
	["^.* bugün yok\\. .* randevusu var, sana mesaj atar\\.$", "Bugün yok ama randevusu var, sana mesaj atar."],
	["^Merhaba! Ben [^.]*\\. Arabalara", "Merhaba, memnun oldum! Arabalara"],
	["Mesajımı aldın mı\\? .* arabasını satıyor, kapının önünde duruyor\\.$", "Mesajımı aldın mı? Araba kapının önünde duruyor."],
	["^.* geldi, afiyet olsun!$", "Buyur, afiyet olsun!"],
	["^Hayırlı olsun! .* çok sevindi\\.", "Hayırlı olsun! Çok sevindiler."],
]
static var _rx := []
static var _has := {}

static func voice_of(who: String, buying := false) -> String:
	return BUYER.get(who, VOICE.get(who, "")) if buying else VOICE.get(who, "")

## Yazıdan kayda: kalıplar uygulanır, tırnak ve "Ad:" başlığı atılır, sayılar yazıyla.
static func spoken(s: String) -> String:
	if _rx.is_empty():
		for q in RULES:
			_rx.append([RegEx.create_from_string(q[0]), q[1]])
		_rx.append([RegEx.create_from_string("^[A-ZÇĞİÖŞÜ][\\wçğıöşüÇĞİÖŞÜ ]{1,18}: "), ""])
	for q in ["“", "”", "\""]:
		s = s.replace(q, "")
	s = s.strip_edges()
	s = _rx[-1][0].sub(s, "")
	for q in _rx:
		s = q[0].sub(s, q[1])
	return Konus.clean(s)

## Kaydın adı: yalnız harfler sayılır, nokta ve boşluk değişse de bulunur.
static func key(s: String) -> String:
	var out := ""
	for ch in s.replace("İ", "i").replace("I", "ı").to_lower():
		if ch in "abcçdefgğhıijklmnoöpqrsştuüvwxyzâîû":
			out += ch
	return out.md5_text().left(10)

static func path(voice: String, s: String) -> String:
	var p := DIR + voice + "/" + key(s) + ".ogg"
	if not _has.has(p):
		_has[p] = ResourceLoader.exists(p)
	return p if _has[p] else ""

## Sözün kayıtları sırayla; bir cümlesi bile eksikse boş.
static func find(s: String, who: String, buying := false) -> Array:
	var v := voice_of(who, buying)
	if v == "":
		return []
	s = spoken(s)
	var p := path(v, s)
	if p != "":
		return [p]
	var parts := []
	for m in RegEx.create_from_string("[^.?!]+[.?!…]*").search_all(s):
		if m.get_string().strip_edges() != "":
			parts.append(m.get_string().strip_edges())
	var out := []
	var i := 0
	while i < parts.size():
		var got := ""
		for j in range(parts.size(), i, -1):
			got = path(v, " ".join(parts.slice(i, j)))
			if got != "":
				i = j
				break
		if got == "":
			return []
		out.append(got)
	return out

# --- Çalma ---
static var box: AudioStreamPlayer
static var queue := []

## Kayıtları arka arkaya çalar, toplam süreyi döndürür.
static func play(list: Array) -> float:
	if not is_instance_valid(box):
		box = AudioStreamPlayer.new()
		if AudioServer.get_bus_index("Sahne") >= 0:
			box.bus = "Sahne"
		box.finished.connect(_next)
		(Engine.get_main_loop() as SceneTree).root.add_child(box)
	box.stop()
	queue = list.map(func(p): return load(p))
	var t := 0.0
	for q: AudioStream in queue:
		t += q.get_length() + 0.12
	_next()
	return t

static func _next() -> void:
	if queue.is_empty():
		return
	box.stream = queue.pop_front()
	box.play()

static func stop() -> void:
	queue = []
	if is_instance_valid(box):
		box.stop()
