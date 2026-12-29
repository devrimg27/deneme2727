class_name Ads
extends RefCounted
## Reklam katmanı: AdMob. Android ve iOS'ta aynı kod çalışır. Eklenti yoksa (deneme APK'sı,
## bilgisayar) make() null döner ve oyun reklamdan hiç söz etmez.

## AdMob'daki gerçek reklam birimleri. Boş olanda ve hata ayıklama derlemesinde Google'ın deneme reklamları çıkar.
const REAL := {
	"Android": {"odul": "ca-app-pub-5653659705541139/3738645314", "ara": "ca-app-pub-5653659705541139/9470794625"},
	"iOS": {"odul": "", "ara": ""},
}
const TEST := {
	"Android": {"odul": "ca-app-pub-3940256099942544/5224354917", "ara": "ca-app-pub-3940256099942544/1033173712"},
	"iOS": {"odul": "ca-app-pub-3940256099942544/1712485313", "ara": "ca-app-pub-3940256099942544/4411468910"},
}

signal ready_changed

var _reward: RewardedAd
var _full: InterstitialAd
var _wait := {"odul": 0, "ara": 0}
var _loading := {"odul": false, "ara": false}
var _on := false
var _keep := [] # eklenti nesneleri yaşasın diye
## Reklamsız pakette yalnız ödüllü reklam değil hiçbiri yüklenmez.
var off := false

static func make() -> Ads:
	return Ads.new() if Engine.has_singleton("PoingGodotAdMob") else null

static func unit(kind: String) -> String:
	var o := OS.get_name()
	var r: String = REAL.get(o, {}).get(kind, "")
	# Kendi reklamına bakmak hesabı kapattırır: deneme paketlerinde hep Google'ın deneme reklamı.
	return r if r != "" and not OS.is_debug_build() and not OS.has_feature("deneme_reklam") else TEST.get(o, {}).get(kind, "")

## Önce izin (Avrupa'da ve iPhone'da kanunen gerekir), sonra reklam.
func start() -> void:
	if _on:
		fill()
		return
	var p := ConsentRequestParameters.new()
	UserMessagingPlatform.consent_information.update(p, func():
		if UserMessagingPlatform.consent_information.get_is_consent_form_available() and UserMessagingPlatform.consent_information.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
			UserMessagingPlatform.load_consent_form(func(f: ConsentForm): f.show(func(_e): _init_ads()), func(_e): _init_ads())
		else:
			_init_ads(), func(_e): _retry())

## İzin sorgusu internetsiz açılışta başarısız olur; bir dakika sonra yeniden sorulur.
func _retry() -> void:
	_init_ads()
	if not _on:
		await Engine.get_main_loop().create_timer(60.0).timeout
		start()

func _allowed() -> bool:
	return UserMessagingPlatform.consent_information.get_consent_status() in [ConsentInformation.ConsentStatus.NOT_REQUIRED, ConsentInformation.ConsentStatus.OBTAINED]

func _init_ads() -> void:
	if _on or not _allowed():
		return
	_on = true
	var q := RequestConfiguration.new()
	q.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_T
	MobileAds.set_request_configuration(q)
	var l := OnInitializationCompleteListener.new()
	l.on_initialization_complete = func(_s): fill()
	_keep.append(l)
	MobileAds.initialize(l)

## Eksik olan reklamı önceden yükler. Olmazsa aralığı uzatarak yeniden dener.
func fill() -> void:
	if not _on or off:
		return
	if _reward == null and not _loading.odul:
		_loading.odul = true
		var cb := RewardedAdLoadCallback.new()
		cb.on_ad_loaded = func(a: RewardedAd):
			_reward = a
			_got("odul")
		cb.on_ad_failed_to_load = func(_e): _again("odul")
		RewardedAdLoader.new().load(unit("odul"), AdRequest.new(), cb)
	if _full == null and not _loading.ara:
		_loading.ara = true
		var cb := InterstitialAdLoadCallback.new()
		cb.on_ad_loaded = func(a: InterstitialAd):
			_full = a
			_got("ara")
		cb.on_ad_failed_to_load = func(_e): _again("ara")
		InterstitialAdLoader.new().load(unit("ara"), AdRequest.new(), cb)

func _got(k: String) -> void:
	_loading[k] = false
	_wait[k] = 0
	ready_changed.emit()

func _again(k: String) -> void:
	_wait[k] = mini(_wait[k] + 1, 6)
	await Engine.get_main_loop().create_timer(pow(2.0, _wait[k]) * 5.0).timeout
	_loading[k] = false
	fill()

func can(kind: String) -> bool:
	return (_reward if kind == "odul" else _full) != null

## done(kazandı): reklam kapanınca bir kere çağrılır. Ara reklamda kazandı hep true.
func show(kind: String, done: Callable) -> void:
	var a: Variant = _reward if kind == "odul" else _full
	if a == null:
		done.call(false)
		return
	_reward = null if kind == "odul" else _reward
	_full = null if kind == "ara" else _full
	var st := {"won": kind == "ara", "end": false}
	var close := func():
		if st.end:
			return
		st.end = true
		a.destroy()
		fill()
		done.call(st.won)
	var cb := FullScreenContentCallback.new()
	cb.on_ad_dismissed_full_screen_content = close
	cb.on_ad_failed_to_show_full_screen_content = func(_e):
		st.won = false
		close.call()
	a.full_screen_content_callback = cb
	if kind == "odul":
		var l := OnUserEarnedRewardListener.new()
		l.on_user_earned_reward = func(_r): st.won = true
		a.show(l)
	else:
		a.show()

func privacy_needed() -> bool:
	return UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED

func privacy() -> void:
	UserMessagingPlatform.show_privacy_options_form(func(_e): _init_ads())
