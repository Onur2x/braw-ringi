class_name ArenaView
extends Node2D
## Dünyayı (arena, seyirci, ring, güreşçiler) ve tüm parçacık/efektleri _draw() ile çizer.
## Kamera yoktur; tüm koordinatlar 1280x720 tasarım uzayındadır ve geniş ekranlarda ortalanır.
## Sarsıntı, çizim sırasında uygulanan bir ötelemedir (motor mantığını etkilemez).

const VIEW_W := 1280.0
const VIEW_H := 720.0
const ROPE_YS := [392.0, 434.0, 476.0]
const ROPE_COLORS := [Color(0.92, 0.13, 0.22), Color(0.96, 0.97, 0.95), Color(0.2, 0.5, 1.0)]
const POST_XS := [136.0, 1144.0]

const SHIRT_COLORS := [
	Color(0.34, 0.22, 0.52), Color(0.2, 0.3, 0.55), Color(0.55, 0.22, 0.3),
	Color(0.26, 0.32, 0.42), Color(0.48, 0.38, 0.2), Color(0.24, 0.24, 0.3),
	Color(0.15, 0.42, 0.44), Color(0.42, 0.18, 0.46),
]
const SKIN_COLORS := [
	Color(0.96, 0.8, 0.66), Color(0.86, 0.65, 0.48), Color(0.68, 0.48, 0.34),
	Color(0.5, 0.34, 0.24), Color(0.98, 0.86, 0.76), Color(0.78, 0.58, 0.42),
]
const STICK_COLORS := [Color(0.3, 0.9, 1.0), Color(1.0, 0.4, 0.75), Color(1.0, 0.85, 0.3), Color(0.65, 0.55, 1.0)]

var engine: GameEngine
var time: float = 0.0
var shake: float = 0.0

var particles: Array[Dictionary] = []
var floaters: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var banner: Dictionary = {}
var ko_elapsed: float = -1.0
var ko_winner_key: String = ""

var _crowd: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _walk_p := {true: 0.0, false: 0.0}


func _ready() -> void:
	_rng.seed = 20261224
	_build_crowd()
	queue_redraw()


func _build_crowd() -> void:
	_crowd.clear()
	for row in 3:
		var y: float = [236.0, 272.0, 306.0][row]
		var step := 36.0 + float(row) * 3.0
		var n := 0
		var x := -70.0
		while x < 1350.0:
			_crowd.append({
				"x": x + (_hash01(n, row) - 0.5) * 14.0,
				"y": y + (_hash01(n, row + 9) - 0.5) * 8.0,
				"r": 9.5 + float(row) * 1.4 + _hash01(n, row + 3) * 2.0,
				"shirt": int(_hash01(n, row + 5) * float(SHIRT_COLORS.size())) % SHIRT_COLORS.size(),
				"skin": int(_hash01(n, row + 7) * float(SKIN_COLORS.size())) % SKIN_COLORS.size(),
				"phase": _hash01(n, row + 11) * TAU,
				"stick": (n * 7 + row * 5) % 9 == 0,
				"stick_col": int(_hash01(n, row + 13) * float(STICK_COLORS.size())) % STICK_COLORS.size(),
				"row": row,
			})
			n += 1
			x += step


static func _hash01(i: int, salt: int = 0) -> float:
	var v := sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453
	return v - floorf(v)


func begin_match() -> void:
	particles.clear()
	floaters.clear()
	rings.clear()
	banner = {}
	ko_elapsed = -1.0
	ko_winner_key = ""
	shake = 0.0
	_walk_p = {true: 0.0, false: 0.0}


func add_shake(amount: float) -> void:
	shake = clampf(maxf(shake, amount), 0.0, 28.0)


func update(delta: float) -> void:
	time += delta
	shake = move_toward(shake, 0.0, 80.0 * delta)

	# Yürüme animasyonu fazı (görsel)
	if engine != null:
		for f: FighterState in [engine.player, engine.opponent]:
			if f != null and f.is_grounded and f.stun_timer <= 0 and f.attack_timer <= 0 and absf(f.vx) > 0.4:
				_walk_p[f.is_player] = float(_walk_p[f.is_player]) + delta * 13.0

	# Parçacıklar
	var kept: Array[Dictionary] = []
	for p in particles:
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			continue
		p["vel"] = (p["vel"] as Vector2) + Vector2(0.0, float(p["gravity"]) * delta)
		if float(p.get("drag", 0.0)) > 0.0:
			p["vel"] = (p["vel"] as Vector2) * (1.0 - float(p["drag"]) * delta)
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
		p["rot"] = float(p["rot"]) + float(p["spin"]) * delta
		p["size"] = float(p["size"]) + float(p.get("grow", 0.0)) * delta
		kept.append(p)
	particles = kept

	# Şok halkaları
	var kept_rings: Array[Dictionary] = []
	for r in rings:
		r["life"] = float(r["life"]) - delta
		if float(r["life"]) > 0.0:
			kept_rings.append(r)
	rings = kept_rings

	# Uçan yazılar
	var kept_floaters: Array[Dictionary] = []
	for fl in floaters:
		fl["t"] = float(fl["t"]) + delta
		if float(fl["t"]) < float(fl["dur"]):
			fl["pos"] = (fl["pos"] as Vector2) + Vector2(0.0, -62.0 * delta)
			kept_floaters.append(fl)
	floaters = kept_floaters

	# SÜPER afişi
	if not banner.is_empty():
		banner["t"] = float(banner["t"]) + delta
		if float(banner["t"]) >= float(banner["dur"]):
			banner = {}

	# KO damgası
	if ko_elapsed >= 0.0:
		ko_elapsed += delta
		if ko_elapsed > 2.5:
			ko_elapsed = -1.0

	queue_redraw()


# ================================================================ EFEKT TETİKLERİ

func _target_of(f: FighterState) -> FighterState:
	if engine == null:
		return null
	return engine.opponent if f == engine.player else engine.player


func on_punch(f: FighterState, hit: bool) -> void:
	if not hit:
		return
	var target := _target_of(f)
	if target == null:
		return
	var accent: Color = CharacterData.accent(f.char_key)
	var pos := Vector2(f.x + float(f.facing) * 74.0, f.y - 60.0)
	_spawn_hit_sparks(pos, accent, 9, 240.0)
	rings.append({"pos": pos, "r0": 8.0, "r1": 46.0, "life": 0.2, "max": 0.2, "color": Color(1.0, 0.95, 0.75), "width": 4.0})
	_add_floater("-%d" % EqualStats.PUNCH_DAMAGE, pos + Vector2(0.0, -30.0), Color(1.0, 0.9, 0.35), false)


func on_jump(f: FighterState) -> void:
	_spawn_dust(Vector2(f.x, EqualStats.FLOOR_Y), 5, 90.0, 0.32)


func on_slam_start(_f: FighterState) -> void:
	pass


func on_slam_land(f: FighterState, hit: bool) -> void:
	var accent: Color = CharacterData.accent(f.char_key)
	var pos := Vector2(f.x, EqualStats.FLOOR_Y)
	rings.append({"pos": pos + Vector2(0.0, 4.0), "r0": 26.0, "r1": EqualStats.SLAM_RADIUS + 36.0, "life": 0.36, "max": 0.36, "color": accent.lightened(0.3), "width": 7.0, "squash": 0.34})
	rings.append({"pos": pos + Vector2(0.0, 4.0), "r0": 14.0, "r1": 86.0, "life": 0.28, "max": 0.28, "color": Color(1.0, 0.95, 0.8), "width": 4.0, "squash": 0.34})
	_spawn_dust(pos, 14, 230.0, 0.55)
	if hit:
		_spawn_hit_sparks(pos + Vector2(0.0, -24.0), accent, 12, 300.0)
		_add_floater("-%d" % EqualStats.SLAM_DAMAGE, pos + Vector2(0.0, -96.0), Color(1.0, 0.72, 0.3), true)


func on_super_activated(f: FighterState, hit: bool) -> void:
	var accent: Color = CharacterData.accent(f.char_key)
	var accent2: Color = CharacterData.accent2(f.char_key)
	banner = {
		"text": CharacterData.super_name(f.char_key),
		"name": CharacterData.display_name(f.char_key),
		"color": accent,
		"color2": accent2,
		"t": 0.0,
		"dur": 1.3,
		"miss": not hit,
	}
	if hit:
		var target := _target_of(f)
		var center := Vector2(f.x + float(f.facing) * 70.0, f.y - 62.0)
		rings.append({"pos": center, "r0": 20.0, "r1": 190.0, "life": 0.5, "max": 0.5, "color": accent.lightened(0.3), "width": 10.0})
		rings.append({"pos": center, "r0": 10.0, "r1": 120.0, "life": 0.38, "max": 0.38, "color": Color(1.0, 1.0, 1.0, 0.9), "width": 5.0})
		for i in 26:
			var ang := TAU * float(i) / 26.0 + _rng.randf_range(-0.1, 0.1)
			var speed := _rng.randf_range(260.0, 560.0)
			particles.append({
				"kind": "star" if i % 3 == 0 else "streak",
				"pos": center + Vector2(cos(ang), sin(ang)) * 18.0,
				"vel": Vector2(cos(ang), sin(ang)) * speed,
				"life": _rng.randf_range(0.32, 0.6), "max": 0.6, "size": _rng.randf_range(6.0, 12.0),
				"color": accent2 if i % 2 == 0 else accent.lightened(0.45), "gravity": 180.0, "rot": ang,
				"spin": _rng.randf_range(-5.0, 5.0), "drag": 2.0,
			})
		if target != null:
			_add_floater("-%d" % EqualStats.SUPER_DAMAGE, Vector2(target.x, target.y - 118.0), Color(1.0, 0.42, 0.45), true)
		shake = maxf(shake, 20.0)


func on_ko(winner: FighterState, loser: FighterState) -> void:
	ko_elapsed = 0.0
	ko_winner_key = winner.char_key
	var accent: Color = CharacterData.accent(winner.char_key)
	var accent2: Color = CharacterData.accent2(winner.char_key)
	# Kazananın etrafına yıldız/konfeti patlaması
	var center := Vector2(winner.x, EqualStats.FLOOR_Y - 70.0)
	for i in 28:
		var ang := TAU * float(i) / 28.0 + _rng.randf_range(-0.2, 0.2)
		var speed := _rng.randf_range(120.0, 330.0)
		particles.append({
			"kind": "confetti" if i % 2 == 0 else "star",
			"pos": center + Vector2(cos(ang), sin(ang) * 0.6) * 22.0,
			"vel": Vector2(cos(ang), sin(ang) * 0.8 - 0.6) * speed,
			"life": _rng.randf_range(0.8, 1.5), "max": 1.5, "size": _rng.randf_range(6.0, 11.0),
			"color": accent if i % 3 == 0 else (accent2 if i % 3 == 1 else Color(1.0, 0.95, 0.85)),
			"gravity": 260.0, "rot": _rng.randf_range(0.0, TAU), "spin": _rng.randf_range(-8.0, 8.0), "drag": 0.8,
		})
	if loser != null:
		_spawn_dust(Vector2(loser.x, EqualStats.FLOOR_Y), 10, 170.0, 0.5)


func _spawn_hit_sparks(pos: Vector2, color: Color, count: int, speed: float) -> void:
	for i in count:
		var ang := _rng.randf_range(0.0, TAU)
		var sp := _rng.randf_range(speed * 0.45, speed)
		particles.append({
			"kind": "star" if i % 3 == 0 else "streak",
			"pos": pos + Vector2(cos(ang), sin(ang)) * _rng.randf_range(2.0, 12.0),
			"vel": Vector2(cos(ang), sin(ang) * 0.8 - 0.2) * sp,
			"life": _rng.randf_range(0.2, 0.42), "max": 0.42, "size": _rng.randf_range(4.0, 8.0),
			"color": color.lightened(0.35) if i % 2 == 0 else Color(1.0, 0.93, 0.6),
			"gravity": 300.0, "rot": ang, "spin": _rng.randf_range(-6.0, 6.0), "drag": 2.2,
		})


func _spawn_dust(pos: Vector2, count: int, speed: float, life: float) -> void:
	for i in count:
		var ang := _rng.randf_range(PI * 0.95, PI * 2.05)
		var sp := _rng.randf_range(speed * 0.35, speed)
		particles.append({
			"kind": "dot", "pos": pos + Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-4.0, 2.0)),
			"vel": Vector2(cos(ang) * sp, sin(ang) * sp * 0.45 - 20.0),
			"life": _rng.randf_range(life * 0.6, life), "max": life, "size": _rng.randf_range(5.0, 10.0),
			"color": Color(0.93, 0.9, 0.84, 0.6), "gravity": 60.0, "rot": 0.0, "spin": 0.0, "drag": 2.6, "grow": 14.0,
		})


func _add_floater(text: String, pos: Vector2, color: Color, big: bool) -> void:
	floaters.append({"text": text, "pos": pos, "color": color, "t": 0.0, "dur": 0.75 if not big else 0.95, "size": 44 if big else 34})


# ================================================================ ÇİZİM

func _draw() -> void:
	var view := get_viewport_rect().size
	var off := Vector2((view.x - VIEW_W) * 0.5, (view.y - VIEW_H) * 0.5)
	var sh := Vector2.ZERO
	if shake > 0.05:
		sh = Vector2(sin(time * 73.0) + sin(time * 131.0) * 0.5, cos(time * 57.0) + cos(time * 97.0) * 0.5) * shake * 0.8
	var world := off + sh

	_draw_background(view, off, world)
	_draw_ring(world)
	if engine != null:
		_draw_fighter_layer(world)
		_draw_effects(world)
		_draw_banner(world)
		_draw_ko(world)


func _draw_background(view: Vector2, off: Vector2, world: Vector2) -> void:
	# Dikey gradyan (bantlarla)
	var top := Color(0.13, 0.07, 0.27)
	var mid := Color(0.09, 0.05, 0.19)
	var bot := Color(0.04, 0.025, 0.09)
	var bands := 18
	for i in bands:
		var t := float(i) / float(bands - 1)
		var col := top.lerp(mid, clampf(t / 0.5, 0.0, 1.0)) if t < 0.5 else mid.lerp(bot, clampf((t - 0.5) / 0.5, 0.0, 1.0))
		draw_rect(Rect2(0.0, view.y * float(i) / float(bands), view.x, view.y / float(bands) + 1.0), col)

	# Sahne ışıkları (yumuşak renkli hale)
	DrawUtil.ellipse(self, Vector2(world.x + 640.0, world.y + 396.0), 640.0, 230.0, Color(0.35, 0.2, 0.65, 0.16), 32)
	DrawUtil.ellipse(self, Vector2(world.x + 250.0, world.y + 210.0), 260.0, 150.0, Color(0.55, 0.25, 0.7, 0.10), 28)
	DrawUtil.ellipse(self, Vector2(world.x + 1030.0, world.y + 210.0), 260.0, 150.0, Color(0.2, 0.4, 0.75, 0.10), 28)

	# Seyirci (3 sıra)
	var excite := 0.0
	if not banner.is_empty():
		excite = 1.0
	if ko_elapsed >= 0.0:
		excite = 1.0
	for c in _crowd:
		var row: int = int(c["row"])
		var bob := sin(time * (2.2 + float(row) * 0.2) + float(c["phase"])) * (2.0 + excite * 3.5)
		var hx: float = world.x + float(c["x"])
		var hy: float = world.y + float(c["y"]) + bob
		var r: float = float(c["r"])
		var shirt: Color = SHIRT_COLORS[int(c["shirt"])].darkened(0.18 + 0.1 * float(2 - row))
		var skin: Color = SKIN_COLORS[int(c["skin"])].darkened(0.1 + 0.08 * float(2 - row))
		# omuzlar
		DrawUtil.ellipse(self, Vector2(hx, hy + r * 1.55), r * 1.55, r * 1.15, shirt, 12)
		# kafa
		draw_circle(Vector2(hx, hy), r, skin)
		# saç / bere
		DrawUtil.arc(self, Vector2(hx, hy), r * 0.98, r * 0.9, PI + 0.15, TAU - 0.15, shirt.lightened(0.12), r * 0.42, 8)
		if bool(c["stick"]):
			var sc: Color = STICK_COLORS[int(c["stick_col"])]
			var wave := sin(time * 5.0 + float(c["phase"])) * 5.0
			var a := Vector2(hx + r * 1.2, hy + r * 0.7)
			var b := Vector2(hx + r * 2.0 + wave, hy - r * 1.6 + bob * 0.6)
			draw_line(a, b, Color(sc.r, sc.g, sc.b, 0.22), 9.0, true)
			draw_line(a, b, sc.lightened(0.25), 3.5, true)

	# Işık huzmeleri
	var beam1 := PackedVector2Array([
		Vector2(world.x + 420.0, off.y - 30.0), Vector2(world.x + 520.0, off.y - 30.0),
		Vector2(world.x + 840.0 + sin(time * 0.5) * 70.0, world.y + 560.0), Vector2(world.x + 560.0 + sin(time * 0.5) * 70.0, world.y + 560.0),
	])
	DrawUtil.poly(self, beam1, Color(1.0, 0.86, 0.55, 0.055))
	var beam2 := PackedVector2Array([
		Vector2(world.x + 760.0, off.y - 30.0), Vector2(world.x + 860.0, off.y - 30.0),
		Vector2(world.x + 720.0 + sin(time * 0.44 + 1.3) * 70.0, world.y + 560.0), Vector2(world.x + 440.0 + sin(time * 0.44 + 1.3) * 70.0, world.y + 560.0),
	])
	DrawUtil.poly(self, beam2, Color(0.5, 0.75, 1.0, 0.05))

	# Seyirci ile ring arasında koyu bariyer
	draw_rect(Rect2(world.x - 40.0, world.y + 330.0, 1360.0, 34.0), Color(0.03, 0.02, 0.07, 0.55))
	draw_rect(Rect2(world.x + 100.0, world.y + 356.0, 1080.0, 24.0), Color(0.05, 0.04, 0.1, 0.7))
	# Bariyer üzerinde küçük reklam panosu çizgileri
	var ad_cols := [Color(0.95, 0.75, 0.2, 0.55), Color(0.3, 0.85, 0.95, 0.45), Color(0.9, 0.3, 0.45, 0.5)]
	for i in 9:
		var ax := world.x + 150.0 + float(i) * 115.0
		DrawUtil.rr(self, Rect2(ax, world.y + 362.0, 78.0, 11.0), 3.0, ad_cols[i % 3])


func _draw_ring(world: Vector2) -> void:
	# Zemin gölgesi
	DrawUtil.ellipse(self, Vector2(world.x + 640.0, world.y + 690.0), 570.0, 30.0, Color(0.0, 0.0, 0.0, 0.38), 36)

	# Ön apron
	DrawUtil.rr(self, Rect2(world.x + 116.0, world.y + 620.0, 1048.0, 54.0), 10.0, Color(0.06, 0.09, 0.2))
	DrawUtil.rr(self, Rect2(world.x + 120.0, world.y + 620.0, 1040.0, 46.0), 8.0, Color(0.08, 0.12, 0.27))
	DrawUtil.line(self, Vector2(world.x + 130.0, world.y + 622.0), Vector2(world.x + 1150.0, world.y + 622.0), Color(0.95, 0.76, 0.28, 0.9), 3.0)
	var f_disp := DrawUtil.font_display()
	DrawUtil.text_c(self, f_disp, world.x + 640.0, world.y + 658.0, "BRAWL RINGI", 36, Color(1.0, 0.86, 0.35, 0.92), Color(0.03, 0.03, 0.08, 0.8), 8)
	for side in [-1.0, 1.0]:
		DrawUtil.poly(self, DrawUtil.star_points(Vector2(world.x + 640.0 + side * 190.0, world.y + 648.0), 11.0, 4.6, 5), Color(1.0, 0.86, 0.35, 0.85))
		DrawUtil.poly(self, DrawUtil.star_points(Vector2(world.x + 640.0 + side * 222.0, world.y + 648.0), 6.5, 2.8, 5), Color(1.0, 0.86, 0.35, 0.65))
	# Apron alt ışık noktaları
	for i in 13:
		draw_circle(Vector2(world.x + 190.0 + float(i) * 75.0, world.y + 660.0), 2.4, Color(0.4, 0.85, 1.0, 0.55))

	# Tuval (ring zemini)
	DrawUtil.rr(self, Rect2(world.x + 128.0, world.y + 550.0, 1024.0, 74.0), 10.0, Color(0.07, 0.06, 0.12))
	DrawUtil.rr(self, Rect2(world.x + 132.0, world.y + 552.0, 1016.0, 68.0), 8.0, Color(0.90, 0.86, 0.79))
	DrawUtil.rr(self, Rect2(world.x + 150.0, world.y + 558.0, 980.0, 50.0), 6.0, Color(0.96, 0.93, 0.87))
	DrawUtil.line(self, Vector2(world.x + 150.0, world.y + 558.0), Vector2(world.x + 1130.0, world.y + 558.0), Color(1.0, 1.0, 1.0, 0.55), 2.0)
	# Köşe şeritleri
	DrawUtil.poly(self, PackedVector2Array([
		Vector2(world.x + 150.0, world.y + 608.0), Vector2(world.x + 176.0, world.y + 608.0),
		Vector2(world.x + 222.0, world.y + 560.0), Vector2(world.x + 196.0, world.y + 560.0),
	]), Color(0.55, 0.3, 0.85, 0.75))
	DrawUtil.poly(self, PackedVector2Array([
		Vector2(world.x + 1104.0, world.y + 608.0), Vector2(world.x + 1130.0, world.y + 608.0),
		Vector2(world.x + 1084.0, world.y + 560.0), Vector2(world.x + 1058.0, world.y + 560.0),
	]), Color(0.95, 0.72, 0.2, 0.8))
	# Orta logo
	DrawUtil.ellipse(self, Vector2(world.x + 640.0, world.y + 589.0), 78.0, 20.0, Color(0.82, 0.2, 0.26, 0.9), 28)
	DrawUtil.ellipse(self, Vector2(world.x + 640.0, world.y + 589.0), 64.0, 15.0, Color(0.96, 0.93, 0.87), 28)
	DrawUtil.text_c(self, f_disp, world.x + 640.0, world.y + 597.0, "BRAWL", 25, Color(0.45, 0.12, 0.22, 0.9))
	# Halat gölgeleri (tuval üzerine düşen)
	DrawUtil.ellipse(self, Vector2(world.x + 640.0, world.y + 602.0), 500.0, 8.0, Color(0.0, 0.0, 0.0, 0.06), 24)

	# Direkler + turnbuckle pedleri + halatlar
	for px in POST_XS:
		DrawUtil.rr(self, Rect2(world.x + px - 9.0, world.y + 360.0, 18.0, 282.0), 6.0, Color(0.05, 0.04, 0.09))
		DrawUtil.rr(self, Rect2(world.x + px - 7.0, world.y + 362.0, 12.0, 278.0), 5.0, Color(0.17, 0.15, 0.26))
		DrawUtil.line(self, Vector2(world.x + px - 4.0, world.y + 368.0), Vector2(world.x + px - 4.0, world.y + 632.0), Color(1.0, 1.0, 1.0, 0.14), 2.0)
		# alt taban
		DrawUtil.rr(self, Rect2(world.x + px - 14.0, world.y + 606.0, 28.0, 36.0), 6.0, Color(0.08, 0.07, 0.13))
		# üst altın topuz
		draw_circle(Vector2(world.x + px, world.y + 356.0), 13.0, Color(0.05, 0.04, 0.09))
		draw_circle(Vector2(world.x + px, world.y + 356.0), 10.0, Color(0.96, 0.77, 0.26))
		draw_circle(Vector2(world.x + px - 3.0, world.y + 353.0), 3.0, Color(1.0, 1.0, 1.0, 0.5))

	for i in ROPE_YS.size():
		var ry: float = ROPE_YS[i]
		var col: Color = ROPE_COLORS[i]
		# halat: hafif sarkan 3 katmanlı çizgi
		var pts := PackedVector2Array()
		for s in 25:
			var t := float(s) / 24.0
			pts.append(Vector2(world.x + lerpf(144.0, 1136.0, t), world.y + ry + 9.0 * sin(PI * t)))
		draw_polyline(pts, Color(0.0, 0.0, 0.0, 0.28), 9.0, true)
		draw_polyline(pts, col.darkened(0.15), 7.0, true)
		draw_polyline(pts, col, 5.0, true)
		# parlama (üst yarı)
		var hi := PackedVector2Array()
		for s in 25:
			var t2 := float(s) / 24.0
			hi.append(Vector2(world.x + lerpf(144.0, 1136.0, t2), world.y + ry + 9.0 * sin(PI * t2) - 1.6))
		draw_polyline(hi, Color(1.0, 1.0, 1.0, 0.28), 1.6, true)
		# turnbuckle pedleri
		for px in POST_XS:
			DrawUtil.rr(self, Rect2(world.x + px - 14.0, world.y + ry - 15.0, 28.0, 30.0), 9.0, Color(0.05, 0.04, 0.09))
			DrawUtil.rr(self, Rect2(world.x + px - 11.0, world.y + ry - 12.0, 22.0, 24.0), 7.0, col.darkened(0.1))
			DrawUtil.rr(self, Rect2(world.x + px - 7.0, world.y + ry - 8.0, 14.0, 6.0), 3.0, Color(1.0, 1.0, 1.0, 0.25))


func _draw_fighter_layer(world: Vector2) -> void:
	if engine.player == null or engine.opponent == null:
		return
	# 1) Gölgeler
	for f: FighterState in [engine.player, engine.opponent]:
		var shrink := clampf(1.0 - (EqualStats.FLOOR_Y - f.y) / 360.0, 0.45, 1.0)
		var shadow_center := Vector2(world.x + f.x, world.y + EqualStats.FLOOR_Y + 4.0)
		if f.hp <= 0 and f.is_grounded:
			DrawUtil.ellipse(self, shadow_center, 58.0, 9.0, Color(0.0, 0.0, 0.0, 0.3), 24)
		else:
			DrawUtil.ellipse(self, shadow_center, 30.0 * shrink, 8.0 * shrink, Color(0.0, 0.0, 0.0, 0.34), 20)

	# 2) SÜPER hazır auraları + çarpma hız çizgileri
	for f: FighterState in [engine.player, engine.opponent]:
		if f.hp <= 0:
			continue
		var accent: Color = CharacterData.accent(f.char_key)
		if f.super_ready():
			var pulse := 0.5 + 0.5 * sin(time * 6.5 + (0.0 if f.is_player else 1.7))
			var base := Vector2(world.x + f.x, world.y + EqualStats.FLOOR_Y + 3.0)
			DrawUtil.ellipse(self, base, 40.0 + 6.0 * pulse, 11.0 + 2.0 * pulse, Color(accent.r, accent.g, accent.b, 0.18 + 0.1 * pulse), 24)
			DrawUtil.ellipse_outline(self, base, 38.0 + 6.0 * pulse, 10.5 + 2.0 * pulse, Color(accent.r, accent.g, accent.b, 0.85), 3.0, 24)
			for k in 4:
				var ph := fmod(time * 1.6 + float(k) * 0.27 + (0.0 if f.is_player else 0.5), 1.0)
				var sx := f.x + sin(float(k) * 2.4 + 0.7) * (26.0 + 8.0 * pulse)
				var sy := EqualStats.FLOOR_Y - 18.0 - ph * 86.0
				draw_circle(Vector2(world.x + sx, world.y + sy), 3.2 * (1.0 - ph) + 0.8, Color(accent.r, accent.g, accent.b, 0.85 * (1.0 - ph * 0.6)))
				DrawUtil.poly(self, DrawUtil.star_points(Vector2(world.x + sx, world.y + sy), 6.0 * (1.0 - ph) + 1.5, 2.4, 4, time * 2.0 + float(k)), Color(1.0, 1.0, 1.0, 0.7 * (1.0 - ph)))
		if f.is_slamming:
			# hızlı düşüş çizgileri
			for k in 5:
				var lx := f.x - 24.0 + float(k) * 12.0
				var top_y := f.y - 96.0 - float((k * 13) % 30) - 12.0
				draw_line(Vector2(world.x + lx, world.y + top_y), Vector2(world.x + lx, world.y + f.y - 8.0), Color(1.0, 1.0, 1.0, 0.22 + 0.05 * float(k % 2)), 3.0, true)
		if f.is_super_active:
			var aura := Vector2(world.x + f.x, world.y + f.y - 54.0)
			var pulse2 := 0.5 + 0.5 * sin(time * 18.0)
			DrawUtil.ellipse(self, aura, 56.0 + 4.0 * pulse2, 70.0, Color(accent.r, accent.g, accent.b, 0.14), 24)
			DrawUtil.ellipse_outline(self, Vector2(world.x + f.x, world.y + EqualStats.FLOOR_Y + 3.0), 44.0 + 8.0 * pulse2, 12.0, Color(accent.r, accent.g, accent.b, 0.9), 4.0, 24)

	# 3) Gövdeler (önce rakip, sonra oyuncu önde)
	for f: FighterState in [engine.opponent, engine.player]:
		_draw_one_fighter(world, f)

	# 4) İsim etiketleri ("SEN" / "RAKİP")
	var f_ui := DrawUtil.font_ui()
	for f: FighterState in [engine.player, engine.opponent]:
		if f.hp <= 0:
			continue
		var tag_color := Color(0.25, 0.85, 1.0) if f.is_player else Color(1.0, 0.42, 0.45)
		var label := "SEN" if f.is_player else "RAKİP"
		var tx := world.x + clampf(f.x, EqualStats.RING_LEFT, EqualStats.RING_RIGHT)
		var ty := world.y + f.y - 122.0
		DrawUtil.rr(self, Rect2(tx - 36.0, ty - 13.0, 72.0, 25.0), 12.0, Color(0.06, 0.05, 0.12, 0.82))
		DrawUtil.rr_outline(self, Rect2(tx - 36.0, ty - 13.0, 72.0, 25.0), 12.0, Color(tag_color.r, tag_color.g, tag_color.b, 0.9), 2.0)
		DrawUtil.text_cv(self, f_ui, tx, ty, label, 14, Color(1.0, 1.0, 1.0))


func _draw_one_fighter(world: Vector2, f: FighterState) -> void:
	var accent: Color = CharacterData.accent(f.char_key)
	var opts := {
		"time": time,
		"flash": clampf(float(f.hit_flash) / 9.0, 0.0, 1.0),
		"stunned": f.stun_timer > 0 and f.hp > 0,
		"ko": f.hp <= 0,
		"airborne": not f.is_grounded,
		"slamming": f.is_slamming,
		"super_active": f.is_super_active,
		"punch": 0.0,
		"walk": float(_walk_p[f.is_player]),
		# Oyuncunun marketten kuşandığı kozmetik (rakip varsayılan görünümde kalır).
		"cosmetic": Shop.equipped_id(f.char_key) if f.is_player else "",
	}
	if f.is_punching():
		var p := clampf(1.0 - float(f.attack_timer) / float(EqualStats.PUNCH_LOCK_TICKS), 0.0, 1.0)
		opts["punch"] = sin(p * PI)
	if f.hp <= 0 and f.is_grounded:
		# Nakavt: yerde yatıyor (görsel olarak halat dibine taşmasın)
		var lx := f.x
		if f.facing >= 0:
			lx = minf(lx, EqualStats.RING_RIGHT - 78.0)
		else:
			lx = maxf(lx, EqualStats.RING_LEFT + 78.0)
		draw_set_transform(Vector2(world.x + lx, world.y + EqualStats.FLOOR_Y - 4.0), -PI * 0.5 * float(f.facing), Vector2(float(f.facing), 1.0))
		FighterArt.draw_local(self, f.char_key, opts)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		FighterArt.draw_fighter(self, f.char_key, Vector2(world.x + f.x, world.y + f.y), f.facing, 1.0, opts)
	# Sersemleme yıldızları (KO olmayan)
	if f.stun_timer > 8 and f.hp > 0:
		var head := Vector2(world.x + f.x, world.y + f.y - 112.0)
		for k in 3:
			var a := time * 5.0 + float(k) * TAU / 3.0
			var sp := head + Vector2(cos(a) * 28.0, sin(a) * 7.0)
			DrawUtil.poly(self, DrawUtil.star_points(sp, 6.5, 2.8, 5, a), Color(1.0, 0.9, 0.35, 0.9))
	# SÜPER aktifken ekstra ışık çizgileri
	if f.is_super_active:
		var c := Vector2(world.x + f.x, world.y + f.y - 56.0)
		for k in 10:
			var a2 := time * 3.0 + float(k) * TAU / 10.0
			var r1 := 54.0
			var r2 := 80.0 + 16.0 * sin(time * 14.0 + float(k) * 1.9)
			draw_line(c + Vector2(cos(a2), sin(a2)) * r1, c + Vector2(cos(a2), sin(a2)) * r2, Color(accent.r, accent.g, accent.b, 0.55), 4.0, true)


func _draw_effects(world: Vector2) -> void:
	# Şok halkaları
	for r in rings:
		var life := float(r["life"])
		var maxl := float(r["max"])
		var u := 1.0 - clampf(life / maxl, 0.0, 1.0)
		var rad := lerpf(float(r["r0"]), float(r["r1"]), 1.0 - pow(1.0 - u, 2.2))
		var alpha := clampf(life / maxl, 0.0, 1.0)
		var col: Color = r["color"]
		var pos: Vector2 = world + (r["pos"] as Vector2)
		var w := float(r["width"]) * (0.35 + 0.65 * alpha)
		if r.has("squash"):
			var sq := float(r["squash"])
			DrawUtil.ellipse(self, pos, rad, rad * sq, Color(col.r, col.g, col.b, alpha * 0.12), 32)
			DrawUtil.ellipse_outline(self, pos, rad, rad * sq, Color(col.r, col.g, col.b, alpha), w, 32)
			DrawUtil.ellipse_outline(self, pos, rad * 0.68, rad * 0.68 * sq, Color(1.0, 1.0, 1.0, alpha * 0.65), w * 0.45, 28)
		else:
			DrawUtil.ellipse_outline(self, pos, rad, rad, Color(col.r, col.g, col.b, alpha), w, 28)
			DrawUtil.ellipse_outline(self, pos, rad * 0.7, rad * 0.7, Color(1.0, 1.0, 1.0, alpha * 0.5), w * 0.4, 24)

	# Parçacıklar
	for p in particles:
		var life := float(p["life"])
		var maxl := float(p["max"])
		var a := clampf(life / maxl, 0.0, 1.0)
		var pos2: Vector2 = world + (p["pos"] as Vector2)
		var col2: Color = p["color"]
		var sz := float(p["size"])
		match str(p["kind"]):
			"star":
				DrawUtil.poly(self, DrawUtil.star_points(pos2, sz * (0.6 + 0.4 * a), sz * 0.42, 5, float(p["rot"])), Color(col2.r, col2.g, col2.b, a))
			"streak":
				var back := (p["vel"] as Vector2).normalized() * -sz * 1.8
				draw_line(pos2 + back, pos2, Color(col2.r, col2.g, col2.b, a), maxf(2.0, sz * 0.55), true)
				draw_circle(pos2, sz * 0.32, Color(1.0, 1.0, 1.0, a * 0.8))
			"confetti":
				draw_set_transform(pos2, float(p["rot"]), Vector2.ONE)
				draw_rect(Rect2(-sz * 0.5, -sz * 0.3, sz, sz * 0.6), Color(col2.r, col2.g, col2.b, a))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_:
				draw_circle(pos2, sz, Color(col2.r, col2.g, col2.b, a))

	# Uçan hasar yazıları
	var f_disp := DrawUtil.font_display()
	for fl in floaters:
		var t := float(fl["t"])
		var dur := float(fl["dur"])
		var a2 := clampf((dur - t) / 0.25, 0.0, 1.0)
		var pop := 1.0 + 0.35 * exp(-t * 14.0) * sin(t * 26.0)
		if t < 0.08:
			pop = 0.6 + 0.4 * (t / 0.08) + 0.25
		var size := maxi(8, int(float(fl["size"]) * pop))
		var col3: Color = fl["color"]
		DrawUtil.text_c(self, f_disp, world.x + (fl["pos"] as Vector2).x, world.y + (fl["pos"] as Vector2).y, str(fl["text"]), size, Color(col3.r, col3.g, col3.b, a2), Color(0.06, 0.04, 0.1, a2), 10)


func _draw_banner(world: Vector2) -> void:
	if banner.is_empty():
		return
	var t := float(banner["t"])
	var dur := float(banner["dur"])
	var col: Color = banner["color"]
	var col2: Color = banner["color2"]
	var miss := bool(banner["miss"])
	var alpha := clampf(t / 0.07, 0.0, 1.0) * clampf((dur - t) / 0.25, 0.0, 1.0)
	if alpha <= 0.0:
		return
	var pop := 1.0
	if t < 0.24:
		var u := t / 0.24
		pop = 0.5 + 0.5 * (1.0 - pow(1.0 - u, 3.0)) + 0.14 * sin(u * PI) * (1.0 - u)
	if miss:
		pop = 0.85
	var cx := world.x + 640.0
	var cy := world.y + 238.0

	# Arkada dönen ışınlar
	if not miss:
		for i in 20:
			var ang := TAU * float(i) / 20.0 + time * 0.7
			var r_in := 96.0 * pop
			var r_out := (190.0 + 46.0 * sin(float(i) * 2.3 + time * 9.0)) * pop
			var c := col2 if i % 2 == 0 else col.lightened(0.35)
			draw_line(Vector2(cx + cos(ang) * r_in, cy + sin(ang) * r_in * 0.62), Vector2(cx + cos(ang) * r_out, cy + sin(ang) * r_out * 0.62), Color(c.r, c.g, c.b, 0.26 * alpha), 7.0, true)

	# Eğik koyu bant
	var band := PackedVector2Array([
		Vector2(cx - 560.0, cy - 64.0), Vector2(cx + 560.0, cy - 82.0),
		Vector2(cx + 560.0, cy + 68.0), Vector2(cx - 560.0, cy + 86.0),
	])
	DrawUtil.poly(self, band, Color(0.06, 0.04, 0.13, 0.84 * alpha))
	DrawUtil.line(self, Vector2(cx - 560.0, cy - 64.0), Vector2(cx + 560.0, cy - 82.0), Color(col.r, col.g, col.b, 0.95 * alpha), 5.0)
	DrawUtil.line(self, Vector2(cx - 560.0, cy + 86.0), Vector2(cx + 560.0, cy + 68.0), Color(col.r, col.g, col.b, 0.95 * alpha), 5.0)
	DrawUtil.line(self, Vector2(cx - 560.0, cy - 55.0), Vector2(cx + 560.0, cy - 73.0), Color(1.0, 1.0, 1.0, 0.16 * alpha), 2.0)

	# Üst etiket: SÜPER! + karakter adı
	var f_ui := DrawUtil.font_ui()
	var label := "SÜPER!  •  " + str(banner["name"]).to_upper()
	DrawUtil.text_c(self, f_ui, cx, cy - 74.0, label, 24, Color(col2.r, col2.g, col2.b, alpha), Color(0.05, 0.04, 0.1, alpha), 8)
	if miss:
		DrawUtil.text_c(self, f_ui, cx, cy + 98.0, "ISKA!  (SÜPER BAR BOŞA GİTTİ)", 20, Color(1.0, 0.55, 0.5, alpha), Color(0.05, 0.04, 0.1, alpha), 7)

	# Ana yazı: karakterin süper adı
	var f_disp := DrawUtil.font_display()
	var text := str(banner["text"])
	var size := maxi(12, int(106.0 * pop))
	var fill := col.lightened(0.55) if not miss else col.lightened(0.3)
	fill.a = alpha
	var outline := Color(0.06, 0.04, 0.11, alpha)
	# hafif eğimli, kocaman konturlu yazı
	draw_set_transform(Vector2(cx, cy + 22.0), -0.035, Vector2.ONE)
	var w := DrawUtil.text_width(f_disp, text, size)
	var pos := Vector2(-w * 0.5, 0.0)
	# renkli gölge
	draw_string(f_disp, pos + Vector2(0.0, 9.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, Color(0.0, 0.0, 0.0, 0.5 * alpha))
	draw_string_outline(f_disp, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 20, outline)
	draw_string_outline(f_disp, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 10, Color(col2.r * 0.6, col2.g * 0.6, col2.b * 0.6, alpha))
	draw_string(f_disp, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, fill)
	# üst yarı parlaması
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_ko(world: Vector2) -> void:
	if ko_elapsed < 0.0:
		return
	var t := ko_elapsed
	var alpha := clampf(t / 0.06, 0.0, 1.0) * clampf((2.5 - t) / 0.35, 0.0, 1.0)
	if alpha <= 0.0:
		return
	var pop := 1.0
	if t < 0.22:
		var u := t / 0.22
		pop = 2.1 - 1.1 * (1.0 - pow(1.0 - u, 3.0))
	# Hafif büyüyüp sabitlenen, sağa yatık damga
	var center := Vector2(world.x + 640.0, world.y + 262.0)
	draw_set_transform(center, -0.09, Vector2(pop, pop))
	var f_disp := DrawUtil.font_display()
	var text := "K.O.!"
	var w := DrawUtil.text_width(f_disp, text, 150)
	var pos := Vector2(-w * 0.5, 52.0)
	draw_string(f_disp, pos + Vector2(0.0, 10.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 150, Color(0.0, 0.0, 0.0, 0.45 * alpha))
	draw_string_outline(f_disp, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 150, 28, Color(0.06, 0.04, 0.11, alpha))
	draw_string_outline(f_disp, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 150, 14, Color(0.93, 0.16, 0.25, alpha))
	draw_string(f_disp, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 150, Color(1.0, 0.97, 0.92, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
