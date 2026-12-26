class_name Data
## Oyunun sabit verileri. Bütün isimler kurgusaldır, gerçek marka kullanma.

const MODELS := {
	"poyraz": {"name": "Poyraz 1.4", "kind": "hatch", "base": 330000, "level": 1},
	"yoruk": {"name": "Yörük 1.6", "kind": "sedan", "base": 420000, "level": 1},
	"bozkir": {"name": "Bozkır Kamyonet", "kind": "pickup", "base": 780000, "level": 2},
	"firtina": {"name": "Fırtına GT", "kind": "coupe", "base": 950000, "level": 2, "years": [1979, 1985],
		"scene": "res://models/firtina.glb"},
}

## loss: temiz değere göre değer kaybı. fix: tamir bedeli oranı (-1: tamir edilemez).
## spot: hangi kontrolde çıkar ("" = gözle görülür). game: elle yapılan iş.
const DEFECTS := {
	"dirt": {"name": "Çok kirli", "loss": 0.05, "fix": 0.0, "spot": "", "p": 0.75, "game": "wash"},
	"fog": {"name": "Farlar sararmış", "loss": 0.05, "fix": 0.0, "spot": "", "p": 0.55, "game": "polish"},
	"rust": {"name": "Marşpiyeller çürük", "loss": 0.09, "fix": 0.04, "spot": "", "p": 0.25},
	"oil": {"name": "Motor yağ yakıyor", "loss": 0.18, "fix": 0.09, "spot": "exhaust", "p": 0.22},
	"gasket": {"name": "Conta yanık", "loss": 0.20, "fix": 0.10, "spot": "engine", "p": 0.16},
	"brakes": {"name": "Balatalar bitik", "loss": 0.05, "fix": 0.02, "spot": "wheels", "p": 0.35},
	"tires": {"name": "Lastikler kabak", "loss": 0.06, "fix": 0.03, "spot": "wheels", "p": 0.35},
	"gearbox": {"name": "Şanzıman vuruyor", "loss": 0.15, "fix": 0.08, "spot": "seat", "p": 0.18},
	"electric": {"name": "Beyin arıza veriyor", "loss": 0.08, "fix": 0.03, "spot": "obd", "p": 0.28},
	"km": {"name": "Kilometre düşürülmüş", "loss": 0.12, "fix": -1.0, "spot": "obd", "p": 0.2},
	"hood": {"name": "Kaput boyalı", "loss": 0.05, "fix": -1.0, "spot": "hood", "p": 0.3},
	"door": {"name": "Kapı değişen", "loss": 0.07, "fix": -1.0, "spot": "door", "p": 0.25},
	"chassis": {"name": "Şase düzeltilmiş", "loss": 0.22, "fix": -1.0, "spot": "under", "p": 0.1},
}

const CREDITS := "Fırtına GT modeli: \"130\", mononofu (sketchfab.com/guest248), CC BY 4.0, değiştirilerek kullanıldı.\nYazı tipi: Baloo 2, SIL OFL.\nMotor: Godot."

const SPOTS := {
	"engine": {"name": "Yağ çubuğu", "ok": "Yağ temiz, rengi yerinde.", "bad": "Yağ kapağında süt gibi köpük var!"},
	"exhaust": {"name": "Çalıştır", "ok": "Motor saat gibi, duman yok.", "bad": "Egzozdan mavi duman çıkıyor!"},
	"hood": {"name": "Kaput boyası", "ok": "Ölçüm 110 mikron. Orijinal.", "bad": "Ölçüm 340 mikron. Bu kaput boyalı!"},
	"door": {"name": "Kapı boyası", "ok": "Ölçüm 105 mikron. Orijinal.", "bad": "Menteşe cıvataları oynamış, kapı değişen!"},
	"wheels": {"name": "Tekerlekler", "ok": "Lastik ve balatalar iyi durumda.", "bad": "Burada masraf var!"},
	"under": {"name": "Aracın altı", "ok": "Şase düzgün, kaynak izi yok.", "bad": "Şasede kaynak ve çekiç izi var!"},
	"obd": {"name": "Arıza cihazı", "ok": "Kayıtlı arıza yok, kilometre tutuyor.", "bad": "Cihaz bir şey buldu!"},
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
	{"name": "Yeni ehliyetli Ece", "mul": 1.03, "eye": 0.2, "line": "İlk arabam olacak, çok heyecanlıyım!"},
	{"name": "Baba Kemal", "mul": 1.0, "eye": 0.45, "line": "Aile için bakıyoruz, sağlam olsun yeter."},
	{"name": "Pazarcı Sultan", "mul": 0.97, "eye": 0.5, "line": "Son ne olur? Nakit elimde."},
	{"name": "Galerici Cengiz", "mul": 0.86, "eye": 0.9, "line": "Hemen alırım ama esnaf fiyatına."},
	{"name": "Meraklı Tolga", "mul": 1.1, "eye": 0.75, "line": "Bunun temizini arıyordum, bir bakayım."},
]

static func money(v: float) -> String:
	var s := str(absi(roundi(v)))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(-3)
	return ("-" if v < 0 else "") + s + out + " TL"
