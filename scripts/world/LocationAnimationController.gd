class_name LocationAnimationController
extends Node2D
## Animacje aktywnych lokacji, smaczki PRL 1984 (dym z wysokiego komina kotłowni,
## nutki grającego Radia Unitra przy mieszkaniu Babci i sklepach, podświetlenie hover)
## oraz ciepłe wieczorne okna i latarnie dla nowej mapy 2048 × 1138 (układ A+C).

const EVENING_WINDOWS := [
	# Centralny Czworobok (Blok mieszkalny nr 14)
	Rect2(720, 480, 9, 7), Rect2(760, 495, 9, 7), Rect2(810, 515, 9, 7),
	Rect2(915, 620, 9, 7), Rect2(965, 640, 9, 7), Rect2(1015, 660, 9, 7),
	Rect2(1150, 580, 9, 7), Rect2(1240, 490, 9, 7),
	# Blok mieszkalny nr 16 (południowy wschód)
	Rect2(1410, 815, 9, 7), Rect2(1455, 840, 9, 7), Rect2(1505, 825, 9, 7),
	# Szkoła podstawowa i Przychodnia rejonowa
	Rect2(390, 175, 11, 7), Rect2(455, 160, 11, 7),
	Rect2(1390, 315, 10, 7), Rect2(1450, 330, 10, 7),
	# Pawilon PEWEX + PSS Społem + Kiosk Ruchu (ciepłe witryny!)
	Rect2(215, 550, 32, 12), Rect2(380, 615, 42, 12), Rect2(615, 718, 22, 10),
]

const STREET_LAMPS := [
	Vector2(210, 595), Vector2(540, 712), Vector2(910, 795),
	Vector2(1180, 895), Vector2(1425, 965), Vector2(1560, 585),
	Vector2(1740, 445), Vector2(1035, 540), Vector2(1800, 955),
]

const RADIO_SPOTS := [
	{"pos": Vector2(930, 615), "label": "Mieszkanie Babci (Blok nr 14)"},
	{"pos": Vector2(895, 680), "label": "Siedziba Komitetu – piwnica"},
	{"pos": Vector2(1620, 880), "label": "Warsztat naprawczy"},
	{"pos": Vector2(465, 600), "label": "PSS Społem"},
	{"pos": Vector2(265, 545), "label": "Pewex"},
]

var active_locations: Dictionary = {}
var hovered_pos: Vector2 = Vector2(-999, -999)
var lights_alpha := 0.0
var radio_active_pos: Vector2 = Vector2(930, 615)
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
	# 1. Animowany dym z wysokiego czerwono-białego komina Węzła cieplnego – kotłowni (1836, 56)!
	for i in range(7):
		var prog := fmod(_t * 0.24 + float(i) / 7.0, 1.0)
		var sx := 1836.0 + prog * 68.0 + sin(_t * 1.6 + i) * 5.0
		var sy := 56.0 - prog * 46.0
		var r := 6.0 + prog * 11.0
		draw_rect(Rect2(roundf(sx - r * 0.5), roundf(sy - r * 0.5), roundf(r), roundf(r)), Color(0.72, 0.74, 0.76, 0.36 * (1.0 - prog)))

	# 2. Subtelne nutki z otwartego okna Radia Unitra (mieszkanie Babci w Bloku nr 14!)
	var note_p := fmod(_t * 0.55, 1.0)
	var np := radio_active_pos + Vector2(sin(_t * 2.5) * 6.0, -14.0 - note_p * 18.0)
	PixelArt.draw_text_centered(self, np.x, np.y, "♪", 8, Color(0.95, 0.80, 0.35, 0.85 * (1.0 - note_p)))

	# 3. Podświetlenie najechanego kursorem miejsca
	if hovered_pos.x > -100.0:
		var pulse := 0.55 + 0.35 * sin(_t * 6.0)
		draw_circle(hovered_pos, 34.0, Color(Palette.AMBER_LAMP, 0.14 * pulse))
		draw_arc(hovered_pos, 34.0, 0.0, TAU, 28, Color(Palette.AMBER_LAMP, 0.85 * pulse), 2.0)

	# 4. Wieczorne światła okien i latarni (unshaded!)
	if lights_alpha > 0.01:
		for win in EVENING_WINDOWS:
			draw_rect(win, Color(1.0, 0.84, 0.44, 0.38 * lights_alpha))
		for lamp in STREET_LAMPS:
			draw_circle(lamp, 24.0, Color(1.0, 0.78, 0.36, 0.16 * lights_alpha))
			draw_circle(lamp, 6.0, Color(1.0, 0.90, 0.62, 0.55 * lights_alpha))

	# 5. Dyskretne animacje aktywnych lokacji (gdzie jest zadanie lub wydarzenie dnia)
	for pos_key in active_locations:
		if pos_key is Vector2:
			var p: Vector2 = pos_key
			var kind: StringName = active_locations[pos_key]
			var bob := roundf(sin(_t * 4.2) * 3.0)
			if kind == &"event":
				draw_rect(Rect2(p.x - 8, p.y - 34 + bob, 16, 10), Palette.PRL_RED)
				draw_rect(Rect2(p.x - 8, p.y - 34 + bob, 16, 10), Palette.CREAM, false, 1.0)
			else:
				var col := Palette.AMBER_LAMP if kind == &"main" else Color("9cd184")
				draw_rect(Rect2(p.x - 6, p.y - 32 + bob, 12, 8), col)
				draw_rect(Rect2(p.x - 6, p.y - 32 + bob, 12, 8), Palette.INK, false, 1.0)
