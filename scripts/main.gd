extends Node2D
## Brawl Ringi ana sahne yöneticisi.
## Menü -> karakter seçimi -> VS -> maç (sabit 60 Hz motor) -> KO -> sonuç -> rövanş.
## Hem klavye/fare (PC) hem çoklu dokunuş (Android) aynı motor fonksiyonlarını besler.

enum State { MENU, PLAYING, FINISHED }

const RESULT_DELAY := 1.9

@onready var arena: ArenaView = $Arena
@onready var hud: Hud = $UI/Hud
@onready var touch: TouchControls = $UI/Touch
@onready var menu: MenuScreen = $UI/Menu

var engine: GameEngine
var state: State = State.MENU
var finish_timer: float = 0.0
var player_won: bool = false
var _pending: Dictionary = {"jump": false, "punch": false, "super": false}
## Geçiş reklamı ekrandayken true: KO animasyonu bitti ama sonuç ekranı reklam kapanınca açılacak.
var _waiting_ad: bool = false
## Kademeli zorluk: sıradaki maçın seviyesi (0 = NORMAL). Galibiyette artar, yenilgide bir azalır.
var difficulty_level: int = 0
## Maç sonunda kazanılan altın / ödüllü reklamla ikiye katlandı mı?
var _last_reward: int = 0
var _reward_doubled: bool = false


func _ready() -> void:
	arena.engine = null
	hud.show_hud = false
	touch.set_enabled(false)
	menu.play_requested.connect(_on_play_requested)
	menu.rematch_requested.connect(_on_rematch_requested)
	touch.punch_pressed.connect(_on_touch_punch)
	touch.jump_pressed.connect(_on_touch_jump)
	touch.super_pressed.connect(_on_touch_super)
	Ads.ad_closed.connect(_on_ad_closed)
	Ads.rewarded_earned.connect(_on_rewarded_earned)
	Ads.rewarded_closed.connect(_on_rewarded_closed)
	Ads.rewarded_ready.connect(_on_rewarded_ready)
	menu.double_coins_requested.connect(_on_double_coins_requested)
	if Sound.has_method("set_crowd"):
		Sound.set_crowd(true)
	difficulty_level = Difficulty.load_level()
	menu.show_title()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android geri tuşu: maçtaysa menüye dön, menüdeysek oyundan çık.
		# Reklam açıkken geri tuşu reklamı kapatır; oyunu durdurmamalıyız.
		if _waiting_ad or Ads.is_rewarded_showing():
			return
		if state != State.MENU:
			abandon_to_menu()
		else:
			get_tree().quit()


# ---------------------------------------------------------------- akış

func _new_engine(player_key: String, opponent_key: String) -> GameEngine:
	var e := GameEngine.new()
	e.setup(player_key, opponent_key, 0, difficulty_level)
	e.jumped.connect(_on_jumped)
	e.slam_started.connect(_on_slam_started)
	e.slammed.connect(_on_slammed)
	e.punch_thrown.connect(_on_punch_thrown)
	e.super_activated.connect(_on_super_activated)
	e.ko.connect(_on_ko)
	e.shake_requested.connect(_on_shake_requested)
	return e


func start_match(player_key: String, opponent_key: String) -> void:
	engine = _new_engine(player_key, opponent_key)
	arena.engine = engine
	arena.begin_match()
	hud.bind(engine)
	hud.show_hud = true
	touch.engine = engine
	touch.set_enabled(true)
	menu.show_hidden()
	_pending = {"jump": false, "punch": false, "super": false}
	finish_timer = 0.0
	_waiting_ad = false
	_last_reward = 0
	_reward_doubled = false
	state = State.PLAYING
	Sound.play("bell", 0.0, 1.0)
	if Sound.has_method("set_crowd"):
		Sound.set_crowd(true)


func _on_play_requested(player_key: String, opponent_key: String) -> void:
	start_match(player_key, opponent_key)


func _on_rematch_requested(player_key: String, opponent_key: String) -> void:
	start_match(player_key, opponent_key)


func abandon_to_menu() -> void:
	if _waiting_ad or Ads.is_rewarded_showing():
		return
	state = State.MENU
	hud.show_hud = false
	touch.set_enabled(false)
	engine = null
	arena.engine = null
	arena.begin_match()
	menu.show_select(menu.selected_key)


func _exit_tree() -> void:
	if Sound.has_method("set_crowd"):
		Sound.set_crowd(false)


# ---------------------------------------------------------------- giriş (klavye + dokunma)

func _unhandled_input(event: InputEvent) -> void:
	# Ödüllü reklam ekrandayken oyun girdisi alınmasın (Enter rövanşı başlatmasın).
	if Ads.is_rewarded_showing():
		return
	if event is InputEventKey and event.pressed:
		var key_event := event as InputEventKey
		if key_event.echo:
			return
		var key := key_event.keycode
		var confirm := key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE
		if state == State.MENU:
			if confirm:
				menu.keyboard_confirm()
			elif key == KEY_ESCAPE:
				menu.keyboard_back()
			return
		if state == State.PLAYING or state == State.FINISHED:
			if key == KEY_ESCAPE and not _waiting_ad and not Ads.is_rewarded_showing():
				abandon_to_menu()
			return


func _keyboard_move() -> int:
	var left := Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var right := Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	return (1 if right else 0) - (1 if left else 0)


func _read_input() -> Dictionary:
	var move := _keyboard_move()
	if move == 0:
		move = touch.move_dir
	var inp := {
		"move": move,
		"jump": bool(_pending["jump"]),
		"punch": bool(_pending["punch"]),
		"super": bool(_pending["super"]),
	}
	_pending = {"jump": false, "punch": false, "super": false}
	return inp


func _input(event: InputEvent) -> void:
	# Kenar tetiklemeli eylemler: dokunmatik düğmelerden ve klavyeden bayrağa yazılır,
	# fizik adımında bir kez tüketilir (kare hızından bağımsız, kaybolmaz).
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = (event as InputEventKey).keycode
		if state == State.PLAYING:
			if k == KEY_J:
				_pending["punch"] = true
			elif k == KEY_W or k == KEY_UP or k == KEY_SPACE:
				_pending["jump"] = true
			elif k == KEY_K or k == KEY_L or k == KEY_SHIFT:
				_pending["super"] = true


func _on_touch_punch() -> void:
	if state == State.PLAYING:
		_pending["punch"] = true


func _on_touch_jump() -> void:
	if state == State.PLAYING:
		_pending["jump"] = true


func _on_touch_super() -> void:
	if state == State.PLAYING:
		_pending["super"] = true


# ---------------------------------------------------------------- döngü

func _physics_process(_delta: float) -> void:
	if state != State.PLAYING or engine == null:
		return
	var inp := _read_input()
	engine.step(inp)


func _process(delta: float) -> void:
	if arena != null:
		arena.engine = engine
		arena.update(delta)
	if state == State.PLAYING or state == State.FINISHED:
		hud.update(delta)
		touch.update(delta)
		if state == State.FINISHED:
			finish_timer += delta
			if finish_timer >= RESULT_DELAY and not _waiting_ad and engine != null and menu.screen == MenuScreen.Screen.HIDDEN:
				hud.show_hud = false
				touch.set_enabled(false)
				# Geçiş reklamı (varsa): sonuç ekranı reklam kapanınca açılır.
				# PC'de / reklam hazır değilse Ads.show_after_match() false döner, akış eskisi gibi anındadır.
				_waiting_ad = true
				if not Ads.show_after_match():
					_waiting_ad = false
					_open_result()
	if state == State.MENU:
		menu.update(delta)


## KO sonrası sonuç ekranını açar (reklam gösterildiyse kapanınca çağrılır).
func _open_result() -> void:
	if engine == null or menu == null:
		return
	menu.show_result(
		player_won, engine.player.char_key, engine.opponent.char_key, difficulty_level,
		_last_reward, _reward_doubled, Ads.is_rewarded_ready()
	)
	# Sonuç ekranı artık menü akışının parçası (Enter = rövanş, Esc = geri).
	state = State.MENU


func _on_ad_closed(_shown: bool) -> void:
	if state == State.FINISHED and _waiting_ad:
		_waiting_ad = false
		_open_result()


## Sonuç ekranındaki "2X ALTIN İZLE" düğmesi.
func _on_double_coins_requested() -> void:
	if state != State.MENU or _last_reward <= 0 or _reward_doubled:
		return
	if Ads.show_rewarded():
		menu.result_ad_waiting = true
		menu.queue_redraw()


func _on_rewarded_earned() -> void:
	# Ödülü yalnızca bir kez ve yalnızca kazanılmış altın varsa ekle.
	if _last_reward <= 0 or _reward_doubled:
		return
	Shop.add_coins(_last_reward)
	_reward_doubled = true
	menu.mark_reward_doubled(_last_reward)


func _on_rewarded_ready() -> void:
	# Reklam sonradan yüklendiyse sonuç ekranındaki "2X ALTIN" düğmesi hemen belirsin.
	if state != State.MENU or menu == null or menu.screen != MenuScreen.Screen.RESULT:
		return
	if not _reward_doubled:
		menu.result_ad_ready = true
		menu.queue_redraw()


func _on_rewarded_closed() -> void:
	menu.result_ad_waiting = false
	menu.result_ad_ready = Ads.is_rewarded_ready()
	menu.queue_redraw()


# ---------------------------------------------------------------- motor sinyalleri -> görsel + ses

func _on_jumped(f: FighterState) -> void:
	arena.on_jump(f)
	Sound.play("jump", 0.0, 1.1 if f.is_player else 0.95)


func _on_slam_started(f: FighterState) -> void:
	arena.on_slam_start(f)
	Sound.play("whoosh", 2.0, 0.8)


func _on_slammed(f: FighterState, hit: bool) -> void:
	arena.on_slam_land(f, hit)
	if hit:
		Sound.play("slam", 0.0, 1.0)
	else:
		Sound.play("slam", -5.0, 1.3)


func _on_punch_thrown(f: FighterState, hit: bool) -> void:
	arena.on_punch(f, hit)
	if hit:
		Sound.play("punch", 0.0, 1.0 if f.is_player else 0.92)
	else:
		Sound.play("whoosh", 0.0, 1.15)


func _on_super_activated(f: FighterState, hit: bool) -> void:
	arena.on_super_activated(f, hit)
	Sound.play("super", 0.0, 1.0)
	if hit:
		Sound.play("slam", -3.0, 0.85)


func _on_ko(loser: FighterState, winner: FighterState) -> void:
	arena.on_ko(winner, loser)
	player_won = winner == engine.player
	# Altın: galibiyette 50 + seviye x 8, yenilgide 15 (market yalnızca kozmetik).
	_last_reward = Shop.reward_for(player_won, difficulty_level)
	_reward_doubled = false
	Shop.add_coins(_last_reward)
	# Kademeli zorluk: galibiyet +1 seviye, yenilgi -1 seviye; kaydedilir.
	difficulty_level = Difficulty.next_level(difficulty_level, player_won)
	Difficulty.save_level(difficulty_level)
	state = State.FINISHED
	finish_timer = 0.0
	touch.set_enabled(false)
	Sound.play("ko", 0.0, 1.0)
	Sound.play("cheer", 2.0, 1.0)
	if Sound.has_method("set_crowd"):
		Sound.set_crowd(true)


func _on_shake_requested(strength: float) -> void:
	arena.add_shake(strength)
