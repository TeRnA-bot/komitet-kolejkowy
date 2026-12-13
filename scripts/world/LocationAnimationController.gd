class_name LocationAnimationController
extends Node2D
## Dyskretne animacje aktywnych lokacji, smaczki PRL 1984 (anteny TV, tablice bloków,
## gołębie na dachu, podświetlenie najechanego miejsca) ORAZ oświetlenie wieczorne
## (zapalające się okna, niebieskawe ekrany telewizorów z sylwetkami, lampy uliczne).

const EVENING_WINDOWS := [
	# Blok 14 (lewa góra — skalibrowane pod siatkę 640x290)
	Rect2(80, 56, 9, 8), Rect2(108, 66, 9, 8), Rect2(150, 44, 9, 8),
	Rect2(190, 52, 9, 8), Rect2(98, 92, 9, 8), Rect2(166, 78, 9, 8),
	Rect2(216, 62, 9, 8), Rect2(130, 108, 9, 8),
	# Blok 16 (prawy dół)
	Rect2(578, 224, 9, 8), Rect2(604, 212, 9, 8), Rect2(592, 250, 9, 8),
	# Witryny sklepu i Kiosku Ruchu
	Rect2(450, 82, 26, 12), Rect2(502, 100, 28, 12), Rect2(388, 148, 16, 8),
	# Okienko piwnicy
	Rect2(148, 124, 12, 6),
]

## Okna z niebieskawym migotaniem telewizora Rubin/Neptun wieczorem + sylwetką
const TV_WINDOWS := [
	Rect2(132, 68, 9, 8),
	Rect2(604, 240, 9, 8),
]

const STREET_LAMPS := [
	Vector2(298, 210),
	Vector2(442, 182),
	Vector2(548, 138),
	Vector2(176, 152),
]

## Podświetlenie po najechaniu kursorem na znacznik lokacji
const LOC_HIGHLIGHT_RECTS := {
	&"block_flats": Rect2(26, 10, 224, 122),
	&"cellar_hq": Rect2(126, 108, 52, 34),
	&"courtyard": Rect2(292, 20, 74, 52),
	&"playground": Rect2(364, 34, 72, 48),
	&"grocery_shop": Rect2(436, 48, 86, 56),
	&"butcher_shop": Rect2(510, 68, 96, 66),
	&"kiosk": Rect2(374, 118, 50, 50),
	&"garages": Rect2(74, 146, 174, 82),
	&"repair_point": Rect2(18, 206, 84, 56),
	&"bus_stop": Rect2(286, 208, 76, 52),
	&"rival_block": Rect2(534, 162, 104, 124),
}

var active_locations: Dictionary = {} # loc_id -> &"queue" | &"repair" | &"conflict" | &"event"
var hovered_location: StringName = &""
var lights_alpha := 0.0
var _t := 0.0


func set_state(active_map: Dictionary, light_level: float) -> void:
	active_locations = active_map
	lights_alpha = clampf(light_level, 0.0, 1.0)
	queue_redraw()


func set_hovered_location(loc_id: StringName) -> void:
	if hovered_location != loc_id:
		hovered_location = loc_id
		queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# Drobne smaczki architektoniczne 1984 (zawsze dyskretne, spójne z paletą)
	_draw_1984_details()

	# Podświetlenie najechanego kursorem budynku/lokacji
	if hovered_location != &"" and LOC_HIGHLIGHT_RECTS.has(hovered_location):
		var hr: Rect2 = LOC_HIGHLIGHT_RECTS[hovered_location]
		var pulse := 0.45 + 0.25 * sin(_t * 6.0)
		draw_rect(hr, Color(Palette.AMBER_LAMP, 0.12 * pulse))
		draw_rect(hr, Color(Palette.AMBER_LAMP, 0.72 * pulse), false, 1.0)

	if lights_alpha > 0.01:
		_draw_evening_lights()

	# Dyskretne animacje TYLKO dla aktywnych lokacji!
	for loc_id in active_locations:
		var kind: StringName = active_locations[loc_id]
		match loc_id:
			&"butcher_shop", &"grocery_shop":
				var pos := Vector2(536, 110) if loc_id == &"butcher_shop" else Vector2(468, 86)
				_draw_shop_activity(pos)
			&"cellar_hq":
				_draw_cellar_activity(Vector2(154, 126))
			&"repair_point":
				_draw_workshop_activity(Vector2(66, 218))
			&"kiosk":
				_draw_kiosk_activity(Vector2(398, 146))
			&"garages":
				_draw_garage_activity(Vector2(174, 192), kind)
			&"block_flats":
				_draw_block_activity(Vector2(168, 56), kind)
			&"courtyard", &"playground":
				_draw_courtyard_activity(Vector2(334, 42))
			&"rival_block":
				_draw_rival_activity(Vector2(576, 210))


func _draw_1984_details() -> void:
	# 1. Stare anteny telewizyjne Yagi na dachach Bloku 14 i pawilonu
	for ant in [Vector2(82, 12), Vector2(148, 8), Vector2(506, 36)]:
		draw_line(ant, ant + Vector2(0, -10), Color(0.18, 0.20, 0.22, 0.85), 1.0)
		draw_line(ant + Vector2(-5, -8), ant + Vector2(5, -8), Color(0.22, 0.24, 0.26, 0.85), 1.0)
		draw_line(ant + Vector2(-3, -6), ant + Vector2(3, -6), Color(0.22, 0.24, 0.26, 0.85), 1.0)

	# 2. Emaliowane niebieskie tabliczki z numerami bloków (BLOK 14 i BLOK 16)
	draw_rect(Rect2(56, 108, 16, 8), Color(0.18, 0.30, 0.46, 0.92))
	draw_rect(Rect2(56, 108, 16, 8), Palette.CREAM, false, 1.0)
	PixelArt.draw_text_centered(self, 64, 115, "14", 6, Palette.CREAM, Color(0, 0, 0, 0))

	draw_rect(Rect2(552, 206, 16, 8), Color(0.18, 0.30, 0.46, 0.92))
	draw_rect(Rect2(552, 206, 16, 8), Palette.CREAM, false, 1.0)
	PixelArt.draw_text_centered(self, 560, 213, "16", 6, Palette.CREAM, Color(0, 0, 0, 0))

	# 3. Gablotka ogłoszeniowa przy klatce Bloku 14
	draw_rect(Rect2(198, 102, 10, 7), Color(0.32, 0.24, 0.18))
	draw_rect(Rect2(199, 103, 8, 5), Palette.PAPER_FORM)

	# 4. Mała pryzma węgla przy zejściu do piwnicy Bloku 14
	draw_rect(Rect2(166, 126, 8, 4), Color(0.14, 0.15, 0.16, 0.92))
	draw_rect(Rect2(168, 124, 5, 3), Color(0.20, 0.21, 0.22, 0.92))

	# 5. Dwa gołębie odpoczywające na dachu pawilonu handlowego (subtelny ruch głowy)
	var bob := 1.0 if int(_t * 1.4) % 3 == 0 else 0.0
	draw_rect(Rect2(488, 52, 3, 2), Color(0.62, 0.65, 0.68))
	draw_rect(Rect2(490, 50 + bob, 2, 2), Color(0.45, 0.48, 0.52))
	draw_rect(Rect2(526, 62, 3, 2), Color(0.62, 0.65, 0.68))
	draw_rect(Rect2(525, 60, 2, 2), Color(0.45, 0.48, 0.52))


func _draw_evening_lights() -> void:
	var warm := Color(0.95, 0.78, 0.36, 0.62 * lights_alpha)
	for i in range(EVENING_WINDOWS.size()):
		var w: Rect2 = EVENING_WINDOWS[i]
		var flicker := 0.88 + 0.12 * sin(_t * 2.0 + i * 1.7)
		draw_rect(w, Color(warm.r, warm.g, warm.b, warm.a * flicker))

	# Niebieskawe światło telewizorów w oknach + ciemna sylwetka oglądającego mieszkańca!
	for i in range(TV_WINDOWS.size()):
		var tw: Rect2 = TV_WINDOWS[i]
		var tv_flicker := 0.68 + 0.32 * sin(_t * 6.5 + i * 2.3)
		draw_rect(tw, Color(0.46, 0.72, 0.98, 0.70 * lights_alpha * tv_flicker))
		# Sylwetka głowy i ramion przed telewizorem
		draw_rect(Rect2(tw.position.x + 3, tw.position.y + 3, 3, 5), Color(0.10, 0.14, 0.20, 0.82 * lights_alpha))

	# Aureole latarni ulicznych (ostre pikselowe prostokąty koncentryczne)
	for lamp in STREET_LAMPS:
		draw_rect(Rect2(lamp.x - 16, lamp.y - 10, 32, 20), Color(0.96, 0.80, 0.42, 0.14 * lights_alpha))
		draw_rect(Rect2(lamp.x - 8, lamp.y - 5, 16, 10), Color(1.0, 0.88, 0.54, 0.24 * lights_alpha))
		draw_rect(Rect2(lamp.x - 2, lamp.y - 2, 4, 4), Color(1.0, 0.94, 0.72, 0.78 * lights_alpha))


func _draw_shop_activity(pos: Vector2) -> void:
	var blink := 0.45 + 0.45 * sin(_t * 5.0)
	draw_rect(Rect2(pos.x - 10, pos.y - 6, 20, 8), Color(Palette.AMBER_LAMP, 0.28 * blink))
	draw_rect(Rect2(pos.x - 2, pos.y - 4, 4, 3), Color(1.0, 0.92, 0.65, blink))
	var bob := roundf(sin(_t * 4.0) * 2.0)
	draw_rect(Rect2(pos.x - 5, pos.y - 18 + bob, 10, 8), Palette.PRL_RED)
	draw_rect(Rect2(pos.x - 5, pos.y - 18 + bob, 10, 8), Palette.CREAM, false, 1.0)


func _draw_cellar_activity(pos: Vector2) -> void:
	var pulse := 0.55 + 0.35 * sin(_t * 3.5)
	draw_rect(Rect2(pos.x - 7, pos.y - 3, 14, 6), Color(1.0, 0.80, 0.35, pulse))
	draw_rect(Rect2(pos.x - 12, pos.y - 7, 24, 14), Color(Palette.AMBER_LAMP, 0.20 * pulse))


func _draw_workshop_activity(pos: Vector2) -> void:
	if fmod(_t, 2.2) < 0.22:
		draw_rect(Rect2(pos.x - 6, pos.y - 6, 12, 12), Color(0.85, 0.95, 1.0, 0.55))
	for i in range(3):
		var py := pos.y - 10.0 - fmod(_t * 14.0 + i * 9.0, 24.0)
		var px := pos.x + sin(_t * 2.5 + i) * 3.0
		draw_rect(Rect2(roundf(px), roundf(py), 3, 3), Color(0.85, 0.87, 0.85, 0.45))


func _draw_kiosk_activity(pos: Vector2) -> void:
	var sway := roundf(sin(_t * 5.0) * 2.0)
	draw_rect(Rect2(pos.x - 3 + sway, pos.y - 3, 6, 6), Palette.PAPER_FORM)
	draw_rect(Rect2(pos.x - 3 + sway, pos.y - 3, 6, 6), Palette.INK, false, 1.0)


func _draw_garage_activity(pos: Vector2, _kind: StringName) -> void:
	draw_rect(Rect2(pos.x - 8, pos.y - 6, 16, 10), Palette.INK)
	draw_rect(Rect2(pos.x - 6, pos.y - 2, 12, 5), Color(0.75, 0.65, 0.45, 0.7))
	if fmod(_t, 1.6) < 0.8:
		draw_rect(Rect2(pos.x - 2, pos.y - 12, 4, 4), Palette.AMBER_LAMP)


func _draw_block_activity(pos: Vector2, kind: StringName) -> void:
	var bob := roundf(sin(_t * 4.5) * 1.5)
	if kind == &"conflict":
		draw_rect(Rect2(pos.x - 10, pos.y - 12 + bob, 20, 10), Palette.PAPER_FORM)
		draw_rect(Rect2(pos.x - 10, pos.y - 12 + bob, 20, 10), Palette.INK, false, 1.0)
		PixelArt.draw_text_centered(self, pos.x, pos.y - 4 + bob, "!?!", 7, Palette.STAMP_RED, Color(0, 0, 0, 0))
	else:
		var col := Palette.STAMP_RED if fmod(_t, 1.0) < 0.5 else Palette.AMBER_LAMP
		draw_rect(Rect2(pos.x - 6, pos.y - 8 + bob, 12, 8), col)
		draw_rect(Rect2(pos.x - 6, pos.y - 8 + bob, 12, 8), Palette.INK, false, 1.0)


func _draw_courtyard_activity(pos: Vector2) -> void:
	var sway := roundf(sin(_t * 3.8) * 3.0)
	draw_line(Vector2(pos.x, pos.y - 6), Vector2(pos.x + sway, pos.y + 8), Palette.PAPER, 1.0)
	draw_rect(Rect2(pos.x - 2 + sway, pos.y + 6, 5, 3), Palette.PRL_RED)


func _draw_rival_activity(pos: Vector2) -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	draw_rect(Rect2(pos.x - 8, pos.y - 8, 16, 6), Color(Palette.STAMP_RED, 0.65 * pulse))
	draw_rect(Rect2(pos.x - 8, pos.y - 8, 16, 6), Palette.INK, false, 1.0)
