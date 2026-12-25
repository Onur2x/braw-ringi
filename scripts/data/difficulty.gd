class_name Difficulty
extends RefCounted
## Kademeli rakip zorluğu.
##
## Altın kural (eşit güç) korunur: zorluk yalnızca AI'nin DAVRANIŞINI etkiler
## (tepki gecikmesi, vuruşlar arası bekleme, zıplama sıklığı, havada ÇARP tercihi).
## Hasar, can, hız, menzil ve cooldown her seviyede aynıdır.
##
## Seviye 0 (ilk maç) = NORMAL: rakip normal tempoda dövüşür.
## Her galibiyette seviye +1 artar (en fazla MAX_LEVEL); her yenilgide 1 azalır (en az 0).
## İlerleme `user://brawl_ring.cfg` içinde saklanır.

const MAX_LEVEL := 12
const SAVE_PATH := "user://brawl_ring.cfg"
const SAVE_SECTION := "progress"
const SAVE_KEY := "difficulty_level"

## Seviye 0: NORMAL — ne çok kolay ne çok zor.
## (tick = 1/60 saniye)
const BASE := {
	"attack_delay_min": 22,   # menzile yeni girince tepki gecikmesi
	"attack_delay_max": 38,
	"attack_pause_min": 26,   # her yumruktan sonra ek bekleme
	"attack_pause_max": 46,
	"super_pause_min": 16,    # süperden sonra ek bekleme
	"super_pause_max": 30,
	"jump_min": 140,          # ara sıra zıplama aralığı
	"jump_max": 260,
	"slam_chance": 0.32,      # zıplarken havada ÇARP'a dönüşme ihtimali
}

## En yüksek seviye (MAX_LEVEL): EFSANE — sıkı, hızlı ama hâlâ adil (hasar aynı).
const PEAK := {
	"attack_delay_min": 6,
	"attack_delay_max": 14,
	"attack_pause_min": 8,
	"attack_pause_max": 16,
	"super_pause_min": 4,
	"super_pause_max": 8,
	"jump_min": 75,
	"jump_max": 135,
	"slam_chance": 0.52,
}


## Seviyeye (0..MAX_LEVEL) karşılık gelen AI davranış parametreleri.
## İlk seviyelerde artış daha yavaş, sona doğru belirginleşir (yumuşak başlangıç).
static func profile(level: int) -> Dictionary:
	var lv: int = clampi(level, 0, MAX_LEVEL)
	var t: float = float(lv) / float(MAX_LEVEL)
	# Yavaş başlayan, hızlanan eğri: t^1.25
	var e: float = pow(t, 1.25)
	var out := {}
	for k in BASE.keys():
		var a: float = float(BASE[k])
		var b: float = float(PEAK[k])
		if k == "slam_chance":
			out[k] = lerpf(a, b, e)
		else:
			out[k] = maxi(1, int(round(lerpf(a, b, e))))
	return out


## Zorluk adı (Türkçe, büyük harf).
static func label(level: int) -> String:
	var lv: int = clampi(level, 0, MAX_LEVEL)
	if lv == 0:
		return "NORMAL"
	if lv <= 2:
		return "ORTA"
	if lv <= 5:
		return "ZOR"
	if lv <= 8:
		return "ÇOK ZOR"
	return "EFSANE"


## Bir maç sonucuna göre yeni seviye: galibiyet +1, yenilgi -1 (0..MAX_LEVEL aralığında).
static func next_level(current: int, won: bool) -> int:
	var lv: int = clampi(current, 0, MAX_LEVEL)
	return clampi(lv + 1, 0, MAX_LEVEL) if won else clampi(lv - 1, 0, MAX_LEVEL)


static func load_level() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return 0
	return clampi(int(cfg.get_value(SAVE_SECTION, SAVE_KEY, 0)), 0, MAX_LEVEL)


static func save_level(level: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value(SAVE_SECTION, SAVE_KEY, clampi(level, 0, MAX_LEVEL))
	cfg.save(SAVE_PATH)
