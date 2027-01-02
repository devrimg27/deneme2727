extends Node3D
## Ekranlar, kamera ve dokunma. Kuralların tamamı game.gd içindedir.

const INK := Color("17262b")
const PETROL := Color("12343b")
const CREAM := Color("fff6e5")
const YELLOW := Color("f5b81c")
const RED := Color("c4402c")
const GREEN := Color("2f7d4f")
const MUTED := Color("6b6a60")

var font: FontVariation
var bold: FontVariation
var cam: Camera3D
var world: World
var world_kind := ""
var car_node: Car
var car_id := -1
var yaw := 0.65
var pitch := 0.27
var dist := 9.0
var auto_turn := true

var ui: Control
var hud: PanelContainer
var cash_l: Label
var info_l: Label
var bar: ProgressBar
var sheet: PanelContainer
var shop_b: Button
## Mağaza ekranları: koyu zemin, tam genişlik.
const SHOP := ["store", "pack"]
var body: VBoxContainer
var scroll: ScrollContainer
var foot: HBoxContainer
var pins: Control
var foam: Foam
var toast_l: Label
var modal: Control
var screen := "garage"
var cur := {}
var offer_val := 0
var visit: Visit
## Oto yıkamada arabanın durduğu yer; sıfırsa garajdayız.
var stage := Vector3.ZERO
var work: Work
## Kameranın baktığı parça (Vector3) ya da null.
var focus = null
var focus_dist := 3.0
var ride := {}
var zoom := 9.0
var cam_to := Vector3(0, 0.6, 0)
var cabin := true
var cabin_b: Button
var dials: Dials
var ctl: Cabin
var skid: Skid
var steps: Adim
var ezan: Ezan
var ortam: Ortam
var yagis: Yagis
var puff: CPUParticles3D
var dust: CPUParticles3D
var gyro_b: Button
var four_b: Button
var trip := "free"
var trip_m := 0.0
var press_at := Vector2.INF
var thumbs := {}
var thumb_vp: SubViewport
var thumb_busy := false
var sounds := {}
## Yatay ekranda kamera deliği yanda kalır: soldan ve sağdan bu kadar boşluk bırakılır.
var edge := 24.0
var catalog := 8
var env: Environment
var photo_sky := PanoramaSkyMaterial.new()
var town_sky := ShaderMaterial.new()
var sun: DirectionalLight3D
var harita: Harita
var pad: Pad
var act: Button
var quit_b: Button
var drive: CarPhysics
var drive_cam := 0.0
var drive_acc := 0.0
var hit_wait := 0.0
var kaza: Kaza
var crash_fx := 0.0 # kazadan sonra motor uyarısına kalan süre
var voice: Voice
var room: Room
var places: Places
var race: Race
var cami: Cami
var kilise: Kilise
var social: Social
var yuva: Yuva
var note_b: Button
var note_t := 0.0
var prev := ""
var lot_i := 0
var auc := {}
var phone: Phone
var styler: Style
var outside: Outside
## "in": garajda, "out": sokakta.
var where := "in"
var bay := {} # tamircide liftteki araba: telefonda başka arabaya bakılsa da değişmez
const OUT := ["walk", "lunapark", "haggle", "market", "ad", "chat", "vin", "sell", "buyers", "visit", "deal", "apps", "msgs", "zirve", "thread", "bankapp", "raceapp", "friends", "store", "road", "tools", "report", "deals", "estate", "gallery", "reviews", "sevgili", "fiyat", "kim", "giyim", "tabela", "kart", "kartlar", "cokoyuncu", "hikaye", "gorev", "dava", "atolye", "hurda", "hesap", "evrak", "hava", "zincir"]
## Bu ekranlarda seviye atlama ve kapı haberleri araya girebilir.
const CALM := ["room", "garage", "walk", "apps", "market", "buyers", "msgs", "mechanic", "atolye"]
var town: World
var squeal: AudioStreamPlayer
var screech: AudioStreamPlayer
var out_b: Button
var guide: Guide
var horn_b: Button
var air_b: Button
var pinch := 1.0
var touches := {}
var last_h := Vector2.ZERO
var cam_at := Vector3.ZERO

func _ready() -> void:
	get_tree().quit_on_go_back = false
	Dil.start()
	if Lab.wanted() and Lab.sanal():
		process_mode = Node.PROCESS_MODE_DISABLED
		for i in 60:
			await get_tree().process_frame
		print("LAB|Çıkılıyor")
		print("LAB|BITTI")
		get_tree().quit()
		return
	font = _font(500)
	bold = _font(750)
	Ortam.lines()
	_scene()
	phone = Phone.new()
	phone.m = self
	add_child(phone)
	styler = Style.new()
	styler.m = self
	add_child(styler)
	outside = Outside.new()
	outside.m = self
	add_child(outside)
	for k in ["room", "places", "race", "cami", "kilise", "social", "yuva"]:
		set(k, {"room": Room, "places": Places, "race": Race, "cami": Cami, "kilise": Kilise, "social": Social, "yuva": Yuva}[k].new())
		get(k).m = self
		add_child(get(k))
	_layout()
	for n in ["click", "good", "bad", "cash", "scrub", "engine", "door_open", "door_close", "ratchet", "clunk", "carpma", "kaza1", "kaza2", "kaza3", "korna", "tumsek", "mesaj", "hava", "zincir", "disli", "kepenk", "tak"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://audio/%s.wav" % n)
		if not n in ["click", "good", "bad", "cash", "mesaj"]:
			p.bus = "Sahne"
		add_child(p)
		sounds[n] = p
	ortam = Ortam.new()
	add_child(ortam)
	ortam.setup(self)
	yagis = Yagis.new()
	add_child(yagis)
	yagis.setup(self)
	visit = Visit.new()
	visit.m = self
	add_child(visit)
	work = Work.new()
	work.m = self
	add_child(work)
	voice = Voice.new()
	add_child(voice)
	steps = Adim.new()
	add_child(steps)
	ezan = Ezan.new()
	ezan.m = self
	add_child(ezan)
	squeal = _loop("fren")
	screech = _loop("lastik")
	Game.changed.connect(_hud)
	Game.event.connect(_event)
	Store.changed.connect(func():
		if Game.check_gifts() and not booting and screen in ["garage", "room"]:
			go("room")
		if screen in ["store", "pack", "apps", "work", "engines", "exhausts", "rimshop", "kits", "isik", "paint", "plate"] and not booting and not modal.visible:
			draw_screen())
	Engine.max_fps = cap()
	crashed = OS.has_feature("mobile") and FileAccess.file_exists(MARK)
	if crashed:
		crash_at = FileAccess.get_file_as_string(MARK).left(120)
	var ram: float = Kit.memory()[0] if OS.has_feature("mobile") else float(OS.get_environment("LAB_RAM")) if OS.has_environment("LAB_RAM") else 16.0
	if OS.get_name() == "iOS" and ram <= 0.0:
		ram = 5.5 # okunamadı: iOS 15 ve üstü telefon orta kademeyi kaldırır
	var at := first_level(Game.s.get("gfx_kademe"), ram, crashed)
	best = at[1]
	strong = ram > 6.8
	if strong and best == 1 and not Game.s.get("ust_denendi", false) and not crashed:
		best = 0 # güçlü telefon rahatsa en güzel görüntüye kendiliğinden çıkar
		if OS.get_name() == "iOS" and not Game.s.has("gfx_kademe"):
			at[0] = 0
	quality({"guzel": 0, "orta": 2, "hizli": 3}.get(Game.s.get("gfx", "oto"), at[0]))
	if level == LEVELS.size() - 1 and Game.s.get("kare30", false) and Game.s.get("gfx", "oto") == "oto":
		Engine.max_fps = 30
	_mark(true, "açılış, başlangıç")
	_hud()
	go("room")
	if Game.autosave or OS.get_environment("BOOT") != "":
		await _boot()
	if Lab.wanted():
		var lab := Lab.new()
		add_child(lab)
		lab.run(self)
	elif Game.autosave:
		guide.boot()
		if not screen in ["tanit", "kim"]:
			back_to_place()

## Telefon oyunu arka planda kapatabilir: nerede olduğun yazılır, açılınca oradan sürer.
func keep_place() -> void:
	if booting or Game.s.is_empty():
		return
	Game.s.erase("yer")
	if where == "mech" and bay in Game.s.garage:
		Game.s["yer"] = {"w": "mech", "id": int(bay.id), "cekici": towed, "ev": tow_from}
	elif screen == "drive" and trip == "free" and cur in Game.s.garage:
		Game.s["yer"] = {"w": "drive", "id": int(cur.id), "at": [drive.pos.x, drive.pos.y, drive.angle]}
	elif where == "out" and outside.pos != Vector3.ZERO:
		Game.s["yer"] = {"w": "out", "at": [outside.pos.x, outside.pos.z, outside.face]}
	if Game.autosave:
		Game.save_game()

func back_to_place() -> void:
	var y: Dictionary = Game.s.get("yer", {})
	Game.s.erase("yer")
	if y.is_empty():
		return
	if y.w == "out":
		outside.enter(Vector3(y.at[0], 0, y.at[1]), y.at[2])
		return
	var c := Game.find(int(y.id), "garage")
	if c.is_empty() or c.has("tamir") or c.has("gal"):
		return
	if y.w == "mech":
		towed = y.cekici
		tow_from = y.ev
		where = "mech"
		yaw = 1.5
		go("mechanic", c)
	else:
		start_drive(c, y.at)

## Açılış: bütün modeller arka planda yüklenir, her malzeme bir kere perde arkasında çizilir.
## Böylece oyunda ilk kez görünen araba ya da insan takılma yapmaz.
func _boot() -> void:
	booting = true
	var veil := Loading.new().build(self, "zirve", "", true)
	ui.add_child(veil)
	# Düğmelerin görüntü programı da perde arkasında hazırlansın.
	var dot := TextureRect.new()
	dot.texture = Ciz.tex()
	dot.material = Tus.ink()
	dot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dot.size = Vector2(2, 2)
	dot.modulate.a = 0.02
	veil.add_child(dot)
	var pb := veil.bar
	var hazir := "user://hazir_" + str(ProjectSettings.get_setting("application/config/version"))
	if not FileAccess.file_exists(hazir):
		pb.get_parent().add_child(label("Oyun telefonuna göre hazırlanıyor. İlk açılış biraz uzun sürer, sonrakiler çabuk açılır.", 24, CREAM))
	await get_tree().process_frame
	var all := Kit.list()
	var i := 0
	var open := []
	while i < all.size() or not open.is_empty():
		while open.size() < 4 and i < all.size():
			if ResourceLoader.load_threaded_request(all[i]) == OK:
				open.append(all[i])
			i += 1
		for k in open.duplicate():
			if ResourceLoader.load_threaded_get_status(k) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				var r = ResourceLoader.load_threaded_get(k)
				if r:
					Kit.keep[k] = r
				open.erase(k)
		pb.value = 82.0 * (i - open.size()) / all.size()
		await get_tree().process_frame
	_mark(true, "açılış, modeller yüklendi")
	Konus.list()
	boot_at = [Time.get_ticks_msec()]
	# Isınma turu: iki dünyada da birer araba, insan ve duman çizilir.
	for kind in ["garage", "town"]:
		_mark(true, "açılış, " + kind)
		set_world(kind)
		_kucuk()
		await get_tree().process_frame
		var stand := Node3D.new()
		add_child(stand)
		var at := Vector3(0, 0, 0) if kind == "garage" else world.town_pos(World.GARAGE.x, World.GARAGE.y + 1)
		var x := -6.0
		for k in Data.MODELS.keys():
			var n := Car.new().build({"id": 1, "model": k, "color": "Beyaz", "defects": ["dirt", "rust"], "plate": "34 A 1", "skin": "serit", "num": 27}, k != "poyraz")
			stand.add_child(n)
			n.position = at + Vector3(x, 0, -4)
			x += 0.8
			pb.value += 0.55
			await get_tree().process_frame
		for k in [Dress.WHO[Game.s.me.get("kim", "")].model, "nurten", "y1", "y4"]:
			var h := Human.new()
			stand.add_child(h)
			h.build(k)
			h.position = at + Vector3(x * 0.3, 0, 0)
			x -= 1.5
		var pf := Car.puffs(Color.WHITE, 8, 1.0)
		stand.add_child(pf)
		pf.position = at
		cam.global_transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 2.4, 9)).looking_at(at)
		for f in 5:
			await get_tree().process_frame
		boot_at.append(Time.get_ticks_msec())
		await _isit(stand, at, pb)
		boot_at.append(Time.get_ticks_msec())
		stand.queue_free()
	booting = false
	_mark(true)
	var f := FileAccess.open(hazir, FileAccess.WRITE)
	if f:
		f.close()
	draw_screen()
	pb.value = 100
	await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(veil, "modulate:a", 0.0, 0.35)
	tw.tween_callback(veil.queue_free)

## Görüntü programları ilk çizildikleri anda hazırlanır; zayıf telefonda her biri takılma demektir (Galaxy A14'te ilk sürüş 5,5 sn donmuştu).
## Sürüşte görülecek her şey, inilip çıkılabilecek her görüntü kademesinde perde arkasında birer kere çizilir.
func _isit(stand: Node3D, at: Vector3, pb: ProgressBar) -> void:
	var keep := level
	var sokak := world_kind == "town"
	var bak := [[at + Vector3(0, 2.4, 9), at], [at + Vector3(4, 3.0, -8), at]]
	var ben: Car = null
	if sokak:
		# Oyuncunun arabası içeriden, sokakta polis, ambulans, trafik, açık kapılar, duman
		var c := {"id": 1, "model": "sahin", "color": "Beyaz", "defects": [], "plate": "34 A 1"}
		ben = Car.new().build(c)
		stand.add_child(ben)
		ben.position = at + Vector3(2, 0, 7)
		ben.rotation.y = PI / 2
		ben._konsol(true)
		ctl.warm(ben, c)
		var i := 0
		for k in ["polis", "ambulans"]:
			var q := Car.new().build(City.service_car(k, i), true)
			stand.add_child(q)
			q.position = at + Vector3(5.0 + i * 4, 0, 1)
			town.city._bar(q, k)
			q.night_lights(true)
			i += 1
		for k: String in Kit.keep:
			if k.begins_with("res://models/insan/") and k.ends_with(".glb") and not "hareket" in k:
				var h := Human.new()
				stand.add_child(h)
				h.build(k.get_file().get_basename())
				h.position = at + Vector3(i - 8.0, 0, -1)
				i += 1
		for f in 8:
			town.city.step(0.05, at)
		var kapi := Salon.AT + Vector3(Salon.LANES[1], 1.5, 0)
		var goz: Vector3 = ben.to_global(ben.chassis.position + ben.eye())
		bak = [[kapi + Vector3(0, 1, 14), kapi], [kapi + Vector3(0, 0, -4), kapi], [goz, goz + Vector3(0, -0.2, -4)], [goz, goz + Vector3(3, -0.1, -1)], [at + Vector3(2, 4, 16), at + Vector3(2, 0, 4)], [at + Vector3(2, 3, 0), at + Vector3(2, 1, 30)], [at + Vector3(0, 60, 0), at + Vector3(90, 0, 60)], [at + Vector3(0, 60, 0), at + Vector3(-90, 0, -60)]]
		for p: Vector3 in [Vector3(976.5, 2.0, 160.0), Vector3(1080.0, 2.0, 135.0)]: # köprü ve test pisti
			bak.append([p, p + Vector3(0, -0.4, -10)])
	var hepsi := _giydir(stand)
	var son := (0 if best < 2 else 1)
	var ilk := mini((0 if keep < 2 else (1 if keep < 4 else 2)) + 1, 2)
	for g in range(son, ilk + 1):
		quality([1, 3, 4][g])
		_kucuk()
		for b in bak if sokak or g < 2 else []: # garajda en hafif kademe: yalnız küpler yeter
			cam.global_transform = Transform3D(Basis.IDENTITY, b[0]).looking_at(b[1])
			for far in 2: # önce farsız, sonra farlı: ikisinin programı ayrıdır
				if ben:
					ben.headlights(far == 1)
				await get_tree().process_frame
				await get_tree().process_frame
		# Her malzeme bir lambasız, bir lambalı: lambanın altından geçen duvarın programı ayrıdır.
		cam.global_transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 260, 0)) # sokak lambalarından uzakta
		hepsi.global_transform = cam.global_transform
		hepsi.visible = true
		for lamba in 2:
			hepsi.get_child(0).visible = lamba == 1
			await get_tree().process_frame
			await get_tree().process_frame
		hepsi.visible = false
	pb.value += 2
	quality(keep)

## Dünyadaki bütün malzemeler minik küplere giydirilip kameranın önüne dizilir; nerede durduğuna bakılmaz, hepsi birden hazırlanır.
## Eskiden yalnız açılışta bakılan köşeler hazırdı: sürerken görülen her yeni malzeme gerçek telefonda 170 ms takıyordu.
func _giydir(stand: Node3D) -> Node3D:
	var out := Node3D.new()
	var lamp := OmniLight3D.new()
	lamp.omni_range = 30.0
	lamp.light_energy = 0.01
	out.add_child(lamp)
	stand.add_child(out)
	out.visible = false
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.03
	var seen := {}
	var put := func(mat: Material, many: bool, shade_: int):
		while mat:
			var key := [mat, many, shade_]
			if not seen.has(key):
				seen[key] = true
				var n: GeometryInstance3D
				if many:
					var mm := MultiMesh.new()
					mm.transform_format = MultiMesh.TRANSFORM_3D
					mm.use_colors = true
					mm.use_custom_data = true
					mm.mesh = box
					mm.instance_count = 1
					mm.set_instance_transform(0, Transform3D.IDENTITY)
					mm.set_instance_color(0, Color.WHITE)
					n = MultiMeshInstance3D.new()
					n.multimesh = mm
				else:
					n = MeshInstance3D.new()
					n.mesh = box
				n.material_override = mat
				n.cast_shadow = shade_
				var i := seen.size()
				n.position = Vector3((i % 30) * 0.05 - 0.75, (i / 30 % 16) * 0.05 - 0.4, -2.0 - i / 480 * 0.1)
				out.add_child(n)
			mat = mat.next_pass
	var mesh := func(m: Mesh, n: GeometryInstance3D, many: bool):
		if n.material_overlay:
			put.call(n.material_overlay, many, n.cast_shadow)
		if n.material_override:
			put.call(n.material_override, many, n.cast_shadow)
		elif m:
			for s in m.get_surface_count():
				var o: Material = n.get_surface_override_material(s) if n is MeshInstance3D and s < n.get_surface_override_material_count() else null
				put.call(o if o else m.surface_get_material(s), many, n.cast_shadow)
	var texts := {}
	# Kaza parçaları, toz, teker izi ve yağış: sahneye sonradan girerler.
	var kaza_ := Kaza.new()
	stand.add_child(kaza_)
	kaza_.burst(stand.global_position + Vector3(0, -50, 0), Vector3.UP, 12.0, true)
	stand.add_child(Skid.new())
	var nerede := world.find_children("*", "GeometryInstance3D", true, false) + stand.find_children("*", "GeometryInstance3D", true, false) + [yagis.drops]
	for n: GeometryInstance3D in nerede:
		if n is MeshInstance3D:
			mesh.call(n.mesh, n, false)
		elif n is MultiMeshInstance3D:
			mesh.call(n.multimesh.mesh if n.multimesh else null, n, true)
		elif n is CPUParticles3D:
			mesh.call(n.mesh, n, true)
		elif n is Label3D:
			texts[[n.shaded, n.alpha_cut, n.double_sided, n.no_depth_test, n.fixed_size, n.billboard, n.texture_filter]] = n
	for n: Label3D in texts.values():
		var q := Label3D.new()
		for k in ["shaded", "alpha_cut", "double_sided", "no_depth_test", "fixed_size", "billboard", "texture_filter"]:
			q.set(k, n.get(k))
		q.text = "a"
		q.pixel_size = 0.001
		q.position = Vector3(0, 0.5, -2)
		out.add_child(q)
	if world_kind == "town":
		for mat in town.park.skin_all():
			put.call(mat, false, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
			put.call(mat, true, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	return out

## Perde arkasında resim küçük çizilir, çabuk biter. Tam boy çizilen kademe tam boy kalır: onun programları ayrıdır.
func _kucuk() -> void:
	if get_viewport().scaling_3d_scale < 1.0:
		get_viewport().scaling_3d_scale = 0.25

var booting := false
var boot_at := [] # açılışın bölüm bölüm bitişi (ms): dosyalar, garaj, garaj hazırlığı, mahalle, mahalle hazırlığı
var slow_t := 0.0
var slow_n := 0
var level := 0
var lens: Mercek
var calm := 0
var strong := false # hafızası bol, yeni telefon

## Saniyede en çok kaç kare: ekranı hızlı olan telefonda oyuncu 120 seçebilir.
func cap() -> int:
	return 120 if Game.s.get("kare120", false) and fast_screen() else 60

static func fast_screen() -> bool:
	return DisplayServer.screen_get_refresh_rate() > 89.0

var fps_l: Label
var fps_t := 0.0
## Ekranın üstünde saniyedeki kare sayısı (ayarlardan açılır).
func _fps(dt: float) -> void:
	var on: bool = Game.s.get("fps", false)
	if fps_l == null:
		if not on:
			return
		fps_l = label("", 26, YELLOW, true)
		fps_l.autowrap_mode = TextServer.AUTOWRAP_OFF
		fps_l.add_theme_color_override("font_outline_color", INK)
		fps_l.add_theme_constant_override("outline_size", 8)
		fps_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(fps_l)
	fps_l.visible = on
	fps_t -= dt
	if on and fps_t <= 0.0:
		fps_t = 0.5
		fps_l.text = "%d fps" % Engine.get_frames_per_second()
		fps_l.position = Vector2(edge + 12, ui.size.y - 44)

## Görüntü kendini telefona göre ayarlar. Orta kademeden başlar; telefon rahatsa yavaşça güzelleşir, zorlanırsa hemen hafifler.
## Zorlandığı kademeye bir daha kendiliğinden çıkmaz; bulduğu kademeyi sonraki açılış için saklar.
func _adapt(dt: float) -> void:
	slow_t += dt
	slow_n += 1
	if slow_t < 1.5:
		return
	var fps := slow_n / slow_t
	slow_t = 0
	slow_n = 0
	if Game.s.get("gfx", "oto") != "oto":
		return
	# Ekran yeni açıldıysa takılma yüklemedendir, ölçülmez.
	if screen != adapt_at:
		adapt_at = screen
		low = 0
		return
	judge(fps)

## Bir buçuk saniyelik ortalamaya bakar.
func judge(fps: float) -> void:
	if Engine.max_fps == 30:
		# En hafif kademede sabit 30 kare: titremez, telefon ısınmaz.
		return
	if fps < 50:
		calm = 0
		low += 2 if fps < 30 else 1
		if low >= 3:
			low = 0
			if level == 0:
				Game.s["ust_denendi"] = true # en güzelde zorlandı, bir daha kendiliğinden çıkmaz
			best = mini(level + 1, LEVELS.size() - 1)
			if level < LEVELS.size() - 1:
				quality(level + 1)
			elif fps < 45:
				Engine.max_fps = 30
				Game.s["kare30"] = true # sonraki açılış baştan böyle: sürerken değişmesi telefonu takabiliyor
			_keep_level()
		return
	low = maxi(0, low - 1)
	if fps > cap() * 0.95:
		calm += 1
		if calm > 26 and level > best and world_kind == "town":
			calm = 0
			quality(level - 1)
			_keep_level()

func _keep_level() -> void:
	Game.s["gfx_kademe"] = [level, best]

var crashed := false # geçen sefer düzgün kapanmadı
var crash_at := "" # kapanmadan önce nerede ve kaçıncı dakikadaydı
var MARK := Kilit.at("acik2")
## Açılışta hangi kademe? Oyun geçen sefer düzgün kapanmadıysa (telefon dondu, sistem kapattı) bir kademe hafif açılır.
static func first_level(kept, ram_gb: float, crashed: bool) -> Array:
	var most := LEVELS.size() - 1
	# Hafızası okunamayan telefon zayıf sayılır.
	# Yeni telefon (8 GB ve üstü) gerçekçi görüntüyle başlar; zorlanırsa kendiliğinden iner.
	var at := 1 if ram_gb > 6.8 else (2 if ram_gb > 4.6 else 3)
	# 4 GB ve altı en hafiften başlar: Galaxy A14 sürüşe bir üst kademede saniyelerce takılarak giriyordu.
	if ram_gb > 0.0 and ram_gb < 4.2:
		at = 4
	var top := 1 if ram_gb > 4.6 else 2
	if kept is Array and kept.size() == 2:
		at = clampi(int(kept[0]), 0, most)
		top = clampi(int(kept[1]), 0, most)
	if crashed:
		at = mini(maxi(at + 1, 3), most)
		top = maxi(top, at)
	return [at, top]

## Arka plandayken ve açılışta yazmaz: dosya yoksa oyun zaten düzgün bırakılmıştır.
func _mark_here() -> void:
	if not booting and FileAccess.file_exists(MARK):
		_mark(true)

## Dosya oyun açıkken durur; içinde son görülen yer yazar. Oyun kendiliğinden kapanırsa sonraki açılışta okunur.
func _mark(on: bool, at := "") -> void:
	if not Game.autosave or not OS.has_feature("mobile"):
		return
	if on:
		var f := FileAccess.open(MARK, FileAccess.WRITE)
		if f:
			f.store_string("%s, %d. dk, kademe %d%s" % [at if at != "" else "%s/%s" % [screen, world_kind], Time.get_ticks_msec() / 60000, level + 1, ", hafıza uyarısı %d" % warned if warned else ""])
	elif FileAccess.file_exists(MARK):
		DirAccess.remove_absolute(MARK)

var warned := 0 # telefon kaç kere "hafızam doluyor" dedi
var adapt_at := ""
var low := 0
## Otomatik ayarın çıkabileceği en güzel kademe.
var best := 1

## Kademe: [en çok kaç piksel yükseklik, kenar yumuşatma, gölge uzaklığı]
const LEVELS := [[1080, Viewport.MSAA_4X, 1.0], [900, Viewport.MSAA_2X, 0.75], [700, Viewport.MSAA_2X, 0.35], [640, Viewport.MSAA_2X, 0.35], [600, Viewport.MSAA_DISABLED, 0.0]]
## Binaların ayrıntısı kademeye göre ne kadar uzağa çizilsin (World.DETAIL çarpanı).
const DETAIL := [1.0, 0.85, 0.7, 0.55, 0.36]
var shade := 1.0

func quality(n: int) -> void:
	level = clampi(n, 0, LEVELS.size() - 1)
	var vp := get_viewport()
	var win := DisplayServer.window_get_size()
	var w := float(mini(win.x, win.y))
	vp.scaling_3d_scale = clampf(LEVELS[level][0] / maxf(w, 1), 0.35, 1.0)
	vp.msaa_3d = Kit.aa(LEVELS[level][1])
	vp.mesh_lod_threshold = [1.0, 1.0, 1.0, 1.25, 1.5][level]
	shade = LEVELS[level][2]
	RenderingServer.directional_shadow_atlas_set_size(2048 if level < 2 else 1024, true)
	RenderingServer.global_shader_parameter_set("ince", 1.0 if level < 3 else 0.0)
	sun.shadow_enabled = world_kind == "town" and shade > 0
	if is_instance_valid(town):
		town.detail(DETAIL[level])
	# Parlama yalnız güçlü telefonda. O açıkken tam ekran geçiş zaten var; kapalıyken renk tonu için ayrıca açılmaz.
	World.lite = level >= 2
	if world_kind in ["town", "strip"]:
		World.daylight(env, sun, 1.0 if world_kind == "strip" else night_at, world_kind == "town")
	env.glow_enabled = level < 2
	lens.set_level(level)
	town_sky.set_shader_parameter("sade", level > 2)
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	_shadow(sun_far)

var sun_far := 210.0

func _shadow(far: float) -> void:
	sun_far = far
	sun.directional_shadow_max_distance = maxf(25, far * shade) if far < 400 else far

func gfx_settings() -> void:
	var flip := func(k: String, was: bool):
		Game.s[k] = not Game.s.get(k, was)
		Game.commit()
		if k == "kare120":
			Game.s.erase("kare30")
			Engine.max_fps = cap()
			if Game.s.kare120:
				toast("120 kare açık: daha akıcı, ama pil çabuk biter.", 3)
		gfx_settings.call_deferred()
	var pick := func(k: String, n: int):
		Game.s["gfx"] = k
		Game.commit()
		Game.s.erase("kare30")
		Engine.max_fps = cap()
		best = 0 if strong and k == "oto" else 1
		quality(n)
		_keep_level()
		toast("Görüntü ayarı değişti.")
	ask("Görüntü", "Otomatik ayar, oyun yavaşlarsa kaliteyi kendisi düşürür.", [["Otomatik", pick.bind("oto", 2)], ["En güzel görüntü", pick.bind("guzel", 0)], ["Dengeli", pick.bind("orta", 2)], ["En akıcı", pick.bind("hizli", 3)]] + ([["120 kare: " + ("açık" if Game.s.get("kare120", false) else "kapalı"), flip.bind("kare120", false)]] if fast_screen() else []) + [["Kare sayısını göster: " + ("açık" if Game.s.get("fps", false) else "kapalı"), flip.bind("fps", false)], ["Telefonumu ölç (1 dakika)", func(): Olcum.run(self)]])

func _loop(n: String) -> AudioStreamPlayer:
	var w: AudioStreamWAV = load("res://audio/loop_%s.wav" % n)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = w.data.size() / 2
	var p := AudioStreamPlayer.new()
	p.stream = w
	add_child(p)
	return p

## Sürekli sesin şiddeti; sıfırda susar.
func _level(p: AudioStreamPlayer, v: float) -> void:
	if v < 0.03 or not Game.s.sound:
		p.stop()
		return
	p.volume_db = linear_to_db(clampf(v, 0, 1)) - 4
	if not p.playing:
		p.play()

func _font(w: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = preload("res://fonts/Baloo2.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
	return f

func play(n: String) -> void:
	if n in ["door_open", "door_close"] and cur.has("model"):
		sounds[n].pitch_scale = Voice.trait_of(cur.model).door
	if Game.s.sound:
		sounds[n].play()

## Kendi kornan: trafiğin kısık ve değişik korna ayarını geri alır.
func horn() -> void:
	sounds.korna.stream = Voice.horn_of(cur.get("model", ""))
	sounds.korna.pitch_scale = 1.0
	sounds.korna.volume_db = 0.0
	play("korna")
	yuva.answer(2)

# --- 3D sahne ---
func _scene() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	photo_sky.panorama = load("res://env/site.hdr")
	env.sky.sky_material = photo_sky
	town_sky.shader = load("res://scripts/gok.gdshader")
	town_sky.set_shader_parameter("day", load("res://env/gok.hdr"))
	town_sky.set_shader_parameter("stars", load("res://env/gece.jpg"))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Baştan böyle: sonradan değişirse motor içerideki bütün malzemeleri yeniden hazırlar.
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_sun_scatter = 0.0015
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, 0.6, 0)
	sun.light_color = Color("fff0d8")
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_shadow(210)
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 48
	add_child(cam)
	lens = Mercek.new()
	add_child(lens)
	lens.setup(cam)
	thumb_vp = SubViewport.new()
	thumb_vp.size = Vector2i(360, 230)
	thumb_vp.own_world_3d = true
	thumb_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	thumb_vp.msaa_3d = Viewport.MSAA_4X # tek karelik, tam boy ve ayarsız: hafıza kaçırmaz (bkz. Kit.aa)
	var tc := Camera3D.new()
	tc.fov = 24
	var te := env.duplicate()
	te.background_mode = Environment.BG_COLOR
	te.adjustment_enabled = false
	te.glow_enabled = false
	te.background_color = Color("bcd0cd")
	tc.environment = te
	thumb_vp.add_child(tc)
	var tl := DirectionalLight3D.new()
	tl.rotation = Vector3(-0.8, 0.5, 0)
	tl.light_energy = 0.6
	thumb_vp.add_child(tl)
	add_child(thumb_vp)
	tc.look_at_from_position(Vector3(7, 3.0, 8.2), Vector3(0, 0.68, 0))

func set_world(kind: String) -> void:
	if kind == world_kind:
		return
	world_kind = kind
	if world and world == town:
		town.visible = false
		town.city.sleep()
	elif is_instance_valid(world):
		if world.salon and kind == "town" and town and town.gate:
			town.gate.take(world.salon)
		world.queue_free()
	if kind == "town":
		# Mahalle bir kere kurulur, sonra yalnızca gizlenip gösterilir.
		if town == null:
			town = World.new()
			add_child(town)
			town.town()
			town.detail(DETAIL[level])
			town.gate.moved.connect(blind_sound)
			town.city.honked.connect(func(at: Vector3, model: String):
				var d := at.distance_to(cam.global_position)
				if d < 45 and screen in ["drive", "walk"]:
					ortam.shot(Voice.horn_of(model), at, -3.0, randf_range(0.96, 1.04)))
			town.rules.flashed.connect(_radar_flash)
			town.rules.papers = func(): return Bakim.check(cur) if trip != "test" else {}
			town.rules.fined.connect(_fined)
			town.city.banged.connect(func(at: Vector3):
				var d := cam.global_position.distance_to(at)
				if d < 90 and where == "out":
					ortam.shot(sounds.carpma.stream, at, 4.0))
		town.visible = true
		town.front()
		town.loose.heard = thud
		town.loose.settle()
		world = town
	else:
		world = World.new()
		add_child(world)
		if kind == "usta":
			kind = "garage" # ışığı ve yansıması garajla aynı
			world.garage(3)
		elif kind == "depot":
			world.depot(Game.s.lots)
		else:
			world.call(kind)
		if world_kind == "garage" and town and town.gate:
			world.salon.take(town.gate)
	sun.shadow_enabled = kind == "town" and shade > 0
	RenderingServer.global_shader_parameter_set("car_env", load("res://env/yansima_%s.jpg" % {"town": "sokak", "strip": "sokak", "garage": world.photo, "room": world.photo}.get(kind, world.photo if world.ic else "depo")))
	RenderingServer.global_shader_parameter_set("car_env_gain", {"town": 1.0, "strip": 0.3, "garage": 1.0, "room": 1.0}.get(kind, 1.0 if world.ic else 1.8))
	if kind == "town":
		night_at = Game.night()
		World.daylight(env, sun, night_at)
		Cami.glow(get_tree(), night_at)
		Ic.tone(get_tree(), env)
		env.sky.sky_material = town_sky
		return
	RenderingServer.global_shader_parameter_set("night", Game.night() if kind in ["cami", "kilise"] else 0.0)
	RenderingServer.global_shader_parameter_set("lamba", 0.0)
	RenderingServer.global_shader_parameter_set("hava", Vector4.ZERO)
	Human.rain = false
	sun.light_color = Color("fff0d8")
	if kind == "strip":
		World.daylight(env, sun, 1.0, false)
		env.sky.sky_material = town_sky
		return
	env.sky.sky_material = photo_sky
	env.adjustment_enabled = false
	RenderingServer.global_shader_parameter_set("canli", 1.0)
	photo_sky.panorama = load("res://env/%s.hdr" % world.photo)
	env.sky_rotation = Vector3.ZERO
	env.fog_enabled = false
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 1.0
	env.tonemap_exposure = 1.0
	if world.salon or world.ic: # pişmiş ışık fotoğraf gibi geniş aralıklıdır; yumuşak ton ister
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.tonemap_exposure = 1.15
	env.background_energy_multiplier = 1.0
	env.ambient_light_energy = world.glow
	sun.rotation = Vector3(-0.95, 0.6, 0)
	sun.light_energy = {"garage": 0.45, "room": 0.35, "depot": 0.75}.get(kind, 0.3)

## Sokaktaki bir arabayı devralır (binince).
func adopt(n: Car, c: Dictionary) -> void:
	show_car({})
	if n:
		add_child(n)
		car_node = n
		car_id = c.id
	else:
		show_car(c)

func pin_clear() -> void:
	for n in pins.get_children():
		pins.remove_child(n)
		n.queue_free()

func home() -> void:
	if where == "out":
		outside.enter()
	elif where == "mech":
		if bay in Game.s.garage:
			go("mechanic", bay)
		else: # liftteki araba telefondan satıldı
			outside.enter(outside.place_at("mechanic") + Vector3(0, 0, 1.4), PI)
	else:
		go("room")

func show_car(c: Dictionary) -> void:
	# Satıcının arabası ödünç gösterilir, silinmez.
	if not is_instance_valid(car_node) or car_node.get_parent() != self:
		car_node = null
		car_id = -1
	if c.is_empty():
		if car_node:
			car_node.queue_free()
		car_node = null
		car_id = -1
		return
	if car_id == int(c.id) and car_node and car_node.get_parent() == self:
		car_node.refresh(c)
		if screen != "drive":
			car_node.transform = Transform3D.IDENTITY
			car_node.chassis.rotation = Vector3.ZERO
			car_node.remove_meta("tilt")
			Sofor.leave(car_node)
			car_node.lights(false, false)
			car_node.cockpit(false)
			car_node.cabin_light(false)
			car_node.smoke.emitting = false
		return
	if car_node:
		car_node.queue_free()
	car_node = Car.new().build(c)
	add_child(car_node)
	car_id = c.id

func _process(dt: float) -> void:
	if booting:
		return
	_frame(dt)
	lens.mirror((world.salon if world.salon else world.ic) if is_instance_valid(world) and world_kind != "town" else null)

func _frame(dt: float) -> void:
	if Game.autosave:
		_adapt(dt)
	_fps(dt)
	_clock(dt)
	ortam.step(dt)
	yagis.step(dt)
	_pack_ads(dt)
	if Konus.place != "" and not hears(Konus.place):
		Konus.hush()
	guide.step(dt)
	if screen == "tanit":
		guide.step_film(dt)
		_place(ui.size)
		return
	if styler.kind != "":
		styler.step(dt)
		_place(ui.size)
		return
	if screen == "race":
		race.step(dt)
		_place(ui.size)
		return
	Game.driven = int(cur.id) if screen == "drive" and drive and not cur.is_empty() else -1
	if Game.driven >= 0:
		Game.drive_at = drive.pos
	if not ride.is_empty():
		_ride_step(dt)
		_place(ui.size)
		return
	if screen == "drive":
		_drive_step(dt)
		_place(ui.size)
		_pins()
		return
	if where == "out" and screen in OUT:
		if visit.busy():
			visit.step(dt)
		else:
			outside.step(dt)
		_place(ui.size)
		_pins()
		return
	if screen in ["cami", "abdest", "kilise"]:
		(kilise if screen == "kilise" else cami).step(dt)
		_place(ui.size)
		return
	if screen in ["kafe", "kuafor", "bulusma"]:
		social.step(dt)
		_place(ui.size)
		return
	if screen in ["dugun", "ev"]:
		yuva.step(dt)
		_place(ui.size)
		return
	if screen in ["parts", "bank", "scrap"]:
		places.step(dt)
		_place(ui.size)
		_pins()
		return
	if world_kind == "room" and where == "in":
		if screen == "room":
			room.step(dt)
			_pins()
		_place(ui.size)
		return
	if not auc.is_empty():
		_auction_step(dt)
	if screen == "job":
		work.step(dt)
		if stage != Vector3.ZERO:
			_wash_view(dt)
			return
	elif yaw_to < 99.0:
		# Denenen parça hangi yandaysa araba o yanından gösterilir.
		yaw = lerp_angle(yaw, yaw_to, minf(1, dt * 5))
		pitch = lerpf(pitch, 0.22, minf(1, dt * 5))
		if absf(angle_difference(yaw, yaw_to)) < 0.01:
			yaw_to = 99.0
	elif auto_turn:
		yaw += dt * 0.16
	if where == "mech" and is_instance_valid(places.folk):
		places.folk.step(dt)
	_place(ui.size)
	var hall: Salon = world.salon if world_kind in ["garage", "usta"] else null
	if hall:
		cam.fov = 48.0
		hall.step(dt)
	var need := (maxf(car_node.half, 2.2) + 0.3 if car_node else 2.45) / _half_width()
	dist = maxf(3.4, clampf(need + 0.9, 7.0, 13.5) * pinch)
	if screen == "depot":
		var x := lot_i * 5.0
		cam_at = cam_at.lerp(Vector3(x, 0, 0), minf(1, dt * 4)) if cam_at.distance_to(Vector3(x, 0, 0)) < 40 else Vector3(x, 0, 0)
		cam.position = cam_at + Vector3(-1.2, 2.0, 8.6)
		cam.look_at(cam_at + Vector3(0, 1.5, -1))
	else:
		# Parçaya yaklaşma ve geri çekilme yumuşak olsun.
		var to: Vector3 = focus if focus != null else Vector3(0, 0.6, 0)
		zoom = lerpf(zoom, focus_dist if focus != null else dist, minf(1, dt * 5))
		cam_to = cam_to.lerp(to, minf(1, dt * 5))
		dist = zoom
		var p := Vector3(cos(yaw) * cos(pitch), sin(pitch), sin(yaw) * cos(pitch)) * dist
		cam.position = p + cam_to
		cam.position.y = maxf(cam.position.y, 0.25)
		cam.look_at(cam_to)
	frame(dist)
	if hall:
		_indoors(hall)
		if world_kind == "garage":
			hall.fill(car_id)
	world.cull(cam.position)
	_pins()

## Bakım kamerası garajın duvarından dışarı çıkmaz: duvara dayanınca yaklaşır, görüş genişler.
func _indoors(hall: Salon) -> void:
	var want := dist
	for i in 3:
		var eye := cam.global_position + cam.global_basis.x * cam.h_offset
		var q := Salon.SPOT * eye
		var k := q.clamp(hall.lo + Vector3(0.7, 0.2, 0.9), hall.hi - Vector3(0.5 if hall.stage > 1 else 0.9, 0.9, 0.45))
		if k.distance_to(q) < 0.02:
			break
		var p: Vector3 = Salon.SPOT.affine_inverse() * k - cam.global_basis.x * cam.h_offset
		var d := maxf(1.2, p.distance_to(cam_to))
		cam.position = p
		cam.look_at(cam_to)
		cam.fov = clampf(rad_to_deg(2 * atan(tan(deg_to_rad(24)) * want / d)), 48.0, 66.0)
		frame(d)
	# Bakışın önüne giren park etmiş araba o an çizilmez.
	var a := cam.global_position
	for id in hall.cars:
		var q: Vector3 = hall.cars[id].global_position + Vector3(0, 0.7, 0)
		hall.cars[id].visible = q.distance_to(Geometry3D.get_closest_point_to_segment(q, a, cam_to)) > 2.5 and q.distance_to(a) > 4.4

## Sürerek girince araba bakım yerine kendi yanaşır, kepenk arkasından iner; sonra bakım ekranı açılır.
var roll := {}
func _roll_in() -> void:
	drive.set_velocity(Vector2.ZERO)
	pad.visible = false
	act.visible = false
	sounds.engine.stop()
	roll = {"t": 0.0, "from": drive.pos, "angle": drive.angle}

func _roll_step(dt: float) -> void:
	roll.t += dt
	var gate := town.gate
	var a := 1.0 - pow(1.0 - clampf(roll.t / 1.4, 0, 1), 2.0)
	var to: Transform3D = Transform3D(Basis.IDENTITY, Salon.AT) * Salon.SPOT
	drive.pos = (roll.from as Vector2).lerp(Vector2(to.origin.x, to.origin.z), a)
	drive.angle = lerp_angle(roll.angle, PI / 2, a)
	car_node.position = Vector3(drive.pos.x, Salon.AT.y, drive.pos.y)
	car_node.rotation = Vector3(0, drive.angle, 0)
	if roll.t > 0.5:
		gate.want = [false, false]
	gate.step(dt)
	# İçeriden, kapanan kepenge doğru bakış.
	cam.h_offset = 0
	cam.v_offset = 0
	cam.near = 0.05
	cam.fov = 62
	var b := smoothstep(0.0, 2.6, roll.t)
	cam.look_at_from_position(to * Vector3(4.4, 1.55, lerpf(2.6, 3.0, b)), to * Vector3(-0.6, 0.75, 0))
	if roll.t > 1.0 and gate.lift == [0.0, 0.0]:
		roll = {}
		pad.visible = true
		cur.erase("gal")
		cur["nose"] = true
		play("good")
		Game.commit()
		go("garage", cur)

## Kepenk motorunun sesi.
## Hava değişti: sokağın ışığı, göğü, sisi yeniden kurulur.
func repaint() -> void:
	if world_kind == "town":
		World.daylight(env, sun, night_at)
		Ic.tone(get_tree(), env)
		if not world.leaves.is_empty(): # yalnız geniş yapraklılar sararır
			world.leaves[0].set_shader_parameter("guz", Hava.autumn())
		if world.dag:
			world.dag.season()

func blind_sound(up: bool) -> void:
	sounds.kepenk.pitch_scale = 1.04 if up else 0.94
	play("kepenk")

func _pins() -> void:
	var vs := ui.size
	for b in pins.get_children():
		var w: Vector3 = b.get_meta("pos")
		b.visible = not cam.is_position_behind(w) and not (b.has_meta("reach") and (Vector2(w.x, w.z).distance_to(Vector2(outside.pos.x, outside.pos.z)) > b.get_meta("reach") or not outside.peek.is_empty()))
		b.position = cam.unproject_position(w) * vs / Vector2(get_viewport().get_visible_rect().size) - b.size / 2
		b.position.x = clampf(b.position.x, 8, vs.x - b.size.x - 8)
	# Üst üste binen etiketleri dikey olarak ayır.
	var ps := pins.get_children()
	ps.sort_custom(func(a, b): return a.position.y < b.position.y)
	for i in ps.size():
		for j in i:
			if ps[i].get_rect().grow(5).intersects(ps[j].get_rect()):
				ps[i].position.y = ps[j].position.y + ps[j].size.y + 8

## Sağ panelin genişliği; dar ekranda sahneye de yer kalsın.
func sheet_w() -> float:
	return ui.size.x - edge * 2 if screen in SHOP else clampf(ui.size.x * 0.44, 820, 960)

## Panelden arta kalan genişlik.
func free_w() -> float:
	return ui.size.x - (sheet_w() + edge if sheet.visible else 0.0)

## Bir metre ötede, panelin solunda kalan yarım genişlik.
func _half_width() -> float:
	return tan(deg_to_rad(cam.fov / 2)) * free_w() / maxf(ui.size.y, 1)

## Baktığımız şey (d metre ötede) panelin arkasında kalmasın, boş alanın ortasında dursun.
func frame(d: float) -> void:
	cam.v_offset = 0
	cam.h_offset = tan(deg_to_rad(cam.fov / 2)) * d * (ui.size.x - free_w()) / maxf(ui.size.y, 1)

## Para kutusu solda, panel sağda. Metin satırları kesinleşince her karede yerine oturur.
func _place(vs: Vector2) -> void:
	hud.position = Vector2(edge, 14)
	shop_b.visible = screen in ["walk", "room", "garage"]
	hud.size = Vector2(800 if shop_b.visible else 660, 0)
	var w := sheet_w()
	var room_y := vs.y - 28 - 52 - (foot.get_combined_minimum_size().y + 18 if foot.get_child_count() > 0 else 18.0)
	scroll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, room_y)
	sheet.size = Vector2(w, 0)
	sheet.position = Vector2(vs.x - w - edge, vs.y - sheet.size.y - 14)
	var left := hud.position.x + (hud.size.x if screen in ["walk", "room"] else (440.0 if screen == "drive" else 0.0))
	var right := vs.x - edge - (500.0 if screen == "drive" else 290.0) if not sheet.visible else free_w() - 20
	var below := guide.tall()
	toast_l.size = Vector2(clampf(right - left - 40, 420, 900), 0)
	toast_l.position = Vector2((left + right - toast_l.size.x) / 2, (24.0 if screen in ["walk", "room"] else hud.size.y + 34) + below)
	if note_b.visible:
		note_b.position = Vector2(edge + (440 if screen == "drive" else 0), hud.size.y + 24 + (below if not screen in ["walk", "room"] else 0.0))
		note_b.size = Vector2(700, 0)

## İki parmakla yakınlaşma.
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = e.position
		else:
			touches.erase(e.index)
	elif e is InputEventScreenDrag and touches.has(e.index):
		if touches.size() == 2 and screen in ["hurda", "garage", "work", "paint", "catalog", "sell", "plate", "isik", "mechanic"]:
			var o: Vector2 = touches.values()[0] if touches.keys()[1] == e.index else touches.values()[1]
			pinch = clampf(pinch * touches[e.index].distance_to(o) / maxf(20, e.position.distance_to(o)), 0.42, 1.25)
		touches[e.index] = e.position

func _unhandled_input(e: InputEvent) -> void:
	if modal.visible or not ride.is_empty() or (where == "out" and screen in OUT and screen != "hurda") or touches.size() > 1 or screen in ["room", "race", "parts", "bank", "cami", "abdest", "kilise", "kafe", "kuafor", "bulusma", "dugun", "ev"]:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		pinch = clampf(pinch * (0.93 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.07), 0.42, 1.25)
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if screen == "job":
			if e.pressed:
				work.press(e.position)
			else:
				work.release()
		elif e.pressed:
			press_at = e.position
		elif press_at.distance_to(e.position) < 22:
			tap_part(e.position)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if screen == "job":
			work.drag(e.position, e.relative)
		elif screen in ["depot", "drive"]:
			pass
		else:
			auto_turn = false
			yaw_to = 99.0
			yaw += e.relative.x * 0.006
			pitch = clampf(pitch + e.relative.y * 0.004, 0.08, 0.95)

## Dünya noktasının arayüz koordinatı ve tersi.
func screen_at(w: Vector3) -> Vector2:
	return cam.unproject_position(w) * ui.size / Vector2(get_viewport().get_visible_rect().size)

## Ekrandaki noktanın altında arabanın hangi parçası var?
func pick(p: Vector2) -> Dictionary:
	if car_node == null:
		return {}
	var from := cam.project_ray_origin(p)
	var q := PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(p) * 40)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty() or not h.collider.has_meta("part"):
		return {}
	var inv := car_node.chassis.global_transform.affine_inverse()
	return {"part": h.collider.get_meta("part"), "pos": inv * h.position, "normal": (inv.basis * h.normal).normalized()}

## Parçaya dokununca o parça oynar: kapı, kaput, bagaj, far, teker.
func tap_part(p: Vector2) -> void:
	if screen == "hurda":
		places.tap_wreck(p)
		return
	if screen == "walk" and outside.near.get("car") != null:
		car_node = outside.near.car
		cur = outside.near.c
	elif not screen in ["garage", "work", "sell"] or where == "mech" or not is_instance_valid(car_node):
		return
	car_node.solid()
	await get_tree().physics_frame
	var h := pick(p)
	if h.is_empty() or not is_instance_valid(car_node):
		return
	var part: String = h.part
	if car_node.can_open(part):
		var on: bool = not car_node.opened.get(part, false)
		car_node.open_part(part, on)
		play("door_open" if on else "door_close")
		if on and car_node.is_luggage(part) and screen == "garage":
			match Game.trunk_find(cur):
				-2:
					pass
				-1:
					toast("Bagaj boş, bir tek stepne var.")
				var i:
					play("cash")
					toast("Bagajdan çıktı: %s! Sattın, %s." % [Data.LOOT[i][0].to_lower(), Data.money(Data.LOOT[i][1])], 3.2)
	elif part.begins_with("lamp"):
		var on: bool = not car_node.get_meta("beam", false)
		car_node.headlights(on)
		play("click")
		if on and "lamp" in cur.defects:
			toast("Farın biri yanmıyor, kırık.")
	elif part.begins_with("wheel") and screen in ["garage", "work"]:
		if Game.missing("wheel") != "":
			toast("Teker sökmek için %s lazım. Yedek parçacıda satılıyor." % Data.ITEMS[Game.missing("wheel")].name.to_lower(), 3)
			return
		ask("Teker", "Krikoya alıp bu tekeri sökelim mi? Lastik, balata ve jant buradan değişir.", [["Sökelim", func(): work.unbolt("wheel", cur, part)], ["Kalsın", Callable()]])

# --- Arabaya binme ---
func enter_car(then: Callable) -> void:
	focus = null
	car_node.close_all()
	car_node.open_part("doorl", true)
	play("door_open")
	sheet.visible = false
	# Binerken başka bir şeye basılamaz; yoksa araba ekrandan gider, biniş yarıda kalır.
	hud.visible = false
	note_b.visible = false
	outside.hide()
	pin_clear()
	ride = {"t": 0.0, "from": cam.global_transform, "then": then, "shut": false}

func _ride_step(dt: float) -> void:
	if not is_instance_valid(car_node):
		ride = {}
		home()
		return
	ride.t += dt
	var s := car_node.eye()
	var door := Transform3D(Basis.IDENTITY, Vector3(s.x - 0.35, s.y + 0.3, -car_node.extent.z - 1.5)).looking_at(s + Vector3(0.3, -0.3, 0))
	var seat := Transform3D(Basis.IDENTITY, s).looking_at(s + Vector3(1, -0.12, 0))
	var g := car_node.chassis.global_transform
	cam.h_offset = lerpf(cam.h_offset, 0, minf(1, dt * 6))
	if ride.t < 0.9:
		cam.global_transform = ride.from.interpolate_with(g * door, smoothstep(0.0, 0.9, ride.t))
	else:
		cam.global_transform = (g * door).interpolate_with(g * seat, smoothstep(0.9, 1.7, ride.t))
		cam.fov = lerpf(cam.fov, 56, minf(1, dt * 4))
		car_node.cockpit(true)
		car_node.cabin_light(true)
	if ride.t > 1.6 and not ride.shut:
		ride.shut = true
		car_node.open_part("doorl", false, 0.35)
		play("door_close")
	if ride.t > 2.7:
		var cb: Callable = ride.then
		ride = {}
		cb.call()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and not Game.s.is_empty() and Game.autosave:
		keep_place()
		Kilit.settle() # telefon oyunu her an kapatabilir: kayıt diske inmeden arka plana geçilmez
		_mark(false)
	elif what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_mark(true)
		Game.s.erase("yer")
		slow_t = 0
		slow_n = 0
	elif what == NOTIFICATION_OS_MEMORY_WARNING and is_node_ready() and Game.autosave:
		# Telefonun hafızası doluyor: resimler atılır, görüntü bir kademe hafifler.
		warned += 1
		_mark_here()
		thumbs.clear()
		if level < LEVELS.size() - 1 and Game.s.get("gfx", "oto") == "oto":
			best = level + 1
			quality(level + 1)
			_keep_level()

func back() -> void:
	if modal.visible:
		return
	if harita.visible:
		harita.close()
	elif screen == "tanit":
		guide.done()
	elif screen == "kim":
		guide.trailer()
	elif screen == "drive":
		_drive_quit()
	elif not auc.is_empty():
		toast("Mezat sürüyor, çıkamazsın!")
	elif not ride.is_empty():
		pass
	elif screen == "job":
		work.quit()
	elif screen in ["work", "paint"]:
		if screen == "paint" or where == "in":
			go("garage" if screen == "work" else "work")
		else:
			go("mechanic")
	elif screen in ["engines", "exhausts", "plate", "rimshop", "kits", "isik"]:
		if screen == "isik":
			remove_meta("glow_of")
			car_node.night_lights(false)
			car_node.refresh(cur)
		go("work")
	elif screen == "atolye":
		go("walk")
	elif screen in ["apps", "tools"]:
		home()
	elif screen in ["msgs", "bankapp", "road", "raceapp", "deals", "estate", "reviews", "sevgili", "hikaye", "gorev", "zirve", "dava", "hesap", "evrak", "hava"] or screen == "gallery" and get_meta("gal_from", "") == "apps":
		go("apps")
	elif screen == "gallery":
		home()
	elif screen == "hurda":
		places.leave_wreck()
	elif screen == "zincir":
		if is_instance_valid(outside.work):
			outside.work.close()
		else:
			go("walk")
	elif screen == "fiyat":
		phone.leave_price()
	elif screen == "store":
		if get_meta("store_from", "apps") == "":
			home()
		else:
			go(get_meta("store_from", "apps"))
	elif screen == "pack":
		go(get_meta("pack_from", "store"))
	elif screen == "friends":
		go("cokoyuncu" if get_meta("friends_from", "") == "online" else "raceapp")
	elif screen == "cokoyuncu":
		go("apps")
	elif screen == "tabela":
		go("estate")
	elif screen == "giyim":
		styler.draft = {}
		go("apps" if get_meta("wear_from", "apps") == "apps" else "kart")
	elif screen == "kart":
		go("cokoyuncu" if styler.other.is_empty() else "kartlar")
	elif screen == "kartlar":
		go("cokoyuncu")
	elif screen == "thread":
		go("msgs")
	elif screen in ["parts", "bank", "scrap", "report"]:
		places.leave()
	elif screen == "mechanic":
		leave_bay()
	elif screen == "garage":
		go("room")
	elif screen in ["cami", "abdest"]:
		cami.leave()
	elif screen == "kilise":
		kilise.leave()
	elif screen == "lunapark":
		town.park.leave()
	elif screen == "ev":
		if yuva.phase == "":
			yuva.leave()
	elif screen == "dugun":
		toast("Düğününden kaçılmaz!")
	elif screen in ["kafe", "kuafor"]:
		social.leave()
	elif screen == "bulusma":
		if social.stage in ["siparis", "son", "evet"]:
			social._stop()
	elif screen == "race":
		race.quit()
	elif screen == "haggle":
		outside.leave_talk()
	elif screen in ["visit", "deal"]:
		if visit.phase in ["look", "talk"]:
			visit.end()
	elif screen in ["ad", "sell", "buyers"] and (where != "in" or screen == "ad"):
		go("market")
	elif screen == "chat":
		go("ad")
	elif screen == "vin":
		phone.back_vin()
	elif screen == "market":
		go("apps")
	elif screen in ["sell", "buyers"]:
		go("garage")
	elif screen in ["catalog", "depot"]:
		home()
	else:
		ask("Oyundan çık", "Kaydın hazır, kaldığın yerden devam edersin.", [["Çık", func():
			keep_place()
			Kilit.settle()
			_mark(false) # düğmeyle çıkınca arka plan haberi gelmeyebilir: çökmüş sanılıp görüntü düşürülmesin
			get_tree().quit()], ["Kal", Callable()]])

# --- Arayüz parçaları ---
func style(c: Color, r := 26, pad := 24) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(pad)
	return s

func label(t: String, size := 34, c := INK, heavy := false) -> Label:
	var l := Label.new()
	l.text = Soz.k(t)
	l.add_theme_font_override("font", bold if heavy else font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_constant_override("line_spacing", -8)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func button(t: String, cb: Callable, c := PETROL, on := true) -> Button:
	var b := Button.new()
	b.text = Soz.k(t)
	b.disabled = not on
	b.custom_minimum_size = Vector2(0, 108)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_font_override("font", bold)
	b.add_theme_font_size_override("font_size", 36)
	var fg := INK if c.get_luminance() > 0.45 else CREAM
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.45))
	b.add_theme_stylebox_override("normal", style(c, 22, 18))
	b.add_theme_stylebox_override("hover", style(c, 22, 18))
	b.add_theme_stylebox_override("pressed", style(c.darkened(0.2), 22, 18))
	b.add_theme_stylebox_override("disabled", style(Color("d8cfba"), 22, 18))
	b.pressed.connect(func():
		play("click")
		# Ertele: çağrı bu düğmeyi ekrandan silebilir.
		cb.call_deferred())
	return b

func row(items: Array, gap := 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	for i in items:
		h.add_child(i)
	return h

func card(items: Array, c := Color("fffdf7")) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(c, 24, 22))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	for i in items:
		v.add_child(i)
	return p

func _layout() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 1
	add_child(cl)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(ui)
	if OS.has_feature("mobile"):
		var win := DisplayServer.window_get_size()
		var safe := DisplayServer.get_display_safe_area()
		edge = clampf(maxf(safe.position.x, win.x - safe.end.x) * 1080.0 / maxf(win.y, 1) + 12, 24, 160)
	pins = Control.new()
	pins.set_anchors_preset(Control.PRESET_FULL_RECT)
	pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(pins)
	foam = Foam.new()
	foam.set_anchors_preset(Control.PRESET_FULL_RECT)
	foam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(foam)

	hud = PanelContainer.new()
	var hs := style(Color(PETROL, 0.93), 28, 20)
	hs.content_margin_top = 10
	hs.content_margin_bottom = 14
	hud.add_theme_stylebox_override("panel", hs)
	ui.add_child(hud)
	cash_l = label("", 46, YELLOW, true)
	cash_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	info_l = label("", 26, CREAM)
	info_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	info_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar = _bar(YELLOW, 8)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	var gear := button("Ayar", settings, Color("1f5a63"))
	gear.size_flags_horizontal = Control.SIZE_FILL
	gear.custom_minimum_size = Vector2(108, 68)
	gear.autowrap_mode = TextServer.AUTOWRAP_OFF
	gear.add_theme_font_size_override("font_size", 27)
	shop_b = button("Mağaza", func():
		if modal.visible or not auc.is_empty() or not ride.is_empty() or booting:
			return
		set_meta("store_from", "garage" if screen == "garage" else "")
		go("store"), YELLOW)
	shop_b.size_flags_horizontal = Control.SIZE_FILL
	shop_b.custom_minimum_size = Vector2(132, 68)
	shop_b.autowrap_mode = TextServer.AUTOWRAP_OFF
	shop_b.add_theme_font_size_override("font_size", 27)
	hv.add_child(row([cash_l, info_l, shop_b, gear]))
	hv.add_child(bar)
	hud.add_child(hv)

	sheet = PanelContainer.new()
	var ss := style(CREAM, 36, 26)
	sheet.add_theme_stylebox_override("panel", ss)
	ui.add_child(sheet)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 18)
	sheet.add_child(sv)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 14
	sv.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	scroll.add_child(body)
	foot = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 16)
	sv.add_child(foot)

	pad = Pad.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.visible = false
	pad.edge = edge
	ui.add_child(pad)
	act = button("", func(): _drive_act(), YELLOW)
	pad.add_child(act)
	quit_b = _tus("tow", "Çekici", _drive_quit)
	pad.add_child(quit_b)
	cabin_b = _tus("view", "İçeriden", func():
		cabin = not cabin
		if not cabin:
			car_node.refresh(cur))
	pad.add_child(cabin_b)
	out_b = _tus("out", "Arabadan in", func(): outside.get_out())
	out_b.lit = true
	pad.add_child(out_b)
	horn_b = _tus("horn", "Korna", horn)
	pad.add_child(horn_b)
	air_b = _tus("air", "Yere indir", func(): _air(cur, posmod(cur.get("air", 1) - 1, 3)))
	pad.add_child(air_b)
	dials = Dials.new()
	dials.font = bold
	dials.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(dials)
	gyro_b = _tus("gyro", "Jiroskop", func(): set_gyro(not pad.gyro))
	gyro_b.col = Color("4be07a")
	pad.add_child(gyro_b)
	four_b = _tus("four", "4x4", _four)
	pad.add_child(four_b)
	ctl = Cabin.new()
	pad.add_child(ctl)
	ctl.setup(self)
	pad.move_child(ctl, 0)
	pad.gyro = Game.s.get("gyro", false)
	pad.flip = Game.s.get("flip", false)

	outside.build(ui)
	Gorev.me = func(): return harita.me()
	toast_l = label("", 36, CREAM, true)
	toast_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_l.add_theme_stylebox_override("normal", style(Color(INK, 0.93), 24, 22))
	toast_l.modulate.a = 0
	ui.add_child(toast_l)

	note_b = button("", func():
		note_b.visible = false
		if screen == "drive":
			toast("Direksiyondayken mesaj yok! Kenara çek, in.")
			return
		phone.open_t = note_b.get_meta("q")
		go("thread"), Color("2f6fd0"))
	note_b.visible = false
	note_b.autowrap_mode = TextServer.AUTOWRAP_OFF
	note_b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	note_b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	note_b.custom_minimum_size.y = 76
	note_b.add_theme_font_size_override("font_size", 29)
	ui.add_child(note_b)
	modal = ColorRect.new()
	modal.color = Color(INK, 0.6)
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.visible = false
	guide = Guide.new()
	guide.m = self
	ui.add_child(guide)
	guide.build()
	harita = Harita.new()
	harita.build(self)
	ui.add_child(harita)
	ui.add_child(modal)

## Dört çeker kolu: arka çeker, 4x4, ağır vites. Ağır vitese ancak yavaşken geçilir.
func _four() -> void:
	var to := (drive.mode + 1) % 3
	if to == 2 and drive.kmh() > 15:
		to = 0
		toast("Ağır vites için yavaşla.")
	drive.mode = to
	cur["cekis"] = to
	play("disli")
	if to == 1:
		_feel("dort", "Dört teker de çekiyor: kaygan yolda ve yokuşta tutunur. Ama fren mesafesi kısalmaz!")
	elif to == 2:
		_feel("agir", "Ağır vites: çok güçlü çeker ama yavaş gider. Karlı dik yokuş için.")

func _tus(k: String, t: String, f: Callable) -> Tus:
	var b := Tus.new().setup(k, t)
	b.pressed.connect(func():
		ctl.say("dugme", -8)
		f.call())
	return b

func _bar(c: Color, h: int) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.001
	b.custom_minimum_size.y = h
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", style(Color(0.5, 0.5, 0.5, 0.3), h / 2, 0))
	b.add_theme_stylebox_override("fill", style(c, h / 2, 0))
	return b

func _hud() -> void:
	guide.c_t = 0.0
	cash_l.text = Data.money(Game.s.cash)
	info_l.text = "%s %s, %d°\nSeviye %d, %s" % [Data.DAYS[Game.weekday()], Game.clock(Game.s.time), roundi(Hava.degrees()), Game.level(), Game.rank()]
	bar.value = Game.level_progress()

# --- Saat ---
## Oyunda iki saniye bir dakikadır: sabah 8'den gece 2'ye 36 dakika, iki vakit arası en az 3 dakika. Pencere açıkken ve elle iş yaparken durur.
const SPEED := 0.5
var minute := -1
var night_at := 0.0
var veil: Control

func _clock(dt: float) -> void:
	ezan.run(dt)
	note_t -= dt
	if note_b.visible and (note_t <= 0 or not screen in CALM + ["drive"]):
		note_b.visible = false
	if modal.visible or veil or screen in ["race", "job", "bank", "parts", "cami", "abdest", "kilise", "kafe", "kuafor", "bulusma", "dugun", "ev", "tanit", "kim"] or not ride.is_empty():
		return
	ezan.step(dt)
	Game.tick(dt * SPEED * ezan.pace())
	if int(Game.s.time) != minute:
		minute = int(Game.s.time)
		_hud()
		if town:
			town.set_clock(minute)
	if world_kind == "town" and absf(Game.night() - night_at) > 0.012:
		night_at = Game.night()
		World.daylight(env, sun, night_at)
		Ic.tone(get_tree(), env)
		Cami.glow(get_tree(), night_at)
	if screen in CALM + ["drive"] and not Gunluk.news.is_empty():
		play("cash")
		ask("Aferin usta!", Gunluk.news.pop_front(), [["Bereket versin", Callable()]])
		_hud()
	elif screen in CALM and Game.level() > Game.s.level_seen:
		_level_up()
	elif not hurt.is_empty() and _hurt_step(dt):
		pass
	elif screen in CALM and Story.due() >= 0:
		_story(Story.due())
	elif screen in CALM and not Game.open_cases().is_empty() and Game.open_cases().any(func(q): return not q.told):
		_sued(Game.open_cases().filter(func(q): return not q.told)[0])
	elif screen in CALM and not Tamir.call_due().is_empty():
		_usta_call(Tamir.call_due())
	elif screen in CALM and Hurda.call_due() != "":
		_seref_call(Hurda.call_due())
	elif screen in CALM and not guide.active() and Story.call_due() >= 0: # önce ilk günün görevleri bitsin
		_saga_call(Story.call_due())
	elif Game.s.time >= Game.LATE and screen in CALM + ["drive"] and not visit.busy() and takla == null:
		if screen == "drive":
			if trip == "test":
				outside.end_test()
			else:
				drive.set_velocity(Vector2.ZERO)
				outside.get_out()
		play("bad")
		ask("Saat 02:00", "Ayakta uyuyorsun! Eve zor geldin, yatağa düştün.", [["Uyu", end_day]])

func _level_up() -> void:
	var from: int = Game.s.level_seen
	var to := Game.level()
	Game.s.level_seen = to
	Game.commit()
	play("good")
	var got := []
	for l in range(from + 1, to + 1):
		for u in Game.unlocks(l):
			got.append("• " + u[1])
	if got.size() > 9:
		got = got.slice(0, 9) + ["ve %d şey daha" % (got.size() - 9)]
	ask("Seviye %d! %s" % [to, Game.rank()], "Açılanlar:\n" + "\n".join(got), [["Güzel!", Callable()], ["Seviye yolunu gör", func(): go("road")]] if where != "mech" else [["Güzel!", Callable()]])

func _story(i: int) -> void:
	var q: Array = Story.CHAPTERS[i]
	play("mesaj")
	var bs := []
	for k in q[3].size():
		bs.append([q[3][k][0], func(): ask(q[1], Story.finish(i, k), [["Devam", Callable()]])])
	ask(q[1], Story.tale(i), bs)

func _sued(q: Dictionary) -> void:
	q.told = true
	Game.commit()
	play("bad")
	ask("Mahkeme kâğıdı geldi!", "%s, sattığın %s arabasını ekspertize sokmuş%s.\n\n“Biliyordu, ne ilanda yazdı ne bana söyledi” diye dava açtı. İstediği tazminat %s. Duruşma %d gün sonra." % [q.who, q.car, ". Raporda yazan: " + names(q.found) if not q.found.is_empty() else "", Data.money(q.claim), q.day - Game.s.day],
		[["Dosyaya bak", func(): go("dava")], ["Sonra bakarım", Callable()]])

## Büyük hikâye: önce haber gelir, yer haritada işaretlenir.
func _saga_call(i: int) -> void:
	var c: Dictionary = Story.SAGA[i]
	Story.saga().call = true
	Game.commit()
	play("mesaj")
	ask(c.title, c.call, [["Yol tarifi ver", func(): harita.show_place("hikaye")], ["Sonra giderim", Callable()]])

## Usta arar: iş bitti, yeni arıza çıktı ya da kalfanın işi geri tepti.
func _usta_call(q: Array) -> void:
	var c: Dictionary = q[0]
	var n: String = Data.MODELS[c.model].name
	play("mesaj")
	forget(c)
	if town:
		town.city.sync()
	match q[1]:
		"geri":
			var d: String = c.geri
			c.erase("geri")
			Game.commit()
			ask(n, "%s yine başladı! Kalfanın işi tutmamış." % Data.DEFECTS[d].name, [["Tüh be", Callable()]])
		"soru":
			var d: String = c.tamir.extra
			var n_cost := Tamir.price(c, [d], "kalfa" if c.tamir.cheap else "normal")
			var t := "Alo evlat, %s elimde. Açınca bir arıza daha gördüm: %s. Yapayım mı?" % [n, Data.DEFECTS[d].name.to_lower()]
			ask("Necati Usta arıyor", t, [["Yap usta: %s, %s biter" % [Data.money(n_cost), Tamir.when(maxf(c.tamir.ready, Tamir.finish_at([d], Game.now())))], func():
				if Tamir.answer(c, true):
					play("cash")
					toast("Tamam, onu da hallediyor.", 3)
				else:
					Tamir.answer(c, false)
					toast("Paran yetmedi, usta ona dokunmadı.", 3)
				], ["Kalsın", func(): Tamir.answer(c, false)]])
			Konus.say(t, "necati", "telefon")
		_:
			var bad: Array = c.tamir.get("bad", [])
			c.tamir.call = ""
			Game.commit()
			var t := "Alo evlat! %s hazır, kapının önünde seni bekliyor." % n + (" Yalnız çıkma parça bozuk çıktı, %s duruyor." % Game.names(bad).to_lower() if not bad.is_empty() else "")
			# Emanetin çiziği parayı şaşırtmasın, önceden söylenir.
			var due := Tamir.owed() if Tamir.ready(c) else 0
			ask("Necati Usta arıyor", t + ("\n\nEmanet arabada çizik var, alırken %s ödersin." % Data.money(due) if due > 0 else ""), [["Yol tarifi ver", func(): harita.show_place("mechanic")], ["Çekici eve getirsin: %s" % Data.money(Game.tow_cost(c)), func():
				if Game.full() and not c in Game.housed():
					toast("Garajda yer yok.")
				elif Game.pay(Game.tow_cost(c), "yol"):
					_from_usta(c)
					if where == "in":
						_towed(c)
					else:
						send_home(c)
				else:
					toast("Paran yetmiyor.")], ["Sonra alırım", Callable()]])
			Konus.say(t, "necati", "telefon")

## Hurdacı arar: beklediğin model geldi.
func _seref_call(model: String) -> void:
	Game.s.seref = ""
	Game.commit()
	play("mesaj")
	var t := "Alo! Beklediğin %s geldi, hurdalıkta duruyor. Gel parçanı sök, yarına kalmaz." % Data.MODELS[model].name
	ask("Hurdacı Şeref arıyor", t, [["Yol tarifi ver", func(): harita.show_place("scrap")], ["Tamam", Callable()]])
	Konus.say(t, "y10", "telefon")

## Araba ustadan alınırken emanet geri verilir, çiziğinin parası kesilir.
func _from_usta(c: Dictionary) -> void:
	var lent := not Tamir.loaner().is_empty() and Tamir.ready(c)
	var n := Tamir.collect(c)
	if lent:
		toast("Emanet arabayı geri verdin." + (" Çizikleri için %s ödedin." % Data.money(n) if n > 0 else ""), 3.5)
	if town:
		town.city.sync()

## Hikâyedeki kişi durağında bekler; yanına varınca konuşur.
var actor := {}
func story_stop(p: Vector3, near := 7.5) -> void:
	var q := Story.stop()
	if q.is_empty() or modal.visible or veil:
		return
	var c: Dictionary = Story.SAGA[q.i]
	var city := town.city
	if actor.get("i", -1) != q.i or not actor.q in city.folk:
		_actor_off()
		var at: Vector3 = q.pos
		for d in [Vector3(0, 0, -1.6), Vector3(1.6, 0, -1.2), Vector3(-1.6, 0, -1.2), Vector3(0, 0, 1.6), Vector3(2.8, 0, 0), Vector3(-2.8, 0, 0), Vector3(0, 0, -5), Vector3(0, 0, 5)]:
			if not world.blocked(q.pos + d, 0.5) and world.ground(q.pos + d) > 0.1 and city.thing_at(q.pos + d, 0.4, false).is_empty():
				at = q.pos + d
				break
		var man := {"pos": at, "turn": atan2(q.pos.x - at.x, q.pos.z - at.z), "look": c.look, "pose": "bekle", "chat": -1, "car": null, "man": null}
		city.folk.append(man)
		actor = {"i": q.i, "q": man}
	if p.distance_to(q.pos) < near:
		_saga(q.i)

## Günlük işin durağı: emaneti al, teslim et ya da yolda kalana yardım et.
var job_told := false
func job_stop(p: Vector3, near := 4.5) -> void:
	var q := Gunluk.stop()
	if q.is_empty() or modal.visible or veil:
		return
	var d: float = p.distance_to(q.pos)
	if d > near + 8.0:
		job_told = false
	if d > near or job_told:
		return
	job_told = true
	if outside.goal != null and outside.goal.distance_to(q.pos) < 1:
		outside.set_goal(null)
	var g := Gunluk.data()
	play("mesaj")
	if g.kind == "kurye":
		var e: Array = Gunluk.ERRANDS[g.i]
		if int(g.n) == 0:
			ask(e[1], "“Tam zamanında geldin! Şunu %s götürür müsün? Dikkat et: %s.”" % [Gunluk._dat(e[5]), e[3]], [["Aldım, yola çıkıyorum", func():
				Gunluk.mark("kurye")
				Game.commit()
				job_told = false
				play("good")
				outside.set_goal(Gunluk.stop().pos, Gunluk.stop().name)
				toast("Yol çizildi, mavi çizgiyi izle.")], ["Sonra", Callable()]])
		else:
			ask(e[5], "“Oh, %s geldi demek! Eline sağlık, çok beklemiştim.”" % e[3], [["Buyur, teslim", func():
				Gunluk.mark("kurye")
				Game.commit()]])
		return
	var e: Array = Gunluk.STUCK[g.i]
	var by_car: bool = screen == "drive" or town.city.stands.values().any(func(x): return x.mine and x.pos.distance_to(q.pos) < 30.0)
	if not by_car:
		ask(e[0], "“%s”\n\nAlet çantan arabanda. Kendi arabanla gel." % e[3], [["Arabamla gelirim", Callable()]])
		return
	ask(e[0], "“%s”" % e[3], [[e[4], func():
		curtain(e[4], func():
			Game.tick(12)
			Gunluk.mark("yardim")
			Game.commit()
			Gunluk.fixed(town.city)
			play("ratchet")
			_hud())], ["Acelem var", Callable()]])

## Yadigâr sokakta: insanlar döner bakar, arabalar selam verir, duranın yanına gelip fotoğraf isterler.
var honk_t := 5.0
func _idol(v: float, dt: float) -> void:
	var on: bool = cur.get("yadigar", false) and trip != "test"
	town.city.idol = car_node.position if on else Vector3.INF
	if not on:
		return
	var some: Array = town.city.walkers.filter(func(w): return w.man and w.man.visible and w.pos.distance_to(car_node.position) < 12.0)
	honk_t -= dt
	if honk_t <= 0:
		honk_t = randf_range(9, 18)
		for a in town.city.traffic:
			if a.car and a.crash <= 0 and a.pos.distance_to(car_node.position) < 22.0:
				town.city.honked.emit(a.pos, a.c.model)
				break
	if some.is_empty() or v > 45:
		return
	if Gunluk.cheer():
		toast("“Osman Usta'nın arabası bu! Yadigâr geri dönmüş!” Mahalle seni selamlıyor.", 4)
	elif v < 2 and trip_m > 80 and Gunluk.may_pose() and some.any(func(w): return w.pos.distance_to(car_node.position) < 7.0):
		drive.set_velocity(Vector2.ZERO)
		ask("Bir fotoğraf?", "Yoldan geçen biri Yadigâr'ın yanında durdu.\n\n“Dedem bu arabayı anlatırdı. Yanında bir fotoğraf çektirebilir miyim?”", [["Tabii, geç yanına", func():
			Gunluk.posed(true)
			play("good")
			toast("Fotoğraf mahallede elden ele dolaştı. İtibarın arttı.", 3)], ["Acelem var", func(): Gunluk.posed(false)]])

func _actor_off() -> void:
	if not actor.is_empty() and town:
		town.city._drop(actor.q)
		town.city.folk.erase(actor.q)
	actor = {}

func _saga(i: int) -> void:
	var c: Dictionary = Story.SAGA[i]
	if outside.goal != null and outside.goal.distance_to(Story.stop().pos) < 1:
		outside.set_goal(null)
	play("mesaj")
	if where == "out" and screen == "walk" and not actor.is_empty():
		var d: Vector3 = actor.q.pos - outside.pos
		outside.face = atan2(d.x, d.z)
		outside.cyaw = outside.face
		actor.q.turn = outside.face + PI
	var bs := []
	for k in c.picks.size():
		if Story.can(i, k):
			bs.append([c.picks[k][0], func():
				var t := Story.live(i, k)
				play("good")
				_hud()
				ask(c.title, t + "\n\nÖdülün: " + Story.reward(i) + ("\n\n" + Story.note(i, k) if Story.note(i, k) != "" else ""), [["Devam", _actor_off]])])
	ask(c.title, Story.text(i), bs)

## Mesaj ve kapı haberleri üstte kısa bir şerit olarak görünür.
func _event(kind: String, q: Dictionary) -> void:
	if booting:
		return
	play("mesaj")
	if screen == "thread" and phone.open_t == q:
		draw_screen.call_deferred()
		return
	if screen in ["msgs", "apps"]:
		draw_screen.call_deferred()
	note_b.text = "%s: %s" % [q.who, q.log[-1][1]]
	note_b.set_meta("q", q)
	note_b.visible = screen in CALM + ["drive"]
	note_t = 6.0
	var c := Game.find(q.car, "garage")
	if kind == "geldi" and screen in ["room", "garage"] and not modal.visible and veil == null and not c.is_empty():
		knock(c, q.b)

func knock(c: Dictionary, b: Dictionary) -> void:
	ask("Kapıda alıcı var!", "%s geldi, %s için bakmak istiyor." % [b.name, model_name(c)], [["Karşıla", greet.bind(c, b)], ["Az beklesin", Callable()]])

func greet(c: Dictionary, b: Dictionary) -> void:
	if not c in Game.s.garage or not b in c.buyers:
		toast("Alıcı beklemekten sıkılmış, gitmiş.")
		return
	visit.begin(c, b)

## Perde iner, ortasında then çalışır, perde kalkar: zaman geçti.
func curtain(text: String, then: Callable) -> void:
	if veil:
		veil.free()
	var v := Loading.new().build(self, Loading.pick(), text)
	veil = v
	v.modulate.a = 0
	ui.add_child(v)
	var tw := create_tween()
	tw.tween_property(v, "modulate:a", 1.0, 0.25)
	# İpucu okunacak kadar durur; testler beklemez.
	tw.tween_interval(1.7 if Game.autosave else 0.75)
	tw.tween_callback(func():
		veil = null
		then.call())
	tw.tween_property(v, "modulate:a", 0.0, 0.3)
	tw.tween_callback(v.queue_free)

func toast(t: String, secs := 2.2) -> void:
	toast_l.text = Soz.k(t)
	var tw := create_tween()
	toast_l.modulate.a = 1
	tw.tween_interval(secs)
	tw.tween_property(toast_l, "modulate:a", 0.0, 0.3)
	if has_meta("tw") and get_meta("tw").is_valid():
		get_meta("tw").kill()
	set_meta("tw", tw)

## Konuşulan yerden ayrılınca söz yarıda kesilir.
func hears(place: String) -> bool:
	if place in ["usta", "telefon"]:
		return modal.visible
	return screen == place or (place == "visit" and screen == "deal")

func ask(title: String, text: String, buttons: Array) -> void:
	for c in modal.get_children():
		c.queue_free()
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(cc)
	var items := [label(title, 48, RED, true), label(text, 36)]
	var grid := GridContainer.new()
	grid.columns = 1 if buttons.size() == 1 else 2
	for k in ["h_separation", "v_separation"]:
		grid.add_theme_constant_override(k, 18)
	items.append(grid)
	for b in buttons:
		grid.add_child(button(b[0], func():
			modal.visible = false
			if b[1].is_valid():
				b[1].call(), YELLOW if b == buttons[0] else PETROL))
	var p := card(items, CREAM)
	p.custom_minimum_size.x = minf(ui.size.x - 100, 1060)
	p.get_child(0).add_theme_constant_override("separation", 22)
	cc.add_child(p)
	modal.visible = true

## Ödüllü hak düğmesi: yalnız gerçekten verilebiliyorsa çıkar. then ödülü uygular, no reklam yarıda kalınca çalışır.
func gift(id: String, what: String, then: Callable, no := Callable()) -> Array:
	return [[Store.gift_text(what), take_gift.bind(id, then, no)]] if Store.can_gift(id) else []

func take_gift(id: String, then: Callable, no := Callable()) -> void:
	if not Store.has("reklamsiz"):
		ask("Reklam açılıyor", "Bitince ödülün hemen verilir.", [])
	Store.gift(id, func(won):
		modal.visible = false
		if won:
			play("good")
			then.call()
		else:
			toast("Reklam yarıda kaldı, ödül verilmedi.", 3)
			if no.is_valid():
				no.call())

func field(e: LineEdit) -> void:
	# Yazarken alan yukarı kayar: telefonun klavyesi altında kalmasın.
	e.focus_entered.connect(func():
		await get_tree().process_frame
		if is_instance_valid(e) and scroll.is_ancestor_of(e):
			scroll.scroll_vertical += int(e.get_global_rect().position.y - scroll.get_global_rect().position.y) - 16)
	e.custom_minimum_size.y = 100
	e.add_theme_font_override("font", bold)
	for k in ["normal", "focus"]:
		e.add_theme_stylebox_override(k, style(Color("fffdf7"), 18, 22))
	for k in ["font_color", "caret_color"]:
		e.add_theme_color_override(k, INK)
	e.add_theme_color_override("font_placeholder_color", MUTED)
	e.add_theme_font_size_override("font_size", 44)

func tip(id: String, title: String, text: String) -> void:
	if id in Game.s.tips or modal.visible:
		return
	# Görevler bunları zaten anlatıyor.
	if guide.active() and id in ["walk", "market", "ads", "haggle"]:
		return
	Game.s.tips.append(id)
	Game.commit()
	ask(title, text, [["Tamam usta", Callable()]])
	if title == "Necati Usta":
		Konus.say(text, "necati", "usta")

# --- Ekranlar ---
func go(name: String, c := {}) -> void:
	prev = screen
	screen = name
	if name != prev:
		_mark_here.call_deferred()
	if not name in Style.STUDIO and styler.kind != "":
		styler.leave_studio()
	if not c.is_empty():
		cur = c
	foam.dots.clear()
	focus = focus if name == "job" else null
	foam.queue_redraw()
	toast_l.modulate.a = 0
	pad.visible = name == "drive"
	hud.visible = not name in ["cami", "abdest", "kilise", "tanit", "kim", "lunapark"] + SHOP
	if not hud.visible:
		note_b.visible = false
	if name != "drive":
		_track_off()
		voice.stop()
		squeal.stop()
		screech.stop()
		ctl.leave()
		for q in [puff, dust]:
			if is_instance_valid(q):
				q.emitting = false
	outside.hide()
	if name in ["room", "garage"]:
		where = "in"
	if name in ["msgs", "thread"]:
		note_b.visible = false
	if not name in ["parts", "bank", "mechanic", "work", "engines", "exhausts", "paint", "plate", "rimshop", "kits", "isik", "store", "pack"] and is_instance_valid(places.folk):
		places.folk.queue_free()
	if where != "mech" and is_instance_valid(car_node) and name in ["garage", "work"]:
		car_node.position = Vector3.ZERO
	if not (where == "out" and name in OUT) and name != "drive":
		cam.fov = 48
		cam.near = 0.05
	draw_screen()
	scroll.scroll_vertical = 0

## Telefondan arabaya bakmak: garajdaysan yanına gidersin; sokaktaysan ışınlanamazsın, yolu çizilir.
func to_car(c: Dictionary) -> void:
	if where == "in":
		go("garage", c)
	elif c.has("out"):
		outside.set_goal(Vector3(c.out[0], 0, c.out[1]), Data.MODELS[c.model].name)
		go("walk")
		toast("Araban bıraktığın yerde, mavi yolu izle.", 3)
	else:
		harita.show_place("garaj")

func draw_screen() -> void:
	get_viewport().use_occlusion_culling = true
	for n in body.get_children() + foot.get_children() + pins.get_children():
		n.get_parent().remove_child(n)
		n.queue_free()
	sheet.add_theme_stylebox_override("panel", style(Phone.NIGHT if screen in SHOP else CREAM, 36, 26))
	sheet.visible = true
	call("_s_" + screen)

func model_name(c: Dictionary) -> String:
	return "%d Yadigâr" % c.year if c.get("yadigar", false) else "%d %s" % [c.year, Data.MODELS[c.model].name]

func km(c: Dictionary) -> String:
	return Data.money(c.km).replace(" TL", " km")

func names(list: Array) -> String:
	return ", ".join(list.map(func(d): return Data.DEFECTS[d].name))

func _s_walk() -> void:
	sheet.visible = false

func _s_room() -> void:
	sheet.visible = false
	room.enter(cur if prev in ["garage", "sell", "buyers", "work"] else {})

func _s_isik() -> void:
	styler.glow()

func _s_kim() -> void:
	styler.who()

func _s_giyim() -> void:
	styler.wear()

func _s_tabela() -> void:
	styler.sign_()

func _s_kart() -> void:
	styler.card()

func _s_kartlar() -> void:
	styler.cards()

func _s_cokoyuncu() -> void:
	styler.online()

func _s_cami() -> void:
	cami.draw()

func _s_kilise() -> void:
	kilise.draw()

func _s_tanit() -> void:
	guide.draw_film()

func _s_abdest() -> void:
	cami.draw_wash()

func _s_dugun() -> void:
	yuva.draw_hall()

func _s_ev() -> void:
	yuva.draw_home()

func _s_kafe() -> void:
	social.draw_cafe()

func _s_kuafor() -> void:
	social.draw_salon()

func _s_bulusma() -> void:
	social.draw_date()

func _s_fiyat() -> void:
	phone.price_app()

func _s_sevgili() -> void:
	social.draw_love()

func _s_race() -> void:
	race.draw()

func _s_apps() -> void:
	phone.apps()

func _s_msgs() -> void:
	phone.msgs()

func _s_thread() -> void:
	phone.thread()

func _s_bankapp() -> void:
	phone.bankapp()

func _s_deals() -> void:
	phone.deals()

func _s_estate() -> void:
	phone.estate()

func _s_hikaye() -> void:
	phone.saga()

func _s_gorev() -> void:
	phone.missions()

func _s_zirve() -> void:
	phone.summit()

func _s_hava() -> void:
	phone.weather()

func _s_evrak() -> void:
	phone.papers()

func _s_hesap() -> void:
	phone.account()

func _s_dava() -> void:
	phone.court()

func _s_reviews() -> void:
	phone.reviews()

func _s_gallery() -> void:
	phone.gallery()

func _s_raceapp() -> void:
	phone.raceapp()

func _s_friends() -> void:
	phone.friends()

func _s_store() -> void:
	phone.store()

func _s_pack() -> void:
	phone.pack(get_meta("pack", "motor"))

func _s_parts() -> void:
	places.parts()

func _s_bank() -> void:
	places.bank()

func _s_mechanic() -> void:
	places.mechanic()

func _s_zincir() -> void:
	sheet.visible = false

func _s_lunapark() -> void:
	sheet.visible = false

func _s_atolye() -> void:
	places.workshop()

func _s_report() -> void:
	places.draw_report()

func _s_scrap() -> void:
	places.scrap()

func _s_hurda() -> void:
	places.wreck_sheet()

func _s_tools() -> void:
	places.tools()

func _s_road() -> void:
	places.road()

func _s_visit() -> void:
	visit.draw_visit()

func _s_deal() -> void:
	visit.draw_deal()

func _s_ad() -> void:
	phone.ad()

func _s_chat() -> void:
	phone.chat()

func _s_vin() -> void:
	phone.vin()

func _s_haggle() -> void:
	outside.draw_talk()

func nav(active: String) -> void:
	if active == "garage":
		foot.add_child(button("Garajda gez", func(): go("room"), GREEN))
	else:
		foot.add_child(button("Kapat", home, PETROL))
	foot.add_child(button("Telefon", func(): go("apps"), YELLOW if active == "market" else PETROL))
	foot.add_child(button("Harita", func(): harita.open(), PETROL))
	for b in foot.get_children():
		b.add_theme_font_size_override("font_size", 31)

func _pin(text: String, at: Vector3, c: Color, cb: Callable) -> void:
	var b := button(text, cb, c)
	b.custom_minimum_size = Vector2(0, 66)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.add_theme_font_size_override("font_size", 27)
	b.add_theme_constant_override("line_spacing", -10)
	for st in ["normal", "hover"]:
		var s := _pill()
		s.bg_color = c
		b.add_theme_stylebox_override(st, s)
	b.set_meta("pos", at)
	pins.add_child(b)

func _s_market() -> void:
	phone.market()

## Arabanın görünüşü değişti, fotoğrafları yeniden çekilsin.
func forget(c: Dictionary) -> void:
	for k in thumbs.keys():
		if int(k.x) == int(c.id):
			thumbs.erase(k)

func _thumb(c: Dictionary, tex: TextureRect, ang := 0.0) -> void:
	var id := Vector2(c.id, ang)
	if thumbs.has(id):
		tex.texture = thumbs[id]
		return
	while thumb_busy:
		await get_tree().process_frame
	if thumbs.has(id):
		if is_instance_valid(tex):
			tex.texture = thumbs[id]
		return
	thumb_busy = true
	var n := Car.new().build(c)
	n.rotation.y = ang
	if n.top > 2:
		n.scale = Vector3.ONE * 0.72
	thumb_vp.add_child(n)
	thumb_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	thumbs[id] = ImageTexture.create_from_image(thumb_vp.get_texture().get_image())
	if thumbs.size() > 40:
		thumbs.erase(thumbs.keys()[0])
	thumb_vp.remove_child(n)
	n.queue_free()
	thumb_busy = false
	if is_instance_valid(tex):
		tex.texture = thumbs[id]

func _pill() -> StyleBoxFlat:
	var s := style(YELLOW, 33, 10)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.set_border_width_all(3)
	s.border_color = INK
	return s

func _right(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l

func check_spot(sp: String) -> void:
	var c := cur
	var r := Game.inspect(c, sp)
	if r.is_empty():
		return
	if r.has("need"):
		toast("Bunu ölçmek için %s lazım. Oto yedek parçacıda satılıyor%s." % [Data.ITEMS[r.need].name.to_lower(), "" if Game.level() >= Data.ITEMS[r.need].level else " (seviye %d)" % Data.ITEMS[r.need].level], 3.4)
		return
	if sp in ["engine", "hood"]:
		car_node.open_hood(sp == "engine")
	if sp in ["door", "seat"]:
		car_node.open_part("doorr", true)
		play("door_open")
	if sp == "exhaust":
		voice.demo(c)
		if not r.found.is_empty():
			car_node.smoke.emitting = true
	play("bad" if not r.found.is_empty() else "good")
	toast(r.text + ("\n" + names(r.found) if not r.found.is_empty() else ""), 3.0)
	draw_screen()

func _small(t: String, cb: Callable) -> Button:
	var b := button(t, cb, Color("e6d9b8"))
	b.size_flags_horizontal = Control.SIZE_FILL
	b.custom_minimum_size = Vector2(190, 96)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	return b

func _slider(s: HSlider) -> void:
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size.y = 96
	s.focus_mode = Control.FOCUS_NONE
	var t := style(Color("d8cfba"), 12, 0)
	t.content_margin_top = 12
	t.content_margin_bottom = 12
	var f := t.duplicate()
	f.bg_color = YELLOW
	s.add_theme_stylebox_override("slider", t)
	s.add_theme_stylebox_override("grabber_area", f)
	s.add_theme_stylebox_override("grabber_area_highlight", f)
	var im := Image.create(76, 76, false, Image.FORMAT_RGBA8)
	for y in 76:
		for x in 76:
			var d := Vector2(x - 37.5, y - 37.5).length()
			var col := RED if d < 24 else CREAM
			im.set_pixel(x, y, Color(col, clampf(37.5 - d, 0, 1)))
	var tex := ImageTexture.create_from_image(im)
	for k in ["grabber", "grabber_highlight"]:
		s.add_theme_icon_override(k, tex)

func make_offer() -> void:
	var c := cur
	match Game.offer(c, offer_val):
		"ok":
			play("cash")
			outside.bought(c)
			ask("Hayırlı olsun!", "%s artık senin: %s\n\nAnahtar sende, araba şimdilik burada. Depoda %%%d benzin var." % [model_name(c), Data.money(c.paid), roundi(c.fuel)],
				[["Bin, kendim süreyim", func(): outside.ride_from(c)],
				["Çekici garaja götürsün: %s" % Data.money(Game.tow_cost(c)), func():
					Game.tow(c)
					_towed(c)]] + gift("tow", "çekici bedava", _towed.bind(c), outside.leave_talk) + [["Dursun, sonra alırım", outside.leave_talk]])
		"counter":
			play("bad")
			offer_val = mini(offer_val + 5000, c.counter)
			outside.line = "O paraya olmaz. %s olsun, hayırlı olsun!" % Data.money(c.counter)
			outside._speak()
			draw_screen()
		"left":
			play("bad")
			outside.leave_talk()
			toast("Satıcı küstü ve gitti. Bu araba kaçtı.", 3)
		"cash":
			toast("O kadar paran yok.")
		"full":
			toast("Garaj dolu. Önce bir araba sat.")

## Çekici arabayı garaja bıraktı (parası ya da hakkı kullanıldı).
func _towed(c: Dictionary) -> void:
	if Tamir.ready(c):
		_from_usta(c)
	Game.tick(30)
	c.erase("out")
	c.erase("gal")
	Game.commit()
	go("garage", c)

## Telefondan çağrılan çekici: araba garaja gider, oyuncu olduğu yerde kalır.
func send_home(c: Dictionary) -> void:
	c.erase("out")
	c.erase("gal")
	Game.commit()
	if town:
		town.city.sync()
	play("cash")
	toast("Çekici %s arabanı garajına bıraktı." % Data.MODELS[c.model].name, 3)
	if screen != "drive":
		draw_screen()

func _to_gallery(c: Dictionary) -> void:
	if Game.free_stand() < 0 or not Game.pay(Game.tow_cost(c), "yol"):
		toast("Paran yetmiyor.")
		return
	Game.tick(30)
	show_car({})
	outside.show_off(c, false)
	cur = {}
	toast("%s galeride. Fiyatını galeri ekranından ver." % Data.MODELS[c.model].name, 3)
	go("room")

func _tabs(g: Array, c: Dictionary) -> void:
	if g.size() < 2:
		return
	var tabs := []
	for x in g:
		var b := button(Data.MODELS[x.model].name, func(): go("garage", x), YELLOW if x == c else Color("e6d9b8"))
		b.custom_minimum_size.y = 84
		b.add_theme_font_size_override("font_size", 30)
		tabs.append(b)
	body.add_child(row(tabs, 10))

func _s_garage() -> void:
	set_world("garage")
	var g: Array = Game.s.garage
	if g.is_empty():
		show_car({})
		body.add_child(label("Garaj boş", 46, INK, true))
		body.add_child(label("İlanlardan bir araba bul, getir, toplayalım.", 36))
		if Game.s.sold > 0:
			body.add_child(label("Şimdiye kadar %d araç, toplam kâr %s" % [Game.s.sold, Data.money(Game.s.profit)], 32, MUTED))
		nav("garage")
		return
	if not cur in g:
		cur = g[0]
	var c := cur
	if c.has("out"):
		show_car({})
		_tabs(g, c)
		body.add_child(label(model_name(c), 44, INK, true))
		if Tamir.working(c) or c.get("emanet", false):
			body.add_child(label("Necati Usta'nın emanet arabası. Kendi arabanı alınca geri verirsin." if c.get("emanet", false) else "Necati Usta'nın atölyesinde: %s. %s hazır." % [Game.names(c.tamir.jobs), places._cap(Tamir.when(c.tamir.ready))], 34))
			body.add_child(button("Haritada göster", func(): harita.show_place("mechanic" if c.has("tamir") else "araba"), YELLOW))
			nav("garage")
			return
		body.add_child(label("Bu araban galeride sergileniyor." if c.has("gal") else "Tamiri bitti! Necati Usta'nın kapısında seni bekliyor." if c.has("tamir") else "Bu araban dışarıda, bıraktığın yerde duruyor. Haritada yeşil görünür.", 34))
		if c.has("gal"):
			body.add_child(button("Galeriyi aç", func():
				set_meta("gal_from", "")
				go("gallery"), GREEN))
		body.add_child(button("Çekici getirsin: %s" % Data.money(Game.tow_cost(c)), func():
			if c.has("gal") and Game.full():
				toast("Garajda yer yok.")
				return
			Game.tow(c)
			_towed(c), YELLOW))
		if Store.can_gift("tow"):
			body.add_child(button(Store.gift_text("çekici bedava"), take_gift.bind("tow", _towed.bind(c)), GREEN))
		nav("garage")
		return
	show_car(c)
	_tabs(g, c)
	body.add_child(row([label(model_name(c), 44, INK, true), _fit(phone.ask_price(c))]))
	body.add_child(label("%s   %d beygir   Benzin %%%d   Maliyetin: %s" % [km(c), roundi(Game.power(c)), roundi(c.fuel), Data.money(c.paid + c.spent)], 31, MUTED))
	body.add_child(label(Game.aids(c) + ".", 29, MUTED))
	body.add_child(row([button("Arabaya bin", func():
		if not refuse(c):
			enter_car(func(): start_drive(c)), PETROL), button("Özelleştir", func(): go("work"), PETROL)]))
	_air_row(c)
	if Game.gifted(c):
		body.add_child(row([label("★ Yadigâr: dedenin arabası. Satılmaz, hep senin." if c.get("yadigar", false) else "★ Zirve: dağda kazandın. Satılmaz, hep senin." if c.has("kazanc") else "★ Hediye araban, hep senin kalır. Alıp satacağın eşleri ilanlarda.", 31, Color("9a6a0c"), true), label("") if Game.earned(c) else _fit(button("Koleksiyona kaldır", func():
			Game.put_away(c)
			toast("%s koleksiyonda. Mağazadaki paketinden geri getirirsin." % Data.MODELS[c.model].name, 3)
			go("garage"), Color("e6d9b8")))]))
		if c.get("yadigar", false):
			body.add_child(label("Alıcılar onu görünce sana güveniyor, %3 fazla veriyor." if Gunluk.charm() else "Bakımlı hâlde dükkânda durursa alıcılar sana daha çok güvenir, %3 fazla verir.", 29, GREEN if Gunluk.charm() else MUTED))
	elif c.listed > 0:
		body.add_child(button("Alıcılar (%d)   İlan: %s" % [c.buyers.size(), Data.money(c.listed)], func(): go("buyers"), GREEN))
	else:
		body.add_child(button("Satışa çıkar", func():
			offer_val = 0
			go("sell"), GREEN))
	if Game.free_stand() >= 0 and not Game.gifted(c):
		body.add_child(button("Galeriye gönder: %s" % Data.money(Game.tow_cost(c)), _to_gallery.bind(c), YELLOW))
	_care(c)
	if c.known.is_empty():
		body.add_child(label("Bildiğin bir eksiği yok.", 36))
	if not c.get("mastered", false):
		body.add_child(card([row([label("Mekaniğine bakılmadı, gizli kusur olabilir.", 31), _fit(button("Tamirciye", _to_mech.bind(c), PETROL))])], Color("fff3cf")))
	for d in c.known:
		var q: Dictionary = Data.DEFECTS[d]
		var rows := [row([phone._lines([label(q.name, 36, INK, true), label("Değere etkisi: -" + Data.money(roundf(Game.clean_value(c) * Game.loss(c, d) / 1000) * 1000), 29, MUTED)]), _fit(_cure(c, d))])]
		if q.get("job", "") != "" and Work.can(car_node, q.job) and Game.missing(q.job) == "":
			var got: String = c.get("parts", {}).get(d, "")
			rows.append(button("Kendin tak, parça bagajda" if got != "" else "Kendin tak: önce parçasını al", (func(): work.unbolt(q.job, c)) if got != "" else (func(): harita.show_place("parts")), YELLOW if got != "" else Color("e6d9b8")))
		body.add_child(card(rows))
	nav("garage")
	tip("garage", "Necati Usta", "Arabaya dokun: kapı, kaput, bagaj açılır. Bagaja bir bak, bazen içinde bir şey unuturlar.\n\nŞimdilik garajında tamir yapamazsın, benim dükkâna getir. Seviye 8 olunca yedek parçacıdan anahtar takımı al, işi kendin yap. Her masraf kâr getirmez, tamir fiyatını değere etkisiyle karşılaştır.")

func _fix_w(l: Label) -> Label:
	_right(l)
	l.size_flags_horizontal = Control.SIZE_SHRINK_END
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l

func _fit(b: Button) -> Button:
	b.size_flags_horizontal = Control.SIZE_FILL
	b.custom_minimum_size = Vector2(340, 92)
	return b

## Kusurun çaresi: aletin varsa burada, yoksa yıkamada ya da tamircide.
## Bakım çubukları ve evrak günleri.
func _care(c: Dictionary) -> void:
	var b := Bakim.of(c)
	var rows := []
	for k in Bakim.PARTS:
		var v: float = b[k]
		var p := _bar(GREEN if v > 55 else (YELLOW if v > Bakim.LOW else RED), 18)
		p.value = maxf(v / 100.0, 0.02)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rows.append(row([label(Bakim.PARTS[k].name, 28, INK, true), p, _right(label(Bakim.word(v), 28, INK if v > Bakim.LOW else RED, true))], 12))
	if Bakim.can(c, "yag") and b.yag < 60 and (Game.has("tamir_kit") or Game.has("anahtar")):
		rows.append(button("Yağı kendin değiştir: %s" % Data.money(Bakim.cost(c, "yag", true)), func():
			if not Bakim.renew(c, "yag", true):
				toast("Paran yetmiyor.")
				return
			Game.tick(20)
			play("ratchet")
			toast("Yağ ve filtre yenilendi.")
			draw_screen(), YELLOW))
	if Bakim.on():
		var bad := Bakim.missing(c)
		rows.append(row([phone._lines([label("Muayene: " + Bakim.text(c, "muayene"), 28, RED if "muayene" in bad else INK), label("Sigorta: " + Bakim.text(c, "sigorta"), 28, RED if "sigorta" in bad else INK)]), _fit(button("Evrak", func(): go("evrak"), PETROL))]))
	body.add_child(card(rows))

func _cure(c: Dictionary, d: String) -> Button:
	var q: Dictionary = Data.DEFECTS[d]
	match d:
		"dirt":
			if not Game.has("pompa"):
				return button("Yıkamaya götür", func(): _to_wash(c), YELLOW)
			return button("Burada yıka", func():
				if Game.pay(Game.GARAGE_WASH, "tamir"):
					work.surface("foam", c), YELLOW)
		"fog":
			if Game.has("far_kit"):
				return button("Parlat", func(): work.surface("polish", c), YELLOW)
		"rims":
			if Game.has("jant_kit"):
				return button("Parlat", func(): work.surface("rims", c), YELLOW)
		"lien":
			return button("Borcu öde: " + Data.money(Game.fix_cost(c, d)), func():
				if Game.repair(c, d):
					play("cash")
					toast("Haciz kalktı.")
					draw_screen()
				else:
					toast("Paran yetmiyor."), PETROL)
	if q.fix < 0:
		return button("Tamiri yok", Callable(), PETROL, false)
	return button("Tamirci: " + Data.money(Game.fix_cost(c, d)), _to_mech.bind(c), PETROL)

# --- Tamirci ---
var towed := false
var tow_from := "in" # çekici çağrıldığında oyuncu garajda mıydı, sokakta mı

func _to_mech(c: Dictionary) -> void:
	ask("Necati Usta Tamirhane", "%s.%s" % [Game.hours("mechanic"), "" if Game.open("mechanic") else " Şu an kapalı!"], [
		["Kendim süreyim", func():
			if refuse(c):
				return
			enter_car(func():
				start_drive(c)
				outside.set_goal(outside.place_at("mechanic"), Data.PLACES.mechanic))],
		["Çekici götürsün: %s" % Data.money(Game.tow_cost(c)), func():
			if not Game.open("mechanic"):
				toast("Tamirci kapalı. " + Game.hours("mechanic"))
			elif not Game.pay(Game.tow_cost(c), "yol"):
				toast("Paran yetmiyor.")
			else:
				tow_to_mech(c)],
		["Kalsın", Callable()]])

func tow_to_mech(c: Dictionary) -> void:
	tow_from = "out" if where == "out" else "in"
	c.erase("out")
	Game.tick(30)
	curtain("Çekici yolda", func():
		towed = true
		where = "mech"
		yaw = 1.5
		go("mechanic", c))

func drive_to_mech() -> void:
	towed = false
	where = "mech"
	yaw = 1.5
	outside.set_goal(null)
	if cur.get("emanet", false):
		var n := Tamir.give_back()
		cur = {}
		outside.enter(outside.place_at("mechanic") + Vector3(0, 0, 1.4), PI)
		toast("Emanet arabayı geri verdin." + (" Çizikleri için %s ödedin." % Data.money(n) if n > 0 else ""), 3.5)
		return
	cur.erase("out")
	go("mechanic", cur)

## Arabayı tamircinin atölyesine koyar.
func in_bay(c: Dictionary) -> void:
	where = "mech"
	bay = c
	set_world("usta")
	if town:
		town.city.skip = int(c.id)
		town.city.sync()
	show_car(c)
	car_node.position = Vector3.ZERO
	car_node.rotation.y = 0.0
	auto_turn = false
	if not is_instance_valid(places.folk):
		yaw = -0.75
		pitch = 0.16
		places.clerk("yikamaci", Vector3(-0.6, 0, 2.0), 2.6)
		places.folk.pose = "bekle"

## Araba hep tamirhanenin kapısından sürülerek çıkar; eve çekiciyle dönmek de olur.
func leave_bay(by_tow := false) -> void:
	var c := cur
	if town:
		town.city.skip = -1
	var dead: bool = "olu" in c.defects or float(c.fuel) <= 1
	if towed and (by_tow or dead):
		towed = false
		go("garage", c)
		toast("Çekici arabayı garaja getirdi.")
		return
	var p := World.new_pos(World.MECHANIC.x, World.MECHANIC.y) + Vector3(3.3, 0, 7.5)
	start_drive(c, [p.x, p.z, -PI / 2])

# --- Oto yıkama ---
func _to_wash(c: Dictionary) -> void:
	ask("Oto yıkama", "Yıkama yeri sanayide, ekspertizin orada. Kendin götürüp yıkarsan jeton %s. İstersen yıkamacı gelip alır, yıkayıp getirir." % Data.money(Game.JETON), [
		["Kendim götüreyim", func():
			if refuse(c):
				return
			enter_car(func():
				start_drive(c)
				outside.set_goal(wash_at(), "Oto Yıkama"))],
		["Yıkamacı alsın: %s" % Data.money(Game.WASH * 2), func(): _washed(c, Game.WASH * 2)],
		["Kalsın", Callable()]])

func wash_at() -> Vector3:
	return World.new_pos(World.WASH.x, World.WASH.y) + Vector3(0, 0, -5.4)

func _washed(c: Dictionary, price: int) -> void:
	if not Game.pay(price, "tamir"):
		toast("Paran yetmiyor.")
		return
	Game.clean(c, "dirt")
	Game.tick(20)
	play("good")
	car_node.refresh(c)
	draw_screen()
	toast("Pırıl pırıl oldu!")

## Yıkama yerine gelince: jetonla kendin yıka ya da yıkamacıya bırak.
func _wash_here() -> void:
	if not "dirt" in cur.defects:
		toast("Araba zaten temiz.")
		return
	drive.set_velocity(Vector2.ZERO)
	ask("Oto yıkama", "Hoş geldin abi! Jeton at kendin yıka, ya da bana bırak.", [
		["Kendim yıkarım: %s" % Data.money(Game.JETON), func():
			if not Game.pay(Game.JETON, "tamir"):
				toast("Paran yetmiyor.")
				return
			Game.tick(15)
			voice.stop()
			stage = wash_at()
			show_car(cur)
			car_node.cockpit(false)
			car_node.lights(false, false)
			car_node.position = stage
			work.surface("foam", cur)],
		["Sen yıka usta: %s" % Data.money(Game.WASH), func(): _washed(cur, Game.WASH)],
		["Kalsın", Callable()]])

## Araba döner tablada, kamera yoldan yıkamaya bakar.
func _wash_view(dt: float) -> void:
	_place(ui.size)
	town.city.hazards = [stage, stage + Vector3(0, 0, -8)]
	town.city.step(dt, stage)
	car_node.position = stage
	car_node.position.y = 0.09
	car_node.rotation = Vector3(0, yaw, 0)
	if not is_instance_valid(plate):
		plate = Car.cyl(town, 2.75, 0.1, stage + Vector3(0, 0.04, 0), Car.mat(Color("34393c"), 0.75, 0.2), -1.0, 40)
	cam.fov = lerpf(cam.fov, 50, minf(1, dt * 5))
	var need := (maxf(car_node.half, 2.2) + 0.35) / _half_width()
	var p := stage + Vector3(sin(0.25), 0.34 + pitch * 0.25, -cos(0.25)) * need
	cam.global_position = p if cam.global_position.distance_to(p) > 20 else cam.global_position.lerp(p, minf(1, dt * 5))
	cam.look_at(stage + Vector3(0, 0.55, 0))
	frame(need)

var plate: MeshInstance3D

func leave_wash() -> void:
	var p := stage
	stage = Vector3.ZERO
	if is_instance_valid(plate):
		plate.queue_free()
	Game.commit()
	yaw = 0.65
	start_drive(cur, [p.x, p.z - 0.6, 0.0])

# --- Özelleştirme ---
## Garajda kendi aletinle ya da tamircide işçilikle.
func _stage() -> void:
	# Lift dar, çevresi duvar: ustada modifiye, arabanın her yanından görüldüğü geniş atölyede yapılır.
	set_world("usta" if where == "mech" else "garage")
	show_car(cur)
	car_node.position = Vector3.ZERO

const SIDES := {"on": 0.6, "dudak": 0.6, "sis": 0.6, "kas": 0.6, "koruma": 0.6, "hava": 0.7, "arka": 2.55, "difuzor": 2.55, "kanat": 2.45, "panjur": 2.45, "kapak": 2.45, "yan": 1.35, "paca": 1.2, "snorkel": 0.9, "isik": 0.8, "teker": 1.2}
var yaw_to := 99.0
## Arabayı, takılan parçanın olduğu yandan gösterir.
func look_at_part(id: String) -> void:
	auto_turn = false
	yaw_to = SIDES.get(id, 0.9)

func _home() -> bool:
	return where == "in"

## Bu iş için garajda eksik alet, yoksa "".
func _lack(tool: String) -> String:
	if not _home() or tool == "":
		return ""
	if tool == "usta":
		return tool
	for k in ["anahtar", tool] if tool == "kriko" else [tool]:
		if not Game.has(k):
			return k
	return ""

func _price(v: float) -> int:
	return Game._round(v * (1.0 if _home() else Game.LABOUR), 500)

## Fiyat düğmesi: seviye, alet ve para durumunu kendi söyler.
func _buy_b(lv: int, tool: String, cost: float, cb: Callable) -> Button:
	if Game.level() < lv:
		return button("Seviye %d" % lv, Callable(), PETROL, false)
	var no := _lack(tool)
	if no == "usta":
		return button("Ustanın işi", func(): toast("Motor ağır iştir, garajda olmaz. Arabayı Necati Usta'ya götür, orada takar.", 3.4), Color("e6d9b8"))
	if no != "":
		return button("%s lazım" % {"obd": "OBD cihazı", "anahtar": "Anahtar takımı", "kriko": "Kriko", "tabanca": "Boya tabancası"}[no], func(): toast("%s: oto yedek parçacıda satılıyor. Ya da arabayı tamirciye götür, orada takarlar." % Data.ITEMS[no].name, 3.4), Color("e6d9b8"))
	return button(Data.money(_price(cost)), cb, PETROL)

## İşçiliği olmayan parça: tamircide de yazan fiyat, kasadan düşen fiyattır.
func _flat_b(lv: int, tool: String, cost: int, cb: Callable) -> Button:
	var b := _buy_b(lv, tool, cost, cb)
	if b.text == Data.money(_price(cost)):
		b.text = Data.money(cost)
	return b

func _s_work() -> void:
	_stage()
	var c := cur
	body.add_child(row([label("Modifiye", 44, INK, true), _right(label("%d beygir" % roundi(Game.power(c)), 42, GREEN, true))]))
	var f := Game.figures(c)
	body.add_child(_gain("Hızlanma", _quick(f[0]), _quick(f[0]), "0-100: %.1f sn" % f[0]))
	body.add_child(_gain("Son hız", f[1] / 360.0, f[1] / 360.0, "%d km/s" % f[1]))
	var h := Game.handling(c)
	body.add_child(_gain("Fren", 30.0 / h[0], 30.0 / h[0], "100'den %.0f m" % h[0]))
	body.add_child(_gain("Viraj", h[2] / 1.45, h[2] / 1.45, "%.2f g" % h[2]))
	if h[1] > h[0] + 8:
		body.add_child(label("Üst üste sert frende disk ısınır, duruş %.0f metreye uzar." % h[1], 27, MUTED))
	if _home():
		body.add_child(label("Aletin olan işi burada bedava işçilikle yaparsın. Kalanı tamircide.", 29, MUTED))
	body.add_child(gold("Özel motor ve yükseltme paketleri", func():
		set_meta("store_from", "work")
		go("store")))
	for q in [["engines", "Motor", Data.ENGINES[Game.engine(c)].name if Game.engine(c) != "stok" else "Orijinal motor"], ["exhausts", "Egzoz", Data.EXHAUSTS[Game.exhaust(c)].name], ["paint", "Boya ve dövme", c.color], ["kits", "Tampon, etek, kanat", _kit_text(c)], ["rimshop", "Jant, lastik, yükseklik", Data.RIMS[Game.rim(c)].name], ["plate", "Plaka", c.plate], ["isik", "Neon, far, cam, yazı", styler.glow_text(c)]]:
		var b := button("Seç", func():
			if q[0] == "paint":
				set_meta("look", Game.look_of(c))
			go(q[0]), YELLOW)
		body.add_child(card([row([phone._lines([label(q[1], 36, INK, true), label(q[2], 29, MUTED)]), _fit(b)])]))
	for id in Data.TUNES:
		var q: Dictionary = Data.TUNES[id]
		var at := Game.own_mod(c, id)
		var t := [label("%s  %s" % [q.name, "●".repeat(at) + "○".repeat(q.steps.size() - at)], 36, INK, true)]
		var b: Button
		if at >= q.steps.size():
			t.append(label("%s takılı" % q.steps[at - 1], 29, MUTED))
			b = button("Son kademe", Callable(), PETROL, false)
		else:
			var gain := ""
			var x := c.duplicate(true)
			x.get("ozel", {}).erase(id)
			x.mods = x.get("mods", {})
			x.mods[id] = at + 1
			if q.has("power"):
				gain = ", +%d beygir" % maxi(0, roundi(Game.power(x) - Game.power(c)))
			t.append(label(q.steps[at] + gain, 29, MUTED))
			t.append_array(_effect_row(x))
			b = _buy_b(q.level[at], q.tool, Game.tune_cost(c, id, at), _tune.bind(id))
		var rows := [row([phone._lines(t), _fit(b)])]
		if q.has("ozel"):
			rows.append(card([row([phone._lines([label("★ " + q.ozel.name, 33, Color("9a6a0c"), true), label(q.ozel.about + (", +%d beygir" % maxi(0, roundi(Game.power(Game.with_special(c, id, "ozel")) - Game.power(c))) if q.ozel.has("power") else ""), 27, MUTED)] + _effect_row(Game.with_special(c, id, "ozel")) + _worth_row(Game.clean_value(Game.with_special(c, id, "ozel")) - Game.clean_value(c))), _fit(special_b(c, id, "ozel"))])], GOLD_CARD))
		body.add_child(card(rows))
	foot.add_child(button("Geri", func(): go("garage" if _home() else "mechanic"), PETROL))
	tip("work", "Necati Usta", "Modifiyeyi herkes sevmez. Aile babası verdiğin paranın yarısını bile görmez, ama Meraklı Tolga gibi hastası fazlasını öder. Doğru alıcıyı bekle.\n\nAsıl işe yaradığı yer gece yarışları!")

## Hızlanma çubuğu: süre kısaldıkça dolar.
static func _quick(secs: float) -> float:
	return pow(clampf(2.6 / secs, 0, 1), 0.75)

## Şimdiki değer koyu, kazanılacak olan yeşil.
func _gain(name_: String, now: float, then: float, text: String) -> Control:
	var g := Gain.new()
	g.now = clampf(now, 0, 1)
	g.then = clampf(then, 0, 1)
	g.custom_minimum_size = Vector2(0, 26)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := label(name_, 27, MUTED)
	a.size_flags_stretch_ratio = 0.5
	var b := _right(label(text, 27, INK, true))
	b.size_flags_stretch_ratio = 0.85
	return row([a, g, b], 12)

class Gain extends Control:
	var now := 0.0
	var then := 0.0
	func _bar(v: float, c: Color) -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(13)
		draw_style_box(s, Rect2(0, 0, maxf(26, size.x * v), size.y))
	func _draw() -> void:
		_bar(1.0, Color("dfd6c2"))
		_bar(maxf(now, then), Color("3fa266") if then >= now else Color("d9634f"))
		_bar(minf(now, then), Color("17343b"))

func _swap(id: String, key: String, val) -> Array:
	var x := cur.duplicate(true)
	x[key] = val
	x.get("ozel", {}).erase(key)
	return _compare(x)

func _compare(x: Dictionary) -> Array:
	var a := Game.figures(cur)
	var b := Game.figures(x)
	var heavy := Game.kg(x) - Game.kg(cur)
	var up := Game.clean_value(x) - Game.clean_value(cur)
	return _worth_row(up) + [_gain("Hızlanma", _quick(a[0]), _quick(b[0]), "%.1f → %.1f sn" % [a[0], b[0]]), _gain("Son hız", a[1] / 360.0, b[1] / 360.0, "%d → %d km/s" % [a[1], b[1]])] + ([label("Burna %d kg biner: freni de büyütmek lazım." % roundi(heavy), 27, MUTED)] if heavy > 25 else [])

## Bu parça arabanın duruşunu, virajını, kalkışını nasıl değiştirir: tek satır, değişmeyen yazılmaz.
func _effect(x: Dictionary) -> String:
	var a := Game.handling(cur)
	var b := Game.handling(x)
	var out := []
	if absf(a[0] - b[0]) > 0.4:
		out.append("100'den duruş %.0f → %.0f m" % [a[0], b[0]] if absf(a[0] - b[0]) >= 1.0 else "100'den duruş %.1f → %.1f m" % [a[0], b[0]])
	if absf(a[1] - b[1]) > 1.5:
		out.append("fren ısınınca %.0f → %.0f m" % [a[1], b[1]])
	if absf(a[2] - b[2]) > 0.008:
		out.append("virajda tutuş %s%%%.0f" % ["+" if b[2] > a[2] else "-", absf(b[2] / a[2] - 1.0) * 100.0])
	var f: float = Game.figures(cur)[0] - Game.figures(x)[0]
	if absf(f) >= 0.1:
		out.append("0-100 %.1f sn %s" % [absf(f), "kısalır" if f > 0 else "uzar"])
	return "" if out.is_empty() else (out[0].left(1).to_upper() + out[0].substr(1)) + "".join(out.slice(1).map(func(t): return ", " + t))

func _effect_row(x: Dictionary) -> Array:
	var t := _effect(x)
	var a := Game.handling(cur)
	var b := Game.handling(x)
	var worse: bool = b[0] > a[0] + 0.3 or b[2] < a[2] - 0.008 or Game.figures(x)[0] > Game.figures(cur)[0] + 0.1
	return [label(t, 28, RED if worse and b[2] <= a[2] + 0.008 else GREEN, true)] if t != "" else []

func _worth_row(up: float) -> Array:
	return [label("Arabanın değeri +" + Data.money(roundf(up / 500) * 500), 30, GREEN, true)] if up >= 500 else []

func _s_engines() -> void:
	_stage()
	var c := cur
	var now := Game.engine(c)
	body.add_child(row([label("Motor seç", 44, INK, true), _right(label("%d beygir" % roundi(Game.power(c)), 40, GREEN, true))]))
	_special_title("Özel motorlar")
	for id in Data.ENGINES:
		var q: Dictionary = Data.ENGINES[id]
		if not q.has("pack"):
			continue
		var x := Game.with_special(c, "engine", id)
		var on: bool = now == id
		body.add_child(card([row([label("★ " + q.name, 38, Color("9a6a0c"), true), _fix_w(label("%d beygir" % q.hp, 34, RED, true))]), label(q.about if q.hp > Data.MODELS[c.model].hp else q.about + ". Bu arabanın kendi motoru daha güçlü.", 29, MUTED)] + _compare(x) + [row([button("Dinle", func(): voice.demo(x), Color("e6d9b8")), special_b(c, "engine", id)])], Color("e3f0de") if on else GOLD_CARD))
	body.add_child(label("Yeşil çubuk, arabanın ne kadar hızlanacağını gösterir. “Dinle”ye bas, sesini duy.", 30, MUTED))
	var list := Game.engines_for(c)
	for id in list:
		var q: Dictionary = Data.ENGINES[id]
		var mine: bool = id == now
		var x := c.duplicate(true)
		x["engine"] = id
		x.get("ozel", {}).erase("engine")
		var hear := button("Dinle", func(): voice.demo(x), Color("e6d9b8"))
		var b := button("✓ Takılı", Callable(), GREEN, false) if mine else button("Altta duruyor", Callable(), PETROL, false) if id == c.get("engine", "stok") else _buy_b(q.level, "usta", q.price, _set_engine.bind(id))
		body.add_child(card([row([label(("✓ " if mine else "○ ") + q.name, 40, GREEN if mine else INK, true), _right(label("%d beygir" % q.hp, 34, RED, true))]), label(q.about, 29, MUTED)] + _swap(id, "engine", id) + [row([hear, b])], Color("e3f0de") if mine else Color("fffdf7")))
	if list.is_empty():
		body.add_child(label("Bu arabaya parçacıdaki motorlardan daha güçlüsü sığmaz.", 34))
	else:
		body.add_child(label("Büyük motorlar küçük arabaların kaputuna sığmaz.", 28, MUTED))
	foot.add_child(button("Geri", func(): go("work"), PETROL))

func _set_engine(id: String) -> void:
	if Game.set_engine(cur, id, _home()) != "ok":
		toast("Paran yetmiyor.")
		return
	_fitted("%s takılıyor" % Data.ENGINES[id].name, 240, "%s hayırlı olsun! %d beygir oldu." % [Data.ENGINES[id].name, roundi(Game.power(cur))], true)

func _s_exhausts() -> void:
	_stage()
	var c := cur
	body.add_child(label("Egzoz seç", 44, INK, true))
	body.add_child(label("Her egzozun sesi başka. Önce dinle, sonra tak.", 30, MUTED))
	_special_title("Özel egzoz")
	for id in Data.EXHAUSTS:
		var q: Dictionary = Data.EXHAUSTS[id]
		if not q.has("pack"):
			continue
		var x := Game.with_special(c, "exhaust", id)
		body.add_child(card([row([label("★ " + q.name, 38, Color("9a6a0c"), true), _fix_w(label("+%d beygir" % roundi(Game.base_hp(c) * q.power), 32, RED, true))]), label(q.about, 29, MUTED)] + _compare(x) + [row([button("Dinle", func(): voice.demo(x), Color("e6d9b8")), special_b(c, "exhaust", id)])], Color("e3f0de") if id == Game.exhaust(c) else GOLD_CARD))
	body.add_child(label("Parçacı egzozları", 38, INK, true))
	for id in Data.EXHAUSTS:
		var q: Dictionary = Data.EXHAUSTS[id]
		if q.has("pack"):
			continue
		var mine: bool = id == Game.exhaust(c)
		var hear := button("Dinle", func(): voice.demo(c, id), Color("e6d9b8"))
		var b := button("✓ Takılı", Callable(), GREEN, false) if mine else button("Altta duruyor", Callable(), PETROL, false) if id == c.get("exhaust", "stok") else _buy_b(q.level, "kriko", Game.exhaust_cost(c, id), _set_exhaust.bind(id))
		body.add_child(card([row([label(("✓ " if mine else "○ ") + q.name, 38, GREEN if mine else INK, true), _right(label("+%d beygir" % roundi(Game.base_hp(c) * q.power), 32, RED, true))]), label(q.about, 29, MUTED)] + _swap(id, "exhaust", id) + [row([hear, b])], Color("e3f0de") if mine else Color("fffdf7")))
	foot.add_child(button("Geri", func(): go("work"), PETROL))

func _set_exhaust(id: String) -> void:
	if Game.set_exhaust(cur, id, _home()) != "ok":
		toast("Paran yetmiyor.")
		return
	_fitted("Egzoz takılıyor", 60, "%s egzoz takıldı." % Data.EXHAUSTS[id].name, true)

func _tune(id: String) -> void:
	if Game.tune(cur, id, _home()) == "ok":
		_fitted("%s takılıyor" % Data.TUNES[id].name, 60, "%s takıldı." % Data.TUNES[id].steps[Game.mod(cur, id) - 1], false)
	else:
		toast("Paran yetmiyor.")

## Parça takıldı: zaman geçer, araba yenilenir, istersek sesi duyulur.
func _fitted(text: String, mins: int, done: String, loud: bool) -> void:
	if not Game.cured.is_empty():
		done += " Biten arıza: %s." % names(Game.cured)
		Game.cured = []
	play("ratchet")
	forget(cur)
	var at := scroll.scroll_vertical
	places.work_time(mins, text, func():
		play("good")
		if is_instance_valid(car_node):
			car_node.refresh(cur)
		draw_screen()
		toast(done, 3)
		if loud:
			voice.demo(cur)
		await get_tree().process_frame
		scroll.scroll_vertical = at)

## Duruş seçenekleri: önce arabanın üstünde görünür, beğenince takılır.
func _stance(title: String, key: String, list: Dictionary) -> void:
	var c := cur
	body.add_child(label(title, 44, INK, true))
	for id in list:
		var mine: bool = id == c.get(key, "stok")
		var b := button("✓ Takılı", Callable(), GREEN, false) if mine else _flat_b(6, "kriko", Game.stance_cost(c, key, id), func():
			if Game.set_stance(c, key, id):
				_fitted("%s ayarlanıyor" % title, 45, "%s: %s." % [title, list[id].name], false)
			else:
				toast("Paran yetmiyor."))
		if not mine and key == "ride" and list[id].has("pack"):
			b = _part_b(Game.air_cost(c), func():
				if Game.set_stance(c, key, id):
					_fitted("Hava yastıkları takılıyor", 45, "Havalı süspansiyon takıldı. Düğmesine bas!", false)) if Game.body_pack(c) else gold(Store.price("govde"), open_pack.bind("govde"))
		if not mine and id == "stok" and not b.disabled:
			b.text = "Bedava"
		var see := button("Üstünde gör", func():
			var x := c.duplicate(true)
			x[key] = id
			look_at_part("teker")
			car_node.refresh(x), Color("e6d9b8"))
		var y := c.duplicate(true)
		y[key] = id
		body.add_child(card([label(list[id].name, 36, INK, true), label(list[id].about, 29, MUTED)] + ([] if mine else _effect_row(y)) + [row([see, b])], Color("e3f0de") if mine else Color("fffdf7")))

func _kit_text(c: Dictionary) -> String:
	var n: int = c.get("kit", []).size()
	return "%d özel parça takılı" % n if n > 0 else "Fabrika görünüşü"

## Havalı süspansiyonun düğmeleri: araba göz önünde iner kalkar.
func _air_row(c: Dictionary) -> void:
	if c.get("ride", "stok") != "hava":
		return
	var l := []
	for i in 3:
		var b := button(Data.AIR[i][0], _air.bind(c, i), YELLOW if c.get("air", 1) == i else Color("e6d9b8"))
		b.add_theme_font_size_override("font_size", 28)
		l.append(b)
	body.add_child(row(l, 10))

func _air(c: Dictionary, v: int) -> void:
	if not Game.set_air(c, v):
		return
	play("hava")
	if is_instance_valid(car_node):
		car_node.refresh(c)
	if screen == "drive":
		drive.set_stiff(1.0 + 0.35 * Game.mod(c, "susp") + Game.ride_stiff(c))
	else:
		draw_screen()

## Paketten çıkan parça: ilk takılışı bedava, sonraki arabalarda oyun parasıyla.
func _part_b(cost: int, fit: Callable) -> Button:
	return button("Tak, ilk sefer bedava" if cost == 0 else "Tak: " + Data.money(cost), fit, YELLOW)

## Parçanın düğmesi: paketi olana _part_b, cash olanlar oyun parasıyla, ötekiler altın anahtar.
func _kit_b(c: Dictionary, id: String) -> Button:
	var q: Dictionary = Data.KITS[id]
	var fit := func():
		if Game.set_kit(c, id, true):
			look_at_part(id)
			_fitted("%s takılıyor" % q.name, 40, "%s takıldı." % q.name, false)
		else:
			toast("Paran yetmiyor.")
	if Game.body_pack(c):
		return _part_b(Game.kit_fee(c, id), fit)
	if q.has("cash"):
		return _flat_b(q.level, "anahtar", Game.kit_cost(c, id), fit)
	return gold(Store.price("govde"), open_pack.bind("govde"))

## Tampon, etek, kanat... Önce üstünde görülür, beğenilince takılır.
func _s_kits() -> void:
	_stage()
	var c := cur
	var on: Array = c.get("kit", [])
	body.add_child(row([label("Tampon, etek, kanat", 44, INK, true), _right(label("%d takılı" % on.size(), 32, GREEN, true))]))
	body.add_child(label("Her parça ayrı takılır, arabanın rengine boyanır ve değerini artırır.", 29, MUTED))
	for id in Game.kits_for(c.model):
		var q: Dictionary = Data.KITS[id]
		var mine: bool = id in on
		var b := button("✓ Takılı, sök", func():
			Game.set_kit(c, id, false)
			_fitted("%s sökülüyor" % q.name, 15, "%s söküldü." % q.name, false), GREEN) if mine else _kit_b(c, id)
		var see := button("Onsuz gör" if mine else "Üstünde gör", func():
			var x := c.duplicate(true)
			x["kit"] = on.filter(func(k): return k != id) if mine else Game.with_kit(on, id)
			look_at_part(id)
			car_node.refresh(x), Color("e6d9b8"))
		body.add_child(card([label(q.name if q.has("cash") else "★ " + q.name, 36, INK if q.has("cash") else Color("9a6a0c"), true), label(q.about, 29, MUTED), row([see, b])], Color("e3f0de") if mine else (Color("fffdf7") if q.has("cash") else GOLD_CARD)))
	foot.add_child(button("Geri", func():
		car_node.refresh(c)
		go("work"), PETROL))

func _s_rimshop() -> void:
	_stage()
	var c := cur
	_air_row(c)
	_stance("Yükseklik", "ride", Data.RIDES)
	_stance("Lastik ölçüsü", "tread", Data.TREADS)
	body.add_child(label("Jant seç", 44, INK, true))
	_special_title("Özel jantlar")
	for id in Data.RIMS:
		if not Data.RIMS[id].has("pack"):
			continue
		body.add_child(card([label("★ " + Data.RIMS[id].name, 36, Color("9a6a0c"), true)] + _worth_row(Game.clean_value(Game.with_special(c, "rim", id)) - Game.clean_value(c)) + [row([button("Üstünde gör", func():
			look_at_part("teker")
			car_node.refresh(Game.with_special(c, "rim", id)), Color("e6d9b8")), special_b(c, "rim", id)])], Color("e3f0de") if id == Game.rim(c) else GOLD_CARD))
	body.add_child(label("Parçacı jantları", 38, INK, true))
	for id in Data.RIMS:
		if Data.RIMS[id].has("pack"):
			continue
		var mine: bool = id == Game.rim(c)
		var b := button("✓ Takılı", Callable(), GREEN, false) if mine else _buy_b(6, "kriko", Game.rim_cost(c, id), func():
			if Game.set_rim(c, id):
				_fitted("Jantlar takılıyor", 45, "%s jantlar takıldı." % Data.RIMS[id].name, false)
			else:
				toast("Paran yetmiyor."))
		if not mine and Game.level() >= 6 and _lack("kriko") == "":
			b.text = Data.money(Game.rim_cost(c, id)) if id != "stok" else "Bedava"
		body.add_child(card([row([label(Data.RIMS[id].name, 36, INK, true), _fit(b)])]))
	foot.add_child(button("Geri", func():
		car_node.refresh(c)
		go("work"), PETROL))

# --- Boya, sticker, plaka ---
func _swatches(title: String, key: String, look: Dictionary, names_: Array) -> void:
	body.add_child(label("%s: %s" % [title, look[key]], 34, INK, true))
	var items := []
	for k in names_:
		var b := button("", func():
			look[key] = k
			_keep_scroll(), Data.rgb(k))
		b.custom_minimum_size = Vector2(0, 76)
		if look[key] == k:
			for st in ["normal", "hover"]:
				var sb := style(Data.rgb(k), 22, 10)
				sb.set_border_width_all(9)
				sb.border_color = YELLOW
				b.add_theme_stylebox_override(st, sb)
		items.append(b)
		if items.size() == 10:
			body.add_child(row(items, 9))
			items = []
	if not items.is_empty():
		body.add_child(row(items, 9))

# --- Özel paketler (gerçek para) ---
## Herkes görür; paketi olmayan altın anahtara basınca satın alma sayfası açılır.
const GOLD := Color("d9a12b")
const GOLD_CARD := Color("fff0c4")

class KeyIcon extends Control:
	## Halkalı araba anahtarı: kumandalı baş, dişli uç, küpe.
	func _draw() -> void:
		var k := minf(size.x, size.y) / 100.0
		draw_set_transform(size / 2, -0.6, Vector2(k, k))
		var d := Color("2a1c05")
		var s := StyleBoxFlat.new()
		s.bg_color = d
		s.set_corner_radius_all(14)
		draw_style_box(s, Rect2(-22, -20, 44, 40))
		draw_circle(Vector2(-6, 0), 5, Color("ffd97a"))
		draw_circle(Vector2(9, 0), 5, Color("ffd97a"))
		draw_rect(Rect2(20, -6, 32, 12), d)
		draw_colored_polygon(PackedVector2Array([Vector2(30, 5), Vector2(35, 15), Vector2(40, 5), Vector2(45, 13), Vector2(50, 5)]), d)
		draw_arc(Vector2(-33, 0), 13, 0, TAU, 24, d, 5, true)

## Altın anahtarlı düğme.
func gold(t: String, cb: Callable) -> Button:
	var b := button(t, cb, GOLD)
	for k in ["normal", "hover", "pressed"]:
		var s: StyleBoxFlat = b.get_theme_stylebox(k)
		s.content_margin_left = 92
	var i := KeyIcon.new()
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	i.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	i.offset_left = 10
	i.offset_right = 92
	b.add_child(i)
	return b

## Alınan paketin ilk arabası ilana düşünce sokakta da yerini alır.
func _pack_ads(dt: float) -> void:
	var c := Game.pack_tick(dt, screen in CALM and not modal.visible)
	if not c.is_empty() and world_kind == "town":
		outside.city().sync()

func open_pack(id: String) -> void:
	if screen != "pack":
		set_meta("pack_from", screen)
	set_meta("pack", id)
	go("pack")

func _pack_foot(id: String) -> void:
	foot.add_child(gold(Store.ITEMS[id].name, open_pack.bind(id)))

## Özel parçanın düğmesi: paketi olan takar ve söker, olmayan anahtarı görür.
func special_b(c: Dictionary, key: String, id: String) -> Button:
	var p := Game.special_pack(key)
	if not Store.has(p):
		return gold(Store.price(p), open_pack.bind(p))
	if Game.special(c, key) == id:
		return button("✓ Takılı, sök", _set_special.bind(key, ""), GREEN)
	return _part_b(Game.special_cost(c, key, id), _set_special.bind(key, id))

func _set_special(key: String, id: String) -> void:
	var name_: String = Data.TUNES[key].name if Data.TUNES.has(key) else {"engine": "Motor", "exhaust": "Egzoz", "rim": "Jant"}[key]
	var was := Game.clean_value(cur)
	if not Game.set_special(cur, key, id):
		toast("Paran yetmiyor.")
		return
	var up := roundi((Game.clean_value(cur) - was) / 500) * 500
	if id == "":
		_fitted("%s sökülüyor" % name_, 15, "Eski parça yerine takıldı.", key in ["engine", "exhaust"])
	else:
		var n: String = {"engine": Data.ENGINES, "exhaust": Data.EXHAUSTS, "rim": Data.RIMS}[key][id].name if not Data.TUNES.has(key) else Data.TUNES[key].ozel.name
		_fitted("%s takılıyor" % n, 30, "%s takıldı! %d beygir%s" % [n, roundi(Game.power(cur)), ", değeri +%s." % Data.money(up) if up > 0 else "."], key in ["engine", "exhaust"])

func _special_title(t: String) -> void:
	body.add_child(label(t, 38, Color("9a6a0c"), true))
	body.add_child(label("Seviye ve alet istemez, arabanın değerini artırır. Her parçanın ilk takılışı bedava, sonraki arabalarında oyun parasıyla takılır.", 27, MUTED))

func _chips(look: Dictionary, key: String, table: Dictionary, per: int) -> void:
	var items := []
	for id in table:
		var q: Dictionary = table[id]
		var ok: bool = Game.level() >= q.level
		var b := button(q.name if ok else "%s\nseviye %d" % [q.name, q.level], func():
			look[key] = id
			_keep_scroll(), YELLOW if look[key] == id else (GOLD_CARD if q.has("pack") else Color("e6d9b8")), ok)
		b.custom_minimum_size.y = 84
		b.add_theme_font_size_override("font_size", 27)
		items.append(b)
		if items.size() == per:
			body.add_child(row(items, 9))
			items = []
	if not items.is_empty():
		body.add_child(row(items, 9))

func _keep_scroll() -> void:
	var at := scroll.scroll_vertical
	draw_screen()
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = at

## Görünüm önce arabada denenir, beğenince ödenir.
func _s_paint() -> void:
	_stage()
	var c := cur
	var look: Dictionary = get_meta("look")
	var show := c.duplicate()
	show.merge(look, true)
	show.erase("matte")
	show["resprayed"] = true
	car_node.refresh(show)
	body.add_child(label("Boya ve dövme", 44, INK, true))
	var tab: String = get_meta("boya_tab", "renk")
	var tabs := []
	for q in [["renk", "Renk"], ["iki", "İki renk"], ["dovme", "Dövme"], ["serit", "Şerit, numara"]]:
		tabs.append(button(q[1], func():
			set_meta("boya_tab", q[0])
			_turn_to(look)
			scroll.scroll_vertical = 0
			draw_screen(), YELLOW if tab == q[0] else Color("e6d9b8")))
	body.add_child(row(tabs, 9))
	var colors: Array = Data.COLORS.keys() + (Data.PAINTS.keys() if Game.level() >= 6 else [])
	match tab:
		"renk":
			_swatches("Renk", "color", look, colors)
			body.add_child(label("Boya cinsi", 34, INK, true))
			_chips(look, "finish", Data.FINISHES, 4)
		"iki":
			body.add_child(label("İkinci renk nereye?", 34, INK, true))
			_chips(look, "iki", Boya.IKILI, 4)
			if look.iki != "yok":
				_swatches("İkinci renk", "iki_renk", look, colors)
				_swatches("Gövde rengi", "color", look, colors)
			if Game.level() >= 8:
				body.add_child(label("Yakışan uyumlar", 34, INK, true))
				var items := []
				for u in Boya.UYUM:
					items.append(button(u[0], func():
						look.merge({"color": u[1], "iki_renk": u[2], "iki": u[3], "skin": "yok"}, true)
						_keep_scroll(), Color("e6d9b8")))
					items[-1].add_theme_font_size_override("font_size", 27)
					if items.size() == 2:
						body.add_child(row(items, 9))
						items = []
		"dovme":
			_s_tattoo(look, colors)
		"serit":
			body.add_child(label("Şerit ve kaplama", 34, INK, true))
			_chips(look, "skin", Boya.shown(Data.SKINS, c.get("skin", "yok")), 4)
			if look.skin != "yok" or look.num > 0:
				_swatches("Birinci renk", "skin1", look, colors)
				_swatches("İkinci renk", "skin2", look, colors)
			if Game.level() >= 11:
				body.add_child(row([label("Yarış numarası: %s" % (str(look.num) if look.num > 0 else "yok"), 34, INK, true), _small("-1", func():
					look.num = posmod(look.num - 1, 100)
					_keep_scroll()), _small("+1", func():
					look.num = posmod(look.num + 1, 100)
					_keep_scroll()), _small("+10", func():
					look.num = posmod(look.num + 10, 100)
					_keep_scroll())], 8))
	var home_ := _home()
	var cost := Game.look_cost(c, look, home_)
	foot.add_child(button("Vazgeç", func():
		car_node.refresh(c)
		go("work"), PETROL))
	for q in [[Data.SKINS[look.skin], look.skin, c.get("skin", "yok")], [Data.FINISHES[look.finish], look.finish, c.get("finish", "parlak")]]:
		if q[0].has("pack") and not Store.has(q[0].pack) and q[1] != q[2]:
			_pack_foot(q[0].pack)
			return
	if home_ and not Game.has("tabanca"):
		foot.add_child(button("Boya tabancası lazım", func(): toast("Boya tabancası oto yedek parçacıda (seviye 13). Şimdilik tamircide boyat.", 3.4), Color("e6d9b8")))
		return
	foot.add_child(button("Uygula: %s" % Data.money(cost), func():
		var old := c.duplicate(true)
		if not Game.set_look(c, look, home_):
			toast("Paran yetmiyor.")
			return
		play("cash")
		forget(c)
		if home_ and old.color != c.color:
			work.spray(c, old)
		else:
			_fitted("Boya kuruyor", 120, "Yeni görünüm hazır!", false)
			go("work"), GREEN, cost > 0))

## Araba, seçilen şeyin göründüğü yana döner.
func _turn_to(look: Dictionary) -> void:
	auto_turn = false
	match get_meta("boya_tab", "renk"):
		"dovme": yaw_to = {"kapi": 1.35, "arka": 1.9, "kaput": 0.25, "tavan": 0.25, "yankaput": 0.8}[look.dov_yer]
		"iki": yaw_to = 0.95
		_: yaw_to = 0.7

## Dövme seçimi: resmi, yeri, boyu, rengi.
func _s_tattoo(look: Dictionary, colors: Array) -> void:
	if Game.level() < Boya.DOVME_LEVEL:
		body.add_child(label("Araç dövmesi %d. seviyede açılır." % Boya.DOVME_LEVEL, 32, MUTED))
		return
	var at := Boya.DOVME.find(look.dov)
	body.add_child(row([label("Dövme: %s" % (Boya.DOVME_AD[at] if at >= 0 else "yok"), 34, INK, true), _small("Sil", func():
		look.dov = "yok"
		_keep_scroll())]))
	var items := []
	for i in Boya.DOVME.size():
		var id: String = Boya.DOVME[i]
		var b := button("", func():
			look.dov = id
			_turn_to(look)
			_keep_scroll(), YELLOW if look.dov == id else Color("e6d9b8"))
		b.custom_minimum_size = Vector2(0, 116)
		b.tooltip_text = Boya.DOVME_AD[i]
		var pic := TextureRect.new()
		var a := AtlasTexture.new()
		a.atlas = preload("res://models/sticker/dovme_menu.png")
		a.region = Rect2(i % 6 * 96, i / 6 * 96, 96, 96)
		pic.texture = a
		pic.modulate = INK
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		b.add_child(pic)
		items.append(b)
		if items.size() == 6:
			body.add_child(row(items, 9))
			items = []
	if at < 0:
		return
	for q in [["Yeri", "dov_yer", Boya.YER], ["Boyu", "dov_boy", Boya.BOY]]:
		body.add_child(label(q[0], 34, INK, true))
		var picks := []
		for id in q[2]:
			var v: Variant = q[2][id]
			var b := button(v if v is String else v[0], func():
				look[q[1]] = id
				_turn_to(look)
				_keep_scroll(), YELLOW if look[q[1]] == id else Color("e6d9b8"))
			b.add_theme_font_size_override("font_size", 27)
			picks.append(b)
		body.add_child(row(picks, 9))
	_swatches("Dövme rengi", "dov_renk", look, colors)

func _s_plate() -> void:
	_stage()
	var c := cur
	if get_meta("plate_of", -1) != int(c.id):
		set_meta("plate_of", int(c.id))
		set_meta("plate_style", c.get("plate_style", "stok"))
		set_meta("plate_text", c.plate)
	var st: String = get_meta("plate_style")
	var show := c.duplicate()
	show["plate_style"] = st
	show["plate"] = get_meta("plate_text")
	car_node.refresh(show)
	body.add_child(label("Özel plaka", 44, INK, true))
	var q: Dictionary = Data.PLATES[st]
	var p := card([label(get_meta("plate_text"), 72, Color(String(q.fg)), true)], Color(String(q.bg)))
	p.get_child(0).get_child(0).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(p)
	if Game.level() < 7:
		body.add_child(label("Renkli plaka seviye 7'de açılır.", 34, RED))
	else:
		var items := []
		for id in Data.PLATES:
			var b := button(Data.PLATES[id].name, func():
				set_meta("plate_style", id)
				_keep_scroll(), Color(String(Data.PLATES[id].bg)))
			for k in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(k, Color(String(Data.PLATES[id].fg)))
			b.custom_minimum_size.y = 84
			b.add_theme_font_size_override("font_size", 27)
			items.append(b)
			if items.size() == 5:
				body.add_child(row(items, 9))
				items = []
		if not items.is_empty():
			body.add_child(row(items, 9))
	if Game.level() >= 25:
		var e := LineEdit.new()
		e.text = get_meta("plate_text")
		e.max_length = 11
		field(e)
		e.text_changed.connect(func(x): set_meta("plate_text", x.to_upper()))
		e.text_submitted.connect(func(_x): _keep_scroll())
		body.add_child(label("Plakaya ne yazsın? (%s)" % Data.money(Data.PLATE_TEXT), 32))
		body.add_child(e)
	else:
		body.add_child(label("İstediğin yazıyı koymak seviye 25'te açılır.", 29, MUTED))
	foot.add_child(button("Vazgeç", func():
		remove_meta("plate_of")
		car_node.refresh(c)
		go("work"), PETROL))
	var cost := (Data.PLATE_COST if st != c.get("plate_style", "stok") else 0) + (Data.PLATE_TEXT if get_meta("plate_text") != c.plate else 0)
	if q.has("pack") and not Store.has(q.pack) and st != c.get("plate_style", "stok"):
		_pack_foot(q.pack)
		return
	foot.add_child(button("Tak: %s" % Data.money(cost), func():
		if Game.set_plate(c, st, get_meta("plate_text")):
			play("cash")
			forget(c)
			remove_meta("plate_of")
			go("work")
			toast("Yeni plaka takıldı.")
		else:
			toast("Paran yetmiyor."), GREEN))

# --- Sürüş ---
const PUMP := Vector3(0, 0, -0.6) # iki pompa adasının arası, burun yola dönük

## Araba yürümeyecekse nedenini söyler. Binmeden önce sorulur: yoksa kapıda kalan araba yerinden kaybolur, düğmeler gizli kalır.
func refuse(c: Dictionary, why := "free") -> bool:
	if "olu" in c.defects and why == "free":
		dead_car(c)
		return true
	if why != "test" and Bakim.of(c).yag <= 0 and not Game.sick(c, "oil") and not Game.sick(c, "gasket"):
		ask("Motorda yağ yok", "Böyle çalıştırırsan motor yanar. Usta gelip yağını koysun mu?", [["Olur: %s" % Data.money(Bakim.rescue_cost(c)), func():
			toast("Yağ kondu, binebilirsin." if Bakim.rescue(c) else "Paran yetmiyor.")
			draw_screen()], ["Kalsın", Callable()]])
		return true
	if why != "test" and float(c.fuel) <= 1:
		if c.has("out"):
			ask("Depo boş", "Bu arabada benzin yok. Çekici nereye götürsün?", [["Benzinliğe, depo dolsun:\n%s" % Data.money(Game.rescue_gas(c)), _to_station.bind(c)], ["Garaja:\n%s" % Data.money(Game.tow_cost(c)), func():
				_tow_home(c)]] + gift("fuel", "depo bedava dolsun", func():
				Game.refuel(c, true)
				toast("Depo doldu, binebilirsin.")
				draw_screen()) + [["Kalsın", Callable()]])
			return true
		ask("Depo boş", "Bu arabada benzin yok. Çekici benzinliğe götürüp doldursun mu?", [["Olur, benzin dahil: %s" % Data.money(Game.rescue_gas(c)), func():
			Game.tow(c)
			Game.pump(c)
			Game.tick(Game.tow_min)
			play("cash")
			draw_screen()]] + gift("fuel", "depo bedava dolsun", func():
			Game.refuel(c, true)
			draw_screen()) + [["Kalsın", Callable()]])
		return true
	return false

func start_drive(c: Dictionary, from := [], why := "free") -> void:
	if refuse(c, why):
		hud.visible = true
		draw_screen()
		return
	trip = why
	trip_m = 0.0
	if why == "test":
		c.fuel = maxf(float(c.fuel), 15)
	cur = c
	where = "out"
	set_world("town")
	town.city.skip = int(c.id)
	town.city.sync()
	town.dogu.paid = false
	town.dogu.on = false
	town.dogu.lap = -1.0
	_shadow(70)
	show_car(c)
	if c.get("yadigar", false):
		Human.party() # el sallama hareketi
	drive = CarPhysics.new().setup(c, car_node.base)
	crash_fx = 0.0
	if kaza:
		kaza.queue_free()
	kaza = Kaza.new()
	town.add_child(kaza)
	_takla_end()
	kerbed = false
	told = {}
	grinds = 0
	steam = car_node.engine_smoke(c) if drive.leaky else null
	# Garajdan çıkış: araba kepengin içinde, burnu sokağa dönük bekler; kepenk açılır, sürüp çıkarsın.
	var p := Salon.AT + Vector3(Salon.LANES[1], 0, 2.6)
	drive.angle = -PI / 2
	gate_ready = false
	c.erase("nose")
	town.gate.put([0.0, 0.0])
	town.gate.busy = from.is_empty()
	roll = {}
	if from.is_empty():
		town.gate.want = [false, true]
	else:
		p = Vector3(from[0], 0, from[1])
		drive.angle = from[2]
	drive.pos = Vector2(p.x, p.z)
	drive_cam = drive.angle
	car_node.cockpit(cabin)
	voice.setup(c)
	quit_b.text = "Testi bitir" if why == "test" else "Çekici"
	pad.sel = "D"
	pad.refused = 0
	pad.changed = 0
	sel_seen = [0, 0]
	last_h = Vector2.ZERO
	car_node.close_all()
	car_node.refresh(c)
	dials.top = maxf(160, ceilf((drive.hp + 110) / 40.0) * 20)
	ctl.enter(car_node, c)
	if Game.night() > 0.5:
		ctl.beam = true
		ctl._apply()
	go("drive")
	tip("drive", "Necati Usta", "Önce motoru çalıştır! Soldaki direksiyonu parmağınla tutup çevir ya da jiroskopu aç, telefonu çevir. Pedalın üstüne basarsan tam, altına basarsan hafif basar. Geri gitmek için dur, vites kolunu R'ye çek, gaza bas; ileri için D.\n\nBenzini takip et, biterse yolda kalırsın. Kaldırıma yavaşça çıkabilirsin ama duvara vurursan kaporta ezilir!")

func _s_drive() -> void:
	sheet.visible = false
	_pin("Garaj", world.town_pos(World.GARAGE.x, World.GARAGE.y) + Vector3(0, 9, 0), Color("e8694f"), Callable())
	if outside.goal != null:
		_pin(outside.goal_name, outside.goal + Vector3(0, 4, 0), Color("2f6fd0"), Callable())
	for b in pins.get_children():
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _drive_near() -> String:
	var p := Vector3(drive.pos.x, 0, drive.pos.y)
	if Dag.here(p):
		return ""
	if p.x > 899.0:
		return "pist" if not town.dogu.paid and p.distance_to(Vector3(Dogu.GATE - 4.0, 0, Dogu.ZB)) < 14.0 and p.x < Dogu.GATE and car_node.position.y < 3.0 else ""
	for k in ([["expert", World.EXPERT]] if trip == "test" else [["garage", World.GARAGE], ["wash", World.WASH], ["fuel", World.STATION], ["mechanic", World.MECHANIC], ["expert", World.EXPERT], ["scrap", World.SCRAP], ["depot", World.DEPOT], ["gallery", World.GALLERY + Vector2(1, -0.2)]]):
		if p.distance_to(world.town_pos(k[1].x, k[1].y)) < {"wash": 8.2, "fuel": 11.5, "mechanic": 8.6, "expert": 7.6, "scrap": 9.5, "depot": 9.0, "gallery": 21.0}.get(k[0], 15.5):
			if k[0] == "depot" and Game.s.lots.is_empty() or k[0] == "wash" and not "dirt" in cur.defects or not Game.unlocked(k[0]) or k[0] == "gallery" and Game.s.gal == 0 or k[0] == "expert" and trip == "test" and cur.get("expert", false):
				continue
			if k[0] == "garage" and not gate_ready:
				continue
			return k[0]
	if trip != "test" and Game.unlocked("race") and Game.weekday() in Data.RACE_DAYS and Game.s.time > 1140 and p.distance_to(outside.place_at("race")) < 16:
		return "race"
	return ""

## Garajın kepengi arabaya açılır; içeri giren araba yerine yanaşır. Garaj doluysa açılmaz.
var gate_ready := false
func _gate_step(dt: float) -> bool:
	if not roll.is_empty():
		_roll_step(dt)
		return true
	var gate := town.gate
	var q := car_node.position - Salon.AT
	gate.tone(env)
	if q.length() < 26:
		gate.fill(int(cur.id))
	var inside := q.z < Salon.FRONT + 0.4 and q.z > gate.lo.z and absf(car_node.position.x) < 7
	if q.z > Salon.FRONT + 2.0:
		gate_ready = trip != "test"
	gate.busy = inside
	var room_for := trip != "test" and (inside or not _garage_full())
	if gate_ready and not room_for and q.distance_to(Vector3(-6.5, 0, Salon.FRONT)) < 9 and not told.has("full"):
		told["full"] = true
		toast("Garajda yer yok! Bir araba sat ya da garajını genişlet.", 3)
	gate.watch(q, 11.0, room_for)
	gate.step(dt)
	if gate_ready and inside and q.z < 4.6 and not modal.visible:
		gate_ready = false
		_roll_in()
		return true
	return false

func _garage_full() -> bool:
	return cur in Game.s.garage and Game.housed().filter(func(x): return x != cur).size() >= Game.slots()

func _drive_step(dt: float) -> void:
	var c := cur
	dt = kaza.pace(minf(dt, 0.05))
	social.ride(dt)
	yuva.drive(dt)
	if takla:
		_takla_step(dt)
		return
	drive_acc += dt
	var gas := 0.0 if modal.visible or float(c.fuel) <= 0 else pad.gas
	var brake := (1.0 if pulled and drive.vx > 0.5 else 0.0) if modal.visible else pad.brake
	pulled = pulled and modal.visible
	pad.kmh = drive.kmh()
	drive.sel = {"D": 1, "R": -1}.get(pad.sel, 2)
	if pad.sel == "R" and not modal.visible:
		# Geride fizik pedalları ters okur: gaz geri iter, fren durdurur.
		var x := gas
		gas = brake
		brake = x if float(c.fuel) > 0 else 0.0
	_stick(dt, c)
	_ground()
	drive.on = ctl.on
	drive.hand = ctl.hand or pad.sel == "P"
	bumps_in -= 1
	if drive_acc > 1.0 / 120 and (bumps_in <= 0 or dt > 0.03):
		bumps_in = 5
		bumps = town.city.around(Vector3(drive.pos.x, 0, drive.pos.y), 17.0)
	_ram(dt)
	while drive_acc > 1.0 / 120:
		drive_acc -= 1.0 / 120
		var old := drive.pos
		var turn := drive.angle
		drive.step(1.0 / 120, gas, brake, pad.steer)
		_collide(old, turn)
	_people()
	hit_wait -= dt
	trip_m += absf(drive.vx) * dt
	# Oyunda saat hızlı akar: bir metre yol, sayaca on metre yazar.
	c["yol"] = float(c.get("yol", 0.0)) + absf(drive.vx) * dt * 10
	if c.yol >= 1000:
		c.yol -= 1000
		c.km = int(c.km) + 1
	if trip == "test" and trip_m > 90:
		trip_m = 0.0
		var d := Game.feel(c)
		if d != "":
			play("bad")
			toast({"gearbox": "Vites vuruyor! Şanzımanda iş var.", "oil": "Arkadan mavi duman geliyor, motor yağ yakıyor!", "brakes": "Fren gıcırdıyor, balatalar bitik!", "gasket": "Hararet ibresi tırmanıyor, conta yanık!", "tires": "Direksiyon bir yana çekiyor, lastikler kabak!", "electric": "Motor tekliyor, arıza lambası yanıyor. Beyinde iş var!"}[d], 3)
		elif not has_meta("felt%d" % int(c.id)):
			set_meta("felt%d" % int(c.id), true)
			toast("Yolda başka bir şey hissedilmiyor.")
	c.fuel = maxf(0, float(c.fuel) - (absf(drive.vx) / 45.0 + gas * 0.12 * drive.hp / 100.0) * dt * float(ctl.on))
	if trip != "test" and ctl.on:
		_worn(Bakim.wear(c, absf(drive.vx) * dt, brake if drive.vx > 1.0 else 0.0, maxf(drive.scrub_f, drive.scrub_r) if absf(drive.vx) > 3.0 else 0.0), c)
	var v := drive.kmh()
	car_node.position.x = drive.pos.x
	car_node.position.z = drive.pos.y
	drive.grade = car_node.get_meta("tilt", Vector3.ZERO).y if Dogu.deck(car_node.position) > Dogu.NONE or Dag.on_road(car_node.position) else 0.0
	var h: Vector2 = town.city.settle(car_node, drive.angle, dt * 3) # teker zemini hemen izler, gövdeyi yaylar yumuşatır
	kaza.step(dt, town)
	_kerb()
	_rough(v)
	if drive.tip != 0.0:
		# Dıştaki tekerlerin üstünde dengede: gövde onların bastığı çizgide döner.
		var hinge := Vector3(0, 0, -signf(drive.tip) * drive.side)
		car_node.transform *= Transform3D(Basis(Vector3.RIGHT, -drive.tip), hinge - Basis(Vector3.RIGHT, -drive.tip) * hinge)
	if drive.over:
		_roll_over()
		return
	_aftermath(dt, c)
	# Bordüre çıkınca tok bir ses ve küçük bir yavaşlama; hasar yok.
	if rough > 0.0 or Dogu.deck(car_node.position) > Dogu.NONE or Dag.on_road(car_node.position): # kasisin sesi ayrıdır, köprü yolu ise yokuştur
		last_h = h
	elif maxf(absf(h.x - last_h.x), absf(h.y - last_h.y)) > 0.07:
		last_h = h
		if v > 4:
			sounds.tumsek.volume_db = lerpf(-12, 0, clampf(v / 50, 0, 1))
			play("tumsek")
			drive.vx *= 0.97
	if _gate_step(dt):
		return
	town.city.hazards = City.body_of(car_node.position, drive.angle) + yuva.bodies()
	town.city.hazard_car = true
	town.city.step(dt, car_node.position)
	outside.draw_map(car_node.position, drive.angle + PI / 2, dt)
	if outside.goal != null and car_node.position.distance_to(outside.goal) < 13:
		toast("Geldin: " + outside.goal_name)
		outside.set_goal(null)
		draw_screen()
	_climb(dt)
	if Dag.on_road(car_node.position):
		town.rules.limit = 50
	elif Dogu.on_road(car_node.position):
		town.rules.limit = 0 if car_node.position.x > 940 and car_node.position.y < 3.0 else 50
		_track(v, dt)
	else:
		town.rules.watch(car_node.position, drive.angle, v, dt)
	dials.limit = town.rules.limit
	dials.radar = town.rules.radar_ahead(car_node.position)
	if v < 6 and trip != "test":
		story_stop(car_node.position, 15.0)
		job_stop(car_node.position, 11.0)
	_idol(v, dt)
	# ABS ayağın altında titrer; kilitlenen tekeri oyuncu ilk seferinde anlasın.
	if drive.pulse and v > 12 and Engine.get_process_frames() % 6 == 0:
		Game.buzz(18)
	if drive.jam > 0.6 and v > 25 and not has_meta("kilit%d" % int(c.id)):
		set_meta("kilit%d" % int(c.id), true)
		toast("Tekerler kilitlendi! Bu arabada ABS yok: frene yarım bas ya da bırakıp yeniden bas.", 4)
	var held := pad.brake
	_level(squeal, held * clampf(v / 45, 0, 1) * (1.0 if "brakes" in c.defects else 0.6))
	_marks(v)
	_level(screech, clampf(maxf(drive.scrub_f, drive.scrub_r) * 0.9 - 0.15, 0, 1) * (1.0 - drive.soft) if v > 8 else 0.0)
	car_node.pose(drive, dt)
	car_node.lights(pad.brake > 0.1, drive.gear < 0)
	car_node.smoke.emitting = ctl.on and Game.sick(c, "oil") and gas > 0.3
	voice.update(drive.rpm, gas if drive.gear >= 0 else brake, ctl.on, cabin, dt)
	# Hava kararınca farlar kendiliğinden yanar; elle söndürürsen o yolculukta karışmaz.
	var dim := maxf(night_at, maxf(Hava.look()[3] * 0.9, maxf(Hava.raining(), Hava.snowing()) * 0.6))
	if dim > 0.3 and not ctl.beam and not ctl.dusk:
		ctl.beam = true
		ctl._apply()
	if dim > 0.3:
		ctl.dusk = true
	car_node.night_lights(ctl.beam and dim > 0.35)
	if ctl.beam and dim <= 0.35 and not car_node.get_meta("beam", false):
		car_node.headlights(true)
	# Kamera gecikmeli döner, hızlandıkça açılır ve hafif uzaklaşır: hız hissi.
	drive_cam = lerp_angle(drive_cam, drive.angle + (PI if drive.gear < 0 and drive.vx < -1.5 else 0.0), 1.0 - exp(-dt * 3.2))
	var f := Vector3(cos(drive_cam - pad.look.x * PI), 0, -sin(drive_cam - pad.look.x * PI))
	var tall: float = maxf(0, car_node.top - 1.5)
	# Hız hissi: hızlandıkça görüş açılır, kamera alçalır, gaza basınca geride kalır, yol titretir.
	var fast := pow(clampf(v / 125.0, 0, 1), 0.8)
	drive_lag = lerpf(drive_lag, clampf(drive.ax * 0.16, -0.5, 0.85), minf(1, dt * 3.5))
	cam.fov = lerpf(cam.fov, lerpf(50, 78, fast) + maxf(0.0, drive_lag) * 3.0, minf(1, dt * 3))
	var road := Vector2(sin(trip_m * 1.9) + sin(trip_m * 4.7), sin(trip_m * 2.3) + sin(trip_m * 5.9)) * 0.007 * fast * fast + kaza.rattle()
	cam.h_offset = road.x
	cam.v_offset = road.y
	cam.position = car_node.position - f * (car_node.half + 4.3 - fast * 0.55 + drive_lag + tall * 2) + Vector3(0, 2.7 - fast * 0.85 + tall * 1.4, 0)
	cam.look_at(car_node.position + f * 3.5 + Vector3(0, 0.9 + tall, 0))
	car_node.cockpit(cabin)
	if cabin:
		# Sürücü koltuğu: baş viraja hafifçe döner.
		var s := car_node.headroom(car_node.eye())
		cam.fov = 56 + 13.0 * fast
		cam.h_offset *= 0.45
		cam.v_offset *= 0.45
		cam.global_transform = car_node.chassis.global_transform * Transform3D(Basis.IDENTITY, s).looking_at(s + Vector3(1, -0.2 - pad.look.y * 0.5, drive.steer * 0.35).rotated(Vector3.UP, -pad.look.x * 1.9))
	car_node.cabin_light(cabin and ctl.dome)
	Sofor.drive(car_node, drive.steer, cabin)
	ctl.step(dt, cabin)
	cam.near = 0.12 if cabin else (0.3 if drive.pos.x > 880 else 0.05) # açık arazide uzaktaki yüzeyler titremesin
	cabin_b.text = "Dışarıdan" if cabin else "İçeriden"
	dials.bare = cabin
	dials.kmh = v
	dials.rpm = drive.rpm
	dials.gear = pad.sel if pad.sel in ["P", "N"] else ("R" if drive.gear < 0 else str(drive.gear + 1))
	dials.fuel = c.fuel
	dials.heat = ctl.heat
	dials.lamps = Lamba.of(c, drive) if ctl.on else []
	_symptoms(v, brake)
	dials.position = Vector2(edge, hud.size.y + 34)
	if not cabin or dials.lamps != [] or dials.has_meta("dolu"):
		dials.queue_redraw()
		dials.set_meta("dolu", not cabin or dials.lamps != [])
	var n := 0
	out_b.visible = v < 4 and trip == "free"
	air_b.visible = c.get("ride", "stok") == "hava"
	air_b.text = Data.AIR[posmod(c.get("air", 1) - 1, 3)][0]
	gyro_b.lit = pad.gyro
	four_b.visible = drive.four
	four_b.lit = drive.mode > 0
	four_b.text = ["Arka çeker", "4x4", "Ağır 4x4"][drive.mode]
	out_b.lit = out_b.visible
	for b in [cabin_b, gyro_b, horn_b, quit_b, out_b, air_b, four_b]:
		if not b.visible:
			continue
		b.size = Vector2(118, 130)
		b.position = Vector2(ui.size.x - edge - 126 - (n % 3) * 138, 272 + n / 3 * 142)
		n += 1
	var near := _drive_near()
	act.visible = near != "" and v < 25 and ctl.on
	act.text = {"garage": "Garaja gir", "fuel": "Benzin doldur: %s" % Data.money((100 - float(c.fuel)) * Game.FULL_TANK / 100.0), "depot": "Mezata gir", "wash": "Arabayı yıka", "mechanic": "Tamirciye sok", "expert": "Ekspertize sok: %s" % Data.money(Game.expert_cost(c)) if trip == "test" else "Ekspertiz ve muayene", "scrap": "Hurdacıda in", "gallery": "Galeriye koy", "race": "Yarışa gir", "pist": "Test pistine gir: %s" % Data.money(Dogu.FEE), "": ""}[near]
	act.size = Vector2(620, 110)
	act.position = Vector2(ctl.mid - 310, ctl.start_b.position.y)
	if c.fuel <= 0 and v < 1 and not modal.visible and trip == "test":
		outside.end_test()
		toast("Benzin bitti, satıcı arabayı geri aldı.")
	elif c.fuel <= 0 and v < 1 and not modal.visible and veil == null:
		play("bad")
		_no_gas(c)

## Benzin yolda bitti: çekici benzinliğe mi götürsün, garaja mı? free: çekici reklamdan bedava.
func _no_gas(c: Dictionary, free := false) -> void:
	ask("Çekici geldi" if free else "Benzin bitti!", ("Çekici bedava. " if free else "Yolda kaldın. ") + "Nereye götürsün? Benzinlikte depon dolar, yoluna devam edersin. Garajda deposu boş kalır.", [
		["Benzinliğe, depo dolsun:\n%s" % Data.money(Game.rescue_gas(c, free)), _to_station.bind(c, free)],
		["Garaja:\n%s" % ("bedava" if free else Data.money(Game.tow_cost(c))), _tow_home.bind(c, free)]] + ([] if free else gift("tow", "çekici bedava", _no_gas.bind(c, true))))

## Çekici arabayı pompanın önüne bırakır, depo dolar, oradan sürülür.
func _to_station(c: Dictionary, free := false) -> void:
	if not free:
		Game.tow(c)
	curtain("Çekici benzinliğe götürüyor", func():
		Game.tick(30 if free else Game.tow_min)
		var paid := Game.pump(c)
		c.erase("out")
		outside.talk = {}
		outside.hide()
		var p := World.new_pos(World.STATION.x, World.STATION.y) + PUMP
		start_drive(c, [p.x, p.z, PI / 2])
		play("cash")
		toast("Depo doldu: %s. Yolun açık olsun!" % Data.money(paid) if c.fuel > 99.0 else "Paran yettiği kadar benzin kondu: %s." % Data.money(paid) if Game.s.cash >= 0 else "Kasan boş! Pompacı biraz benzini veresiye yazdı: %s." % Data.money(paid), 3.5))

## Yağ, lastik ya da balata azaldı ya da yolda bitti.
func _worn(k: String, c: Dictionary) -> void:
	if k == "":
		return
	play("bad")
	if k.ends_with("_az"):
		toast({"yag": "Motor yağı azaldı! Ustaya uğra, yoksa motor yolda durur.", "teker": "Lastiklerin dişi bitiyor. Değiştirmezsen patlar.", "fren": "Balatalar incelmiş, fren yakında tutmaz."}[k.trim_suffix("_az")], 4)
		return
	if k == "fren_bitti":
		toast("Balata bitti! Demir demire sürtüyor, frenin yarısı gitti. Ustaya sür.", 4)
		_rewear(c)
		return
	pulled = true
	if k == "teker_bitti":
		kaza.shake = maxf(kaza.shake, 0.3)
		_rewear(c)
		ask("Lastik patladı!", "Diş kalmamıştı, yolda patladı. Bagajda eski bir stepne var, seni ustaya kadar götürür ama araba çeker.", [["Stepneyi tak, 20 dakika", func():
			Game.tick(20)
			play("ratchet")
			toast("Stepne takıldı. Yavaş sür, lastik takımını yeniletmen lazım.", 3)], ["Çekici çağır: %s" % Data.money(Game.tow_cost(c)), _tow_home.bind(c)]])
		return
	_dry(c)

## Yağ bitti: motoru durdur. Devam eden motoru yakar.
func _dry(c: Dictionary) -> void:
	pulled = true
	ask("Motor yağsız kaldı!", "Kırmızı yağ lambası yandı, motor kendini kapattı. Böyle sürersen motor yanar.", [["Yağ getirt: %s, 25 dakika" % Data.money(Bakim.rescue_cost(c)), func():
		if Bakim.rescue(c):
			Game.tick(25)
			play("cash")
			toast("Yağ kondu. İlk fırsatta bakımını yaptır.", 3)
		else:
			toast("Paran yetmiyor.")
			_dry.call_deferred(c)], ["Çekici çağır: %s" % Data.money(Game.tow_cost(c)), _tow_home.bind(c)], ["Boş ver, sürmeye devam", func():
		Bakim.break_it(c, "yag")
		_rewear(c)
		toast("Motordan takırtı geliyor, mavi duman çıkıyor. Motor yağ yakıyor artık!", 4)]])

func _tow_home(c: Dictionary, free := false) -> void:
	if not free:
		Game.tow(c)
	Game.tick(30 if free else Game.tow_min)
	c.erase("out")
	go("garage", c)

## Kusur sürerken çıktı: fiziği aynı hızla yeniden kur.
func _rewear(c: Dictionary) -> void:
	Game.commit()
	var fresh := CarPhysics.new().setup(c, car_node.base)
	for k in ["mu", "dry", "stop", "worn", "pull", "bias", "leaky"]:
		drive.set(k, fresh.get(k))

func _insure_now(c: Dictionary) -> void:
	ask("Trafik sigortası", "%d günlük sigorta: %s" % [Bakim.INSURE_DAYS, Data.money(Bakim.premium(c))], [["Yaptır", func():
		toast("Sigorta yapıldı." if Bakim.insure(c) else "Paran yetmiyor.")], ["Sonra", Callable()]])

## Tekerlerin altındaki kasis ya da çukur: ses, sarsıntı ve hızlı girince sert vuruş.
var rough := 0.0
func _rough(v: float) -> void:
	var now := 0.0
	var front := 0.0
	for w: Node3D in car_node.wheels:
		var b := absf(Bozuk.at(car_node.global_transform * Vector3(w.position.x, 0, w.position.z)))
		now = maxf(now, b)
		if w.position.x > 0:
			front = maxf(front, b)
	if now > 0.02 and now > rough + 0.015 and v > 4 and rough_t <= 0.0:
		rough_t = 0.16
		rough = now
		var hard := clampf(v / 70.0, 0.0, 1.0)
		sounds.tumsek.volume_db = lerpf(-14, 2, hard)
		play("tumsek")
		car_node.yay.vy += 0.1 + hard * 0.55
		car_node.yay.vp += (0.5 if front > 0.02 else -0.5) * hard
		drive.vx *= 1.0 - 0.05 * hard
		kaza.shake = maxf(kaza.shake, hard * 0.16)
		if v > 45:
			Game.buzz(int(60 + 90 * hard))
			_feel("kasis", "Hop! Kasis ve çukurdan yavaş geç, alt takım vuruyor.")
			if trip != "test" and not Dogu.in_track(car_node.position):
				_bumped(Bakim.bump(cur, v, front > 0.02, Game.rng.randf()))
	rough = minf(rough, now) # yavaş yavaş çıkarken de sayılsın: kare sayısından bağımsız
	rough_t -= get_process_delta_time()
var rough_t := 0.0

func _bumped(k: String) -> void:
	match k:
		"":
			return
		"karter":
			play("bad")
			play("clunk")
			toast("Karter delindi, yağ boşalıyor! Hemen ustaya uğra, yoksa motor yolda durur.", 4)
		"tampon":
			play("clunk")
			car_node.refresh(cur)
			forget(cur)
			toast("Güm! Ön tampon yerinden oynadı. Kasisten yavaş geç.", 3.5)
		_:
			_worn(k, cur)
	Game.commit()

# --- Test pisti ---
var track_l: Label
func _enter_track() -> void:
	if town.dogu.paid:
		return
	if not Game.pay(Dogu.FEE, "pist"):
		play("bad")
		toast("Paran yetmiyor. Test pisti: " + Data.money(Dogu.FEE))
		return
	town.dogu.paid = true
	play("cash")
	toast("Kapı açılıyor! Burada hız sınırı ve ceza yok. Çıkana kadar istediğin kadar tur at.", 4)

func _track(v: float, dt: float) -> void:
	var d := town.dogu
	if not d.lapped.is_connected(_lapped):
		d.lapped.connect(_lapped)
	if d.watch(car_node.position, v, dt):
		var said := "Test bitti."
		if d.best > 0:
			said += " En iyi turun %s." % Dogu.clock(d.best)
		if d.quick > 0:
			said += " 0-100: %s sn." % _sec(d.quick)
		toast(said + " En yüksek hız %d km/s." % roundi(d.top_speed), 6)
	if d.on and Dogu.in_track(car_node.position):
		var rec: float = Game.s.get("pist", 0.0)
		_track_text("Tur %s   En iyi %s   0-100 %s   En hızlı %d" % [Dogu.clock(d.lap), Dogu.clock(d.best if d.best > 0 else rec), (_sec(d.quick) + " sn") if d.quick > 0 else ((_sec(d.run) + " sn") if d.run > 0.05 else "-"), roundi(d.top_speed)])
	else:
		_track_off()

## Zirve'nin son tırmanışı: süre yukarıda sayar.
func _climb(dt: float) -> void:
	match Zirve.drive(cur, car_node.position, dt):
		"vardi":
			play("good")
			ask("Yetiştin!", "Dağcı kurtuldu, hastaneye götürülüyor. Zirve on iki yıl sonra ilk görevini seninle yaptı.\n\nKarakola dön, Kâzım Ağabey seni bekliyor.", [["Devam", Callable()]])
		"gec":
			play("bad")
			ask("Süre doldu", "Dağcıyı helikopter aldı, merak etme. Karakola dön, kar varken yeniden deneyebilirsin.", [["Tamam", Callable()]])
	var t := Zirve.left()
	if t >= 0.0 and cur.has("kazanc"):
		_track_text("Dağ evine yetiş   Kalan %s" % Dogu.clock(t))
	elif not Dogu.on_road(car_node.position):
		_track_off()

func _track_text(text: String) -> void:
	if track_l == null or not is_instance_valid(track_l):
		track_l = label("", 30, Color.WHITE, true)
		var b := StyleBoxFlat.new()
		b.bg_color = Color(INK, 0.86)
		b.set_corner_radius_all(16)
		b.content_margin_left = 24
		b.content_margin_right = 24
		b.content_margin_top = 6
		b.content_margin_bottom = 6
		track_l.add_theme_stylebox_override("normal", b)
		track_l.autowrap_mode = TextServer.AUTOWRAP_OFF
		track_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ui.add_child(track_l)
	track_l.visible = true
	track_l.text = text
	track_l.reset_size()
	track_l.position = Vector2((ui.size.x - track_l.size.x) / 2, 26)

func _track_off() -> void:
	if track_l and is_instance_valid(track_l):
		track_l.visible = false

static func _sec(x: float) -> String:
	return ("%.1f" % x).replace(".", ",")

func _lapped(time: float, record: bool) -> void:
	var rec: float = Game.s.get("pist", 0.0)
	if rec == 0.0 or time < rec:
		Game.s["pist"] = snappedf(time, 0.01)
		Game.commit()
		play("good")
		toast("%s! Pist rekorun bu." % Dogu.clock(time), 4)
	else:
		toast("Tur: %s%s" % [Dogu.clock(time), ". Bugünün en iyisi!" if record else ""], 3)

## Vites kolu: sesi, yanlış geçiş uyarısı ve unutana hatırlatma.
var sel_seen := [0, 0]
var stuck_t := 0.0
func _stick(dt: float, c: Dictionary) -> void:
	if pad.changed != sel_seen[0]:
		sel_seen[0] = pad.changed
		ctl.say("elfren", -4)
		if "gearbox" in c.defects and pad.sel in ["D", "R"]:
			play("disli")
	if pad.refused != sel_seen[1]:
		sel_seen[1] = pad.refused
		play("disli")
		toast("Araba giderken olmaz! Önce dur, sonra kolu çek.")
	var lost: bool = ctl.on and drive.kmh() < 1 and (pad.brake > 0.6 and pad.sel == "D" or pad.gas > 0.6 and pad.sel in ["P", "N"])
	stuck_t = stuck_t + dt if lost else 0.0
	if stuck_t > 1.4:
		stuck_t = -4.0
		toast("Geri gitmek için vites kolunu R'ye çek, sonra gaza bas." if pad.sel == "D" else "Vites %s'de. Gitmek için kolu D'ye çek." % pad.sel)

## Arıza yolda ilk kez kendini gösterince bir kez söylenir.
var told := {}
var steam: CPUParticles3D
var grinds := 0
func _symptoms(v: float, brake: float) -> void:
	if drive.grind != grinds:
		grinds = drive.grind
		play("disli")
		drive.vx *= 0.96
		_feel("vites", "Vites %s geçmiyor! Şanzıman arızalı." % ("3'e" if drive.cap == 1 else "4'e"))
	if steam and is_instance_valid(steam):
		steam.emitting = drive.hot > 0.6
	if drive.hot > 0.75:
		_feel("hararet", "Hararet yükseldi, motor çekmiyor! Yavaş git ya da dur, soğusun.")
	if brake > 0.5 and v > 20 and drive.brake_g(drive.kor) < drive.cap_g * 0.85:
		_feel("isi", "Frenler ısındı, gevşedi! Biraz soğut. Büyük fren takarsan geç ısınır.")
	if drive.cut and v > 10:
		_feel("tekleme", "Motor tekliyor! Beyin arıza veriyor.")
	if drive.bias != 0.0 and brake > 0.6 and v > 30:
		_feel("fren", "Fren zor tutuyor! Balatalar bitik, mesafeni aç.")
	if drive.pull != 0.0 and v > 30:
		_feel("direksiyon", "Direksiyon %s çekiyor, sıkı tut." % ("sağa" if drive.pull > 0 else "sola"))

func _feel(k: String, text: String) -> void:
	if told.has(k):
		return
	told[k] = true
	toast(text, 3)

## Radar flaşı: ekran bir an beyazlar.
func _radar_flash() -> void:
	var r := ColorRect.new()
	r.color = Color(1, 1, 1, 0.75)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(r)
	var t := create_tween()
	t.tween_property(r, "color:a", 0.0, 0.35)
	t.tween_callback(r.queue_free)
	play("tik" if sounds.has("tik") else "click")

## Polis çevirince araba kendiliğinden durur.
var pulled := false
func _fined(kind: String, cost: int, text: String, cop: Dictionary) -> void:
	if kind == "uyari":
		cop["flash"] = 9.0
		pulled = true
		play("bad")
		Game.commit()
		ask("Polis çevirdi!", "“İyi günler, ehliyet ve ruhsat lütfen. %s Bu seferlik uyarıyorum, bir dahakine ceza yazarım.”\n\nMuayene ekspertizde yapılır, sigorta telefondaki Evrak sayfasında." % text, [["Sağ olun memur bey", Callable()]])
		return
	Game.ticket(kind, cost, text)
	if kind == "radar":
		toast("Radara yakalandın! %s Ceza: %s" % [text, Data.money(cost)], 4)
		return
	cop["flash"] = 9.0
	pulled = true
	play("bad")
	if kind == "evrak":
		ask("Polis çevirdi!", "“İyi günler, ehliyet ve ruhsat lütfen. %s”\n\nCeza: %s" % [text, Data.money(cost)], [["Tamam memur bey", Callable()], ["Evrak sayfasını aç", func():
			if Bakim.valid(cur, "sigorta"):
				toast("Muayene için arabayı ekspertize sür.", 3)
			else:
				_insure_now(cur)]])
		return
	ask("Polis çevirdi!", "“İyi günler, ehliyet ve ruhsat lütfen. %s”\n\nCeza: %s" % [text, Data.money(cost)], [["Tamam memur bey", Callable()]])

## Tekerlerin altı: kaçı çimde ya da toprakta?
func _ground() -> void:
	var right := 0.0
	var left := 0.0
	for w: Node3D in car_node.wheels:
		if world.is_soft(car_node.global_transform * Vector3(w.position.x, 0, w.position.z)):
			if w.position.z > 0:
				right += 0.25
			else:
				left += 0.25
	drive.soft = right + left
	drive.edge = (right - left) * 2.0
	drive.yol = Hava.hold(world, car_node.position, absf(drive.vx), false, drive.lug)
	drive.zincir = Hava.hold(world, car_node.position, absf(drive.vx), true, drive.lug) if Hava.chained(cur) else 0.0
	drive.kar = Hava.snow_at(car_node.position) * (0.15 if Hava.salted(world, car_node.position) else 1.0)
	_chains()
	if maxf(drive.yol, drive.zincir) < 0.45 and drive.kmh() > 25:
		_feel("kaygan", "Yol çok kaygan: yavaş git, frene hafif bas.")
	if drive.soft > 0.9 and drive.kmh() > 40 and drive.lug < 0.5:
		_feel("cim", "Çimdesin: tekerler az tutar, araba yavaşlar.")

## Zincirle giderken: takırtı, aşınma ve kopma.
var chain_t := 0.0
func _chains() -> void:
	if cur.get("gergi", {}).is_empty():
		return
	var v := drive.kmh()
	var dt := get_process_delta_time()
	chain_t -= dt * v
	if chain_t < 0 and v > 3 and Game.s.sound:
		chain_t = 14.0
		sounds.zincir.pitch_scale = randf_range(0.8, 1.15) + v * 0.004
		sounds.zincir.volume_db = -14.0 if Hava.snow_at(car_node.position) > 0.08 else -7.0
		sounds.zincir.play()
	match Zincir.drive(cur, v, Hava.snow_at(car_node.position), dt):
		"hizli":
			_feel("zhiz", "Zincirle 50'yi geçme, kopar!")
		"gevsek":
			_feel("zgev", "Zincir gevşek, çamurluğa vuruyor. Dur, yeniden ger.")
		"kuru":
			_feel("zkuru", "Burada kar yok. Zinciri sök, asfalt onu yer.")
		"koptu":
			play("bad")
			play("tumsek")
			car_node.refresh(cur)
			toast("Zincir koptu! Yenisini almadan karda çıkamazsın.", 4)

## Kilitlenen, kayan ya da patinaj yapan tekerlek asfaltta iz bırakır, sertse duman çıkarır.
func _marks(v: float) -> void:
	if skid == null:
		skid = Skid.new()
		town.add_child(skid)
	var wide: float = car_node.get_meta("wide") * 0.92
	var hard := 0.0
	var at := Vector3.ZERO
	for i in car_node.wheels.size():
		var w: MeshInstance3D = car_node.wheels[i]
		var k := drive.scrub_f if w.position.x > 0 else drive.scrub_r
		var p := car_node.global_transform * Vector3(w.position.x, 0, w.position.z)
		p.y = world.ground(p)
		var dirt := world.is_soft(p)
		if dirt:
			# Toprakta teker hep iz bırakır, kayınca koyulaşır.
			k = 0.0 if v < 2 else maxf(k, 0.45)
		skid.mark(i, p, wide, k, dirt)
		if dirt:
			continue
		if k > hard:
			hard = k
			at = Vector3(w.position.x, 0.12, 0)
	if puff == null or not is_instance_valid(puff):
		puff = Car.puffs(Color(0.93, 0.93, 0.93, 0.5), 22, 1.0)
		add_child(puff)
		dust = Car.puffs(Color(0.72, 0.6, 0.44, 0.95), 30, 1.5)
		dust.scale_amount_min = 1.6
		dust.scale_amount_max = 3.2
		add_child(dust)
	puff.emitting = hard > 0.72 and v > 12
	puff.position = car_node.global_transform * at
	puff.rotation = car_node.rotation
	puff.emission_box_extents = Vector3(0.1, 0.02, car_node.extent.z * 0.8)
	dust.emitting = drive.soft > 0.2 and v > 14
	dust.position = car_node.global_transform * Vector3(-car_node.half * 0.65, 0.1, 0)
	dust.rotation = car_node.rotation
	dust.emission_box_extents = puff.emission_box_extents

var bumps_in := 0 # çevredekiler beş karede bir yeniden toplanır
var bumps := []
func _hit(p: Vector2) -> bool:
	var q := Vector3(p.x, car_node.position.y if car_node else 0.0, p.y)
	return world.blocked(q) or not world.inside(q) or City.touch(bumps, q, drive == null or drive.velocity().length() < SOFT)

## Duvara, direğe ya da arabaya değince o yöndeki hız kesilir, araba yan yüzeyde kayar. Sert vurunca sac göçer.
func _collide(old: Vector2, turn: float) -> void:
	var f := Vector2(cos(drive.angle), -sin(drive.angle))
	var r := Vector2(-f.y, f.x)
	var a := car_node.half
	var b: float = car_node.extent.z
	# İnce direk ve ayak, köşelerin arasından gövdeye girmesin.
	var posts := {}
	for x in [a, 0.0, -a]:
		var w: Vector2 = drive.pos + f * x
		for l: Vector3 in world.posts_at(Vector3(w.x, 0, w.y)):
			var d := Vector2(l.x, l.y) - drive.pos
			var q := Vector2(d.dot(f), d.dot(r))
			if absf(q.x) < a + l.z - 0.05 and absf(q.y) < b + l.z - 0.05:
				posts[Vector2(clampf(q.x, -a, a), clampf(q.y, -b, b))] = (f * -signf(q.x)) if a + l.z - absf(q.x) < b + l.z - absf(q.y) else (r * -signf(q.y))
	for q: Vector2 in [Vector2(a, b), Vector2(a, -b), Vector2(a, 0), Vector2(-a, b), Vector2(-a, -b), Vector2(-a, 0), Vector2(0, b), Vector2(0, -b),
			Vector2(a, b * 0.5), Vector2(a, b * -0.5), Vector2(-a, b * 0.5), Vector2(-a, b * -0.5), Vector2(a * 0.5, b), Vector2(a * 0.5, -b), Vector2(a * -0.5, b), Vector2(a * -0.5, -b)] + posts.keys():
		var at: Vector2 = drive.pos + f * q.x + r * q.y
		var thin: bool = absf(q.x) == a * 0.5 or absf(q.y) == b * 0.5
		if not posts.has(q) and not (world.wall_at(Vector3(at.x, car_node.position.y, at.y)) if thin else _hit(at)):
			continue
		# Yüzeyin yönü: çevredeki boş noktaların ortalaması.
		var n := Vector2.ZERO
		for i in 12:
			var d := Vector2.from_angle(i * TAU / 12)
			if not _hit(at + d * 0.7):
				n += d
		if posts.has(q):
			n = posts[q]
		if n.length() < 0.5:
			n = old - at
		n = n.normalized()
		var into := -drive.velocity().dot(n)
		drive.pos = old + n * 0.025
		drive.angle = turn
		if into > 5.0:
			_thrown(q, n, into, f, r)
		elif into > 0:
			drive.set_velocity((drive.velocity() + n * into * 1.2) * 0.985)
			drive.yaw = clampf(drive.yaw, -0.6, 0.6)
			drive.angle += clampf(-f.cross(n), -1, 1) * 0.004 * signf(q.x) * signf(drive.vx + 0.01)
		if into > 1.2 and hit_wait <= 0:
			hit_wait = 0.8
			_crash(q, into, town.city.thing_at(Vector3(at.x, 0, at.y), 0.05))
		return

## Sert çarpma: araba geri teper, köşeden vurduysa kendi çevresinde savrulur.
func _thrown(q: Vector2, n: Vector2, into: float, f: Vector2, r: Vector2) -> void:
	var at := f * q.x + r * q.y
	var spin := at.x * n.y - at.y * n.x
	if _flat(q):
		spin = randf_range(-0.25, 0.25)
	drive.set_velocity((drive.velocity() + n * into * 1.24) * 0.82)
	drive.yaw = clampf(spin * into * 0.13, -2.8, 2.8)
	drive.daze = clampf(into * 0.055, 0.3, 1.1)
	# Yandan sert vurunca araba engelin üstüne devrilmek ister; köşeden çok hızlı vurunca o köşe tırmanır, öbür yana döner.
	if hit_wait > 0: # sürtünürken itmeler üst üste binmesin
		return
	var across := n.dot(r)
	drive.trip(-signf(across), into * absf(across) * 0.27)
	if absf(q.x) > 1 and q.y != 0.0 and into > 12.0 and not _flat(q):
		drive.trip(-signf(q.y), (into - 12.0) * 0.62)

# --- Devrilme ---
var takla: Takla
var kerbed := false
var upside_t := 0.0
var lying := false # araba ters kaldı, çekici sorusu cevap bekliyor

## Yana kayarak bordüre vuran tekerler takılır, araba o yana devrilmek ister.
func _kerb() -> void:
	var h: Array = car_node.get_meta("feet", [])
	if h.is_empty():
		return
	var d := signf(drive.vy)
	var up: float = (h[1] + h[3] - h[0] - h[2]) / 2 * d
	if up > 0.07 and not kerbed and absf(drive.vy) > 3.0:
		kerbed = true
		drive.trip(d, absf(drive.vy) * 0.5)
	elif up < 0.03:
		kerbed = false

func _roll_over() -> void:
	cabin = false
	car_node.cockpit(false)
	ctl.on = false
	voice.update(900, 0, false, false, 0.05)
	for x in [screech, squeal]:
		_level(x, 0.0)
	puff.emitting = false
	dust.emitting = false
	takla = Takla.new().setup(car_node, town, drive)
	town.add_child(takla)
	town.loose.rolling = true
	town.loose.step(car_node.position, bumps)
	takla.bumped.connect(_takla_bump)
	takla.rested.connect(_takla_rest)
	takla.crushed.connect(func(at: Vector3, deep: float): Game.crush(cur, at, deep))
	takla.start(drive)
	hit_wait = 0.0
	play("kaza2")

func _takla_end() -> void:
	lying = false
	if takla and is_instance_valid(takla):
		takla.queue_free()
	takla = null
	for x in [ctl, pad]:
		x.modulate.a = 1.0
	quit_b.visible = true
	cabin_b.visible = true
	if town:
		town.loose.rolling = false

## Yuvarlanırken sürüş hesabı durur; araba fizik cismini, kamera arabayı izler.
func _takla_step(dt: float) -> void:
	hit_wait -= dt
	car_node.global_transform = takla.global_transform
	var at := takla.global_position
	bumps_in -= 1
	if bumps_in <= 0:
		bumps_in = 5
		bumps = town.city.around(Vector3(at.x, 0, at.z), 17.0)
	town.loose.step(at, bumps)
	kaza.step(dt, town)
	town.city.hazards = [Vector3(at.x, 0, at.z)]
	town.city.hazard_car = true
	town.city.step(dt, Vector3(at.x, 0, at.z))
	outside.draw_map(at, drive.angle + PI / 2, dt)
	for x in [act, out_b, quit_b, air_b, four_b, cabin_b]:
		x.visible = false
	for x in [ctl, pad]:
		x.modulate.a = 0.0
	ctl.on = false
	if upside_t > 0.0:
		if not modal.visible: # araya başka pencere girdiyse önce o kapansın
			upside_t -= dt
			if upside_t <= 0.0:
				_upside()
	elif lying and not modal.visible: # soru başka bir pencereyle silindiyse yeniden sorulur, yoksa oyuncu orada kalır
		upside_t = 0.4
	dials.kmh = 0.0
	dials.rpm = 0.0
	dials.queue_redraw()
	var f := Vector3(cos(drive_cam), 0, -sin(drive_cam))
	var tall: float = maxf(0, car_node.top - 1.5)
	var road := kaza.rattle()
	cam.h_offset = road.x
	cam.v_offset = road.y
	cam.fov = lerpf(cam.fov, 55, minf(1, dt * 2))
	var low := world.ground(at)
	var want := Vector3(at.x, low, at.z) - f * (car_node.half + 4.4 + tall * 2) + Vector3(0, 2.8 + tall * 1.4, 0)
	cam.position = cam.position.lerp(want, minf(1, dt * 5))
	cam.look_at(Vector3(at.x, low + 0.8, at.z))

func _takla_bump(at: Vector3, n: Vector3, speed: float) -> void:
	var snd := "kaza1" if speed < 4 else ("kaza2" if speed < 8 else "kaza3")
	sounds[snd].volume_db = lerpf(-9, 2, clampf(speed / 9, 0, 1))
	play(snd)
	Game.buzz(int(clampf(speed * 45, 80, 500)))
	kaza.burst(takla.global_transform * at, n, clampf(speed * 1.2, 3.0, 9.0), at.y > 0.8 and not "cam" in cur.defects)
	if at.y > 0.3: # teker değil sac vurdu
		if at.y < Car.belt_of(CarMeta.M[cur.model]):
			Game.add_dent(cur, at, clampf(speed * 0.045, 0.1, 0.34))
		if cur.has("tavan"):
			takla.shrink(cur.tavan)
		forget(cur)
		if hit_wait <= 0.0:
			hit_wait = 1.0
			car_node.behind = true
			car_node.refresh(cur)
			car_node.behind = false

func _takla_rest(on_wheels: bool) -> void:
	if trip != "test":
		Game.flip(cur, not on_wheels)
	if not on_wheels and cur.get("dents", []).is_empty() and not cur.has("tavan"): # yumuşak devrilse de yattığı yan çizilip göçer
		var d: Dictionary = CarMeta.M[cur.model]
		Game.add_dent(cur, Vector3(0.2, d.top * 0.4, d.side * (-1.0 if takla.global_basis.z.y > 0 else 1.0)), 0.14)
		if not "dent" in cur.defects:
			cur.defects.append("dent")
	car_node.global_transform = takla.global_transform
	car_node.behind = true
	car_node.refresh(cur)
	car_node.behind = false
	if not on_wheels:
		upside_t = 1.6 # önce arabanın hâli görülsün
		lying = true
		return
	var f := takla.global_basis.x
	var v := takla.linear_velocity
	var p := takla.global_position
	_takla_end()
	drive.pos = Vector2(p.x, p.z)
	drive.angle = atan2(-f.z, f.x)
	drive.set_velocity(Vector2(v.x, v.z))
	drive.yaw = 0.0
	drive.tip = 0.0
	drive.tipv = 0.0
	drive.over = false
	drive.daze = 0.0
	drive_acc = 0.0
	car_node.remove_meta("tilt")
	car_node.yay.knock(0.0, 1.0, 8.0)
	if trip == "test":
		toast("Takla attın ama tekerlerin üstüne düştün! Satıcıya hasar parası verdin: " + Data.money(Game.test_crash(cur)), 4)
	else:
		toast("Takla attın ama tekerlerin üstüne düştün! Motoru yeniden çalıştır.", 4)
		if "olu" in cur.defects:
			crash_fx = 2.0

## Araba ters ya da yan kaldı: kendi kalkamaz, vinçli çekici şart.
func _upside() -> void:
	var c := cur
	var crane := Game.crane_cost(c)
	var tow := Game.tow_cost(c)
	if trip == "test":
		ask("Satıcının arabasını devirdin!", "Araba tekerlerinin üstünde değil, sürülmez. Vinç, çekici ve hasar parası senden.

Vinç: %s
Çekici: %s" % [Data.money(crane), Data.money(tow)], [["Hepsini öde", func():
			var cost := Game.test_crash(c) + Game.lift(c)
			_takla_end()
			play("cash")
			outside.end_test()
			toast("Satıcıya, vince ve çekiciye %s ödedin." % Data.money(cost), 4)]])
		return
	var home := func(free_tow: bool):
		Game.lift(c, free_tow)
		_takla_end()
		Game.tick(30)
		c.erase("out")
		go("garage", c)
	var fix := func():
		Game.lift(c)
		_takla_end()
		tow_to_mech(c)
	ask("Araba devrildi!", "Tekerlerinin üstünde değil, kendi kalkamaz. Vinçli çekici gelip çevirecek.

Vinç: %s
Çekici: %s" % [Data.money(crane), Data.money(tow)],
		([["Tamirciye çeksin: %s" % Data.money(crane + tow), fix]] if Game.open("mechanic") else []) + [["Garaja çeksin: %s" % Data.money(crane + tow), home.bind(false)]] + gift("tow", "çekici bizden, yalnız vinç: %s" % Data.money(crane), home.bind(true), _upside))

## Burun ya da arka boydan boya mı vurdu, yoksa köşe mi?
func _flat(q: Vector2) -> bool:
	var n := Vector2(cos(drive.angle), -sin(drive.angle))
	var ahead := drive.pos + n * signf(q.x) * (car_node.half + 0.3)
	var over := n.orthogonal() * car_node.extent.z * 0.6
	return absf(q.x) > 1 and _hit(ahead + over) and _hit(ahead - over)

var drive_lag := 0.0

## Önüne çıkan kova, masa, duba devrilir; araba ağırlığı oranında yavaşlar.
func _ram(dt: float) -> void:
	var v := drive.velocity()
	var lost: float = town.loose.ram(car_node.position, drive.angle, car_node.half, car_node.extent.z, Vector3(v.x, 0, v.y), drive.mass, maxf(dt, 1.0 / 60) * 1.5)
	town.loose.step(car_node.position, bumps)
	if lost > 0:
		var k := drive.kmh() * lost
		drive.set_velocity(v * maxf(0.3, 1.0 - lost))
		car_node.yay.knock(signf(drive.vx), 0.0, k * 0.5)
		kaza.shake = maxf(kaza.shake, clampf(k * 0.05, 0.05, 0.4))

## Devrilen eşyanın sesi: hafif olan tıkırdar, ağır olan gümler.
func thud(kind: String, speed: float) -> void:
	var snd: String = {"poset": "adim", "koli": "adim", "top": "adim", "duba": "tak", "lastik": "tumsek", "cop": "clunk", "varil": "clunk"}.get(kind, "carpma")
	if sounds.has(snd):
		sounds[snd].volume_db = lerpf(-14, 1, clampf(speed / 12, 0, 1))
		play(snd)

## Kazadan sonra: araba durulunca motorun hâli söylenir.
func _aftermath(dt: float, c: Dictionary) -> void:
	if crash_fx <= 0:
		return
	crash_fx -= dt
	if crash_fx <= 0 and "olu" in c.defects and not modal.visible and screen == "drive":
		dead_car(c)

## Motoru dağılmış araba sürülmez, çekiciyle tamire gider.
func dead_car(c: Dictionary) -> void:
	var here := screen == "drive" or c.has("out")
	ask("Motor çalışmıyor!", "Kaza motoru dağıttı, bu araba kendi yürümez. Çekici Necati Usta'ya götürsün mü?%s" % ("" if Game.open("mechanic") else "\n\nTamirci şu an kapalı: " + Game.hours("mechanic")),
		([["Tamirciye çeksin: %s" % Data.money(Game.tow_cost(c)), func():
			Game.tow(c)
			cur = c
			tow_to_mech(c)]] if Game.open("mechanic") else []) + ([["Garaja çeksin: %s" % Data.money(Game.tow_cost(c)), func():
			Game.tow(c)
			Game.tick(Game.tow_min)
			c.erase("out")
			go("garage", c)]] if here else []) + [["Kalsın", Callable()]])

func _crash(q: Vector2, into: float, what: Dictionary) -> void:
	if what.get("man") != null and (what.get("car") == null or not City.in_box(car_node.position, what.pos, what.angle, 6, 6)):
		horn()
		toast("Dikkat et, adam var!")
		return
	if what.has("stop"):
		what.stop = 3.0
	var snd := "carpma" if into < 6 else ("kaza1" if into < 10 else ("kaza2" if into < 15 else "kaza3"))
	sounds[snd].volume_db = lerpf(-14, 2, clampf(into / 12, 0, 1)) if snd == "carpma" else lerpf(-5, 3, clampf((into - 6) / 10, 0, 1))
	play(snd)
	if into < 2.5:
		return
	Game.buzz(int(clampf(into * 32, 80, 600)))
	var f := Vector3(cos(drive.angle), 0, -sin(drive.angle))
	var side := Vector3(-f.z, 0, f.x)
	var spot := car_node.position + f * q.x + side * q.y + Vector3(0, 0.55, 0)
	var back := -(f * signf(q.x) if absf(q.x) > 0.5 else side * signf(q.y))
	kaza.burst(spot, back, into, q.x > 0 and into > 13)
	car_node.yay.knock(signf(q.x) if absf(q.x) > 0.5 else 0.0, signf(q.y), into)
	if what.get("car") != null and into > 3.5:
		town.city.shove(what, -back * clampf(into * 0.11, 0.2, 1.7), spot, into)
	var deep := clampf(minf(into * 0.036, 0.2 + into * 0.014), 0.11, 0.46)
	var high := clampf(0.42 + into * 0.02, 0.5, 0.72)
	Game.add_dent(cur, Vector3(q.x, high, q.y), deep)
	# Dümdüz vurunca bütün burun ezilir, köşeden vurunca yalnız köşe.
	if _flat(q):
		for z in [-0.6, 0.0, 0.6]:
			Game.add_dent(cur, Vector3(q.x, high + z * 0.15, z * car_node.extent.z), deep * (0.75 + absf(z) * 0.4))
	forget(cur)
	if trip == "test":
		toast("Güm! Satıcıya hasar parası verdin: " + Data.money(Game.test_crash(cur)), 3)
	else:
		Game.dent(cur)
		# Önden vurdukça sırayla tampon, far, cam, radyatör ve motor gider.
		var broke: Array = Game.smash(cur, into) if q.x > 0 else []
		if "bumper_off" in broke:
			var v := drive.velocity()
			var fly := Vector3(v.x, 0, v.y) * 0.6 + back * into * 0.18 + Vector3(randf_range(-1.5, 1.5), 3.2, randf_range(-1.5, 1.5))
			if car_node.parts.has("bumperf"):
				kaza.tear(car_node.parts.bumperf, fly)
			else:
				kaza.peel(car_node, fly)
		if into > 11:
			ctl.on = false # motor stop eder
			crash_fx = 2.6
		if Game.boils(cur) and not drive.leaky:
			drive.leaky = true
			drive.hot = 0.66
			steam = car_node.engine_smoke(cur)
		Game.commit()
		toast("Güm! Kaporta göçtü." if broke.is_empty() else ("Güm! " + names(broke) + (". Motor stop etti, yeniden çalıştır." if into > 11 and not "olu" in broke else ".")), 4)
	car_node.behind = true
	car_node.refresh(cur)
	car_node.behind = false

# --- Yayaya çarpma ---
const SOFT := 1.9 # bundan yavaşken (m/sn) insan arabayı durdurur, çarpma sayılmaz
var hurt := {} # süren kaza: {t, stage, who, look, kmh, dead, fault, why, s}

## Arabanın gövdesine değen insan savrulur.
func _people() -> void:
	var v2 := drive.velocity()
	var v := Vector3(v2.x, 0, v2.y)
	var f := Vector3(cos(drive.angle), 0, -sin(drive.angle))
	var r := Vector3(-f.z, 0, f.x)
	var d: Dictionary = CarMeta.M[cur.model]
	var at := Vector3(drive.pos.x, car_node.position.y, drive.pos.y)
	town.city.hull = {"at": at, "f": f, "r": r, "half": car_node.half, "side": car_node.extent.z, "hood": Car.belt_of(d), "top": float(d.top), "cab": float(d.cabin_f), "v": v}
	if v.length() < SOFT:
		return
	for q in bumps:
		if q.get("man") == null or not is_instance_valid(q.man) or q.has("down"):
			continue
		var p: Vector3 = q.man.position - at
		var x := p.dot(f)
		var z := p.dot(r)
		if absf(x) > car_node.half + 0.28 or absf(z) > car_node.extent.z + 0.24:
			continue
		# Hangi yüzden değdi: burun, arka ya da yan. O yöne gitmiyorsa yalnız yanından geçmiştir.
		var side := absf(z) - car_node.extent.z > absf(x) - car_node.half
		var n := r * signf(z) if side else f * signf(x)
		if v.dot(n) < SOFT * 0.7:
			continue
		_hit_man(q, v if not side else n * v.dot(n) + v * 0.3)
		return

func _hit_man(q: Dictionary, v: Vector3) -> void:
	var kmh := v.length() * 3.6
	var own: bool = q.has("mine") or q.get("racer", false) # satıcı ve yarışçı hep kalkar
	var stays := kmh >= 25.0 and not own and hurt.is_empty()
	var why := _hit_fault(q, kmh)
	var man: Human = q.man
	var who: String = q.look if q.has("look") else City.LOOKS[int(q.c.seller) % City.LOOKS.size()]
	var s: Savrul = town.city.knock(q, v, car_node.position, stays)
	sounds.carpma.volume_db = lerpf(-8, 3, clampf(kmh / 60.0, 0, 1))
	play("carpma")
	Game.buzz(int(clampf(kmh * 6.0, 80, 400)))
	kaza.shake = maxf(kaza.shake, clampf(kmh / 110.0, 0.06, 0.5))
	if kmh > 30:
		kaza.slow = maxf(kaza.slow, 0.55)
	drive.set_velocity(drive.velocity() * (1.0 - 90.0 / (drive.mass + 75.0)))
	if kmh > 34 and trip != "test":
		var x: float = (q.man.position - car_node.position).dot(Vector3(cos(drive.angle), 0, -sin(drive.angle)))
		if x > 0:
			Game.add_dent(cur, Vector3(car_node.half - 0.25, 0.7, clampf((q.man.position - car_node.position).dot(town.city.hull.r), -0.6, 0.6)), 0.09)
			Game.dent(cur)
			forget(cur)
			car_node.behind = true
			car_node.refresh(cur)
			car_node.behind = false
	if not stays:
		Game.s.rep = maxi(0, Game.s.rep - 1)
		var line: String = ["Önüne baksana kardeşim!", "Ne yapıyorsun, kör müsün?", "Allah'tan yavaştın. Biraz dikkat et!"].pick_random()
		get_tree().create_timer(4.2).timeout.connect(func():
			if screen in ["drive", "walk"] and is_instance_valid(man):
				Konus.say(line, who, screen)
				toast("“%s”" % line, 3))
		return
	var girl := man.girl
	hurt = {"t": 3.0, "stage": 0, "who": (Game.NAMES_HER if girl else Game.NAMES_HIM).pick_random(), "kmh": kmh, "dead": Game.hit_kills(kmh), "fault": why[0], "why": why[1], "s": s}

## Kusur kimde: [oyuncuda mı, sebebi]
func _hit_fault(q: Dictionary, kmh: float) -> Array:
	var p: Vector3 = q.man.position
	var lim: int = town.rules.limit
	if world._val(p) != 0:
		return [true, "Yaya kaldırımdaydı."]
	if lim > 0 and kmh > lim * 1.1:
		return [true, "%d sınırında %d ile gidiyordun." % [lim, roundi(kmh)]]
	if q.get("cross", false) and City.has_light(q.cell) and town.city.light(q.cell, q.dir) != 2:
		return [false, "Yaya ona kırmızı yanarken geçiyordu."]
	if q.get("cross", false):
		return [true, "Yaya geçidinde yol yayanındır."]
	return [true, "Dikkatsiz sürüyordun."]

func _hurt_step(dt: float) -> bool:
	hurt.t -= dt
	if hurt.t > 0 or modal.visible or not screen in CALM + ["drive"] or takla:
		return false
	if hurt.stage == 0:
		hurt.stage = 1
		hurt.t = 12.0
		pulled = screen == "drive"
		play("bad")
		ask("Birine çarptın!", "%s yerde yatıyor, kalkamıyor. %s%s" % [hurt.who, hurt.why, " Cezası %s, kaçarsan üç katı." % Data.money(Game.HIT_FINE) if hurt.fault else ""], [["112'yi ara, başında bekle", _hurt_help], ["Kaç!", _hurt_flee]])
		return true
	# Ambulans yaralıyı alınca hastaneden haber gelir.
	if hurt.s.state != Savrul.GONE and hurt.stage == 1 and hurt.t > -45.0:
		return false
	_hurt_news(false)
	return true

func _hurt_help() -> void:
	if town.city.siren.is_empty():
		town.city.call_out("ambulans", hurt.s.spot(), true, 55.0, 140.0)
	toast("Ambulans yolda. Başında bekle." + (" Kusurlusun: %s ceza yazıldı." % Data.money(Game.HIT_FINE) if hurt.fault else ""), 4)
	if hurt.fault:
		Game.ticket("yaya", Game.HIT_FINE, "Yayaya çarptın. %s" % hurt.why)

func _hurt_flee() -> void:
	hurt.fault = true
	Game.ticket("yaya", Game.HIT_FINE * 3, "Yayaya çarpıp kaçtın.")
	hurt.stage = 2
	hurt.t = 9.0
	toast("Kaçıyorsun ama kamera plakanı aldı!", 4)

func _hurt_news(_x: bool) -> void:
	var h := hurt
	hurt = {}
	pulled = screen == "drive"
	var fled: bool = h.stage == 2
	var news: String = "Hastaneden haber geldi: %s kurtarılamadı. Allah rahmet eylesin." % h.who if h.dead else "Hastaneden haber geldi: %s kırıklarla atlattı, iyileşecek." % h.who
	if not h.fault:
		var help := 5000
		ask("Hastaneden haber var", news + "\n\nPolis tutanağı: kusur sende değil. %s Dava açılmadı." % h.why, [["Masrafına yardım et: " + Data.money(help), func():
			if Game.pay(help, "tazminat"):
				Game.s.rep = mini(100, Game.s.rep + 5)
				Game.commit()
				play("cash")
				toast("Allah razı olsun dediler. İtibarın arttı.")
			else:
				toast("Paran yetmiyor.")], ["Geçmiş olsun de", Callable()]])
		return
	var q := Game.sue_hit(h.who, h.kmh, h.dead, fled, cur)
	play("bad")
	ask("Dava açıldı", "%s\n\n%s%s İstenen %s: %s. Duruşma %d gün sonra." % [news, "Kaçtığın için ceza ağırlaştı, sigorta da ödemiyor. " if fled else ("Trafik sigortan tazminatın çoğunu ödüyor, sana kalan kısmı bu. " if q.get("sigorta", false) else "Sigortan olsaydı çoğunu o öderdi. "), "Ailesi dava açtı." if h.dead else "Sana dava açtı.", "kan parası" if h.dead else "tazminat", Data.money(q.claim), q.day - Game.s.day], [[("Kan parasını öde: " if h.dead else "Anlaş, öde: ") + Data.money(Game.settle_fee(q)), func():
		if Game.make_peace(q):
			play("cash")
			toast("Aile helallik verdi, dava düştü." if h.dead else "Anlaştınız, dava düştü.", 3)
		else:
			toast("Paran yetmiyor. Dosya telefonda, Mahkeme sayfasında.", 3)], ["Mahkemeye bırak", func(): toast("Dosya telefonda, Mahkeme sayfasında. Avukat tutabilirsin.", 4)]])

func _drive_act() -> void:
	var near := _drive_near()
	if Data.HOURS.has(near) and not Game.open(near):
		toast("%s kapalı. %s." % [Data.PLACES[near], Game.hours(near)], 3)
		return
	match near:
		"mechanic":
			drive_to_mech()
		"expert":
			_expert_here()
		"scrap":
			outside.get_out()
			if Game.can_scrap(Game.s.garage):
				toast("Araban kapıda. Satmak istersen barakada Şeref'le konuş.", 3.5)
		"race":
			race.lobby(cur)
		"pist":
			_enter_track()
		"gallery":
			if outside.show_off(cur):
				toast("Araba galeride. İlan fiyatını ver, Selim satsın.", 3)
		"garage":
			if _garage_full():
				toast("Garajda yer yok! Bir araba sat ya da garajını genişlet.", 3)
				return
			cur.erase("gal")
			play("good")
			Game.commit()
			go("garage", cur)
		"fuel":
			if Store.can_gift("fuel") and cur.fuel < 60:
				drive.set_velocity(Vector2.ZERO)
				ask("Benzinlik", "Depoda %%%d benzin var." % roundi(cur.fuel), [["Depoyu doldur", _fill]] + gift("fuel", "depo bedava dolsun", func():
					Game.refuel(cur, true)
					toast("Depo doldu, bizden olsun!")) + [["Vazgeç", Callable()]])
			else:
				_fill()
		"wash":
			_wash_here()
		"depot":
			outside.get_out()
			lot_i = 0
			go("depot")

func _fill() -> void:
	play("cash")
	toast("Depo doldu: " + Data.money(Game.refuel(cur)))
	Game.tick(5)

func _expert_here() -> void:
	var c := cur
	if trip == "test":
		if not Game.expertise(c):
			toast("Paran yetmiyor.")
			return
	else:
		drive.set_velocity(Vector2.ZERO)
		var bs := []
		if not c.get("expert", false):
			bs.append(["Ekspertiz: %s" % Data.money(2500), func():
				if Game.own_expert(c):
					_expert_report(c)
				else:
					toast("Paran yetmiyor.")])
		bs.append(["Muayene: " + ("tekrarı bedava" if int(c.get("tekrar", 0)) >= Game.s.day else Data.money(Bakim.INSPECT)), _inspect_here.bind(c)])
		ask("Ekspertiz ve muayene", "Muayene: %s. Fren, lastik, far, cam, tampon ve motora bakılır; geçerse %d gün geçerli olur." % [Bakim.text(c, "muayene"), Bakim.INSPECT_DAYS], bs + [["Vazgeç", Callable()]])
		return
	_expert_report(c)

func _inspect_here(c: Dictionary) -> void:
	var bad := Bakim.inspect(c)
	if bad == ["para"]:
		toast("Paran yetmiyor.")
		return
	places.work_time(30, "Araba muayene kanalında", func():
		play("good" if bad.is_empty() else "bad")
		if bad.is_empty():
			ask("Muayeneden geçti!", "Her şey yerinde. %d gün muayene derdin yok, satarken de değer katar." % Bakim.INSPECT_DAYS, [["Güzel", Callable()]])
		else:
			ask("Muayeneden kaldı", "Ağır kusur: %s.\n\nYaptır, 3 gün içinde gelirsen tekrarı bedava." % Game.names(bad), [["Tamam", Callable()]]))

func _expert_report(c: Dictionary) -> void:
	var why := trip
	var q := town.town_pos(World.EXPERT.x, World.EXPERT.y) + Vector3(-2.8, 0, 7.5)
	places.show_report(c, func(): start_drive(c, [q.x, q.z, -PI / 2], why))

func _drive_quit() -> void:
	var c := cur
	if trip == "test":
		outside.end_test()
		return
	ask("Yolculuğu bitir", "Çekici arabayı garaja götürsün mü?", [["Çekici çağır: %s" % Data.money(Game.tow_cost(c)), func():
		Game.tow(c)
		Game.tick(30)
		go("garage", cur)]] + gift("tow", "çekici bedava", func():
		Game.tick(30)
		go("garage", cur)) + [["Sürmeye devam", Callable()]])

# --- Depo mezadı ---
func _s_depot() -> void:
	show_car({})
	if world_kind != "depot":
		set_world("depot")
	var lots: Array = Game.s.lots
	while lot_i < lots.size() and lots[lot_i].done:
		lot_i += 1
	if lot_i >= lots.size():
		lot_i = maxi(0, lots.size() - 1)
		body.add_child(label("Mezat bitti", 46, INK, true))
		body.add_child(label("Bütün depolar satıldı. Yeni mezat %d gün sonra." % Game.AUCTION_EVERY, 36))
		foot.add_child(button("Dışarı çık", home, PETROL))
		return
	var l: Dictionary = lots[lot_i]
	var running := not auc.is_empty()
	if l.car.has("nadir") and (running or get_meta("peek", false)):
		body.add_child(label("ÖZEL GECE   " + Satici.badge(l.car), 34, Color("b8860b"), true))
	elif Data.MODELS.get(l.car.get("model", ""), {}).has("nadide") and (running or get_meta("peek", false)):
		body.add_child(label("BÜYÜK MEZAT   " + Data.MODELS[l.car.model].name, 34, Color("b8860b"), true))
	body.add_child(row([label("Depo %d" % l.n, 46, INK, true), _right(label("%d / %d" % [lot_i + 1, lots.size()], 38, MUTED))]))
	if not running and not get_meta("peek", false):
		body.add_child(label("Kepenk birkaç saniyeliğine açılacak. İyi bak, sonra artırma başlar. Kazanan içindeki her şeyi alır.", 34))
		foot.add_child(button("Çık", home, PETROL))
		foot.add_child(button("Kepengi aç", _peek, YELLOW))
	else:
		var g: Array = Game.lot_guess(l)
		body.add_child(label("%s   Tahmini %s ile %s arası" % ["İçeride: " + model_name(l.car) if not l.car.is_empty() else "İçeride kutular var", Data.money(g[0]), Data.money(g[1])], 33, INK))
		if not l.car.is_empty():
			body.add_child(label("Dıştan görünen: %s. Motorunu bilmiyoruz!" % names(l.car.known), 30, MUTED))
		var who: String = "Teklif yok" if l.leader == "" else ("Sen öndesin" if l.leader == "me" else l.leader + " önde")
		body.add_child(row([label(Data.money(l.price), 60, RED, true), _right(label(who, 38, GREEN if l.leader == "me" else INK, true))]))
		body.add_child(label(auc.get("say", "Kapı açık, içeriye bakın beyler bayanlar!"), 36, MUTED))
		if running:
			var step := Game.bid_step(l)
			foot.add_child(button("Pas geç", _pass, PETROL))
			foot.add_child(button("+%s" % Data.money(step).trim_suffix(" TL"), func(): _bid(false), GREEN, l.leader != "me"))
			foot.add_child(button("Gözdağı +%s" % Data.money(step * 3).trim_suffix(" TL"), func(): _bid(true), RED, l.leader != "me"))
	tip("depot", "Necati Usta", "Amerikan işi mezat bu! İçini tam görmeden alırsın. Dayı Muharrem gaza gelir, Aylin hep son anda atlar. Gözdağı bazen rakibi kaçırır ama cebini de yakar. Kendine bir sınır koy!")

func _peek() -> void:
	set_meta("peek", true)
	play("scrub")
	world.open_unit(lot_i)
	auc = {"wait": 4.5, "call": 0, "say": "Kapı açık, içeriye bakın beyler bayanlar!"}
	draw_screen()

func _bid(big: bool) -> void:
	var l: Dictionary = Game.s.lots[lot_i]
	if Game.my_bid(l, big):
		play("click")
		auc.wait = 1.6
		auc.call = 0
		auc.say = "Yeni teklif geldi: %s!" % Data.money(l.price)
		draw_screen()
	elif Game.full():
		toast("Garaj dolu. Önce bir araba satman lazım.")
	else:
		toast("O kadar paran yok.")

## Beklemeden çekil: kalan rakipler aralarında hızlıca bitirir.
func _pass() -> void:
	var l: Dictionary = Game.s.lots[lot_i]
	if l.leader == "me":
		toast("Önde olan sensin, geri çekilemezsin!")
		return
	var call := 0
	while call < 3:
		call = 0 if not Game.rival_bid(l, call).is_empty() else call + 1
	_sold_lot()

func _auction_step(dt: float) -> void:
	if modal.visible:
		return
	auc.wait -= dt
	if auc.wait > 0:
		return
	var l: Dictionary = Game.s.lots[lot_i]
	var who := Game.rival_bid(l, auc.call)
	if not who.is_empty():
		play("click")
		auc.call = 0
		auc.wait = randf_range(1.3, 2.4)
		auc.say = "%s: “%s”" % [who.name, who.line]
	else:
		auc.call += 1
		if auc.call >= 3:
			_sold_lot()
			return
		auc.wait = 1.8
		auc.say = ["", "Satıyorum...", "Satıyorum, son çağrı..."][auc.call]
	draw_screen()

func _sold_lot() -> void:
	var l: Dictionary = Game.s.lots[lot_i]
	auc = {}
	set_meta("peek", false)
	var won := Game.settle(l)
	world.open_unit(lot_i, false)
	if won.is_empty():
		var by: String = "Kimse almadı." if l.leader == "" else "%s aldı: %s" % [l.leader, Data.money(l.price)]
		go("depot")
		toast("Sattım! " + by, 3)
		return
	play("cash")
	var list: Array = l.loot.map(func(i): return "%s: %s" % [Data.LOOT[i][0], Data.money(Data.LOOT[i][1])])
	ask("Sattım! Depo %d senin" % l.n, "Ödediğin: %s\n\nKutulardan çıkıp satılanlar:\n%s\n\n%s" % [Data.money(l.price), "\n".join(list),
		"Çekici %s aracını garajına bıraktı." % model_name(l.car) if not l.car.is_empty() else "Bu depoda araba yoktu."], [["Sıradaki depo", func(): go("depot")]])

# --- Elle yapılan işler ---
func _s_job() -> void:
	work.draw()

# --- Satış ---
func _s_sell() -> void:
	var c := cur
	if where == "in":
		show_car(c)
	# Değer söylenmez: başlangıç fiyatı maliyetten, sınırlar modelin sınıfından gelir.
	var base: float = Data.MODELS[c.model].base
	var cost: float = c.paid + c.spent
	var least := roundf(minf(base * 0.2, cost * 0.7) / 1000) * 1000 if cost > 0 else roundf(base * 0.2 / 1000) * 1000
	var most := roundf(maxf(base * 1.6, cost * 1.8) / 1000) * 1000
	if offer_val == 0:
		offer_val = int(clampf(roundf((cost if cost > 0 else base * 0.5) * 1.15 / 1000) * 1000, least, most))
	body.add_child(label("İlan fiyatı", 44, INK, true))
	var v := label("", 68, INK, true)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var p := label("", 36, GREEN, true)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var upd := func(x):
		offer_val = int(x)
		v.text = Data.money(x)
		var k := Game.profit_at(c, int(x))
		p.text = ("Bu fiyata kâr: " if k >= 0 else "Bu fiyata zarar: ") + Data.money(absi(k))
		p.add_theme_color_override("font_color", GREEN if k >= 0 else RED)
	var sl := HSlider.new()
	sl.min_value = maxf(least, 1000)
	sl.max_value = most
	sl.step = 1000
	_slider(sl)
	sl.value = offer_val
	sl.value_changed.connect(upd)
	upd.call(sl.value)
	body.add_child(v)
	body.add_child(p)
	body.add_child(row([_small("-5.000", func(): sl.value -= 5000), sl, _small("+5.000", func(): sl.value += 5000)]))
	body.add_child(phone.ask_price(c))
	# Yalnız bildiğin kusur yazılır; bilmediğin varsa onu sonra alıcı bulur.
	var hidden: Array = c.known.filter(func(d): return d in c.defects and Data.DEFECTS[d].spot != "")
	if hidden.is_empty() and not c.get("expert", false) and not c.get("mastered", false):
		body.add_child(label("Bu arabaya usta da ekspertiz de bakmadı. Bilmediğin bir kusur varsa alıcı sonradan bulur.", 30, MUTED))
	if Game.unlocked("scrap") and Hurda.can_sell(c):
		body.add_child(card([row([label("Kimse almazsa Hurdacı Şeref her arabayı alır, ama en az parayı o verir.", 29, MUTED), _fit(button("Hurdacıya sor", func(): harita.show_place("scrap"), Color("e6d9b8")))])], Color("efe6d2")))
	if hidden.is_empty():
		foot.add_child(button("Geri", back, PETROL))
		foot.add_child(button("İlanı yayınla", func(): publish(true), GREEN))
	else:
		body.add_child(label("Gizli kusurlar: " + names(hidden), 34, RED))
		foot.add_child(button("Geri", back, PETROL))
		foot.add_child(button("Kusuru sakla", func(): publish(false), RED))
		foot.add_child(button("Dürüstçe yaz", func(): publish(true), GREEN))
		tip("hide", "Necati Usta", "Kusuru saklarsan daha çok para verirler. Ama sonradan fark ederlerse tazminat öder, itibarını kaybedersin. Karar senin.")

func publish(honest: bool) -> void:
	Game.list_car(cur, offer_val, honest)
	play("good")
	go("gallery" if cur.has("gal") else "buyers")

func _s_buyers() -> void:
	var c := cur
	if where == "in":
		show_car(c)
	body.add_child(label("%s: %s" % [model_name(c), Data.money(c.listed)], 42, INK, true))
	var talks: int = Game.s.chats.filter(func(q): return q.car == c.id and not q.done).size()
	if c.buyers.is_empty():
		body.add_child(label("Randevulu alıcı yok. Alıcılar 09:00 ile 21:00 arası telefonuna mesaj atar; cevap verirsen gelirler.", 34))
	body.add_child(button("Mesajlar" + (" (%d konuşma)" % talks if talks > 0 else ""), func(): go("msgs"), YELLOW))
	if Game.s.time >= 540 and Game.s.time < 1200 and Store.can_gift("boost"):
		body.add_child(button(Store.gift_text("ilanı öne çıkar, alıcılar hemen yazsın"), take_gift.bind("boost", func():
			Game.boost(c)
			toast("İlanın en üstte! Mesajlarını takip et.", 3)
			draw_screen()), GREEN))
	for b in c.buyers:
		var here: bool = b.get("here", false)
		var eta: float = b.get("eta", Game.now())
		var today: bool = eta < (Game.s.day + 1) * 1440.0
		var when: String = "Kapıda!" if here else ("" if today else "Yarın ") + Game.clock(eta)
		var x: Button = button("Karşıla, arabayı göster", greet.bind(c, b), GREEN) if here else button("Gelmesini bekle" if today else "Yarın gelecek", _wait_for.bind(c, b), PETROL, today)
		body.add_child(card([row([label(b.name, 38, INK, true), _right(label(when, 34, GREEN if here else MUTED, true))]), label("“%s”" % b.line, 31), x]))
	foot.add_child(button("Geri", back, PETROL))
	foot.add_child(button("İlanı kaldır", func():
		Game.unlist(c)
		back(), Color("e6d9b8")))

## Saati alıcının geleceği ana sarar.
func _wait_for(c: Dictionary, b: Dictionary) -> void:
	Game.tick(maxf(0, b.eta - Game.now()) + 0.5)
	if modal.visible:
		return
	curtain("Çay içip bekledin\n" + Game.clock(Game.s.time), func():
		if screen == "buyers":
			draw_screen()
		if b.get("here", false) and not modal.visible:
			knock(c, b))

func set_gyro(on: bool) -> void:
	pad.gyro = on
	Game.s["gyro"] = on
	Game.commit()
	if on:
		toast("Jiroskop açık. Telefon dümdüzken araba düz gider, sağa sola çevirince döner.", 3)
	else:
		toast("Jiroskop kapalı: direksiyonu parmağınla çevir.")

func drive_settings() -> void:
	ask("Sürüş ayarları", "Telefon yere göre dümdüzken direksiyon ortadadır. Jiroskopu telefon eğikken açsan da fark etmez.", [
		["Tamam", Callable()],
		["Jiroskopu kapat" if pad.gyro else "Jiroskopla sür", func(): set_gyro(not pad.gyro)],
		["Titreşim: " + ("açık" if Game.s.get("titre", true) else "kapalı"), func():
			Game.s["titre"] = not Game.s.get("titre", true)
			Game.buzz(120)
			Game.commit()
			drive_settings.call_deferred()],
		["Yön ters geliyorsa: çevir", func():
			pad.flip = not pad.flip
			Game.s["flip"] = pad.flip
			Game.commit()
			toast("Jiroskop yönü değişti.")]])

func settings() -> void:
	if modal.visible or screen in ["job", "race", "tanit"]:
		return
	var film := [["Hikâyenin fragmanı", guide.trailer.bind(true)], ["Tanıtımı izle", guide.film.bind(true)]] if screen in ["room", "garage"] else []
	ask("Ayarlar", "Hurdadan Zirveye, sürüm " + str(ProjectSettings.get_setting("application/config/version")), [
		["Kapat", Callable()],
		["Bize yaz: hata, öneri", Bildir.open.bind(self)],
		["Sürüş, jiroskop, titreşim", drive_settings],
		["Görüntü ve hız", gfx_settings],
		["Dil / Language: Türkçe", func():
			Dil.choose("tr" if Dil.on else "en")
			settings.call_deferred()],
		["Kayıt ve gizlilik", save_menu],
		["Emeği geçenler", func(): ask("Emeği geçenler", Data.CREDITS, [["Kapat", Callable()]])],
		["Ses, konuşma ve ezan", sound_settings]] + ([["Araba kataloğu", func(): go("catalog")]] if screen in CALM else []) + [
		["Baştan başla", func(): ask("Emin misin?", "Paran, arabaların ve seviyen silinir. Geri alınamaz.", [
			["Hayır, kalsın", Callable()],
			["Evet, sil", func():
				Game.new_game()
				_restart()
				guide.boot()]])]] + film)

func sound_settings() -> void:
	var flip := func(k: String, v) -> void:
		Game.s[k] = v
		Game.commit()
		if not Konus.on():
			Konus.hush()
		sound_settings.call_deferred()
	var talk: bool = Game.s.get("speech", true)
	var e := Ezan.mode()
	var text := "İnsanların her birinin kendi sesi var. Mahallede arada bir ezan okunur (en çok 15 dakikada bir); öteki vakitler yazıyla haber verilir. Kilisenin çanı sabah ve akşamüstü çalar, ezanla hiç çakışmaz."
	if not Konus.ready():
		text += "\n\nTelefonunda Türkçe konuşma sesi bulunamadı. Telefonun Ayarlar bölümünde \"Metin okuma\" yaz, Türkçe sesi indir."
	ask("Ses, konuşma ve ezan", text, [["Tamam", Callable()],
		["Bütün sesler: " + ("açık" if Game.s.sound else "kapalı"), flip.bind("sound", not Game.s.sound)],
		["İnsanların konuşması: " + ("açık" if talk else "kapalı"), flip.bind("speech", not talk)],
		["Çan: " + ("açık" if Game.s.get("can", true) else "kapalı"), flip.bind("can", not Game.s.get("can", true))],
		["Ezan: " + {"kisa": "kısa", "tam": "tamamı", "kapali": "kapalı"}[e], flip.bind("ezan", {"kisa": "tam", "tam": "kapali", "kapali": "kisa"}[e])],
		["Sesi dene", func(): Konus.say("Selam usta, hayırlı işler. Araba kaç para?", "kemal")]])

func save_menu() -> void:
	var list := [["Tamam", Callable()],
		["Kaydımı kopyala", func():
			Net.link.send(Net.letter("kayit", Kilit.wrap(Game.s)))
			ask("Kayıt kopyalandı", "Kendine WhatsApp'tan gönder ya da notlarına yapıştır. Yeni telefonda oyunu kur, metni kopyala, \"Kopyaladığım kaydı yükle\"ye bas.", [["Tamam", Callable()]])],
		["Kopyaladığım kaydı yükle", _load_code]]
	list.append(["Gizlilik", func(): ask("Gizlilik", Data.PRIVACY, [["Tamam", Callable()]])])
	if Store.ads and Store.ads.privacy_needed():
		list.append(["Reklam izinlerim", Store.ads.privacy])
	ask("Kayıt ve gizlilik", "Oyunun kendini her an kaydeder; güncelleme gelince silinmez. Telefon değiştirirken kaydını kodla taşıyabilirsin.", list)

func _load_code() -> void:
	var q: Dictionary = Net.link.fetch("kayit")
	if not q.is_empty():
		q.data = Kilit.unwrap(q.data)
	if q.is_empty() or q.data.is_empty():
		toast("Panoda oyun kaydı yok. Metnin tamamını kopyaladığından emin ol.", 3.4)
		return
	ask("Bu kayıt yüklensin mi?", "%d. gün, %s. Şimdiki oyunun yerine geçer." % [int(q.data.get("day", 0)), Data.money(int(q.data.get("cash", 0)))], [["Vazgeç", Callable()], ["Evet, yükle", func():
		if not Game.import_save(q.data):
			toast("Bu kayıt açılamadı, oyunun değişmedi.", 3)
			return
		_restart()
		toast("Kaydın yüklendi.")]])

func _restart() -> void:
	thumbs.clear()
	cur = {}
	show_car({})
	outside.reset()
	go("room")

## Bütün modelleri, açılmamış olanları da, garajda gösterir.
func _s_catalog() -> void:
	set_world("garage")
	var keys: Array = Data.MODELS.keys()
	var k: String = keys[posmod(catalog, keys.size())]
	var q: Dictionary = Data.MODELS[k]
	show_car({"id": -10 - posmod(catalog, keys.size()), "model": k, "color": Data.COLORS.keys()[posmod(catalog * 3, 8)],
		"defects": [], "plate": "34 USTA 34"})
	auto_turn = true
	body.add_child(label(q.name, 48, INK, true))
	body.add_child(label("Temiz fiyatı en çok " + Data.money(q.base * 1.08), 36))
	if q.has("pack") and not Game.model_open(k):
		body.add_child(label("Özel araba: paketle garajına gelir.", 34, Color("9a6a0c"), true))
		_pack_foot(q.pack)
	elif q.has("nadide"):
		body.add_child(label({"zirve": "İlanlara hiç düşmez, parayla satılmaz. Yalnız Doruk'un tepesinde, Kâzım Ağabey'in uzun yolunu bitirince kazanılır.",
			"dede": "İlanlara hiç düşmez. Karlı günde dağdaki Yayla Köyü'nde Dede'den alınır."}.get(q.nadide, "İlanlara hiç düşmez. Çok nadir, özel mezatta çıkar."), 34, Color("9a6a0c"), true))
	else:
		body.add_child(label("Artık ilanlarda çıkıyor." if q.level <= Game.level() else "Seviye %d olunca ilanlarda çıkar." % q.level, 34, GREEN if q.level <= Game.level() else RED, true))
	foot.add_child(button("Önceki", func():
		catalog -= 1
		go("catalog"), PETROL))
	foot.add_child(button("Kapat", home, YELLOW))
	foot.add_child(button("Sonraki", func():
		catalog += 1
		go("catalog"), PETROL))

## Yatak: yat ya da biraz dinlen.
func sleep() -> void:
	var here := ""
	for c in Game.s.garage:
		for b in c.buyers:
			if b.get("here", false) or b.get("eta", INF) < Game.s.day * 1440.0 + Game.LATE:
				here = b.name
	ask("Yatak", "Saat %s.%s" % [Game.clock(Game.s.time), " %s bugün gelecekti, yatarsan kaçırırsın!" % here if here != "" else ""], [
		["Yat, günü bitir", end_day],
		["Bir saat dinlen", func():
			Game.tick(60)
			curtain("Biraz kestirdin\n" + Game.clock(Game.s.time), Callable(self, "_hud"))],
		["Kalk", Callable()]])

func end_day(at_home := false) -> void:
	outside.set_goal(null)
	var news := Game.next_day()
	curtain("%s\n%d. gün" % [Data.DAYS[Game.weekday()], Game.s.day], func():
		cur = {}
		outside.reset()
		yuva.convoy_end()
		yuva.dress_up()
		if at_home and Aile.married():
			outside.pos = YuvaSokak.door("ev")
			yuva.enter_home()
		else:
			room.pos = Room.bed() + Vector3(-0.2, 0, -0.2)
			go("room")
		# Gün bitti, yeni gün başlamadı: araya giren reklamın en rahat yeri.
		Store.rest(func():
			play("good")
			ask("Günaydın! %s" % Data.DAYS[Game.weekday()], "\n".join(news), [["Güne başla", Callable()]] + gift("rent", "kiranın yarısı geri gelsin", func():
				toast("%s geri geldi." % Data.money(Game.half_rent()), 3)))))
