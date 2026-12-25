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
## Ödüllü reklam tamamlandı (kullanıcı ödülü hak etti): Main altını ikiye katlar.
signal rewarded_earned()
## Ödüllü reklam kapandı (ödül alınmış ya da alınmamış olabilir).
signal rewarded_closed()
## Ödüllü reklam yüklenip gösterime hazır oldu (sonuç ekranı butonu anında açılır).
signal rewarded_ready()

# ---------------------------------------------------------------- ayarlar
## true iken Google'ın resmî TEST reklamları gösterilir (güvenli, gelir getirmez).
const USE_TEST_ADS := false
## Test App ID'si (project.godot'taki [admob] general/android/app_id ile aynı olmalı).
const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
## Test geçiş reklamı birim ID'si (Android).
const TEST_INTERSTITIAL_ANDROID := "ca-app-pub-3940256099942544/1033173712"
## Gerçek (canlı) geçiş reklamı birim ID'si — AdMob panelinizden kopyalayın.
const INTERSTITIAL_ANDROID_PROD := "ca-app-pub-2694892271418297/6104849973"
## Test ödüllü reklam birim ID'si (Android).
const TEST_REWARDED_ANDROID := "ca-app-pub-3940256099942544/5224354917"
## Gerçek (canlı) ödüllü reklam birim ID'si — AdMob panelinizden kopyalayın.
const REWARDED_ANDROID_PROD := "ca-app-pub-2694892271418297/6367418903"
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
# Ödüllü reklam (sonuç ekranında "2X ALTIN" için)
var _rewarded_ad = null
var _rewarded_loading: bool = false
var _rewarded_showing: bool = false
var _rewarded_earned: bool = false
var _rewarded_load_callback = null
var _rewarded_listener = null
# Teşhis: ekranda gösterilen kısa durum metinleri (kullanıcı "reklam çıkmadı" derse sebebi görülsün).
const ST_START := "BAŞLATILIYOR"
const ST_CONSENT := "ONAY BEKLENİYOR"
const ST_SDK := "SDK BAŞLATILIYOR"
const ST_LOADING := "YÜKLENİYOR"
const ST_READY := "HAZIR"
const INIT_RETRIES := 3
const INIT_TIMEOUT := 8.0
## Reklam yükleme isteğine yanıt gelmezse bu süre sonra durum güncellenir ve yeniden denenir.
const LOAD_TIMEOUT := 20.0
var _start_error: String = ""
var _interstitial_status: String = ST_START
var _rewarded_status: String = ST_START
var _init_attempt: int = 0
var _inter_gen: int = 0
var _rewarded_gen: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Android dışında hiçbir şey yapma (PC/PC export'ta reklam yok, sessiz no-op).
	if OS.get_name() != "Android":
		return
	_enable_when_ready()


## Android eklentisi bazen ilk karede henüz kayıtlı olmayabilir; 5 saniyeye kadar bekleriz.
func _enable_when_ready(attempt: int = 0) -> void:
	if _enabled:
		return
	if Engine.has_singleton("PoingGodotAdMob"):
		_enabled = true
		print("[Ads] AdMob eklentisi bulundu")
		_boot.call_deferred()
		return
	if attempt < 20:
		get_tree().create_timer(0.25, true).timeout.connect(_enable_when_ready.bind(attempt + 1))
		return
	_start_error = "EKLENTİ YOK"
	push_warning("[Ads] AdMob eklentisi bulunamadı (Gradle build ile export edilmeli). Reklamlar kapalı.")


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


func get_rewarded_unit_id() -> String:
	if USE_TEST_ADS or REWARDED_ANDROID_PROD.is_empty():
		return TEST_REWARDED_ANDROID
	return REWARDED_ANDROID_PROD


## Sonuç ekranındaki "2X ALTIN İZLE" düğmesi görünsün mü?
func is_rewarded_ready() -> bool:
	return _enabled and _rewarded_ad != null and not _rewarded_loading and not _rewarded_showing


## Geçiş reklamı durumu (kısa, ekranda gösterilebilir).
func interstitial_status() -> String:
	return _interstitial_status


## Ödüllü reklam durumu (kısa, ekranda gösterilebilir).
func rewarded_status() -> String:
	return _rewarded_status


## Başlık ekranında gösterilecek tek satırlık teşhis. Her şey hazırsa / PC'de boş döner.
func title_status() -> String:
	if OS.get_name() != "Android":
		return ""
	if not _enabled:
		return "REKLAM: %s" % (_start_error if _start_error != "" else ST_START)
	if _interstitial_status == ST_READY and _rewarded_status == ST_READY:
		return ""
	return "GEÇİŞ: %s   •   2X: %s" % [_interstitial_status, _rewarded_status]


## LoadAdError -> "HATA 3: REKLAM DOLMADI (NO FILL)" gibi kısa metin.
func _err_text(err) -> String:
	var code := -1
	var msg := ""
	if err != null:
		code = int(err.code)
		msg = str(err.message)
	var names := {0: "İÇ HATA", 1: "GEÇERSİZ İSTEK", 2: "AĞ HATASI", 3: "REKLAM DOLMADI (NO FILL)"}
	var label: String = names.get(code, "BİLİNMEYEN HATA")
	return "HATA %d: %s" % [code, label]


# ---------------------------------------------------------------- açılış: UMP onayı -> MobileAds -> ön yükleme

## Addon sınıflarındaki statik `_plugin` referansları, script autoload yüklenirken
## (native singleton'lar henüz kayıtlı değilken) null olarak önbelleğe alınabiliyor.
## Bu yüzden her kullanımdan önce boş olanları gerçek singleton ile bağlarız.
func _refresh_addon_plugins() -> void:
	if Engine.has_singleton("PoingGodotAdMob") and MobileAds._plugin == null:
		MobileAds._plugin = Engine.get_singleton("PoingGodotAdMob")
		print("[Ads] MobileAds eklentisi bağlandı")
	if Engine.has_singleton("PoingGodotAdMobUserMessagingPlatform"):
		if UserMessagingPlatform._plugin == null:
			UserMessagingPlatform._plugin = Engine.get_singleton("PoingGodotAdMobUserMessagingPlatform")
		if ConsentForm._plugin == null:
			ConsentForm._plugin = Engine.get_singleton("PoingGodotAdMobUserMessagingPlatform")
	if Engine.has_singleton("PoingGodotAdMobConsentInformation") and ConsentInformation._plugin == null:
		ConsentInformation._plugin = Engine.get_singleton("PoingGodotAdMobConsentInformation")
	if Engine.has_singleton("PoingGodotAdMobInterstitialAd"):
		if InterstitialAdLoader._plugin == null:
			InterstitialAdLoader._plugin = Engine.get_singleton("PoingGodotAdMobInterstitialAd")
		if InterstitialAd._plugin == null:
			InterstitialAd._plugin = Engine.get_singleton("PoingGodotAdMobInterstitialAd")
	if Engine.has_singleton("PoingGodotAdMobRewardedAd"):
		if RewardedAdLoader._plugin == null:
			RewardedAdLoader._plugin = Engine.get_singleton("PoingGodotAdMobRewardedAd")
		if RewardedAd._plugin == null:
			RewardedAd._plugin = Engine.get_singleton("PoingGodotAdMobRewardedAd")


func _boot() -> void:
	print("[Ads] _boot başladı")
	_refresh_addon_plugins()
	# 1) AB (GDPR) kullanıcıları için rıza bilgisi (UMP). Hata olsa bile devam et.
	_interstitial_status = ST_CONSENT
	_rewarded_status = ST_CONSENT
	if ConsentInformation._plugin == null:
		# UMP eklentisi yoksa rıza adımını atla, doğrudan başlat.
		push_warning("[Ads] UMP eklentisi bulunamadı, rıza adımı atlanıyor")
		_on_consent_done()
		return
	var request = ConsentRequestParameters.new()
	if CONSENT_DEBUG_EEA:
		var debug_settings = ConsentDebugSettings.new()
		debug_settings.debug_geography = DebugGeography.Values.EEA
		request.consent_debug_settings = debug_settings
	UserMessagingPlatform.consent_information.update(
		request,
		func() -> void:
			print("[Ads] UMP rıza bilgisi güncellendi")
			_on_consent_updated(),
		func(err) -> void:
			print("[Ads] UMP rıza güncellemesi başarısız: " + str(err))
			_on_consent_done()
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
	_refresh_addon_plugins()
	_interstitial_status = ST_SDK
	_rewarded_status = ST_SDK
	if MobileAds._plugin == null:
		_interstitial_status = "HATA: EKLENTİ YOK"
		_rewarded_status = "HATA: EKLENTİ YOK"
		push_warning("[Ads] MobileAds eklentisi bağlanamadı")
		return
	var config = RequestConfiguration.new()
	config.test_device_ids = []
	MobileAds.set_request_configuration(config)
	_start_sdk_init()


## MobileAds.initialize çağrısı + 8 saniyelik zaman aşımı (en fazla 3 deneme).
func _start_sdk_init() -> void:
	_init_attempt += 1
	_refresh_addon_plugins()
	_interstitial_status = "%s %d/%d" % [ST_SDK, _init_attempt, INIT_RETRIES]
	_rewarded_status = _interstitial_status
	if _init_attempt == 1:
		print("[Ads] platform sürümü: %s • cihaz: %s • Android %s" % [
			str(MobileAds.get_platform_version()), OS.get_model_name(), OS.get_version()
		])
	var listener = OnInitializationCompleteListener.new()
	listener.on_initialization_complete = func(_status) -> void: _on_sdk_initialized()
	MobileAds.initialize(listener)
	print("[Ads] MobileAds başlatma çağrıldı (deneme %d/%d)" % [_init_attempt, INIT_RETRIES])
	get_tree().create_timer(INIT_TIMEOUT, true).timeout.connect(_on_init_timeout.bind(_init_attempt))


func _on_sdk_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_interstitial_status = ST_START
	_rewarded_status = ST_START
	print("[Ads] MobileAds başlatıldı")
	_load_interstitial()
	_load_rewarded()


func _on_init_timeout(attempt: int) -> void:
	if _initialized or attempt != _init_attempt:
		return
	if _init_attempt < INIT_RETRIES:
		print("[Ads] MobileAds başlatma zaman aşımı, yeniden deneniyor (%d)" % (_init_attempt + 1))
		_start_sdk_init()
		return
	# SDK callback'i gelmediyse bile reklam yüklemeyi dene: SDK içeride hazır olmuş
	# olabilir; yükleme çalışırsa reklam yine çıkar, çalışmazsa yükleme hatası görünür.
	push_warning("[Ads] MobileAds başlatma callback'i gelmedi (3 deneme zaman aşımı); yükleme yine de deneniyor")
	_initialized = true
	_load_interstitial.call_deferred()
	_load_rewarded.call_deferred()


# ---------------------------------------------------------------- ön yükleme / gösterme

func _load_interstitial() -> void:
	if not _enabled or _loading or _showing or _ad != null or not _initialized:
		return
	_loading = true
	_inter_gen += 1
	_interstitial_status = ST_LOADING
	print("[Ads] Geçiş reklamı isteniyor")
	var cb = InterstitialAdLoadCallback.new()
	cb.on_ad_loaded = func(ad) -> void: _on_ad_loaded(ad)
	cb.on_ad_failed_to_load = func(err) -> void: _on_ad_failed_to_load(err)
	_load_callback = cb
	InterstitialAdLoader.new().load(get_interstitial_unit_id(), AdRequest.new(), cb)
	get_tree().create_timer(LOAD_TIMEOUT, true).timeout.connect(_on_inter_load_timeout.bind(_inter_gen))


## Yükleme isteğine 20 saniye içinde ne başarı ne hata callback'i geldi.
func _on_inter_load_timeout(gen: int) -> void:
	if not _loading or gen != _inter_gen:
		return
	_loading = false
	_inter_gen += 1
	_load_callback = null
	_interstitial_status = "HATA: YÜKLEME YANIT VERMEDİ"
	push_warning("[Ads] Geçiş reklamı yükleme isteği yanıt vermedi (20 sn)")
	get_tree().create_timer(20.0, true).timeout.connect(_load_interstitial)


func _on_ad_loaded(ad) -> void:
	_inter_gen += 1
	_loading = false
	if _showing or _ad != null:
		# Bu arada reklam gösterilmeye çalışıldıysa veya zaten yüklüyse fazlalığı at.
		ad.destroy()
		return
	_ad = ad
	_interstitial_status = ST_READY
	print("[Ads] Geçiş reklamı yüklendi")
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
	_inter_gen += 1
	_loading = false
	_interstitial_status = _err_text(err)
	push_warning("[Ads] Geçiş reklamı yüklenemedi: " + _interstitial_status + " " + str(err.message))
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


# ---------------------------------------------------------------- ödüllü reklam (2X ALTIN)

func _load_rewarded() -> void:
	if not _enabled or _rewarded_loading or _rewarded_showing or _rewarded_ad != null or not _initialized:
		return
	_rewarded_loading = true
	_rewarded_gen += 1
	_rewarded_status = ST_LOADING
	print("[Ads] Ödüllü reklam isteniyor")
	var cb = RewardedAdLoadCallback.new()
	cb.on_ad_loaded = func(ad) -> void: _on_rewarded_loaded(ad)
	cb.on_ad_failed_to_load = func(err) -> void: _on_rewarded_failed_to_load(err)
	_rewarded_load_callback = cb
	RewardedAdLoader.new().load(get_rewarded_unit_id(), AdRequest.new(), cb)
	get_tree().create_timer(LOAD_TIMEOUT, true).timeout.connect(_on_rewarded_load_timeout.bind(_rewarded_gen))


## Yükleme isteğine 20 saniye içinde ne başarı ne hata callback'i geldi.
func _on_rewarded_load_timeout(gen: int) -> void:
	if not _rewarded_loading or gen != _rewarded_gen:
		return
	_rewarded_loading = false
	_rewarded_gen += 1
	_rewarded_load_callback = null
	_rewarded_status = "HATA: YÜKLEME YANIT VERMEDİ"
	push_warning("[Ads] Ödüllü reklam yükleme isteği yanıt vermedi (20 sn)")
	get_tree().create_timer(25.0, true).timeout.connect(_load_rewarded)


func _on_rewarded_loaded(ad) -> void:
	_rewarded_gen += 1
	_rewarded_loading = false
	if _rewarded_showing or _rewarded_ad != null:
		ad.destroy()
		return
	_rewarded_ad = ad
	_rewarded_status = ST_READY
	print("[Ads] Ödüllü reklam yüklendi")
	var content = FullScreenContentCallback.new()
	content.on_ad_showed_full_screen_content = func() -> void:
		pass
	content.on_ad_impression = func() -> void:
		pass
	content.on_ad_clicked = func() -> void:
		pass
	content.on_ad_dismissed_full_screen_content = func() -> void:
		_finish_rewarded.call_deferred()
	content.on_ad_failed_to_show_full_screen_content = func(err) -> void:
		push_warning("[Ads] Ödüllü reklam gösterilemedi: " + str(err.message))
		_finish_rewarded.call_deferred()
	ad.full_screen_content_callback = content
	rewarded_ready.emit()


func _on_rewarded_failed_to_load(err) -> void:
	_rewarded_gen += 1
	_rewarded_loading = false
	_rewarded_status = _err_text(err)
	push_warning("[Ads] Ödüllü reklam yüklenemedi: " + _rewarded_status + " " + str(err.message))
	get_tree().create_timer(25.0, true).timeout.connect(_load_rewarded)


## "2X ALTIN" düğmesi: ödüllü reklamı gösterir. Reklam açıldıysa true döner.
## Ödül kazanılınca `rewarded_earned` sinyali yayılır; reklam kapanınca yeni reklam yüklenir.
func show_rewarded() -> bool:
	if not _enabled or _rewarded_showing or _rewarded_ad == null or not _initialized:
		return false
	_rewarded_showing = true
	_rewarded_earned = false
	_audio_muted(true)
	var listener = OnUserEarnedRewardListener.new()
	listener.on_user_earned_reward = func(_item) -> void:
		if not _rewarded_earned:
			_rewarded_earned = true
			rewarded_earned.emit()
	_rewarded_listener = listener
	_rewarded_ad.show(listener)
	return true


func is_rewarded_showing() -> bool:
	return _rewarded_showing


func _finish_rewarded() -> void:
	if not _rewarded_showing:
		return
	_rewarded_showing = false
	_audio_muted(false)
	if _rewarded_ad != null:
		_rewarded_ad.destroy()
		_rewarded_ad = null
	_rewarded_load_callback = null
	_rewarded_listener = null
	# Ödül alınmadıysa (kullanıcı erken kapattı) tekrar denenebilsin diye yeniden yükle.
	_load_rewarded.call_deferred()
	rewarded_closed.emit()
