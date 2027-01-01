class_name Soz
## Oyuncu kadınsa sözler ona göre değişir: "abi" abla olur, sevgilisinin adı ve sözleri farklıdır. Ekrandaki ve söylenen her söz k() işlevinden geçer.

## [kalıp, kadın oyuncuda]: sırayla uygulanır.
const SWAP := [
	["^(“?)Baba, ", "$1Anne, "], ["Yaşasın! Baba,", "Yaşasın! Anne,"], ["Teşekkür ederim baba!", "Teşekkür ederim anne!"],
	["abim gibi oldun", "ablam gibi oldun"],
	["ehli Müslüman adam", "ehli Müslüman kadın"], ["işinin ehli adam", "işinin ehli kadın"], ["Namaz kılan adam", "Namaz kılan kadın"],
	["sözüne güvenilir adam", "sözüne güvenilir kadın"], ["Camiye gelip giden, düzgün adam", "Camiye gelip giden, düzgün kadın"],
	["Dürüst adamsın", "Dürüst kadınsın"], ["Dükkânını satmayan adama", "Dükkânını satmayan kadına"], ["“Bu adam bizi yıkabilirdi", "“Bu kadın bizi yıkabilirdi"],
	["(?<!“)\\babi\\b", "abla"], ["(?<!“)\\bAbi\\b", "Abla"],
	# Sevgili: Nazar'ın kardeşi, kuaförün elektrik işine bakar.
	["Bak, (.*) de demin seni soruyordu", "Bak, kardeşim $1 de demin seni soruyordu"],
	["Aynanın önündeki (.*) gülümseyerek", "Lambayı takan $1 gülümseyerek"],
	["Ben ([^.“”]*)\\. Arabalara bayılırım ama hiç anlamam\\. Saçım bitince", "Ben $1, Nazar'ın kardeşiyim. Arabalara bayılırım ama hiç anlamam. İşim bitince"],
	["saçı da pek güzel oldu", "işini de yeni bitirdi"], ["saçı 13:00'te biter", "işi 13:00'te biter"],
	["İşte oldu! Nasıl, beğendin mi\\?", "İşi bitti, hazır. Hadi size iyi gezmeler!"],
	["Kuaförü sen öde", "Ona güzel bir yemek ısmarla"],
	["^Saçım nasıl olmuş\\? Nazar abla kısaltalım dedi\\.", "Saçımı kestirdim, nasıl olmuş?"],
	["Ay, kızarttın beni\\.", "Eyvah, yüzüm kızardı şimdi."], ["Ben de ip atlamayı özledim\\.", "Ben de misket oynamayı özledim."],
	["^Çiçek ver", "Küçük bir hediye ver"], ["Ay, çok güzel! Eve gidince hemen vazoya koyacağım\\.", "Bu benim için mi? Çok incesin, hep yanımda taşıyacağım."],
	["^Benimle evlenir misin\\?$", "“Benimle evlenir misin?” Evet!"], ["^Evet! Evet, tabii ki evet! Çok mutluyum\\.", "Evet dedin! Şu an dünyanın en mutlu insanı benim."],
	["^Yüzük cebinde\\. Gezerken sohbetin sonunda teklif edebilirsin\\.", "Elbisen hazır. Cebinde bir yüzük kutusu saklıyor galiba, birlikte gezmeye çıkın."],
	["^Nişan yüzüğü al", "Nişan elbisesi ve takımı al"], ["^Yüzüğü aldın!", "Elbisen hazır!"],
	["Bugün Nazar'da saçımı yaptırıyorum, 13:00'te biter\\. Beni alır mısın\\?", "Bugün ablamın dükkânında tamirat var, 13:00'te biter. Beni alır mısın?"],
	["Nazar ablanın yanındayım bugün", "Ablam Nazar'ın yanındayım bugün"], ["Bugün kuaför günüm! 13:00'te çıkarım", "Bugün ablama yardım ediyorum. 13:00'te çıkarım"]]
static var _rx := []

static func her() -> bool:
	return Game.s.me.get("kim", "") != ""

static func k(t: String) -> String:
	return turn(t) if t != "" and her() else t

static func turn(t: String) -> String:
	if _rx.is_empty():
		for q in SWAP:
			_rx.append([RegEx.create_from_string(q[0]), q[1]])
	for q in _rx:
		t = q[0].sub(t, q[1], true)
	return t

## Adın eki, ses uyumuyla: ek("Emre", "le") Emre'yle, ek("Can", "in") Can'ın, ek("Elif", "e") Elif'e.
static func ek(name_: String, what: String) -> String:
	var low := name_.replace("I", "ı").replace("İ", "i").to_lower()
	var v := "e"
	for ch in low:
		if ch in "aeıioöuü":
			v = ch
	var open := low != "" and low[-1] in "aeıioöuü"
	var back := v in "aıou"
	match what:
		"le":
			return name_ + "'" + ("y" if open else "") + ("la" if back else "le")
		"e":
			return name_ + "'" + ("y" if open else "") + ("a" if back else "e")
	return name_ + "'" + ("n" if open else "") + {"a": "ın", "ı": "ın", "o": "un", "u": "un", "e": "in", "i": "in", "ö": "ün", "ü": "ün"}[v]

## Kim seçildi: "" erkek, "kadin", "ortulu". Sevgilinin adı hiç değiştirilmediyse yeni karaktere uyar.
static func pick(who: String) -> void:
	Game.s.me["kim"] = who if who in Dress.WHO else ""
	var was: String = Bonds.love().name
	if was in ["Elif", "Emre"]:
		Bonds.rename("Emre" if her() else "Elif")
	Game.commit()
