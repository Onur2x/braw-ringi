class_name DrawUtil
extends RefCounted
## Tüm arayüz ve efektler için ortak vektör çizim yardımcıları.
## Harici görsel yok: her şey Godot'nun _draw() komutlarıyla çizilir.

const FONT_DISPLAY_PATH := "res://assets/fonts/Bangers-Regular.ttf"
const FONT_UI_PATH := "res://assets/fonts/RussoOne-Regular.ttf"

static var _font_display: Font
static var _font_ui: Font


static func font_display() -> Font:
	if _font_display == null:
		_font_display = _load_font(FONT_DISPLAY_PATH)
	return _font_display


static func font_ui() -> Font:
	if _font_ui == null:
		_font_ui = _load_font(FONT_UI_PATH)
	return _font_ui


static func _load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Font:
			return res
	if FileAccess.file_exists(path):
		var ff := FontFile.new()
		if ff.load_dynamic_font(path) == OK:
			return ff
	return ThemeDB.fallback_font


# ---------------------------------------------------------------- şekiller

static func rr_points(rect: Rect2, radius: float, steps: int = 5) -> PackedVector2Array:
	var r := clampf(radius, 0.0, minf(rect.size.x, rect.size.y) * 0.5)
	var pts := PackedVector2Array()
	if r <= 0.05:
		pts.append(rect.position)
		pts.append(Vector2(rect.end.x, rect.position.y))
		pts.append(rect.end)
		pts.append(Vector2(rect.position.x, rect.end.y))
		return pts
	var corners := [
		[rect.end.x - r, rect.position.y + r, -PI * 0.5],       # sağ üst
		[rect.end.x - r, rect.end.y - r, 0.0],                  # sağ alt
		[rect.position.x + r, rect.end.y - r, PI * 0.5],        # sol alt
		[rect.position.x + r, rect.position.y + r, PI],         # sol üst
	]
	for c in corners:
		for i in range(steps + 1):
			var a: float = float(c[2]) + (PI * 0.5) * float(i) / float(steps)
			pts.append(Vector2(float(c[0]) + cos(a) * r, float(c[1]) + sin(a) * r))
	return pts


static func rr(ci: CanvasItem, rect: Rect2, radius: float, color: Color) -> void:
	ci.draw_colored_polygon(rr_points(rect, radius), color)


static func rr_outline(ci: CanvasItem, rect: Rect2, radius: float, color: Color, width: float = 2.0) -> void:
	var pts := rr_points(rect, radius)
	if pts.size() < 3:
		return
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	ci.draw_polyline(closed, color, width, true)


static func rr_top_only(ci: CanvasItem, rect: Rect2, radius: float, color: Color) -> void:
	# Üst köşeleri yuvarlak, alt köşeleri düz (kartlar, paneller için).
	var r := clampf(radius, 0.0, minf(rect.size.x, rect.size.y))
	var pts := PackedVector2Array()
	for i in range(7):
		var a := PI + (PI * 0.5) * float(i) / 6.0
		pts.append(Vector2(rect.position.x + r + cos(a) * r, rect.position.y + r + sin(a) * r))
	for i in range(7):
		var a := -PI * 0.5 + (PI * 0.5) * float(i) / 6.0
		pts.append(Vector2(rect.end.x - r + cos(a) * r, rect.position.y + r + sin(a) * r))
	pts.append(Vector2(rect.end.x, rect.end.y))
	pts.append(Vector2(rect.position.x, rect.end.y))
	ci.draw_colored_polygon(pts, color)


static func ellipse_points(center: Vector2, rx: float, ry: float, segments: int = 24, rotation: float = 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var cr := cos(rotation)
	var sr := sin(rotation)
	for i in segments:
		var a := TAU * float(i) / float(segments)
		var x := cos(a) * rx
		var y := sin(a) * ry
		pts.append(Vector2(center.x + x * cr - y * sr, center.y + x * sr + y * cr))
	return pts


static func ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, color: Color, segments: int = 24, rotation: float = 0.0) -> void:
	ci.draw_colored_polygon(ellipse_points(center, rx, ry, segments, rotation), color)


static func ellipse_outline(ci: CanvasItem, center: Vector2, rx: float, ry: float, color: Color, width: float = 2.0, segments: int = 24, rotation: float = 0.0) -> void:
	var pts := ellipse_points(center, rx, ry, segments, rotation)
	if pts.size() < 3:
		return
	pts.append(pts[0])
	ci.draw_polyline(pts, color, width, true)


static func arc(ci: CanvasItem, center: Vector2, rx: float, ry: float, from_angle: float, to_angle: float, color: Color, width: float = 2.0, segments: int = 16) -> void:
	if segments < 2:
		return
	var pts := PackedVector2Array()
	for i in range(segments + 1):
		var a := lerpf(from_angle, to_angle, float(i) / float(segments))
		pts.append(Vector2(center.x + cos(a) * rx, center.y + sin(a) * ry))
	ci.draw_polyline(pts, color, width, true)


static func poly(ci: CanvasItem, pts: PackedVector2Array, color: Color) -> void:
	if pts.size() >= 3:
		ci.draw_colored_polygon(pts, color)


static func poly_outline(ci: CanvasItem, pts: PackedVector2Array, color: Color, width: float = 2.0) -> void:
	if pts.size() < 2:
		return
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	ci.draw_polyline(closed, color, width, true)


static func line(ci: CanvasItem, a: Vector2, b: Vector2, color: Color, width: float = 2.0) -> void:
	ci.draw_line(a, b, color, width, true)


static func star_points(center: Vector2, outer: float, inner: float, points: int = 5, rotation: float = -PI * 0.5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in points * 2:
		var a := rotation + PI * float(i) / float(points)
		var r := outer if i % 2 == 0 else inner
		pts.append(Vector2(center.x + cos(a) * r, center.y + sin(a) * r))
	return pts


static func panel(ci: CanvasItem, rect: Rect2, radius: float, bg: Color, border: Color, border_width: float = 2.0, shadow: bool = true, shadow_offset: Vector2 = Vector2(0, 6)) -> void:
	if shadow:
		rr(ci, Rect2(rect.position + shadow_offset, rect.size), radius, Color(0.0, 0.0, 0.0, 0.35))
	rr(ci, rect, radius, bg)
	if border_width > 0.0 and border.a > 0.0:
		rr_outline(ci, rect, radius, border, border_width)


# ---------------------------------------------------------------- yazı

static func text_width(font: Font, text: String, size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x


## Sol-alt noktadan (baseline) hizalı yazı; istenirse kontur.
static func text(ci: CanvasItem, font: Font, pos: Vector2, string: String, size: int, color: Color, outline_color: Color = Color(0, 0, 0, 0), outline_size: int = 0) -> void:
	if outline_size > 0 and outline_color.a > 0.0:
		ci.draw_string_outline(font, pos, string, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, outline_size, outline_color)
	ci.draw_string(font, pos, string, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


## Yatayda ortalı yazı (baseline = y).
static func text_c(ci: CanvasItem, font: Font, cx: float, baseline: float, string: String, size: int, color: Color, outline_color: Color = Color(0, 0, 0, 0), outline_size: int = 0) -> void:
	var w := text_width(font, string, size)
	text(ci, font, Vector2(cx - w * 0.5, baseline), string, size, color, outline_color, outline_size)


## Yatayda ortalı, dikeyde yaklaşık ortalanmış yazı (kutu içi buton/rozetler).
static func text_cv(ci: CanvasItem, font: Font, cx: float, cy: float, string: String, size: int, color: Color, outline_color: Color = Color(0, 0, 0, 0), outline_size: int = 0) -> void:
	text_c(ci, font, cx, cy + float(size) * 0.36, string, size, color, outline_color, outline_size)


## Kaba "arcade" başlık: kalın dış kontur + gölge + dolgu.
static func text_arcade(ci: CanvasItem, font: Font, cx: float, baseline: float, string: String, size: int, fill: Color, outline: Color, outline_size: int, shadow_depth: float = 6.0) -> void:
	var w := text_width(font, string, size)
	var pos := Vector2(cx - w * 0.5, baseline)
	# gölge
	ci.draw_string_outline(font, pos + Vector2(0.0, shadow_depth), string, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, outline_size, Color(0, 0, 0, 0.55))
	ci.draw_string(font, pos + Vector2(0.0, shadow_depth), string, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, Color(0, 0, 0, 0.55))
	# kontur
	ci.draw_string_outline(font, pos, string, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, outline_size, outline)
	# dolgu
	ci.draw_string(font, pos, string, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, fill)


static func fmt_percent(v: float) -> String:
	return "%d%%" % int(round(v))
