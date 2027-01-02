class_name Sahte
## Testlerde Google'ın yerine geçen reklam ve mağaza.

class Rek extends RefCounted:
	var off := false
	var stock := true
	var finish := true # izleyen sonuna kadar izledi mi
	var shown := []
	var hold := false
	var open := Callable()
	func start() -> void:
		pass
	func can(_k: String) -> bool:
		return stock and not off
	func show(k: String, done: Callable) -> void:
		shown.append(k)
		if hold:
			open = done
		else:
			done.call(k == "ara" or finish)
	func privacy_needed() -> bool:
		return false

class Mag extends Billing:
	var account := []
	var list := {"reklamsiz": "79,99 TL", "koleksiyon": "49,99 TL"}
	var next := "ok"
	func start(_ids: Array) -> void:
		prices.emit(list)
		restore()
	func buy(id: String) -> void:
		if next == "ok":
			account.append(id)
			bought.emit(id)
		else:
			failed.emit(next)
	func restore() -> void:
		all_owned.emit(account.duplicate())

## Google Play eklentisinin yerine: Billing.Play'in kendisi sınanır.
class Gp extends Node:
	signal connected
	signal connect_error(c: int, t: String)
	signal query_product_details_response(r: Dictionary)
	signal query_purchases_response(r: Dictionary)
	signal on_purchase_updated(r: Dictionary)
	var ok := []
	func acknowledge_purchase(t: String) -> void:
		ok.append(t)
	func query_purchases(_t: int, _s := false) -> void:
		pass
	func query_product_details(_i: PackedStringArray, _t: int) -> void:
		pass
	func purchase(_id: String) -> Dictionary:
		return {"response_code": 0}
