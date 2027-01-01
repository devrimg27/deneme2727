class_name Bildir
extends RefCounted
## "Bize yaz": hata, öneri ve sorular oyuncunun kendi mail uygulamasından gider. Oyun hiçbir şeyi kendisi göndermez;
## oyuncu mailin tamamını görür, göndermeden önce değiştirebilir.

const MAIL := "Nexvorastudioss@gmail.com"
const KINDS := [["Hata", "Ne oldu? Nerede, ne yaparken oldu?"], ["Öneri", "Oyunda ne olsun istersin?"], ["Soru", "Neyi merak ettin?"]]
const MOST := 800
const LEAST := 5

## Vazgeçince ya da mail açılmayınca yazılan kaybolmaz.
static var draft := ""
static var kind := 0
## Testler buraya kendi yakalayıcısını koyar; boşsa telefonun mail uygulaması açılır.
static var opener := Callable()

static func subject() -> String:
	return "[%s] Hurdadan Zirveye %s" % [KINDS[kind][0], ProjectSettings.get_setting("application/config/version")]

## Hatayı bulmaya yarayan bilgiler. Kişiye ait bir şey yoktur: ad, numara, konum, oyuncu kimliği yazılmaz.
static func about(m: Node) -> String:
	var mem := Kit.memory()
	var win := DisplayServer.window_get_size()
	var l := ["Sürüm: " + str(ProjectSettings.get_setting("application/config/version")),
		"Telefon: %s, %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()],
		"Hafıza: %.1f GB, boşta %.1f, oyun %.2f, açık kaldığı süre %d dk" % (mem + [Time.get_ticks_msec() / 60000]),
		"Ekran: %d x %d, %s" % [win.x, win.y, RenderingServer.get_video_adapter_name()],
		"Görüntü: kademe %d (%s), %d kare" % [m.level + 1, Game.s.get("gfx", "oto"), int(Engine.get_frames_per_second())],
		"Oyunda: %d. gün, seviye %d, ekran %s" % [int(Game.s.day), Game.level(), m.screen]]
	if m.crashed:
		l.append("Önceki oyun yarıda kapanmış" + (": " + m.crash_at if m.crash_at != "" else ""))
	var why := Kit.last_end()
	if why != "" and (m.crashed or not why.begins_with("kayıt yok") and not why.begins_with("kötü kayıt yok")):
		l.append("Son kapanma: " + why)
	return "\n".join(l)

static func mail(m: Node) -> String:
	return draft.strip_edges() + "\n\n--- Hatayı bulmamıza yarar, istersen silebilirsin ---\n" + about(m)

static func link(m: Node) -> String:
	return "mailto:%s?subject=%s&body=%s" % [MAIL, subject().uri_encode(), mail(m).replace("\n", "\r\n").uri_encode()]

static func open(m: Node) -> void:
	for c in m.modal.get_children():
		c.queue_free()
	# Kart ekranın üstünde durur: yazarken klavye altta kalan yarıyı kapatır.
	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_constant_override("margin_top", 18)
	m.modal.add_child(top)
	var e := TextEdit.new()
	var kinds := []
	var paint := func() -> void:
		for i in kinds.size():
			for k in ["normal", "hover", "pressed"]:
				kinds[i].add_theme_stylebox_override(k, m.style(m.YELLOW if i == kind else Color("e6d9b8"), 22, 12))
		e.placeholder_text = KINDS[kind][1]
	for i in KINDS.size():
		var b: Button = m.button(KINDS[i][0], func():
			kind = i
			paint.call(), Color("e6d9b8"))
		b.custom_minimum_size.y = 84
		kinds.append(b)
	var head: Label = m.label("Bize yaz", 44, m.RED, true)
	head.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.size_flags_horizontal = Control.SIZE_FILL
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	e.text = draft
	e.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	e.custom_minimum_size.y = 250
	e.add_theme_font_size_override("font_size", 36)
	for k in ["normal", "focus"]:
		e.add_theme_stylebox_override(k, m.style(Color("fffdf7"), 18, 18))
	for k in ["font_color", "caret_color"]:
		e.add_theme_color_override(k, m.INK)
	e.add_theme_color_override("font_placeholder_color", m.MUTED)
	e.text_changed.connect(func():
		if e.text.length() > MOST:
			var at := Vector2i(e.get_caret_column(), e.get_caret_line())
			e.text = e.text.left(MOST)
			e.set_caret_line(at.y)
			e.set_caret_column(at.x)
		draft = e.text)
	paint.call()
	var go := func() -> void:
		if draft.strip_edges().length() < LEAST:
			m.toast("Önce ne olduğunu yaz.")
			return
		e.release_focus()
		DisplayServer.virtual_keyboard_hide()
		send(m)
	var shut := func() -> void:
		e.release_focus()
		DisplayServer.virtual_keyboard_hide()
		m.modal.visible = false
	var note: Label = m.label("Mail uygulaman hazır doldurulmuş açılır, orada bir kere daha gönder'e bas. Cevabımız mailine gelir. Telefonunun modeli ve oyunun sürümü alta eklenir. Ekran resmini de mailde ekleyebilirsin.", 28, m.MUTED)
	var p: PanelContainer = m.card([m.row([head] + kinds, 14), e, note, m.row([m.button("Maili hazırla", go, m.YELLOW), m.button("Vazgeç", shut, m.PETROL)], 18)], m.CREAM)
	p.custom_minimum_size.x = minf(m.ui.size.x - 100, 1240)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.get_child(0).add_theme_constant_override("separation", 16)
	top.add_child(p)
	m.modal.visible = true

static func send(m: Node) -> void:
	if (opener.call(link(m)) if opener.is_valid() else OS.shell_open(link(m))) == OK:
		_after(m, "Mailin hazır", "Açılan mailde gönder'e bastıysan bize ulaşır. Sağ ol, yazdıkların oyunu güzelleştiriyor!\n\nMail açılmadıysa mesajını kopyala, şu adrese kendin gönder:\n")
	else:
		_after(m, "Mail uygulaması açılmadı", "Mesajını kopyala, istediğin yerden şu adrese gönder:\n")

## Kopyalayınca pencere kapanmaz: oyuncu hem mesajı hem adresi alabilsin.
static func _after(m: Node, title: String, text: String) -> void:
	var copy := func(what: String, said: String) -> void:
		DisplayServer.clipboard_set(what)
		m.toast(said)
		_after(m, title, text)
	m.ask(title, text + MAIL, [["Tamam", func(): draft = ""],
		["Mesajı kopyala", copy.bind(mail(m), "Mesajın kopyalandı.")],
		["Adresi kopyala", copy.bind(MAIL, "Adres kopyalandı.")]])
