extends Node
## Seslendirilecek bütün sözleri çıkarır: godot --headless --path . res://tools/ses_listesi.tscn -- <çıktı.json>
## Sonra tools/seslendir.py bu listeyi okuyup audio/ses/<ses>/<ad>.ogg dosyalarını üretir. Söz değişirse yalnız o söz yeniden üretilir.

const SELL := ["Hee, ne diyorsun?", "O paraya olmaz. 1 TL olsun, hayırlı olsun!", "Yeter gari, alacaksan al!", "Son bir yere daha bak, başka baktırmam.", "Çok baktın be, karar ver artık.",
	"Eyvallah, içim ısındı. Bak bakalım, acelem yok.", "Sağ ol, gözüm gibi baktım.", "Güzel konuştun, bak bakalım biraz daha.", "Nadir değil mi? Bana da öyle satmışlardı... Tamam, normalinin parasına al."]
const SELL_GOOD := ["“x” mi? Vallahi haberim yoktu. Haklısın, düşeyim.", "Doğru diyorsun, bunu bilmiyordum. Masrafını düşelim."]
const SELL_BAD := ["Yok ya, o ufak bir şey abi... Tamam tamam, düşüyorum.", "Kim demiş? Hmm... Gördün demek. Peki, biraz iner.", "Onu sana söyleyecektim valla! Hadi fiyattan düşelim.", "Abi ne bakıyorsun, temiz diyoruz işte!",
	"Lafla peynir gemisi yürümez. Alacak mısın almayacak mısın?", "Ekspertize ne gerek var, bana güvenmiyor musun? Vaktim de yok."]
const BUY := ["Selam! İlandaki araba bu mu?", "Yine geldim. Bir daha konuşalım mı?", "Dürüst yazmışsın, sağ ol.", "Son ne olur? Ben 1 TL veririm.", "1 TL olsun, daha çıkmam.", "Anlaştık, hayırlı olsun!", "Onu konuştuk ya abi.",
	"Haklısın, o küçük iş. Biraz çıkayım.", "Dürüst adamsın, belli. Teklifimi artırıyorum.", "Tamam, onu ben hallederim.", "Tamam, o konuda anlaştık.", "Yok abi, ben anlarım bu işlerden.", "Bana masal anlatma ya!", "Sen öyle diyorsun ama usta öyle demez.",
	"Anlaşamadık, kolay gelsin."]
const STREET := ["Önüne baksana kardeşim!", "Ne yapıyorsun, kör müsün?", "Allah'tan yavaştın. Biraz dikkat et!"]
const NECATI := ["X bende kalsın. Yarın gel, hazır olur. Bitince telefon ederim.", "Alo evlat, x elimde. Açınca bir arıza daha gördüm: y. Yapayım mı?", "Alo evlat! X hazır, kapının önünde seni bekliyor.", "Yalnız çıkma parça bozuk çıktı, x duruyor."]
const SEREF := ["Alo! Beklediğin x geldi, hurdalıkta duruyor. Gel parçanı sök, yarına kalmaz.", "Haydi senin hatırın için biraz daha koydum.", "Yahu iliğimi kuruttun! Al şu fiyata.", "Son sözüm bu. İster ver, ister verme.", "Hayrını gör!"]
const NAZAR := ["Hoş geldin! Ben Nazar. Sen şu yeni garajı açan ustasın, değil mi? Bak, x de demin seni soruyordu.", "Hoş geldin! X seni bekliyordu, saçı da pek güzel oldu.", "Hoş geldin! X'in saçı 13:00'te biter. Otur, bir çay iç istersen.",
	"Yine mi geldiniz? Maşallah, çok yakışıyorsunuz!", "X bugün yok. Yarın randevusu var, sana mesaj atar.", "İşte oldu! Nasıl, beğendin mi?"]
const ZULEYHA := ["Hoş geldin! Mesajımı aldın mı? X arabasını satıyor, kapının önünde duruyor.", "Hoş geldin! Ben Züleyha Sare, burası benim kafem. Ne ikram edeyim sana?", "Hoş geldin! Her zamankinden mi?", "Hoş geldin usta! Çay yeni demlendi.", "Ooo, kimler gelmiş! Geç otur şöyle.",
	"Hoş geldin! Senin masan boş.", "Müşterilerden arabasını satan olursa bundan sonra sana haber veririm.", "Canın sağ olsun, başkasına söylerim.", "X geldi, afiyet olsun!", "Hayırlı olsun! X çok sevindi. Anahtar burada, araba kapının önünde."]
const ELIF := ["“Merhaba! Ben X. Arabalara bayılırım ama hiç anlamam. Saçım bitince beni biraz gezdirir misin?”", "Aa, hiç gerek yoktu! Çok naziksin, teşekkür ederim.", "Ne içelim? Sen seç.", "Biraz yavaş, korkuyorum!", "Seninle konuşmak güzelmiş. Yine gezelim mi?", "Zaman nasıl geçti anlamadım.", "İyi ki varsın.",
	"Seninle her yer güzel.", "Düğünü ne zaman yapıyoruz, düşündün mü?", "Ay, çok güzel! Eve gidince hemen vazoya koyacağım.", "Evet! Evet, tabii ki evet! Çok mutluyum."]
const BANK := ["Hoş geldiniz, buyurun. Size nasıl yardımcı olabilirim?", "Krediniz hesabınızda. Taksitleri unutmayın lütfen."]

var out := {} # "ses/ad" -> {voice, key, text}

func add(voice: String, s: String) -> void:
	var t := Sesli.spoken(s)
	if t != "":
		out[voice + "/" + Sesli.key(t)] = {"voice": voice, "key": Sesli.key(t), "text": t}

## [ses, söz] çiftleri; sınama da bunu kullanır.
static func lines() -> Array:
	var l := []
	# Sırası önem sırasıdır: yarım kalırsa en çok duyulanlar hazır olur.
	for q in Fragman.SHOTS:
		l.append(["necati", q.say])
	for s in NECATI:
		l.append(["necati", s])
	for k in Data.SELLERS.size():
		var v := Sesli.voice_of(City.LOOKS[k])
		l.append([v, Data.SELLERS[k].line])
		for s in SELL + (SELL_GOOD if Data.SELLERS[k].honest >= 0.5 else SELL_BAD):
			l.append([v, s])
	for b in Data.BUYERS:
		var v := Sesli.voice_of(b.look, true)
		l.append([v, b.line])
		l.append([v, b.bye])
	for v in Sesli.BUY_VOICES:
		for s in BUY + Visit.FINE + Visit.SAY.values():
			l.append([v, s])
	for s in SEREF:
		l.append(["seref", s])
	l.append(["bekir", "Hoş geldin usta! Ne lazımsa rafta var."])
	l.append(["kemal", "Selam usta, hayırlı işler. Araba kaç para?"])
	for s in ZULEYHA:
		l.append(["zuleyha", s])
	for s in NAZAR:
		l.append(["nazar", s])
	for s in ELIF + BANK + Social.ROAD_TALK:
		l.append(["elif", s])
	var rx := RegEx.create_from_string("tip\\(\"[a-z_0-9]+\", \"Necati Usta\", \"((?:[^\"\\\\]|\\\\.)*)\"")
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			for m in rx.search_all(FileAccess.get_file_as_string("res://scripts/" + f)):
				for p in m.get_string(1).c_unescape().split("\n\n"):
					l.append(["necati", p])
	for v in ["kemal", "mert", "haydar", "nurten", "ece", "riza", "elif", "zuleyha", "nazar"]:
		for s in STREET:
			l.append([v, s])
	for k in Satici.LINES:
		for s in Satici.LINES[k]:
			for v in ["riza", "cengiz", "mert", "nurten", "haydar", "bekir"]:
				l.append([v, s])
	for k in Yayla.LINES:
		for s in Yayla.LINES[k]:
			l.append(["riza", s])
	for s in Zincir.SAY:
		l.append(["seref", s])
	for s in Yayla.STUCK + [Yayla.THANKS]:
		for v in ["kemal", "mert"]:
			l.append([v, s])
	for q in Zirve.STEPS:
		if q.voice != "":
			l.append([Sesli.voice_of(q.voice), q.text])
	for s in Zirve.SAY:
		l.append(["haydar", s])
	for s in Yayla.STUCK + [Zirve.THANKS]:
		for v in ["nurten", "mert"]:
			l.append([v, s])
	for q in Bonds.TALKS:
		l.append(["elif", q[0]])
		for a in q[1]:
			l.append(["elif", a[2]])
	for q in Bonds.CHATS:
		l.append(["zuleyha", q[0]])
		for a in q[1]:
			l.append(["zuleyha", a[2]])
	for k in Aile.SAY:
		for s in Aile.SAY[k]:
			l.append(["elif", s])
	for q in Aile.HOME_TALKS:
		l.append(["elif", q[0]])
		for a in q[1]:
			l.append(["elif", a[2]])
	for s in [Aile.EVET, "Çayın tam istediğin gibi, tavşan kanı.", "Bak, sana gülüyor!"]:
		l.append(["elif", s])
	l.append(["mert", Aile.EVET])
	l.append(["ece", Aile.EVET])
	for q in Aile.NIKAH:
		l.append([Sesli.voice_of(q[0]), q[1]])
	l.append(["bekir", Aile.KARAR])
	for q in Aile.TAKI:
		l.append([q[0], q[1]])
	for s in Aile.KID + Aile.KID_PLAY + Aile.KID_GARAGE + Aile.KID_HI + Aile.KID_THANKS:
		l.append(["cocuk", s])
	# Kadın oyuncuya söylenenler: değişen sözler ve sevgilisi Emre'nin bütün sözleri.
	for q in l.duplicate():
		var s := Soz.turn(q[1])
		if q[0] == "elif":
			if not q[1] in BANK:
				l.append(["emre", s])
		elif s != q[1]:
			l.append([q[0], s])
	return l

func _ready() -> void:
	for q in lines():
		add(q[0], q[1])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(out.values()))
	var n := 0
	for q in out.values():
		n += q.text.length()
	print("söz: ", out.size(), " harf: ", n, " tahmini dakika: ", roundi(n * 0.066 / 60))
	get_tree().quit()
