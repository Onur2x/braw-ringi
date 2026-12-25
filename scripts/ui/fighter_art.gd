class_name FighterArt
extends RefCounted
## Tüm güreşçiler tek bir ortak gövde iskeletiyle çizilir (eşit güç = eşit duruş!).
## Karaktere özel olan tek şey kıyafet, saç, maske, aksesuar ve renklerdir.
## Çizim yerel koordinatta yapılır: (0,0) = ayak tabanı, yukarı = -y, yön = +x.
## Dışa açık tek çağrı: FighterArt.draw_fighter(...)

const INK := Color(0.07, 0.05, 0.11)
const HEAD_POS := Vector2(2.0, -73.0)

const LOOKS := {
	"rhea": {
		"skin": Color(0.93, 0.75, 0.64), "torso": Color(0.13, 0.11, 0.17), "sleeve": Color(0.13, 0.11, 0.17),
		"glove": Color(0.93, 0.75, 0.64), "wrist": Color(0.08, 0.07, 0.11), "leg": Color(0.10, 0.09, 0.13),
		"boot": Color(0.05, 0.05, 0.07), "accent": Color(0.62, 0.36, 0.95), "accent2": Color(0.94, 0.74, 0.25),
		"boot_accent": Color(0.62, 0.36, 0.95), "short_sleeve": false,
	},
	"iosky": {
		"skin": Color(0.95, 0.79, 0.67), "torso": Color(0.72, 0.11, 0.15), "sleeve": Color(0.95, 0.79, 0.67),
		"glove": Color(0.95, 0.79, 0.67), "wrist": Color(0.09, 0.08, 0.12), "leg": Color(0.09, 0.08, 0.12),
		"boot": Color(0.07, 0.06, 0.09), "accent": Color(0.13, 0.83, 0.93), "accent2": Color(0.94, 0.74, 0.27),
		"boot_accent": Color(0.94, 0.74, 0.27), "short_sleeve": false,
	},
	"cena": {
		"skin": Color(0.80, 0.57, 0.39), "torso": Color(0.16, 0.72, 0.27), "sleeve": Color(0.16, 0.72, 0.27),
		"glove": Color(0.80, 0.57, 0.39), "wrist": Color(0.16, 0.72, 0.27), "leg": Color(0.80, 0.57, 0.39),
		"boot": Color(0.96, 0.96, 0.97), "accent": Color(0.20, 0.82, 0.30), "accent2": Color(1.0, 0.84, 0.16),
		"boot_accent": Color(0.20, 0.82, 0.30), "short_sleeve": true,
	},
	"undertaker": {
		"skin": Color(0.86, 0.83, 0.79), "torso": Color(0.09, 0.08, 0.12), "sleeve": Color(0.09, 0.08, 0.12),
		"glove": Color(0.50, 0.30, 0.90), "wrist": Color(0.40, 0.24, 0.76), "leg": Color(0.08, 0.07, 0.11),
		"boot": Color(0.04, 0.04, 0.06), "accent": Color(0.55, 0.34, 0.97), "accent2": Color(0.62, 0.64, 0.70),
		"boot_accent": Color(0.45, 0.28, 0.80), "short_sleeve": false,
	},
	"rey": {
		"skin": Color(0.87, 0.67, 0.51), "torso": Color(0.87, 0.67, 0.51), "sleeve": Color(0.87, 0.67, 0.51),
		"glove": Color(0.87, 0.67, 0.51), "wrist": Color(0.86, 0.16, 0.2), "leg": Color(0.82, 0.15, 0.18),
		"boot": Color(0.96, 0.96, 0.97), "accent": Color(0.23, 0.51, 0.96), "accent2": Color(1.0, 0.80, 0.25),
		"boot_accent": Color(1.0, 0.80, 0.25), "short_sleeve": false,
	},
	"dominik": {
		"skin": Color(0.85, 0.63, 0.47), "torso": Color(0.85, 0.63, 0.47), "sleeve": Color(0.85, 0.63, 0.47),
		"glove": Color(0.85, 0.63, 0.47), "wrist": Color(0.82, 0.82, 0.86), "leg": Color(0.11, 0.09, 0.14),
		"boot": Color(0.07, 0.06, 0.09), "accent": Color(0.68, 0.38, 0.96), "accent2": Color(0.33, 0.18, 0.54),
		"boot_accent": Color(0.45, 0.26, 0.72), "short_sleeve": false,
	},
}


static func _c(col: Color, flash: float) -> Color:
	return col.lerp(Color(1.0, 1.0, 1.0), clampf(flash, 0.0, 1.0) * 0.78)


static func _palette(look: Dictionary, flash: float) -> Dictionary:
	var pal := {}
	for k in look:
		if look[k] is Color:
			pal[k] = _c(look[k], flash)
	return pal


## Dünya koordinatında (pos = ayak tabanı) güreşçiyi çizer ve transform'u sıfırlar.
static func draw_fighter(ci: CanvasItem, key: String, pos: Vector2, facing: int, px_scale: float, opts: Dictionary = {}) -> void:
	ci.draw_set_transform(pos, 0.0, Vector2(float(facing) * px_scale, px_scale))
	_draw_local(ci, key, opts)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Çağıranın kurduğu transform içinde (yerel koordinatta) güreşçiyi çizer.
## Nakavt yatışı gibi özel pozlar ArenaView tarafından bu yolla çizilir.
static func draw_local(ci: CanvasItem, key: String, opts: Dictionary = {}) -> void:
	_draw_local(ci, key, opts)


static func _draw_local(ci: CanvasItem, key: String, opts: Dictionary) -> void:
	var cosmetic := str(opts.get("cosmetic", ""))
	var look: Dictionary = LOOKS.get(key, LOOKS["rhea"])
	if cosmetic == "gold":
		look = _gold_look(look)
	var flash := clampf(float(opts.get("flash", 0.0)), 0.0, 1.0)
	var pal := _palette(look, flash)
	# Kozmetikler yalnızca görünümdür; duruş, boyut ve hareket değişmez.
	if cosmetic == "chair":
		_cosmetic_chair(ci, flash)
	_back_layer(ci, key, pal, opts)
	_legs(ci, key, pal, look, opts)
	_torso(ci, key, pal, look, opts)
	_arm(ci, key, pal, look, opts, false)
	_head(ci, key, pal, look, opts)
	_arm(ci, key, pal, look, opts, true)
	if cosmetic == "armor":
		_cosmetic_armor(ci, flash)
	elif cosmetic == "belt":
		_cosmetic_belt(ci, flash)


## "Altın Seri" kostümü: siyah-altın palet (taban görünümün renkleri değiştirilir).
static func _gold_look(base: Dictionary) -> Dictionary:
	var look := base.duplicate()
	look["torso"] = Color(0.10, 0.09, 0.13)
	look["sleeve"] = Color(0.10, 0.09, 0.13)
	look["leg"] = Color(0.08, 0.07, 0.11)
	look["wrist"] = Color(0.14, 0.12, 0.08)
	look["boot"] = Color(0.88, 0.70, 0.24)
	look["boot_accent"] = Color(1.0, 0.93, 0.62)
	look["glove"] = Color(0.92, 0.76, 0.32)
	look["accent"] = Color(1.0, 0.80, 0.26)
	look["accent2"] = Color(1.0, 0.94, 0.68)
	return look


static func _gold(c: Color, flash: float) -> Color:
	return _c(c, flash)


## Sırtındaki katlanır çelik sandalye (gövdenin arkasında çizilir).
static func _cosmetic_chair(ci: CanvasItem, flash: float) -> void:
	var steel := _gold(Color(0.72, 0.74, 0.80), flash)
	var light := _gold(Color(0.90, 0.92, 0.96), flash)
	# Arka dayama
	DrawUtil.rr(ci, Rect2(-17.0, -126.0, 34.0, 38.0), 6.0, INK)
	DrawUtil.rr(ci, Rect2(-14.0, -123.0, 28.0, 32.0), 4.0, steel)
	DrawUtil.rr(ci, Rect2(-10.0, -118.0, 20.0, 4.0), 2.0, light)
	DrawUtil.rr(ci, Rect2(-10.0, -104.0, 20.0, 4.0), 2.0, light)
	# Oturak
	DrawUtil.rr(ci, Rect2(-24.0, -92.0, 48.0, 11.0), 4.0, INK)
	DrawUtil.rr(ci, Rect2(-21.0, -90.0, 42.0, 7.0), 3.0, steel)
	# Bacaklar
	DrawUtil.line(ci, Vector2(-18.0, -82.0), Vector2(-24.0, -22.0), INK, 5.0)
	DrawUtil.line(ci, Vector2(-18.0, -82.0), Vector2(-24.0, -22.0), steel, 3.0)
	DrawUtil.line(ci, Vector2(18.0, -82.0), Vector2(25.0, -26.0), INK, 5.0)
	DrawUtil.line(ci, Vector2(18.0, -82.0), Vector2(25.0, -26.0), steel, 3.0)
	DrawUtil.line(ci, Vector2(-20.0, -52.0), Vector2(21.0, -48.0), light, 2.0)


## Altın omuz zırhları (göğüs üstünde, kolların önünde).
static func _cosmetic_armor(ci: CanvasItem, flash: float) -> void:
	var gold := _gold(Color(1.0, 0.80, 0.26), flash)
	var light := _gold(Color(1.0, 0.93, 0.62), flash)
	for side in [-1.0, 1.0]:
		var px := -26.5 if side < 0.0 else 13.5
		DrawUtil.rr(ci, Rect2(px - 1.5, -62.0, 19.5, 16.5), 7.0, INK)
		DrawUtil.rr(ci, Rect2(px, -60.5, 16.5, 13.5), 6.0, gold)
		DrawUtil.rr(ci, Rect2(px + 2.0, -59.0, 12.0, 4.0), 2.0, light)
		# diken
		DrawUtil.poly(ci, PackedVector2Array([
			Vector2(px + 8.0 * (1.0 if side > 0.0 else 1.0), -60.0),
			Vector2(px + 8.0, -68.0 + 1.5 * absf(side)),
			Vector2(px + 12.0, -60.0),
		]), gold)


## Şampiyonluk kemeri (bel).
static func _cosmetic_belt(ci: CanvasItem, flash: float) -> void:
	var gold := _gold(Color(1.0, 0.80, 0.24), flash)
	var light := _gold(Color(1.0, 0.94, 0.64), flash)
	var dark := _gold(Color(0.10, 0.07, 0.16), flash)
	DrawUtil.rr(ci, Rect2(-25.0, -37.0, 52.0, 13.0), 5.0, INK)
	DrawUtil.rr(ci, Rect2(-23.0, -35.5, 48.0, 10.0), 4.0, gold)
	DrawUtil.ellipse(ci, Vector2(1.0, -30.5), 11.0, 10.0, INK, 18)
	DrawUtil.ellipse(ci, Vector2(1.0, -30.5), 9.0, 8.0, gold, 18)
	DrawUtil.ellipse(ci, Vector2(1.0, -30.5), 6.0, 5.2, dark, 16)
	DrawUtil.poly(ci, DrawUtil.star_points(Vector2(1.0, -30.5), 4.2, 1.8, 5), light)


# ================================================================ ARKA KATMAN

static func _back_layer(ci: CanvasItem, key: String, pal: Dictionary, opts: Dictionary) -> void:
	var time := float(opts.get("time", 0.0))
	var accent: Color = pal["accent"]
	var accent2: Color = pal["accent2"]
	match key:
		"iosky":
			var sway := sin(time * 5.0 + 0.7) * 2.5
			# --- Pelerin (kırmızı, siyah iç panel, altın şerit) ---
			var cape_out := PackedVector2Array([
				Vector2(-17.0, -58.0), Vector2(-38.0 + sway * 0.5, -34.0), Vector2(-46.0 + sway, -11.0),
				Vector2(-32.0 + sway, -16.0), Vector2(-26.0 + sway, -7.0), Vector2(-12.0, -20.0), Vector2(-6.0, -46.0),
			])
			var cape := PackedVector2Array([
				Vector2(-16.0, -56.0), Vector2(-34.0 + sway * 0.5, -33.0), Vector2(-41.0 + sway, -16.0),
				Vector2(-31.0 + sway, -20.0), Vector2(-25.0 + sway, -12.0), Vector2(-14.0, -23.0), Vector2(-9.0, -45.0),
			])
			DrawUtil.poly(ci, cape_out, INK)
			DrawUtil.poly(ci, cape, Color(0.72, 0.11, 0.15))
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(-20.0 + sway * 0.2, -44.0), Vector2(-33.0 + sway * 0.7, -22.0),
				Vector2(-27.0 + sway * 0.7, -18.0), Vector2(-13.0, -38.0),
			]), Color(0.09, 0.08, 0.12))
			DrawUtil.line(ci, Vector2(-16.0, -56.0), Vector2(-34.0 + sway * 0.5, -33.0), accent2, 2.0)
			DrawUtil.line(ci, Vector2(-34.0 + sway * 0.5, -33.0), Vector2(-41.0 + sway, -16.0), accent2, 2.0)
			# --- Yüksek at kuyruğu: siyah + camgöbeği tutam ---
			var tail := PackedVector2Array([
				Vector2(-10.0, -88.0), Vector2(-27.0 + sway, -92.0), Vector2(-41.0 + sway, -78.0),
				Vector2(-39.0 + sway * 0.8, -60.0), Vector2(-29.0 + sway * 0.5, -48.0),
			])
			ci.draw_polyline(tail, INK, 21.0, true)
			for p in tail:
				ci.draw_circle(p, 10.5, INK)
			var hair := Color(0.07, 0.06, 0.1)
			ci.draw_polyline(tail, hair, 15.0, true)
			for p in tail:
				ci.draw_circle(p, 7.5, hair)
			var streak := PackedVector2Array([
				Vector2(-27.0 + sway, -92.0), Vector2(-41.0 + sway, -78.0),
				Vector2(-39.0 + sway * 0.8, -60.0), Vector2(-29.0 + sway * 0.5, -48.0),
			])
			ci.draw_polyline(streak, accent, 4.6, true)
			ci.draw_circle(tail[4], 3.4, accent.lightened(0.2))
		"undertaker":
			# --- Pardösü etekleri ---
			var coat := Color(0.09, 0.08, 0.12)
			var left_tail := PackedVector2Array([Vector2(-22.0, -36.0), Vector2(-31.0, -8.0), Vector2(-15.0, -2.0), Vector2(-8.0, -34.0)])
			var right_tail := PackedVector2Array([Vector2(16.0, -36.0), Vector2(24.0, -3.0), Vector2(35.0, -10.0), Vector2(25.0, -36.0)])
			for tail in [left_tail, right_tail]:
				var big := PackedVector2Array()
				for p in tail:
					big.append(p + Vector2(0.0, 2.0))
				var c: Vector2 = Vector2.ZERO
				for p in tail:
					c += p
				c /= float(tail.size())
				var out := PackedVector2Array()
				for p in tail:
					out.append(c + (p - c) * 1.09 + Vector2(0.0, 1.5))
				DrawUtil.poly(ci, out, INK)
				DrawUtil.poly(ci, tail, coat)
				DrawUtil.poly_outline(ci, tail, Color(0.24, 0.22, 0.3), 1.6)
				DrawUtil.line(ci, c + Vector2(-2.0, 0.0), c + Vector2(0.0, 13.0), accent, 2.0)
			# --- Uzun gri saç (arkada) ---
			var hair := Color(0.48, 0.50, 0.57)
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(-20.0, -92.0), Vector2(-32.0, -82.0), Vector2(-35.0, -64.0),
				Vector2(-28.0, -52.0), Vector2(-17.0, -56.0), Vector2(-15.0, -86.0),
			]), hair.darkened(0.25))
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(-20.0, -90.0), Vector2(-30.0, -81.0), Vector2(-32.0, -65.0),
				Vector2(-27.0, -55.0), Vector2(-19.0, -58.0), Vector2(-17.0, -86.0),
			]), hair)
			DrawUtil.line(ci, Vector2(-24.0, -84.0), Vector2(-28.0, -62.0), hair.darkened(0.3), 1.6)
			DrawUtil.line(ci, Vector2(-20.0, -82.0), Vector2(-23.0, -60.0), hair.darkened(0.3), 1.4)
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(18.0, -90.0), Vector2(29.0, -80.0), Vector2(29.0, -64.0),
				Vector2(22.0, -58.0), Vector2(18.0, -82.0),
			]), hair.darkened(0.2))
		"dominik":
			var sway := sin(time * 6.0 + 0.4) * 2.2
			# --- Mullet (enseye kadar uzun saç) ---
			var hair := Color(0.21, 0.15, 0.11)
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(-16.0, -93.0), Vector2(-31.0, -76.0), Vector2(-35.0, -55.0),
				Vector2(-25.0, -40.0), Vector2(-13.0, -47.0), Vector2(-11.0, -64.0), Vector2(-9.0, -88.0),
			]), INK)
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(-17.0, -91.0), Vector2(-29.0, -75.0), Vector2(-33.0, -56.0),
				Vector2(-24.0, -43.0), Vector2(-15.0, -49.0), Vector2(-13.0, -64.0), Vector2(-11.0, -88.0),
			]), hair)
			DrawUtil.line(ci, Vector2(-20.0, -86.0), Vector2(-27.0, -58.0), hair.lightened(0.22), 2.0)
			DrawUtil.line(ci, Vector2(-16.0, -82.0), Vector2(-20.0, -52.0), hair.lightened(0.14), 1.8)
			DrawUtil.line(ci, Vector2(-24.0, -78.0), Vector2(-30.0, -58.0), hair.darkened(0.25), 1.6)
			# --- Mor bandana kuyrukları ---
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(-20.0, -90.0), Vector2(-37.0, -97.0 + sway), Vector2(-35.0, -89.0 + sway), Vector2(-20.0, -85.0),
			]), accent.darkened(0.15))
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(-20.0, -87.0), Vector2(-35.0 + sway, -83.0), Vector2(-31.0 + sway, -76.0), Vector2(-19.0, -83.0),
			]), accent)


# ================================================================ BACAKLAR

static func _legs(ci: CanvasItem, key: String, pal: Dictionary, look: Dictionary, opts: Dictionary) -> void:
	var airborne := bool(opts.get("airborne", false))
	var slamming := bool(opts.get("slamming", false))
	var walk := float(opts.get("walk", 0.0))
	var sw := sin(walk) * 3.2 if not airborne else 0.0
	var tuck := 5.0 if (airborne and not slamming) else 0.0
	if key == "rey":
		_baggy_leg(ci, look, -11.5, -36.0, -tuck, 20.0, sw, -1)
		_baggy_leg(ci, look, 11.5, -36.0, -tuck, 20.0, -sw, 1)
	else:
		_simple_leg(ci, key, look, -10.5, -32.0, -tuck, 15.0, sw)
		_simple_leg(ci, key, look, 10.5, -32.0, -tuck, 15.0, -sw)


static func _simple_leg(ci: CanvasItem, key: String, look: Dictionary, cx: float, top: float, bottom: float, w: float, sw: float) -> void:
	var leg_col: Color = look["leg"]
	var boot_col: Color = look["boot"]
	var accent: Color = look["accent"]
	var boot_accent: Color = look["boot_accent"]
	var x := cx + sw
	var leg_h := (bottom - 10.0) - top
	# Bacak (koyu dış hat + dolgu)
	DrawUtil.rr(ci, Rect2(x - w * 0.5 - 1.6, top - 1.0, w + 3.2, leg_h + 3.0), w * 0.4, Color(0.07, 0.05, 0.11, 0.6))
	DrawUtil.rr(ci, Rect2(x - w * 0.5, top, w, leg_h + 1.5), w * 0.38, leg_col)
	if key == "rhea" or key == "undertaker" or key == "iosky" or key == "dominik":
		DrawUtil.line(ci, Vector2(x - w * 0.18, top + 4.0), Vector2(x - w * 0.18, bottom - 14.0), Color(1, 1, 1, 0.10), 2.0)
	if key == "cena":
		# Yüksek bilekli beyaz-yeşil spor ayakkabı
		DrawUtil.rr(ci, Rect2(x - w * 0.5 - 2.4, bottom - 15.0, w + 7.0, 15.0), 5.0, INK)
		DrawUtil.rr(ci, Rect2(x - w * 0.5 - 1.2, bottom - 14.0, w + 5.6, 13.0), 4.2, Color(0.96, 0.96, 0.97))
		DrawUtil.rr(ci, Rect2(x - w * 0.5 - 1.2, bottom - 3.2, w + 5.6, 3.2), 1.4, accent)
		ci.draw_circle(Vector2(x + w * 0.5 + 1.8, bottom - 6.5), 3.6, accent)
		DrawUtil.line(ci, Vector2(x, bottom - 12.5), Vector2(x + 3.0, bottom - 9.5), Color(0.78, 0.80, 0.82), 1.4)
		DrawUtil.line(ci, Vector2(x + 2.5, bottom - 12.5), Vector2(x + 5.5, bottom - 9.5), Color(0.78, 0.80, 0.82), 1.4)
	else:
		DrawUtil.rr(ci, Rect2(x - w * 0.5 - 2.2, bottom - 12.0, w + 6.0, 12.0), 4.6, INK)
		DrawUtil.rr(ci, Rect2(x - w * 0.5 - 1.0, bottom - 11.0, w + 4.8, 9.6), 3.8, boot_col)
		if boot_accent.a > 0.0:
			DrawUtil.rr(ci, Rect2(x - w * 0.5 - 1.0, bottom - 3.0, w + 4.8, 2.4), 1.2, boot_accent)
		DrawUtil.ellipse(ci, Vector2(x + 2.0, bottom - 7.2), w * 0.32, 2.2, Color(1, 1, 1, 0.18))


static func _baggy_leg(ci: CanvasItem, look: Dictionary, cx: float, top: float, bottom: float, w: float, sw: float, side: int) -> void:
	var x := cx + sw
	var ink := Color(0.07, 0.05, 0.11, 0.6)
	var red: Color = look["leg"]
	var black := Color(0.09, 0.08, 0.12)
	var boot: Color = look["boot"]
	var gold: Color = look["accent2"]
	var ankle := bottom - 9.0
	var top_w := w * 0.86
	var bot_w := w * 1.22
	var grow := 2.0
	DrawUtil.poly(ci, PackedVector2Array([
		Vector2(x - top_w * 0.5 - grow, top), Vector2(x + top_w * 0.5 + grow, top),
		Vector2(x + bot_w * 0.5 + grow, ankle + 1.0), Vector2(x - bot_w * 0.5 - grow, ankle + 1.0),
	]), ink)
	DrawUtil.poly(ci, PackedVector2Array([
		Vector2(x - top_w * 0.5, top), Vector2(x + top_w * 0.5, top),
		Vector2(x + bot_w * 0.5, ankle), Vector2(x - bot_w * 0.5, ankle),
	]), red)
	# Dış kenarda siyah şerit + altın ince çizgi
	DrawUtil.line(ci, Vector2(x + side * top_w * 0.30, top + 3.0), Vector2(x + side * bot_w * 0.40, ankle - 2.0), black, 5.0)
	DrawUtil.line(ci, Vector2(x + side * top_w * 0.15, top + 3.0), Vector2(x + side * bot_w * 0.24, ankle - 2.0), gold, 1.6)
	# Dizlik
	DrawUtil.ellipse(ci, Vector2(x, top + 16.0), 5.6, 7.0, black)
	DrawUtil.line(ci, Vector2(x - 3.2, top + 16.0), Vector2(x + 3.2, top + 16.0), gold, 1.6)
	DrawUtil.line(ci, Vector2(x, top + 12.8), Vector2(x, top + 19.2), gold, 1.2)
	# Pantolon paçası
	DrawUtil.rr(ci, Rect2(x - bot_w * 0.5, ankle - 3.0, bot_w, 5.0), 2.0, black)
	# Güreş ayakkabısı
	DrawUtil.rr(ci, Rect2(x - 9.0, bottom - 9.0, 20.0, 9.0), 4.2, INK)
	DrawUtil.rr(ci, Rect2(x - 8.0, bottom - 8.0, 18.0, 7.0), 3.4, boot)
	ci.draw_circle(Vector2(x + 8.0, bottom - 3.8), 4.0, red)
	if bottom > -8.0:
		DrawUtil.rr(ci, Rect2(x - 8.0, bottom - 2.2, 18.0, 1.8), 0.9, gold)


# ================================================================ GÖVDE

static func _torso(ci: CanvasItem, key: String, pal: Dictionary, look: Dictionary, opts: Dictionary) -> void:
	var ink := Color(0.07, 0.05, 0.11, 0.6)
	var torso_col: Color = pal["torso"]
	var accent: Color = pal["accent"]
	var accent2: Color = pal["accent2"]
	# Ortak gövde: koyu dış hat + dolgu + hafif göğüs ışığı
	DrawUtil.rr(ci, Rect2(-24.0, -58.0, 52.0, 34.0), 12.0, ink)
	DrawUtil.rr(ci, Rect2(-21.0, -56.0, 46.0, 30.0), 11.0, torso_col)
	DrawUtil.ellipse(ci, Vector2(-5.0, -47.0), 10.0, 7.5, Color(1.0, 1.0, 1.0, 0.09))
	match key:
		"rhea":
			# Mor ceket yakaları
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(-21.0, -55.0), Vector2(-10.0, -56.0), Vector2(-1.0, -41.0), Vector2(-5.0, -33.0), Vector2(-17.0, -43.0),
			]), accent)
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(25.0, -55.0), Vector2(14.0, -56.0), Vector2(5.0, -41.0), Vector2(9.0, -33.0), Vector2(21.0, -43.0),
			]), accent)
			# Gümüş fermuar
			DrawUtil.line(ci, Vector2(2.0, -52.0), Vector2(2.0, -33.0), Color(0.80, 0.82, 0.88), 1.6)
			# Omuz zımbaları
			for sx in [-16.0, -11.0, -6.0, 14.0, 19.0, 23.0]:
				ci.draw_circle(Vector2(sx, -51.0), 1.4, Color(0.86, 0.88, 0.93))
			# Zincirli kemer
			DrawUtil.rr(ci, Rect2(-22.0, -32.5, 48.0, 6.5), 2.6, Color(0.05, 0.04, 0.07))
			for i in 15:
				var t := float(i) / 14.0
				var cx := lerpf(-21.0, 25.0, t)
				var cy := -29.5 + 9.0 * sin(PI * t)
				ci.draw_circle(Vector2(cx, cy), 2.0, Color(0.08, 0.07, 0.1))
				ci.draw_circle(Vector2(cx, cy), 1.4, Color(0.84, 0.86, 0.92))
		"iosky":
			# Siyah orta panel + altın V yaka + düğmeler
			DrawUtil.rr(ci, Rect2(-5.0, -55.5, 14.0, 30.0), 4.0, Color(0.08, 0.07, 0.1))
			DrawUtil.line(ci, Vector2(-19.0, -55.0), Vector2(2.0, -35.0), accent2, 2.6)
			DrawUtil.line(ci, Vector2(23.0, -55.0), Vector2(2.0, -35.0), accent2, 2.6)
			DrawUtil.line(ci, Vector2(-19.0, -55.0), Vector2(-9.0, -55.0), accent, 2.4)
			DrawUtil.line(ci, Vector2(13.0, -55.0), Vector2(23.0, -55.0), accent, 2.4)
			for by in [-49.0, -42.0]:
				ci.draw_circle(Vector2(2.0, by), 2.0, accent2)
			_belt(ci, -28.0, Color(0.09, 0.08, 0.11), accent2)
		"cena":
			# Tişört etek gölgesi
			DrawUtil.rr(ci, Rect2(-21.0, -34.0, 46.0, 3.2), 1.5, Color(0.08, 0.46, 0.16, 0.85))
			# Sarı "U" amblemi
			DrawUtil.rr(ci, Rect2(-8.0, -52.0, 6.0, 14.0), 2.4, accent2)
			DrawUtil.rr(ci, Rect2(6.0, -52.0, 6.0, 14.0), 2.4, accent2)
			DrawUtil.rr(ci, Rect2(-8.0, -43.0, 20.0, 5.5), 2.4, accent2)
			# Mavi kot şort
			DrawUtil.rr(ci, Rect2(-26.0, -41.5, 56.0, 28.0), 9.0, ink)
			DrawUtil.rr(ci, Rect2(-24.5, -40.5, 53.0, 26.0), 8.0, Color(0.20, 0.38, 0.68))
			DrawUtil.rr(ci, Rect2(-22.0, -39.0, 48.0, 4.0), 2.0, Color(0.32, 0.52, 0.82, 0.85))
			DrawUtil.line(ci, Vector2(2.0, -36.0), Vector2(2.0, -16.0), Color(0.10, 0.22, 0.44), 2.0)
			DrawUtil.arc(ci, Vector2(-10.0, -31.0), 8.0, 6.0, 0.15, PI - 0.1, Color(0.10, 0.22, 0.44), 1.6, 8)
			DrawUtil.arc(ci, Vector2(15.0, -31.0), 8.0, 6.0, 0.15, PI - 0.1, Color(0.10, 0.22, 0.44), 1.6, 8)
			DrawUtil.line(ci, Vector2(-24.0, -16.5), Vector2(28.0, -16.5), Color(0.10, 0.22, 0.44), 2.2)
		"undertaker":
			# Geniş omuzlar
			DrawUtil.rr(ci, Rect2(-27.0, -58.0, 17.0, 13.0), 5.5, Color(0.15, 0.13, 0.2))
			DrawUtil.rr(ci, Rect2(14.0, -58.0, 17.0, 13.0), 5.5, Color(0.15, 0.13, 0.2))
			# Gri yakalar
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(-21.0, -56.0), Vector2(-2.0, -56.0), Vector2(-4.0, -38.0), Vector2(-17.0, -44.0),
			]), Color(0.24, 0.22, 0.3))
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(25.0, -56.0), Vector2(6.0, -56.0), Vector2(8.0, -38.0), Vector2(21.0, -44.0),
			]), Color(0.24, 0.22, 0.3))
			# Mor kravat
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(-1.0, -55.0), Vector2(7.0, -55.0), Vector2(6.0, -50.0), Vector2(3.0, -48.0), Vector2(0.0, -50.0),
			]), accent)
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(0.0, -49.0), Vector2(6.0, -49.0), Vector2(8.0, -30.0), Vector2(3.0, -26.0), Vector2(-2.0, -30.0),
			]), accent)
			DrawUtil.line(ci, Vector2(2.0, -47.0), Vector2(1.0, -30.0), accent.lightened(0.25), 1.4)
			# Mor ceket kenarları
			DrawUtil.line(ci, Vector2(-19.0, -54.0), Vector2(-21.0, -27.0), accent, 2.0)
			DrawUtil.line(ci, Vector2(23.0, -54.0), Vector2(25.0, -27.0), accent, 2.0)
			_belt(ci, -28.0, Color(0.08, 0.07, 0.1), accent2)
		"rey":
			# Göğüs dövmeleri
			DrawUtil.arc(ci, Vector2(-8.0, -48.0), 9.0, 6.0, 0.2, 2.6, Color(0.10, 0.08, 0.12, 0.6), 1.8, 10)
			DrawUtil.arc(ci, Vector2(-6.0, -42.0), 6.0, 4.0, 2.8, 5.9, Color(0.10, 0.08, 0.12, 0.6), 1.8, 10)
			DrawUtil.arc(ci, Vector2(15.0, -46.0), 7.0, 5.0, 3.4, 6.2, Color(0.10, 0.08, 0.12, 0.45), 1.6, 8)
			# Altın şampiyonluk kemeri
			DrawUtil.rr(ci, Rect2(-24.0, -35.0, 52.0, 12.0), 3.5, ink)
			DrawUtil.rr(ci, Rect2(-22.5, -34.0, 49.0, 10.0), 3.0, accent2)
			DrawUtil.rr(ci, Rect2(-22.5, -34.0, 49.0, 3.0), 1.5, accent2.lightened(0.35))
			for sx in [-16.0, 21.0]:
				DrawUtil.ellipse(ci, Vector2(sx, -29.0), 4.0, 4.4, ink)
				DrawUtil.ellipse(ci, Vector2(sx, -29.0), 3.1, 3.5, accent2.lightened(0.15))
				ci.draw_circle(Vector2(sx, -29.0), 1.2, Color(0.2, 0.4, 0.85))
			DrawUtil.ellipse(ci, Vector2(3.0, -28.8), 8.6, 8.6, ink)
			DrawUtil.ellipse(ci, Vector2(3.0, -28.8), 7.2, 7.2, accent2.lightened(0.12))
			DrawUtil.ellipse(ci, Vector2(3.0, -28.8), 3.2, 3.2, Color(0.86, 0.14, 0.2))
			ci.draw_circle(Vector2(1.0, -31.0), 1.3, Color(1, 1, 1, 0.8))
		"dominik":
			# Açık yelek: iki koyu mor panel (orta ten görünür)
			var vest := Color(0.33, 0.18, 0.54)
			DrawUtil.rr(ci, Rect2(-24.0, -57.5, 18.0, 33.0), 7.0, vest)
			DrawUtil.rr(ci, Rect2(10.0, -57.5, 18.0, 33.0), 7.0, vest)
			DrawUtil.line(ci, Vector2(-6.0, -55.0), Vector2(-6.0, -27.0), Color(0.08, 0.06, 0.1), 2.4)
			DrawUtil.line(ci, Vector2(10.0, -55.0), Vector2(10.0, -27.0), Color(0.08, 0.06, 0.1), 2.4)
			DrawUtil.line(ci, Vector2(-18.0, -55.0), Vector2(-8.0, -44.0), accent, 1.8)
			DrawUtil.line(ci, Vector2(22.0, -55.0), Vector2(12.0, -44.0), accent, 1.8)
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(-15.0, -43.0), Vector2(-11.0, -39.5), Vector2(-15.0, -36.0), Vector2(-19.0, -39.5),
			]), Color(0.82, 0.62, 1.0, 0.9))
			_belt(ci, -28.0, Color(0.07, 0.06, 0.09), Color(0.75, 0.76, 0.82))


static func _belt(ci: CanvasItem, y: float, col: Color, buckle: Color) -> void:
	DrawUtil.rr(ci, Rect2(-22.0, y - 3.8, 48.0, 7.6), 3.0, Color(0.07, 0.05, 0.11))
	DrawUtil.rr(ci, Rect2(-21.0, y - 2.8, 46.0, 5.6), 2.4, col)
	DrawUtil.rr(ci, Rect2(-4.0, y - 5.2, 14.0, 10.4), 2.6, Color(0.07, 0.05, 0.11))
	DrawUtil.rr(ci, Rect2(-3.0, y - 4.3, 12.0, 8.6), 2.0, buckle)
	DrawUtil.ellipse(ci, Vector2(3.0, y), 2.0, 2.0, Color(0.0, 0.0, 0.0, 0.28))


# ================================================================ KOLLAR

static func _arm(ci: CanvasItem, key: String, pal: Dictionary, look: Dictionary, opts: Dictionary, is_front: bool) -> void:
	var punch := clampf(float(opts.get("punch", 0.0)), 0.0, 1.0)
	var super_active := bool(opts.get("super_active", false))
	var arm_col: Color = look["sleeve"]
	var glove_col: Color = pal["glove"]
	var wrist_col: Color = pal["wrist"]
	var skin: Color = pal["skin"]
	var shoulder: Vector2
	var elbow: Vector2
	var hand: Vector2
	if super_active:
		if is_front:
			shoulder = Vector2(19.0, -49.0)
			elbow = Vector2(27.0, -60.0)
			hand = Vector2(29.0, -74.0)
		else:
			shoulder = Vector2(-17.0, -49.0)
			elbow = Vector2(-25.0, -58.0)
			hand = Vector2(-27.0, -72.0)
	elif is_front and punch > 0.01:
		shoulder = Vector2(19.0, -48.0)
		elbow = Vector2(19.0 + 22.0 * punch, -48.0)
		hand = Vector2(19.0 + 46.0 * punch, -47.0)
	else:
		if is_front:
			shoulder = Vector2(19.0, -48.0)
			elbow = Vector2(27.0, -41.0)
			hand = Vector2(30.0, -32.0)
		else:
			shoulder = Vector2(-17.0, -48.0)
			elbow = Vector2(-25.0, -41.0)
			hand = Vector2(-26.0, -32.0)

	var outline := Color(0.07, 0.05, 0.11, 0.6)
	var short_sleeve := bool(look.get("short_sleeve", false))
	if short_sleeve:
		# Kısa kollu forma: önce çıplak kol, sonra omuzda yeşil kısa kol
		ci.draw_circle(elbow, 7.4, outline)
		ci.draw_circle(hand, 9.8, outline)
		ci.draw_line(elbow, hand, outline, 13.6, true)
		ci.draw_circle(shoulder, 10.2, outline)
		ci.draw_circle(elbow, 5.8, skin)
		ci.draw_line(elbow, hand, skin, 10.2, true)
		ci.draw_circle(shoulder, 8.8, arm_col)
		ci.draw_circle(shoulder.lerp(elbow, 0.38), 7.2, arm_col)
	else:
		ci.draw_circle(shoulder, 9.0, outline)
		ci.draw_circle(elbow, 7.4, outline)
		ci.draw_circle(hand, 9.8, outline)
		ci.draw_polyline(PackedVector2Array([shoulder, elbow, hand]), outline, 14.2, true)
		ci.draw_circle(shoulder, 7.5, arm_col)
		ci.draw_circle(elbow, 5.8, arm_col)
		ci.draw_polyline(PackedVector2Array([shoulder, elbow, hand]), arm_col, 10.6, true)
		# Undertaker pardösü manşeti gibi küçük detay
		if key == "undertaker":
			var cuff := hand + (elbow - hand).normalized() * 13.0
			ci.draw_circle(cuff, 6.6, Color(0.24, 0.22, 0.3))
			ci.draw_circle(cuff, 4.6, arm_col)

	# Bileklik + el (eldiven/ten)
	var dir := hand - elbow
	if dir.length() > 0.001:
		dir = dir.normalized()
	var wrist := hand - dir * 9.0
	ci.draw_circle(wrist, 8.2, outline)
	ci.draw_circle(wrist, 6.8, wrist_col)
	ci.draw_circle(hand, 8.6, outline)
	ci.draw_circle(hand, 7.4, glove_col)
	# Yumruk çizgisi + parlaklık
	ci.draw_line(hand + Vector2(-2.6, -1.6), hand + Vector2(2.6, -1.6), Color(0.0, 0.0, 0.0, 0.2), 1.4, true)
	ci.draw_circle(hand + Vector2(-2.0, -2.8), 1.9, Color(1.0, 1.0, 1.0, 0.26))


# ================================================================ KAFA

static func _head_base(ci: CanvasItem, pal: Dictionary, with_ear: bool = true) -> void:
	ci.draw_circle(HEAD_POS, 25.0, INK)
	ci.draw_circle(HEAD_POS, 23.0, pal["skin"])
	if with_ear:
		ci.draw_circle(Vector2(-22.0, -72.0), 7.0, INK)
		ci.draw_circle(Vector2(-22.0, -72.0), 5.4, pal["skin"])
		DrawUtil.arc(ci, Vector2(-22.0, -72.0), 2.8, 2.8, -0.6, 2.2, Color(0.0, 0.0, 0.0, 0.25), 1.4, 6)


static func _eyes_standard(ci: CanvasItem, pal: Dictionary, opts: Dictionary, eye1: Vector2, eye2: Vector2,
		rx: float, ry: float, pupil: float, white: Color, brow_col: Color) -> void:
	var stunned := bool(opts.get("stunned", false))
	var ko := bool(opts.get("ko", false))
	if stunned or ko:
		for e: Vector2 in [eye1, eye2]:
			DrawUtil.line(ci, e + Vector2(-4.2, -4.2), e + Vector2(4.2, 4.2), brow_col, 2.8)
			DrawUtil.line(ci, e + Vector2(4.2, -4.2), e + Vector2(-4.2, 4.2), brow_col, 2.8)
		return
	for e: Vector2 in [eye1, eye2]:
		DrawUtil.ellipse(ci, e, rx + 1.0, ry + 1.0, Color(0.08, 0.06, 0.1, 0.8))
		DrawUtil.ellipse(ci, e, rx, ry, white)
		var p := e + Vector2(1.3, 0.4)
		ci.draw_circle(p, pupil, Color(0.09, 0.07, 0.11))
		ci.draw_circle(p + Vector2(-0.9, -1.0), pupil * 0.38, Color(1.0, 1.0, 1.0, 0.95))
	# Kızgın kaşlar
	DrawUtil.line(ci, eye1 + Vector2(-5.0, -8.4), eye1 + Vector2(4.6, -6.4), brow_col, 2.8)
	DrawUtil.line(ci, eye2 + Vector2(-4.4, -8.0), eye2 + Vector2(5.4, -9.6), brow_col, 2.8)


static func _mouth_smile(ci: CanvasItem, cx: float, cy: float, width: float, col: Color, thick: float = 2.2) -> void:
	DrawUtil.arc(ci, Vector2(cx, cy), width, 3.4, 0.22, PI - 0.22, col, thick, 8)


static func _head(ci: CanvasItem, key: String, pal: Dictionary, look: Dictionary, opts: Dictionary) -> void:
	match key:
		"rhea":
			_head_base(ci, pal)
			var hair := Color(0.08, 0.07, 0.11)
			var makeup := Color(0.22, 0.09, 0.32, 0.9)
			DrawUtil.ellipse(ci, Vector2(8.0, -75.5), 7.2, 7.2, makeup)
			DrawUtil.ellipse(ci, Vector2(19.0, -75.5), 7.2, 7.2, makeup)
			_eyes_standard(ci, pal, opts, Vector2(8.0, -76.0), Vector2(19.0, -76.0), 4.4, 5.2, 2.5, Color(1, 1, 1), Color(0.08, 0.06, 0.08))
			if not (bool(opts.get("stunned", false)) or bool(opts.get("ko", false))):
				var lip := Color(0.44, 0.11, 0.29)
				DrawUtil.ellipse(ci, Vector2(11.0, -64.4), 5.2, 2.0, lip)
				DrawUtil.ellipse(ci, Vector2(11.0, -62.7), 4.6, 1.9, lip)
				DrawUtil.line(ci, Vector2(6.2, -63.6), Vector2(15.8, -63.6), Color(0.16, 0.04, 0.1), 1.3)
			else:
				DrawUtil.ellipse(ci, Vector2(11.0, -63.0), 4.0, 3.0, Color(0.2, 0.07, 0.12))
			# Kısa dikenli siyah saç
			DrawUtil.ellipse(ci, Vector2(0.0, -86.5), 25.5, 14.0, hair)
			DrawUtil.rr(ci, Rect2(-23.0, -84.0, 7.0, 19.0), 3.0, hair)
			DrawUtil.rr(ci, Rect2(21.0, -84.0, 6.0, 13.0), 3.0, hair)
			var spikes := [
				PackedVector2Array([Vector2(-21.0, -95.0), Vector2(-27.0, -110.0), Vector2(-11.0, -99.0)]),
				PackedVector2Array([Vector2(-12.0, -99.0), Vector2(-10.0, -117.0), Vector2(0.0, -100.0)]),
				PackedVector2Array([Vector2(-2.0, -100.0), Vector2(5.0, -118.0), Vector2(11.0, -99.0)]),
				PackedVector2Array([Vector2(9.0, -99.0), Vector2(20.0, -111.0), Vector2(19.0, -95.0)]),
				PackedVector2Array([Vector2(18.0, -94.0), Vector2(28.0, -101.0), Vector2(24.0, -88.0)]),
			]
			for sp in spikes:
				DrawUtil.poly(ci, sp, hair)
			DrawUtil.line(ci, Vector2(-14.0, -98.0), Vector2(-6.0, -104.0), Color(1, 1, 1, 0.16), 2.0)
			DrawUtil.poly(ci, PackedVector2Array([Vector2(18.0, -90.0), Vector2(26.0, -84.0), Vector2(18.0, -80.0)]), hair)
			ci.draw_circle(Vector2(-23.0, -69.5), 1.6, Color(0.86, 0.88, 0.93))
		"iosky":
			_head_base(ci, pal)
			var hair := Color(0.07, 0.06, 0.1)
			var cyan: Color = look["accent"]
			# Kulak önünde uzun tutam: siyah + camgöbeği uç
			DrawUtil.rr(ci, Rect2(-27.5, -90.0, 8.0, 34.0), 4.0, hair)
			DrawUtil.rr(ci, Rect2(-26.5, -64.0, 6.0, 10.0), 3.0, cyan)
			# Saç kapağı
			DrawUtil.ellipse(ci, Vector2(1.0, -87.0), 25.5, 13.5, hair)
			# Yüz
			_eyes_standard(ci, pal, opts, Vector2(8.0, -76.0), Vector2(19.0, -76.0), 5.2, 6.0, 2.9, Color(1, 1, 1), Color(0.08, 0.06, 0.1))
			if not (bool(opts.get("stunned", false)) or bool(opts.get("ko", false))):
				DrawUtil.ellipse(ci, Vector2(3.0, -68.5), 4.0, 2.2, Color(1.0, 0.45, 0.5, 0.3))
				DrawUtil.ellipse(ci, Vector2(23.0, -68.5), 2.6, 2.2, Color(1.0, 0.45, 0.5, 0.3))
				_mouth_smile(ci, 11.5, -67.5, 4.6, Color(0.35, 0.1, 0.2), 2.2)
			else:
				DrawUtil.ellipse(ci, Vector2(11.5, -63.0), 3.6, 3.0, Color(0.25, 0.08, 0.14))
			# Parlak camgöbeği perçemler
			DrawUtil.poly(ci, PackedVector2Array([Vector2(-8.0, -99.0), Vector2(4.0, -101.0), Vector2(2.0, -86.0), Vector2(-5.0, -91.0)]), cyan)
			DrawUtil.poly(ci, PackedVector2Array([Vector2(2.0, -101.0), Vector2(14.0, -100.0), Vector2(10.0, -84.0), Vector2(5.0, -88.0)]), cyan.lightened(0.14))
			DrawUtil.poly(ci, PackedVector2Array([Vector2(13.0, -99.0), Vector2(21.0, -96.0), Vector2(20.0, -82.0), Vector2(15.0, -85.0)]), cyan)
			# Arada siyah tutamlar
			DrawUtil.poly(ci, PackedVector2Array([Vector2(-2.0, -100.0), Vector2(4.0, -100.0), Vector2(6.0, -86.0), Vector2(1.0, -86.0)]), hair)
			DrawUtil.poly(ci, PackedVector2Array([Vector2(11.0, -100.0), Vector2(15.0, -98.0), Vector2(16.0, -82.0), Vector2(12.0, -84.0)]), hair)
			DrawUtil.line(ci, Vector2(-18.0, -94.0), Vector2(8.0, -99.0), Color(1, 1, 1, 0.35), 2.0)
		"cena":
			_head_base(ci, pal)
			var hair := Color(0.24, 0.16, 0.10)
			DrawUtil.rr(ci, Rect2(-23.0, -86.0, 6.0, 18.0), 3.0, hair)
			DrawUtil.rr(ci, Rect2(21.0, -86.0, 5.0, 10.0), 2.5, hair)
			_eyes_standard(ci, pal, opts, Vector2(8.0, -76.0), Vector2(19.0, -76.0), 4.6, 5.6, 2.6, Color(1, 1, 1), hair.darkened(0.25))
			var stunned := bool(opts.get("stunned", false))
			if stunned or bool(opts.get("ko", false)):
				DrawUtil.ellipse(ci, Vector2(11.0, -63.0), 4.0, 3.0, Color(0.2, 0.07, 0.1))
			else:
				# Koca sırıtış: beyaz dişler
				DrawUtil.rr(ci, Rect2(4.5, -66.8, 14.5, 7.2), 3.4, Color(0.08, 0.06, 0.1))
				DrawUtil.rr(ci, Rect2(5.8, -65.9, 12.0, 5.4), 2.6, Color(0.98, 0.97, 0.95))
				DrawUtil.line(ci, Vector2(6.5, -63.2), Vector2(17.2, -63.2), Color(0.55, 0.55, 0.6, 0.8), 1.2)
			# Parlak yeşil şapka
			var green: Color = look["accent"]
			DrawUtil.ellipse(ci, Vector2(2.0, -96.0), 25.8, 11.2, Color(0.06, 0.05, 0.08))
			DrawUtil.ellipse(ci, Vector2(2.0, -96.6), 24.2, 9.8, green)
			# Siperlik
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(14.0, -96.5), Vector2(41.0, -94.0), Vector2(39.5, -88.5), Vector2(20.0, -90.0), Vector2(12.0, -91.0),
			]), Color(0.06, 0.05, 0.08))
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(16.0, -95.0), Vector2(38.5, -93.0), Vector2(37.5, -90.0), Vector2(17.0, -91.4),
			]), green.darkened(0.15))
			# Şapkadaki sarı amblem
			DrawUtil.rr(ci, Rect2(-5.5, -101.0, 10.0, 7.2), 2.2, pal["accent2"])
			DrawUtil.rr(ci, Rect2(-2.6, -98.8, 4.2, 2.6), 1.0, green.darkened(0.1))
			DrawUtil.arc(ci, Vector2(2.0, -96.6), 17.0, 6.2, PI + 0.45, PI + 1.9, Color(1, 1, 1, 0.32), 2.0, 10)
		"undertaker":
			_head_base(ci, pal)
			var hair := Color(0.5, 0.52, 0.58)
			DrawUtil.rr(ci, Rect2(-24.0, -88.0, 9.0, 36.0), 4.0, hair.darkened(0.15))
			DrawUtil.rr(ci, Rect2(20.0, -82.0, 7.0, 22.0), 3.0, hair.darkened(0.2))
			# Çukur gözler + içten parlayan bakış
			var socket := Color(0.16, 0.13, 0.21, 0.92)
			DrawUtil.ellipse(ci, Vector2(8.0, -76.0), 7.6, 7.0, socket)
			DrawUtil.ellipse(ci, Vector2(19.0, -76.0), 7.6, 7.0, socket)
			var stunned := bool(opts.get("stunned", false))
			if stunned or bool(opts.get("ko", false)):
				for e in [Vector2(8.0, -76.0), Vector2(19.0, -76.0)]:
					DrawUtil.line(ci, e + Vector2(-3.6, -3.6), e + Vector2(3.6, 3.6), Color(0.9, 0.9, 0.95), 2.6)
					DrawUtil.line(ci, e + Vector2(3.6, -3.6), e + Vector2(-3.6, 3.6), Color(0.9, 0.9, 0.95), 2.6)
			else:
				for e in [Vector2(8.5, -76.0), Vector2(18.5, -76.0)]:
					DrawUtil.ellipse(ci, e, 4.2, 4.7, Color(1, 1, 1))
					ci.draw_circle(e + Vector2(1.0, 0.3), 2.2, Color(0.1, 0.08, 0.14))
					ci.draw_circle(e + Vector2(0.4, -0.6), 0.8, Color(1, 1, 1))
			# Gri çatık kaşlar
			DrawUtil.line(ci, Vector2(1.0, -87.5), Vector2(11.0, -84.0), hair.darkened(0.25), 3.2)
			DrawUtil.line(ci, Vector2(25.0, -88.0), Vector2(15.0, -84.0), hair.darkened(0.25), 3.2)
			DrawUtil.line(ci, Vector2(13.0, -72.0), Vector2(15.0, -67.5), Color(0.0, 0.0, 0.0, 0.25), 1.6)
			# Bıyık + keçi sakalı
			var fhair := hair.darkened(0.32)
			DrawUtil.line(ci, Vector2(4.0, -64.5), Vector2(11.0, -63.0), fhair, 2.6)
			DrawUtil.line(ci, Vector2(12.0, -63.0), Vector2(20.0, -65.0), fhair, 2.6)
			DrawUtil.rr(ci, Rect2(8.5, -61.0, 7.0, 10.0), 3.5, fhair)
			DrawUtil.line(ci, Vector2(9.0, -57.6), Vector2(15.0, -57.6), Color(0.3, 0.13, 0.17), 1.8)
			# Geniş siyah şapka
			var black := Color(0.08, 0.07, 0.11)
			DrawUtil.ellipse(ci, Vector2(3.0, -90.0), 45.0, 9.5, Color(0.03, 0.02, 0.05))
			DrawUtil.ellipse(ci, Vector2(3.0, -90.0), 43.0, 8.0, black)
			DrawUtil.arc(ci, Vector2(3.0, -90.0), 37.0, 5.5, PI + 0.35, TAU - 0.45, Color(0.3, 0.3, 0.38, 0.8), 2.0, 14)
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(-17.0, -90.0), Vector2(-14.0, -118.0), Vector2(4.0, -121.0), Vector2(20.0, -118.0), Vector2(23.0, -90.0),
			]), Color(0.03, 0.02, 0.05))
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(-14.5, -91.0), Vector2(-12.0, -116.5), Vector2(4.0, -119.0), Vector2(18.0, -116.5), Vector2(20.5, -91.0),
			]), black)
			DrawUtil.rr(ci, Rect2(-14.0, -100.0, 34.0, 7.5), 2.0, pal["accent"])
			DrawUtil.rr(ci, Rect2(-14.0, -100.0, 34.0, 2.2), 1.0, Color(1, 1, 1, 0.2))
			DrawUtil.line(ci, Vector2(-8.0, -113.0), Vector2(-6.0, -103.0), Color(1, 1, 1, 0.16), 2.0)
		"rey":
			# Lucha maskesi
			var blue := Color(0.13, 0.36, 0.86)
			var red := Color(0.86, 0.14, 0.2)
			var gold: Color = look["accent2"]
			ci.draw_circle(HEAD_POS, 25.0, INK)
			ci.draw_circle(HEAD_POS, 23.5, blue)
			ci.draw_circle(Vector2(-22.0, -73.0), 6.4, INK)
			ci.draw_circle(Vector2(-22.0, -73.0), 5.0, blue.lightened(0.1))
			ci.draw_circle(Vector2(-22.0, -73.0), 2.0, gold)
			# Kırmızı göz kanatları
			DrawUtil.ellipse(ci, Vector2(7.5, -76.0), 9.2, 8.2, red, 20, -0.25)
			DrawUtil.ellipse(ci, Vector2(19.5, -76.0), 9.2, 8.2, red, 20, 0.25)
			var stunned := bool(opts.get("stunned", false))
			if stunned or bool(opts.get("ko", false)):
				for e in [Vector2(8.0, -76.0), Vector2(19.0, -76.0)]:
					DrawUtil.ellipse(ci, e, 5.8, 6.6, Color(0.05, 0.04, 0.08))
					DrawUtil.line(ci, e + Vector2(-3.4, -3.4), e + Vector2(3.4, 3.4), Color(1, 1, 1), 2.6)
					DrawUtil.line(ci, e + Vector2(3.4, -3.4), e + Vector2(-3.4, 3.4), Color(1, 1, 1), 2.6)
			else:
				for e in [Vector2(8.0, -76.0), Vector2(19.0, -76.0)]:
					DrawUtil.ellipse(ci, e, 5.4, 6.2, Color(0.05, 0.04, 0.08))
					DrawUtil.ellipse(ci, e, 4.3, 5.1, Color(1, 1, 1))
					ci.draw_circle(e + Vector2(1.2, 0.4), 2.5, Color(0.09, 0.06, 0.12))
					ci.draw_circle(e + Vector2(0.3, -0.6), 0.9, Color(1, 1, 1))
			# Altın alın çizgisi + elmas
			DrawUtil.line(ci, Vector2(2.0, -96.0), Vector2(2.0, -84.0), gold, 3.2)
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(2.0, -95.0), Vector2(8.5, -88.5), Vector2(2.0, -82.0), Vector2(-4.5, -88.5),
			]), gold)
			DrawUtil.poly(ci, PackedVector2Array([
				Vector2(2.0, -91.8), Vector2(5.2, -88.5), Vector2(2.0, -85.2), Vector2(-1.2, -88.5),
			]), blue.darkened(0.12))
			# Yan altın şimşekler
			DrawUtil.line(ci, Vector2(-19.0, -86.0), Vector2(-10.0, -81.0), gold, 2.4)
			DrawUtil.line(ci, Vector2(25.0, -86.0), Vector2(17.0, -81.0), gold, 2.4)
			DrawUtil.line(ci, Vector2(-16.0, -64.0), Vector2(-8.0, -58.0), gold, 2.0)
			DrawUtil.line(ci, Vector2(24.0, -64.0), Vector2(18.0, -58.0), gold, 2.0)
			# Ağız açıklığı
			DrawUtil.ellipse(ci, Vector2(11.0, -62.4), 7.4, 4.6, INK)
			DrawUtil.ellipse(ci, Vector2(11.0, -62.2), 6.1, 3.5, pal["skin"])
			if not (stunned or bool(opts.get("ko", false))):
				DrawUtil.arc(ci, Vector2(11.0, -64.6), 4.2, 2.8, 0.25, PI - 0.25, Color(0.25, 0.1, 0.12), 1.8, 8)
			else:
				DrawUtil.ellipse(ci, Vector2(11.0, -62.0), 2.6, 2.0, Color(0.2, 0.07, 0.1))
		"dominik":
			_head_base(ci, pal)
			var hair := Color(0.2, 0.14, 0.1)
			DrawUtil.rr(ci, Rect2(-24.0, -90.0, 8.0, 24.0), 3.5, hair)
			DrawUtil.rr(ci, Rect2(21.0, -88.0, 5.0, 14.0), 2.5, hair)
			DrawUtil.ellipse(ci, Vector2(1.0, -87.0), 25.0, 13.0, hair)
			# Dağınık perçem
			DrawUtil.poly(ci, PackedVector2Array([Vector2(-4.0, -99.0), Vector2(6.0, -100.0), Vector2(2.0, -84.0), Vector2(-3.0, -88.0)]), hair)
			DrawUtil.poly(ci, PackedVector2Array([Vector2(2.0, -100.0), Vector2(14.0, -99.0), Vector2(9.0, -83.0), Vector2(4.0, -87.0)]), hair.lightened(0.08))
			DrawUtil.poly(ci, PackedVector2Array([Vector2(13.0, -97.0), Vector2(22.0, -92.0), Vector2(21.0, -80.0), Vector2(15.0, -85.0)]), hair)
			_eyes_standard(ci, pal, opts, Vector2(8.0, -76.0), Vector2(19.0, -76.0), 4.4, 5.2, 2.5, Color(1, 1, 1), hair.darkened(0.2))
			var stache := Color(0.12, 0.08, 0.06)
			# İnce bıyık + keçi sakalı
			DrawUtil.line(ci, Vector2(4.5, -65.6), Vector2(11.0, -64.2), stache, 1.9)
			DrawUtil.line(ci, Vector2(12.0, -64.2), Vector2(19.5, -66.0), stache, 1.9)
			DrawUtil.rr(ci, Rect2(9.5, -61.5, 5.0, 6.5), 2.0, stache)
			if not (bool(opts.get("stunned", false)) or bool(opts.get("ko", false))):
				_mouth_smile(ci, 11.5, -67.5, 4.8, Color(0.3, 0.14, 0.14), 2.0)
			else:
				DrawUtil.ellipse(ci, Vector2(11.5, -63.0), 3.6, 2.8, Color(0.2, 0.07, 0.1))
			# Mor bandana (alın üstü)
			var purple: Color = look["accent"]
			DrawUtil.rr(ci, Rect2(-23.0, -95.0, 49.0, 8.0), 4.0, INK)
			DrawUtil.rr(ci, Rect2(-22.0, -94.0, 47.0, 6.2), 3.0, purple)
			DrawUtil.ellipse(ci, Vector2(-6.0, -91.0), 5.5, 1.4, Color(1, 1, 1, 0.18))
			DrawUtil.rr(ci, Rect2(-25.0, -92.0, 6.0, 7.0), 2.0, purple.darkened(0.15))
