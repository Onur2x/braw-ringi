class_name FighterState
extends RefCounted
## Tek bir güreşçinin anlık durumu. İki taraf da aynı sınıfı ve aynı EqualStats
## değerlerini kullanır; karakterin yalnızca adı/rengi farklıdır.

var char_key: String = ""
var is_player: bool = false

var x: float = 0.0
var y: float = EqualStats.FLOOR_Y
var vx: float = 0.0
var vy: float = 0.0
var facing: int = 1

var hp: int = EqualStats.MAX_HP
var super_charge: int = 0

var is_grounded: bool = true
var is_slamming: bool = false
var is_super_active: bool = false

var attack_timer: int = 0       # vuruş animasyonu kilidi (punch/super)
var attack_cooldown: int = 0
var stun_timer: int = 0
var hit_flash: int = 0
var super_timer: int = 0
var move_dir: int = 0           # -1, 0, +1 (giriş/AI yönü)


func _init(key: String = "", player: bool = false, start_x: float = 0.0, start_y: float = EqualStats.FLOOR_Y, start_facing: int = 1) -> void:
	char_key = key
	is_player = player
	x = start_x
	y = start_y
	facing = start_facing


func is_alive() -> bool:
	return hp > 0


func super_ready() -> bool:
	return super_charge >= EqualStats.SUPER_MAX


## Sıra bekleyen (sersemlememiş) ve hayatta mı?
func can_act() -> bool:
	return hp > 0 and stun_timer <= 0


func is_punching() -> bool:
	return attack_timer > 0 and not is_super_active
