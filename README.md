# Brawl Ringi 🤼

WWE temalı, 2D arena güreşi — arcade/Brawl Stars enerjisi. Godot 4.8 ile yazıldı; hedef platform **Android** (yatay / landscape, immersive), geliştirme önce **PC**'de.

> **Altın kural:** Tüm karakterler birebir eşit güçtedir. Güç, hız, can, hasar farkı yoktur; fark yalnızca görünüm ve süper hareketin adındadır.

![Tür](https://img.shields.io/badge/tür-arena%20güreşi-purple) ![Motor](https://img.shields.io/badge/Godot-4.8-blue) ![Platform](https://img.shields.io/badge/platform-Android%20%2B%20PC-green)

---

## Oynanış

Tek raunt, tek tur. Rakibin canı 0 olunca **K.O.** ve maç biter.

| Girdi | Dokunmatik (Android) | Klavye (PC) | Etki |
|---|---|---|---|
| Hareket | Sol alt **◀ ▶** (basılı tut, parmağı sürükleyince yön değişir) | `A`/`D` veya `←`/`→` | Yürü, rakibe dön |
| Yumruk | Sağ alt **YUMRUK** | `J` | Menzildeyse **11 hasar**, her isabet süper barını **+%25** doldurur |
| Zıpla / Çarp | Sağ alt **ZIPLA / ÇARP** | `W` / `Boşluk` / `↑` | Yerdeyken zıplar; **havadayken tekrar basınca** hızla yere çarpar: yakındaki rakibe **16 hasar** + ekran sarsıntısı |
| Süper! | Sağ alt **SÜPER!** (bar %100'de parlar) | `K` / `L` / `Shift` | Yumrukla aynı menzil; isabet ederse **28 hasar** + karakterin imza hareketi ekranda patlar. Iskalarsa bar boşa gider |
| Menü / Geri | Ekrandaki düğmeler | `Enter`/`Boşluk` = onay, `Esc` = geri | — |

- Süper barı **4 isabetli yumrukla** dolar (25 × 4 = 100). Süper ıska geçerse bar sıfırlanır.
- Rakip AI: oyuncuyla **aynı kuralları ve aynı hasarı** kullanır — mesafe 105 px'ten fazlaysa oyuncuya yürür, ara sıra zıplar (bazen havada ÇARP'a dönüşür), menzildeyken bekleme süresi uygunsa yumruk atar, barı dolunca süperini kullanır.
- Maç sonunda **"KAZANDIN!" / "KAYBETTİN!"** ekranı: **RÖVANŞ!** aynı eşleşmeyi anında yeniden başlatır, **KARAKTER SEÇ** seçim ekranına döner, **MARKET**'e gidilebilir. Kazanılan altın ve (Android'de reklam hazırsa) **REKLAM İZLE • 2X ALTIN** düğmesi bu ekranda görünür.

### Kademeli zorluk (`scripts/data/difficulty.gd`)

Oyun kolay başlamaz ama adil bir yerden başlar ve **her galibiyette rakip biraz daha zorlaşır**; her yenilgide bir kademe yumuşar. İlerleme cihazda (`user://brawl_ring.cfg`) saklanır.

| Seviye | Ad | Rakibin davranışı |
|---|---|---|
| 1 (0) | **NORMAL** | İlk maç. Menzile girince ~0.4–0.6 sn düşünür, yumruklar arası ~0.4–0.8 sn bekler; ara sıra zıplar |
| 2–3 | **ORTA** | Tepki ve bekleme süreleri kısalır |
| 4–6 | **ZOR** | Daha sık yumruk, daha sık zıplama ve havada ÇARP |
| 7–9 | **ÇOK ZOR** | Hızlı tepki, kısa nefes payı, süperini daha çabuk kullanır |
| 10–13 | **EFSANE** | En sıkı tempo (~0.1–0.25 sn tepki) |

- Eşit güç korunur: zorluk yalnızca AI'nin **zamanlamasını** değiştirir; hasar (11/16/28), can (100), hız, menzil ve cooldown her seviyede aynıdır.
- En yüksek seviye 13'tür (`MAX_LEVEL = 12`); ilk seviyelerde artış yavaş, sona doğru belirgindir.
- Üstteki HUD rozetinde (`RAUNT 1 • ZOR`, `RAUNT 1 • EFSANE`) ve sonuç ekranında (`SIRADAKİ ZORLUK: ...`) görünür. Başlık ekranı da sıradaki zorluğu yazar.

## Eşit İstatistikler (`scripts/data/equal_stats.gd`)

| Değer | Sabit |
|---|---|
| Can | `MAX_HP = 100` |
| Hız | `SPEED = 5.6` |
| Yumruk hasarı | `PUNCH_DAMAGE = 11` |
| Çarpma hasarı | `SLAM_DAMAGE = 16` |
| Süper hasarı | `SUPER_DAMAGE = 28` |
| Süper kazancı | `SUPER_GAIN_PER_HIT = 25` (4 vuruş = %100) |
| Yerçekimi | `GRAVITY = 0.72` |
| Zıplama kuvveti | `JUMP_FORCE = -15.5` |
| Gövde | `FIGHTER_WIDTH = 64`, `FIGHTER_HEIGHT = 96` |

## Karakterler

Görseller harici sprite değil, Godot `_draw` vektör katmanlarıyla (`scripts/ui/fighter_art.gd`) çizilir.

| Anahtar | Güreşçi | Süper | Görünüş |
|---|---|---|---|
| `rhea` | Rhea Ripley | **RIPTIDE!** | Kısa dikenli siyah saç, koyu göz makyajı, siyah deri ceket, mor detay, zincirli kemer |
| `iosky` | Iyo Sky | **MOONSAULT!** | Siyah + camgöbeği saç tutamları, kırmızı/siyah/altın yelek ve pelerin |
| `cena` | John Cena | **ATTITUDE ADJ.!** | Parlak yeşil şapka/tişört, sarı amblem, mavi kot şort, yeşil-beyaz ayakkabı |
| `undertaker` | Undertaker | **TOMBSTONE!** | Geniş siyah şapka, uzun siyah pardösü, mor kravat, mor eldiven |
| `rey` | Rey Mysterio | **619!** | Mavi/kırmızı/altın Lucha maskesi, altın kemer, bol kırmızı/siyah pantolon |
| `dominik` | Dominik Mysterio | **FROG SPLASH!** | Mullet, mor bandana, ince bıyık, koyu mor Judgment Day yeleği |

> ⚠️ **Marka notu:** Gerçek WWE güreşçi adları, lakapları ve imza hareketi isimleri yalnızca `scripts/data/character_data.gd` dosyasında tutulur. Yayınlamadan (Google Play vb.) önce bu isimleri tek yerden kurgusal isimlerle değiştirmeniz yeterlidir; kodun geri kalanı anahtarlarla (`rhea`, `iosky`, ...) çalışır.

## Akış

`BAŞLA` → karakter seçimi (6 kart + büyük önizleme, bio, süper, eşit stat rozetleri) → rakibi rastgele seç / değiştir → `DÖVÜŞ!` → VS ekranı (~2 sn, dokunuş/Enter ile atlanır) → maç → K.O. → sonuç → rövanş.

Sesler (`Sound` autoload, `scripts/engine/sound_manager.gd`) çalışma anında sentezlenir (dosya yok): zil, yumruk, çarpma, zıplama, ıslık, süper, K.O., tezahürat, tıklama.

## Market ve Altın (yalnızca kozmetik)

Başlık ekranındaki **MARKET • KOZMETİK** düğmesiyle (veya sonuç ekranındaki **MARKET** ile) açılır. Market'te **güç, zırh istatistiği, silah hasarı satılmaz** — altın kural gereği her şey yalnızca görünümdür.

- **Altın kazanma:** Galibiyette `50 + zorluk seviyesi × 8` (seviye 0'da 50, en yüksek seviyede 146), yenilgide 15 altın. Bakiye sağ üstte görünür.
- **Ürünler (her güreşçi için ayrı satın alınır):** ALTIN SERİ kostümü (250), ZIRH omuzlukları (350), ŞAMPİYON KEMERİ (450), ÇELİK SANDALYE (600).
- Satın alınan kozmetik otomatik kuşanılır; **KUŞAN / ÇIKAR / VARSAYILAN** ile değiştirilir. Kuşanılan kozmetik karakter kartında, seçim önizlemesinde, VS ekranında, maçta ve sonuç ekranında görünür. Rakip daima varsayılan görünümdedir.
- İlerleme `user://brawl_shop.cfg` dosyasında saklanır (altın, sahip olunanlar, kuşanılanlar). Zorluk kaydı ayrı dosyadadır (`user://brawl_ring.cfg`).
- **2X ALTIN (ödüllü reklam):** Android'de ödüllü reklam yüklendiyse sonuç ekranında **REKLAM İZLE • 2X ALTIN** düğmesi çıkar. Ödül yalnızca reklam izlenip `on_user_earned_reward` tetiklendiğinde verilir; kullanıcı erken kapatırsa altın artmaz. Maç başına bir kez kullanılabilir.

## Reklamlar (AdMob)

Reklamlar yalnızca **Android'de** çalışır; PC'de oyun tamamen reklamsızdır.

- Eklenti: [Poing Studios Godot AdMob Plugin](https://github.com/poingstudios/godot-admob-plugin) v5.1.0 (`addons/admob`, MIT) + Google Mobile Ads SDK.
- Yöneten kod: `scripts/engine/ads_manager.gd` (`Ads` autoload). Açılışta AB için UMP rıza formu (gerekliyse) → `MobileAds.initialize()` → geçiş ve ödüllü reklamı önceden yükler.
- **Geçiş reklamı:** İlk maç reklamsız, sonra her 2. maçın sonunda (KO animasyonu bittikten, sonuç ekranı açılmadan önce) gösterilir; kapanınca sonuç ekranı açılır. Reklam hazır değilse (internet yok vb.) atlanır, oyun beklemez.
- **Ödüllü reklam:** Sonuç ekranındaki "2X ALTIN" düğmesiyle isteğe bağlı izlenir; ödül callback'i gelmeden altın verilmez, reklam kapanınca yenisi önceden yüklenir.
- Reklam sırasında oyun sesi/tezahüratı kısılır; geri tuşu ve Esc reklam açıkken oyunu kapatmaz/bozmaz.
- **Reklam çıkmazsa:** Başlık ekranında altın rozetinin altında ve sonuç ekranında "2X ALTIN" alanında reklamın durumu yazar (ör. `YÜKLENİYOR`, `HAZIR`, `HATA 3: REKLAM DOLMADI (NO FILL)`). Her şey hazırsa bu yazı görünmez. `HATA 1: GEÇERSİZ İSTEK` genelde birim ID'sinin türü (Interstitial/Rewarded) veya App ID ile paket adının uyuşmadığını gösterir; `HATA 3` reklam stokunun dolmadığını gösterir (yeni AdMob hesaplarında ilk saatlerde normaldir). Ayrıntılı log: `adb logcat -s godot` (satırlar `[Ads]` ile başlar). Başlatma sırası `ONAY BEKLENİYOR` → `SDK BAŞLATILIYOR 1/3` → `YÜKLENİYOR` → `HAZIR` şeklindedir. `SDK BAŞLATILIYOR` yazısındaki deneme sayacı artıyorsa 8 saniyelik zaman aşımı çalışıyordur; 3 deneme de yanıtsız kalırsa v0.4.3'te yükleme yine de denenir (ekranda `YÜKLENİYOR` veya yükleme hatası görünür). Yükleme isteğine 20 saniye içinde ne başarı ne hata gelmezse `HATA: YÜKLEME YANIT VERMEDİ` yazar ve 20/25 saniye sonra yeniden dener.
- **Gerçek (canlı) AdMob kimlikleri açık:** `USE_TEST_ADS = false`; App ID `project.godot` → `[admob]` içinde, geçiş birimi `ca-app-pub-2694892271418297/6104849973`, ödüllü birim `ca-app-pub-2694892271418297/6367418903` (`scripts/engine/ads_manager.gd`). Test ID'leri yalnızca yedek sabit olarak durur.

### Reklam ID'lerini değiştirmek

1. [AdMob](https://admob.google.com) → Apps → Brawl Ringi → Ad units: birimin türü **Interstitial** (geçiş) veya **Rewarded** (ödüllü) olarak yazılıdır. Birim türü ile kodlanan yer aynı olmalı; yoksa reklam yüklenmez ve oyun reklamsız devam eder.
2. **App ID**: `project.godot` → `[admob]` → `general/android/app_id = "ca-app-pub-XXXX~YYYY"`.
3. Birim ID'leri: `scripts/engine/ads_manager.gd` → `INTERSTITIAL_ANDROID_PROD` ve `REWARDED_ANDROID_PROD`. Teste dönmek için `USE_TEST_ADS = true`.
4. Gradle build gerekir (`export_presets.cfg` → Use Gradle Build zaten açık); APK'yı yeniden derleyin. Gerçek reklamlar yalnızca cihazda görülür; kendi reklamlarına tıklamak geçersiz trafik sayılır, test için AdMob'da "test device" ekleyin.

## Proje Yapısı

```
project.godot            Godot 4.8 projesi (ana sahne: scenes/Main.tscn)
scenes/Main.tscn         Arena + UI (Hud, Touch, Menu) katmanları
scripts/
  main.gd                Akış durum makinesi: MENÜ → MAÇ → SONUÇ, klavye + dokunma girişi
  data/equal_stats.gd    Tüm denge sabitleri (eşit güç)
  data/difficulty.gd     Kademeli rakip zorluğu: 13 seviye, davranış eğrisi, kayıt
  data/shop.gd           Market + altın ekonomisi (yalnızca kozmetik, user://brawl_shop.cfg)
  data/character_data.gd 6 karakter: isim, süper, bio, renkler
  model/fighter_state.gd Güreşçi durumu (x, y, hız, can, süper, cooldown, stun...)
  engine/game_engine.gd  Tüm mekanik: hareket, zıplama/çarpma, yumruk, süper, AI, KO, sinyaller
  engine/sound_manager.gd Sound autoload: sentez PCM sesler + SoundPool tarzı eşzamanlı çalma
  engine/ads_manager.gd  Ads autoload: AdMob geçiş + ödüllü reklam + UMP rıza (sadece Android)
  ui/draw_util.gd        Yuvarlak kutu, çizgi, gölgeli metin yardımcıları
  ui/fighter_art.gd      Vektör güreşçi çizimi (6 görünüm, pozlar, hasar ifadeleri)
  ui/arena_view.gd       Arena, seyirci, ring, güreşçiler, efektler, SUPER banner, K.O. damgası
  ui/hud.gd              Can barları, süper barı, RAUNT/VS göstergesi
  ui/touch_controls.gd   Dokunmatik kontroller (çoklu dokunuş + fare)
  ui/menu.gd             Başlık, nasıl oynanır, karakter seçimi, market, VS, sonuç
assets/fonts/            Bangers + Russo One (OFL lisanslı)
assets/icon_*.png        Uygulama ikonları (icon.svg'den üretilir)
addons/admob/            Poing Studios AdMob eklentisi (MIT) + Android kütüphaneleri
tests/test_engine.gd     Headless motor testleri (215 kontrol)
tests/shot.gd            Gerçek sahneden ekran görüntüsü aracı → tests/shots/
tests/make_icons.gd      icon.svg → PNG ikon üretici
tools/export_android.bat Android APK derleme betiği
tools/play_pc.bat        PC'de oyunu başlatma (çift tıkla)
```

## Çalıştırma

Godot 4.8 gerekir. Bu makinede Godot: `D:\akvaryum\.toolchain\godot48\Godot_v4.8-stable_win64_console.exe`.

En kolayı: `tools\play_pc.bat` dosyasına **çift tıkla** (ilk çalıştırmada sınıf önbelleği yoksa otomatik `--import` yapar, Godot'yu bulamazsa nerede arayacağını söyler).

```bat
:: Betikle başlat
tools\play_pc.bat

:: Editörde aç
Godot_v4.8-stable_win64.exe --path "D:\braw ring" -e

:: Doğrudan oyun (klavye + fare; dokunmatik düğmeler de tıklanabilir)
Godot_v4.8-stable_win64.exe --path "D:\braw ring"

:: Motor testleri (headless)
Godot_v4.8-stable_win64_console.exe --headless --path "D:\braw ring" --script res://tests/test_engine.gd

:: Ekran görüntüleri (tests/shots/*.png)
Godot_v4.8-stable_win64.exe --path "D:\braw ring" --script res://tests/shot.gd
```

Yeni bir `class_name` ekledikten/değiştirdikten sonra ilk çalıştırmadan önce `--headless --import` çalıştırın.

## Android APK

```bat
tools\export_android.bat
```

- Çıktı: `build/android/BrawlRingi-debug.apk` (log: `build/android/export.log`)
- Gradle build, `minSdk 24`, `targetSdk 36`, `arm64-v8a` + `x86_64` (emülatör), debug keystore (`~/.android/debug.keystore`), immersive mod, landscape.
- Paket adı: `com.onur.brawlringi`
- Gereksinimler: `ANDROID_HOME` = Android SDK (platform 36 + build-tools), `JAVA_HOME` = JDK 17, Godot 4.8 export templates (`android_source.zip`). Betik bu makinedeki `D:\akvaryum\.toolchain` yollarını kullanır; başka makinede baştanlıkla değiştirin.
- `android/` klasörü Godot'nun Android build şablonudur (`android_source.zip`'ten kurulur) ve `.gitignore`'dadır.
- Yükleme: `adb install -r build\android\BrawlRingi-debug.apk`

### Yayın öncesi yapılacaklar (yol haritası)

- [ ] Gerçek cihaz/emülatörde dokunmatik kontrol, çoklu dokunuş ve performans testi
- [x] AdMob gerçek App ID + geçiş + ödüllü birim ID'lerini girip `USE_TEST_ADS = false` yapma (bkz. "Reklamlar")
- [ ] Gerçek reklamların cihazda yüklendiğini doğrulama (AdMob → Ad units türleri: geçiş = Interstitial, ödüllü = Rewarded) ve 2X altın akışını test etme
- [ ] Gizlilik politikası URL'si (reklam olduğu için Google Play zorunlu tutar), Play **Data Safety** formu, içerik derecelendirme, reklam beyanı
- [ ] Release AAB: kendi upload keystore'unuz (Play App Signing), `version/code` artışı, mağaza görselleri
- [ ] Karakter adlarını/lakaplarını kurgusal isimlerle değiştirme (marka riski)
- [ ] İsteğe bağlı: müzik, birden fazla arena, 2 oyunculu mod, Türkçe dışı dil

## Lisans

Kod: proje sahibi. Fontlar: SIL Open Font License (`assets/fonts/` içindeki lisans dosyaları).
