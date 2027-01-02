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
	expect("Kaporanı alıp kaçan %s yakalandı! %s geri geldi." % ["Onur K.", "5.000 TL"], "Onur K., who ran off with your deposit, was caught! 5.000 TL came back.")
	expect("%s, %s karşılığında %s aldı.\n\n%s" % ["Meraklı Tolga", "250.000 TL", "Fırtına GT", "Kârın: 12.000 TL"], "Curious Tolga bought the Fırtına GT for 250.000 TL.\n\nYour profit: 12.000 TL")
	expect("%s sohbet et" % Soz.ek("Elif", "le"), "Chat with Elif")
	expect("▲ %%%d aranıyor" % 12, "▲ 12% in demand")
	expect("balatalar bitik", "worn brake pads")
	expect("fren balatası", "brake pads")
	expect("Motor yağı ve Lastikler", "Engine oil and Tires")
	expect("Teklif %s arttı" % "4.000 TL", "The offer went up by 4.000 TL")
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
