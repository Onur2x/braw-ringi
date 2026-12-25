class_name Hud
extends Control
## Üst bilgi çubuğu: can barları, süper barları, RAUNT/VS göstergesi.
## Tüm çizim _draw() ile yapılır; fare/dokunuş girişini engellemez.

const DESIGN_W := 1280.0
const DESIGN_H := 720.0

var engine: GameEngine
var time: float = 0.0
var show_hud: bool = true

var _hp_display := {true: 100.0, false: 100.0}
var _super_display := {true: 0.0, false: 0.0}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	queue_redraw()


func bind(e: GameEngine) -> void:
	engine = e
	_hp_display = {true: float(EqualStats.MAX_HP), false: float(EqualStats.MAX_HP)}
	_super_display = {true: 0.0, false: 0.0}


func update(delta: float) -> void:
	time += delta
	if engine != null and engine.player != null and engine.opponent != null:
		for f in [engine.player, engine.opponent]:
			var key: bool = f.is_player
			_hp_display[key] = move_toward(float(_hp_display[key]), float(f.hp), 90.0 * delta)
			_super_display[key] = move_toward(float(_super_display[key]), float(f.super_charge), 140.0 * delta)
	queue_redraw()


# ================================================================ ÇİZİM

func _draw() -> void:
	if not show_hud or engine == null or engine.player == null or engine.opponent == null:
		return
	var view := get_viewport_rect().size
	var off := Vector2((view.x - DESIGN_W) * 0.5, (view.y - DESIGN_H) * 0.5)

	_draw_side(off, engine.player, true)
	_draw_side(off, engine.opponent, false)
	_draw_center(off)


func _draw_side(off: Vector2, f: FighterState, is_left: bool) -> void:
	var data := CharacterData.get_char(f.char_key)
	var accent: Color = data["accent"]
	var accent2: Color = data["accent2"]
	var f_disp := DrawUtil.font_display()
	var f_ui := DrawUtil.font_ui()

	var bar_w := 430.0
	var bar_h := 30.0
	var x0 := off.x + 26.0 if is_left else off.x + DESIGN_W - 26.0 - bar_w
	var y0 := off.y + 18.0

	# --- İsim satırı ---
	var short_name := str(data["short"])
	if is_left:
		DrawUtil.text(self, f_disp, Vector2(x0 + 4.0, y0 + 30.0), short_name, 34, Color(1.0, 0.97, 0.9), Color(0.05, 0.03, 0.1, 0.95), 9)
	else:
		DrawUtil.text(self, f_disp, Vector2(x0 + bar_w - 4.0 - DrawUtil.text_width(f_disp, short_name, 34), y0 + 30.0), short_name, 34, Color(1.0, 0.97, 0.9), Color(0.05, 0.03, 0.1, 0.95), 9)

	# Rol etiketi (SEN / RAKİP)
	var tag_text := "SEN" if f.is_player else "RAKİP"
	var tag_col := Color(0.25, 0.85, 1.0) if f.is_player else Color(1.0, 0.42, 0.45)
	var tag_w := 78.0
	var tag_x := (x0 + 8.0) if is_left else (x0 + bar_w - 8.0 - tag_w)
	DrawUtil.rr(self, Rect2(tag_x, y0 - 6.0, tag_w, 24.0), 12.0, Color(0.06, 0.05, 0.12, 0.92))
	DrawUtil.rr_outline(self, Rect2(tag_x, y0 - 6.0, tag_w, 24.0), 12.0, Color(tag_col.r, tag_col.g, tag_col.b, 0.95), 2.0)
	DrawUtil.text_cv(self, f_ui, tag_x + tag_w * 0.5, y0 + 6.0, tag_text, 13, Color(1.0, 1.0, 1.0))

	# --- Can barı ---
	var bar_y := y0 + 40.0
	# Çerçeve + gölge
	DrawUtil.rr(self, Rect2(x0 - 5.0, bar_y - 5.0, bar_w + 10.0, bar_h + 10.0), 16.0, Color(0.04, 0.03, 0.09, 0.92))
	DrawUtil.rr(self, Rect2(x0 - 2.0, bar_y - 2.0, bar_w + 4.0, bar_h + 4.0), 14.0, Color(0.16, 0.13, 0.25))
	# Boş zemin
	DrawUtil.rr(self, Rect2(x0, bar_y, bar_w, bar_h), 12.0, Color(0.11, 0.08, 0.17))
	# Dolgu (yavaşça azalan "hasar izi" + asıl can)
	var shown: float = clampf(float(_hp_display[is_left]) / float(EqualStats.MAX_HP), 0.0, 1.0)
	var actual: float = clampf(float(f.hp) / float(EqualStats.MAX_HP), 0.0, 1.0)
	if shown > actual + 0.002:
		_draw_bar_fill(x0, bar_y, bar_w, bar_h, shown, Color(1.0, 0.95, 0.9, 0.75), is_left)
	if actual > 0.0:
		var low := actual <= 0.3
		var col := accent.lightened(0.18)
		if low:
			var pulse := 0.5 + 0.5 * sin(time * 9.0)
			col = col.lerp(Color(1.0, 0.25, 0.25), 0.45 + 0.35 * pulse)
		var top_col := col.lightened(0.3)
		var bot_col := col.darkened(0.18)
		_draw_bar_fill(x0, bar_y, bar_w, bar_h, actual, bot_col, is_left)
		# üst parlaklık şeridi
		var fill_w := maxf(bar_h, bar_w * actual)
		var fx := x0 if is_left else x0 + bar_w - fill_w
		DrawUtil.rr(self, Rect2(fx + 4.0, bar_y + 3.0, maxf(0.0, fill_w - 8.0), 8.0), 4.0, Color(top_col.r, top_col.g, top_col.b, 0.75))
	# Bölme çizgileri (her 25 can = 1 çeyrek)
	for i in range(1, 4):
		var sx := x0 + bar_w * float(i) / 4.0
		DrawUtil.line(self, Vector2(sx, bar_y + 3.0), Vector2(sx, bar_y + bar_h - 3.0), Color(0.04, 0.03, 0.09, 0.55), 2.0)
	# Can sayısı
	var hp_text := "%d" % f.hp
	DrawUtil.text_cv(self, f_disp, x0 + bar_w * 0.5, bar_y + bar_h * 0.5, hp_text, 24, Color(1.0, 1.0, 1.0), Color(0.05, 0.03, 0.1, 0.95), 7)

	# --- Süper barı ---
	var sup_w := 300.0
	var sup_h := 16.0
	var sup_x := (x0 + 6.0) if is_left else (x0 + bar_w - 6.0 - sup_w)
	var sup_y := bar_y + bar_h + 12.0
	var ready := f.super_ready()
	var super_val: float = clampf(float(_super_display[is_left]) / float(EqualStats.SUPER_MAX), 0.0, 1.0)
	var charge_val: float = clampf(float(f.super_charge) / float(EqualStats.SUPER_MAX), 0.0, 1.0)
	var glow := 0.5 + 0.5 * sin(time * 7.0)

	DrawUtil.rr(self, Rect2(sup_x - 4.0, sup_y - 4.0, sup_w + 8.0, sup_h + 8.0), 12.0, Color(0.04, 0.03, 0.09, 0.92))
	DrawUtil.rr(self, Rect2(sup_x, sup_y, sup_w, sup_h), 8.0, Color(0.12, 0.09, 0.19))

	# Süper dolgusu: hazırlanırken karakter rengi -> altın, hazırken parlayan altın
	var fill_col := accent.lerp(accent2, 0.45 + 0.4 * charge_val)
	if ready:
		fill_col = Color(1.0, 0.86, 0.25).lerp(Color(1.0, 1.0, 0.75), glow * 0.6)
	if super_val > 0.0:
		DrawUtil.rr(self, Rect2(sup_x, sup_y, sup_w, sup_h), 8.0, Color(0.06, 0.04, 0.1, 0.0))
		_draw_bar_fill(sup_x, sup_y, sup_w, sup_h, super_val, fill_col, is_left)
		var sfill_w := maxf(sup_h, sup_w * super_val)
		var sfx := sup_x if is_left else sup_x + sup_w - sfill_w
		DrawUtil.rr(self, Rect2(sfx + 3.0, sup_y + 2.5, maxf(0.0, sfill_w - 6.0), 4.5), 2.2, Color(1.0, 1.0, 1.0, 0.5))
	# Çeyrek işaretleri (her yumruk %25)
	for i in range(1, 4):
		var qx := sup_x + sup_w * float(i) / 4.0
		DrawUtil.line(self, Vector2(qx, sup_y + 2.0), Vector2(qx, sup_y + sup_h - 2.0), Color(0.04, 0.03, 0.09, 0.6), 2.0)

	if ready:
		# Hazırken dış halka parlar
		DrawUtil.rr_outline(self, Rect2(sup_x - 4.0, sup_y - 4.0, sup_w + 8.0, sup_h + 8.0), 12.0, Color(1.0, 0.9, 0.35, 0.55 + 0.45 * glow), 3.0)
		# Kıvılcımlar
		for k in 5:
			var ph := fmod(time * 1.4 + float(k) * 0.21 + (0.0 if is_left else 0.4), 1.0)
			var px := sup_x + sup_w * (0.1 + 0.2 * float(k)) + sin(time * 5.0 + float(k)) * 8.0
			var py := sup_y - 4.0 - ph * 16.0
			DrawUtil.poly(self, DrawUtil.star_points(Vector2(px, py), 6.0 * (1.0 - ph) + 2.0, 2.3, 4, time * 2.0 + float(k)), Color(1.0, 0.92, 0.45, 0.95 * (1.0 - ph)))
		var lbl := "SÜPER HAZIR!"
		var lx := (sup_x + 8.0) if is_left else (sup_x + sup_w - 8.0 - DrawUtil.text_width(f_ui, lbl, 15))
		DrawUtil.text(self, f_ui, Vector2(lx, sup_y + 38.0), lbl, 15, Color(1.0, 0.9, 0.4, 0.75 + 0.25 * glow), Color(0.05, 0.03, 0.1, 0.95), 5)
	else:
		var pct_text := "%d%%" % f.super_charge
		var py2 := sup_y + sup_h + 20.0
		if is_left:
			DrawUtil.text(self, f_ui, Vector2(sup_x + 2.0, py2), "SÜPER", 13, Color(0.82, 0.78, 0.95, 0.9), Color(0.05, 0.03, 0.1, 0.9), 4)
			DrawUtil.text(self, f_ui, Vector2(sup_x + sup_w - 2.0 - DrawUtil.text_width(f_ui, pct_text, 14), py2), pct_text, 14, Color(1.0, 0.9, 0.6, 0.95), Color(0.05, 0.03, 0.1, 0.9), 4)
		else:
			DrawUtil.text(self, f_ui, Vector2(sup_x + sup_w - 2.0 - DrawUtil.text_width(f_ui, "SÜPER", 13), py2), "SÜPER", 13, Color(0.82, 0.78, 0.95, 0.9), Color(0.05, 0.03, 0.1, 0.9), 4)
			DrawUtil.text(self, f_ui, Vector2(sup_x + 2.0, py2), pct_text, 14, Color(1.0, 0.9, 0.6, 0.95), Color(0.05, 0.03, 0.1, 0.9), 4)


func _draw_bar_fill(x: float, y: float, w: float, h: float, fraction: float, color: Color, fill_from_left: bool) -> void:
	var fw := clampf(w * fraction, h, w)
	var fx := x if fill_from_left else x + w - fw
	DrawUtil.rr(self, Rect2(fx, y, fw, h), clampf(h * 0.5, 4.0, 10.0), color)


func _draw_center(off: Vector2) -> void:
	var f_disp := DrawUtil.font_display()
	var f_ui := DrawUtil.font_ui()
	var cx := off.x + DESIGN_W * 0.5
	var top := off.y + 18.0

	# RAUNT + zorluk rozeti ("RAUNT 1  •  NORMAL" … "RAUNT 1  •  EFSANE")
	var lv: int = engine.difficulty_level
	var badge_text := "RAUNT 1  •  " + Difficulty.label(lv)
	var badge_w := maxf(152.0, DrawUtil.text_width(f_ui, badge_text, 13) + 34.0)
	DrawUtil.rr(self, Rect2(cx - badge_w * 0.5, top - 4.0, badge_w, 26.0), 13.0, Color(0.05, 0.04, 0.11, 0.92))
	DrawUtil.rr_outline(self, Rect2(cx - badge_w * 0.5, top - 4.0, badge_w, 26.0), 13.0, Color(1.0, 0.82, 0.3, 0.9), 2.0)
	var badge_col := Color(1.0, 0.9, 0.65)
	if lv >= 9:
		badge_col = Color(1.0, 0.55, 0.45)
	elif lv >= 3:
		badge_col = Color(1.0, 0.76, 0.42)
	DrawUtil.text_cv(self, f_ui, cx, top + 9.0, badge_text, 13, badge_col)

	# VS madalyonu
	var cy := top + 72.0
	DrawUtil.ellipse(self, Vector2(cx, cy + 4.0), 44.0, 40.0, Color(0.0, 0.0, 0.0, 0.35), 26)
	DrawUtil.ellipse(self, Vector2(cx, cy), 42.0, 38.0, Color(0.06, 0.05, 0.13), 26)
	DrawUtil.ellipse_outline(self, Vector2(cx, cy), 42.0, 38.0, Color(1.0, 0.82, 0.3), 4.0, 26)
	DrawUtil.ellipse_outline(self, Vector2(cx, cy), 34.0, 30.0, Color(1.0, 0.82, 0.3, 0.35), 2.0, 22)
	DrawUtil.text_cv(self, f_disp, cx, cy - 1.0, "VS", 40, Color(1.0, 0.9, 0.5), Color(0.35, 0.1, 0.4), 9)
	# Yan kanatlar
	for side in [-1.0, 1.0]:
		DrawUtil.poly(self, PackedVector2Array([
			Vector2(cx + side * 46.0, cy - 12.0), Vector2(cx + side * 84.0, cy - 22.0),
			Vector2(cx + side * 76.0, cy), Vector2(cx + side * 84.0, cy + 22.0), Vector2(cx + side * 46.0, cy + 12.0),
		]), Color(1.0, 0.82, 0.3, 0.85))
		DrawUtil.poly(self, PackedVector2Array([
			Vector2(cx + side * 54.0, cy - 7.0), Vector2(cx + side * 74.0, cy - 13.0),
			Vector2(cx + side * 68.0, cy), Vector2(cx + side * 74.0, cy + 13.0), Vector2(cx + side * 54.0, cy + 7.0),
		]), Color(0.06, 0.05, 0.13, 0.9))
