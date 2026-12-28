extends SceneTree
## Ekransız dışa aktarmada AdMob eklentisi Google paketlerini projeye bağlayamadan motor kapanır; burada bağlanır.
func _init() -> void:
	load("res://addons/admob/internal/services/pbxproj_service.gd").patch("res://build/ios/al-sat-usta.xcodeproj/project.pbxproj")
	quit()
