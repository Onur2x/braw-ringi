class_name GameEngine
extends RefCounted
## Saf oyun mantığı: Godot düğümü/çizimi yoktur, bu yüzden headless test edilebilir.
## Sabit 60 Hz adımla ilerler; tüm mesafe/hasar/zamanlama EqualStats'tan gelir.
##
## Giriş sözlüğü: {"move": -1|0|1, "jump": bool, "punch": bool, "super": bool}
## "punch"/"jump"/"super" kenar tetiklemelidir (basıldığı tick'te true).

signal jumped(fighter: FighterState)
signal slam_started(fighter: FighterState)
signal slammed(fighter: FighterState, target_hit: bool)
signal punch_thrown(fighter: FighterState, target_hit: bool)
signal super_activated(fighter: FighterState, target_hit: bool)
signal ko(loser: FighterState, winner: FighterState)
signal shake_requested(strength: float)

var player: FighterState
var opponent: FighterState
var active: bool = false
var tick_count: int = 0
var rng := RandomNumberGenerator.new()

var _ai_jump_timer: int = 90
var _ai_slam_countdown: int = -1
var _ai_pause: int = 0          # AI'nin sonraki saldirisina kalan tick
var _ai_in_range: bool = false  # AI gecen tick menzil icinde miydi

## Kademeli zorluk: seviye 0 = NORMAL (ilk mac), MAX_LEVEL = EFSANE.
## Yalnizca AI davranis parametrelerini degistirir (hasar/can/hiz esit kalir).
var difficulty_level: int = 0
var _ai_profile: Dictionary = {}


# ---------------------------------------------------------------- kurulum

func setup(player_key: String, opponent_key: String, rng_seed: int = 0, difficulty: int = 0) -> void:
	if rng_seed != 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	player = FighterState.new(player_key, true, 430.0, EqualStats.FLOOR_Y, 1)
	opponent = FighterState.new(opponent_key, false, 850.0, EqualStats.FLOOR_Y, -1)
	active = true
	tick_count = 0
	difficulty_level = clampi(difficulty, 0, Difficulty.MAX_LEVEL)
	_ai_profile = Difficulty.profile(difficulty_level)
	_ai_jump_timer = rng.randi_range(maxi(30, int(_ai_profile["jump_min"]) / 2), maxi(45, int(_ai_profile["jump_max"]) / 2))
	_ai_slam_countdown = -1
	_ai_pause = 0
	_ai_in_range = false


# ---------------------------------------------------------------- ana adım

func step(input: Dictionary = {}) -> void:
	if player == null or opponent == null:
		return
	tick_count += 1

	# 1) Girişler (oyuncu ve AI aynı eylem fonksiyonlarını kullanır)
	if active:
		_apply_input(player, input)
		if active:
			_apply_ai()

	# 2) Fizik + zamanlayıcılar
	_advance_fighter(player, opponent)
	_advance_fighter(opponent, player)

	# 3) Gövdeler birbirinin içinden geçmesin
	_separate()


func _process_input_edges(input: Dictionary) -> Dictionary:
	return {
		"move": clampi(int(input.get("move", 0)), -1, 1),
		"jump": bool(input.get("jump", false)),
		"punch": bool(input.get("punch", false)),
		"super": bool(input.get("super", false)),
	}


func _apply_input(f: FighterState, raw_input: Dictionary) -> void:
	var input := _process_input_edges(raw_input)
	if not f.can_act():
		f.move_dir = 0
		return

	# Yürüme / yön. Vuruş animasyonu sırasında yerinde durur.
	if f.attack_timer > 0:
		f.move_dir = 0
	else:
		f.move_dir = int(input["move"])
		if f.move_dir != 0:
			f.facing = f.move_dir

	# Aynı tick'te tek eylem: SÜPER > YUMRUK > ZIPLA
	if input["super"]:
		_try_super(f, opponent)
	elif input["punch"]:
		_try_punch(f, opponent)
	elif input["jump"]:
		_try_jump(f)
	if not active:
		player.move_dir = 0
		opponent.move_dir = 0


func _apply_ai() -> void:
	var ai := opponent
	var target := player
	if ai == null or target == null or not ai.is_alive():
		return
	if not ai.can_act():
		ai.move_dir = 0
		return

	if _ai_pause > 0:
		_ai_pause -= 1

	var dx := target.x - ai.x
	var dist := absf(dx)
	var toward := 1 if dx >= 0.0 else -1

	# --- Nefes payi: menzile yeni girince bir sure bekler (hemen vurmaz) ---
	if dist > EqualStats.AI_ATTACK_RANGE:
		_ai_in_range = false
	elif not _ai_in_range:
		_ai_in_range = true
		_ai_pause = maxi(_ai_pause, rng.randi_range(int(_ai_profile["attack_delay_min"]), int(_ai_profile["attack_delay_max"])))

	# Yürürken ve dururken rakibe dönük kal.
	if ai.attack_timer <= 0:
		ai.facing = toward

	# --- Ara sıra zıplama (bazı zıplamalar havada ÇARP'a dönüşür) ---
	_ai_jump_timer -= 1
	if _ai_slam_countdown > 0 and ai.is_grounded:
		_ai_slam_countdown = -1
	if ai.is_grounded and ai.attack_timer <= 0 and ai.stun_timer <= 0 \
			and _ai_jump_timer <= 0 and dist <= EqualStats.AI_MAX_DISTANCE_FOR_JUMP:
		_ai_jump_timer = rng.randi_range(int(_ai_profile["jump_min"]), int(_ai_profile["jump_max"]))
		var will_slam := rng.randf() < float(_ai_profile["slam_chance"])
		if _try_jump(ai) and will_slam:
			_ai_slam_countdown = rng.randi_range(EqualStats.AI_SLAM_DELAY_MIN, EqualStats.AI_SLAM_DELAY_MAX)
	elif not ai.is_grounded and _ai_slam_countdown > 0:
		_ai_slam_countdown -= 1
		if _ai_slam_countdown == 0:
			_ai_slam_countdown = -1
			if not ai.is_slamming and not ai.is_grounded and dist <= EqualStats.AI_SLAM_DROP_DISTANCE:
				_try_jump(ai)  # havada ikinci basış = hızlı çarpma
	if not active:
		return

	# --- Hareket: menzil dışındaysa rakibe yürü ---
	if ai.attack_timer > 0 or ai.stun_timer > 0:
		ai.move_dir = 0
	elif dist > EqualStats.AI_ATTACK_RANGE:
		ai.move_dir = toward
	elif dist < EqualStats.AI_RETREAT_RANGE:
		ai.move_dir = -toward
	else:
		ai.move_dir = 0

	# --- Saldırı: menzilde ve bekleme (cooldown + nefes payi) bittiyse ---
	if ai.stun_timer <= 0 and ai.attack_timer <= 0 and ai.attack_cooldown <= 0 \
			and _ai_pause <= 0 and _in_strike_range(ai, target):
		if ai.super_ready():
			_try_super(ai, target)
			_ai_pause = rng.randi_range(int(_ai_profile["super_pause_min"]), int(_ai_profile["super_pause_max"]))
		else:
			_try_punch(ai, target)
			_ai_pause = rng.randi_range(int(_ai_profile["attack_pause_min"]), int(_ai_profile["attack_pause_max"]))
	if not active:
		player.move_dir = 0
		opponent.move_dir = 0


# ---------------------------------------------------------------- eylemler

func _in_strike_range(attacker: FighterState, target: FighterState) -> bool:
	return absf(target.x - attacker.x) <= EqualStats.PUNCH_RANGE \
		and absf(target.y - attacker.y) <= EqualStats.PUNCH_VERTICAL_RANGE


func _try_punch(attacker: FighterState, target: FighterState) -> bool:
	if not active or attacker == null or target == null:
		return false
	if not attacker.can_act() or attacker.attack_timer > 0 or attacker.attack_cooldown > 0:
		return false

	attacker.attack_timer = EqualStats.PUNCH_LOCK_TICKS
	attacker.attack_cooldown = EqualStats.PUNCH_COOLDOWN_TICKS
	attacker.move_dir = 0

	var hit := target.is_alive() and _in_strike_range(attacker, target)
	if hit:
		var dir := _direction_to(attacker, target)
		attacker.facing = dir
		_deal_damage(attacker, target, EqualStats.PUNCH_DAMAGE, dir * EqualStats.PUNCH_KNOCKBACK,
			0.0, EqualStats.PUNCH_STUN_TICKS, EqualStats.PUNCH_SHAKE)
		attacker.super_charge = EqualStats.add_super(attacker.super_charge, EqualStats.SUPER_GAIN_PER_HIT)
		punch_thrown.emit(attacker, true)
		_check_ko()
	else:
		punch_thrown.emit(attacker, false)
	return true


func _try_super(attacker: FighterState, target: FighterState) -> bool:
	if not active or attacker == null or target == null:
		return false
	if not attacker.can_act() or attacker.attack_timer > 0 or attacker.attack_cooldown > 0:
		return false
	if not attacker.super_ready():
		return false

	# Bar her durumda boşalır; ıskalarsa boşa gider.
	attacker.super_charge = 0
	attacker.is_super_active = true
	attacker.super_timer = EqualStats.SUPER_ANIM_TICKS
	attacker.move_dir = 0

	var hit := target.is_alive() and _in_strike_range(attacker, target)
	if hit:
		var dir := _direction_to(attacker, target)
		attacker.facing = dir
		attacker.attack_timer = EqualStats.SUPER_LOCK_TICKS
		attacker.attack_cooldown = EqualStats.SUPER_COOLDOWN_TICKS
		_deal_damage(attacker, target, EqualStats.SUPER_DAMAGE, dir * EqualStats.SUPER_KNOCKBACK,
			EqualStats.SUPER_LAUNCH_VY, EqualStats.SUPER_STUN_TICKS, EqualStats.SUPER_SHAKE)
		super_activated.emit(attacker, true)
		_check_ko()
	else:
		attacker.attack_timer = 12
		attacker.attack_cooldown = 24
		super_activated.emit(attacker, false)
	return true


func _try_jump(f: FighterState) -> bool:
	if not active or f == null:
		return false
	if not f.can_act() or f.attack_timer > 0:
		return false

	if f.is_grounded:
		# Yerdeyken: ZIPLA
		f.vy = EqualStats.JUMP_FORCE
		f.is_grounded = false
		f.is_slamming = false
		f.move_dir = 0 if not f.is_player else f.move_dir
		jumped.emit(f)
		return true
	if not f.is_slamming:
		# Havadayken ikinci basış: ÇARP
		f.is_slamming = true
		f.vy = maxf(f.vy, 0.0)
		f.vy = EqualStats.SLAM_SPEED
		f.vx *= 0.4
		f.move_dir = 0
		slam_started.emit(f)
		return true
	return false


func _direction_to(attacker: FighterState, target: FighterState) -> int:
	if target.x > attacker.x:
		return 1
	if target.x < attacker.x:
		return -1
	return attacker.facing


func _deal_damage(attacker: FighterState, target: FighterState, damage: int, knockback_vx: float,
		launch_vy: float, stun_ticks: int, shake: float) -> void:
	target.hp = maxi(0, target.hp - damage)
	target.stun_timer = maxi(target.stun_timer, stun_ticks)
	target.hit_flash = 9
	target.attack_timer = 0
	target.is_slamming = false
	target.move_dir = 0
	target.vx = knockback_vx
	if launch_vy < 0.0:
		target.vy = launch_vy
		target.is_grounded = false
	if shake > 0.0:
		shake_requested.emit(shake)


func _check_ko() -> void:
	if not active:
		return
	if not opponent.is_alive():
		active = false
		player.move_dir = 0
		opponent.move_dir = 0
		ko.emit(opponent, player)
	elif not player.is_alive():
		active = false
		player.move_dir = 0
		opponent.move_dir = 0
		ko.emit(player, opponent)


# ---------------------------------------------------------------- fizik

func _advance_fighter(f: FighterState, other: FighterState) -> void:
	# Zamanlayıcılar
	if f.attack_timer > 0:
		f.attack_timer -= 1
	if f.attack_cooldown > 0:
		f.attack_cooldown -= 1
	if f.stun_timer > 0:
		f.stun_timer -= 1
	if f.hit_flash > 0:
		f.hit_flash -= 1
	if f.super_timer > 0:
		f.super_timer -= 1
		if f.super_timer == 0:
			f.is_super_active = false

	# Yatay hız
	if f.stun_timer > 0:
		f.vx *= 0.86
	elif f.attack_timer > 0:
		f.vx = 0.0
	elif f.is_alive():
		var air_factor := 1.0 if f.is_grounded else 0.8
		f.vx = float(f.move_dir) * EqualStats.SPEED * air_factor
	else:
		f.vx = 0.0

	f.x += f.vx
	if f.x < EqualStats.RING_LEFT:
		f.x = EqualStats.RING_LEFT
		f.vx = 0.0
	elif f.x > EqualStats.RING_RIGHT:
		f.x = EqualStats.RING_RIGHT
		f.vx = 0.0

	# Dikey hareket
	if not f.is_grounded:
		f.vy += EqualStats.GRAVITY
		if f.is_slamming:
			f.vy = maxf(f.vy, EqualStats.SLAM_SPEED)
		f.vy = minf(f.vy, EqualStats.MAX_FALL_SPEED)
		f.y += f.vy
		if f.y >= EqualStats.FLOOR_Y:
			f.y = EqualStats.FLOOR_Y
			f.vy = 0.0
			f.is_grounded = true
			if f.is_slamming:
				f.is_slamming = false
				_resolve_slam(f, other)
	else:
		f.y = EqualStats.FLOOR_Y
		f.vy = 0.0


func _resolve_slam(slammer: FighterState, other: FighterState) -> void:
	var hit := false
	if other.is_alive():
		hit = absf(other.x - slammer.x) <= EqualStats.SLAM_RADIUS \
			and absf(other.y - slammer.y) <= EqualStats.SLAM_VERTICAL_RANGE
	if hit:
		var dir := _direction_to(slammer, other)
		slammer.facing = dir
		_deal_damage(slammer, other, EqualStats.SLAM_DAMAGE, dir * EqualStats.SLAM_KNOCKBACK,
			0.0, EqualStats.SLAM_STUN_TICKS, EqualStats.SLAM_SHAKE)
		_check_ko()
	else:
		shake_requested.emit(EqualStats.SLAM_MISS_SHAKE)
	# Çarpma sonrası kısa toparlanma (herkes için aynı).
	slammer.attack_timer = maxi(slammer.attack_timer, EqualStats.SLAM_MISS_LOCK_TICKS)
	slammer.attack_cooldown = maxi(slammer.attack_cooldown, EqualStats.SLAM_MISS_COOLDOWN_TICKS)
	slammer.move_dir = 0
	slammed.emit(slammer, hit)


func _separate() -> void:
	if not player.is_alive() or not opponent.is_alive():
		return
	if absf(player.y - opponent.y) > 40.0:
		return
	var dx := opponent.x - player.x
	var overlap := EqualStats.MIN_SEPARATION - absf(dx)
	if overlap <= 0.0:
		return
	var dir := 1.0 if dx >= 0.0 else -1.0
	# Yürüyerek oluşan iç içe geçme (<= 12 px) aynı tick'te tamamen çözülür;
	# havadan üst üste inme gibi büyük çakışmalar ise yumuşakça (3 px/tick) açılır.
	var full := overlap <= 12.0
	var push := overlap * 0.5 if full else minf(3.0, overlap * 0.5)
	player.x = clampf(player.x - dir * push, EqualStats.RING_LEFT, EqualStats.RING_RIGHT)
	opponent.x = clampf(opponent.x + dir * push, EqualStats.RING_LEFT, EqualStats.RING_RIGHT)
	if not full:
		return
	# Biri halata dayandıysa kalan ayrılmayı duvarda olmayan taraf tamamlar.
	var dx2 := opponent.x - player.x
	var rest := EqualStats.MIN_SEPARATION - absf(dx2)
	if rest <= 0.001:
		return
	var dir2 := 1.0 if dx2 >= 0.0 else -1.0
	opponent.x = clampf(opponent.x + dir2 * rest, EqualStats.RING_LEFT, EqualStats.RING_RIGHT)
	var rest2 := EqualStats.MIN_SEPARATION - absf(opponent.x - player.x)
	if rest2 > 0.001:
		player.x = clampf(player.x - dir2 * rest2, EqualStats.RING_LEFT, EqualStats.RING_RIGHT)
