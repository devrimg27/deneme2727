class_name Ikon
extends Control
## Telefonun ve haritanın simgeleri: tek resimden kesilir, hepsi aynı elden çıkma (Fluent Emoji, MIT).

const C := 8
const N := 128.0
const ALL := "ilan satis mesaj defter garaj galeri harita banka yol alet bayrak ayar fiyat giysi dunya kitap dag ruhsat terazi posta gorev magaza yildiz kalp h_acik h_parcali h_bulut h_yagmur h_saganak h_kar h_tipi h_sis parts mechanic expert scrap depot cami kilise kuafor kafe karakol yuva dugun market yayla lunapark zincirci istasyon yikama igne araba unlem sahil saat plaza okul hastane liman stadyum villa fener top sehir yaris hediye kilit kupa sure park taksi"
static var _at := {}
static var tex: Texture2D

static func src(k: String) -> Rect2:
	if _at.is_empty():
		tex = load("res://models/ikon.png")
		var l := ALL.split(" ")
		for i in l.size():
			_at[l[i]] = Rect2(i % C * N, i / C * N, N, N)
	return _at.get(k, _at.igne)

static func put(on: CanvasItem, k: String, r: Rect2, tone := Color.WHITE) -> void:
	var s := src(k)
	on.draw_texture_rect_region(tex, r, s, tone)

var kind := ""

static func make(k: String, size_: float) -> Ikon:
	var i := Ikon.new()
	i.kind = k
	i.custom_minimum_size = Vector2(size_, size_)
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	i.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return i

func _draw() -> void:
	var a := minf(size.x, size.y)
	put(self, kind, Rect2((size - Vector2(a, a)) / 2, Vector2(a, a)))

## Telefondaki uygulama düğmesi: parlak zemin, gölgeli simge, kırmızı haber sayısı.
class Tile extends Control:
	var kind := ""
	var col := Color.WHITE
	var badge := 0
	var soon := false
	var font: Font
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		for q in [[0.0, 0.5, 0.11], [0.5, 1.0, 0.0]]: # üst yarı hafif parlak
			var s := StyleBoxFlat.new()
			s.bg_color = Color(1, 1, 1, q[2])
			s.corner_radius_top_left = 30 if q[0] == 0 else 0
			s.corner_radius_top_right = s.corner_radius_top_left
			if q[2] > 0:
				draw_style_box(s, Rect2(0, 0, size.x, size.y * 0.5))
		var e := StyleBoxFlat.new()
		e.draw_center = false
		e.set_border_width_all(3)
		e.border_color = Color(1, 1, 1, 0.28)
		e.set_corner_radius_all(30)
		draw_style_box(e, r)
		var a := minf(size.x, size.y) * 0.74
		var at := Rect2((size - Vector2(a, a)) / 2, Vector2(a, a))
		Ikon.put(self, kind, Rect2(at.position + Vector2(0, 6), at.size), Color(0, 0, 0, 0.25))
		Ikon.put(self, kind, at)
		if badge > 0:
			var c := Vector2(size.x - 14, 14)
			draw_circle(c, 23, Color.WHITE, true, -1, true)
			draw_circle(c, 19, Color("e02b2b"), true, -1, true)
			draw_string(font, c + Vector2(-19, 10), str(mini(badge, 99)), HORIZONTAL_ALIGNMENT_CENTER, 38, 26, Color.WHITE)
		if soon:
			var s := StyleBoxFlat.new()
			s.bg_color = Color("f5b81c")
			s.set_corner_radius_all(12)
			draw_style_box(s, Rect2(size.x / 2 - 58, size.y - 34, 116, 30))
			draw_string(font, Vector2(size.x / 2 - 58, size.y - 11), Dil.c("YAKINDA"), HORIZONTAL_ALIGNMENT_CENTER, 116, 22, Color("17262b"))
