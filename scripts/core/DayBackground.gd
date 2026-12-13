class_name DayBackground
extends Node2D
## Proceduralny pixel-art polskiego osiedla (PRL / lata 90.) dla fazy dziennej:
## betonowy blok z wejściem do piwnicy, sklep mięsny z szyldem i wywieszką,
## chodnik z płyt, trzepak, przystanek autobusowy (rezerwa) oraz animowana mżawka.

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
	_draw_ground()
	_draw_block_of_flats()
	_draw_shop()
	_draw_carpet_beater()
	_draw_bus_stop()
	if raining:
		_draw_rain()


func _draw_ground() -> void:
	# Pas zieleni / podwórka po lewej i za blokiem
	draw_rect(Rect2(0, 22, 640, 232), Palette.SIDEWALK)
	# Trawnik z lewej pod trzepakiem
	draw_rect(Rect2(0, 96, 176, 86), Palette.GRASS)
	draw_rect(Rect2(0, 96, 176, 3), Palette.GRASS_DARK)
	draw_rect(Rect2(174, 96, 2, 86), Palette.CONCRETE_LIGHT)
	draw_rect(Rect2(0, 180, 176, 2), Palette.CONCRETE_LIGHT)
	# Wydeptana ścieżka przez trawnik
	draw_rect(Rect2(78, 96, 26, 84), Palette.MUD)
	# Kratka płyt chodnikowych
	for x in range(180, 640, 24):
		draw_line(Vector2(x, 96), Vector2(x, 224), Palette.SIDEWALK_LINE, 1.0)
	for y in range(112, 224, 24):
		draw_line(Vector2(176, y), Vector2(640, y), Palette.SIDEWALK_LINE, 1.0)
	# Chodnik przy przystanku (dół lewo)
	for x in range(0, 180, 24):
		draw_line(Vector2(x, 182), Vector2(x, 224), Palette.SIDEWALK_LINE, 1.0)
	draw_line(Vector2(0, 204), Vector2(176, 204), Palette.SIDEWALK_LINE, 1.0)
	# Krawężnik i asfaltowa ulica
	draw_rect(Rect2(0, 224, 640, 4), Palette.CONCRETE_LIGHT)
	draw_rect(Rect2(0, 228, 640, 24), Palette.ASPHALT)
	# Przerywana linia na jezdni
	for x in range(10, 640, 36):
		draw_rect(Rect2(x, 239, 18, 2), Color(Palette.CREAM, 0.45))
	# Wycieraczka / stopień przy drzwiach sklepu
	draw_rect(Rect2(552, 96, 24, 6), Palette.CONCRETE_DARK)
	draw_rect(Rect2(554, 97, 20, 4), Palette.WOOD_DARK)


func _draw_block_of_flats() -> void:
	# Wielka płyta po lewej i w środku
	draw_rect(Rect2(0, 22, 434, 74), Palette.CONCRETE)
	draw_rect(Rect2(0, 22, 434, 4), Palette.CONCRETE_DARK)
	draw_rect(Rect2(0, 92, 434, 4), Palette.CONCRETE_DARK)
	# Spoiny między płytami
	for x in range(48, 434, 48):
		draw_line(Vector2(x, 26), Vector2(x, 92), Palette.CONCRETE_DARK, 1.0)
	draw_line(Vector2(0, 58), Vector2(434, 58), Palette.CONCRETE_DARK, 1.0)
	# Okna bloku (2 rzędy)
	var window_xs := [16, 64, 112, 160, 272, 320, 368]
	for wx in window_xs:
		_draw_window(wx, 31, (wx % 32) == 0)
		_draw_window(wx, 64, (wx % 48) == 16)
	# Klatka schodowa i wejście do piwnicy (skrót Dzieciaka!)
	draw_rect(Rect2(204, 26, 52, 70), Palette.CONCRETE_LIGHT)
	draw_rect(Rect2(204, 26, 52, 70), Palette.CONCRETE_DARK, false, 1.0)
	# Daszek nad wejściem do klatki/piwnicy
	draw_rect(Rect2(208, 60, 44, 4), Palette.CONCRETE_DARK)
	# Drzwi do klatki / piwnicy
	draw_rect(Rect2(218, 64, 24, 32), Palette.WOOD_DARK)
	draw_rect(Rect2(220, 66, 20, 28), Palette.INK)
	draw_rect(Rect2(222, 68, 7, 10), Palette.WINDOW_DARK)
	draw_rect(Rect2(231, 68, 7, 10), Palette.WINDOW_DARK)
	# Tabliczka "BLOK 14" i "PIWNICA"
	draw_rect(Rect2(211, 32, 38, 11), Palette.MO_BLUE)
	draw_rect(Rect2(211, 32, 38, 11), Palette.CREAM, false, 1.0)
	PixelArt.draw_text_centered(self, 230, 41, "BLOK 14", 7, Palette.CREAM, Color(0, 0, 0, 0))
	draw_rect(Rect2(212, 49, 36, 9), Palette.UI_PANEL)
	PixelArt.draw_text_centered(self, 230, 56, "PIWNICA", 6, Palette.NEON_TURQUOISE, Color(0, 0, 0, 0))
	# Plakat / ogłoszenie na murze
	draw_rect(Rect2(398, 66, 22, 16), Palette.PAPER)
	draw_rect(Rect2(400, 68, 18, 3), Palette.PRL_RED)
	draw_rect(Rect2(400, 73, 14, 1), Palette.INK)
	draw_rect(Rect2(400, 76, 16, 1), Palette.INK)
	draw_rect(Rect2(400, 79, 10, 1), Palette.INK)


func _draw_window(x: int, y: int, lit: bool) -> void:
	draw_rect(Rect2(x, y, 22, 16), Palette.CREAM)
	var glass := Palette.WINDOW_LIT if lit else Palette.WINDOW_DARK
	draw_rect(Rect2(x + 2, y + 2, 8, 12), glass)
	draw_rect(Rect2(x + 12, y + 2, 8, 12), glass)
	# Parapet
	draw_rect(Rect2(x - 1, y + 16, 24, 2), Palette.CONCRETE_DARK)


func _draw_shop() -> void:
	# Pawilon sklepowy po prawej (x = 436..640)
	draw_rect(Rect2(436, 24, 204, 72), Color("c7b999"))
	draw_rect(Rect2(436, 24, 204, 5), Palette.CONCRETE_DARK)
	draw_rect(Rect2(436, 92, 204, 4), Palette.CONCRETE_DARK)
	# Pionowa przerwa między blokiem a sklepem
	draw_rect(Rect2(434, 22, 2, 74), Palette.INK)
	# Szyld PRL: czerwony pas + napis SPOŻYWCZY
	draw_rect(Rect2(444, 31, 186, 17), Palette.PRL_RED)
	draw_rect(Rect2(444, 31, 186, 17), Palette.INK, false, 1.0)
	PixelArt.draw_text_centered(self, 537, 43, "SPOŻYWCZY  ·  " + shop_goods_label.to_upper(), 9, Palette.CREAM)
	# Lewa witryna sklepu
	draw_rect(Rect2(448, 54, 92, 34), Palette.WINDOW_DARK)
	draw_rect(Rect2(448, 54, 92, 34), Palette.CONCRETE_DARK, false, 2.0)
	# Towar za szybą (symboliczne puszki / kiełbasy)
	draw_rect(Rect2(454, 74, 80, 10), Palette.PAPER)
	for px in range(460, 526, 14):
		draw_rect(Rect2(px, 68, 8, 6), Palette.PRL_RED)
		draw_rect(Rect2(px + 1, 67, 6, 1), Palette.CONCRETE_LIGHT)
	# Krata i odbicie na szybie
	draw_line(Vector2(456, 56), Vector2(468, 84), Color(1, 1, 1, 0.14), 2.0)
	draw_line(Vector2(476, 56), Vector2(488, 84), Color(1, 1, 1, 0.14), 1.0)
	# Drzwi wejściowe (środek x = 564)
	draw_rect(Rect2(552, 54, 24, 42), Palette.WOOD_DARK)
	draw_rect(Rect2(555, 57, 18, 18), Palette.WINDOW_LIT if not shop_on_break else Palette.WINDOW_DARK)
	draw_rect(Rect2(571, 79, 2, 5), Palette.NEON_YELLOW)
	# Tabliczka na drzwiach: OTWARTE lub PRZERWA
	var sign_color := Palette.PRL_RED if shop_on_break else Palette.PATIENCE_HIGH
	var sign_text := "PRZERWA" if shop_on_break else "OTWARTE"
	draw_rect(Rect2(582, 56, 48, 14), sign_color)
	draw_rect(Rect2(582, 56, 48, 14), Palette.INK, false, 1.0)
	PixelArt.draw_text_centered(self, 606, 66, sign_text, 7, Palette.INK if not shop_on_break else Palette.CREAM, Color(0, 0, 0, 0))
	# Wywieszka "KARTKI / LIMIT"
	draw_rect(Rect2(584, 74, 44, 14), Palette.CREAM)
	draw_rect(Rect2(584, 74, 44, 14), Palette.INK, false, 1.0)
	PixelArt.draw_text_centered(self, 606, 84, "DOSTAWA!", 7, Palette.PRL_RED, Color(0, 0, 0, 0))


func _draw_carpet_beater() -> void:
	# Kultowy trzepak na trawniku po lewej
	draw_rect(Rect2(28, 108, 2, 34), Palette.CONCRETE_LIGHT)
	draw_rect(Rect2(68, 108, 2, 34), Palette.CONCRETE_LIGHT)
	draw_rect(Rect2(28, 108, 42, 2), Palette.CONCRETE_LIGHT)
	draw_rect(Rect2(28, 120, 42, 1), Palette.CONCRETE_DARK)
	# Dywanik przewieszony przez trzepak
	draw_rect(Rect2(38, 109, 20, 15), Palette.PRL_RED)
	draw_rect(Rect2(40, 111, 16, 11), Palette.UI_ACCENT, false, 1.0)
	# Cień trzepaka
	draw_rect(Rect2(26, 142, 46, 3), Color(0, 0, 0, 0.25))


func _draw_bus_stop() -> void:
	# Strefa rezerwy: wiata przystanku autobusowego na dole po lewej
	draw_rect(Rect2(22, 164, 134, 4), Palette.CONCRETE_DARK)
	draw_rect(Rect2(24, 168, 130, 32), Color(Palette.MO_BLUE, 0.22))
	draw_rect(Rect2(24, 168, 3, 38), Palette.CONCRETE_DARK)
	draw_rect(Rect2(151, 168, 3, 38), Palette.CONCRETE_DARK)
	# Ławka pod wiatą
	draw_rect(Rect2(34, 192, 110, 4), Palette.WOOD)
	draw_rect(Rect2(38, 196, 3, 6), Palette.WOOD_DARK)
	draw_rect(Rect2(137, 196, 3, 6), Palette.WOOD_DARK)
	# Słupek ze znakiem przystanku
	draw_rect(Rect2(162, 160, 2, 46), Palette.CONCRETE_DARK)
	draw_rect(Rect2(156, 154, 14, 12), Palette.NEON_YELLOW)
	draw_rect(Rect2(156, 154, 14, 12), Palette.PRL_RED, false, 1.0)
	PixelArt.draw_text_centered(self, 163, 163, "A", 8, Palette.INK, Color(0, 0, 0, 0))
	# Etykieta strefy
	PixelArt.draw_text_centered(self, 89, 177, "PRZYSTANEK · REZERWA", 7, Palette.CREAM)


func _draw_rain() -> void:
	# Lekkie przyciemnienie i skośne krople deszczu
	draw_rect(Rect2(0, 22, 640, 230), Color(0.12, 0.18, 0.28, 0.18))
	var offset_y := fmod(_rain_time * 160.0, 48.0)
	var offset_x := fmod(_rain_time * 40.0, 48.0)
	var drop_color := Color(0.75, 0.88, 1.0, 0.45)
	for gx in range(-24, 664, 32):
		for gy in range(0, 240, 32):
			var x := gx - offset_x * 0.5 + float((gy * 7) % 19)
			var y := 24.0 + fmod(gy + offset_y + float((gx * 5) % 23), 226.0)
			draw_line(Vector2(x, y), Vector2(x - 2, y + 6), drop_color, 1.0)
