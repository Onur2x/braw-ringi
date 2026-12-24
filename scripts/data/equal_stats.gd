class_name EqualStats
extends RefCounted
## Brawl Ringi'nin ALTIN KURALI: her karakter birebir ayni gucdedir.
## Dengelenebilir her sayi burada durur; karaktere ozel stat yoktur.

# --- Tasarim dokumanindaki (skill1.md) cekirdek degerler ---
const MAX_HP := 100
const SPEED := 5.6            # px / tick (60 Hz)
const PUNCH_DAMAGE := 11
const SLAM_DAMAGE := 16
const SUPER_DAMAGE := 28
const SUPER_GAIN_PER_HIT := 25
const GRAVITY := 0.72
const JUMP_FORCE := -15.5
const FIGHTER_WIDTH := 64.0
const FIGHTER_HEIGHT := 96.0

# --- Herkes icin ayni olan oyun hissi sabitleri ---
const TICKS_PER_SECOND := 60
const SUPER_MAX := 100

# Yumruk ve super ayni menzili paylasir (skill1.md: "yaklasik 105 px").
const PUNCH_RANGE := 105.0
const PUNCH_VERTICAL_RANGE := 110.0
const MIN_SEPARATION := 46.0

# Havadayken tekrar basinca yere carpma.
const SLAM_RADIUS := 118.0
const SLAM_VERTICAL_RANGE := 140.0
const SLAM_SPEED := 26.0
const MAX_FALL_SPEED := 28.0

# Zamanlamalar (tick = 1/60 s).
const PUNCH_LOCK_TICKS := 10
const PUNCH_COOLDOWN_TICKS := 20
const SUPER_LOCK_TICKS := 18
const SUPER_COOLDOWN_TICKS := 34
const SUPER_ANIM_TICKS := 30
const SLAM_MISS_LOCK_TICKS := 6
const SLAM_MISS_COOLDOWN_TICKS := 10

# Donme (knockback) ve sersemleme.
const PUNCH_STUN_TICKS := 14
const PUNCH_KNOCKBACK := 5.0
const PUNCH_SHAKE := 6.0
const SLAM_STUN_TICKS := 22
const SLAM_KNOCKBACK := 6.5
const SLAM_SHAKE := 14.0
const SLAM_MISS_SHAKE := 6.0
const SUPER_STUN_TICKS := 36
const SUPER_KNOCKBACK := 12.0
const SUPER_LAUNCH_VY := -7.5
const SUPER_SHAKE := 20.0

# Ring sinirlari (tasarim uzayi: 1280 x 720).
const RING_LEFT := 196.0
const RING_RIGHT := 1084.0
const FLOOR_Y := 560.0

# AI (oyuncuyla ayni kurallara tabidir, sadece giris uretir).
# Zorluk: rakip menzile girince hemen saldirmaz (tepki gecikmesi) ve her
# saldiridan sonra kisa bir nefes payi verir; boylece oyuncu ayni hasarla
# ama daha seyrek vuran bir rakibe karsi oynar (istatistikler esit kalir).
const AI_ATTACK_RANGE := PUNCH_RANGE
const AI_RETREAT_RANGE := MIN_SEPARATION + 2.0
const AI_JUMP_MIN_TICKS := 170
const AI_JUMP_MAX_TICKS := 320
const AI_SLAM_CHANCE := 0.28
const AI_SLAM_DELAY_MIN := 7
const AI_SLAM_DELAY_MAX := 12
const AI_MAX_DISTANCE_FOR_JUMP := 430.0
const AI_SLAM_DROP_DISTANCE := 90.0
const AI_ATTACK_DELAY_MIN := 28      # menzile ilk giriste bekleme (tick)
const AI_ATTACK_DELAY_MAX := 52
const AI_ATTACK_PAUSE_MIN := 38      # her yumruktan sonra ek bekleme
const AI_ATTACK_PAUSE_MAX := 68
const AI_SUPER_PAUSE_MIN := 20       # superden sonra ek bekleme
const AI_SUPER_PAUSE_MAX := 40


## 100 doldugunda geri kalan hasar tasmaz; bar 0'dan baslar.
static func add_super(charge: int, amount: int = SUPER_GAIN_PER_HIT) -> int:
	return mini(SUPER_MAX, charge + amount)


static func clamp_hp(hp: int) -> int:
	return clampi(hp, 0, MAX_HP)
