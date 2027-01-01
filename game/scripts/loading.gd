class_name Loading
extends Control
## Açılış ve yüklenme perdesi: büyük görsel, altında ilerleme ve ipucu.

const ART := ["zirve", "hurda", "galeri", "gece", "yol"]
const TIPS := [
	"Emekli ile memur çoğu zaman doğruyu söyler. “Kusursuz” diyen galericiye iki kere bak.",
	"Bulduğun kusuru satıcının yüzüne söyle, her biri fiyatı düşürür.",
	"Çok düşük teklif verirsen satıcı küser, arabayı kaçırırsın.",
	"Bagaja bakmayı unutma, bazen içinde bir şey kalır.",
	"Her masraf geri dönmez. Tamir fiyatını, kusurun değere etkisiyle karşılaştır.",
	"Kilometresi düşürülmüş arabayı şasi sorgusu yakalar.",
	"Beyaz duman conta, mavi duman yağ demektir. Pazarlıkta işine yarar.",
	"Yıkanmış araba daha çabuk satılır, hem de daha iyi fiyata.",
	"Dürüst satarsan yıldızın artar. Yıldızın arttıkça alıcı sana daha çok güvenir.",
	"Kusuru saklarsan belki çok kazanırsın, ama alıcı arabayı ekspertize sokarsa mahkemelik olursun.",
	"Göstergede lamba yanıyorsa arabada iş vardır. Şanzımanı bozuk araba 3. vitese geçmez.",
	"Trafik polisi varken kırmızıda geçme, cezası 5.000 TL.",
	"Hızlı yollarda radar olabilir. Önce uyarı levhasını görürsün, yavaşla.",
	"Ambulansın sirenini duyunca sağa yanaş, yol ver.",
	"Mini haritaya dokun, büyür. Gideceğin yeri seç, yolu çizilir.",
	"Aile babası modifiye sevmez, Meraklı Tolga ise bayılır. Doğru alıcıyı bekle.",
	"Alıcılar gündüz yazar. Gece ilan verdiysen sabahı bekle.",
	"Rağbeti yükselen modeli elinde tut, birkaç gün sonra daha pahalıya gider.",
	"Depo mezadında kendine bir sınır koy. Gaza gelen cebini yakar.",
	"Yarışlar çarşamba, cuma ve pazar gecesi. Önce arabanı hazırla.",
	"Seviye 8'de anahtar takımı al, tamiri kendin yap, paran cebinde kalsın.",
	"Garajını büyüttükçe hem yerin artar hem dükkânın güzelleşir.",
	"Kaç Eder? uygulaması seviye 5'te açılır, arabanın kaç para ettiğini söyler.",
	"Züleyha Sare'nin kafesine sık uğra. Müşterilerinin arabaları bazen çok ucuza düşer.",
	"Galeri açınca Selim senin yerine satar, ama maaşını geciktirme.",
	"Uzak yola çıkmadan benzine bak. Yolda kalırsan çekici çağırırsın.",
	"Yüksek araçla virajı yavaş al. Araba devrilir, ters kalırsa vinçli çekici cebini yakar!",
	"Taksi yolu kısaltır, ama küçük kârlı işte kârını yer.",
	"Camiye düzenli gidersen mahalle seni tanır, bahşişin artar.",
	"Oyun kasarsa Ayarlar'dan Görüntü ve hız'a gir, Dengeli'yi seç."]
static var turn := 0

var bar: ProgressBar
var tip: Label
var pic: TextureRect
var t := 0.0
var n := 0

## head boşsa logo görünür (açılış). progress: ilerleme çubuğu.
func build(m: Node, art: String, head := "", progress := false) -> Loading:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	var back := ColorRect.new()
	back.color = m.INK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	pic = TextureRect.new()
	pic.texture = load("res://kapak/%s.jpg" % art)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(pic)
	var g := Gradient.new()
	g.colors = [Color(m.INK, 0), Color(m.INK, 0.94)]
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 4
	gt.height = 128
	gt.fill_to = Vector2(0, 1)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.anchor_top = 0.52
	shade.anchor_right = 1
	shade.anchor_bottom = 1
	add_child(shade)
	if head == "":
		var logo := TextureRect.new()
		logo.texture = load("res://kapak/logo.png")
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.anchor_left = 0.03
		logo.anchor_top = 0.04
		logo.anchor_right = 0.43
		logo.anchor_bottom = 0.56
		# Çentik ya da kamera adası logoya değmesin.
		logo.offset_left = maxf(0, m.edge - 50)
		logo.offset_right = logo.offset_left
		add_child(logo)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.anchor_left = 0.06
	v.anchor_right = 0.94
	v.anchor_top = 1
	v.anchor_bottom = 1
	v.offset_bottom = -44
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(v)
	if head != "":
		v.add_child(m.label(head, 54, m.CREAM, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var tag: Label = m.label("İPUCU", 28, m.INK, true)
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	tag.add_theme_stylebox_override("normal", m.style(m.YELLOW, 14, 12))
	tag.size_flags_horizontal = 0
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tag)
	tip = m.label("", 34, m.CREAM)
	tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip.custom_minimum_size.y = 96
	tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(tip)
	v.add_child(row)
	if progress:
		bar = ProgressBar.new()
		bar.custom_minimum_size.y = 16
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", m.style(Color(1, 1, 1, 0.22), 8, 0))
		bar.add_theme_stylebox_override("fill", m.style(m.YELLOW, 8, 0))
		v.add_child(bar)
	n = randi() % TIPS.size()
	next_tip()
	return self

func next_tip() -> void:
	n = (n + 1) % TIPS.size()
	tip.text = TIPS[n]

## Görsel yavaşça yaklaşır, uzun açılışta ipucu değişir.
func _process(dt: float) -> void:
	t += dt
	pic.pivot_offset = size / 2
	pic.scale = Vector2.ONE * (1.0 + minf(t, 20.0) * 0.004)
	if t > 4.5 * (get_meta("k", 0) + 1):
		set_meta("k", get_meta("k", 0) + 1)
		next_tip()

static func pick() -> String:
	turn += 1
	return ART[turn % ART.size()]
