extends SceneTree
## Headless mantık testleri: godot --headless --path . --script res://tests/test_engine.gd
## Oyunun kurallarını (hasar, menzil, cooldown, süper, zıplama, çarpma, KO, AI) doğrular.

var _passed := 0
var _failed := 0
var _messages: Array[String] = []


func _initialize() -> void:
	print("=== BRAWL RINGI - MOTOR TESTLERI ===")
	_test_equal_stats()
	_test_character_data()
	_test_idle_and_ai_approach()
	_test_punch_damage_charge_and_cooldown()
	_test_missed_punch_gives_no_charge()
	_test_super_hit_launch_and_landing()
	_test_super_miss_burns_bar()
	_test_jump_physics()
	_test_slam_hit()
	_test_slam_miss()
	_test_ko_by_punch()
	_test_ko_by_ai()
	_test_ai_super_and_jumps()
	_test_separation_and_bounds()
	_test_no_per_character_stats()
	_test_difficulty_ramp()
	_test_shop_and_cosmetics()
	print("")
	if _failed == 0:
		print("SONUC: TUM MOTOR TESTLERI GECTI (%d kontrol)" % _passed)
		quit(0)
	else:
		print("SONUC: %d BASARISIZ / %d basarili" % [_failed, _passed])
		quit(1)


# ---------------------------------------------------------------- yardımcılar

func check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS  " + msg)
	else:
		_failed += 1
		print("  FAIL  " + msg)
		_messages.append(msg)


func check_eq(actual: Variant, expected: Variant, msg: String) -> void:
	check(actual == expected, "%s (beklenen %s, gelen %s)" % [msg, str(expected), str(actual)])


func check_near(actual: float, expected: float, eps: float, msg: String) -> void:
	check(absf(actual - expected) <= eps, "%s (beklenen %.3f +-%.3f, gelen %.3f)" % [msg, expected, eps, actual])


func new_engine(player_key: String = "rhea", opp_key: String = "cena", seed_value: int = 1234) -> GameEngine:
	var e := GameEngine.new()
	e.setup(player_key, opp_key, seed_value)
	return e


## AI'yi test boyunca pasif tutar (hareket etmez, saldırmaz).
func step_passive(e: GameEngine, input: Dictionary = {}) -> void:
	e._ai_jump_timer = 1000000
	e._ai_slam_countdown = -1
	if e.opponent != null and e.opponent.is_alive():
		e.opponent.stun_timer = 20
		e.opponent.attack_cooldown = 999
	e.step(input)


func wait_player_ready(e: GameEngine, max_ticks: int = 120) -> int:
	var ticks := 0
	while ticks < max_ticks and not (e.player.attack_cooldown <= 0 and e.player.attack_timer <= 0 and e.player.stun_timer <= 0):
		step_passive(e)
		ticks += 1
	return ticks


func place(e: GameEngine, px: float, ox: float) -> void:
	e.player.x = px
	e.player.y = EqualStats.FLOOR_Y
	e.player.vx = 0.0
	e.player.vy = 0.0
	e.player.is_grounded = true
	e.player.attack_timer = 0
	e.player.attack_cooldown = 0
	e.player.stun_timer = 0
	e.player.facing = 1
	e.opponent.x = ox
	e.opponent.y = EqualStats.FLOOR_Y
	e.opponent.vx = 0.0
	e.opponent.vy = 0.0
	e.opponent.is_grounded = true
	e.opponent.is_slamming = false
	e.opponent.attack_timer = 0
	e.opponent.attack_cooldown = 999
	e.opponent.stun_timer = 0
	e.opponent.facing = -1


# ---------------------------------------------------------------- testler

func _test_equal_stats() -> void:
	print("[1] EqualStats tasarim degerleri")
	check_eq(EqualStats.MAX_HP, 100, "MAX_HP")
	check_near(EqualStats.SPEED, 5.6, 0.0001, "SPEED")
	check_eq(EqualStats.PUNCH_DAMAGE, 11, "PUNCH_DAMAGE")
	check_eq(EqualStats.SLAM_DAMAGE, 16, "SLAM_DAMAGE")
	check_eq(EqualStats.SUPER_DAMAGE, 28, "SUPER_DAMAGE")
	check_eq(EqualStats.SUPER_GAIN_PER_HIT, 25, "SUPER_GAIN_PER_HIT")
	check_eq(EqualStats.SUPER_GAIN_PER_HIT * 4, 100, "4 vuruş = %100 süper")
	check_near(EqualStats.GRAVITY, 0.72, 0.0001, "GRAVITY")
	check_near(EqualStats.JUMP_FORCE, -15.5, 0.0001, "JUMP_FORCE")
	check_near(EqualStats.FIGHTER_WIDTH, 64.0, 0.0001, "FIGHTER_WIDTH")
	check_near(EqualStats.FIGHTER_HEIGHT, 96.0, 0.0001, "FIGHTER_HEIGHT")
	check_eq(EqualStats.PUNCH_RANGE, 105.0, "Yumruk/süper menzili 105 px")
	check_eq(EqualStats.add_super(75, 25), 100, "add_super 75+25=100")
	check_eq(EqualStats.add_super(90, 25), 100, "add_super 100'ü aşmaz")


func _test_character_data() -> void:
	print("[2] Karakter verisi (tek kaynak)")
	check_eq(CharacterData.ORDER.size(), 6, "6 karakter")
	var expected := {
		"rhea": ["Rhea Ripley", "RIPTIDE!"],
		"iosky": ["Iyo Sky", "MOONSAULT!"],
		"cena": ["John Cena", "ATTITUDE ADJ.!"],
		"undertaker": ["Undertaker", "TOMBSTONE!"],
		"rey": ["Rey Mysterio", "619!"],
		"dominik": ["Dominik Mysterio", "FROG SPLASH!"],
	}
	for id in CharacterData.ORDER:
		var d := CharacterData.get_char(id)
		check(d.has("name") and d.has("short") and d.has("super") and d.has("accent") and d.has("accent2") and d.has("bio"), "veri alanları tam: " + id)
		check_eq(str(d["name"]), expected[id][0], "isim: " + id)
		check_eq(str(d["super"]), expected[id][1], "süper adı: " + id)
		check(FighterArt.LOOKS.has(id), "görsel paleti var: " + id)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var opp := CharacterData.random_opponent(rng, "rhea")
	check(opp != "rhea" and CharacterData.ORDER.has(opp), "rastgele rakip oyuncudan farklı seçilir")


func _test_idle_and_ai_approach() -> void:
	print("[3] Boş giriş + AI'nin oyuncuya yürümesi")
	var e := new_engine("rhea", "cena", 5)
	var start_dx: float = absf(e.opponent.x - e.player.x)
	for i in 30:
		e.step({})
	var mid_dx: float = absf(e.opponent.x - e.player.x)
	check(mid_dx < start_dx - 150.0, "AI yarım saniyede oyuncuya yaklaştı (%.0f -> %.0f)" % [start_dx, mid_dx])
	check_eq(e.player.x, 430.0, "Henüz temas yokken oyuncu yerinde kalır")
	check_eq(e.player.hp, 100, "İlk 30 tick'te hasar yok")
	# Pasif AI ile 60 tick: hareket girişi olmayan oyuncu kıpırdamaz
	var e2 := new_engine("rhea", "cena", 6)
	place(e2, 430.0, 1000.0)
	for i in 60:
		step_passive(e2)
	check_eq(e2.player.x, 430.0, "Hareket girişi yokken oyuncu 60 tick yerinde kalır")
	check_eq(e2.player.super_charge, 0, "Boş girişte süper dolmaz")
	check(e2.player.is_grounded and e2.opponent.is_grounded, "İkisi de yerde")
	check(e2.active, "Maç devam ediyor")
	# Serbest AI (kolay zorluk): menzile girince hemen vurmaz, ilk saniyede nefes payi verir
	var e3 := new_engine("rhea", "cena", 5)
	var first_hit_tick := -1
	for i in 60:
		e3.step({})
		if first_hit_tick == -1 and e3.player.hp < 100:
			first_hit_tick = i + 1
	check_eq(e3.player.hp, 100, "AI ilk saniyede hemen saldirmadi (48 tick'te can 100 kaldi)")
	check_eq(e3.opponent.attack_cooldown, 0, "AI'nin cooldown'u yok ama nefes payi bekliyor")
	for i in 140:
		e3.step({})
		if first_hit_tick == -1 and e3.player.hp < 100:
			first_hit_tick = i + 61
	check(first_hit_tick > 60 and first_hit_tick <= 170, "AI ilk vurusunu 1-2.8 saniye arasinda yapti (tick %d)" % first_hit_tick)
	check(e3.player.hp <= 89, "AI ilk yumrugunu isabet ettirdi (can %d)" % e3.player.hp)


func _test_punch_damage_charge_and_cooldown() -> void:
	print("[4] Yumruk: 11 hasar, +25 süper, bekleme süresi, 4 vuruş = SÜPER")
	var e := new_engine("rhea", "cena", 7)
	var hits := []
	var misses := []
	e.punch_thrown.connect(func(f, hit):
		if hit:
			hits.append(f.char_key)
		else:
			misses.append(f.char_key))
	place(e, 500.0, 560.0)
	# 1. yumruk
	step_passive(e, {"punch": true})
	check_eq(e.opponent.hp, 89, "1. yumruk sonrası rakip canı 89")
	check_eq(e.player.super_charge, 25, "1. yumruk sonrası süper %25")
	check_eq(hits.size(), 1, "isabetli yumruk sinyali 1 kez")
	check(e.player.attack_timer > 0 and e.player.attack_cooldown > 0, "Yumruk sonrası animasyon ve bekleme başladı")
	# Hemen ikinci basış: bekleme süresi yüzünden yok sayılır
	step_passive(e, {"punch": true})
	check_eq(e.opponent.hp, 89, "Bekleme süresinde ikinci yumruk hasar vermez")
	check_eq(e.player.super_charge, 25, "Bekleme süresinde süper artmaz")
	check_eq(hits.size(), 1, "Bekleme süresinde yeni yumruk sinyali yok")
	# 2., 3., 4. yumruklar (hazır olunca)
	for n in [2, 3, 4]:
		wait_player_ready(e)
		# Rakip yumruk menzilinde kalsın diye oyuncuyu yaklaştır (knockback birkaç px iter)
		if absf(e.opponent.x - e.player.x) > 100.0:
			e.player.x = e.opponent.x - 80.0
		step_passive(e, {"punch": true})
		check_eq(e.player.super_charge, 25 * n, "%d. vuruşta süper %%%d" % [n, 25 * n])
	check_eq(e.opponent.hp, 56, "4 yumruk sonrası rakip canı 100-44=56")
	check(e.player.super_ready(), "4 vuruş sonrası süper hazır (%100)")
	check_eq(misses.size(), 0, "4 yumruğun hepsi isabet etti")
	# 5. eylem: SÜPER (aynı menzil, 28 hasar, bar boşalır)
	wait_player_ready(e)
	if absf(e.opponent.x - e.player.x) > 100.0:
		e.player.x = e.opponent.x - 80.0
	var sup := []
	e.super_activated.connect(func(f, hit): sup.append([f.char_key, hit]))
	step_passive(e, {"super": true})
	check_eq(e.opponent.hp, 28, "SÜPER sonrası rakip canı 56-28=28")
	check_eq(e.player.super_charge, 0, "SÜPER sonrası bar boşaldı")
	check_eq(sup.size(), 1, "SÜPER sinyali geldi")
	check_eq(sup[0][1], true, "SÜPER isabet etti")
	check(e.player.is_super_active, "Süper animasyonu aktif")
	check(not e.opponent.is_grounded, "Süper rakibi havaya kaldırdı")
	check(e.active, "Rakip hâlâ ayakta (28 HP)")


func _test_missed_punch_gives_no_charge() -> void:
	print("[5] Iskalanan yumruk: hasar ve süper yok")
	var e := new_engine("iosky", "rey", 11)
	var events := []
	e.punch_thrown.connect(func(f, hit): events.append(hit))
	place(e, 300.0, 900.0)
	step_passive(e, {"punch": true})
	check_eq(e.opponent.hp, 100, "Uzaktaki rakibe hasar yok")
	check_eq(e.player.super_charge, 0, "Iskada süper dolmaz")
	check_eq(events, [false], "Iskalama sinyali hit=false")
	check(e.player.attack_cooldown > 0, "Iskalama da cooldown başlatır")
	# Dikey menzil: rakip havadayken yumruk ıskalar
	var e2 := new_engine("iosky", "rey", 12)
	place(e2, 500.0, 560.0)
	e2.opponent.is_grounded = false
	e2.opponent.y = 400.0
	step_passive(e2, {"punch": true})
	check_eq(e2.opponent.hp, 100, "Havada yüksekteki rakibe yumruk ıskalar")
	check_eq(e2.player.super_charge, 0, "Dikey ıskada süper dolmaz")


func _test_super_hit_launch_and_landing() -> void:
	print("[6] SÜPER: 28 hasar, fırlatma ve yere iniş")
	var e := new_engine("undertaker", "rey", 13)
	place(e, 600.0, 695.0)
	e.player.super_charge = 100
	var shakes := []
	e.shake_requested.connect(func(s): shakes.append(s))
	step_passive(e, {"super": true})
	check_eq(e.opponent.hp, 72, "SÜPER hasarı 28")
	check(e.opponent.stun_timer >= 30, "Süper rakip sersemletti")
	check(e.opponent.vy < 0.0, "Süper rakip yukarı fırlattı")
	check(shakes.has(EqualStats.SUPER_SHAKE), "Süper ekran sarsıntısı istedi (20)")
	# Havada uçup yere insin
	var landed := false
	for i in 90:
		step_passive(e)
		if e.opponent.is_grounded:
			landed = true
			break
	check(landed, "Süperle fırlayan rakip yere indi")
	check_eq(e.opponent.y, EqualStats.FLOOR_Y, "Rakip zemin hizasında")
	check(e.opponent.x >= EqualStats.RING_LEFT and e.opponent.x <= EqualStats.RING_RIGHT, "Rakip ring sınırları içinde")
	check_eq(e.player.hp, 100, "Oyuncu bu sırada hasar almadı")


func _test_super_miss_burns_bar() -> void:
	print("[7] Iskalanan SÜPER: bar boşa gider")
	var e := new_engine("dominik", "rhea", 17)
	place(e, 300.0, 900.0)
	e.player.super_charge = 100
	var events := []
	e.super_activated.connect(func(f, hit): events.append([f.char_key, hit]))
	step_passive(e, {"super": true})
	check_eq(e.player.super_charge, 0, "Iskada bar 0'a düştü")
	check_eq(e.opponent.hp, 100, "Iskada hasar yok")
	check_eq(events.size(), 1, "Süper sinyali geldi")
	check_eq(events[0][1], false, "Süper sinyali hit=false")
	check(e.player.is_super_active, "Iskalama animasyonu yine oynar")
	# Süper yoksa basmak bir şey yapmaz
	wait_player_ready(e)
	var before_cd: int = e.player.attack_cooldown
	step_passive(e, {"super": true})
	check_eq(e.player.attack_cooldown, maxi(before_cd - 1, 0), "Bar boşken SÜPER cooldown başlatmaz")
	check_eq(events.size(), 1, "Bar boşken yeni süper sinyali yok")


func _test_jump_physics() -> void:
	print("[8] Zıplama fiziği (JUMP_FORCE, GRAVITY)")
	var e := new_engine("cena", "rhea", 19)
	place(e, 430.0, 1000.0)
	e._ai_jump_timer = 1000000
	var jumps := []
	e.jumped.connect(func(f): jumps.append(f.char_key))
	var min_y := EqualStats.FLOOR_Y
	var land_tick := -1
	e.step({"jump": true})
	check(e.player.vy > -15.5 and e.player.vy < -14.0, "İlk tick'te yukarı hız ~ -14.8 (yerçekimi sonrası)")
	check(not e.player.is_grounded, "Oyuncu havada")
	for i in 100:
		e.opponent.stun_timer = 20
		e.opponent.attack_cooldown = 999
		e.step({})
		min_y = minf(min_y, e.player.y)
		if e.player.is_grounded:
			land_tick = i + 1
			break
	check_eq(jumps, ["cena"], "Tek zıplama sinyali")
	check(land_tick >= 40 and land_tick <= 46, "Zıplama süresi ~43 tick (bulunan %d)" % land_tick)
	check(min_y > 398.0 and min_y < 404.0, "Tepe noktası ~401 px (ayrık adımlarla, bulunan %.1f)" % min_y)
	check(e.player.is_grounded and e.player.y == EqualStats.FLOOR_Y, "Yere indi")
	check(e.player.vy == 0.0, "İnişte dikey hız sıfır")
	# Yerdeyken basınca tekrar zıplanır
	e.step({"jump": true})
	check(not e.player.is_grounded, "İkinci zıplama çalışıyor")


func _test_slam_hit() -> void:
	print("[9] Havada ÇARP: 16 hasar + sarsıntı")
	var e := new_engine("rey", "iosky", 23)
	place(e, 520.0, 615.0)
	var events := {"slammed": [], "slam_started": 0, "shakes": []}
	e.slammed.connect(func(f, hit): events["slammed"].append([f.char_key, hit]))
	e.slam_started.connect(func(f): events["slam_started"] += 1)
	e.shake_requested.connect(func(s): events["shakes"].append(s))
	e._ai_jump_timer = 1000000
	# Zıpla
	e.step({"jump": true})
	check(not e.player.is_grounded, "Zıpladı")
	# Birkaç tick havada kal, sonra tekrar bas → ÇARP
	for i in 7:
		e.opponent.stun_timer = 20
		e.opponent.attack_cooldown = 999
		e.step({})
	e.opponent.stun_timer = 20
	e.opponent.attack_cooldown = 999
	var y_before_slam: float = e.player.y
	e.step({"jump": true})
	check(e.player.is_slamming, "Havada ikinci basış: çarpma başladı")
	check(e.player.vy >= EqualStats.SLAM_SPEED - 0.01, "Çarpma dikey hızı en az 26")
	check_eq(events["slam_started"], 1, "slam_started sinyali 1")
	var landed := false
	for i in 40:
		e.opponent.stun_timer = 20
		e.opponent.attack_cooldown = 999
		e.step({})
		if events["slammed"].size() > 0:
			landed = true
			break
	check(landed, "Çarpma yere indi ve slammed sinyali geldi")
	check(e.player.y >= y_before_slam, "Çarpma aşağı yönde hızlandı")
	check_eq(events["slammed"][0][1], true, "Çarpma isabet etti (hit=true)")
	check_eq(e.opponent.hp, 84, "Çarpma hasarı 16 (can 84)")
	check(e.opponent.stun_timer >= 18, "Çarpan rakip sersemledi")
	check(events["shakes"].has(EqualStats.SLAM_SHAKE), "Çarpma sarsıntısı 14 istendi")
	check(e.player.attack_timer > 0, "Çarpma sonrası kısa toparlanma")
	check(not e.player.is_slamming and e.player.is_grounded, "Çarpma durumu temizlendi")
	# Yerde üst üste basmak yeni çarpma/zıplama başlatmaz (topparlanma sırasında)
	var slam_before: int = events["slam_started"]
	e.step({"jump": true})
	check_eq(events["slam_started"], slam_before, "Toparlanma sırasında yeni zıplama yok")


func _test_slam_miss() -> void:
	print("[10] Havada ÇARP ıskaladı: hasar yok, küçük sarsıntı")
	var e := new_engine("dominik", "cena", 29)
	place(e, 400.0, 800.0)
	var events := {"slammed": [], "shakes": []}
	e.slammed.connect(func(f, hit): events["slammed"].append([f.char_key, hit]))
	e.shake_requested.connect(func(s): events["shakes"].append(s))
	e._ai_jump_timer = 1000000
	e.step({"jump": true})
	for i in 5:
		e.opponent.stun_timer = 20
		e.opponent.attack_cooldown = 999
		e.step({})
	e.opponent.stun_timer = 20
	e.opponent.attack_cooldown = 999
	e.step({"jump": true})
	for i in 40:
		e.opponent.stun_timer = 20
		e.opponent.attack_cooldown = 999
		e.step({})
		if events["slammed"].size() > 0:
			break
	check_eq(events["slammed"].size(), 1, "slammed sinyali geldi")
	if events["slammed"].size() == 1:
		check_eq(events["slammed"][0][1], false, "Uzaktaki rakibe çarpma ıskaladı")
	check_eq(e.opponent.hp, 100, "Iskalayan çarpma hasar vermez")
	check(events["shakes"].has(EqualStats.SLAM_MISS_SHAKE), "Iskalama küçük sarsıntı (6) istedi")
	check(e.player.attack_cooldown > 0, "Iskalama kısa cooldown başlattı")


func _test_ko_by_punch() -> void:
	print("[11] KO: can 0 -> maç biter, kazanan/kaybeden doğru")
	var e := new_engine("rhea", "dominik", 31)
	place(e, 500.0, 560.0)
	e.opponent.hp = 10
	var ko_events := []
	e.ko.connect(func(loser, winner): ko_events.append([loser.char_key, winner.char_key]))
	step_passive(e, {"punch": true})
	check_eq(e.opponent.hp, 0, "Can 0'a indi (negatif olmaz)")
	check(not e.active, "Maç aktifliği bitti")
	check_eq(ko_events.size(), 1, "ko sinyali 1 kez")
	if ko_events.size() == 1:
		check_eq(ko_events[0][0], "dominik", "Kaybeden rakip")
		check_eq(ko_events[0][1], "rhea", "Kazanan oyuncu")
	check(e.player.is_alive() and not e.opponent.is_alive(), "Sadece rakip KO")
	# KO'dan sonra girişler etkisiz
	var px: float = e.player.x
	for i in 30:
		e.step({"move": 1, "punch": true, "jump": true, "super": true})
	check_eq(e.player.x, px, "KO sonrası oyuncu hareket etmez")
	check_eq(e.opponent.hp, 0, "KO sonrası hasar değişmez")
	check_eq(ko_events.size(), 1, "KO tekrar tetiklenmez")


func _test_ko_by_ai() -> void:
	print("[12] AI de aynı kurallarla vurur ve kazanabilir")
	var e := new_engine("cena", "undertaker", 37)
	place(e, 500.0, 560.0)
	e.player.hp = 5
	e.opponent.attack_cooldown = 0
	e.opponent.stun_timer = 0
	e._ai_jump_timer = 1000000
	e._ai_in_range = true   # nefes payini atla: kural ayni, sadece aninda saldiri
	e._ai_pause = 0
	var ko_events := []
	e.ko.connect(func(loser, winner): ko_events.append([loser.char_key, winner.char_key]))
	e.step({})
	check_eq(e.player.hp, 0, "AI yumruğu oyuncuyu KO etti")
	check(not e.active, "Maç bitti")
	check_eq(ko_events.size(), 1, "ko sinyali geldi")
	if ko_events.size() == 1:
		check_eq(ko_events[0][0], "cena", "Kaybeden oyuncu")
		check_eq(ko_events[0][1], "undertaker", "Kazanan AI")
	# AI süperi de aynı menzilde ve aynı hasarla kullanır
	var e2 := new_engine("cena", "undertaker", 38)
	place(e2, 500.0, 560.0)
	e2.opponent.super_charge = 100
	e2.opponent.attack_cooldown = 0
	e2.opponent.stun_timer = 0
	e2._ai_jump_timer = 1000000
	e2._ai_in_range = true
	e2._ai_pause = 0
	var sup := []
	e2.super_activated.connect(func(f, hit): sup.append([f.char_key, hit]))
	e2.step({})
	check_eq(e2.player.hp, 72, "AI süperi 28 hasar verdi")
	check_eq(e2.opponent.super_charge, 0, "AI süper barı boşaldı")
	check_eq(sup.size(), 1, "AI süper sinyali geldi")
	check_eq(sup[0][0], "undertaker", "Süperi Undertaker kullandı")


func _test_ai_super_and_jumps() -> void:
	print("[13] AI davranışı: zıplar, yumruklar, boş rakibi yener")
	var e := new_engine("iosky", "rey", 41)
	var events := {"ai_jumps": 0, "ai_slams": 0, "any_jumps": 0}
	e.jumped.connect(func(f):
		events["any_jumps"] += 1
		if f == e.opponent:
			events["ai_jumps"] += 1)
	e.slam_started.connect(func(f):
		if f == e.opponent:
			events["ai_slams"] += 1)
	var ko_events := []
	e.ko.connect(func(loser, winner): ko_events.append([loser.char_key, winner.char_key]))
	var first_damage_tick := -1
	var ticks := 0
	while ticks < 2400 and e.active:
		ticks += 1
		e.step({})
		if first_damage_tick == -1 and e.player.hp < 100:
			first_damage_tick = ticks
	check(first_damage_tick > 0 and first_damage_tick < 300, "AI boş duran oyuncuya birkaç saniyede vurdu (tick %d)" % first_damage_tick)
	check(events["ai_jumps"] >= 1, "AI maç boyunca en az bir kez zıpladı (%d)" % events["ai_jumps"])
	check_eq(e.player.hp, 0, "Boş duran oyuncunun canı bitti")
	check_eq(ko_events.size(), 1, "Maç bir kez KO ile bitti")
	if ko_events.size() == 1:
		check_eq(ko_events[0][1], "rey", "AI (Rey) kazandı")
	check(ticks < 2400, "Maç makul sürede bitti (tick %d)" % ticks)
	check(ticks > 300, "AI kolay zorlukta boş oyuncuyu 5 saniyeden hızlı yenmedi (tick %d)" % ticks)
	check(e.player.super_charge >= 0 and e.player.super_charge <= 100, "Oyuncu süper barı 0-100 aralığında")
	_test_ai_can_slam()


func _test_ai_can_slam() -> void:
	print("[13b] AI havada ÇARP kullanabiliyor")
	var found := false
	var detail := "bulunamadı"
	for s in range(1, 80):
		var e := new_engine("iosky", "rey", s)
		place(e, 500.0, 562.0)  # 62 px: AI zıplayıp üstüne çarpabilir
		e._ai_jump_timer = 2
		var slam_hits := [0]
		e.slammed.connect(func(f, hit):
			if f == e.opponent and hit:
				slam_hits[0] += 1)
		for i in 90:
			e.player.hp = 100
			e.player.stun_timer = 0
			e.step({})
			if slam_hits[0] >= 1:
				break
			e.opponent.attack_cooldown = 999  # normal yumruğu kapat, sadece zıplama/çarpma yolunu sına
		if slam_hits[0] >= 1:
			found = true
			detail = "seed %d, çarpma isabet etti (rakip canı %d)" % [s, e.player.hp]
			break
	check(found, "AI zıplayıp havada ÇARP ile isabet ettirebildi (%s)" % detail)


func _test_separation_and_bounds() -> void:
	print("[14] Gövde ayrımı ve ring sınırları")
	var e := new_engine("rhea", "iosky", 43)
	place(e, 500.0, 538.0)  # 38 px: yürüyerek oluşabilecek türden çakışma
	step_passive(e)
	check(absf(e.opponent.x - e.player.x) >= EqualStats.MIN_SEPARATION - 0.01, "İç içe geçen gövdeler aynı tick'te ayrıldı (%.1f px)" % absf(e.opponent.x - e.player.x))
	# Havadan üst üste inme: yumuşak ama tam ayrılma
	var e5 := new_engine("rhea", "iosky", 47)
	place(e5, 500.0, 510.0)
	for i in 12:
		step_passive(e5)
	check(absf(e5.opponent.x - e5.player.x) >= EqualStats.MIN_SEPARATION - 0.01, "Üst üste binen gövdeler 12 tick içinde tamamen ayrıldı (%.1f px)" % absf(e5.opponent.x - e5.player.x))
	# İki taraf da birbirine yürürken iç içe geçemez
	var e6 := new_engine("rhea", "iosky", 48)
	place(e6, 500.0, 560.0)
	e6._ai_jump_timer = 1000000
	var min_dx := 999.0
	for i in 40:
		e6.opponent.stun_timer = 0
		e6.opponent.attack_cooldown = 999
		e6._ai_jump_timer = 1000000
		# AI'yı yalnız bırak: _apply_ai menzilde durur; oyuncu sağa yürür
		e6.step({"move": 1})
		min_dx = minf(min_dx, absf(e6.opponent.x - e6.player.x))
	check(min_dx >= EqualStats.MIN_SEPARATION - 0.01, "Birbirine yürüyen gövdeler 46 px'ten yakına inemez (min %.1f)" % min_dx)
	# Sol sınır
	var e2 := new_engine("rhea", "iosky", 44)
	place(e2, 197.0, 800.0)
	var min_x := 9999.0
	for i in 60:
		step_passive(e2, {"move": -1})
		min_x = minf(min_x, e2.player.x)
	check(min_x >= EqualStats.RING_LEFT, "Sol sınır aşılmadı (min x = %.1f, sınır %.1f)" % [min_x, EqualStats.RING_LEFT])
	check_eq(e2.player.x, EqualStats.RING_LEFT, "Oyuncu sol halat dibinde durdu")
	# Sağ sınır
	var e3 := new_engine("rey", "cena", 45)
	place(e3, 1083.0, 300.0)
	var max_x := -9999.0
	for i in 60:
		step_passive(e3, {"move": 1})
		max_x = maxf(max_x, e3.player.x)
	check(max_x <= EqualStats.RING_RIGHT, "Sağ sınır aşılmadı (max x = %.1f, sınır %.1f)" % [max_x, EqualStats.RING_RIGHT])
	# Yürüme hızı: 60 tick'te 5.6 * 60 = 336 px
	var e4 := new_engine("rhea", "iosky", 46)
	place(e4, 300.0, 900.0)
	step_passive(e4, {"move": 1})
	for i in 29:
		step_passive(e4, {"move": 1})
	check_near(e4.player.x - 300.0, 5.6 * 30.0, 0.5, "30 tick yürüme = 168 px (SPEED 5.6)")
	check_eq(e4.player.facing, 1, "Sağa yürürken yön +1")


func _test_no_per_character_stats() -> void:
	print("[15] Altın kural: 6 karakterin başlangıç değerleri birebir aynı")
	var snapshots := []
	for id in CharacterData.ORDER:
		var e := new_engine(id, "rhea", 51)
		snapshots.append([e.player.hp, e.player.super_charge, e.player.x, e.player.y, e.player.vy,
			EqualStats.SPEED, EqualStats.PUNCH_DAMAGE, EqualStats.SLAM_DAMAGE, EqualStats.SUPER_DAMAGE,
			EqualStats.SUPER_GAIN_PER_HIT, EqualStats.JUMP_FORCE, EqualStats.FIGHTER_WIDTH, EqualStats.FIGHTER_HEIGHT])
	var all_equal := true
	for s in snapshots:
		if s != snapshots[0]:
			all_equal = false
	check(all_equal, "Tüm karakterlerde can/bar/konum/hız/hasar/zıplama/boyut aynı")
	# Simetrik senaryo: aynı girdilerle her karakter aynı sonucu üretir
	var outcomes := []
	for id in CharacterData.ORDER:
		var e := new_engine(id, "rey", 52)
		place(e, 500.0, 560.0)
		step_passive(e, {"punch": true})
		outcomes.append([e.opponent.hp, e.player.super_charge, e.opponent.x])
	var same := true
	for o in outcomes:
		if o != outcomes[0]:
			same = false
	check(same, "Aynı senaryoda 6 karakter de aynı hasarı/itelemeyi üretir")


func _test_difficulty_ramp() -> void:
	print("[16] Kademeli zorluk: ilk seviye NORMAL, galibiyette artar, eşitlik korunur")
	var p0 := Difficulty.profile(0)
	var p_hi := Difficulty.profile(Difficulty.MAX_LEVEL)
	check_eq(Difficulty.label(0), "NORMAL", "İlk maç seviyesi NORMAL")
	check_eq(Difficulty.label(Difficulty.MAX_LEVEL), "EFSANE", "En yüksek seviye EFSANE")
	check(int(p_hi["attack_delay_max"]) < int(p0["attack_delay_max"]), "Yüksek seviyede AI daha hızlı tepki verir")
	check(int(p_hi["attack_pause_max"]) < int(p0["attack_pause_max"]), "Yüksek seviyede AI daha sık yumruklar")
	check(int(p_hi["jump_max"]) < int(p0["jump_max"]), "Yüksek seviyede AI daha sık zıplar")
	check(float(p_hi["slam_chance"]) > float(p0["slam_chance"]), "Yüksek seviyede AI havada ÇARP'ı daha sık seçer")
	check(Difficulty.profile(-5) == p0 and Difficulty.profile(999) == p_hi, "Seviye sınırları 0..MAX_LEVEL arasında kırpılır")
	var monotonic := true
	var prev := p0
	for lv in range(1, Difficulty.MAX_LEVEL + 1):
		var cur := Difficulty.profile(lv)
		for k in ["attack_delay_min", "attack_delay_max", "attack_pause_min", "attack_pause_max", "super_pause_min", "super_pause_max", "jump_min", "jump_max"]:
			if int(cur[k]) > int(prev[k]):
				monotonic = false
		if float(cur["slam_chance"]) < float(prev["slam_chance"]) - 0.0001:
			monotonic = false
		prev = cur
	check(monotonic, "Her seviyede rakip bir öncekinden daha zor (tekdüze artış, 13 kademe)")
	check_eq(Difficulty.next_level(0, true), 1, "Galibiyet seviyeyi +1 artırır")
	check_eq(Difficulty.next_level(0, false), 0, "Yenilgi 0'ın altına düşmez")
	check_eq(Difficulty.next_level(3, false), 2, "Yenilgi seviyeyi -1 azaltır")
	check_eq(Difficulty.next_level(Difficulty.MAX_LEVEL, true), Difficulty.MAX_LEVEL, "MAX_LEVEL üstüne çıkmaz")
	# Eşit güç: en zor seviyede bile hasar/can/hız değişmez, yalnızca AI davranışı hızlanır.
	var hi := GameEngine.new()
	hi.setup("rhea", "cena", 61, Difficulty.MAX_LEVEL)
	check_eq(hi.difficulty_level, Difficulty.MAX_LEVEL, "Motor zorluk seviyesini alır")
	place(hi, 500.0, 560.0)
	hi.opponent.attack_cooldown = 0
	hi._ai_pause = 0
	hi._ai_in_range = true
	hi._ai_jump_timer = 1000000
	hi.step({})
	check_eq(hi.player.hp, 89, "En zor seviyede bile AI yumruğu 11 hasar (eşit güç)")
	# Aynı tohum/senaryo: NORMAL AI ilk vuruşu EFSANE'den daha geç yapar.
	var first := []
	for lv in [0, Difficulty.MAX_LEVEL]:
		var e := GameEngine.new()
		e.setup("rhea", "cena", 5, lv)
		var hit := -1
		for i in 240:
			e.step({})
			if hit == -1 and e.player.hp < 100:
				hit = i + 1
		first.append(hit)
	check(first[0] > 0 and first[1] > 0 and first[0] > first[1], "NORMAL AI ilk vuruşu EFSANE'den daha geç yapar (NORMAL %d tick, EFSANE %d tick)" % [first[0], first[1]])


func _test_shop_and_cosmetics() -> void:
	print("[17] Market + altın: yalnızca kozmetik, güç satılmaz, eşitlik korunur")
	Shop.reset_memory_for_tests()
	check_eq(Shop.ITEMS.size(), 4, "Markette 4 kozmetik ürün var")
	check_eq(Shop.coins, 0, "Yeni oyuncu 0 altınla başlar")
	# Katalogda hasar/can/hız/güç gibi istatistik alanı olmamalı (altın kural).
	var allowed := ["id", "name", "kind", "price", "desc"]
	var only_cosmetic := true
	var ids_seen := {}
	for it in Shop.ITEMS:
		for k in it.keys():
			if not allowed.has(str(k)):
				only_cosmetic = false
		ids_seen[str(it["id"])] = true
	check(only_cosmetic, "Ürün tanımlarında yalnızca kozmetik alanlar var (id/ad/tür/fiyat/açıklama)")
	check_eq(ids_seen.size(), 4, "Ürün kimlikleri benzersiz")
	# Altın ödülleri: galibiyet 50 + seviye x 8, yenilgi 15.
	check_eq(Shop.reward_for(true, 0), 50, "Seviye 0 galibiyet ödülü 50 altın")
	check_eq(Shop.reward_for(true, 1), 58, "Seviye 1 galibiyet ödülü 58 altın")
	check_eq(Shop.reward_for(true, Difficulty.MAX_LEVEL), 146, "En yüksek seviye galibiyet ödülü 146 altın")
	check_eq(Shop.reward_for(true, 99), 146, "Zorluk seviyesi ödülde MAX_LEVEL'a kırpılır")
	check_eq(Shop.reward_for(false, 12), 15, "Yenilgi ödülü her seviyede 15 altın")
	check_eq(Shop.reward_for(false, 0), 15, "Seviye 0 yenilgi ödülü 15 altın")
	# Yetersiz altınla satın alma reddedilir.
	Shop.add_coins(30)
	check(not Shop.can_buy("rhea", "gold"), "30 altınla 250 altınlık kostüm alınamaz")
	check(not Shop.buy("rhea", "gold"), "Yetersiz altında buy() false döner")
	check_eq(Shop.coins, 30, "Başarısız satın alma altını düşürmez")
	check(not Shop.is_owned("rhea", "gold"), "Başarısız satın alma sahiplik eklemez")
	# Yeterli altınla satın alma: altın düşer, sahiplik eklenir, otomatik kuşanılır.
	Shop.add_coins(220)
	check_eq(Shop.coins, 250, "Altın toplamı 250 oldu")
	check(Shop.can_buy("rhea", "gold"), "250 altınla ALTIN SERİ alınabilir")
	check(Shop.buy("rhea", "gold"), "ALTIN SERİ satın alındı")
	check_eq(Shop.coins, 0, "Satın almada 250 altın düştü")
	check(Shop.is_owned("rhea", "gold"), "ALTIN SERİ Rhea için sahiplenildi")
	check(Shop.is_equipped("rhea", "gold"), "Satın alınan kozmetik otomatik kuşanıldı")
	check(not Shop.buy("rhea", "gold"), "Aynı kozmetik ikinci kez satın alınamaz")
	# Sahiplik karaktere özeldir.
	check(not Shop.is_owned("cena", "gold"), "Rhea'nın kostümü Cena için sahiplenilmez")
	check_eq(Shop.equipped_id("cena"), "", "Cena varsayılan görünümde kalır")
	# Kuşanma / çıkarma / sahip olunmayanı kuşanma.
	Shop.add_coins(500)
	check(Shop.buy("rhea", "armor"), "Rhea için ZIRH (350) satın alındı")
	check_eq(Shop.coins, 150, "ZIRH sonrası 150 altın kaldı")
	check_eq(Shop.equipped_id("rhea"), "armor", "Yeni alınan ZIRH kuşanıldı, ALTIN SERİ sahipliği korunur")
	check(Shop.is_owned("rhea", "gold"), "Önceki kostüm hâlâ sahip olunanlar listesinde")
	check(Shop.equip("rhea", "gold"), "Sahip olunan ALTIN SERİ'ye geçilebilir")
	check_eq(Shop.equipped_id("rhea"), "gold", "Kuşanılan kozmetik güncellendi")
	check(not Shop.equip("rhea", "chair"), "Sahip olunmayan ÇELİK SANDALYE kuşanılamaz")
	check_eq(Shop.equipped_id("rhea"), "gold", "Başarısız kuşanma seçimi bozmaz")
	check(Shop.equip("rhea", "default"), "Varsayılan görünüme dönülebilir")
	check_eq(Shop.equipped_id("rhea"), "", "Varsayılan görünümde kuşanılan kozmetik yok")
	check(Shop.is_owned("rhea", "gold") and Shop.is_owned("rhea", "armor"), "Varsayılana dönünce sahiplikler silinmez")
	# Farklı karakter kendi kozmetiğini ayrı alır.
	Shop.add_coins(600)
	check(Shop.buy("iosky", "chair"), "Iyo Sky için ÇELİK SANDALYE (600) alındı")
	check_eq(Shop.coins, 150, "ÇELİK SANDALYE sonrası kalan altın 150")
	check_eq(Shop.equipped_id("iosky"), "chair", "Iyo Sky ÇELİK SANDALYE kuşandı")
	check_eq(Shop.equipped_id("rhea"), "", "Rhea'nın görünümü etkilenmedi")
	check(not Shop.is_owned("iosky", "gold"), "Iyo Sky'da Rhea'nın kostümü yok")
	# Altın kural: satın alımlardan sonra hasar/can/hız değişmez.
	var e := new_engine("rhea", "cena", 71)
	place(e, 500.0, 560.0)
	step_passive(e, {"punch": true})
	check_eq(e.opponent.hp, 100 - EqualStats.PUNCH_DAMAGE, "Kozmetik kuşanan güreşçinin yumruk hasarı yine 11 (güç satılmaz)")
	check_eq(EqualStats.MAX_HP, 100, "MAX_HP sabiti değişmedi (100)")
	check_eq(EqualStats.SPEED, 5.6, "SPEED sabiti değişmedi (5.6)")
	check_eq(EqualStats.SLAM_DAMAGE, 16, "SLAM_DAMAGE sabiti değişmedi (16)")
	check_eq(EqualStats.SUPER_DAMAGE, 28, "SUPER_DAMAGE sabiti değişmedi (28)")
	# Satın alma pahalılık sırası: katalog fiyatları artan düzende ve pozitif.
	var prices := []
	for it in Shop.ITEMS:
		prices.append(int(it["price"]))
	var ascending := true
	for i in range(1, prices.size()):
		if prices[i] <= prices[i - 1]:
			ascending = false
	check(ascending and prices[0] > 0, "Kozmetik fiyatları pozitif ve artan sırada")
