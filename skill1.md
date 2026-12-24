Brawl Ringi - Android (Kotlin & Jetpack Compose) Oyun Geliştirme Rehberi

Bu doküman, Brawl Ringi 2D arena güreş oyununu Android platformuna (Kotlin + Jetpack Compose) taşımak için gerekli tüm teknik kuralları, karakter verilerini ve oyun mekaniklerini içerir.

1. Oyun Konsepti ve Temel Kurallar

Tür: 2D Arena Dövüş / Güreş Oyunu (WWE Temalı).

Görsel Stil: Canlı, arcade tarzı (Brawl Stars enerjisi + blok/sevimli karakter tasarımı).

Platform & Teknoloji: Android (Kotlin, Jetpack Compose Canvas veya SurfaceView, Coroutines ile oyun döngüsü).

Altın Kural (Eşit Güç): Oyundaki tüm karakterler birebir aynı güce sahiptir. Maçlar tamamen oyuncu yeteneğine dayalıdır.

2. Eşit Güç Sabitleri (EQUAL_STATS)

Android tarafında bir object EqualStats içinde tanımlayacağın sabit değerler:

object EqualStats {
    const val MAX_HP = 100
    const val SPEED = 5.6f
    const val PUNCH_DAMAGE = 11
    const val SLAM_DAMAGE = 16      // Zıplayıp yere çarpma hasarı
    const val SUPER_DAMAGE = 28     // Özel saldırı hasarı
    const val SUPER_GAIN_PER_HIT = 25 // 4 başarılı vuruş = %100 Süper
    const val GRAVITY = 0.72f
    const val JUMP_FORCE = -15.5f
    const val FIGHTER_WIDTH = 64f
    const val FIGHTER_HEIGHT = 96f
}


3. Karakter Kadrosu ve Görsel Tasarım Özellikleri

Tüm karakterler gerçek isimleri ve kendilerine özgü görsel detaylarıyla (Canvas çizim katmanlarıyla) yer alır:

Karakter ID

Gerçek İsim

Süper Saldırı Adı

Görsel Detaylar (Kostüm, Saç, Aksesuar)

rhea

Rhea Ripley

RIPTIDE!

Kısa dikenli siyah saç, koyu göz makyajı, siyah deri ceket, mor detay ve zincirli kemer.

iosky

Iyo Sky

MOONSAULT!

Siyah + parlak camgöbeği/mavi tutamlı saç, kırmızı/siyah/altın yelek ve pelerin.

cena

John Cena

ATTITUDE ADJ.!

Parlak yeşil şapka ve tişört (sarı amblemli), mavi kot şort, yeşil-beyaz spor ayakkabı.

undertaker

Undertaker

TOMBSTONE!

Geniş kenarlı siyah şapka, uzun siyah pardösü, mor kravat/şerit ve mor eldivenler.

rey

Rey Mysterio

619!

Mavi/kırmızı/altın desenli Lucha Libre maskesi, altın kemer, bol kırmızı/siyah pantolon.

dominik

Dominik Mysterio

FROG SPLASH!

Mullet saç stili, mor bandana, ince bıyık, koyu mor Judgment Day yeleği.

4. Veri Modeli (Kotlin Data Class)

Oyun içi karakter ve dövüşçü durumunu tutmak için kullanabileceğin temel modeller:

enum class CharacterKey(val displayName: String, val superName: String) {
    RHEA("Rhea Ripley", "RIPTIDE!"),
    IOSKY("Iyo Sky", "MOONSAULT!"),
    CENA("John Cena", "ATTITUDE ADJ.!"),
    UNDERTAKER("Undertaker", "TOMBSTONE!"),
    REY("Rey Mysterio", "619!"),
    DOMINIK("Dominik Mysterio", "FROG SPLASH!")
}

data class FighterState(
    val charKey: CharacterKey,
    val isPlayer: Boolean,
    var x: Float,
    var y: Float,
    var vx: Float = 0f,
    var vy: Float = 0f,
    var facing: Int = 1, // 1 = sağa, -1 = sola
    var hp: Int = EqualStats.MAX_HP,
    var superCharge: Int = 0, // 0..100
    var isGrounded: Boolean = true,
    var isSlamming: Boolean = false,
    var attackTimer: Int = 0,
    var attackCooldown: Int = 0,
    var stunTimer: Int = 0,
    var hitFlash: Int = 0,
    var isSuperActive: Boolean = false,
    var superTimer: Int = 0
)


5. Oyun Mekaniği ve Kontroller

Android ekranı yatay (Landscape) modda kilitlenmelidir.

Ekran Üstü Kontroller (Touch UI)

Sol Alt: ◀ (Sola Git) ve ▶ (Sağa Git) basılı tutulabilir yön butonları.

Sağ Alt:

Yumruk Butonu: Rakip menzildeyse 11 hasar verir, +25 Süper doldurur.

Zıpla / Çarpma Butonu: Yerdeyken zıplar (JUMP_FORCE). Havadayken tekrar basılırsa hızla yere iner (slamming = true) ve yakınındaki rakibe 16 hasar + ekran sarsıntısı uygular.

SÜPER! Butonu: superCharge == 100 olduğunda parlar ve aktif olur. Basıldığında 28 hasar verir ve karakterin kendi özel saldırı adını ekranda patlatır.

Yapay Zeka (Rakip AI) Mantığı

Rakip ile oyuncu arasındaki mesafe > 105f ise oyuncuya doğru yürür.

Ara sıra zıplayarak aksiyon katar.

Menzile girdiğinde attackCooldown uygunsa yumruk atar.

6. Önerilen Android Proje Mimarisi

app/src/main/java/com/brawlringi/
├── model/
│   ├── CharacterKey.kt
│   ├── EqualStats.kt
│   └── FighterState.kt
├── engine/
│   ├── GameEngine.kt        // Fizik, yerçekimi, çarpışma, AI ve 60 FPS döngü
│   └── SoundManager.kt      // SoundPool ile zil, yumruk, zıplama ve tezahürat sesleri
├── ui/
│   ├── MenuScreen.kt        // 6 karakterli portre seçim ekranı (Ben vs Rakip/Rastgele)
│   ├── ArenaScreen.kt       // Jetpack Compose Canvas ile ring, seyirci ve karakter çizimi
│   ├── HudOverlay.kt        // Can barları, Süper barı ve Raunt/VS göstergesi
│   ├── TouchControls.kt     // Alt kontrol butonları
│   └── GameOverOverlay.kt   // Kazanma / Kaybetme ve Rövanş ekranı
└── MainActivity.kt


7. Geliştirme Adımları (Yol Haritası)

Aşama 1: AndroidManifest.xml içinde ekran yönünü landscape olarak ayarla ve tam ekran (immersive) modunu aç.

Aşama 2: EqualStats, CharacterKey ve FighterState sınıflarını oluştur.

Aşama 3: ArenaScreen.kt içinde Jetpack Compose Canvas ile ring zeminini, ipleri ve basit karakter kutularını çiz.

Aşama 4: GameEngine.kt içinde LaunchedEffect / withFrameNanos kullanarak 60 FPS oyun döngüsünü ve yerçekimini bağla.

Aşama 5: Her 6 WWE yıldızının saç, şapka, maske ve kostüm çizimlerini Canvas fonksiyonlarına ekle.

Aşama 6: SoundPool ile ring zili ve vuruş ses efektlerini entegre et.