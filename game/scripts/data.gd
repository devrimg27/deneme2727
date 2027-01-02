class_name Data
## Oyunun sabit verileri. Bütün isimler kurgusaldır, gerçek marka kullanma.

const MODELS := {
	"cekirge": {"name": "Çekirge 1.2", "base": 190000, "level": 1, "years": [1974, 1988], "hp": 45, "kg": 760, "drive": "R", "voice": "hava", "tone": 0.94},
	"fistik": {"name": "Fıstık 1.0", "base": 300000, "level": 2, "years": [2004, 2014], "hp": 65, "kg": 900, "drive": "F", "voice": "i3", "tone": 1.1},
	"poyraz": {"name": "Poyraz 1.4", "base": 330000, "level": 3, "years": [1995, 2004], "hp": 75, "kg": 950, "drive": "F", "voice": "i4", "tone": 1.04},
	"yoruk": {"name": "Yörük 2.5", "base": 420000, "level": 5, "years": [1978, 1988], "hp": 105, "kg": 1450, "drive": "R", "voice": "i4eski", "tone": 0.86},
	"ruzgar": {"name": "Rüzgâr 1.6", "base": 480000, "level": 7, "years": [2006, 2016], "hp": 110, "kg": 1200, "drive": "F", "voice": "i4", "tone": 0.97},
	"yayla": {"name": "Yayla SW", "base": 560000, "level": 9, "years": [2000, 2012], "hp": 125, "kg": 1450, "drive": "F", "voice": "i4", "tone": 0.91},
	"karayel": {"name": "Karayel 1.8", "base": 620000, "level": 11, "years": [2000, 2012], "hp": 130, "kg": 1400, "drive": "F", "voice": "i4", "tone": 1.12},
	"keci": {"name": "Keçi 4x4", "base": 700000, "level": 13, "years": [1996, 2010], "hp": 120, "kg": 1550, "drive": "R", "four": true, "voice": "i4", "tone": 0.84},
	"bozkir": {"name": "Bozkır Kamyonet", "base": 780000, "level": 14, "years": [2004, 2016], "hp": 240, "kg": 2100, "drive": "R", "voice": "v8", "tone": 0.9},
	"firtina": {"name": "Fırtına GT", "base": 950000, "level": 16, "years": [1979, 1985], "hp": 145, "kg": 1250, "drive": "R", "voice": "i4eski", "tone": 1.12},
	"atmaca": {"name": "Atmaca Turbo", "base": 1050000, "level": 19, "years": [1986, 1994], "hp": 205, "kg": 1350, "drive": "R", "voice": "i4t", "tone": 0.93},
	"lodos": {"name": "Lodos RS", "base": 1200000, "level": 22, "years": [2009, 2016], "hp": 200, "kg": 1300, "drive": "F", "voice": "i4t", "tone": 1.07},
	"kafile": {"name": "Kafile 8+1", "base": 1350000, "level": 24, "years": [2005, 2016], "hp": 140, "kg": 1800, "drive": "F", "voice": "dizel", "tone": 1.04},
	"minibus": {"name": "Kafile Minibüs 16+1", "base": 1480000, "level": 25, "years": [2006, 2017], "hp": 150, "kg": 2400, "drive": "R", "voice": "dizel", "tone": 0.94},
	"doruk": {"name": "Doruk Cip", "base": 1650000, "level": 26, "years": [2007, 2017], "hp": 260, "kg": 2250, "drive": "R", "four": true, "voice": "v8", "tone": 0.96},
	"kervan": {"name": "Kervan Kasa", "base": 1900000, "level": 27, "years": [2004, 2014], "hp": 150, "kg": 3500, "drive": "R", "voice": "dizel", "tone": 0.84},
	"akbaba": {"name": "Akbaba Pist", "base": 2300000, "level": 28, "years": [1990, 1998], "hp": 340, "kg": 1280, "drive": "R", "voice": "i6", "tone": 1.06},
	"makam": {"name": "Karayel Makam", "base": 2900000, "level": 29, "years": [2010, 2018], "hp": 320, "kg": 1950, "drive": "R", "voice": "v6", "tone": 0.9},
	"kasirga": {"name": "Kasırga X", "base": 4500000, "level": 31, "years": [1996, 2004], "hp": 480, "kg": 1250, "drive": "R", "voice": "v10", "tone": 1.0},
	"serce": {"name": "Serçem 1.2", "base": 210000, "level": 1, "years": [1984, 1994], "hp": 60, "kg": 890, "drive": "R", "voice": "i4eski", "tone": 1.06, "pack": "efsane", "about": "Yetmişlerin yuvarlak farlı, krom tamponlu mahalle arabası."},
	"toros": {"name": "Toras 1.4", "base": 260000, "level": 1, "years": [1989, 2000], "hp": 70, "kg": 920, "drive": "F", "voice": "i4eski", "tone": 0.98, "pack": "efsane", "about": "Köy yolunun da şehrin de emektarı."},
	"sahin": {"name": "Şahan 1.6", "base": 290000, "level": 1, "years": [1988, 2002], "hp": 83, "kg": 1010, "drive": "R", "voice": "i4eski", "tone": 0.92, "pack": "efsane", "about": "Kutu gibi, arkadan itişli, modifiyenin kralı."},
	"yirtici": {"name": "Yırtıcı 4x4", "base": 2600000, "level": 1, "years": [2019, 2023], "hp": 210, "kg": 2350, "drive": "R", "four": true, "voice": "dizel", "tone": 1.0, "pack": "arazi", "about": "Geniş çamurluklu, dev lastikli arazi pikabı."},
	"simsek": {"name": "Şimşek Konsept", "base": 7800000, "level": 35, "years": [2018, 2024], "hp": 510, "kg": 1380, "drive": "R", "voice": "v8", "tone": 1.16},
	# Çok nadir arazi arabaları (nadide): sıradan ilana, mezada, hurdaya düşmez. Yaban'ı Dede verir, Kartalkaya özel mezatta çıkar, Zirve kazanılır.
	"yaban": {"name": "Yaban 4.2", "base": 2200000, "level": 18, "years": [1985, 1990], "hp": 165, "kg": 2050, "drive": "R", "four": true, "voice": "i6", "tone": 0.82, "nadide": "dede"},
	"kartalkaya": {"name": "Kartalkaya V8", "base": 5500000, "level": 27, "years": [2018, 2024], "hp": 430, "kg": 2500, "drive": "R", "four": true, "voice": "v8", "tone": 0.88, "nadide": "mezat"},
	"zirve": {"name": "Zirve Keşif", "base": 9000000, "level": 34, "years": [2022, 2025], "hp": 380, "kg": 2850, "drive": "R", "four": true, "voice": "dizel", "tone": 0.9, "nadide": "zirve"},
}

## Sıradan yoldan alınıp satılan model mi? Paketle gelenler ve nadide arazi arabaları değildir.
static func common(k: String) -> bool:
	return not MODELS[k].has("pack") and not MODELS[k].has("nadide")

## loss: temiz değere göre değer kaybı. fix: tamir bedeli oranı (-1: tamir edilemez).
## spot: hangi kontrolde çıkar ("" = gözle görülür). game: elle yapılan iş.
## Ön tamponu gövde renginde ayrı parça olan modeller: çıkma tampon başka renk gelebilir.
const SOLID_NOSE := ["fistik", "ruzgar", "yayla", "karayel", "keci", "bozkir", "firtina", "atmaca", "kafile", "minibus", "doruk", "akbaba", "makam", "kasirga", "simsek", "yaban", "kartalkaya", "zirve"] # tamponu ve farı gövdeyle bir
const PAINTED_NOSE := ["poyraz", "lodos"]

const DEFECTS := {
	"dirt": {"name": "Çok kirli", "loss": 0.03, "fix": 0.0, "spot": "", "p": 0.75, "game": "wash"},
	"fog": {"name": "Farlar sararmış", "loss": 0.035, "fix": 0.018, "spot": "", "p": 0.55, "game": "polish"},
	"rims": {"name": "Jantlar mat", "loss": 0.03, "fix": 0.015, "spot": "", "p": 0.4, "game": "rims"},
	"dent": {"name": "Kaporta ezik", "loss": 0.06, "fix": 0.03, "spot": "", "p": 0.0},
	"lamp": {"name": "Far kırık", "loss": 0.05, "fix": 0.035, "spot": "", "p": 0.2, "job": "lamp", "yard": true},
	"bumper": {"name": "Tampon sökük", "loss": 0.06, "fix": 0.04, "spot": "", "p": 0.2, "job": "bumper", "yard": true},
	# Kazada kopan, kırılan parçalar ("yard": aynı modelin hurdasından çıkarılabilir). Kendiliğinden hiçbir arabada çıkmaz.
	"bumper_off": {"name": "Ön tampon koptu", "loss": 0.09, "fix": 0.065, "spot": "", "p": 0.0, "job": "bumper", "yard": true},
	"cam": {"name": "Ön cam kırık", "loss": 0.05, "fix": 0.03, "spot": "", "p": 0.0, "yard": true},
	"radiator": {"name": "Radyatör delik", "loss": 0.08, "fix": 0.045, "spot": "engine", "p": 0.0, "yard": true},
	"olu": {"name": "Motor çalışmıyor", "loss": 0.16, "fix": 0.085, "spot": "engine", "p": 0.0, "yard": true},
	"takas": {"name": "Motor değişimi", "loss": 0.0, "fix": 0.06, "spot": "", "p": 0.0}, # kusur değil, ustaya verilen iş (Hurda.swap)
	"renk": {"name": "Tampon rengi tutmuyor", "loss": 0.02, "fix": 0.012, "spot": "", "p": 0.0},
	"rust": {"name": "Marşpiyeller çürük", "loss": 0.09, "fix": 0.052, "spot": "", "p": 0.25},
	"oil": {"name": "Motor yağ yakıyor", "loss": 0.18, "fix": 0.11, "spot": "exhaust", "p": 0.22, "job": "engine"},
	"gasket": {"name": "Conta yanık", "loss": 0.20, "fix": 0.122, "spot": "engine", "p": 0.16, "job": "engine"},
	"brakes": {"name": "Balatalar bitik", "loss": 0.05, "fix": 0.027, "spot": "wheels", "p": 0.35, "job": "wheel"},
	"tires": {"name": "Lastikler kabak", "loss": 0.06, "fix": 0.037, "spot": "wheels", "p": 0.35, "job": "wheel"},
	"gearbox": {"name": "Şanzıman vuruyor", "loss": 0.15, "fix": 0.098, "spot": "seat", "p": 0.18},
	"electric": {"name": "Beyin arıza veriyor", "loss": 0.08, "fix": 0.042, "spot": "obd", "p": 0.28},
	"km": {"name": "Kilometre düşürülmüş", "loss": 0.12, "fix": -1.0, "spot": "obd", "p": 0.2},
	"hood": {"name": "Kaput boyalı", "loss": 0.05, "fix": -1.0, "spot": "hood", "p": 0.3},
	"door": {"name": "Kapı değişen", "loss": 0.07, "fix": -1.0, "spot": "door", "p": 0.25},
	"chassis": {"name": "Şase düzeltilmiş", "loss": 0.22, "fix": -1.0, "spot": "under", "p": 0.1},
	"heavy": {"name": "Ağır hasar kayıtlı", "loss": 0.16, "fix": -1.0, "spot": "vin", "p": 0.07},
	"taxi": {"name": "Taksi çıkması", "loss": 0.1, "fix": -1.0, "spot": "vin", "p": 0.09},
	"sahte": {"name": "Nadir değil, taklit", "loss": 0.31, "fix": -1.0, "spot": "vin", "p": 0.0},
	"lien": {"name": "Üstünde haciz var", "loss": 0.1, "fix": 0.05, "spot": "vin", "p": 0.08},
}

## Ücretli şasi sorguları. finds: kayıtta çıkabilen kusurlar.
const QUERIES := {
	"hasar": {"name": "Hasar kaydı", "about": "Kazalar, değişen parça, ağır hasar", "cost": 750, "finds": ["door", "chassis", "hood", "heavy"]},
	"km": {"name": "Kilometre geçmişi", "about": "Muayene ve servis kayıtları", "cost": 500, "finds": ["km"]},
	"haciz": {"name": "Haciz, rehin, borç", "about": "Satışa engel bir şey var mı", "cost": 300, "finds": ["lien"]},
	"sahip": {"name": "Sahip ve kullanım", "about": "Kaç el değişti, taksi miydi, özel seri mi", "cost": 400, "finds": ["taxi", "sahte"]},
}
const QUERY_ALL := 1250

## Satıcıya atılabilecek mesajlar.
const ASKS := {
	"var": "Merhaba, araç duruyor mu?",
	"kusur": "Hatası, boyası, değişeni var mı?",
	"son": "Son ne olur?",
	"foto": "Motorun ve göstergenin fotoğrafını atar mısın?",
	"sasi": "Şasi numarasını atar mısın?",
	"konum": "Gelip bakayım, konum atar mısın?",
}

## Özelleştirme. cost: aracın temiz fiyatına oranla her kademe. power: toplam güç artışı. tool: garajda takmak için gereken.
const TUNES := {
	"ecu": {"name": "Motor beyni yazılımı", "steps": ["Sokak yazılımı", "Yarış yazılımı"], "cost": [0.03, 0.05], "power": [0.05, 0.08], "turbo": [0.14, 0.22], "level": [6, 13], "tool": "obd",
		"ozel": {"name": "Usta yazılımı", "about": "Her silindire ayrı ayar. Turbolu motorda asıl farkı yapar", "worth": 0.06, "power": 0.12, "turbo": 0.3}},
	"turbo": {"name": "Turbo", "steps": ["T25 küçük turbo", "GT35 büyük turbo"], "cost": [0.08, 0.13], "power": [0.2, 0.4], "level": [9, 20], "tool": "usta",
		"ozel": {"name": "Kartal çift turbo", "about": "Beklemeden basar, ıslığı uzaktan duyulur", "worth": 0.08, "power": 0.6}},
	"susp": {"name": "Süspansiyon", "steps": ["Spor yay", "Basık coilover"], "cost": [0.02, 0.035], "level": [6, 10], "tool": "kriko",
		"ozel": {"name": "Pist amortisörü", "about": "Virajda yatmaz, direksiyonu bıçak gibi", "worth": 0.04}},
	"tires": {"name": "Lastik", "steps": ["Spor lastik", "Yarış lastiği"], "cost": [0.02, 0.03], "level": [6, 12], "tool": "kriko",
		"ozel": {"name": "Sakız lastik", "about": "Asfalta yapışır, kalkışta patinaj çekmez", "worth": 0.04}},
	"brakes": {"name": "Fren", "steps": ["Delikli disk", "Dört piston kaliper"], "cost": [0.02, 0.03], "level": [6, 12], "tool": "kriko",
		"ozel": {"name": "Karbon seramik fren", "about": "En kısa duruş, ısınınca gevşemez", "worth": 0.04}},
	"film": {"name": "Cam filmi", "steps": ["Koyu film"], "cost": [0.008], "level": [6], "tool": ""},
}

## "pack" yazan parçalar gerçek parayla alınan paketlerden gelir (Store.ITEMS). Paketi olan her birini ilk seferinde bedava, sonraki arabalarına oyun parasıyla takar (Game.pays);
## worth: arabanın değerini bu oranda artırır. Araba satılınca parça onunla gider, paket oyuncuda kalır: sonraki arabaya yenisi takılır.
## turbo: yazılım turbolu motordan çok güç çıkarır, atmosferik motordan az (TUNES.ecu.turbo). kg: motorun ağırlığı.
## Takılabilen motorlar. size: motor bölmesi en az bu kadar geniş olmalı (bay()), voice: sesi.
const ENGINES := {
	"i3t": {"name": "1.0 Turbo", "about": "Üç silindir, hafif ve az yakar", "hp": 110, "kg": 100, "turbo": true, "price": 48000, "level": 6, "size": 1, "voice": "i3"},
	"i4": {"name": "1.6 16V", "about": "Sıralı dört silindir, devir sever", "hp": 140, "kg": 125, "price": 72000, "level": 7, "size": 1, "voice": "i4"},
	"tdi": {"name": "2.0 Turbo Dizel", "about": "Dört silindir dizel, alttan çeker", "hp": 170, "kg": 165, "turbo": true, "price": 95000, "level": 10, "size": 2, "voice": "dizel"},
	"i4t": {"name": "2.0 Turbo", "about": "Dört silindir, turbosu ıslık çalar", "hp": 230, "kg": 150, "turbo": true, "price": 150000, "level": 12, "size": 1, "voice": "i4t"},
	"i5t": {"name": "2.5 Turbo beş silindir", "about": "Kendine has hırıltısı var", "hp": 300, "kg": 185, "turbo": true, "price": 240000, "level": 17, "size": 2, "voice": "i5"},
	"v6": {"name": "3.5 V6", "about": "Altı silindir V, dengeli ve tok", "hp": 330, "kg": 170, "price": 300000, "level": 18, "size": 2, "voice": "v6"},
	"i6t": {"name": "3.0 Çift turbo sıralı altı", "about": "Pürüzsüz, üst devirde kaçar", "hp": 420, "kg": 210, "turbo": true, "price": 430000, "level": 21, "size": 3, "voice": "i6"},
	"v8": {"name": "5.0 V8", "about": "Sekiz silindir V, gürül gürül", "hp": 480, "kg": 215, "price": 560000, "level": 23, "size": 2, "voice": "v8"},
	"v8k": {"name": "6.2 V8 Kompresör", "about": "Kompresörlü canavar", "hp": 660, "kg": 250, "turbo": true, "price": 890000, "level": 28, "size": 3, "voice": "v8"},
	"v10": {"name": "5.2 V10", "about": "On silindir, yarış sesi", "hp": 620, "kg": 230, "price": 980000, "level": 30, "size": 3, "voice": "v10"},
	"v12": {"name": "6.5 V12", "about": "On iki silindir, en tepedeki", "hp": 780, "kg": 270, "price": 1650000, "level": 33, "size": 3, "voice": "v12"},
	"fisek": {"name": "Fişek 1.8 Çift Turbo", "about": "Küçük ama deli: ıslık çalar, devire doymaz", "hp": 420, "kg": 150, "turbo": true, "price": 0, "level": 1, "size": 1, "voice": "fisek", "pack": "motor", "worth": 0.18},
	"boga": {"name": "Boğa 6.8 V8 Kompresör", "about": "Kompresörü vınlar, asfaltı titretir", "hp": 760, "kg": 265, "turbo": true, "price": 0, "level": 1, "size": 1, "voice": "boga", "pack": "motor", "worth": 0.26},
	"anka": {"name": "Anka 7.0 V12 Çift Turbo", "about": "Oyundaki en güçlü motor", "hp": 1000, "kg": 310, "turbo": true, "price": 0, "level": 1, "size": 1, "voice": "anka", "pack": "motor", "worth": 0.35},
}

## Egzozlar. loud: ses farkı dB, cut: boğukluk (Hz), drive: hırıltı, body: gövde tınısı (Hz), pop: gaz kesince patlama.
const EXHAUSTS := {
	"stok": {"name": "Orijinal", "about": "Sessiz, boğuk", "cost": 0.0, "power": 0.0, "level": 1, "loud": -5.0, "cut": 1100, "drive": 0.0, "body": 140, "pop": 0.0},
	"spor": {"name": "Spor", "about": "Tok ve temiz", "cost": 0.02, "power": 0.02, "level": 6, "loud": -1.5, "cut": 2600, "drive": 0.08, "body": 170, "pop": 0.15},
	"varex": {"name": "Varex kumandalı", "about": "Gaza basınca açılır, yavaşken susar", "cost": 0.035, "power": 0.03, "level": 10, "loud": -1.0, "cut": 3400, "drive": 0.12, "body": 200, "pop": 0.3},
	"cift": {"name": "Paslanmaz çift çıkış", "about": "Kalın, davudi", "cost": 0.045, "power": 0.04, "level": 14, "loud": 0.5, "cut": 2100, "drive": 0.2, "body": 110, "pop": 0.35},
	"titan": {"name": "Titanyum yarış", "about": "İnce, metalik çığlık", "cost": 0.08, "power": 0.07, "level": 20, "loud": 1.5, "cut": 7500, "drive": 0.16, "body": 420, "pop": 0.5},
	"duz": {"name": "Düz boru", "about": "Komşular uyanır!", "cost": 0.015, "power": 0.05, "level": 12, "loud": 3.0, "cut": 5200, "drive": 0.42, "body": 240, "pop": 0.8},
	"ejderha": {"name": "Ejderha titanyum", "about": "Gazı bırakınca patlar, basınca kükrer", "cost": 0.0, "power": 0.1, "level": 1, "loud": 2.2, "cut": 6400, "drive": 0.26, "body": 150, "pop": 1.0, "pack": "yukseltme", "worth": 0.07},
}

## Oto yedek parçacıda satılan alet ve cihazlar. uses: kaç kere kullanılır (yoksa ömürlük).
const ITEMS := {
	"far_kit": {"name": "Far parlatma kiti", "about": "Sararmış farı garajda parlatırsın. 3 kullanımlık.", "price": 1800, "level": 2, "uses": 3},
	"jant_kit": {"name": "Jant parlatma kiti", "about": "Mat jantları garajda parlatırsın. 3 kullanımlık.", "price": 1500, "level": 2, "uses": 3},
	"tamir_kit": {"name": "Tamir çantası", "about": "Far, tampon, balata, lastik: parçasını al, garajda kendin tak. 3 iş görür.", "price": 3500, "level": 2, "uses": 3},
	"boyaolcer": {"name": "Boya ölçüm cihazı", "about": "Kaput ve kapı boyalı mı, satıcının yanında ölçersin.", "price": 9500, "level": 4},
	"pompa": {"name": "Yıkama pompası", "about": "Arabayı kendi garajında bedava yıkarsın.", "price": 16000, "level": 4},
	"obd": {"name": "OBD arıza cihazı", "about": "Beyin arızasını ve düşürülmüş kilometreyi bulur. Yazılım da atar.", "price": 14000, "level": 7},
	"anahtar": {"name": "Anahtar ve lokma takımı", "about": "Far, tampon ve ufak tefek işleri garajda kendin yaparsın.", "price": 24000, "level": 8},
	"kriko": {"name": "Hidrolik kriko", "about": "Teker, balata, lastik, süspansiyon. Anahtar takımı da lazım.", "price": 15000, "level": 8},
	"tabanca": {"name": "Boya tabancası ve kompresör", "about": "Garajda boya ve sticker. İşçilik cebinde kalır.", "price": 48000, "level": 13},
}
## İş -> garajda gereken aletler.
const TOOLS := {"wheel": ["anahtar", "kriko"], "lamp": ["anahtar"], "bumper": ["anahtar"], "engine": ["usta"]}
## Tamir çantasının yettiği işler. Motor ve şanzıman yalnız ustanın işidir.
const KIT_JOBS := ["wheel", "lamp", "bumper"]
## Kontrol noktası -> gereken cihaz.
const NEEDS := {"hood": "boyaolcer", "door": "boyaolcer", "obd": "obd"}

## Açılış saatleri (dakika). Yazmayan yer hep açıktır.
const HOURS := {"parts": [510, 1140], "bank": [540, 1020], "mechanic": [480, 1080], "expert": [540, 1080], "scrap": [600, 960], "depot": [720, 1080], "race": [1200, 1500], "kuafor": [540, 1200], "kafe": [510, 1320], "seller": [480, 1320]}
const PLACE_LEVEL := {"bank": 3, "expert": 5, "scrap": 2, "depot": 10, "race": 6, "gallery": 15}
const PLACES := {"parts": "Oto Yedek Parça", "bank": "Banka", "mechanic": "Necati Usta Tamirhane", "expert": "Oto Ekspertiz", "scrap": "Hurdacı Şeref", "depot": "Depo Mezadı", "race": "Yarış", "gallery": "Oto Galeri", "cami": "Mahalle Camii", "kilise": "Mahalle Kilisesi", "kuafor": "Nazar Bayan Kuaförü", "kafe": "Züleyha Sare Kafe"}
const DAYS := ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"]
const RACE_DAYS := [2, 4, 6]

const MAX_LEVEL := 35

## Garaj genişletme: her adım bir araba yeri açar.
const GARAGE := [
	{"price": 35000, "level": 4, "name": "Yan bölmeyi boşalt"}, {"price": 90000, "level": 8, "name": "Arka duvarı yık"}, {"price": 220000, "level": 12, "name": "Yan dükkânı kat"},
	{"price": 480000, "level": 17, "name": "İkinci yan dükkânı kat"}, {"price": 950000, "level": 22, "name": "Bütün binayı al"}]
## Galeri: arabayı satış elemanı satar. slots: camekândaki yer, wage: Selim'in aylık maaşı.
const GALLERY := [
	{"price": 1500000, "level": 15, "slots": 4, "wage": 90000, "name": "Galeriyi satın al"}, {"price": 1800000, "level": 20, "slots": 6, "wage": 150000, "name": "Salonu genişlet"}, {"price": 3000000, "level": 26, "slots": 8, "wage": 240000, "name": "Bütün salonu aç"}]
## Alıcı yorumları: yıldıza göre. %s arabanın adı.
const REVIEWS := {
	5: ["%s tertemiz çıktı, ne dediyse o. Gözüm kapalı tavsiye ederim.", "Dürüst esnaf. Kusurunu saklamadı, fiyatı da makuldü.", "%s aldım, ustaya gösterdim, \"iyi almışsın\" dedi. Sağ olsun.", "İkinci arabamı da buradan alırım. Söz verdi, tuttu."],
	4: ["%s güzel araba, küçük eksikleri vardı, onları da baştan söyledi.", "Memnunum, pazarlıkta biraz zorladı ama sözünün eri.", "Alışveriş temizdi. %s yolda bırakmadı."],
	3: ["%s idare eder. Masrafı biraz çıktı.", "Eh işte. Fiyat biraz yüksekti, araba fena değil.", "Kötü değil ama beklediğim kadar da iyi değildi."],
	2: ["%s aldım, sonradan masraf çıktı. Bilmiyordum dedi, parasını ödedi neyse ki.", "Arabanın kusurunu sonradan öğrendim. Zararımı karşıladı ama canım sıkıldı."],
	1: ["%s için hatasız dedi, kusurlu çıktı! Sakın güvenmeyin.", "Kusurunu bile bile sakladı. Tazminatını aldım ama bir daha asla.", "Yüzüme bakıp tertemiz dedi. %s aldığıma pişmanım."],
	"dindar": ["Ehli Müslüman adam, hakkı hukuku bilir. %s dediği gibi çıktı.", "Namazında niyazında, sözüne güvenilir bir usta. Allah razı olsun.", "Kul hakkından korkan esnaf kalmadı derdim, varmış. %s için teşekkürler."],
	"ayip": ["Camide ön safta görüyoruz, arabada kusur saklıyor. Yakışmadı.", "Namaz kılan adam %s için yalan söyler mi? Çok üzüldüm."],
	"inancli": ["İnancı sağlam, sözü doğru insan. %s dediği gibi çıktı.", "Pazar günleri kilisede görürüz, elinden haram geçmez. Sağ olsun.", "Kalbi temiz esnaf kalmadı derdim, varmış. %s için teşekkürler."],
	"yazik": ["Kilisede mum yakıyor, arabada kusur saklıyor. Yakışmadı.", "Kilisede dua eden insan %s için yalan söyler mi? Çok üzüldüm."]}
## Camiye düzenli gidince mahallenin sana bakışı: saygı eşiği, kimden, ne der.
const RESPECT := [
	[15, "Bakkal Hüseyin", "Usta, seni camide görür olduk. Allah kabul etsin."],
	[40, "Emekli Rıza Bey", "Evladım, mahallede güzel konuşuyorlar senin için. Böyle devam et."],
	[75, "Cami cemaati", "Herkes aynı şeyi söylüyor: ehli Müslüman, işinin ehli adam. Arabaya bakacak olanı sana yolluyoruz."]]
## Aynısı kiliseye düzenli gidince.
const RESPECT2 := [
	[15, "Bakkal Hüseyin", "Usta, seni kilisede görür olduk. Allah kabul etsin."],
	[40, "Emekli Rıza Bey", "Evladım, mahallede güzel konuşuyorlar senin için. Böyle devam et."],
	[75, "Kilise cemaati", "Herkes aynı şeyi söylüyor: inancı sağlam, sözü doğru insan. Arabaya bakacak olanı sana yolluyoruz."]]
## Seviye yolunda arabalar ve aletler dışında açılanlar (arabalar, motorlar, egzozlar kendi listelerinden eklenir).
const UNLOCKS := {
	2: ["Hurdacı Şeref: çıkma parça"], 3: ["Banka: kredi çekebilirsin"], 4: ["Garajını genişletebilirsin"], 5: ["Oto ekspertiz"], 6: ["Hurdacıda pert arabalar", "Modifiye parçaları", "İki renkli boya", "Gece yarışları: eğlencesine"],
	7: ["Renkli plaka", "Araç dövmesi"], 8: ["Garajında tamir", "Yarış şeridi"], 9: ["Bahisli yarış"], 10: ["Amerikan depo mezadı"], 11: ["Yarış numarası"],
	13: ["Kendi elinle boya", "Sedefli ve metalik boya"], 15: ["Ruhsatına yarış", "Kendi galerini aç"], 20: ["Krom boya"], 25: ["Özel yazılı plaka"], 
	32: ["Candy boya"], 34: ["Altın krom boya"],
}
const RANKS := [[1, "Çırak"], [4, "Kalfa"], [8, "Usta"], [12, "Al satçı"], [16, "Galerici"], [21, "Büyük galerici"], [26, "Oto kralı"], [31, "Efsane"], [35, "Al Sat Ustası"]]

## Sticker desenleri: models/sticker/<id>.png. İki renk boyar.
const SKINS := {
	"yok": {"name": "Düz renk", "cost": 0.0, "level": 1},
	"ikiton": {"name": "Çift renk", "cost": 0.012, "level": 8, "eski": true},
	"serit": {"name": "Yarış şeridi", "cost": 0.012, "level": 8},
	"dama": {"name": "Damalı", "cost": 0.015, "level": 8, "eski": true},
	"alev": {"name": "Klasik alev", "cost": 0.02, "level": 9},
	"dovme": {"name": "Kıvrık bıçak", "cost": 0.022, "level": 10, "eski": true},
	"yaris": {"name": "Yarış takımı", "cost": 0.025, "level": 12},
	"simsek": {"name": "Yıldırım", "cost": 0.022, "level": 14, "eski": true},
	"kamuflaj": {"name": "Kamuflaj", "cost": 0.02, "level": 16},
	"cini": {"name": "İznik çini", "cost": 0.03, "level": 18, "eski": true},
	"neon": {"name": "Neon şehir", "cost": 0.03, "level": 21, "eski": true},
	"kaplan": {"name": "Kaplan", "cost": 0.03, "level": 26, "eski": true},
	"ejder": {"name": "Ejder pulu", "cost": 0.035, "level": 26, "eski": true},
	"ebru": {"name": "Ebru", "cost": 0.02, "level": 1, "pack": "koleksiyon"},
	"kilim": {"name": "Kilim", "cost": 0.02, "level": 1, "pack": "koleksiyon"},
	"yildizli": {"name": "Yıldızlı gece", "cost": 0.02, "level": 1, "pack": "koleksiyon"},
}
## Boya cinsi. kind: paint.gdshader içindeki sıra.
const FINISHES := {
	"parlak": {"name": "Parlak", "cost": 0.0, "level": 1, "kind": 0},
	"saten": {"name": "Saten", "cost": 0.004, "level": 6, "kind": 1},
	"mat": {"name": "Mat", "cost": 0.004, "level": 6, "kind": 1},
	"metalik": {"name": "Metalik", "cost": 0.006, "level": 13, "kind": 2},
	"inci": {"name": "Sedefli", "cost": 0.012, "level": 13, "kind": 3},
	"krom": {"name": "Krom", "cost": 0.025, "level": 20, "kind": 4},
	"galaksi": {"name": "Candy", "cost": 0.03, "level": 32, "kind": 5},
	"altin": {"name": "Altın krom", "cost": 0.04, "level": 34, "kind": 6},
	"bukalemun": {"name": "Bukalemun", "cost": 0.02, "level": 1, "kind": 7, "pack": "koleksiyon"},
	"lav": {"name": "Karbon fiber", "cost": 0.02, "level": 1, "kind": 8, "pack": "vitrin"},
	"elmas": {"name": "Kristal pullu", "cost": 0.02, "level": 1, "kind": 9, "pack": "vitrin"},
}
## Plaka renkleri: [zemin, yazı]
const PLATES := {
	"stok": {"name": "Beyaz", "bg": "f2f2ee", "fg": "16181a"}, "siyah": {"name": "Siyah", "bg": "17181a", "fg": "f5f5f0"}, "sari": {"name": "Sarı", "bg": "f6c21c", "fg": "17181a"},
	"mavi": {"name": "Mavi", "bg": "1f4fb8", "fg": "ffffff"}, "kirmizi": {"name": "Kırmızı", "bg": "c02a20", "fg": "ffffff"}, "yesil": {"name": "Yeşil", "bg": "1f7a45", "fg": "ffffff"},
	"pembe": {"name": "Pembe", "bg": "ff6fb0", "fg": "3a0d24"}, "turkuaz": {"name": "Turkuaz", "bg": "17c3c9", "fg": "08282a"}, "mor": {"name": "Mor", "bg": "5b2a9c", "fg": "ffe14d"}, "altin": {"name": "Altın", "bg": "d6a431", "fg": "2a1c05"},
	"nazar": {"name": "Nazar", "bg": "0b3f9e", "fg": "8fe3ff", "pack": "koleksiyon"}, "gece": {"name": "Gece", "bg": "120b2e", "fg": "ff5ad1", "pack": "koleksiyon"},
}
const PLATE_COST := 3500
const PLATE_TEXT := 18000

## Gece yarışçıları.
const RACERS := [
	{"name": "Gazcı Volkan", "look": "y5", "line": "O teneke mi beni geçecek?"}, {"name": "Turbo Selin", "look": "y3", "line": "Egzozumu yakından görürsün."},
	{"name": "Nitro Kerem", "look": "y4", "line": "Işık yanınca sesimi duyarsın."}, {"name": "Drift Aslı", "look": "y2", "line": "Düz yolda da fena değilimdir."},
	{"name": "Baba Yavuz", "look": "y7", "line": "Ben bu yolda doğdum evlat."}, {"name": "Kaptan Cem", "look": "y8", "line": "Dikiz aynasından el sallarım."},
	{"name": "Roket Deniz", "look": "y9", "line": "Kaybedince ağlamak yok."}, {"name": "Usta Hakan", "look": "y10", "line": "Motoru ben topladım, konuşturayım."},
]
const RACES := {
	"fun": {"name": "Eğlencesine", "about": "Kaybeden bir şey kaybetmez. Kazanana küçük harçlık.", "level": 6},
	"bet": {"name": "Bahsine", "about": "İki taraf da ortaya aynı parayı koyar. Kazanan alır.", "level": 9},
	"pink": {"name": "Ruhsatına", "about": "Kazanan iki arabanın da sahibi olur! Pert kayıtlı araba giremez.", "level": 15},
}

## Jant takımları. from: tekerleği alınan model.
const RIMS := {
	"stok": {"name": "Orijinal", "from": "", "cost": 0.0},
	"yildiz": {"name": "Yıldız", "from": "yildiz", "cost": 0.025},
	"klasik": {"name": "Klasik tel", "from": "klasik", "cost": 0.03},
	"turbin": {"name": "Türbin", "from": "turbin", "cost": 0.045},
	"pist": {"name": "Pist", "from": "pist", "cost": 0.07},
	"kral": {"name": "Kral altın", "from": "kral", "cost": 0.0, "pack": "vitrin", "worth": 0.08},
	"neon": {"name": "Neon ışıklı", "from": "neon", "cost": 0.0, "pack": "vitrin", "worth": 0.06, "glow": 0.75},
	"elmas": {"name": "Elmas kesim", "from": "elmas", "cost": 0.0, "pack": "vitrin", "worth": 0.07},
}

## Duruş: gövde yerden y metre yükselir ya da alçalır. stiff: yolda sertlik farkı.
const RIDES := {
	"yer": {"name": "Yere yapışık", "about": "Hava yastıklı, çamurluk lastiğe iner", "y": -0.075, "cost": 0.05, "stiff": 0.25},
	"basik": {"name": "Basık", "about": "Bir parmak boşluk kalır, sokakta en çok sevilen", "y": -0.042, "cost": 0.025, "stiff": 0.12},
	"stok": {"name": "Fabrika yüksekliği", "about": "Geldiği gibi", "y": 0.0, "cost": 0.0, "stiff": 0.0},
	"hava": {"name": "Havalı süspansiyon", "about": "Düğmeye basınca iner, basınca kalkar. Yolda giderken bile!", "y": 0.0, "cost": 0.08, "stiff": 0.05, "pack": "govde"},
	"yuksek": {"name": "Yükseltilmiş", "about": "Tümsek ve bozuk yol dert olmaz", "y": 0.075, "cost": 0.03, "stiff": -0.08},
	"arazi": {"name": "Arazi yüksekliği", "about": "Off-road takımı, herkese yukarıdan bakarsın", "y": 0.15, "cost": 0.06, "stiff": -0.16},
}
## Havalı süspansiyonun üç konumu (car.air): düğme yazısı, gövde yüksekliği, sertlik farkı.
const AIR := [["Yere indir", -0.085, 0.2], ["Yol yüksekliği", 0.0, 0.05], ["Kaldır", 0.095, -0.1]]

## Modifiye parçaları: her biri ayrı takılıp sökülür. cost: araba fiyatına oranı. cash: oyun parasıyla da alınır, ötekiler "govde" paketinden
## (paket arabalarında arabanın kendi paketinden) çıkar (ilk takılışı bedava, Game.pays).
## clash: birlikte durmayan parça (yenisi takılınca eskisi iner). Hangi modele hangisinin olduğu CarMeta.M[model].kit içindedir.
const KITS := {
	"on": {"name": "Spor ön tampon", "about": "Büyük ızgaralı, dudaklı özel tampon", "cost": 0.04, "level": 1, "clash": "dudak"},
	"dudak": {"name": "Ön dudak", "about": "Tamponun altına inen spoyler", "cost": 0.015, "level": 6, "cash": true, "clash": "on"},
	"yan": {"name": "Yan marşpiyel", "about": "Kapıların altında, arabayı alçak gösterir", "cost": 0.02, "level": 1},
	"arka": {"name": "Spor arka tampon", "about": "Difüzörlü, çift egzoz çıkışlı", "cost": 0.035, "level": 1},
	"difuzor": {"name": "Arka difüzör", "about": "Kanatçıklı alt parça, çift krom uç", "cost": 0.02, "level": 1},
	"kanat": {"name": "Arka kanat", "about": "Arkaya duruş veren spoyler", "cost": 0.02, "level": 1},
	"sis": {"name": "Sarı sis farı", "about": "Eski usul sarı cam", "cost": 0.008, "level": 6, "cash": true},
	"panjur": {"name": "Arka cam panjuru", "about": "Doksanların modası", "cost": 0.012, "level": 1},
	"kas": {"name": "Far kaşı", "about": "Arabaya kızgın bakış verir", "cost": 0.006, "level": 1},
	"hava": {"name": "Kaput hava girişi", "about": "Kaputun üstünde kepçe", "cost": 0.015, "level": 1},
	"isik": {"name": "Tavan ışık barı", "about": "Tavanda boydan boya ledli bar", "cost": 0.012, "level": 1},
	"koruma": {"name": "Ön koruma demiri", "about": "Kalın boru, önden heybet verir", "cost": 0.015, "level": 1},
	"snorkel": {"name": "Şnorkel", "about": "Derin sudan geçen hava borusu", "cost": 0.008, "level": 1},
	"paca": {"name": "Çamur paçalığı", "about": "Dört tekerin arkasında", "cost": 0.004, "level": 1},
	"kapak": {"name": "Kasa kapağı", "about": "Kasayı kilitli kapatır", "cost": 0.012, "level": 1},
}

## Araba paketleriyle garaja gelen hazır modifiyeli arabalar.
const GIFTS := {
	"sahin": {"year": 1998, "km": 61000, "color": "Yarış kırmızısı", "kit": ["on", "yan", "arka", "kanat", "sis", "kas"], "ride": "hava", "tread": "genis", "rim": "klasik", "exhaust": "cift", "plate": "34 SHN 88"},
	"toros": {"year": 1996, "km": 74000, "color": "Turkuaz", "kit": ["dudak", "yan", "sis", "kanat"], "ride": "hava", "tread": "genis", "rim": "yildiz", "exhaust": "spor", "plate": "06 TRS 12"},
	"serce": {"year": 1990, "km": 58000, "color": "Limon", "kit": ["dudak", "yan", "sis", "panjur"], "ride": "hava", "tread": "genis", "rim": "klasik", "exhaust": "spor", "plate": "35 SRC 24"},
	"yirtici": {"year": 2023, "km": 9000, "color": "Turuncu", "kit": ["isik", "koruma", "snorkel", "paca"], "ride": "yuksek", "tread": "arazi", "rim": "stok", "exhaust": "cift", "plate": "61 YRT 44"},
}
## Lastik ölçüsü. r: çap, w: genişlik katı, lug: dişli arazi tabanı.
const TREADS := {
	"stok": {"name": "Fabrika ölçüsü", "about": "Geldiği gibi", "r": 1.0, "w": 1.0, "cost": 0.0, "mu": 0.0, "roll": 0.0},
	"genis": {"name": "Geniş taban", "about": "Virajda ve frende daha iyi tutunur, son hızdan biraz yer", "r": 1.02, "w": 1.32, "mu": 0.045, "roll": 0.002, "cost": 0.03},
	"dev": {"name": "Büyük çap", "about": "Heybetli durur ama dişliyi uzatır, kalkışı ağırlaştırır", "r": 1.1, "w": 1.12, "mu": 0.01, "roll": 0.002, "cost": 0.04},
	"arazi": {"name": "Dişli arazi lastiği", "about": "Çamurdan, kardan çıkar; asfaltta daha az tutunur", "r": 1.13, "w": 1.25, "mu": -0.11, "roll": 0.007, "cost": 0.05, "lug": true},
}

## Mezat rakipleri. nerve: bütçesinin ne kadarını zorlar, jump: büyük artırma huyu, late: son anda girer.
const RIVALS := [
	{"name": "Hurdacı Şeref", "nerve": 0.82, "jump": 0.1, "late": 0.1, "line": "Kilosuna bakarım ben!"},
	{"name": "Galerici Cengiz", "nerve": 0.95, "jump": 0.35, "late": 0.2, "line": "Bu bana yazılmış abi."},
	{"name": "Koleksiyoncu Aylin", "nerve": 1.04, "jump": 0.15, "late": 0.75, "line": "Ben biraz bekleyeyim."},
	{"name": "Dayı Muharrem", "nerve": 0.92, "jump": 0.75, "late": 0.0, "line": "Artır artır, para bende!"},
	{"name": "Antikacı Selma", "nerve": 0.9, "jump": 0.2, "late": 0.4, "line": "Kutularda bir şey var, eminim."},
]

const LOOT := [
	["Eski plak koleksiyonu", 9000], ["Alet takımı", 12000], ["Çalışmayan buzdolabı", 1500], ["Bakır kazanlar", 7000], ["Antika saat", 26000],
	["Bir kutu boş kaset", 300], ["Orijinal jant takımı", 18000], ["Bisiklet", 5000], ["Gazete yığını", 200], ["Kilitli kasa, içi dolu", 60000],
	["Halı ruloları", 8000], ["Eski televizyon", 900], ["Motor bloğu", 11000], ["Oyuncak araba koleksiyonu", 15000],
]

## GIZLILIK.md'nin kısası. Mağaza sayfasına uzun olanın adresi yazılır.
const PRIVACY := "Oyun adını, telefon numaranı, rehberini ya da konumunu istemez. İnsanların konuşmasını telefonunun kendi seslendirmesi okur. Kaydın telefonunda durur; Android yedeğin açıksa Google hesabına da yedeklenir.\n\nReklamlı sürümde reklamı Google AdMob gösterir ve bunun için reklam kimliği gibi cihaz bilgilerini kullanır. Satın almaları Google Play ya da App Store yürütür, kart bilgilerin bize gelmez.\n\nArkadaşına gönderdiğin yarış kodunda yalnız yazdığın ad, rastgele bir oyuncu numarası, araban ve süren vardır.\n\n\"Bize yaz\" ile gönderdiğin maili kendi mail uygulamandan sen gönderirsin; altındaki telefon modeli ve sürüm bilgisini silebilirsin."

const CREDITS := "Toras modeli: Renault 12 by malawicasa (sketchfab.com, CC-BY 4.0), değiştirildi. Çekirge, Poyraz, Yörük, Lodos ve Kervan modelleri: Daniel Zhabotinsky (sketchfab.com/DanielZhabotinsky). Fıstık, Rüzgâr, Yayla, Karayel, Bozkır, Atmaca, Kafile, Kasırga, Keçi, Doruk, Minibüs, Akbaba, Makam: \"Generic passenger car pack\", Comrade1280. Fırtına GT: \"130\", mononofu (sketchfab.com/guest248). Şimşek Konsept: \"Car Concept\", Eric Chadwick, (c) 2024 Darmstadt Graphics Group GmbH. Garaj eşyaları: \"Garage\", EugeneUA. Hepsi CC BY 4.0, değiştirilerek kullanıldı.\n\nSokak, garaj, ev ve düğün salonu dokuları, eşyaları ve gökyüzü: Poly Haven (CC0).\nEzan: \"mardin_ezan\", emrahddd. Ayak sesleri: JohnsonBrandEditing, tonu.muzic (freesound.org) ve Kenney. Kaza sesleri: squareal, magnuswaker, craigsmith (freesound.org). Çevre sesleri: Talitha5, SomeoneCool15, Froey_, shelbyshark, Gammelsmurfen778, IENBA, unfa, barkenov, Nox_Sound, Emulius, soundman9826, cobratronik, jacekksiazek (freesound.org). Hepsi CC0.\nYayla yolunun zemin, kaya, taş duvar, ahşap ve çatı fotoğrafları: Poly Haven (CC0).\nKonuşmalar: VoxCPM2 (OpenBMB, Apache-2.0) ile üretildi; sesler gerçek kişilere ait değildir.\nCamideki yazılar: Amiri yazı tipi, SIL OFL.\nİnsanlar ve hareketleri: Microsoft Rocketbox, Copyright (c) Microsoft Corporation, MIT lisansı. Telefon ve harita simgeleri: Fluent Emoji, Copyright (c) Microsoft Corporation, MIT lisansı. Araç dövmeleri: game-icons.net çizerleri (Lorc, Delapouite ve ötekiler), CC BY 3.0, birleştirildi.\nSürüş modeli: Marco Monster ve spacejack/carphysics2d çalışmaları temel alındı.\nYazı tipi: Baloo 2, SIL OFL.\nReklam eklentisi: Poing Studios, MIT. Satın alma eklentisi: Godot Foundation, MIT.\nMotor: Godot."

const SPOTS := {
	"engine": {"name": "Yağ çubuğu", "ok": "Yağ temiz, rengi yerinde.", "bad": "Yağ kapağında süt gibi köpük var!"},
	"exhaust": {"name": "Çalıştır", "ok": "Motor saat gibi, duman yok.", "bad": "Egzozdan mavi duman çıkıyor!"},
	"hood": {"name": "Kaput boyası", "ok": "Ölçüm 110 mikron. Orijinal.", "bad": "Ölçüm 340 mikron. Bu kaput boyalı!"},
	"door": {"name": "Kapı boyası", "ok": "Ölçüm 105 mikron. Orijinal.", "bad": "Menteşe cıvataları oynamış, kapı değişen!"},
	"wheels": {"name": "Tekerlekler", "ok": "Lastik ve balatalar iyi durumda.", "bad": "Burada masraf var!"},
	"under": {"name": "Aracın altı", "ok": "Şase düzgün, kaynak izi yok.", "bad": "Şasede kaynak ve çekiç izi var!"},
	"obd": {"name": "Arıza cihazı", "ok": "Kayıtlı arıza yok, kilometre tutuyor.", "bad": "Cihaz bir şey buldu!"},
	"vin": {"name": "Şasi no", "ok": "", "bad": ""},
	"seat": {"name": "Vites", "ok": "Vitesler yağ gibi geçiyor.", "bad": "İkiye geçerken vuruntu yapıyor!"},
}

const COLORS := {
	"Kiremit": "9a3427", "Beyaz": "d3d1ca", "Gece mavisi": "1c3550", "Hardal": "bd8526",
	"Çam yeşili": "294f40", "Gümüş": "9aa5a8", "Bordo": "6e2230", "Turkuaz": "35787d",
}
## Yalnızca boyatınca olan renkler.
const PAINTS := {
	"Siyah": "0d0e10", "Yarış kırmızısı": "d1121b", "Turuncu": "f26a0f", "Limon": "e3c510", "Fıstık yeşili": "6fa82c", "Zümrüt": "00875a", "Buz mavisi": "a9c6d4", "Elektrik mavisi": "1147b8",
	"Mor": "432a78", "Fuşya": "a3164f", "Şeker pembe": "e0a0b2", "Nane": "a4cdb9", "Kum": "c9ab7c", "Kahve": "4a2c1a", "Füme": "3c4247", "Altın": "b08c44",
	"Sedef beyaz": "efede6", "Krem": "ddd0b0", "Şampanya": "ab9b80", "Beton gri": "83878a", "Kurşun gri": "4c5156", "Lacivert": "101d3a", "Gök mavisi": "4d8abf", "Petrol": "0f3d49",
	"İngiliz yeşili": "0d3022", "Zeytin": "4a4f31", "Çöl beji": "a8946c", "Bakır": "96502d", "Vişne": "430b14", "Patlıcan": "29142f",
}

const SELLERS := [
	{"name": "Emekli Rıza Bey", "honest": 0.95, "line": "Sadece camiye gidip geldim evladım, masrafı neyse söylerim."},
	{"name": "Galerici Cengiz", "honest": 0.15, "line": "Abi araba kusursuz, hastası arasın. Gereksiz arayan aramasın."},
	{"name": "Öğrenci Mert", "honest": 0.6, "line": "Okul bitti, acil satılık. Çok anlamam arabadan."},
	{"name": "Memur Nurten Hanım", "honest": 0.85, "line": "Bakımları hep zamanında yapıldı, defteri duruyor."},
	{"name": "Taksici Haydar", "honest": 0.35, "line": "Uzun yol arabası bu, daha yeni açıldı motoru."},
	{"name": "Çiftçi Bekir", "honest": 0.7, "line": "Tarlaya da gitti düğüne de. Hiç yolda koymadı."},
]

## look: insan modeli, tune: modifiyeye verdiği değer, mul: ödeme gücü, eye: gizli kusuru görme, mood: sabrı, bye: giderken dediği.
const BUYERS := [
	{"name": "Yeni ehliyetli Ece", "look": "ece", "tune": 0.6, "mul": 1.03, "eye": 0.2, "mood": 2, "line": "İlk arabam olacak, çok heyecanlıyım!", "bye": "Babama bir sorayım, sonra ararım."},
	{"name": "Baba Kemal", "look": "kemal", "tune": 0.45, "mul": 1.0, "eye": 0.45, "mood": 3, "line": "Aile için bakıyoruz, sağlam olsun yeter.", "bye": "Hanım bu fiyata kızar. Hayırlı işler."},
	{"name": "Pazarcı Sultan", "look": "sultan", "tune": 0.5, "mul": 0.97, "eye": 0.5, "mood": 3, "line": "Son ne olur? Nakit elimde.", "bye": "Pazarda domatesi bile böyle satmazlar!"},
	{"name": "Galerici Cengiz", "look": "cengiz", "tune": 0.7, "mul": 0.86, "eye": 0.9, "mood": 2, "line": "Hemen alırım ama esnaf fiyatına.", "bye": "Esnaf esnafa böyle yapmaz."},
	{"name": "Meraklı Tolga", "look": "tolga", "tune": 1.35, "mul": 1.1, "eye": 0.75, "mood": 2, "line": "Bunun temizini arıyordum, bir bakayım.", "bye": "Başka ilan var, ona bakacağım."},
	{"name": "Emekli Rıza", "look": "riza", "tune": 0.35, "mul": 0.98, "eye": 0.7, "mood": 3, "line": "Ben bu arabaları gençliğimden bilirim evlat.", "bye": "Emekli maaşı buna yetmez evlat."},
	{"name": "Doktor Nurten", "look": "nurten", "tune": 0.6, "mul": 1.08, "eye": 0.25, "mood": 2, "line": "Nöbete yetişeceğim, hızlıca bakalım.", "bye": "Vaktim yok, kusura bakmayın."},
	{"name": "Taksici Haydar", "look": "haydar", "tune": 0.4, "mul": 0.93, "eye": 0.85, "mood": 2, "line": "Direksiyonda otuz yılım geçti, beni kandıramazsın.", "bye": "Bu paraya plakasını bile almam."},
	{"name": "Usta Bekir", "look": "bekir", "tune": 0.75, "mul": 0.9, "eye": 0.95, "mood": 3, "line": "Kaputu bir aç, sesini dinleyeyim.", "bye": "Masrafını ben bilirim, olmaz."},
	{"name": "Üniversiteli Mert", "look": "mert", "tune": 1.15, "mul": 0.94, "eye": 0.3, "mood": 2, "line": "Bütçem kısıtlı ama arabaya bayıldım.", "bye": "Harçlık bu kadar abi, kaldı."},
	{"name": "Öğretmen Zeynep", "look": "y1", "tune": 0.45, "mul": 1.0, "eye": 0.4, "mood": 3, "line": "Okula gidip geleceğim, yormasın yeter.", "bye": "Biraz daha düşüneyim, teşekkürler."},
	{"name": "Gelin arabası arayan Elif", "look": "y2", "tune": 0.8, "mul": 1.07, "eye": 0.25, "mood": 2, "line": "Düğüne yetişsin istiyoruz, parlasın!", "bye": "Nişanlım istemez, hoşça kalın."},
	{"name": "Avukat Selin", "look": "y3", "tune": 0.6, "mul": 1.04, "eye": 0.65, "mood": 1, "line": "Ekspertizi ve ruhsatı görelim, net konuşalım.", "bye": "Anlaşma sağlanamadı. İyi günler."},
	{"name": "Kurye Emre", "look": "y4", "tune": 0.7, "mul": 0.95, "eye": 0.5, "mood": 2, "line": "İşe lazım, bugün almam gerek.", "bye": "Yok abi, motorla devam."},
	{"name": "Futbolcu Kaan", "look": "y5", "tune": 1.4, "mul": 1.12, "eye": 0.15, "mood": 1, "line": "Havalı olsun, gerisi önemli değil!", "bye": "Menajerim olmaz dedi."},
	{"name": "Çiftçi Osman", "look": "y6", "tune": 0.35, "mul": 0.96, "eye": 0.55, "mood": 3, "line": "Köy yolunda gider mi bu?", "bye": "Hasattan sonra bakarız."},
	{"name": "Müteahhit Selim", "look": "y7", "tune": 0.9, "mul": 1.1, "eye": 0.35, "mood": 1, "line": "Para sorun değil, zaman sorun.", "bye": "Uğraşamam bununla."},
	{"name": "Gurbetçi Yusuf", "look": "y8", "tune": 0.75, "mul": 1.06, "eye": 0.45, "mood": 2, "line": "Almanya'dan geldim, izinde kullanacağım.", "bye": "Bizim orada daha ucuz vallahi."},
	{"name": "Hemşire Derya", "look": "y9", "tune": 0.5, "mul": 0.99, "eye": 0.35, "mood": 3, "line": "Az yaksın, yolda bırakmasın.", "bye": "Bütçemi aşıyor, sağ olun."},
	{"name": "Hurdacı Şeref", "look": "y10", "tune": 0.3, "mul": 0.8, "eye": 0.95, "mood": 3, "line": "Kilosuna bakarım ben!", "bye": "O zaman hurdaya çıkınca ara beni."},
]

static func rgb(id: String) -> Color:
	return Color(String(COLORS.get(id, PAINTS.get(id, id if id.is_valid_html_color() else "888888"))))

static func money(v: float) -> String:
	var s := str(absi(roundi(v)))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(-3)
	return ("-" if v < 0 else "") + s + out + " TL"

# --- Görünüş: neon, far, cam, yazı ---
const GLOW_LEVEL := 6
## hex: ışığın rengi. cost: arabanın taban fiyatına oran.
const NEONS := {
	"yok": {"name": "Yok", "hex": "e6d9b8"}, "beyaz": {"name": "Beyaz", "hex": "f4f7ff"}, "kirmizi": {"name": "Kırmızı", "hex": "ff1d1d"}, "turuncu": {"name": "Turuncu", "hex": "ff7a10"},
	"sari": {"name": "Sarı", "hex": "ffd21a"}, "yesil": {"name": "Yeşil", "hex": "1fff4a"}, "turkuaz": {"name": "Turkuaz", "hex": "12f0e0"}, "mavi": {"name": "Mavi", "hex": "1f5cff"},
	"mor": {"name": "Mor", "hex": "8d2bff"}, "pembe": {"name": "Pembe", "hex": "ff2fa8"},
}
const NEON_MODES := {
	"sabit": {"name": "Sabit", "level": 6}, "nefes": {"name": "Nefes alan", "level": 9}, "takip": {"name": "Dönen ışık", "level": 14}, "gokkusagi": {"name": "Gökkuşağı", "level": 1, "pack": "vitrin"},
}
const BEAMS := {
	"stok": {"name": "Orijinal", "hex": "fff1d2"}, "buz": {"name": "Buz beyazı", "hex": "d9ecff"}, "sari": {"name": "Sis sarısı", "hex": "ffc21c"}, "mavi": {"name": "Mavi", "hex": "3f86ff"},
	"yesil": {"name": "Yeşil", "hex": "4dff6a"}, "mor": {"name": "Mor", "hex": "a04dff"}, "kirmizi": {"name": "Kırmızı", "hex": "ff4030"},
}
const TINTS := {
	"stok": {"name": "Orijinal", "hex": "9fb0b3"}, "duman": {"name": "Duman", "hex": "3a4144"}, "siyah": {"name": "Simsiyah", "hex": "050607"}, "mavi": {"name": "Ayna mavi", "hex": "123f8c"},
	"bronz": {"name": "Bronz", "hex": "6b3f14"}, "yesil": {"name": "Yeşil", "hex": "0f5a35"}, "mor": {"name": "Mor", "hex": "43167a"}, "ates": {"name": "Ateş", "hex": "8c1c0c"},
}
const BANNERS := ["Hatalıysam ara", "Rahmetli babama", "Kader utansın", "Nazar etme ne olur", "Sen yoluna", "Gönül arabası", "Bir usta geçti"]
const BANNER_MAX := 22

# --- Gardırop ---
const CLOTH := {"Orijinal": "7a6a58", "Siyah": "17181a", "Beyaz": "eceae4", "Gri": "7d8286", "Kırmızı": "b3201c", "Bordo": "5c1220", "Turuncu": "d9601a", "Hardal": "c99a22",
	"Yeşil": "2c6b3c", "Haki": "5a5c34", "Turkuaz": "1f8d90", "Lacivert": "1b2a52", "Mavi": "2f62b8", "Mor": "5a2f86", "Pembe": "cf6f95", "Bej": "b8a27c"}
const PATTERNS := {"duz": {"name": "Düz", "kind": 0, "cost": 0}, "cizgi": {"name": "Çizgili", "kind": 1, "cost": 1500}, "kol": {"name": "Kolları farklı", "kind": 2, "cost": 1800},
	"serit": {"name": "Göğsü şeritli", "kind": 5, "cost": 1800}, "ekose": {"name": "Ekose", "kind": 3, "cost": 2200}, "kamuflaj": {"name": "Kamuflaj", "kind": 4, "cost": 2600},
	"puantiye": {"name": "Puantiyeli", "kind": 6, "cost": 2000}, "cicek": {"name": "Çiçekli", "kind": 7, "cost": 2400}}
## Kadın karakterin giysi kalıpları ve başörtüsü bağlama şekilleri (models/insan/giysi_*.glb).
const OUTFITS := {"kadin": {"ust": {"": {"name": "Deri ceket", "cost": 0}, "tisort": {"name": "Tişört", "cost": 1500}, "vyaka": {"name": "V yaka askılı", "cost": 2000}, "askili": {"name": "Askılı bluz", "cost": 2000}, "kazak": {"name": "Kazak", "cost": 2000},
		"kapson": {"name": "Kapüşonlu", "cost": 2200}, "gomlek": {"name": "Gömlek", "cost": 2000}, "hirka": {"name": "Uzun hırka", "cost": 2500}},
	"alt": {"": {"name": "Kot ve çizme", "cost": 0}, "kot": {"name": "Açık kot", "cost": 1800}, "kumas": {"name": "Kumaş pantolon", "cost": 1800}, "salvar": {"name": "Bol yazlık", "cost": 2000}, "bermuda": {"name": "Diz üstü şort", "cost": 1800},
		"sort": {"name": "Kısa şort", "cost": 1800}, "mini": {"name": "Mini etek", "cost": 2000}, "etek": {"name": "Kalem etek", "cost": 2200}, "uzun": {"name": "Uzun etek", "cost": 2500}, "elbise": {"name": "Yazlık elbise", "cost": 4500}}},
	"ortulu": {"ust": {"": {"name": "Uzun tunik", "cost": 0}, "hirka": {"name": "Uzun hırka", "cost": 2500}, "gomlek": {"name": "Gömlek", "cost": 2000}, "kazak": {"name": "Kazak", "cost": 2000}},
		"alt": {"": {"name": "Kumaş pantolon", "cost": 0}, "kot": {"name": "Açık kot", "cost": 1800}, "salvar": {"name": "Bol pantolon", "cost": 2000}, "uzun": {"name": "Uzun etek", "cost": 2500}, "pardosu": {"name": "Pardösü", "cost": 5000}, "ferace": {"name": "Ferace", "cost": 5000}}}}
## Hazır takımlar. kim: kimde görünür, boşsa herkeste.
const SETS := [
	{"name": "Sahil elbisesi", "kim": "kadin", "on": {"kalip": "vyaka", "kalip_alt": "elbise", "ust": "Turkuaz", "desen": "cicek", "ust2": "Beyaz", "bas": "hasir"}},
	{"name": "Ada tatili", "kim": "kadin", "on": {"kalip": "vyaka", "kalip_alt": "salvar", "ust": "Beyaz", "alt": "Lacivert", "alt_desen": "cicek", "alt2": "Turuncu"}},
	{"name": "Yaz günü", "kim": "kadin", "on": {"kalip": "askili", "kalip_alt": "sort", "ust": "Pembe", "goz": "gunes"}},
	{"name": "Mini etek", "kim": "kadin", "on": {"kalip": "vyaka", "kalip_alt": "mini", "ust": "Siyah", "alt": "Kırmızı"}},
	{"name": "Siyah ferace", "kim": "ortulu", "on": {"kalip": "gomlek", "kalip_alt": "ferace", "ust": "Siyah", "esarp_tip": "turban", "esarp": "Siyah"}},
	{"name": "Pardösü", "kim": "ortulu", "on": {"kalip": "gomlek", "kalip_alt": "pardosu", "ust": "Bej", "esarp_tip": "klasik", "esarp": "Bordo", "esarp_desen": "cicek", "ust2": "Hardal"}},
	{"name": "Gömlek ve etek", "kim": "ortulu", "on": {"kalip": "gomlek", "kalip_alt": "uzun", "ust": "Beyaz", "alt": "Lacivert", "esarp_tip": "turban", "esarp": "Mavi"}},
	{"name": "Süper kahraman", "on": {"ust": "Mavi", "alt": "Mavi", "ayak": "Kırmızı", "pelerin": "kirmizi", "goz": "maske"}},
	{"name": "Cadı", "on": {"ust": "Mor", "alt": "Siyah", "ayak": "Siyah", "bas": "cadi", "bas_renk": "Siyah", "pelerin": "siyah"}, "ek": {"kadin": {"kalip": "kazak", "kalip_alt": "uzun"}}},
	{"name": "Korsan", "on": {"ust": "Beyaz", "desen": "cizgi", "ust2": "Kırmızı", "alt": "Siyah", "bas": "korsan", "bas_renk": "Siyah", "goz": "bant"}, "ek": {"kadin": {"kalip": "gomlek", "kalip_alt": "bermuda"}}},
	{"name": "Kral / kraliçe", "on": {"ust": "Bordo", "bas": "tac", "pelerin": "mor"}, "ek": {"kadin": {"kalip": "kazak", "kalip_alt": "uzun", "alt": "Bordo"}}},
	{"name": "Kedi", "on": {"ust": "Siyah", "alt": "Siyah", "ayak": "Siyah", "bas": "kedi", "bas_renk": "Siyah"}, "ek": {"kadin": {"kalip": "kapson", "kalip_alt": "kumas"}}}]
const CAPES := {"yok": {"name": "Pelerinsiz", "cost": 0}, "kirmizi": {"name": "Kırmızı pelerin", "cost": 6000, "renk": "Kırmızı"}, "siyah": {"name": "Siyah pelerin", "cost": 6000, "renk": "Siyah"}, "mor": {"name": "Mor pelerin", "cost": 8000, "renk": "Mor"}}
const SCARVES := {"sal": {"name": "Omuz şalı", "cost": 0}, "turban": {"name": "Boyundan sarma", "cost": 1500}, "klasik": {"name": "Çene altı düğüm", "cost": 1500}}
const HATS := {"yok": {"name": "Başı açık", "cost": 0}, "sapka": {"name": "Siperli şapka", "cost": 2500}, "ters": {"name": "Ters şapka", "cost": 2500}, "bere": {"name": "Bere", "cost": 2000},
	"kasket": {"name": "Kasket", "cost": 3500}, "fotr": {"name": "Fötr", "cost": 9000, "level": 12}, "hasir": {"name": "Hasır şapka", "cost": 2500}, "kedi": {"name": "Kedi kulağı", "cost": 2500},
	"cadi": {"name": "Cadı şapkası", "cost": 5000}, "korsan": {"name": "Korsan şapkası", "cost": 6000}, "tac": {"name": "Taç", "cost": 15000}}
const GLASSES := {"yok": {"name": "Gözlüksüz", "cost": 0}, "gunes": {"name": "Güneş gözlüğü", "cost": 3000}, "damla": {"name": "Damla gözlük", "cost": 4500}, "numara": {"name": "Numaralı", "cost": 2000}, "altin": {"name": "Altın çerçeve", "cost": 25000, "level": 18},
	"maske": {"name": "Kahraman maskesi", "cost": 3000}, "bant": {"name": "Korsan bandı", "cost": 1500}}
const WARDROBE := {"ust": 1500, "ust2": 0, "alt": 1800, "ayak": 2500, "bas_renk": 0, "esarp": 1200}
const BACK_PRINT := 4000

# --- Tabela ---
const SIGN_COLORS := {"stok": {"name": "Orijinal", "hex": "b8a88a"}, "gece": {"name": "Gece", "hex": "14181b"}, "kirmizi": {"name": "Kırmızı", "hex": "b9291f"}, "lacivert": {"name": "Lacivert", "hex": "14264f"}, "petrol": {"name": "Petrol", "hex": "12343b"},
	"yesil": {"name": "Yeşil", "hex": "17552f"}, "mor": {"name": "Mor", "hex": "46207a"}, "turuncu": {"name": "Turuncu", "hex": "d9601a"}, "sari": {"name": "Sarı", "hex": "f5b81c"}, "krem": {"name": "Krem", "hex": "f3e7cb"}}
const SIGN_INKS := {"stok": {"name": "Orijinal", "hex": "b8a88a"}, "beyaz": {"name": "Beyaz", "hex": "ffffff"}, "sari": {"name": "Sarı", "hex": "ffc93c"}, "kirmizi": {"name": "Kırmızı", "hex": "ff3b30"}, "turkuaz": {"name": "Turkuaz", "hex": "35e0e8"},
	"mavi": {"name": "Mavi", "hex": "4a8dff"}, "yesil": {"name": "Yeşil", "hex": "4dff7a"}, "pembe": {"name": "Pembe", "hex": "ff5ab0"}, "siyah": {"name": "Siyah", "hex": "17181a"}}
const SIGN_COST := {"zemin": 6000, "yazi": 4000, "neon": 15000, "slogan": 5000}
const NEON_SIGN_LEVEL := 9
const SLOGAN_MAX := 26
const SLOGANS := ["Alım Satım Takas", "Temiz araç, dürüst usta", "Her marka alınır", "Tamir ve modifiye", "Güvenin adresi"]

# --- Usta kartı ---
const CARDS := {"petrol": {"name": "Petrol", "a": "0d2b33", "b": "1f5a63", "hi": "f5b81c"}, "gece": {"name": "Gece", "a": "0b0d14", "b": "2a2f45", "hi": "7fd4ff"}, "ates": {"name": "Ateş", "a": "2a0805", "b": "a8301a", "hi": "ffc93c"},
	"orman": {"name": "Orman", "a": "0b2415", "b": "2b6b3e", "hi": "e9f2c4"}, "mor": {"name": "Mor", "a": "1a0b33", "b": "5b2a9c", "hi": "ff8ad8"}, "altin": {"name": "Altın", "a": "3a2604", "b": "b8862a", "hi": "fff3c4", "level": 20}}
