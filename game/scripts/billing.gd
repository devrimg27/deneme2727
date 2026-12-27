class_name Billing
extends RefCounted
## Gerçek parayla satın alma: Android'de Google Play, iPhone'da App Store. İkisi de yoksa make() null döner.
## Fiyatı hep mağaza söyler; oyunda yazılı fiyat yoktur.

## {ürün: "49,99 TL"}
signal prices(list: Dictionary)
## Hesaptaki satın alımların tam listesi: burada olmayan ürün iade edilmiştir.
signal all_owned(list: Array)
signal bought(id: String)
## kind: iptal, bekliyor, hata
signal failed(kind: String)

var ids: PackedStringArray = []

static func make() -> Billing:
	if Engine.has_singleton("GodotGooglePlayBilling"):
		return Play.new()
	if Engine.has_singleton("InAppStore"):
		return Apple.new()
	return null

func start(_ids: Array) -> void:
	ids = PackedStringArray(_ids)

func buy(_id: String) -> void:
	pass

## Yalnız düğmeyle ve uygulama öne gelince çağrılır.
func restore() -> void:
	pass

func poll() -> void:
	pass

class Play extends Billing:
	var c # BillingClient ya da testlerdeki sahtesi
	var tries := 0

	func start(_ids: Array) -> void:
		super(_ids)
		if c == null:
			c = BillingClient.new()
		c.connected.connect(func():
			tries = 0
			c.query_product_details(ids, BillingClient.ProductType.INAPP)
			restore())
		c.connect_error.connect(func(_code, _t): _later())
		c.query_product_details_response.connect(_details)
		c.query_purchases_response.connect(func(r: Dictionary):
			if int(r.get("response_code", -1)) == BillingClient.BillingResponseCode.OK:
				all_owned.emit(_take(r)))
		c.on_purchase_updated.connect(_updated)
		c.start_connection()

	func _later() -> void:
		tries = mini(tries + 1, 6)
		await Engine.get_main_loop().create_timer(pow(2.0, tries) * 5.0).timeout
		c.start_connection()

	func _details(r: Dictionary) -> void:
		var out := {}
		for q in r.get("product_details", []):
			var o = q.get("one_time_purchase_offer_details_list")
			if o != null and not o.is_empty():
				out[q.product_id] = o[0].formatted_price
		if not out.is_empty():
			prices.emit(out)

	## Ödenmiş ürünler. Onaylanmayan satın alımı Google üç günde iade eder, o yüzden hemen onaylanır.
	func _take(r: Dictionary) -> Array:
		var out := []
		for p in r.get("purchases", []):
			if int(p.purchase_state) != BillingClient.PurchaseState.PURCHASED:
				continue
			if not p.is_acknowledged:
				c.acknowledge_purchase(p.purchase_token)
			out.append_array(Array(p.product_ids))
		return out

	func _updated(r: Dictionary) -> void:
		var code := int(r.get("response_code", -1))
		if code == BillingClient.BillingResponseCode.OK:
			var got := _take(r)
			for id in got:
				bought.emit(id)
			if got.is_empty():
				failed.emit("bekliyor")
		elif code == BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED:
			restore()
		else:
			failed.emit("iptal" if code == BillingClient.BillingResponseCode.USER_CANCELED else "hata")

	func buy(id: String) -> void:
		var r: Dictionary = c.purchase(id)
		if int(r.get("response_code", -1)) != BillingClient.BillingResponseCode.OK:
			failed.emit("hata")

	func restore() -> void:
		c.query_purchases(BillingClient.ProductType.INAPP)

## Godot'nun InAppStore eklentisi (godot-ios-plugins). Olaylar kuyruktan okunur.
class Apple extends Billing:
	var s: Object

	func start(_ids: Array) -> void:
		super(_ids)
		s = Engine.get_singleton("InAppStore")
		s.set_auto_finish_transaction(false)
		s.request_product_info({"product_ids": ids})

	func buy(id: String) -> void:
		if s.purchase({"product_id": id}) != OK:
			failed.emit("hata")

	func restore() -> void:
		s.restore_purchases()

	func poll() -> void:
		while s.get_pending_event_count() > 0:
			var e: Dictionary = s.pop_pending_event()
			match [e.get("type"), e.get("result")]:
				["product_info", "ok"]:
					var out := {}
					for i in e.ids.size():
						out[e.ids[i]] = e.localized_prices[i]
					prices.emit(out)
				["purchase", "ok"], ["restore", "ok"]:
					bought.emit(e.product_id)
					s.finish_transaction(e.product_id)
				["purchase", "progress"], ["purchase", "unhandled"]:
					pass
				["purchase", _]:
					failed.emit("iptal")
				["restore", "error"]:
					failed.emit("hata")
