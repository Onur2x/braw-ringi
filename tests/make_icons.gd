extends SceneTree
## icon.svg -> assets/icon_192.png + adaptif ikon parcalari (foreground/background 432).
## Kullanim: python run_godot.py --headless --script res://tests/make_icons.gd

const SVG_PATH := "res://icon.svg"
const OUT_DIR := "res://assets"


func _initialize() -> void:
	var svg := FileAccess.get_file_as_string(SVG_PATH)
	if svg.is_empty():
		print("[ICON] icon.svg okunamadi")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))

	# 192x192 ana ikon
	var img192 := Image.new()
	var err := img192.load_svg_from_string(svg, 192.0 / 512.0)
	if err != OK:
		print("[ICON] svg yuklenemedi: ", err)
		quit(1)
		return
	err = img192.save_png(OUT_DIR + "/icon_192.png")
	print("[ICON] icon_192.png ", img192.get_width(), "x", img192.get_height(), " err=", err)

	# Adaptif on plan: 432x432 seffaf zemin, ikon ortada 288px
	var fg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	fg.fill(Color(0, 0, 0, 0))
	var art := Image.new()
	art.load_svg_from_string(svg, 288.0 / 512.0)
	art.convert(Image.FORMAT_RGBA8)
	fg.blend_rect(art, Rect2i(0, 0, art.get_width(), art.get_height()), Vector2i((432 - art.get_width()) / 2, (432 - art.get_height()) / 2))
	err = fg.save_png(OUT_DIR + "/icon_foreground_432.png")
	print("[ICON] icon_foreground_432.png err=", err)

	# Adaptif arka plan: duz koyu mor
	var bg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	bg.fill(Color("#2A115E"))
	err = bg.save_png(OUT_DIR + "/icon_background_432.png")
	print("[ICON] icon_background_432.png err=", err)
	quit(0)
