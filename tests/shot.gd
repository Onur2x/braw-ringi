extends SceneTree
## Ekran görüntüsü doğrulama aracı (GUI penceresiyle çalıştırılır):
##   python run_godot.py --gui --script res://tests/shot.gd
## Her ekranı gerçek oyun sahnesinden geçerek çeker: tests/shots/*.png

const OUT_DIR := "res://tests/shots"

var main: Node
var _log: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _snap(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_root().get_texture().get_image()
	var path := "%s/%s.png" % [OUT_DIR, shot_name]
	var err := img.save_png(path)
	_log.append("%s -> %s (%dx%d) err=%d" % [shot_name, path, img.get_width(), img.get_height(), err])
	print("[SHOT] ", _log[_log.size() - 1])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	# Görüntü testi gerçek kayıt dosyasına dokunmasın ve deterministik olsun.
	Shop.reset_memory_for_tests()
	var scene: PackedScene = load("res://scenes/Main.tscn")
	if scene == null:
		print("[SHOT] Main.tscn yuklenemedi!")
		quit(1)
		return
	main = scene.instantiate()
	root.add_child(main)
	await process_frame
	await _wait(0.5)
	await _snap("01_title")

	# Yardım paneli
	main.menu._on_action("help", "")
	await _wait(0.15)
	await _snap("02_title_help")
	main.menu._on_action("help", "")

	# Market ekranı (yalnızca kozmetik): rhea için ALTIN SERİ ve ZIRH görünümü
	Shop.add_coins(650)
	Shop.buy("rhea", "gold")
	main.menu._on_action("shop", "")
	await _wait(0.4)
	await _snap("02b_shop_gold")
	main.menu._on_action("shop_item", "armor")
	await _wait(0.25)
	await _snap("02c_shop_armor_select")
	main.menu._on_action("shop_action", "")  # ZIRH'ı 350 altına satın al (650-250-350=50)
	await _wait(0.25)
	await _snap("02d_shop_armor_bought")
	main.menu._on_action("shop_char", "iosky")
	await _wait(0.2)
	await _snap("02e_shop_iosky")
	main.menu._on_action("back", "")
	await _wait(0.2)

	# Karakter seçimi
	main.menu.show_select("iosky")
	await _wait(0.5)
	await _snap("03_select_iosky")
	main.menu._on_action("card", "undertaker")
	await _wait(0.3)
	await _snap("04_select_undertaker")
	main.menu._on_action("card", "rey")
	await _wait(0.3)
	await _snap("05_select_rey")
	main.menu._on_action("card", "rhea")
	await _wait(0.3)
	await _snap("06_select_rhea")
	main.menu._on_action("card", "cena")
	await _wait(0.3)
	await _snap("07_select_cena")
	main.menu._on_action("card", "dominik")
	await _wait(0.3)
	await _snap("08_select_dominik")
	main.menu._on_action("card", "iosky")
	await _wait(0.2)

	# VS ekranı
	main.menu.opponent_key = "undertaker"
	main.menu._start_vs()
	await _wait(0.95)
	await _snap("09_vs_iosky_undertaker")
	await _wait(1.5)  # otomatik maç başlangıcı

	# Maç: oyuncu vs rakip
	var eng: GameEngine = main.engine
	if eng == null:
		print("[SHOT] HATA: mac baslamadi")
		quit(1)
		return
	# Deterministik ve sakin bir kare için AI'yi kısa süre pasifleştir
	eng._ai_jump_timer = 999999
	eng.opponent.stun_timer = 200
	eng.player.x = 470.0
	eng.opponent.x = 560.0
	eng.opponent.hp = 78
	eng.player.super_charge = 75
	await _wait(0.25)
	await _snap("10_fight_start")

	# Yumruk + efekt
	eng.player.attack_cooldown = 0
	eng.player.attack_timer = 0
	main._pending["punch"] = true
	await _wait(0.09)
	await _snap("11_punch_hit")
	await _wait(0.25)

	# Süper hazır ışıltısı
	eng.player.super_charge = 100
	eng.player.super_ready()
	eng.player.attack_cooldown = 0
	eng.player.attack_timer = 0
	eng.opponent.stun_timer = 200
	eng.player.x = 470.0
	eng.opponent.x = 570.0
	eng.opponent.hp = 50
	await _wait(0.35)
	await _snap("12_super_ready")

	# Süper patlaması
	main._pending["super"] = true
	await _wait(0.16)
	await _snap("13_super_banner")
	await _wait(0.5)
	await _snap("14_super_after")
	await _wait(0.9)

	# Havada ÇARP
	eng.opponent.stun_timer = 200
	eng.player.attack_timer = 0
	eng.player.attack_cooldown = 0
	eng.player.x = 520.0
	eng.opponent.x = 600.0
	eng.opponent.y = EqualStats.FLOOR_Y
	eng.opponent.is_grounded = true
	eng.opponent.vy = 0.0
	eng.opponent.hp = 40
	main._pending["jump"] = true
	await _wait(0.14)
	await _snap("15_jump_air")
	main._pending["jump"] = true
	await _wait(0.12)
	await _snap("16_slam_hit")
	await _wait(0.3)

	# KO
	eng.opponent.stun_timer = 0
	eng.opponent.hp = 6
	eng.player.attack_timer = 0
	eng.player.attack_cooldown = 0
	eng.player.stun_timer = 0
	eng.player.x = 500.0
	eng.opponent.x = 580.0
	eng.opponent.vy = 0.0
	eng.opponent.y = EqualStats.FLOOR_Y
	eng.opponent.is_grounded = true
	main._pending["punch"] = true
	await _wait(0.12)
	await _snap("17_ko")
	await _wait(2.2)
	await _snap("18_result_win")

	# Rövanş + kaybetme ekranı
	main.start_match("rey", "dominik")
	eng = main.engine
	eng._ai_jump_timer = 999999
	eng.player.hp = 4
	eng.player.x = 500.0
	eng.opponent.x = 580.0
	eng.opponent.attack_cooldown = 0
	eng.opponent.stun_timer = 0
	eng.opponent.attack_timer = 0
	await _wait(0.35)
	await _snap("19_lose_ko")
	await _wait(2.2)
	await _snap("20_result_lose")

	# Geniş ekran (19.5:9) kontrolü için pencere boyutu değiştirilemez; normal 16:9 yeterli.
	print("[SHOT] TAMAM: %d goruntu" % _log.size())
	quit(0)
