class_name Konus
## İnsanların sesi: önce kayıtlı söz (Sesli), yoksa telefonun kendi Türkçe seslendirmesi. O da yoksa yazı yine görünür, oyun sessiz sürer.

## görünüş -> [ses rengi, hız]. Ses rengi 1'den küçükse kalın, büyükse ince.
const TONE := {"riza": [0.78, 0.86], "cengiz": [0.86, 1.12], "mert": [1.12, 1.12], "haydar": [0.82, 1.0], "bekir": [0.8, 0.93], "kemal": [0.92, 0.98], "tolga": [1.05, 1.1], "necati": [0.72, 0.92],
	"nurten": [0.94, 0.96], "ece": [1.22, 1.1], "sultan": [0.88, 1.0], "y1": [1.04, 0.98], "y2": [1.1, 1.0], "y3": [1.14, 1.02], "y9": [1.0, 1.05],
	"y4": [1.0, 1.1], "y5": [0.95, 1.08], "y6": [0.84, 0.92], "y7": [0.9, 1.04], "y8": [0.97, 1.0], "y10": [0.76, 0.96], "oyuncu": [0.96, 0.9], "kadin": [1.06, 0.95], "ortulu": [1.06, 0.95], "emre": [1.02, 1.02], "imam": [0.8, 0.78]}
const HER := ["cfs", "efu", "mfm", "female", "smtf", "filiz", "yelda", "emel", "seda"]
const HIM := ["ama", "tmc", "male", "smtm", "tolga", "cem", "ahmet"]

static var voices := []
static var looked := -100000
static var asks := 0
static var busy := false
static var place := ""
## Son söylenen (sınamalar ve altyazı için).
static var last := ""
static var last_who := ""

static func on() -> bool:
	return Game.s.get("sound", true) and Game.s.get("speech", true)

## Telefonun Türkçe sesleri. Seslendirme hizmeti geç açılabilir; boşsa arada yeniden sorulur.
static func list() -> Array:
	# Sormak telefonu bir an bekletir: Türkçe ses yoksa birkaç denemeden sonra vazgeçilir.
	if voices.is_empty() and asks < 4 and Time.get_ticks_msec() - looked > 15000:
		asks += 1
		looked = Time.get_ticks_msec()
		if OS.has_feature("mobile") and ProjectSettings.get_setting("audio/general/text_to_speech", false):
			for v in DisplayServer.tts_get_voices():
				if String(v.language).to_lower().begins_with("tr"):
					voices.append(String(v.id))
			voices.sort()
	return voices

static func ready() -> bool:
	return not list().is_empty()

static func sex(id: String) -> int:
	var k := id.to_lower()
	for q in HER:
		if q in k:
			return 1
	for q in HIM:
		if q in k:
			return 0
	return -1

## [ses, renk]: kadına kadın, erkeğe erkek sesi. Telefonda tek ses varsa rengi değiştirilir.
static func voice_for(who: String, all: Array) -> Array:
	var girl: bool = who in Human.WOMEN
	var tone: Array = TONE.get(who, [1.0, 1.0])
	var same := all.filter(func(v): return sex(v) == int(girl))
	if not same.is_empty():
		return [same[absi(hash(who)) % same.size()], tone[0]]
	return [all[absi(hash(who)) % all.size()], tone[0] * (1.18 if girl else 0.8)]

const ONES := ["", "bir", "iki", "üç", "dört", "beş", "altı", "yedi", "sekiz", "dokuz"]
const TENS := ["", "on", "yirmi", "otuz", "kırk", "elli", "altmış", "yetmiş", "seksen", "doksan"]

static func number(n: int) -> String:
	if n == 0:
		return "sıfır"
	var out := []
	var i := 0
	while n > 0:
		var k := n % 1000
		var w := []
		if k >= 200:
			w.append(ONES[k / 100])
		if k >= 100:
			w.append("yüz")
		if k % 100 >= 10:
			w.append(TENS[k % 100 / 10])
		if k % 10 > 0:
			w.append(ONES[k % 10])
		if k > 0:
			if i > 0:
				w = (["bin"] if i == 1 and k == 1 else w + [["", "bin", "milyon", "milyar"][mini(i, 3)]])
			out = w + out
		n /= 1000
		i += 1
	return " ".join(out)

## Yazıyı okunacak hâle getirir: tırnak, "Ad:" başlığı, sayılar, para, yüzde ve saat.
static func clean(s: String) -> String:
	for q in ["“", "”", "\"", "•"]:
		s = s.replace(q, "")
	var r := RegEx.create_from_string("^[A-ZÇĞİÖŞÜ][\\wçğıöşüÇĞİÖŞÜ ]{1,18}: ")
	s = r.sub(s, "")
	s = s.replace(" TL", " lira").replace("\n", " ")
	r = RegEx.create_from_string("%(\\d+)")
	s = r.sub(s, "yüzde $1", true)
	r = RegEx.create_from_string("(\\d{1,2}):(\\d{2})")
	for m in _back(r.search_all(s)):
		s = s.substr(0, m.get_start()) + number(int(m.get_string(1))) + ("" if m.get_string(2) == "00" else " " + number(int(m.get_string(2)))) + s.substr(m.get_end())
	r = RegEx.create_from_string("\\d{1,3}(\\.\\d{3})+|\\d+")
	for m in _back(r.search_all(s)):
		s = s.substr(0, m.get_start()) + number(int(m.get_string().replace(".", ""))) + s.substr(m.get_end())
	return s.strip_edges()

static func _back(a: Array) -> Array:
	a.reverse()
	return a

## Kaç saniye sürer: ağız ve bekleme süresi buna göre ayarlanır.
static func secs(s: String, who := "") -> float:
	return clean(s).length() * 0.066 / float(TONE.get(who, [1.0, 1.0])[1]) + 0.5

## Söyler ve süresini döndürür. where: ekran değişince susması için.
static func say(s: String, who: String, where := "") -> float:
	s = Soz.k(s)
	last = clean(s)
	last_who = who
	place = where
	var t := secs(s, who)
	if on():
		var rec := Sesli.find(s, who, where == "visit")
		if not rec.is_empty():
			if busy:
				DisplayServer.tts_stop()
			busy = false
			return Sesli.play(rec)
		Sesli.stop()
	if on() and ready():
		var v := voice_for(who, list())
		busy = true
		DisplayServer.tts_speak(last, v[0], 100, clampf(v[1], 0.5, 1.6), TONE.get(who, [1.0, 1.0])[1], 1, true)
	return t

static func hush() -> void:
	place = ""
	Sesli.stop()
	if busy:
		busy = false
		DisplayServer.tts_stop()
