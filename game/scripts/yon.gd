class_name Yon
extends Node3D
## Yön tabelaları: sağdaki direkten yolun üstüne uzanır; ok, yer adı, mesafe. Yerlerini ve yazılarını
## tools/make_yon.gd çıkarır (scripts/yon_data.gd), resmini tools/make_yon.py çizer (models/sehir/yon.png).

## Sıra yon.png ile aynıdır.
const NAMES := ["Garaj", "Yeni Şehir", "Test Pisti", "Köprü", "Benzinlik", "Necati Usta", "Ekspertiz", "Hurdacı", "Mezat", "Oto Galeri", "Banka", "Yedek Parça", "Cami · Kilise", "Sahil", "Hastane", "Stadyum", "Liman", "İş Merkezi", "Tepe Villaları", "Yarış Alanı"]
const BROWN := [2, 3, 12, 13, 15, 19]
const STEPS := [100, 200, 300, 400, 500, 600, 700, 800, 900, 1000, 1200, 1500, 2000, 2500, 3000, 4000]
const ROW := 0.56
const WIDE := 4.5
const LOW := 4.5
const BLOCK := 112.0 # bu kadar metrelik parçalar tek seferde çizilir

func setup(w: World) -> Yon:
	var parts := {}
	for q in YonData.SIGNS:
		var at := Vector3(q[2], q[3], q[4])
		var k := Vector2i(floori(at.x / BLOCK), floori(at.z / BLOCK))
		if not parts.has(k):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			parts[k] = s
		_board(parts[k], at, Vector3(q[5], 0, q[6]), q[7], q[8], q[9])
	var walks := 0
	for q in Bozuk.walks:
		var d: Vector2i = World.DIRS[q[1]]
		var f := Vector3(d.x, 0, d.y) # gelene doğru
		var p := w.town_pos(q[0].x, q[0].y) + f * (Bozuk.WALK_AT - 0.3)
		var e := _spot(w, p, f)
		if e == Vector3.INF:
			continue
		var k := Vector2i(floori(e.x / BLOCK), floori(e.z / BLOCK))
		if not parts.has(k):
			parts[k] = SurfaceTool.new()
			parts[k].begin(Mesh.PRIMITIVE_TRIANGLES)
		_walk(parts[k], e, f, q[2])
		walks += 1
	set_meta("walks", walks)
	var skin := w._skin("resim", {"tex": "yon.png", "lit": 0.1, "lit_night": 0.5})
	for k in parts:
		var m := MeshInstance3D.new()
		m.mesh = parts[k].commit()
		m.material_override = skin
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 100.0 + BLOCK * 0.7
		add_child(m)
	return self

## Yaya geçidi levhasının yeri: gelen sürücünün sağında, olmazsa solunda boş kaldırım.
static func _spot(w: World, p: Vector3, f: Vector3) -> Vector3:
	for r: Vector3 in [Vector3(f.z, 0, -f.x), Vector3(-f.z, 0, f.x)]:
		for back in [0.0, 1.0, -1.0, 2.0, 3.0]:
			for i in 14:
				var e: Vector3 = p + f * back + r * (5.0 + i * 0.25)
				if w._val(e) == 0:
					continue
				for off in [0.45, 0.25, 0.8]:
					var o: Vector3 = e + r * off
					if w._val(o) != 0 and not w.blocked(o, 0.1):
						o.y = w.ground(o)
						return o
				break
	return Vector3.INF

static func _uv(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2((x + 1.5) / 1024.0, (y + 1.5) / 1536.0, (w - 3) / 1024.0, (h - 3) / 1536.0)

const GREY := Rect2(0.96, 0.873, 0.01, 0.007)
const SAC := Rect2(0.94, 0.44, 0.01, 0.007) # levhaların arkası: galvanizli çıplak sac
const WHITE := Rect2(0.79, 0.015, 0.02, 0.015)

## o: sol alt köşe, x: soldan sağa, y: aşağıdan yukarı.
static func _quad(st: SurfaceTool, o: Vector3, x: Vector3, y: Vector3, uv: Rect2) -> void:
	var n := x.cross(y).normalized()
	for c in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
		st.set_normal(n)
		st.set_uv(uv.position + Vector2(c.x, 1.0 - c.y) * uv.size)
		st.set_color(Color(0.45, 0.45, 0.46, 1.0))
		st.add_vertex(o + x * c.x + y * c.y)

static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, r: float, side: Vector3) -> void:
	var u := (b - a).normalized()
	var s := side.normalized()
	var v := u.cross(s)
	for d in [s, v, -s, -v]:
		var e: Vector3 = u.cross(d)
		_quad(st, a + d * r - e * r, e * 2 * r, b - a, GREY)

## Yaya geçidi levhası; kasis varsa üstünde üçgeni. f: levhanın baktığı yön.
static func _walk(st: SurfaceTool, at: Vector3, f: Vector3, bump: bool) -> void:
	var x := Vector3.UP.cross(f)
	var tall := 3.45 if bump else 2.75
	_bar(st, at - Vector3.UP * 0.1, at + Vector3.UP * tall, 0.032, f)
	var o := at + Vector3.UP * 2.05 + f * 0.06
	_quad(st, o - x * 0.34, x * 0.68, Vector3.UP * 0.68, _uv(520, 1320, 208, 208))
	_quad(st, o + x * 0.34 - f * 0.015, -x * 0.68, Vector3.UP * 0.68, SAC)
	if bump:
		o += Vector3.UP * 0.74
		var u := _uv(736, 1320, 208, 208)
		for q in [[x, f, Vector2(u.position.x, u.end.y), Vector2(u.get_center().x, u.position.y), u.end], [-x, -f, SAC.position, SAC.position, SAC.position]]:
			var c: Vector3 = o + minf(0.0, q[1].dot(f)) * f * 0.015
			for v in [[c - q[0] * 0.36, q[2]], [c + Vector3.UP * 0.63, q[3]], [c + q[0] * 0.36, q[4]]]:
				st.set_normal(q[1])
				st.set_uv(v[1])
				st.set_color(Color(0.45, 0.45, 0.46, 1.0))
				st.add_vertex(v[0])

## t: gidiş yönü. rows: [ok (0 düz, 1 sağ, 2 sol), yer, mesafe sırası]
static func _board(st: SurfaceTool, at: Vector3, t: Vector3, rows: Array, hand := 1, back := []) -> void:
	var x := Vector3(-t.z, 0, t.x) # sürücünün sağı
	var up := Vector3.UP
	var tall := rows.size() * ROW
	_bar(st, at - up * 0.3, at + up * (LOW + tall + 0.1), 0.085, t)
	for y in [LOW + 0.14, LOW + tall - 0.14]:
		_bar(st, at + up * y + t * 0.02, at + up * y + t * 0.02 - x * hand * (WIDE + 0.1), 0.045, t)
	var o := at - x * ((WIDE + 0.15) if hand > 0 else -0.15) + up * LOW - t * 0.1
	_face(st, o, x, t, tall, rows)
	# Arkası karşıdan gelenin tabelası; yazısı yoksa çıplak sac.
	_face(st, o + x * WIDE + t * 0.18 + up * (tall - back.size() * ROW), -x, -t, back.size() * ROW, back)
	if back.size() < rows.size():
		_quad(st, o + x * (WIDE + 0.05) - up * 0.05 + t * 0.03, -x * (WIDE + 0.1), up * (tall + 0.1), SAC)

static func _face(st: SurfaceTool, o: Vector3, x: Vector3, t: Vector3, tall: float, rows: Array) -> void:
	if rows.is_empty():
		return
	var up := Vector3.UP
	_quad(st, o - x * 0.05 - up * 0.05, x * (WIDE + 0.1), up * (tall + 0.1), WHITE)
	_quad(st, o + x * (WIDE + 0.05) - up * 0.05 + t * 0.03, -x * (WIDE + 0.1), up * (tall + 0.1), SAC)
	o -= t * 0.015
	for i in rows.size():
		var q: Array = rows[i]
		var b := int(q[1] in BROWN)
		var p := o + up * (tall - (i + 1) * ROW)
		var h := up * (ROW - 0.025)
		_quad(st, p, x * ROW, h, _uv(520 + q[0] * 80, b * 80, 72, 72))
		_quad(st, p + x * ROW, x * 2.76, h, _uv(0, q[1] * 72, 366, 72))
		_quad(st, p + x * (ROW + 2.76), x * (WIDE - ROW - 2.76), h, _uv(552 + b * 192, 160 + q[2] * 72, 152, 72))
