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
- Rakip AI: mesafe 105 px'ten fazlaysa oyuncuya yürür, ara sıra zıplar, menzildeyken bekleme süresi uygunsa yumruk atar. (Süper kullanmaz — oyuncuya karşı adil.)
- Maç sonunda **"KAZANDIN!" / "KAYBETTİN!"** ekranı: **RÖVANŞ!** aynı eşleşmeyi anında yeniden başlatır, **KARAKTER SEÇ** seçim ekranına döner.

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

## Proje Yapısı

```
project.godot            Godot 4.8 projesi (ana sahne: scenes/Main.tscn)
scenes/Main.tscn         Arena + UI (Hud, Touch, Menu) katmanları
scripts/
  main.gd                Akış durum makinesi: MENÜ → MAÇ → SONUÇ, klavye + dokunma girişi
  data/equal_stats.gd    Tüm denge sabitleri (eşit güç)
  data/character_data.gd 6 karakter: isim, süper, bio, renkler
  model/fighter_state.gd Güreşçi durumu (x, y, hız, can, süper, cooldown, stun...)
  engine/game_engine.gd  Tüm mekanik: hareket, zıplama/çarpma, yumruk, süper, AI, KO, sinyaller
  engine/sound_manager.gd Sound autoload: sentez PCM sesler + SoundPool tarzı eşzamanlı çalma
  ui/draw_util.gd        Yuvarlak kutu, çizgi, gölgeli metin yardımcıları
  ui/fighter_art.gd      Vektör güreşçi çizimi (6 görünüm, pozlar, hasar ifadeleri)
  ui/arena_view.gd       Arena, seyirci, ring, güreşçiler, efektler, SUPER banner, K.O. damgası
  ui/hud.gd              Can barları, süper barı, RAUNT/VS göstergesi
  ui/touch_controls.gd   Dokunmatik kontroller (çoklu dokunuş + fare)
  ui/menu.gd             Başlık, nasıl oynanır, karakter seçimi, VS, sonuç
assets/fonts/            Bangers + Russo One (OFL lisanslı)
assets/icon_*.png        Uygulama ikonları (icon.svg'den üretilir)
tests/test_engine.gd     Headless motor testleri (151 kontrol)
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
- [ ] Release AAB: kendi keystore'unuz, `version/code` artışı, mağaza görselleri, gizlilik politikası
- [ ] Karakter adlarını/lakaplarını kurgusal isimlerle değiştirme (marka riski)
- [ ] İsteğe bağlı: müzik, birden fazla arena, 2 oyunculu mod, Türkçe dışı dil

## Lisans

Kod: proje sahibi. Fontlar: SIL Open Font License (`assets/fonts/` içindeki lisans dosyaları).
