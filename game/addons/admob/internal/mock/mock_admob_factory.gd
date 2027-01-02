extends RefCounted
## Bilgisayarda sahte reklam gösterilmez; testler kendi sahtesini kullanır.

static func get_mock_plugin(_name: String) -> Object:
	return null
