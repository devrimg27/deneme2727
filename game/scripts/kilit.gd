class_name Kilit
extends RefCounted
## Telefondaki kayıtların kilidi: içerik okunmaz, elle değiştirilen dosya açılmaz.
## Anahtar oyunun içindedir; meraklıyı durdurur, oyunun kodunu çözen birini durdurmaz.
## Gerçekten korunması gereken şey (çok oyunculu para) telefonda değil sunucuda durmalı.

const HEAD := "HZK1"
## Değişirse bütün eski kayıtlar açılmaz olur. DEĞİŞTİRME.
const SEED := "hurdadan-zirveye/kayit/9f1c6e0b7ad24c5383e2b14f60d7a95c"

## Kilitsiz eski kayıtlar yalnız deneme APK'sında ve geliştirirken açılır: mağazada hiç kilitsiz sürüm çıkmadı.
static var old_ok := OS.has_feature("deneme") or OS.has_feature("editor")

## Testler oyuncunun kaydına dokunmaz: her test kendi klasöründe çalışır, bitince klasör silinir.
static var _dir := ""
static func at(name: String) -> String:
	if _dir == "":
		_dir = "user://"
		for a in OS.get_cmdline_args() if OS.has_feature("editor") else PackedStringArray():
			if a.begins_with("res://tests/"):
				_dir = "user://deneme_%d/" % OS.get_process_id()
				DirAccess.make_dir_recursive_absolute(_dir)
	return _dir + name

static func testing() -> bool:
	return at("") != "user://"

static func clear_tests() -> void:
	if testing():
		for f in DirAccess.get_files_at(_dir):
			DirAccess.remove_absolute(_dir + f)
		DirAccess.remove_absolute(_dir)

static func _key(part: String) -> PackedByteArray:
	return (SEED + part).sha256_buffer()

static func _tag(body: PackedByteArray) -> PackedByteArray:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _key("/imza"), body)

## Baş harfler + 16 bayt rastgele + şifreli metin + 32 bayt imza.
static func shut(text: String) -> PackedByteArray:
	var raw := text.to_utf8_buffer()
	var size := raw.size()
	raw = raw.compress(FileAccess.COMPRESSION_DEFLATE)
	var plain := PackedByteArray()
	plain.resize(8)
	plain.encode_u32(0, size)
	plain.encode_u32(4, raw.size())
	plain.append_array(raw)
	plain.resize(ceili(plain.size() / 16.0) * 16)
	var iv := Crypto.new().generate_random_bytes(16)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, _key("/sifre"), iv)
	var body := HEAD.to_ascii_buffer() + iv + aes.update(plain)
	aes.finish()
	return body + _tag(body)

## Kilit tutmuyorsa boş döner.
static func open(data: PackedByteArray) -> String:
	if data.size() < 68 or (data.size() - 52) % 16 != 0 or data.slice(0, 4) != HEAD.to_ascii_buffer():
		return ""
	var body := data.slice(0, -32)
	if not Crypto.new().constant_time_compare(_tag(body), data.slice(-32)):
		return ""
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, _key("/sifre"), body.slice(4, 20))
	var plain := aes.update(body.slice(20))
	aes.finish()
	return plain.slice(8, 8 + plain.decode_u32(4)).decompress(plain.decode_u32(0), FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8()

## Dosyadaki veri; yoksa, bozuksa ya da elle değiştirilmişse null.
static func read(path: String) -> Variant:
	settle()
	if not FileAccess.file_exists(path):
		return null
	var data := FileAccess.get_file_as_bytes(path)
	var text := open(data)
	if text == "" and old_ok and data.size() > 0 and data[0] == 123: # {
		text = data.get_string_from_utf8()
	if text == "":
		return null
	var j := JSON.new()
	return j.data if j.parse(text) == OK else null

## Önce yan dosyaya yazar: yer dolarsa ya da oyun kapanırsa yarım dosya sağlamın üstüne geçmez.
static func write(path: String, what: Variant) -> bool:
	settle()
	return _put(path, JSON.stringify(what))

static func _put(path: String, text: String) -> bool:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	var ok := f.store_buffer(shut(text)) and f.get_error() == OK
	f.close()
	return ok and DirAccess.rename_absolute(path + ".tmp", path) == OK

## Kaydın o anki hâli alınır, kilitlemek ve diske yazmak arkada yapılır: yavaş telefonda oyun yazmayı beklemez.
## Yazma sürerken yenisi gelirse yalnız en sonuncusu yazılır. after: dosya sağlam yazılınca, yine arkada çağrılır.
static var _lock := Mutex.new()
static var _next := []
static var _busy := false
static var _job := -1

static func later(path: String, what: Variant, after: Callable) -> void:
	var text := JSON.stringify(what)
	_lock.lock()
	_next = [path, text, after]
	var busy := _busy
	_busy = true
	_lock.unlock()
	if not busy:
		settle()
		_job = WorkerThreadPool.add_task(_work)

static func _work() -> void:
	while true:
		_lock.lock()
		var q := _next
		_next = []
		if q.is_empty():
			_busy = false
		_lock.unlock()
		if q.is_empty():
			return
		if _put(q[0], q[1]):
			q[2].call()

## Arkadaki yazma bitene kadar bekler: oyun kapanırken, arka plana geçerken, kayıt okunurken.
static func settle() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1

## Başka telefona taşınan kayıt da kilitli gider.
static func wrap(d: Dictionary) -> Dictionary:
	return {"kilit": Marshalls.raw_to_base64(shut(JSON.stringify(d)))}

static func unwrap(d: Dictionary) -> Dictionary:
	if d.get("kilit") is String:
		var j := JSON.new()
		var text := open(Marshalls.base64_to_raw(d.kilit))
		return j.data if text != "" and j.parse(text) == OK and j.data is Dictionary else {}
	return d if old_ok else {}
