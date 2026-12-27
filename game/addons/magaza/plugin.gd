@tool
extends EditorPlugin
## Reklam ve satın alma kütüphanelerini dışa aktarmaya ekler. AdMob eklentisinin kendi editör
## menüsü ve otomatik indirmesi kullanılmaz; dosyalar depoda durur.

const BIN := "res://addons/admob/%s/bin/package.gd"
var list: Array[EditorExportPlugin] = []

func _enter_tree() -> void:
	list = [BillLibs.new(), AdLibs.new()]
	# iOS dosyaları büyük olduğu için depoda yok: tools/ios_hazirla.sh indirir.
	if FileAccess.file_exists(BIN % "ios"):
		list.append(load("res://addons/admob/internal/exporters/ios/export_plugin.gd").new())
	for q in list:
		add_export_plugin(q)

func _exit_tree() -> void:
	for q in list:
		remove_export_plugin(q)
	list = []

## Gradle kapalıysa (deneme APK'sı) ikisi de susar.
class AdLibs extends "res://addons/admob/internal/exporters/android/export_plugin.gd":
	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _export_begin(features: PackedStringArray, is_debug: bool, path: String, flags: int) -> void:
		if get_option("gradle_build/use_gradle_build"):
			super(features, is_debug, path, flags)

class BillLibs extends EditorExportPlugin:
	const N := "GodotGooglePlayBilling"
	func _get_name() -> String:
		return N

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		var k := "debug" if debug else "release"
		return [N + "/bin/%s/%s-%s.aar" % [k, N, k]]

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return ["com.android.billingclient:billing-ktx:9.1.0"]
