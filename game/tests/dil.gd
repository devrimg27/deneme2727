extends Node
## İngilizce: birleşik yazılar, kalıplar, ekler ve büyük harfler doğru çevriliyor mu; Türkçeye dönünce hiçbir şey değişmiyor mu.
var bad := 0

func expect(src: String, want: String) -> void:
	var got := Dil.c(src)
	if got != want:
		bad += 1
		print("HATA  ", src, "\n      çıktı: ", got, "\n      beklenen: ", want)

func _ready() -> void:
	expect("Ayarlar", "Ayarlar")
	Dil.use("en")
	var t0 := Time.get_ticks_usec()
	expect("Ayarlar", "Settings")
	expect("AYARLAR", "SETTINGS")
	expect("Garaj dolu.", "The garage is full.")
	expect("Ödülün: " + "3 gün vaktin var", "Your reward: you have 3 days")
	expect("%s %s, %d°\nSeviye %d, %s" % ["Salı", "14:30", 12, 7, "Usta"], "Tuesday 14:30, 12°\nLevel 7, Master")
	expect("%s yakalandı!" % "x", "x yakalandı!")
	expect("Kaporanı alıp kaçan %s yakalandı! %s geri geldi." % ["Onur K.", "5.000 TL"], "Onur K., who ran off with your deposit, was caught! 5,000 TL came back.")
	expect("%s, %s karşılığında %s aldı.\n\n%s" % ["Fırtına GT", "250.000 TL", "Meraklı Tolga", "Kârın: 12.000 TL"], "Curious Tolga bought the Fırtına GT for 250,000 TL.\n\nYour profit: 12,000 TL")
	expect("%s sohbet et" % Soz.ek("Elif", "le"), "Chat with Elif")
	expect("▲ %%%d aranıyor" % 12, "▲ 12% in demand")
	expect("balatalar bitik", "worn brake pads")
	expect("fren balatası", "brake pads")
	expect("Motor yağı ve Lastikler", "Engine oil and Tires")
	expect("“Dürüst yazmışsın, sağ ol. Son ne olur? Ben 170.000 TL veririm.”", "“You wrote it honestly, thank you. What's your lowest? I'll give 170,000 TL.”")
	expect("Anahtar ve lokma takımı senin oldu!", "Wrench and socket set is yours!")
	expect("Sağlam: Motor +21.400 TL, Şanzıman +12.200 TL, Elektrik ve farlar +6.100 TL", "Good: Engine +21,400 TL, Transmission +12,200 TL, Electrics and lights +6,100 TL")
	expect("100'den duruş 86 → 72 m, fren ısınınca 86 → 72 m, virajda tutuş +%20, 0-100 0.9 sn kısalır", "Stopping from 100: 86 → 72 m, with hot brakes 86 → 72 m, cornering grip +20%, 0-100 shorter by 0.9 s")
	expect("Üyelik: %d gün kaldı, %s" % [1, "x"], "Membership: 1 day left, x")
	expect("Üyelik: %d gün kaldı, %s" % [21, "x"], "Membership: 21 days left, x")
	expect("Fırtına GT arabana uyar. Parça bagajına konur. Rengi bordo, seninkine uymaz; sonra boyatırsın.", "Fits your Fırtına GT. The part goes in the trunk. It's burgundy, it doesn't match yours; you can have it painted later.")
	expect("mor neon, “Hatalıysam ara”", "purple neon, “Call if I drive badly”")
	expect("PAZARTESİ", "MONDAY")
	expect("Virajda tutuş -%2", "Cornering grip -2%")
	expect("“1.084.000 TL olsun, daha çıkmam.”", "“Let's say 1,084,000 TL, that's my limit.”")
	expect("• Kaç Eder? uygulaması: Başlangıç paketi", "• PriceCheck app: Starter plan")
	expect("Bugün 12:30 hazır", "Ready today 12:30")
	expect("Arabanın değeri +6.000 TL", "Car value +6,000 TL")
	expect("Teklif %s arttı" % "4.000 TL", "The offer went up by 4,000 TL")
	expect("130.000 TL", "130,000 TL")
	expect("-5.000", "-5,000")
	expect("4,3", "4.3")
	expect("0.56.0", "0.56.0")
	expect("1.2", "1.2")
	print("süre ms ", (Time.get_ticks_usec() - t0) / 1000.0)
	# Motorun kendisi de aynı karşılığı veriyor mu; düğmenin kodda görünen yazısı Türkçe kalıyor mu?
	if tr("Ayarlar") != "Settings":
		bad += 1
		print("HATA  motor çevirmiyor: ", tr("Ayarlar"))
	# Kalıptaki her yer tutucunun İngilizcesinde karşılığı var mı?
	var ask := RegEx.create_from_string("%[0-9.]*[sdf]")
	var any := RegEx.create_from_string("%\\{\\d\\}|%[0-9.]*[sdf]")
	for k: String in Dil._all:
		if ask.search_all(k.replace("%%", "")).size() != any.search_all(Dil._all[k].replace("%%", "")).size():
			bad += 1
			print("HATA  yer tutucu: ", k)
	Dil.use("tr")
	expect("Ayarlar", "Ayarlar")
	if tr("Ayarlar") != "Ayarlar":
		bad += 1
		print("HATA  Türkçeye dönmedi")
	print("dil: hata " + str(bad) if bad else "dil: TAMAM")
	get_tree().quit(1 if bad else 0)
