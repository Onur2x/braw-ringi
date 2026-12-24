class_name TouchControls
extends Control
## Dokunmatik + fare kontrolleri (çoklu dokunuş destekli).
## Sol alt: ◀ ▶ (basılı tut) • Sağ alt: ZIPLA/ÇARP, YUMRUK, SÜPER!
## Kenar tetiklemeli düğmeler sinyal yollar; basılı tutulan yönler move_dir'dan okunur.

signal punch_pressed
signal jump_pressed
signal super_pressed

const DESIGN_W := 1280.0
const DESIGN_H := 720.0

var enabled: bool = false
var engine: GameEngine
var time: float = 0.0
var move_dir: int = 0

var _pointers: Dictionary = {}   # pointer id (int; fare = -1) -> {"hold": String, "dir": int}
var _flash: Dictionary = {}      # düğme id -> kalan parlama süresi
var _hover_id: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		_pointers.clear()
		move_dir = 0
		_hover_id = ""
		for k in _flash.keys():
			_flash[k] = 0.0
	queue_redraw()


func update(delta: float) -> void:
	time += delta
	for k in _flash.keys():
		_flash[k] = maxf(0.0, float(_flash[k]) - delta)
	queue_redraw()


# ---------------------------------------------------------------- düzen

func _layout() -> Dictionary:
	var view := get_viewport_rect().size
	var off := Vector2((view.x - DESIGN_W) * 0.5, (view.y - DESIGN_H) * 0.5)
	var bottom := off.y + DESIGN_H - 20.0
	var hold := 102.0
	var left_rect := Rect2(off.x + 24.0, bottom - hold, hold, hold)
	var right_rect := Rect2(left_rect.end.x + 14.0, bottom - hold, hold, hold)
	var punch_rect := Rect2(off.x + DESIGN_W - 24.0 - 140.0, bottom - 104.0, 140.0, 104.0)
	var jump_rect := Rect2(punch_rect.position.x - 14.0 - 106.0, bottom - 104.0, 106.0, 104.0)
	var super_rect := Rect2(punch_rect.position.x, punch_rect.position.y - 12.0 - 84.0, 140.0, 84.0)
	return {
		"left": left_rect, "right": right_rect, "jump": jump_rect,
		"punch": punch_rect, "super": super_rect,
	}


func _hit(pos: Vector2) -> String:
	var rects := _layout()
	for id in ["super", "punch", "jump", "right", "left"]:
		var r: Rect2 = rects[id]
		# Dokunmatik için biraz genişletilmiş isabet alanı
		if r.grow(6.0).has_point(pos):
			return id
	return ""


# ---------------------------------------------------------------- giriş

func _input(event: InputEvent) -> void:
	if not enabled or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_pointer_down(event.index, event.position)
		else:
			_pointer_up(event.index)
	elif event is InputEventScreenDrag:
		_pointer_move(event.index, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pointer_down(-1, event.position)
		else:
			_pointer_up(-1)
	elif event is InputEventMouseMotion:
		_pointer_move(-1, event.position)


func _pointer_down(id: int, pos: Vector2) -> void:
	var hit := _hit(pos)
	if hit == "":
		return
	match hit:
		"left", "right":
			var d := -1 if hit == "left" else 1
			_pointers[id] = {"hold": hit, "dir": d}
			_recompute_move()
		"jump":
			_flash["jump"] = 0.22
			Sound.play("click", -4.0, 1.25)
			jump_pressed.emit()
		"punch":
			_flash["punch"] = 0.22
			Sound.play("click", -4.0, 1.0)
			punch_pressed.emit()
		"super":
			_flash["super"] = 0.26
			Sound.play("click", -4.0, 0.85)
			super_pressed.emit()


func _pointer_up(id: int) -> void:
	if _pointers.has(id):
		_pointers.erase(id)
		_recompute_move()


func _pointer_move(id: int, pos: Vector2) -> void:
	# Basılı tutulan yön parmağı sürüklenince diğer yön düğmesine geçebilir.
	if not _pointers.has(id):
		if id == -1:
			_hover_id = _hit(pos)
		return
	var p: Dictionary = _pointers[id]
	if str(p["hold"]) == "":
		return
	var hit := _hit(pos)
	if hit == "left" or hit == "right":
		if hit != str(p["hold"]):
			p["hold"] = hit
			p["dir"] = -1 if hit == "left" else 1
			_recompute_move()
	elif hit != "":
		# Parmak yön düğmesinden çıkıp başka düğmeye kaydıysa yönü bırak.
		p["hold"] = ""
		p["dir"] = 0
		_recompute_move()


func _recompute_move() -> void:
	var total := 0
	for id in _pointers:
		total += int(_pointers[id]["dir"])
	move_dir = clampi(total, -1, 1)


## Basılı tutulan düğmeler (görsel için).
func _is_held(btn: String) -> bool:
	for id in _pointers:
		if str(_pointers[id]["hold"]) == btn:
			return true
	return false


# ---------------------------------------------------------------- çizim

func _draw() -> void:
	if not enabled:
		return
	var rects := _layout()
	var f_disp := DrawUtil.font_display()
	var f_ui := DrawUtil.font_ui()

	# --- Yön düğmeleri ---
	for id in ["left", "right"]:
		var r: Rect2 = rects[id]
		var held: bool = _is_held(id)
		var hot: bool = held or _hover_id == id
		var cy := r.position.y + r.size.y * 0.5
		var cx := r.position.x + r.size.x * 0.5
		var cy_off := 2.0 if held else 0.0
		DrawUtil.rr(self, Rect2(r.position + Vector2(0.0, 6.0), r.size), 26.0, Color(0.0, 0.0, 0.0, 0.3))
		var base := Color(0.10, 0.09, 0.2, 0.82) if not held else Color(0.2, 0.19, 0.36, 0.94)
		if hot and not held:
			base = Color(0.14, 0.13, 0.27, 0.88)
		DrawUtil.rr(self, Rect2(r.position + Vector2(0.0, cy_off), r.size), 26.0, base)
		var oc := Color(0.45, 0.85, 1.0, 0.55) if not held else Color(0.7, 0.95, 1.0, 1.0)
		DrawUtil.rr_outline(self, Rect2(r.position + Vector2(0.0, cy_off), r.size), 26.0, oc, 3.0)
		# ok üçgeni
		var dir := -1.0 if id == "left" else 1.0
		var col := Color(0.92, 0.96, 1.0, 0.95) if not held else Color(1.0, 1.0, 1.0, 1.0)
		DrawUtil.poly(self, PackedVector2Array([
			Vector2(cx + dir * 22.0, cy + cy_off - 2.0),
			Vector2(cx - dir * 14.0, cy + cy_off - 26.0),
			Vector2(cx - dir * 14.0, cy + cy_off + 22.0),
		]), Color(0.0, 0.0, 0.0, 0.35))
		DrawUtil.poly(self, PackedVector2Array([
			Vector2(cx + dir * 20.0, cy + cy_off),
			Vector2(cx - dir * 16.0, cy + cy_off - 24.0),
			Vector2(cx - dir * 16.0, cy + cy_off + 24.0),
		]), col)
		# alt ışık çizgisi
		DrawUtil.rr(self, Rect2(r.position.x + 18.0 + cy_off * 0.0, r.end.y + cy_off - 12.0, r.size.x - 36.0, 4.0), 2.0, Color(0.45, 0.85, 1.0, 0.45))

	# --- ZIPLA / ÇARP ---
	_draw_action_button("jump", rects["jump"], 24.0, f_disp, f_ui)
	# --- YUMRUK ---
	_draw_action_button("punch", rects["punch"], 24.0, f_disp, f_ui)
	# --- SÜPER ---
	_draw_action_button("super", rects["super"], 22.0, f_disp, f_ui)


func _draw_action_button(id: String, r: Rect2, radius: float, f_disp: Font, f_ui: Font) -> void:
	var flash := float(_flash.get(id, 0.0))
	var pressed := flash > 0.0
	var cy_off := 3.0 if pressed else 0.0
	var rr := Rect2(r.position + Vector2(0.0, cy_off), r.size)
	var cx := r.position.x + r.size.x * 0.5
	var cy := r.position.y + r.size.y * 0.5

	var base := Color(0.1, 0.09, 0.2, 0.82)
	var outline := Color(1.0, 1.0, 1.0, 0.5)
	var label := ""
	var sub := ""
	var glow := 0.0
	var top_fill := 0.0      # süper barı dolgusu (0..1)

	match id:
		"punch":
			base = Color(0.5, 0.13, 0.18, 0.86)
			outline = Color(1.0, 0.5, 0.45, 0.9)
			label = "YUMRUK"
			sub = "%d HASAR" % EqualStats.PUNCH_DAMAGE
		"jump":
			var airborne := engine != null and engine.player != null and not engine.player.is_grounded
			if airborne:
				base = Color(0.55, 0.26, 0.08, 0.9)
				outline = Color(1.0, 0.72, 0.32, 0.95)
				label = "ÇARP!"
				sub = "%d HASAR" % EqualStats.SLAM_DAMAGE
				glow = 0.35 + 0.2 * sin(time * 12.0)
			else:
				base = Color(0.08, 0.38, 0.36, 0.86)
				outline = Color(0.4, 0.95, 0.85, 0.9)
				label = "ZIPLA"
				sub = "HAVADA: ÇARP"
		"super":
			var charge := 0.0
			if engine != null and engine.player != null:
				charge = clampf(float(engine.player.super_charge) / float(EqualStats.SUPER_MAX), 0.0, 1.0)
			top_fill = charge
			if charge >= 1.0:
				glow = 0.5 + 0.5 * sin(time * 7.5)
				base = Color(0.55, 0.38, 0.08).lerp(Color(0.85, 0.62, 0.12), glow)
				outline = Color(1.0, 0.95, 0.55, 0.95 + 0.05 * glow)
				label = "SÜPER!"
				sub = "%d HASAR  •  HAZIR" % EqualStats.SUPER_DAMAGE
			else:
				base = Color(0.26, 0.14, 0.42, 0.86)
				outline = Color(0.72, 0.5, 1.0, 0.75)
				label = "SÜPER!"
				sub = "%" + str(int(round(charge * 100.0))) + "  •  " + str(int(ceil(float(EqualStats.SUPER_MAX) / float(EqualStats.SUPER_GAIN_PER_HIT)))) + " VURUŞ"

	if pressed:
		base = base.lightened(0.25)
		outline = outline.lightened(0.2)

	# Gölge + gövde
	DrawUtil.rr(self, Rect2(r.position + Vector2(0.0, 6.0), r.size), radius, Color(0.0, 0.0, 0.0, 0.32))
	if glow > 0.0:
		DrawUtil.rr(self, Rect2(r.position - Vector2(5.0, 5.0), r.size + Vector2(10.0, 10.0)), radius + 5.0, Color(1.0, 0.85, 0.35, 0.18 + 0.16 * glow))
	DrawUtil.rr(self, rr, radius, base)

	# Süper barı dolgusu düğmenin içinde (alttan yukarı)
	if id == "super" and top_fill > 0.0 and top_fill < 1.0:
		var fill_h := (r.size.y - 8.0) * top_fill
		var fill_rect := Rect2(rr.position.x + 4.0, rr.end.y - 4.0 - fill_h, r.size.x - 8.0, fill_h)
		DrawUtil.rr(self, fill_rect, radius - 5.0, Color(0.72, 0.5, 1.0, 0.38))
		DrawUtil.line(self, Vector2(fill_rect.position.x + 6.0, fill_rect.position.y), Vector2(fill_rect.end.x - 6.0, fill_rect.position.y), Color(0.95, 0.85, 1.0, 0.85), 2.5)

	DrawUtil.rr_outline(self, rr, radius, outline, 3.0 if glow <= 0.0 else 4.0)

	# İkon
	var icon_y := rr.position.y + 26.0
	match id:
		"punch":
			# yumruk ikonu: yuvarlak el + parmak çizgileri
			DrawUtil.rr(self, Rect2(cx - 15.0, icon_y - 11.0, 30.0, 24.0), 9.0, Color(0.96, 0.86, 0.72))
			DrawUtil.rr_outline(self, Rect2(cx - 15.0, icon_y - 11.0, 30.0, 24.0), 9.0, Color(0.1, 0.06, 0.1, 0.85), 2.5)
			for k in 3:
				DrawUtil.line(self, Vector2(cx - 7.0 + float(k) * 7.0, icon_y - 11.0), Vector2(cx - 7.0 + float(k) * 7.0, icon_y - 3.0), Color(0.1, 0.06, 0.1, 0.6), 2.0)
			DrawUtil.line(self, Vector2(cx - 13.0, icon_y + 3.0), Vector2(cx + 11.0, icon_y + 3.0), Color(0.1, 0.06, 0.1, 0.5), 2.0)
		"jump":
			var airborne := engine != null and engine.player != null and not engine.player.is_grounded
			if airborne:
				# aşağı ok + çarpma çizgileri
				DrawUtil.poly(self, PackedVector2Array([Vector2(cx, icon_y + 12.0), Vector2(cx - 15.0, icon_y - 6.0), Vector2(cx + 15.0, icon_y - 6.0)]), Color(1.0, 0.9, 0.6))
				DrawUtil.line(self, Vector2(cx, icon_y - 12.0), Vector2(cx, icon_y - 2.0), Color(1.0, 0.9, 0.6, 0.8), 4.0)
				DrawUtil.line(self, Vector2(cx - 20.0, icon_y + 14.0), Vector2(cx + 20.0, icon_y + 14.0), Color(1.0, 0.9, 0.6, 0.8), 3.0)
			else:
				# yukarı ok
				DrawUtil.poly(self, PackedVector2Array([Vector2(cx, icon_y - 14.0), Vector2(cx - 15.0, icon_y + 4.0), Vector2(cx + 15.0, icon_y + 4.0)]), Color(0.85, 1.0, 0.97))
				DrawUtil.line(self, Vector2(cx, icon_y + 4.0), Vector2(cx, icon_y + 12.0), Color(0.85, 1.0, 0.97, 0.85), 5.0)
		"super":
			# yıldız
			var star_col := Color(1.0, 0.95, 0.6) if top_fill >= 1.0 else Color(0.88, 0.78, 1.0, 0.9)
			DrawUtil.poly(self, DrawUtil.star_points(Vector2(cx, icon_y), 15.0, 6.5, 5, -PI * 0.5 + sin(time * 3.0) * 0.15), star_col)

	# Yazılar
	var label_y := rr.end.y - 30.0
	DrawUtil.text_c(self, f_disp, cx, label_y, label, 30 if id != "super" else 28, Color(1.0, 0.98, 0.94), Color(0.06, 0.04, 0.11, 0.95), 7)
	DrawUtil.text_c(self, f_ui, cx, rr.end.y - 10.0, sub, 11, Color(1.0, 1.0, 1.0, 0.82), Color(0.06, 0.04, 0.11, 0.9), 4)
