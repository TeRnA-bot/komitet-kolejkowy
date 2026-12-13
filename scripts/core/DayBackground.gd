class_name DayBackground
extends Node2D
## Tło sceny kolejkowej oparte o przygotowany pixel-artowy asset PNG osiedla PRL,
## z dynamicznym szyldem sklepu (OTWARTE / PRZERWA TECHNICZNA) i animowaną mżawką.

const BG_TEX := preload("res://assets/backgrounds/bg_queue_street.png")

var shop_goods_label := "MIĘSO"
var shop_on_break := false
var raining := false

var _rain_time := 0.0


func _process(delta: float) -> void:
	if raining:
		_rain_time += delta
		queue_redraw()


func set_shop_on_break(on_break: bool) -> void:
	if shop_on_break != on_break:
		shop_on_break = on_break
		queue_redraw()


func set_raining(active: bool) -> void:
	if raining != active:
		raining = active
		queue_redraw()


func _draw() -> void:
	# Tło ulicy, bloków, trzepaka, przystanku i pawilonu sklepowego
	draw_texture_rect(BG_TEX, Rect2(0, 22, 640, 228), false)

	# Czytelny szyld nad sklepem (rzeczywisty napis Godota nad tablicą pawilonu)
	draw_rect(Rect2(490, 131, 76, 12), Palette.CREAM)
	draw_rect(Rect2(490, 131, 76, 12), Palette.PRL_RED, false, 1.0)
	PixelArt.draw_text_centered(self, 528, 140, "SKLEP · " + shop_goods_label.to_upper(), 7, Palette.PRL_RED, Color(0, 0, 0, 0))

	# Dynamiczna tabliczka stanu kasy na witrynie
	var sign_col := Palette.PRL_RED if shop_on_break else Palette.PATIENCE_HIGH
	var sign_txt := "PRZERWA" if shop_on_break else "OTWARTE"
	draw_rect(Rect2(558, 152, 46, 11), sign_col)
	draw_rect(Rect2(558, 152, 46, 11), Palette.INK, false, 1.0)
	PixelArt.draw_text_centered(self, 581, 160, sign_txt, 6, Palette.CREAM if shop_on_break else Palette.INK, Color(0, 0, 0, 0))

	# Etykieta strefy rezerwy nad przystankiem
	draw_rect(Rect2(168, 174, 82, 10), Color(Palette.UI_BG_DARK, 0.78))
	PixelArt.draw_text_centered(self, 209, 182, "PRZYSTANEK · REZ.", 6, Palette.CREAM, Color(0, 0, 0, 0))

	if raining:
		_draw_rain()


func _draw_rain() -> void:
	draw_rect(Rect2(0, 22, 640, 228), Color(0.10, 0.14, 0.22, 0.22))
	var offset_y := fmod(_rain_time * 165.0, 48.0)
	var offset_x := fmod(_rain_time * 42.0, 48.0)
	var drop_color := Color(0.76, 0.86, 0.96, 0.48)
	for gx in range(-24, 664, 30):
		for gy in range(0, 232, 30):
			var x := gx - offset_x * 0.5 + float((gy * 7) % 19)
			var y := 24.0 + fmod(gy + offset_y + float((gx * 5) % 23), 224.0)
			draw_line(Vector2(x, y), Vector2(x - 2, y + 6), drop_color, 1.0)
