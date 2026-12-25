extends Node
## AdMob reklam yöneticisi (autoload adı: Ads).
## Sadece Android'de ve AdMob eklentisi (Poing Studios) mevcutsa çalışır.
## PC'de / editörde tamamen sessizdir: show_after_match() daima false döner, akış bloklanmaz.
##
## Reklam türü: geçiş (interstitial) reklamı — her 2. maçın sonunda, sonuç ekranı
## açılmadan önce gösterilir. İlk maç reklamsızdır. Yükleme oyun açılışında önceden
## yapılır; reklam hazır değilse (internet yok vb.) atlanır ve oyun akışı devam eder.
##
## ÖNEMLİ: Google Play'e çıkmadan önce gerçek AdMob kimliklerini girin:
##   1) project.godot -> [admob] general/android/app_id = kendi App ID'niz
##   2) Aşağıdaki USE_TEST_ADS = false yapıp INTERSTITIAL_ANDROID_PROD'ya gerçek birim ID'nizi yazın.

signal ad_closed(shown: bool)

# ---------------------------------------------------------------- ayarlar
## true iken Google'ın resmî TEST reklamları gösterilir (güvenli, gelir getirmez).
const USE_TEST_ADS := true
## Test App ID'si (project.godot'taki [admob] general/android/app_id ile aynı olmalı).
const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
## Test geçiş reklamı birim ID'si (Android).
const TEST_INTERSTITIAL_ANDROID := "ca-app-pub-3940256099942544/1033173712"
## Gerçek (canlı) geçiş reklamı birim ID'si — AdMob panelinizden kopyalayın.
const INTERSTITIAL_ANDROID_PROD := ""
## Kaç maçta bir reklam gösterileceği (2 = ilk maç reklamsız, sonra her 2. maçta).
const INTERSTITIAL_EVERY_N_MATCHES := 2
## Test sırasında UMP onay formunu EEA gibi davranmaya zorlamak için true yapın.
const CONSENT_DEBUG_EEA := false

var _enabled: bool = false
var _initialized: bool = false
var _consent_done: bool = false
var _loading: bool = false
var _showing: bool = false
var _ad = null
var _matches_since_ad: int = 0
var _load_callback = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Android dışında hiçbir şey yapma (PC/PC export'ta reklam yok, sessiz no-op).
	if OS.get_name() != "Android":
		return
	if not Engine.has_singleton("PoingGodotAdMob"):
		push_warning("[Ads] AdMob eklentisi bulunamadı (Gradle build ile export edilmeli). Reklamlar kapalı.")
		return
	_enabled = true
	_boot.call_deferred()


## Reklamlar bu cihazda etkin mi? (Android + eklenti yüklü)
func is_enabled() -> bool:
	return _enabled


## Bir reklam önceden yüklendi mi?
func is_ad_ready() -> bool:
	return _ad != null and not _loading and not _showing


## Şu an reklam ekranda mı? (Main bunu bekleyip sonucu sonra açar)
func is_showing() -> bool:
	return _showing


## Reklam birim ID'si (test veya canlı).
func get_interstitial_unit_id() -> String:
	if USE_TEST_ADS or INTERSTITIAL_ANDROID_PROD.is_empty():
		return TEST_INTERSTITIAL_ANDROID
	return INTERSTITIAL_ANDROID_PROD


# ---------------------------------------------------------------- açılış: UMP onayı -> MobileAds -> ön yükleme

func _boot() -> void:
	# 1) AB (GDPR) kullanıcıları için rıza bilgisi (UMP). Hata olsa bile devam et.
	var request = ConsentRequestParameters.new()
	if CONSENT_DEBUG_EEA:
		var debug_settings = ConsentDebugSettings.new()
		debug_settings.debug_geography = DebugGeography.Values.EEA
		request.consent_debug_settings = debug_settings
	UserMessagingPlatform.consent_information.update(
		request,
		func() -> void: _on_consent_updated(),
		func(_err) -> void: _on_consent_done()
	)


func _on_consent_updated() -> void:
	if UserMessagingPlatform.consent_information.get_is_consent_form_available():
		UserMessagingPlatform.load_consent_form(
			func(form) -> void:
				# Form gerekliyse göster; kapatılınca (veya hata olursa) devam et.
				var status: int = UserMessagingPlatform.consent_information.get_consent_status()
				if status == ConsentInformation.ConsentStatus.REQUIRED:
					form.show(func(_err) -> void: _on_consent_done())
				else:
					_on_consent_done(),
			func(_err) -> void: _on_consent_done()
		)
	else:
		_on_consent_done()


func _on_consent_done() -> void:
	if _consent_done:
		return
	_consent_done = true
	# 2) AdMob'u başlat.
	var config = RequestConfiguration.new()
	config.test_device_ids = []
	MobileAds.set_request_configuration(config)
	var listener = OnInitializationCompleteListener.new()
	listener.on_initialization_complete = func(_status) -> void:
		_initialized = true
		_load_interstitial()
	MobileAds.initialize(listener)


# ---------------------------------------------------------------- ön yükleme / gösterme

func _load_interstitial() -> void:
	if not _enabled or _loading or _showing or _ad != null or not _initialized:
		return
	_loading = true
	var cb = InterstitialAdLoadCallback.new()
	cb.on_ad_loaded = func(ad) -> void: _on_ad_loaded(ad)
	cb.on_ad_failed_to_load = func(err) -> void: _on_ad_failed_to_load(err)
	_load_callback = cb
	InterstitialAdLoader.new().load(get_interstitial_unit_id(), AdRequest.new(), cb)


func _on_ad_loaded(ad) -> void:
	_loading = false
	if _showing:
		# Bu arada reklam gösterilmeye çalışıldıysa (olmaz ama) at.
		ad.destroy()
		return
	_ad = ad
	var content = FullScreenContentCallback.new()
	content.on_ad_showed_full_screen_content = func() -> void:
		pass
	content.on_ad_impression = func() -> void:
		pass
	content.on_ad_clicked = func() -> void:
		pass
	content.on_ad_dismissed_full_screen_content = func() -> void:
		_finish_ad(true)
	content.on_ad_failed_to_show_full_screen_content = func(err) -> void:
		push_warning("[Ads] Reklam gösterilemedi: " + str(err.message))
		_finish_ad.call_deferred(false)
	ad.full_screen_content_callback = content


func _on_ad_failed_to_load(err) -> void:
	_loading = false
	push_warning("[Ads] Reklam yüklenemedi: " + str(err.message))
	# Kısa bir süre sonra yeniden dene (oyun akışını etkilemez).
	get_tree().create_timer(20.0, true).timeout.connect(_load_interstitial)


## Maç bittiğinde Main çağırır. Reklam gösterilmeye başlandıysa true döner.
## Reklam kapanınca (veya gösterilemezse) `ad_closed(shown)` sinyali yayılır.
## false dönerse reklam gösterilmemiştir; Main sonuç ekranını hemen açabilir.
func show_after_match() -> bool:
	if not _enabled:
		return false
	_matches_since_ad += 1
	if _matches_since_ad < INTERSTITIAL_EVERY_N_MATCHES:
		return false
	if _showing or _ad == null or not _initialized:
		return false
	_matches_since_ad = 0
	_showing = true
	_audio_muted(true)
	_ad.show()
	return true


func _finish_ad(shown: bool) -> void:
	if not _showing:
		return
	_showing = false
	_audio_muted(false)
	if _ad != null:
		_ad.destroy()
		_ad = null
	_load_callback = null
	# Sonraki maç için hemen yeni reklam yüklemeye başla.
	_load_interstitial.call_deferred()
	ad_closed.emit(shown)


func _audio_muted(mute: bool) -> void:
	# Reklam açıkken oyun sesi/tezahüratı dursun.
	if Sound.has_method("set_crowd"):
		Sound.set_crowd(not mute)
	var master := AudioServer.get_bus_index("Master")
	if master >= 0:
		AudioServer.set_bus_mute(master, mute)
