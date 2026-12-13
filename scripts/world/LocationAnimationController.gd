class_name LocationAnimationController
extends Node2D
## Animacje aktywnych lokacji, smaczki PRL 1984 (dym z komina kotłowni, anteny Yagi,
## emaliowane tabliczki 4 bloków, nutki grającego Radia Unitra w oknach, podświetlenie hover)
## oraz oświetlenie wieczorne dla rozbudowanej mapy 1280 x 720.

const EVENING_WINDOWS := [
	# Blok 14
	Rect2(552, 180, 6, 5), Rect2(576, 168, 6, 5), Rect2(600, 156, 6, 5),
	Rect2(564, 200, 6, 5), Rect2(588, 188, 6, 5), Rect2(548, 222, 6, 5),
	# Blok 18
	Rect2(216, 210, 6, 5), Rect2(240, 198, 6, 5), Rect2(228, 232, 6, 5),
	# Blok 16
	Rect2(778, 540, 6, 5), Rect2(804, 528, 6, 5), Rect2(790, 565, 6, 5),
	# Blok 20
	Rect2(1035, 428, 6, 5), Rect2(1062, 415, 6, 5), Rect2(1048, 450, 6, 5),
	# Pawilony, Kiosk, Piekarnia, Bar, Apteka, Piwnica
	Rect2(805, 294, 18, 6), Rect2(862, 288, 18, 6), Rect2(592, 384, 10, 5),
	Rect2(1008, 224, 14, 5), Rect2(1108, 186, 14, 5), Rect2(1176, 336, 14, 5),
	Rect2(548, 248, 14, 7),
]

const TV_WINDOWS := [
	Rect2(566, 174, 6, 5),
	Rect2(818, 548, 6, 5),
	Rect2(252, 224, 6, 5),
]

const STREET_LAMPS := [
	Vector2(280, 645), Vector2(465, 550), Vector2(610, 425),
	Vector2(760, 400), Vector2(930, 315), Vector2(1120, 220),
	Vector2(500, 295), Vector2(960, 520), Vector2(360, 535),
]

const RADIO_SPOTS := [
	{"pos": Vector2(560, 198), "label": "Mieszkanie Babci"},
	{"pos": Vector2(552, 252), "label": "Piwnica Komitetu"},
	{"pos": Vector2(352, 480), "label": "Warsztat Pana Mietka"},
	{"pos": Vector2(1110, 192), "label": "Bar mleczny"},
	{"pos": Vector2(812, 300), "label": "Sklep spożywczy"},
]

const BLOCK_SIGNS := [
	{"pos": Vector2(518, 232), "num": "14"},
	{"pos": Vector2(182, 254), "num": "18"},
	{"pos": Vector2(740, 588), "num": "16"},
	{"pos": Vector2(998, 474), "num": "20"},
]

var active_locations: Dictionary = {}
var hovered_pos: Vector2 = Vector2(-999, -999)
var lights_alpha := 0.0
var radio_active_pos: Vector2 = Vector2(-999, -999)
var _t := 0.0


func set_state(active_map: Dictionary, light_level: float) -> void:
	active_locations = active_map
	lights_alpha = clampf(light_level, 0.0, 1.0)
	queue_redraw()


func set_hovered_pos(pos: Vector2) -> void:
	if hovered_pos != pos:
		hovered_pos = pos
		queue_redraw()


func set_active_radio_pos(pos: Vector2) -> void:
	radio_active_pos = pos


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	_draw_1984_estate_details()

	# Podświetlenie najechanego kursorem miejsca
	if hovered_pos.x > -100.0:
		var pulse := 0.55 + 0.35 * sin(_t * 6.0)
		draw_circle(hovered_pos, 26.0, Color(Palette.AMBER_LAMP, 0.14 * pulse))
		draw_arc(hovered_pos, 26.0, 0.0, TAU, 24, Color(Palette.AMBER_LAMP, 0.8 * pulse), 1.5)

	if lights_alpha > 0.01:
		_draw_evening_lights()

	# Dyskretne animacje aktywnych lokacji (gdzie jest zadanie lub wydarzenie!)
	for pos_key in active_locations:
		if pos_key is Vector2:
			var p: Vector2 = pos_key
			var kind: StringName = active_locations[pos_key]
			var bob := roundf(sin(_t * 4.2) * 2.0)
			if kind == &"event":
				draw_rect(Rect2(p.x - 6, p.y - 28 + bob, 12, 8), Palette.PRL_RED)
				draw_rect(Rect2(p.x - 6, p.y - 28 + bob, 12, 8), Palette.CREAM, false, 1.0)
			else:
				var col := Palette.AMBER_LAMP if kind == &"main" else Color("9cd184")
				draw_rect(Rect2(p.x - 5, p.y - 26 + bob, 10, 7), col)
				draw_rect(Rect2(p.x - 5, p.y - 26 + bob, 10, 7), Palette.INK, false, 1.0)


func _draw_1984_estate_details() -> void:
	# 1. Dym z wysokiego komina Węzła cieplnego – kotłowni (449, 38) — Zima idzie!
	for i in range(6):
		var prog := fmod(_t * 0.28 + float(i) / 6.0, 1.0)
		var sx := 449.0 + prog * 28.0 + sin(_t * 1.8 + i) * 3.0
		var sy := 36.0 - prog * 30.0
		var r := 3.0 + prog * 4.5
		draw_rect(Rect2(roundf(sx - r * 0.5), roundf(sy - r * 0.5), roundf(r), roundf(r)), Color(0.76, 0.78, 0.78, 0.42 * (1.0 - prog)))

	# 2. Dymek z komina Piekarni (1011, 194)
	for i in range(3):
		var prog := fmod(_t * 0.35 + float(i) / 3.0, 1.0)
		draw_rect(Rect2(roundf(1011.0 + prog * 12.0), roundf(192.0 - prog * 14.0), 3, 3), Color(0.85, 0.82, 0.74, 0.35 * (1.0 - prog)))

	# 3. Stare anteny telewizyjne Yagi na dachach 4 bloków
	for ant in [Vector2(560, 145), Vector2(605, 130), Vector2(228, 175), Vector2(792, 500), Vector2(1048, 392)]:
		draw_line(ant, ant + Vector2(0, -10), Color(0.18, 0.20, 0.22, 0.88), 1.0)
		draw_line(ant + Vector2(-5, -8), ant + Vector2(5, -8), Color(0.24, 0.26, 0.28, 0.88), 1.0)
		draw_line(ant + Vector2(-3, -6), ant + Vector2(3, -6), Color(0.24, 0.26, 0.28, 0.88), 1.0)

	# 4. Niebiesko-białe emaliowane tabliczki numerów wszystkich 4 bloków!
	for bs in BLOCK_SIGNS:
		var bp: Vector2 = bs["pos"]
		draw_rect(Rect2(bp.x, bp.y, 15, 8), Color(0.18, 0.30, 0.48, 0.94))
		draw_rect(Rect2(bp.x, bp.y, 15, 8), Palette.CREAM, false, 1.0)
		PixelArt.draw_text_centered(self, bp.x + 7.5, bp.y + 7.0, bs["num"], 6, Palette.CREAM, Color(0, 0, 0, 0))

	# 5. Subtelne nutki z najbliższego grającego Radia Unitra!
	if radio_active_pos.x > 0.0:
		for i in range(2):
			var prog := fmod(_t * 0.55 + i * 0.5, 1.0)
			var nx := radio_active_pos.x + sin(_t * 3.0 + i * 2.0) * 5.0
			var ny := radio_active_pos.y - 6.0 - prog * 16.0
			PixelArt.draw_text_centered(self, nx, ny, "♪", 7, Color(Palette.AMBER_LAMP, 1.0 - prog), Color(0, 0, 0, 0))

	# 6. Gołębie odpoczywające na dachu pawilonu handlowego
	var bob := 1.0 if int(_t * 1.4) % 3 == 0 else 0.0
	draw_rect(Rect2(818, 266, 3, 2), Color(0.64, 0.67, 0.70))
	draw_rect(Rect2(820, 264 + bob, 2, 2), Color(0.45, 0.48, 0.52))
	draw_rect(Rect2(868, 262, 3, 2), Color(0.64, 0.67, 0.70))


func _draw_evening_lights() -> void:
	var warm := Color(0.95, 0.78, 0.36, 0.68 * lights_alpha)
	for i in range(EVENING_WINDOWS.size()):
		var w: Rect2 = EVENING_WINDOWS[i]
		var flicker := 0.88 + 0.12 * sin(_t * 2.0 + i * 1.7)
		draw_rect(w, Color(warm.r, warm.g, warm.b, warm.a * flicker))

	for i in range(TV_WINDOWS.size()):
		var tw: Rect2 = TV_WINDOWS[i]
		var tv_flicker := 0.68 + 0.32 * sin(_t * 6.5 + i * 2.3)
		draw_rect(tw, Color(0.46, 0.72, 0.98, 0.75 * lights_alpha * tv_flicker))
		draw_rect(Rect2(tw.position.x + 2, tw.position.y + 2, 2, 3), Color(0.10, 0.14, 0.20, 0.85 * lights_alpha))

	for lamp in STREET_LAMPS:
		draw_rect(Rect2(lamp.x - 18, lamp.y - 11, 36, 22), Color(0.96, 0.80, 0.42, 0.15 * lights_alpha))
		draw_rect(Rect2(lamp.x - 9, lamp.y - 5, 18, 10), Color(1.0, 0.88, 0.54, 0.26 * lights_alpha))
		draw_rect(Rect2(lamp.x - 2, lamp.y - 2, 4, 4), Color(1.0, 0.94, 0.72, 0.82 * lights_alpha))
