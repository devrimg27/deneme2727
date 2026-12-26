class_name Data
## Oyunun sabit verileri. Bütün isimler kurgusaldır, gerçek marka kullanma.

const MODELS := {
	"cekirge": {"name": "Çekirge 1.2", "base": 190000, "level": 1, "years": [1974, 1988], "hp": 45, "kg": 760, "drive": "R"},
	"fistik": {"name": "Fıstık 1.0", "base": 300000, "level": 1, "years": [2004, 2014], "hp": 65, "kg": 900, "drive": "F"},
	"poyraz": {"name": "Poyraz 1.4", "base": 330000, "level": 1, "years": [1995, 2004], "hp": 75, "kg": 950, "drive": "F"},
	"yoruk": {"name": "Yörük 2.5", "base": 420000, "level": 1, "years": [1978, 1988], "hp": 105, "kg": 1450, "drive": "R"},
	"ruzgar": {"name": "Rüzgâr 1.6", "base": 480000, "level": 1, "years": [2006, 2016], "hp": 110, "kg": 1200, "drive": "F"},
	"yayla": {"name": "Yayla SW", "base": 560000, "level": 2, "years": [2000, 2012], "hp": 125, "kg": 1450, "drive": "F"},
	"karayel": {"name": "Karayel 1.8", "base": 620000, "level": 2, "years": [2000, 2012], "hp": 130, "kg": 1400, "drive": "F"},
	"bozkir": {"name": "Bozkır Kamyonet", "base": 780000, "level": 2, "years": [2004, 2016], "hp": 240, "kg": 2100, "drive": "R"},
	"firtina": {"name": "Fırtına GT", "base": 950000, "level": 2, "years": [1979, 1985], "hp": 145, "kg": 1250, "drive": "R"},
	"atmaca": {"name": "Atmaca Turbo", "base": 1050000, "level": 3, "years": [1986, 1994], "hp": 205, "kg": 1350, "drive": "R"},
	"lodos": {"name": "Lodos RS", "base": 1200000, "level": 3, "years": [2009, 2016], "hp": 200, "kg": 1300, "drive": "F"},
	"kafile": {"name": "Kafile 8+1", "base": 1350000, "level": 3, "years": [2005, 2016], "hp": 140, "kg": 1800, "drive": "F"},
	"kervan": {"name": "Kervan Kasa", "base": 1900000, "level": 4, "years": [2004, 2014], "hp": 150, "kg": 3500, "drive": "R"},
	"kasirga": {"name": "Kasırga X", "base": 4500000, "level": 5, "years": [1996, 2004], "hp": 480, "kg": 1250, "drive": "R"},
}

## loss: temiz değere göre değer kaybı. fix: tamir bedeli oranı (-1: tamir edilemez).
## spot: hangi kontrolde çıkar ("" = gözle görülür). game: elle yapılan iş.
const DEFECTS := {
	"dirt": {"name": "Çok kirli", "loss": 0.05, "fix": 0.0, "spot": "", "p": 0.75, "game": "wash"},
	"fog": {"name": "Farlar sararmış", "loss": 0.05, "fix": 0.0, "spot": "", "p": 0.55, "game": "polish"},
	"dent": {"name": "Kaporta ezik", "loss": 0.06, "fix": 0.03, "spot": "", "p": 0.0},
	"lamp": {"name": "Far kırık", "loss": 0.05, "fix": 0.035, "spot": "", "p": 0.2, "job": "lamp"},
	"bumper": {"name": "Tampon sökük", "loss": 0.06, "fix": 0.04, "spot": "", "p": 0.2, "job": "bumper"},
	"rust": {"name": "Marşpiyeller çürük", "loss": 0.09, "fix": 0.04, "spot": "", "p": 0.25},
	"oil": {"name": "Motor yağ yakıyor", "loss": 0.18, "fix": 0.09, "spot": "exhaust", "p": 0.22, "job": "engine"},
	"gasket": {"name": "Conta yanık", "loss": 0.20, "fix": 0.10, "spot": "engine", "p": 0.16, "job": "engine"},
	"brakes": {"name": "Balatalar bitik", "loss": 0.05, "fix": 0.02, "spot": "wheels", "p": 0.35, "job": "wheel"},
	"tires": {"name": "Lastikler kabak", "loss": 0.06, "fix": 0.03, "spot": "wheels", "p": 0.35, "job": "wheel"},
	"gearbox": {"name": "Şanzıman vuruyor", "loss": 0.15, "fix": 0.08, "spot": "seat", "p": 0.18},
	"electric": {"name": "Beyin arıza veriyor", "loss": 0.08, "fix": 0.03, "spot": "obd", "p": 0.28},
	"km": {"name": "Kilometre düşürülmüş", "loss": 0.12, "fix": -1.0, "spot": "obd", "p": 0.2},
	"hood": {"name": "Kaput boyalı", "loss": 0.05, "fix": -1.0, "spot": "hood", "p": 0.3},
	"door": {"name": "Kapı değişen", "loss": 0.07, "fix": -1.0, "spot": "door", "p": 0.25},
	"chassis": {"name": "Şase düzeltilmiş", "loss": 0.22, "fix": -1.0, "spot": "under", "p": 0.1},
	"heavy": {"name": "Ağır hasar kayıtlı", "loss": 0.16, "fix": -1.0, "spot": "vin", "p": 0.07},
	"taxi": {"name": "Taksi çıkması", "loss": 0.1, "fix": -1.0, "spot": "vin", "p": 0.09},
	"lien": {"name": "Üstünde haciz var", "loss": 0.1, "fix": 0.05, "spot": "vin", "p": 0.08},
}

## Ücretli şasi sorguları. finds: kayıtta çıkabilen kusurlar.
const QUERIES := {
	"hasar": {"name": "Hasar kaydı", "about": "Kazalar, değişen parça, ağır hasar", "cost": 750, "finds": ["door", "chassis", "hood", "heavy"]},
	"km": {"name": "Kilometre geçmişi", "about": "Muayene ve servis kayıtları", "cost": 500, "finds": ["km"]},
	"haciz": {"name": "Haciz, rehin, borç", "about": "Satışa engel bir şey var mı", "cost": 300, "finds": ["lien"]},
	"sahip": {"name": "Sahip ve kullanım", "about": "Kaç el değişti, taksi miydi", "cost": 400, "finds": ["taxi"]},
}
const QUERY_ALL := 1250

## Satıcıya atılabilecek mesajlar.
const ASKS := {
	"var": "Merhaba, araç duruyor mu?",
	"kusur": "Hatası, boyası, değişeni var mı?",
	"son": "Son ne olur?",
	"sasi": "Şasi numarasını atar mısın?",
	"konum": "Gelip bakayım, konum atar mısın?",
}

## Özelleştirme. cost: aracın temiz fiyatına oranla her kademe. power: toplam güç artışı.
const TUNES := {
	"engine": {"name": "Motor", "steps": ["Yazılım", "Kam mili ve piston", "Yarış motoru"], "cost": [0.05, 0.09, 0.15], "power": [0.12, 0.3, 0.55]},
	"turbo": {"name": "Turbo", "steps": ["Küçük turbo", "Büyük turbo"], "cost": [0.08, 0.13], "power": [0.2, 0.4]},
	"exhaust": {"name": "Egzoz", "steps": ["Spor egzoz", "Çift çıkış yarış egzozu"], "cost": [0.02, 0.035], "power": [0.04, 0.09]},
	"susp": {"name": "Süspansiyon", "steps": ["Spor yay", "Basık coilover"], "cost": [0.02, 0.035]},
	"tires": {"name": "Lastik", "steps": ["Spor lastik", "Yarış lastiği"], "cost": [0.02, 0.03]},
	"brakes": {"name": "Fren", "steps": ["Delikli disk", "Dört piston kaliper"], "cost": [0.02, 0.03]},
	"film": {"name": "Cam filmi", "steps": ["Koyu film"], "cost": [0.008]},
}

## Jant takımları. from: tekerleği alınan model.
const RIMS := {
	"stok": {"name": "Orijinal", "from": "", "cost": 0.0},
	"yildiz": {"name": "Yıldız", "from": "poyraz", "cost": 0.025},
	"klasik": {"name": "Klasik tel", "from": "yoruk", "cost": 0.03},
	"turbin": {"name": "Türbin", "from": "lodos", "cost": 0.045},
	"pist": {"name": "Pist", "from": "kasirga", "cost": 0.07},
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

const CREDITS := "Çekirge, Poyraz, Yörük, Lodos ve Kervan modelleri: Daniel Zhabotinsky (sketchfab.com/DanielZhabotinsky). Fıstık, Rüzgâr, Yayla, Karayel, Bozkır, Atmaca, Kafile, Kasırga: \"Generic passenger car pack\", Comrade1280. Fırtına GT: \"130\", mononofu (sketchfab.com/guest248). Garaj eşyaları: \"Garage\", EugeneUA. Hepsi CC BY 4.0, değiştirilerek kullanıldı.\n\nSokak dokuları, eşyaları ve gökyüzü: Poly Haven (CC0).\nİnsanlar ve hareketleri: Microsoft Rocketbox, Copyright (c) Microsoft Corporation, MIT lisansı.\nSürüş modeli: Marco Monster ve spacejack/carphysics2d çalışmaları temel alındı.\nYazı tipi: Baloo 2, SIL OFL.\nMotor: Godot."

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
	"Kiremit": "b5402e", "Beyaz": "e9e6dc", "Gece mavisi": "24476b", "Hardal": "d99a1e",
	"Çam yeşili": "2f6650", "Gümüş": "9aa5a8", "Bordo": "6e2230", "Turkuaz": "2b8f95",
}

const SELLERS := [
	{"name": "Emekli Rıza Bey", "honest": 0.95, "line": "Sadece camiye gidip geldim evladım, masrafı neyse söylerim."},
	{"name": "Galerici Cengiz", "honest": 0.15, "line": "Abi araba kusursuz, hastası arasın. Gereksiz arayan aramasın."},
	{"name": "Öğrenci Mert", "honest": 0.6, "line": "Okul bitti, acil satılık. Çok anlamam arabadan."},
	{"name": "Memur Nurten Hanım", "honest": 0.85, "line": "Bakımları hep zamanında yapıldı, defteri duruyor."},
	{"name": "Taksici Haydar", "honest": 0.35, "line": "Uzun yol arabası bu, daha yeni açıldı motoru."},
	{"name": "Çiftçi Bekir", "honest": 0.7, "line": "Tarlaya da gitti düğüne de. Hiç yolda koymadı."},
]

const BUYERS := [
	{"name": "Yeni ehliyetli Ece", "tune": 0.6, "mul": 1.03, "eye": 0.2, "line": "İlk arabam olacak, çok heyecanlıyım!"},
	{"name": "Baba Kemal", "tune": 0.45, "mul": 1.0, "eye": 0.45, "line": "Aile için bakıyoruz, sağlam olsun yeter."},
	{"name": "Pazarcı Sultan", "tune": 0.5, "mul": 0.97, "eye": 0.5, "line": "Son ne olur? Nakit elimde."},
	{"name": "Galerici Cengiz", "tune": 0.7, "mul": 0.86, "eye": 0.9, "line": "Hemen alırım ama esnaf fiyatına."},
	{"name": "Meraklı Tolga", "tune": 1.35, "mul": 1.1, "eye": 0.75, "line": "Bunun temizini arıyordum, bir bakayım."},
]

static func money(v: float) -> String:
	var s := str(absi(roundi(v)))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(-3)
	return ("-" if v < 0 else "") + s + out + " TL"
