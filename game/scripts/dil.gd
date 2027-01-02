class_name Dil
extends Translation
## İki dil: oyunun yazıları kodda Türkçe durur, ekrana çıkarken İngilizceye çevrilir. Etiket ve düğmeleri motor kendisi sorar,
## elle çizilen yazılar (draw_string) Dil.c() ile geçer. Karşılıklar dil/en.json dosyasında: {Türkçe: İngilizce}.
## Kalıplarda (%s, %d) sıra değişiyorsa İngilizcesinde %{2} gibi yazılır. Eksik kalanı tests/dil.gd yakalar.

const PATH := "user://dil"
const LANGS := {"tr": "Türkçe", "en": "English"}
static var on := false
static var watch := false   # testte: karşılığı bulunmayan yazılar missed içinde toplanır
static var missed := {}
static var _me: Dil
static var _all := {}       # yazının aynısı
static var _core := {}      # küçük harfle, başındaki ve sonundaki imler atılmış
static var _forms: Array = []   # [harf sayısı, en uzun parça, kalıp, İngilizcesi, RegEx]
static var _heads: Array = []   # [yazının başı, İngilizcesi]: ardından bir değer eklenenler, "Fiyatı: " gibi
static var _tails: Array = []   # önüne bir ad eklenenler, " senin oldu!" gibi
static var _seen := {}
static var _rx := {}

## Oyuncu seçtiyse o, seçmediyse telefonun dili: Türkçe telefonda Türkçe, ötekilerde İngilizce.
static func pick() -> String:
	if OS.get_environment("DIL") != "":
		return OS.get_environment("DIL")
	if FileAccess.file_exists(PATH):
		var was := FileAccess.get_file_as_string(PATH).strip_edges()
		if was in LANGS:
			return was
	return "en" if OS.has_feature("mobile") and OS.get_locale_language() != "tr" else "tr"

static func start() -> void:
	use(pick())

static func choose(lang: String) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(lang)
		f.close()
	use(lang)

static func use(lang: String) -> void:
	on = lang == "en"
	_seen.clear()
	if on and _me == null:
		_load()
		_me = Dil.new()
		_me.locale = "en"
	if on:
		TranslationServer.add_translation(_me)
	elif _me:
		TranslationServer.remove_translation(_me)
	TranslationServer.set_locale("en" if on else "tr")

static func _load() -> void:
	_all = load("res://dil/en.json").data
	var mark := RegEx.create_from_string("%(?:[0-9.]*[sdf]|%)")
	_rx = {"dec": RegEx.create_from_string("(?<=\\d),(?=\\d{1,2}(?!\\d))"), "thou": RegEx.create_from_string("(?<![\\d.,])\\d{1,3}(?:\\.\\d{3})+(?![.,]?\\d)"),
		"core": RegEx.create_from_string("(?s)^([^\\p{L}\\p{N}%]*)(.*?)([^\\p{L}\\p{N}%]*)$"),
		"cut": RegEx.create_from_string("\\n+|\\s*(?<![\\p{L}\\p{N}])[+-]?\\d[\\d.,]* (?:TL|km)(?!\\p{L})|(?<=[.!?…:;,”)]) +| {2,}| [·/+→-] | ve "),
		"tail": RegEx.create_from_string("^(.*[\\p{L}\\p{N}])['’](?:n?[iıuü]n|y?l[ea]|[dt][ea]n?|[yn]?[eaiıuü])$"),
		"one": RegEx.create_from_string("(?<![\\p{L}\\d.,:/])(1 (?:known |open |more |buried |recorded )?(?:gift|run|bump|use|chat|day|buyer|car|minute|owner|win|card|time|shot|hour|second|hit|review|star|guest|unit|point|meter|fault|case|job|year|week|month|part))s\\b"),
		"trim": RegEx.create_from_string("(?s)^([\\s“\"(•✓★]*)(.*?)([\\s”\"),;]*)$"), "stop": RegEx.create_from_string("(?s)^([\\s“\"(•✓★]*)(.*?)([\\s”\"),;.!]*)$"), "count": RegEx.create_from_string("^(\\d+ )(\\D.*)$"),
		"word": RegEx.create_from_string("\\p{L}{2}"), "ask": RegEx.create_from_string("%\\{(\\d)\\}|%[0-9.]*[sdf]|%%")}
	for k: String in _all:
		var n := 0
		var big := ""
		var at := 0
		var rx := ""
		for m in mark.search_all(k) if "%" in k else []:
			var lit := k.substr(at, m.get_start() - at)
			rx += _esc(lit)
			big = lit if lit.length() > big.length() else big
			at = m.get_end()
			if m.get_string() == "%%":
				rx += "%"
			else:
				n += 1
				rx += "(.*?)" if (rx.ends_with("\n") or rx == "") and (at == k.length() or k[at] == "\n") else "([^\\n]*?)" if m.get_string().ends_with("s") else "(-?[0-9](?:[0-9.,]*[0-9])?)"
		if n == 0:
			var q := _rx.core.search(k) as RegExMatch
			var e := _rx.core.search(_all[k]) as RegExMatch
			var low := lower(q.get_string(2))
			if low != "" and e.get_string(2) != "" and not _core.has(low):
				_core[low] = e.get_string(2)
			if low.length() > 2 and (k.ends_with(" ") or k.ends_with("+")):
				_heads.append([k, _all[k]])
			elif low.length() > 2 and k.begins_with(" "):
				_tails.append([k, _all[k]])
			continue
		var end := k.substr(at)
		big = (end if end.length() > big.length() else big).strip_edges()
		# Kalıp cümle içinde küçük harfle de başlayabilir: aranan parçanın ilk harfi kenarda kalsın.
		if k.begins_with(big):
			big = big.substr(1)
		var letters := 0
		for ch in mark.sub(k, "", true):
			letters += int(ch.to_upper() != ch.to_lower())
		if letters >= 2:
			_forms.append([letters, big, "(?si)^" + (rx + _esc(end)).strip_edges() + "$", _all[k].strip_edges(), null])
	_heads.sort_custom(func(a, b): return a[0].length() > b[0].length())
	_tails.sort_custom(func(a, b): return a[0].length() > b[0].length())
	_forms.sort_custom(func(a, b): return a[0] > b[0])

static func _esc(t: String) -> String:
	for ch in "\\.^$|?*+()[]{}":
		t = t.replace(ch, "\\" + ch)
	return t

static func lower(t: String) -> String:
	return t.replace("I", "ı").replace("İ", "i").to_lower()

func _get_message(src: StringName, _context: StringName) -> StringName:
	return c(String(src))

## Türkçe yazının ekranda görünecek hâli.
static func c(t: String) -> String:
	if not on or t == "":
		return t
	var was = _seen.get(t)
	if was != null:
		return was
	if _seen.size() > 3000:
		_seen.clear()
	var out := _turn(t, 0)
	# 130.000 TL İngilizcede 130,000 TL; 4,3 yıldız da 4.3 yazılır.
	out = _rx.dec.sub(out, ".", true)
	for m in _rx.thou.search_all(out):
		out = out.left(m.get_start()) + m.get_string().replace(".", ",") + out.substr(m.get_end())
	_seen[t] = out
	return out

static func _turn(t: String, deep: int) -> String:
	var hit = _find(t, deep)
	if hit != null:
		return hit
	# Birkaç yazı yan yana eklenmiş: en uzun tanıdık parçadan başlayarak sırayla çevir.
	var cuts := [0]
	var gaps := [""]
	var ends := []
	for m in _rx.cut.search_all(t):
		ends.append(m.get_start())
		gaps.append(m.get_string())
		cuts.append(m.get_end())
	ends.append(t.length())
	var out := ""
	var i := 0
	while i < cuts.size():
		out += " and " if gaps[i] == " ve " else gaps[i]
		# Hikâye gibi uzun parçalar yalnız olduğu gibi aranır, kısalar kalıplara da bakar.
		var j := mini(i + 40, cuts.size() - 1)
		var got = null
		while j >= i:
			if i > 0 or j < cuts.size() - 1:
				var s := t.substr(cuts[i], ends[j] - cuts[i])
				got = _find(s, deep) if j <= i + 9 else _all.get(s)
				if got != null:
					break
			j -= 1
		if got == null:
			j = i
			got = t.substr(cuts[i], ends[i] - cuts[i])
			if watch and _rx.word.search(got):
				missed[got] = t
		out += got
		i = j + 1
	return out

## Yazının bütün olarak karşılığı; yoksa null.
static func _find(t: String, deep: int) -> Variant:
	if _all.has(t):
		return _all[t]
	if not _rx.word.search(t):
		return t
	var q := _rx.core.search(t) as RegExMatch
	var mid := q.get_string(2)
	var e = _core.get(lower(mid))
	if e != null:
		return q.get_string(1) + _case(e, mid) + q.get_string(3)
	if deep < 5:
		# Önce olduğu gibi, sonra tırnağı ve sondaki virgülü atılmış hâliyle.
		var whole = _form(t.strip_edges(), deep)
		if whole != null:
			var at := t.find(t.strip_edges())
			return t.substr(0, at) + whole + t.substr(at + t.strip_edges().length())
		var last := t.strip_edges()
		for k in ["trim", "stop"]:
			var r := _rx[k].search(t) as RegExMatch
			if r.get_string(2) != last:
				last = r.get_string(2)
				whole = _form(last, deep)
				if whole != null:
					return r.get_string(1) + whole + r.get_string(3)
		for h in _heads:
			if t.begins_with(h[0]):
				# Araba adıyla başlayan uzun yazı burada bölünmesin: önce kalıplar denensin.
				if h[0] == h[1]:
					var rest = _find(t.substr(h[0].length()), deep + 1)
					if rest == null:
						continue
					return h[1] + rest
				return h[1] + _turn(t.substr(h[0].length()), deep + 1)
		if t.ends_with(","):
			var less = _find(t.left(-1), deep + 1)
			if less != null:
				return less + ","
		for h in _tails:
			if t.ends_with(h[0]):
				return _turn(t.left(-h[0].length()), deep + 1) + h[1]
	var count := _rx.count.search(t) as RegExMatch
	if count:
		var what = _find(count.get_string(2), deep)
		if what != null:
			return count.get_string(1) + what
	var tail := _rx.tail.search(mid) as RegExMatch
	if tail and deep > 0:
		var name_ := tail.get_string(1)
		var known = _find(name_, deep)
		return q.get_string(1) + (known if known != null else name_) + q.get_string(3)
	return null

static func _form(s: String, deep: int) -> Variant:
	for f in _forms:
		if f[1] != "" and not s.contains(f[1]):
			continue
		if f[4] == null:
			f[4] = RegEx.create_from_string(f[2])
		var m := f[4].search(s) as RegExMatch
		if m:
			return _case(_fill(f[3], m, deep), s)
	return null

static func _fill(form: String, m: RegExMatch, deep: int) -> String:
	var out := ""
	var at := 0
	var n := 0
	for h in _rx.ask.search_all(form):
		out += form.substr(at, h.get_start() - at)
		at = h.get_end()
		if h.get_string() == "%%":
			out += "%"
			continue
		n += 1
		var g := m.get_string(int(h.get_string(1)) if h.get_string(1) != "" else n)
		out += _turn(g, deep + 1) if g != "" else ""
	# "1 days" değil "1 day".
	return _rx.one.sub(out + form.substr(at), "$1", true)

static func _case(e: String, was: String) -> String:
	if e == "" or was == "":
		return e
	if was.length() > 2 and was == was.to_upper() and was != was.to_lower():
		return e.to_upper()
	if was[0] != was[0].to_lower():
		return e[0].to_upper() + e.substr(1)
	# "I" ve "TV" gibi baştan büyük yazılanlar öyle kalır.
	if e.length() > 1 and (e[1] == " " or e[1] == "'" or e[1] != e[1].to_lower()):
		return e
	return e[0].to_lower() + e.substr(1) if was[0] != was[0].to_upper() else e
