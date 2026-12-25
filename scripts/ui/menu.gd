class_name MenuScreen
extends Control
## Menü / karakter seçimi / VS ekranı / maç sonucu ekranı — hepsi tek çizim katmanı.
## Ekranlar: TITLE -> SELECT -> VS -> (oyun) -> RESULT

signal play_requested(player_key: String, opponent_key: String)
signal rematch_requested(player_key: String, opponent_key: String)
## Sonuç ekranındaki "2X ALTIN İZLE" düğmesi (Main ödüllü reklamı gösterir).
signal double_coins_requested()

enum Screen { HIDDEN, TITLE, SELECT, VS, RESULT, SHOP }

const DESIGN_W := 1280.0
const DESIGN_H := 720.0
const VS_DURATION := 2.1

var screen: Screen = Screen.HIDDEN
var selected_key: String = "rhea"
var opponent_key: String = "cena"
var player_won: bool = false
## Sonuç ekranında gösterilen "sıradaki maç" zorluk seviyesi (0..Difficulty.MAX_LEVEL).
var result_level: int = 0
## Sonuç ekranı altın bilgisi (Main doldurur).
var result_coins: int = 0
var result_doubled: bool = false
var result_ad_ready: bool = false
var result_ad_waiting: bool = false
## Market ekranı durumu
var shop_char: String = "rhea"
var shop_item: String = "gold"
var shop_msg: String = ""
## Marketten hangi ekrandan gelindi (geri tuşu sonuç ekranına dönsün diye).
var _shop_from: int = Screen.TITLE
var show_help: bool = false
var time: float = 0.0
var screen_time: float = 0.0

var _clicks: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _hover_pos := Vector2(-999.0, -999.0)
var _pressed_action := ""
var _pressed_time := 0.0

const CARD_W := 186.0
const CARD_H := 270.0
const CARD_GAP := 16.0
const CARD_TOP := 92.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_rng.randomize()
	visible = false


# ---------------------------------------------------------------- ekran geçişleri

func show_title() -> void:
	screen = Screen.TITLE
	screen_time = 0.0
	show_help = false
	visible = true
	if Sound.has_method("set_crowd"):
		Sound.set_crowd(true)
	queue_redraw()


func show_select(prefill: String = "") -> void:
	if prefill != "" and CharacterData.ORDER.has(prefill):
		selected_key = prefill
	screen = Screen.SELECT
	screen_time = 0.0
	show_help = false
	visible = true
	queue_redraw()


func show_hidden() -> void:
	screen = Screen.HIDDEN
	visible = false


func show_shop() -> void:
	screen = Screen.SHOP
	screen_time = 0.0
	shop_char = selected_key
	if Shop.item_def(shop_item).is_empty():
		shop_item = "gold"
	shop_msg = ""
	visible = true
	queue_redraw()


func show_result(
	won: bool, player_key: String, opp_key: String, next_level: int = -1,
	reward_coins: int = 0, doubled: bool = false, ad_ready: bool = false
) -> void:
	player_won = won
	selected_key = player_key
	opponent_key = opp_key
	result_level = Difficulty.load_level() if next_level < 0 else clampi(next_level, 0, Difficulty.MAX_LEVEL)
	result_coins = reward_coins
	result_doubled = doubled
	result_ad_ready = ad_ready
	result_ad_waiting = false
	screen = Screen.RESULT
	screen_time = 0.0
	visible = true
	queue_redraw()


func _start_vs() -> void:
	screen = Screen.VS
	screen_time = 0.0
	Sound.play("bell", -8.0, 1.15)
	queue_redraw()


func _pick_new_opponent() -> void:
	var tries := 0
	while tries < 20:
		var cand := CharacterData.random_opponent(_rng, selected_key)
		if cand != opponent_key:
			opponent_key = cand
			break
		tries += 1
	Sound.play("click", -3.0, 1.1)


# ---------------------------------------------------------------- güncelleme / giriş

func update(delta: float) -> void:
	time += delta
	screen_time += delta
	_pressed_time = maxf(0.0, _pressed_time - delta)
	if _pressed_time <= 0.0:
		_pressed_action = ""
	if screen == Screen.VS and screen_time >= VS_DURATION:
		_launch_match()
	queue_redraw()


func _launch_match() -> void:
	Sound.play("click", -2.0, 1.0)
	show_hidden()
	play_requested.emit(selected_key, opponent_key)


## Klavyeden Enter/Boşluk: ekranın ana eylemi.
func keyboard_confirm() -> void:
	match screen:
		Screen.TITLE:
			if show_help:
				_on_action("help", "")
			else:
				_on_action("start", "")
		Screen.SELECT:
			_on_action("fight", "")
		Screen.VS:
			if screen_time > 0.35:
				_launch_match()
		Screen.RESULT:
			if screen_time > 0.35:
				_on_action("rematch", "")
		Screen.SHOP:
			_on_action("shop_action", "")


## Klavyeden Esc / geri: bir üst ekrana dön (oyun içinde Main kullanır).
func keyboard_back() -> void:
	match screen:
		Screen.SELECT:
			_on_action("back", "")
		Screen.TITLE:
			if show_help:
				_on_action("help", "")
		Screen.VS, Screen.RESULT:
			_on_action("back", "")
		Screen.SHOP:
			_on_action("back", "")


func _input(event: InputEvent) -> void:
	if screen == Screen.HIDDEN or not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_pointer_down(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pointer_down(event.position)
	elif event is InputEventMouseMotion:
		_hover_pos = event.position


func _pointer_down(pos: Vector2) -> void:
	_hover_pos = pos
	if screen == Screen.VS:
		if screen_time > 0.35:
			_launch_match()
		return
	# En son çizilen (üstteki) tıklanabilir alan önce gelir.
	for i in range(_clicks.size() - 1, -1, -1):
		var c: Dictionary = _clicks[i]
		if (c["rect"] as Rect2).has_point(pos):
			_on_action(str(c["action"]), str(c["arg"]))
			return


func _on_action(action: String, arg: String) -> void:
	_pressed_action = action + ":" + arg
	_pressed_time = 0.16
	match action:
		"help":
			show_help = not show_help
			Sound.play("click", -2.0, 1.0)
		"start":
			Sound.play("click", -1.0, 1.0)
			show_select(selected_key)
		"card":
			selected_key = arg
			Sound.play("click", -2.0, 1.15)
		"reroll":
			_pick_new_opponent()
		"back":
			Sound.play("click", -3.0, 0.9)
			if screen == Screen.SHOP and _shop_from == Screen.RESULT:
				screen = Screen.RESULT
				screen_time = 0.6
				queue_redraw()
			else:
				show_title()
		"fight":
			opponent_key = CharacterData.random_opponent(_rng, selected_key)
			_start_vs()
		"rematch":
			Sound.play("click", -1.0, 1.05)
			show_hidden()
			rematch_requested.emit(selected_key, opponent_key)
		"reshape":
			Sound.play("click", -2.0, 1.0)
			var keep := opponent_key
			show_select(selected_key)
			opponent_key = keep
		"shop":
			Sound.play("click", -1.0, 1.05)
			if screen != Screen.SHOP:
				_shop_from = screen
			show_shop()
		"shop_char":
			if CharacterData.ORDER.has(arg):
				shop_char = arg
				shop_msg = ""
				Sound.play("click", -2.0, 1.15)
				queue_redraw()
		"shop_item":
			if not Shop.item_def(arg).is_empty():
				shop_item = arg
				shop_msg = ""
				Sound.play("click", -3.0, 1.2)
				queue_redraw()
		"shop_action":
			_shop_action(arg)
		"double":
			Sound.play("click", -2.0, 1.1)
			if result_ad_ready and not result_doubled and not result_ad_waiting:
				double_coins_requested.emit()


# ---------------------------------------------------------------- çizim

func _draw() -> void:
	_clicks.clear()
	if screen == Screen.HIDDEN:
		return
	var view := get_viewport_rect().size
	var off := Vector2((view.x - DESIGN_W) * 0.5, (view.y - DESIGN_H) * 0.5)
	match screen:
		Screen.TITLE:
			_draw_title(off, view)
		Screen.SELECT:
			_draw_select(off, view)
		Screen.VS:
			_draw_vs(off, view)
		Screen.RESULT:
			_draw_result(off, view)
		Screen.SHOP:
			_draw_shop(off, view)


func _register(rect: Rect2, action: String, arg: String = "") -> void:
	_clicks.append({"rect": rect, "action": action, "arg": arg})


func _is_hover(rect: Rect2) -> bool:
	return _hover_pos.x >= 0.0 and rect.has_point(_hover_pos) and _hover_pos.x <= get_viewport_rect().size.x


func _draw_bg(off: Vector2, view: Vector2, hue_shift: float = 0.0) -> void:
	var top := Color(0.14, 0.075, 0.29).lerp(Color(0.09, 0.06, 0.22), hue_shift)
	var bot := Color(0.035, 0.02, 0.085)
	var bands := 16
	for i in bands:
		var t := float(i) / float(bands - 1)
		var col := top.lerp(bot, t)
		draw_rect(Rect2(0.0, view.y * float(i) / float(bands), view.x, view.y / float(bands) + 1.0), col)
	# Işık hüzmeleri
	for k in 4:
		var bx := off.x + 180.0 + float(k) * 310.0 + sin(time * 0.4 + float(k) * 1.7) * 60.0
		var sway := sin(time * 0.33 + float(k) * 2.1) * 130.0
		DrawUtil.poly(self, PackedVector2Array([
			Vector2(bx - 26.0, off.y - 20.0), Vector2(bx + 26.0, off.y - 20.0),
			Vector2(bx + 120.0 + sway, off.y + DESIGN_H + 40.0), Vector2(bx - 120.0 + sway, off.y + DESIGN_H + 40.0),
		]), Color(0.65, 0.45, 1.0, 0.055))
	# Yıldızlar
	for i in 34:
		var sx := off.x + ArenaView._hash01(i, 3) * DESIGN_W
		var sy := off.y + ArenaView._hash01(i, 7) * DESIGN_H
		var tw := 0.35 + 0.65 * (0.5 + 0.5 * sin(time * (1.2 + ArenaView._hash01(i, 11) * 2.0) + float(i)))
		DrawUtil.poly(self, DrawUtil.star_points(Vector2(sx, sy), 4.0 + ArenaView._hash01(i, 13) * 4.0, 1.6, 4, time * 0.3 + float(i)), Color(1.0, 0.9, 0.6, 0.28 * tw))


# ---------------------------------------------------------------- BAŞLIK

func _draw_title(off: Vector2, view: Vector2) -> void:
	_draw_bg(off, view)
	var f_disp := DrawUtil.font_display()
	var f_ui := DrawUtil.font_ui()
	var cx := off.x + DESIGN_W * 0.5

	# Şampiyonluk kemeri amblemi
	var belt_y := off.y + 168.0
	var pulse := 0.5 + 0.5 * sin(time * 2.2)
	DrawUtil.ellipse(self, Vector2(cx, belt_y + 8.0), 150.0, 112.0, Color(1.0, 0.8, 0.3, 0.08 + 0.06 * pulse), 36)
	# kemer kuşağı
	DrawUtil.rr(self, Rect2(cx - 250.0, belt_y - 38.0, 500.0, 76.0), 34.0, Color(0.05, 0.03, 0.1))
	DrawUtil.rr(self, Rect2(cx - 244.0, belt_y - 32.0, 488.0, 64.0), 30.0, Color(0.22, 0.14, 0.42))
	# yan plakalar
	for side in [-1.0, 1.0]:
		DrawUtil.ellipse(self, Vector2(cx + side * 168.0, belt_y), 34.0, 36.0, Color(0.05, 0.03, 0.1), 26)
		DrawUtil.ellipse(self, Vector2(cx + side * 168.0, belt_y), 28.0, 30.0, Color(1.0, 0.78, 0.25), 26)
		DrawUtil.ellipse(self, Vector2(cx + side * 168.0, belt_y), 19.0, 21.0, Color(0.25, 0.16, 0.45), 22)
		DrawUtil.poly(self, DrawUtil.star_points(Vector2(cx + side * 168.0, belt_y), 12.0, 5.0, 5), Color(1.0, 0.85, 0.35))
	# ana plaka
	DrawUtil.ellipse(self, Vector2(cx, belt_y), 92.0, 94.0, Color(0.05, 0.03, 0.1), 36)
	DrawUtil.ellipse(self, Vector2(cx, belt_y), 86.0, 88.0, Color(1.0, 0.78, 0.22), 36)
	DrawUtil.ellipse(self, Vector2(cx, belt_y), 74.0, 76.0, Color(0.10, 0.06, 0.2), 36)
	DrawUtil.ellipse_outline(self, Vector2(cx, belt_y), 74.0, 76.0, Color(1.0, 0.86, 0.4), 3.0, 36)
	DrawUtil.poly(self, DrawUtil.star_points(Vector2(cx, belt_y), 46.0 + 3.0 * pulse, 20.0, 5, -PI * 0.5 + sin(time * 1.4) * 0.08), Color(1.0, 0.86, 0.35))
	DrawUtil.poly(self, DrawUtil.star_points(Vector2(cx, belt_y), 30.0, 13.0, 5, -PI * 0.5 + sin(time * 1.4) * 0.08), Color(1.0, 0.95, 0.65))

	# Başlık
	draw_set_transform(Vector2(cx, off.y + 384.0), -0.025 + sin(time * 0.9) * 0.006, Vector2.ONE)
	var title := "BRAWL RINGI"
	var size := 132
	var tw := DrawUtil.text_width(f_disp, title, size)
	var pos := Vector2(-tw * 0.5, 0.0)
	draw_string(f_disp, pos + Vector2(0.0, 10.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, Color(0.0, 0.0, 0.0, 0.55))
	draw_string_outline(f_disp, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 30, Color(0.05, 0.03, 0.1))
	draw_string_outline(f_disp, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 16, Color(0.88, 0.42, 0.12))
	draw_string(f_disp, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, Color(1.0, 0.88, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Alt başlık
	DrawUtil.rr(self, Rect2(cx - 300.0, off.y + 410.0, 600.0, 40.0), 20.0, Color(0.05, 0.035, 0.11, 0.85))
	DrawUtil.rr_outline(self, Rect2(cx - 300.0, off.y + 410.0, 600.0, 40.0), 20.0, Color(1.0, 0.82, 0.3, 0.6), 2.0)
	DrawUtil.text_cv(self, f_ui, cx, off.y + 430.0, "2D ARENA GÜREŞİ  ★  TÜM GÜREŞÇİLER EŞİT GÜÇTE!", 17, Color(1.0, 0.93, 0.72))
	# Sıradaki maçın zorluk seviyesi (ilerleme kayıtlıdır)
	var cur_lv := Difficulty.load_level()
	DrawUtil.text_c(self, f_ui, cx, off.y + 470.0, "SIRADAKİ ZORLUK:  " + difficulty_tag(cur_lv), 14, Color(1.0, 0.8, 0.5), Color(0.05, 0.03, 0.1, 0.9), 5)

	if not show_help:
		# BAŞLA
		var start_rect := Rect2(cx - 180.0, off.y + 486.0, 360.0, 92.0)
		_draw_button(start_rect, "BAŞLA!", "start", "", true, f_disp, 54)
		_register(start_rect, "start")
		# NASIL OYNANIR + MARKET
		var help_rect := Rect2(cx - 256.0, off.y + 600.0, 244.0, 50.0)
		_draw_button(help_rect, "NASIL OYNANIR?", "help", "", false, f_ui, 20)
		_register(help_rect, "help")
		var shop_rect := Rect2(cx + 12.0, off.y + 600.0, 244.0, 50.0)
		_draw_button(shop_rect, "MARKET  •  KOZMETİK", "shop", "", false, f_ui, 19)
		_register(shop_rect, "shop")
	else:
		# Yardım paneli
		var panel := Rect2(cx - 430.0, off.y + 478.0, 860.0, 214.0)
		DrawUtil.panel(self, panel, 22.0, Color(0.07, 0.05, 0.15, 0.96), Color(1.0, 0.82, 0.3, 0.85), 3.0)
		var lines := [
			["◀ ▶", "Yürü (basılı tut)"],
			["YUMRUK", "%d hasar  •  her isabet süper barını +%d doldurur" % [EqualStats.PUNCH_DAMAGE, EqualStats.SUPER_GAIN_PER_HIT]],
			["ZIPLA / ÇARP", "Yerdeyken zıpla; havadayken tekrar bas → yere çarp (%d hasar)" % EqualStats.SLAM_DAMAGE],
			["SÜPER!", "Bar %%100 olunca parlar: %d hasar + güreşçinin imza hareketi!" % EqualStats.SUPER_DAMAGE],
			["KLAVYE", "A/D veya ←/→ yürü  •  W/Boşluk zıpla  •  J yumruk  •  K süper  •  Esc menü"],
		]
		for i in lines.size():
			var ly := off.y + 478.0 + 34.0 + float(i) * 36.0
			var key_text := str(lines[i][0])
			var kw := DrawUtil.text_width(f_disp, key_text, 24)
			DrawUtil.rr(self, Rect2(panel.position.x + 20.0, ly - 22.0, 178.0, 30.0), 10.0, Color(0.2, 0.14, 0.36, 0.95))
			DrawUtil.text_cv(self, f_disp, panel.position.x + 20.0 + 89.0, ly - 7.0, key_text, 22 if i < 4 else 19, Color(1.0, 0.88, 0.45))
			DrawUtil.text(self, f_ui, Vector2(panel.position.x + 212.0, ly), str(lines[i][1]), 16, Color(0.94, 0.92, 1.0))
		var close_rect := Rect2(cx + 300.0, off.y + 490.0, 116.0, 38.0)
		_draw_button(close_rect, "KAPAT", "help", "", false, f_ui, 18)
		_register(close_rect, "help")

	# Altın bakiyesi (sağ üst)
	_draw_coin_badge(off)

	# Alt bilgi
	DrawUtil.text_c(self, f_ui, cx, off.y + DESIGN_H - 16.0, "Tek raunt  •  %d can  •  Dört yumruk = SÜPER  •  Zorluk her galibiyette artar" % EqualStats.MAX_HP, 13, Color(0.75, 0.7, 0.9, 0.65))


# ---------------------------------------------------------------- buton çizimi

func _draw_button(rect: Rect2, label: String, action: String, arg: String, primary: bool, font: Font, size: int) -> void:
	var hover := _is_hover(rect)
	var pressed := _pressed_action == action + ":" + arg and _pressed_time > 0.0
	var off_y := 3.0 if pressed else 0.0
	var r := Rect2(rect.position + Vector2(0.0, off_y), rect.size)
	var radius := clampf(rect.size.y * 0.36, 10.0, 26.0)
	if primary:
		var pulse := 0.5 + 0.5 * sin(time * 4.0)
		DrawUtil.rr(self, Rect2(rect.position - Vector2(6.0, 6.0), rect.size + Vector2(12.0, 14.0)), radius + 6.0, Color(1.0, 0.78, 0.25, 0.12 + 0.1 * pulse))
		DrawUtil.rr(self, Rect2(rect.position + Vector2(0.0, 8.0), rect.size), radius, Color(0.0, 0.0, 0.0, 0.4))
		var base := Color(1.0, 0.82, 0.25) if not pressed else Color(1.0, 0.92, 0.55)
		if hover and not pressed:
			base = base.lightened(0.12)
		DrawUtil.rr(self, r, radius, base)
		DrawUtil.rr(self, Rect2(r.position.x + 6.0, r.position.y + 5.0, r.size.x - 12.0, r.size.y * 0.36), radius * 0.6, Color(1.0, 1.0, 1.0, 0.32))
		DrawUtil.rr_outline(self, r, radius, Color(0.35, 0.13, 0.05), 4.0)
		DrawUtil.text_cv(self, font, r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5 + 1.0, label, size, Color(0.24, 0.07, 0.04), Color(1.0, 0.95, 0.7, 0.5), 3)
	else:
		DrawUtil.rr(self, Rect2(rect.position + Vector2(0.0, 5.0), rect.size), radius, Color(0.0, 0.0, 0.0, 0.32))
		var base2 := Color(0.14, 0.11, 0.27, 0.95) if not pressed else Color(0.24, 0.2, 0.42, 0.98)
		if hover and not pressed:
			base2 = Color(0.2, 0.16, 0.36, 0.98)
		DrawUtil.rr(self, r, radius, base2)
		DrawUtil.rr_outline(self, r, radius, Color(0.75, 0.62, 1.0, 0.8), 2.5)
		DrawUtil.text_cv(self, font, r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5 + 1.0, label, size, Color(1.0, 0.96, 0.88), Color(0.05, 0.03, 0.1, 0.9), 5)


# ---------------------------------------------------------------- KARAKTER SEÇİMİ

func _card_rect(index: int, off: Vector2) -> Rect2:
	var total := 6.0 * CARD_W + 5.0 * CARD_GAP
	var x0 := off.x + (DESIGN_W - total) * 0.5
	return Rect2(x0 + float(index) * (CARD_W + CARD_GAP), off.y + CARD_TOP, CARD_W, CARD_H)


func _draw_select(off: Vector2, view: Vector2) -> void:
	_draw_bg(off, view, 0.35)
	var f_disp := DrawUtil.font_display()
	var f_ui := DrawUtil.font_ui()
	var cx := off.x + DESIGN_W * 0.5

	# Başlık
	DrawUtil.text_arcade(self, f_disp, cx, off.y + 64.0, "GÜREŞÇİNİ SEÇ", 58, Color(1.0, 0.88, 0.4), Color(0.06, 0.04, 0.12), 14, 5.0)
	DrawUtil.text(self, f_ui, Vector2(off.x + 40.0, off.y + 54.0), "← GERİ", 20, Color(0.85, 0.8, 1.0, 0.9), Color(0.05, 0.03, 0.1, 0.9), 5)
	_register(Rect2(off.x + 26.0, off.y + 20.0, 124.0, 46.0), "back")
	_draw_coin_badge(off)

	# 6 kart
	for i in CharacterData.ORDER.size():
		var key: String = CharacterData.ORDER[i]
		var r := _card_rect(i, off)
		var selected := key == selected_key
		var accent: Color = CharacterData.accent(key)
		var accent2: Color = CharacterData.accent2(key)
		var data := CharacterData.get_char(key)
		var hover := _is_hover(r)
		var bob := 0.0
		if selected:
			bob = sin(time * 4.0) * 3.0 - 4.0
		elif hover:
			bob = -3.0
		var rr := Rect2(r.position + Vector2(0.0, bob), r.size)

		if selected:
			DrawUtil.rr(self, Rect2(rr.position - Vector2(7.0, 7.0), rr.size + Vector2(14.0, 16.0)), 26.0, Color(1.0, 0.82, 0.3, 0.22 + 0.1 * sin(time * 5.0)))
		DrawUtil.rr(self, Rect2(rr.position + Vector2(0.0, 7.0), rr.size), 20.0, Color(0.0, 0.0, 0.0, 0.36))
		# Kart zemini: karakter rengine hafif çalan koyu panel
		var bg_top := accent.darkened(0.62).lerp(Color(0.08, 0.06, 0.15), 0.35)
		var bg_bot := Color(0.06, 0.045, 0.12)
		DrawUtil.rr(self, rr, 20.0, bg_bot)
		DrawUtil.rr_top_only(self, Rect2(rr.position.x, rr.position.y, rr.size.x, 150.0), 20.0, bg_top)
		DrawUtil.rr(self, Rect2(rr.position.x + 1.5, rr.position.y + 1.5, rr.size.x - 3.0, 147.0), 20.0, Color(bg_top.r, bg_top.g, bg_top.b, 0.0))
		# arka ışık halesi
		DrawUtil.ellipse(self, Vector2(rr.position.x + rr.size.x * 0.5, rr.position.y + 128.0), 70.0, 62.0, Color(accent.r, accent.g, accent.b, 0.22), 26)
		# güreşçi
		var sc := 1.6 if not selected else 1.68
		FighterArt.draw_fighter(self, key, Vector2(rr.position.x + rr.size.x * 0.5 - 4.0, rr.position.y + 214.0 + (bob * -0.4)), 1, sc, {"time": time, "cosmetic": Shop.equipped_id(key)})
		# alt bilgi şeridi
		DrawUtil.rr(self, Rect2(rr.position.x + 8.0, rr.end.y - 64.0, rr.size.x - 16.0, 56.0), 14.0, Color(0.04, 0.03, 0.09, 0.86))
		DrawUtil.text_c(self, f_disp, rr.position.x + rr.size.x * 0.5, rr.end.y - 34.0, str(data["short"]), 27, Color(1.0, 0.97, 0.9), Color(0.05, 0.03, 0.1, 0.9), 7)
		DrawUtil.text_c(self, f_ui, rr.position.x + rr.size.x * 0.5, rr.end.y - 16.0, str(data["super"]), 13, Color(accent2.r, accent2.g, accent2.b).lightened(0.25), Color(0.05, 0.03, 0.1, 0.9), 4)
		# çerçeve
		if selected:
			DrawUtil.rr_outline(self, rr, 20.0, Color(1.0, 0.86, 0.35), 4.5)
			DrawUtil.rr_outline(self, Rect2(rr.position + Vector2(5.0, 5.0), rr.size - Vector2(10.0, 10.0)), 16.0, Color(1.0, 0.92, 0.6, 0.4), 1.6)
			# "SEÇİLDİ" kurdele
			var rib := Rect2(rr.position.x + 33.0, rr.position.y - 13.0, 120.0, 28.0)
			DrawUtil.rr(self, rib, 12.0, Color(1.0, 0.82, 0.25))
			DrawUtil.rr_outline(self, rib, 12.0, Color(0.35, 0.13, 0.05), 2.5)
			DrawUtil.text_cv(self, f_ui, rib.position.x + rib.size.x * 0.5, rib.position.y + rib.size.y * 0.5, "SEÇİLDİ", 14, Color(0.25, 0.08, 0.04))
		else:
			DrawUtil.rr_outline(self, rr, 20.0, Color(accent.r, accent.g, accent.b, 0.9 if hover else 0.5), 2.5)
		_register(r, "card", key)

	# Alt detay paneli
	var panel := Rect2(off.x + 40.0, off.y + 388.0, 1200.0, 310.0)
	DrawUtil.panel(self, panel, 26.0, Color(0.07, 0.05, 0.15, 0.94), Color(0.62, 0.5, 0.9, 0.45), 2.5)
	var sel := CharacterData.get_char(selected_key)
	var sel_accent: Color = sel["accent"]
	var sel_accent2: Color = sel["accent2"]

	# Sol: seçili güreşçinin büyük önizlemesi
	var spot := Vector2(panel.position.x + 168.0, panel.end.y - 26.0)
	DrawUtil.ellipse(self, Vector2(spot.x, spot.y + 6.0), 120.0, 22.0, Color(sel_accent.r, sel_accent.g, sel_accent.b, 0.22), 28)
	DrawUtil.ellipse_outline(self, Vector2(spot.x, spot.y + 6.0), 120.0, 22.0, Color(sel_accent.r, sel_accent.g, sel_accent.b, 0.8), 3.0, 28)
	FighterArt.draw_fighter(self, selected_key, spot, 1, 2.5, {"time": time, "cosmetic": Shop.equipped_id(selected_key)})
	# Dikey ayırıcı
	DrawUtil.line(self, Vector2(panel.position.x + 318.0, panel.position.y + 26.0), Vector2(panel.position.x + 318.0, panel.end.y - 26.0), Color(0.62, 0.5, 0.9, 0.25), 2.0)

	var tx := panel.position.x + 350.0
	DrawUtil.text(self, f_disp, Vector2(tx, panel.position.y + 74.0), str(sel["name"]), 60, Color(1.0, 0.97, 0.92), Color(0.05, 0.03, 0.1, 0.95), 12)
	DrawUtil.text(self, f_ui, Vector2(tx, panel.position.y + 106.0), str(sel["bio"]), 17, Color(0.86, 0.83, 0.96))

	# Süper şeridi
	DrawUtil.rr(self, Rect2(tx, panel.position.y + 124.0, 520.0, 58.0), 16.0, Color(0.04, 0.03, 0.09, 0.9))
	DrawUtil.rr_outline(self, Rect2(tx, panel.position.y + 124.0, 520.0, 58.0), 16.0, Color(sel_accent.r, sel_accent.g, sel_accent.b, 0.9), 2.5)
	DrawUtil.text(self, f_ui, Vector2(tx + 16.0, panel.position.y + 159.0), "SÜPER", 18, Color(0.8, 0.76, 0.95))
	DrawUtil.text(self, f_disp, Vector2(tx + 500.0 - DrawUtil.text_width(f_disp, str(sel["super"]), 38), panel.position.y + 164.0), str(sel["super"]), 38, Color(sel_accent2.r, sel_accent2.g, sel_accent2.b).lightened(0.32), Color(0.05, 0.03, 0.1, 0.95), 8)

	# Eşit güç satırı (altın kural)
	DrawUtil.ellipse(self, Vector2(tx + 12.0, panel.position.y + 212.0), 11.0, 11.0, Color(1.0, 0.84, 0.3), 18)
	DrawUtil.text_cv(self, f_disp, tx + 12.0, panel.position.y + 212.0, "=", 20, Color(0.2, 0.08, 0.05))
	DrawUtil.text(self, f_ui, Vector2(tx + 32.0, panel.position.y + 218.0), "TÜM GÜREŞÇİLER BİREBİR EŞİT GÜÇTE!", 18, Color(1.0, 0.86, 0.42), Color(0.05, 0.03, 0.1, 0.9), 5)

	# Eşit stat rozetleri
	var stats := [
		["CAN", str(EqualStats.MAX_HP)],
		["HIZ", "%.1f" % EqualStats.SPEED],
		["YUMRUK", str(EqualStats.PUNCH_DAMAGE)],
		["ÇARP", str(EqualStats.SLAM_DAMAGE)],
		["SÜPER", str(EqualStats.SUPER_DAMAGE)],
		["4 VURUŞ", "%d%%" % EqualStats.SUPER_MAX],
	]
	var sx := tx
	for st in stats:
		var sw := 82.0
		DrawUtil.rr(self, Rect2(sx, panel.position.y + 238.0, sw, 50.0), 12.0, Color(0.12, 0.09, 0.22, 0.92))
		DrawUtil.rr_outline(self, Rect2(sx, panel.position.y + 238.0, sw, 50.0), 12.0, Color(0.5, 0.42, 0.8, 0.4), 1.6)
		DrawUtil.text_c(self, f_ui, sx + sw * 0.5, panel.position.y + 258.0, str(st[0]), 11, Color(0.78, 0.74, 0.95))
		DrawUtil.text_c(self, f_disp, sx + sw * 0.5, panel.position.y + 282.0, str(st[1]), 22, Color(1.0, 0.95, 0.82))
		sx += sw + 8.0

	# Sağ: düğmeler
	var bx := panel.end.x - 26.0 - 278.0
	var fight_rect := Rect2(bx, panel.position.y + 178.0, 278.0, 100.0)
	_draw_button(fight_rect, "DÖVÜŞ!", "fight", "", true, f_disp, 58)
	_register(fight_rect, "fight")
	var reroll_rect := Rect2(bx, panel.position.y + 118.0, 278.0, 46.0)
	_draw_button(reroll_rect, "RAKİBİ DEĞİŞTİR", "reroll", "", false, f_ui, 19)
	_register(reroll_rect, "reroll")
	# Rastgele rakip önizleme
	DrawUtil.text(self, f_ui, Vector2(bx, panel.position.y + 50.0), "RAKİBİN (RASTGELE):", 14, Color(0.8, 0.76, 0.95))
	DrawUtil.text(self, f_disp, Vector2(bx, panel.position.y + 92.0), "???  •  SÜRPRİZ RAKİP", 30, Color(1.0, 0.7, 0.62), Color(0.05, 0.03, 0.1, 0.9), 7)


# ---------------------------------------------------------------- VS EKRANI

func _draw_vs(off: Vector2, view: Vector2) -> void:
	var t := screen_time
	var u := clampf(t / 0.45, 0.0, 1.0)
	var ease := 1.0 - pow(1.0 - u, 3.0)
	var f_disp := DrawUtil.font_display()
	var f_ui := DrawUtil.font_ui()
	var p_data := CharacterData.get_char(selected_key)
	var o_data := CharacterData.get_char(opponent_key)
	var p_acc: Color = p_data["accent"]
	var o_acc: Color = o_data["accent"]
	var cx := off.x + DESIGN_W * 0.5
	var cy := off.y + DESIGN_H * 0.5

	# Arka plan: iki renkli yarı
	draw_rect(Rect2(0.0, 0.0, view.x, view.y), Color(0.04, 0.025, 0.09))
	draw_rect(Rect2(0.0, 0.0, cx, view.y), Color(0.07, 0.05, 0.15))
	var left_grad_top := p_acc.darkened(0.45)
	var right_grad_top := o_acc.darkened(0.45)
	for i in 14:
		var k := float(i) / 13.0
		var col_l := left_grad_top.lerp(Color(0.05, 0.035, 0.1), k)
		var col_r := right_grad_top.lerp(Color(0.05, 0.035, 0.1), k)
		draw_rect(Rect2(0.0, view.y * float(i) / 14.0, cx, view.y / 14.0 + 1.0), Color(col_l.r, col_l.g, col_l.b, 0.75))
		draw_rect(Rect2(cx, view.y * float(i) / 14.0, view.x - cx, view.y / 14.0 + 1.0), Color(col_r.r, col_r.g, col_r.b, 0.75))
	# Işık huzmeleri
	for k in 5:
		var bx := cx - 420.0 + float(k) * 210.0
		DrawUtil.poly(self, PackedVector2Array([
			Vector2(bx - 18.0, off.y - 10.0), Vector2(bx + 18.0, off.y - 10.0),
			Vector2(bx + 95.0 + sin(time * 1.3 + float(k)) * 50.0, off.y + DESIGN_H + 10.0),
			Vector2(bx - 95.0 + sin(time * 1.3 + float(k)) * 50.0, off.y + DESIGN_H + 10.0),
		]), Color(1.0, 0.92, 0.75, 0.05))

	# Güreşçiler (içeri kayarak gelir)
	var left_x := off.x + 250.0 - (1.0 - ease) * 320.0
	var right_x := off.x + DESIGN_W - 250.0 + (1.0 - ease) * 320.0
	var floor := off.y + 612.0
	# sol zemin ışığı
	DrawUtil.ellipse(self, Vector2(off.x + 250.0, floor), 190.0, 30.0, Color(p_acc.r, p_acc.g, p_acc.b, 0.28), 30)
	DrawUtil.ellipse_outline(self, Vector2(off.x + 250.0, floor), 190.0, 30.0, Color(p_acc.r, p_acc.g, p_acc.b, 0.85), 4.0, 30)
	DrawUtil.ellipse(self, Vector2(off.x + DESIGN_W - 250.0, floor), 190.0, 30.0, Color(o_acc.r, o_acc.g, o_acc.b, 0.28), 30)
	DrawUtil.ellipse_outline(self, Vector2(off.x + DESIGN_W - 250.0, floor), 190.0, 30.0, Color(o_acc.r, o_acc.g, o_acc.b, 0.85), 4.0, 30)
	FighterArt.draw_fighter(self, selected_key, Vector2(left_x, floor), 1, 2.9, {"time": time, "walk": 0.0, "cosmetic": Shop.equipped_id(selected_key)})
	FighterArt.draw_fighter(self, opponent_key, Vector2(right_x, floor), -1, 2.9, {"time": time})

	# Kenar bilgileri
	DrawUtil.rr(self, Rect2(off.x + 30.0, off.y + 26.0, 96.0, 34.0), 17.0, Color(0.06, 0.05, 0.12, 0.92))
	DrawUtil.rr_outline(self, Rect2(off.x + 30.0, off.y + 26.0, 96.0, 34.0), 17.0, Color(0.25, 0.85, 1.0), 2.5)
	DrawUtil.text_cv(self, f_ui, off.x + 78.0, off.y + 43.0, "SEN", 16, Color(1.0, 1.0, 1.0))
	DrawUtil.rr(self, Rect2(off.x + DESIGN_W - 126.0, off.y + 26.0, 96.0, 34.0), 17.0, Color(0.06, 0.05, 0.12, 0.92))
	DrawUtil.rr_outline(self, Rect2(off.x + DESIGN_W - 126.0, off.y + 26.0, 96.0, 34.0), 17.0, Color(1.0, 0.42, 0.45), 2.5)
	DrawUtil.text_cv(self, f_ui, off.x + DESIGN_W - 78.0, off.y + 43.0, "RAKİP", 16, Color(1.0, 1.0, 1.0))

	# İsimler ve süper adları (ortadan dışa doğru açılır)
	var name_off := (1.0 - ease) * 60.0
	DrawUtil.text_c(self, f_disp, off.x + 250.0 - name_off, off.y + 104.0, str(p_data["name"]), 62, Color(1.0, 0.97, 0.92), Color(0.05, 0.03, 0.1, 0.95), 14)
	DrawUtil.text_c(self, f_ui, off.x + 250.0 - name_off, off.y + 134.0, "SÜPER: " + str(p_data["super"]), 19, Color(1.0, 0.86, 0.45), Color(0.05, 0.03, 0.1, 0.95), 6)
	DrawUtil.text_c(self, f_disp, off.x + DESIGN_W - 250.0 + name_off, off.y + 104.0, str(o_data["name"]), 62, Color(1.0, 0.97, 0.92), Color(0.05, 0.03, 0.1, 0.95), 14)
	DrawUtil.text_c(self, f_ui, off.x + DESIGN_W - 250.0 + name_off, off.y + 134.0, "SÜPER: " + str(o_data["super"]), 19, Color(1.0, 0.86, 0.45), Color(0.05, 0.03, 0.1, 0.95), 6)

	# VS patlaması
	var vs_pop := 1.0
	if t < 0.5:
		var v := clampf(t / 0.5, 0.0, 1.0)
		vs_pop = 2.6 - 1.6 * (1.0 - pow(1.0 - v, 3.0))
	var vs_bob := sin(time * 5.0) * 4.0
	DrawUtil.ellipse(self, Vector2(cx, cy - 20.0 + vs_bob), 128.0 * vs_pop, 118.0 * vs_pop, Color(0.04, 0.03, 0.09, 0.92), 36)
	DrawUtil.ellipse_outline(self, Vector2(cx, cy - 20.0 + vs_bob), 128.0 * vs_pop, 118.0 * vs_pop, Color(1.0, 0.84, 0.3), 8.0, 36)
	DrawUtil.ellipse_outline(self, Vector2(cx, cy - 20.0 + vs_bob), 104.0 * vs_pop, 96.0 * vs_pop, Color(1.0, 0.84, 0.3, 0.45), 3.0, 30)
	# şimşek çakması
	if t > 0.15 and t < 0.4:
		var fl := 1.0 - absf(clampf((t - 0.275) / 0.125, -1.0, 1.0))
		DrawUtil.ellipse(self, Vector2(cx, cy - 20.0), 260.0 * vs_pop, 220.0 * vs_pop, Color(1.0, 0.95, 0.75, 0.16 * fl), 36)
	draw_set_transform(Vector2(cx, cy + 22.0 + vs_bob), -0.05, Vector2(vs_pop, vs_pop))
	var vs_text := "VS"
	var vw := DrawUtil.text_width(f_disp, vs_text, 146)
	draw_string(f_disp, Vector2(-vw * 0.5, 22.0), vs_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 146, Color(0.0, 0.0, 0.0, 0.5))
	draw_string_outline(f_disp, Vector2(-vw * 0.5, 12.0), vs_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 146, 26, Color(0.05, 0.03, 0.1))
	draw_string_outline(f_disp, Vector2(-vw * 0.5, 12.0), vs_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 146, 13, Color(0.85, 0.32, 0.15))
	draw_string(f_disp, Vector2(-vw * 0.5, 12.0), vs_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 146, Color(1.0, 0.9, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Alt yazı
	var hint_alpha := clampf((t - 0.5) / 0.3, 0.0, 1.0)
	if hint_alpha > 0.0:
		DrawUtil.text_c(self, f_ui, cx, off.y + DESIGN_H - 22.0, "MAÇ BAŞLIYOR...  (geçmek için dokun)", 16, Color(1.0, 0.94, 0.8, 0.8 * hint_alpha), Color(0.05, 0.03, 0.1, 0.9 * hint_alpha), 5)


# ---------------------------------------------------------------- SONUÇ EKRANI

## "ORTA  (SEVİYE 2/13)" biçiminde zorluk etiketi.
func difficulty_tag(level: int) -> String:
	return "%s  (SEVİYE %d/%d)" % [Difficulty.label(level), clampi(level, 0, Difficulty.MAX_LEVEL) + 1, Difficulty.MAX_LEVEL + 1]


func _draw_result(off: Vector2, view: Vector2) -> void:
	var t := screen_time
	var fade := clampf(t / 0.35, 0.0, 1.0)
	var f_disp := DrawUtil.font_display()
	var f_ui := DrawUtil.font_ui()
	var cx := off.x + DESIGN_W * 0.5

	# Karartma
	draw_rect(Rect2(0.0, 0.0, view.x, view.y), Color(0.03, 0.02, 0.07, 0.78 * fade))

	# Üst bar: MARKET (solda) + altın bakiyesi (sağda)
	if t > 0.2:
		var r_shop := Rect2(off.x + 32.0, off.y + 28.0, 168.0, 46.0)
		_draw_button(r_shop, "MARKET", "shop", "", false, f_ui, 20)
		_register(r_shop, "shop")
	_draw_coin_badge(off)

	var win_key := selected_key if player_won else opponent_key
	var win_data := CharacterData.get_char(win_key)
	var win_acc: Color = win_data["accent"]
	var win_acc2: Color = win_data["accent2"]

	# Kazananın arka ışığı
	var pop := 1.0
	if t < 0.4:
		var u := clampf(t / 0.4, 0.0, 1.0)
		pop = 0.5 + 0.5 * (1.0 - pow(1.0 - u, 3.0)) + 0.1 * sin(u * PI)
	DrawUtil.ellipse(self, Vector2(cx, off.y + 360.0), 330.0 * pop, 300.0 * pop, Color(win_acc.r, win_acc.g, win_acc.b, 0.18 * fade), 40)
	for k in 16:
		var ang := TAU * float(k) / 16.0 + time * 0.25
		var r1 := 250.0
		var r2 := 380.0 + 40.0 * sin(time * 2.0 + float(k))
		draw_line(Vector2(cx + cos(ang) * r1, off.y + 360.0 + sin(ang) * r1 * 0.8), Vector2(cx + cos(ang) * r2, off.y + 360.0 + sin(ang) * r2 * 0.8), Color(win_acc2.r, win_acc2.g, win_acc2.b, 0.18 * fade), 8.0, true)

	# Başlık
	var title := "KAZANDIN!" if player_won else "KAYBETTİN!"
	var title_fill := Color(1.0, 0.88, 0.35) if player_won else Color(1.0, 0.5, 0.45)
	var title_outline := Color(0.06, 0.04, 0.12)
	DrawUtil.text_arcade(self, f_disp, cx, off.y + 150.0, title, int(120.0 * pop), Color(title_fill.r, title_fill.g, title_fill.b, fade), Color(title_outline.r, title_outline.g, title_outline.b, fade), 24, 8.0)
	var sub := "NAKAVT!  %s KAZANDI" % str(win_data["name"]).to_upper() if player_won else "NAKAVT!  %s KAZANDI" % str(win_data["name"]).to_upper()
	DrawUtil.text_c(self, f_ui, cx, off.y + 192.0, sub, 24, Color(1.0, 0.93, 0.78, fade), Color(0.05, 0.03, 0.1, 0.95 * fade), 7)
	# Sıradaki maçın zorluğu: galibiyette artar, yenilgide bir kademe yumuşar.
	var diff_text := "SIRADAKİ ZORLUK:  " + difficulty_tag(result_level)
	var diff_col := Color(1.0, 0.82, 0.35) if player_won else Color(0.82, 0.85, 1.0)
	DrawUtil.text_c(self, f_ui, cx, off.y + 232.0, diff_text, 17, Color(diff_col.r, diff_col.g, diff_col.b, fade), Color(0.05, 0.03, 0.1, 0.95 * fade), 6)

	# Kazanan güreşçi
	DrawUtil.ellipse(self, Vector2(cx, off.y + 482.0), 150.0, 24.0, Color(0.0, 0.0, 0.0, 0.35 * fade), 28)
	DrawUtil.ellipse_outline(self, Vector2(cx, off.y + 482.0), 146.0, 23.0, Color(win_acc.r, win_acc.g, win_acc.b, 0.85 * fade), 4.0, 28)
	FighterArt.draw_fighter(self, win_key, Vector2(cx, off.y + 478.0), 1, 2.9, {"time": time, "super_active": player_won, "walk": 0.0, "cosmetic": Shop.equipped_id(win_key) if player_won else ""})
	DrawUtil.text_c(self, f_disp, cx, off.y + 528.0, str(win_data["super"]), 44, Color(win_acc2.r, win_acc2.g, win_acc2.b).lightened(0.35), Color(0.05, 0.03, 0.1, 0.95), 10)

	# Altın ödülü kartı + ödüllü reklam düğmesi (kazananın sağında)
	if t > 0.35 and result_coins > 0:
		_draw_result_coins(off, cx, f_disp, f_ui)

	# Düğmeler (kısa bir gecikmeyle belirir)
	if t > 0.35:
		var r_rematch := Rect2(cx - 330.0, off.y + 588.0, 300.0, 86.0)
		_draw_button(r_rematch, "RÖVANŞ!", "rematch", "", true, f_disp, 50)
		_register(r_rematch, "rematch")
		var r_reshape := Rect2(cx + 30.0, off.y + 588.0, 300.0, 86.0)
		_draw_button(r_reshape, "KARAKTER SEÇ", "reshape", "", false, f_ui, 25)
		_register(r_reshape, "reshape")


# ---------------------------------------------------------------- MARKET / ALTIN

## Sağ üstteki altın bakiyesi rozeti. Tıklanabilir değildir.
func _draw_coin_badge(off: Vector2) -> void:
	var f_disp := DrawUtil.font_display()
	var f_ui := DrawUtil.font_ui()
	var r := Rect2(off.x + 1044.0, off.y + 22.0, 200.0, 44.0)
	DrawUtil.rr(self, Rect2(r.position + Vector2(0.0, 4.0), r.size), 22.0, Color(0.0, 0.0, 0.0, 0.3))
	DrawUtil.rr(self, r, 22.0, Color(0.07, 0.05, 0.14, 0.92))
	DrawUtil.rr_outline(self, r, 22.0, Color(1.0, 0.82, 0.3, 0.85), 2.2)
	_coin_icon(Vector2(r.position.x + 26.0, r.position.y + 22.0), 14.0)
	DrawUtil.text(self, f_ui, Vector2(r.position.x + 48.0, r.position.y + 28.0), "ALTIN", 11, Color(1.0, 0.86, 0.5, 0.85))
	var amount := str(Shop.coins)
	var tw := DrawUtil.text_width(f_disp, amount, 26)
	DrawUtil.text(self, f_disp, Vector2(r.position.x + r.size.x - 16.0 - tw, r.position.y + 33.0), amount, 26, Color(1.0, 0.9, 0.45), Color(0.05, 0.03, 0.1, 0.9), 4)
	# Reklam teşhisi: sorun varsa veya reklamlar hazır değilse rozetin altında küçük yazı.
	var st := Ads.title_status()
	if st != "":
		var scol := Color(1.0, 0.6, 0.55, 0.95) if st.find("HATA") >= 0 else Color(0.82, 0.78, 0.95, 0.85)
		var sw := DrawUtil.text_width(f_ui, st, 11)
		DrawUtil.text(self, f_ui, Vector2(r.position.x + r.size.x - sw, r.position.y + r.size.y + 18.0), st, 11, scol, Color(0.05, 0.03, 0.1, 0.9), 3)


## Altın sikke ikonu (yıldızlı).
func _coin_icon(center: Vector2, radius: float) -> void:
	DrawUtil.ellipse(self, center, radius, radius, Color(0.45, 0.28, 0.06), 22)
	DrawUtil.ellipse(self, center, radius * 0.84, radius * 0.84, Color(1.0, 0.80, 0.26), 22)
	DrawUtil.ellipse(self, center, radius * 0.62, radius * 0.62, Color(1.0, 0.90, 0.52), 20)
	DrawUtil.poly(self, DrawUtil.star_points(center, radius * 0.5, radius * 0.22, 5), Color(0.72, 0.45, 0.1))


func _draw_shop(off: Vector2, view: Vector2) -> void:
	_draw_bg(off, view, 0.5)
	var f_disp := DrawUtil.font_display()
	var f_ui := DrawUtil.font_ui()
	var cx := off.x + DESIGN_W * 0.5

	# Üst bar
	DrawUtil.text(self, f_ui, Vector2(off.x + 36.0, off.y + 54.0), "← GERİ", 20, Color(0.85, 0.8, 1.0, 0.9), Color(0.05, 0.03, 0.1, 0.9), 5)
	_register(Rect2(off.x + 22.0, off.y + 18.0, 128.0, 48.0), "back")
	DrawUtil.text_arcade(self, f_disp, cx, off.y + 58.0, "MARKET", 46, Color(1.0, 0.86, 0.36), Color(0.06, 0.04, 0.12), 12, 4.0)
	DrawUtil.text_c(self, f_ui, cx, off.y + 88.0, "YALNIZCA KOZMETİK  •  GÜÇ SATILMAZ  •  TÜM GÜREŞÇİLER EŞİT!", 14, Color(1.0, 0.9, 0.7, 0.9), Color(0.05, 0.03, 0.1, 0.9), 4)
	_draw_coin_badge(off)

	# Karakter sekmeleri
	var tab_y := off.y + 100.0
	var tab_x0 := off.x + 40.0
	var tab_w := 193.3
	var tab_gap := 8.0
	for i in CharacterData.ORDER.size():
		var ck: String = CharacterData.ORDER[i]
		var r := Rect2(tab_x0 + float(i) * (tab_w + tab_gap), tab_y, tab_w, 38.0)
		var on := ck == shop_char
		var hov := _is_hover(r)
		var acc: Color = CharacterData.accent(ck)
		DrawUtil.rr(self, r, 12.0, Color(0.16, 0.12, 0.32, 0.95) if not on else acc.darkened(0.35))
		if hov and not on:
			DrawUtil.rr(self, r, 12.0, Color(0.24, 0.19, 0.44, 0.98))
		DrawUtil.rr_outline(self, r, 12.0, Color(1.0, 0.84, 0.32, 0.95) if on else Color(0.7, 0.6, 0.95, 0.45), 2.6 if on else 1.5)
		var label := str(CharacterData.get_char(ck)["short"])
		var fsize := 17
		if DrawUtil.text_width(f_disp, label, fsize) > tab_w - 16.0:
			fsize = 13
		DrawUtil.text_cv(self, f_disp, r.position.x + tab_w * 0.5, r.position.y + 20.0, label, fsize, Color(1.0, 0.94, 0.72) if on else Color(0.88, 0.84, 1.0))
		# kuşanılmış kozmetik işareti
		if Shop.equipped_id(ck) != "":
			DrawUtil.ellipse(self, Vector2(r.position.x + tab_w - 13.0, r.position.y + 10.0), 4.5, 4.5, Color(1.0, 0.82, 0.28), 12)
		_register(r, "shop_char", ck)

	var panel_y := off.y + 152.0
	var panel_h := 500.0
	# Sol panel: güreşçi önizlemesi
	var left_r := Rect2(off.x + 40.0, panel_y, 380.0, panel_h)
	DrawUtil.panel(self, left_r, 22.0, Color(0.07, 0.05, 0.15, 0.95), Color(0.72, 0.6, 0.98, 0.55), 2.0)
	var cdata := CharacterData.get_char(shop_char)
	var cname := str(cdata["name"]).to_upper()
	var cname_size := 32
	if DrawUtil.text_width(f_disp, cname, cname_size) > 336.0:
		cname_size = 23
	DrawUtil.text(self, f_ui, Vector2(left_r.position.x + 24.0, panel_y + 26.0), "GÜREŞÇİ", 12, Color(0.8, 0.74, 1.0, 0.8))
	DrawUtil.text(self, f_disp, Vector2(left_r.position.x + 24.0, panel_y + 58.0), cname, cname_size, Color(1.0, 0.92, 0.7), Color(0.05, 0.03, 0.1, 0.9), 5)
	var eq_id := Shop.equipped_id(shop_char)
	var eq_label := "GÖRÜNÜM:  VARSAYILAN"
	if eq_id != "":
		eq_label = "GÖRÜNÜM:  " + str(Shop.item_def(eq_id)["name"])
	var chip := Rect2(left_r.position.x + 20.0, panel_y + 72.0, 340.0, 40.0)
	DrawUtil.rr(self, chip, 12.0, Color(0.12, 0.09, 0.24, 0.95))
	DrawUtil.rr_outline(self, chip, 12.0, Color(1.0, 0.82, 0.3, 0.65 if eq_id == "" else 0.95), 2.0)
	DrawUtil.text_cv(self, f_ui, chip.position.x + 170.0, chip.position.y + 21.0, eq_label, 14, Color(1.0, 0.9, 0.62) if eq_id == "" else Color(1.0, 0.95, 0.78))
	# sahne
	var acc: Color = cdata["accent"]
	DrawUtil.ellipse(self, Vector2(left_r.position.x + 190.0, panel_y + 300.0), 150.0, 138.0, Color(acc.r, acc.g, acc.b, 0.16), 32)
	DrawUtil.ellipse(self, Vector2(left_r.position.x + 190.0, panel_y + 470.0), 118.0, 20.0, Color(0.0, 0.0, 0.0, 0.35), 26)
	DrawUtil.ellipse_outline(self, Vector2(left_r.position.x + 190.0, panel_y + 470.0), 114.0, 19.0, Color(acc.r, acc.g, acc.b, 0.8), 3.0, 26)
	FighterArt.draw_fighter(self, shop_char, Vector2(left_r.position.x + 190.0, panel_y + 468.0), 1, 2.6, {"time": time, "walk": 0.0, "cosmetic": eq_id})
	DrawUtil.text_c(self, f_ui, left_r.position.x + 190.0, panel_y + 492.0, "Sadece görünüm — güç ve istatistik değişmez.", 12, Color(0.82, 0.78, 0.95, 0.8))

	# Sağ panel: ürün kartları + detay
	var right_r := Rect2(off.x + 436.0, panel_y, 804.0, panel_h)
	DrawUtil.panel(self, right_r, 22.0, Color(0.07, 0.05, 0.15, 0.95), Color(0.72, 0.6, 0.98, 0.55), 2.0)
	var inner_x := off.x + 450.0
	var card_y := panel_y + 38.0
	var card_w := 185.0
	var card_gap := 12.0
	var card_h := 236.0
	for i in Shop.ITEMS.size():
		var it: Dictionary = Shop.ITEMS[i]
		var id := str(it["id"])
		var card := Rect2(inner_x + float(i) * (card_w + card_gap), card_y, card_w, card_h)
		var sel := id == shop_item
		var hov := _is_hover(card)
		var owned := Shop.is_owned(shop_char, id)
		var equipped := Shop.is_equipped(shop_char, id)
		DrawUtil.rr(self, Rect2(card.position + Vector2(0.0, 5.0), card.size), 16.0, Color(0.0, 0.0, 0.0, 0.3))
		var cbg := Color(0.12, 0.09, 0.24, 0.96)
		if sel:
			cbg = Color(0.2, 0.15, 0.34, 0.98)
		elif hov:
			cbg = Color(0.17, 0.13, 0.31, 0.98)
		DrawUtil.rr(self, card, 16.0, cbg)
		if equipped:
			DrawUtil.ellipse(self, Vector2(card.position.x + card_w * 0.5, card.position.y + 96.0), 72.0, 62.0, Color(1.0, 0.82, 0.3, 0.2), 24)
		else:
			DrawUtil.ellipse(self, Vector2(card.position.x + card_w * 0.5, card.position.y + 96.0), 72.0, 62.0, Color(0.65, 0.45, 1.0, 0.14), 24)
		DrawUtil.rr_outline(self, card, 16.0, Color(1.0, 0.84, 0.32) if sel else Color(0.7, 0.6, 0.95, 0.4 if not hov else 0.7), 3.2 if sel else 1.6)
		# Önizleme: kozmetiği seçili güreşçide göster
		FighterArt.draw_fighter(self, shop_char, Vector2(card.position.x + card_w * 0.5, card.position.y + 148.0), 1, 1.12, {"time": time, "walk": 0.0, "cosmetic": id})
		var iname := str(it["name"])
		var nsize := 15
		if DrawUtil.text_width(f_disp, iname, nsize) > card_w - 16.0:
			nsize = 12
		DrawUtil.text_c(self, f_disp, card.position.x + card_w * 0.5, card.position.y + 180.0, iname, nsize, Color(1.0, 0.9, 0.62) if sel else Color(1.0, 0.94, 0.82), Color(0.05, 0.03, 0.1, 0.9), 4)
		DrawUtil.text_c(self, f_ui, card.position.x + card_w * 0.5, card.position.y + 198.0, str(it["kind"]).to_upper(), 11, Color(0.78, 0.74, 0.95, 0.85))
		var status := "%d ALTIN" % int(it["price"])
		var scol := Color(1.0, 0.86, 0.4)
		if equipped:
			status = "KUŞANDI"
			scol = Color(0.5, 1.0, 0.62)
		elif owned:
			status = "SAHİPSİN"
			scol = Color(0.65, 0.92, 1.0)
		elif Shop.coins < int(it["price"]):
			scol = Color(1.0, 0.62, 0.55)
		DrawUtil.text_c(self, f_ui, card.position.x + card_w * 0.5, card.position.y + 220.0, status, 14, scol, Color(0.05, 0.03, 0.1, 0.9), 4)
		_register(card, "shop_item", id)

	# Seçili ürün detayı
	var item := Shop.item_def(shop_item)
	if item.is_empty():
		item = Shop.ITEMS[0]
	var item_id := str(item["id"])
	var i_owned := Shop.is_owned(shop_char, item_id)
	var i_equipped := Shop.is_equipped(shop_char, item_id)
	DrawUtil.text(self, f_disp, Vector2(inner_x, panel_y + 310.0), str(item["name"]), 30, Color(1.0, 0.9, 0.58), Color(0.05, 0.03, 0.1, 0.9), 6)
	var st_text := "HENÜZ ALINMADI"
	var st_col := Color(1.0, 0.72, 0.5)
	if i_equipped:
		st_text = "KUŞANILDI"
		st_col = Color(0.55, 1.0, 0.65)
	elif i_owned:
		st_text = "SAHİPSİN"
		st_col = Color(0.65, 0.92, 1.0)
	DrawUtil.text(self, f_ui, Vector2(inner_x, panel_y + 336.0), "%s  •  %s  •  Güç etkisi: YOK" % [str(item["kind"]).to_upper(), st_text], 15, st_col, Color(0.05, 0.03, 0.1, 0.9), 4)
	DrawUtil.text(self, f_ui, Vector2(inner_x, panel_y + 360.0), str(item["desc"]), 15, Color(0.9, 0.87, 1.0))

	# Aksiyon düğmeleri
	var act_rect := Rect2(inner_x, panel_y + 376.0, 410.0, 62.0)
	if i_equipped:
		_draw_button(act_rect, "ÇIKAR", "shop_action", "", false, f_disp, 32)
	elif i_owned:
		_draw_button(act_rect, "KUŞAN", "shop_action", "", true, f_disp, 34)
	else:
		var price := int(item["price"])
		var can := Shop.can_buy(shop_char, item_id)
		_draw_button(act_rect, "SATIN AL  •  %d ALTIN" % price, "shop_action", "", can, f_ui, 24)
	_register(act_rect, "shop_action")
	var reset_rect := Rect2(inner_x + 422.0, panel_y + 376.0, 200.0, 62.0)
	_draw_button(reset_rect, "VARSAYILAN", "shop_action", "default", false, f_ui, 20)
	_register(reset_rect, "shop_action", "default")

	# Mesaj + alt bilgi
	if shop_msg != "":
		var mcol := Color(1.0, 0.55, 0.5) if shop_msg.begins_with("YETERSİZ") else Color(0.6, 1.0, 0.7)
		DrawUtil.text_c(self, f_ui, right_r.position.x + 402.0, panel_y + 466.0, shop_msg, 17, mcol, Color(0.05, 0.03, 0.1, 0.95), 5)
	DrawUtil.text_c(self, f_ui, right_r.position.x + 402.0, panel_y + 490.0, "Altın: galibiyet 50 + zorluk × 8  •  yenilgi 15  •  kozmetikler güç vermez", 12, Color(0.8, 0.76, 0.95, 0.75))


## Market aksiyonu: satın al / kuşan / çıkar / varsayılana dön. (mode "default" = varsayılan görünüm)
func _shop_action(mode: String = "") -> void:
	if mode == "default":
		Shop.equip(shop_char, "default")
		shop_msg = "Varsayılan görünüm seçildi."
		Sound.play("click", -2.0, 1.1)
		queue_redraw()
		return
	var id := shop_item
	var item := Shop.item_def(id)
	if item.is_empty():
		return
	var nm := str(item["name"])
	if Shop.is_owned(shop_char, id):
		if Shop.is_equipped(shop_char, id):
			Shop.equip(shop_char, "default")
			shop_msg = "%s çıkarıldı." % nm
			Sound.play("click", -3.0, 0.95)
		else:
			Shop.equip(shop_char, id)
			shop_msg = "%s kuşanıldı!" % nm
			Sound.play("click", -2.0, 1.1)
	else:
		if Shop.buy(shop_char, id):
			shop_msg = "%s satın alındı ve kuşanıldı!" % nm
			Sound.play("click", -1.0, 1.15)
		else:
			shop_msg = "YETERSİZ ALTIN! %d altın gerekiyor (elinde %d)." % [int(item["price"]), Shop.coins]
			Sound.play("click", -6.0, 0.7)
	queue_redraw()


## Main, ödüllü reklam ödülü verildiğinde çağırır: sonuç ekranı 2x durumuna geçer.
func mark_reward_doubled(_reward: int = 0) -> void:
	result_doubled = true
	result_ad_waiting = false
	queue_redraw()


## Sonuç ekranındaki altın kartı + "REKLAM İZLE • 2X ALTIN" düğmesi.
func _draw_result_coins(off: Vector2, cx: float, f_disp: Font, f_ui: Font) -> void:
	var card := Rect2(cx + 210.0, off.y + 372.0, 330.0, 104.0)
	DrawUtil.rr(self, Rect2(card.position + Vector2(0.0, 5.0), card.size), 18.0, Color(0.0, 0.0, 0.0, 0.35))
	DrawUtil.rr(self, card, 18.0, Color(0.08, 0.06, 0.16, 0.95))
	DrawUtil.rr_outline(self, card, 18.0, Color(1.0, 0.82, 0.3, 0.9), 2.6)
	_coin_icon(Vector2(card.position.x + 40.0, card.position.y + 52.0), 26.0)
	var tx := card.position.x + 78.0
	DrawUtil.text(self, f_ui, Vector2(tx, card.position.y + 28.0), "MAÇ ÖDÜLÜ", 12, Color(0.85, 0.78, 1.0, 0.85))
	var shown := result_coins * 2 if result_doubled else result_coins
	DrawUtil.text(self, f_disp, Vector2(tx, card.position.y + 64.0), "+%d ALTIN" % shown, 30, Color(1.0, 0.88, 0.4), Color(0.05, 0.03, 0.1, 0.95), 5)
	var sub := "TOPLAM: %d ALTIN" % Shop.coins
	if result_doubled:
		sub = "2X ALINDI  •  TOPLAM: %d ALTIN" % Shop.coins
	var sub_size := 13
	if DrawUtil.text_width(f_ui, sub, sub_size) > card.size.x - 90.0:
		sub_size = 11
	DrawUtil.text(self, f_ui, Vector2(tx, card.position.y + 88.0), sub, sub_size, Color(0.55, 1.0, 0.68) if result_doubled else Color(0.82, 0.78, 0.95, 0.9))
	# Ödüllü reklam düğmesi
	var ad_rect := Rect2(cx + 210.0, off.y + 486.0, 330.0, 62.0)
	if result_doubled:
		DrawUtil.rr(self, ad_rect, 20.0, Color(0.12, 0.3, 0.2, 0.9))
		DrawUtil.rr_outline(self, ad_rect, 20.0, Color(0.5, 1.0, 0.62, 0.85), 2.4)
		DrawUtil.text_cv(self, f_ui, ad_rect.position.x + 165.0, ad_rect.position.y + 32.0, "2X ALTIN ALINDI", 20, Color(0.7, 1.0, 0.8))
	elif result_ad_waiting:
		DrawUtil.rr(self, ad_rect, 20.0, Color(0.14, 0.11, 0.27, 0.92))
		DrawUtil.rr_outline(self, ad_rect, 20.0, Color(0.75, 0.62, 1.0, 0.6), 2.2)
		DrawUtil.text_cv(self, f_ui, ad_rect.position.x + 165.0, ad_rect.position.y + 32.0, "REKLAM AÇILIYOR...", 20, Color(1.0, 0.94, 0.82, 0.9))
	elif result_ad_ready:
		_draw_button(ad_rect, "REKLAM İZLE  •  2X ALTIN", "double", "", true, f_ui, 21)
		_register(ad_rect, "double")
	elif Ads.is_enabled():
		# Reklam desteklenen cihazda (Android) hazır değilse sebebiyle birlikte bilgi ver.
		var rs := Ads.rewarded_status()
		var txt := "2X ALTIN İÇİN REKLAM: " + rs
		var tcol := Color(1.0, 0.6, 0.55, 0.9) if rs.begins_with("HATA") else Color(0.8, 0.76, 0.95, 0.65)
		var tsize := 12
		if DrawUtil.text_width(f_ui, txt, tsize) > ad_rect.size.x - 12.0:
			tsize = 10
		DrawUtil.text_c(self, f_ui, ad_rect.position.x + 165.0, ad_rect.position.y + 32.0, txt, tsize, tcol)
