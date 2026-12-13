class_name LocationAnimationController
extends Node2D
## Dyskretne animacje aktywnych lokacji na mapie osiedla ORAZ oświetlenie wieczorne
## (zapalające się okna w blokach, lampy uliczne, witryny sklepów, klatki schodowe).
## Lokacje bez aktywnej misji/wydarzenia pozostają spokojne.

const EVENING_WINDOWS := [
	# Blok 14 (lewa góra)
	Rect2(88, 62, 10, 8), Rect2(114, 72, 10, 8), Rect2(158, 48, 10, 8),
	Rect2(198, 56, 10, 8), Rect2(106, 98, 10, 8), Rect2(174, 86, 10, 8),
	Rect2(226, 70, 10, 8), Rect2(138, 118, 10, 8),
	# Blok 16 (prawy dół)
	Rect2(578, 228, 10, 8), Rect2(604, 214, 10, 8), Rect2(590, 256, 10, 8),
	# Witryny sklepu i Kiosku Ruchu
	Rect2(452, 92, 26, 12), Rect2(506, 112, 28, 12), Rect2(390, 152, 16, 8),
	# Okienko piwnicy
	Rect2(148, 144, 12, 6),
]

const STREET_LAMPS := [
	Vector2(298, 214),
	Vector2(442, 186),
	Vector2(548, 142),
	Vector2(176, 168),
]

var active_locations: Dictionary = {} # loc_id -> &"queue" | &"repair" | &"conflict" | &"event"
var lights_alpha := 0.0
var _t := 0.0


func set_state(active_map: Dictionary, light_level: float) -> void:
	active_locations = active_map
	lights_alpha = clampf(light_level, 0.0, 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if lights_alpha > 0.01 or not active_locations.is_empty():
		queue_redraw()


func _draw() -> void:
	if lights_alpha > 0.01:
		_draw_evening_lights()

	# Dyskretne animacje TYLKO dla aktywnych lokacji!
	for loc_id in active_locations:
		var kind: StringName = active_locations[loc_id]
		match loc_id:
			&"butcher_shop", &"grocery_shop":
				var pos := Vector2(536, 124) if loc_id == &"butcher_shop" else Vector2(468, 98)
				_draw_shop_activity(pos)
			&"cellar_hq":
				_draw_cellar_activity(Vector2(154, 146))
			&"repair_point":
				_draw_workshop_activity(Vector2(76, 232))
			&"kiosk":
				_draw_kiosk_activity(Vector2(398, 154))
			&"garages":
				_draw_garage_activity(Vector2(174, 206), kind)
			&"block_flats":
				_draw_block_activity(Vector2(168, 68), kind)
			&"courtyard", &"playground":
				_draw_courtyard_activity(Vector2(334, 48))
			&"rival_block":
				_draw_rival_activity(Vector2(576, 224))


func _draw_evening_lights() -> void:
	var warm := Color(0.95, 0.78, 0.36, 0.62 * lights_alpha)
	for i in range(EVENING_WINDOWS.size()):
		var w: Rect2 = EVENING_WINDOWS[i]
		# Co chwila jedno z okien delikatnie mruga (telewizor / zmiana pokoju)
		var flicker := 0.88 + 0.12 * sin(_t * 2.0 + i * 1.7)
		draw_rect(w, Color(warm.r, warm.g, warm.b, warm.a * flicker))

	# Aureole latarni ulicznych (ostre pikselowe prostokąty koncentryczne)
	for lamp in STREET_LAMPS:
		draw_rect(Rect2(lamp.x - 16, lamp.y - 10, 32, 20), Color(0.96, 0.80, 0.42, 0.14 * lights_alpha))
		draw_rect(Rect2(lamp.x - 8, lamp.y - 5, 16, 10), Color(1.0, 0.88, 0.54, 0.24 * lights_alpha))
		draw_rect(Rect2(lamp.x - 2, lamp.y - 2, 4, 4), Color(1.0, 0.94, 0.72, 0.78 * lights_alpha))


func _draw_shop_activity(pos: Vector2) -> void:
	# Delikatnie migające światło nad wejściem do sklepu + ikona skrzynki dostawy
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
	# Krótkie rozbłyski światła spawarki + unoszący się pikselowy dymek pary
	if fmod(_t, 2.2) < 0.22:
		draw_rect(Rect2(pos.x - 6, pos.y - 6, 12, 12), Color(0.85, 0.95, 1.0, 0.55))
	for i in range(3):
		var py := pos.y - 10.0 - fmod(_t * 14.0 + i * 9.0, 24.0)
		var px := pos.x + sin(_t * 2.5 + i) * 3.0
		draw_rect(Rect2(roundf(px), roundf(py), 3, 3), Color(0.85, 0.87, 0.85, 0.45))


func _draw_kiosk_activity(pos: Vector2) -> void:
	# Poruszająca się gazetka w okienku kiosku
	var sway := roundf(sin(_t * 5.0) * 2.0)
	draw_rect(Rect2(pos.x - 3 + sway, pos.y - 3, 6, 6), Palette.PAPER_FORM)
	draw_rect(Rect2(pos.x - 3 + sway, pos.y - 3, 6, 6), Palette.INK, false, 1.0)


func _draw_garage_activity(pos: Vector2, _kind: StringName) -> void:
	# Otwarta brama garażowa i delikatny ruch światła wewnątrz
	draw_rect(Rect2(pos.x - 8, pos.y - 6, 16, 10), Palette.INK)
	draw_rect(Rect2(pos.x - 6, pos.y - 2, 12, 5), Color(0.75, 0.65, 0.45, 0.7))
	if fmod(_t, 1.6) < 0.8:
		draw_rect(Rect2(pos.x - 2, pos.y - 12, 4, 4), Palette.AMBER_LAMP)


func _draw_block_activity(pos: Vector2, kind: StringName) -> void:
	var bob := roundf(sin(_t * 4.5) * 1.5)
	if kind == &"conflict":
		# Dymek rozmowy nad klatką!
		draw_rect(Rect2(pos.x - 10, pos.y - 12 + bob, 20, 10), Palette.PAPER_FORM)
		draw_rect(Rect2(pos.x - 10, pos.y - 12 + bob, 20, 10), Palette.INK, false, 1.0)
		PixelArt.draw_text_centered(self, pos.x, pos.y - 4 + bob, "!?!", 7, Palette.STAMP_RED, Color(0, 0, 0, 0))
	else:
		# Migająca lampka awarii windy
		var col := Palette.STAMP_RED if fmod(_t, 1.0) < 0.5 else Palette.AMBER_LAMP
		draw_rect(Rect2(pos.x - 6, pos.y - 8 + bob, 12, 8), col)
		draw_rect(Rect2(pos.x - 6, pos.y - 8 + bob, 12, 8), Palette.INK, false, 1.0)


func _draw_courtyard_activity(pos: Vector2) -> void:
	# Ruch na trzepaku i małe kółko rozmowy
	var sway := roundf(sin(_t * 3.8) * 3.0)
	draw_line(Vector2(pos.x, pos.y - 6), Vector2(pos.x + sway, pos.y + 8), Palette.PAPER, 1.0)
	draw_rect(Rect2(pos.x - 2 + sway, pos.y + 6, 5, 3), Palette.PRL_RED)


func _draw_rival_activity(pos: Vector2) -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	draw_rect(Rect2(pos.x - 8, pos.y - 8, 16, 6), Color(Palette.STAMP_RED, 0.65 * pulse))
	draw_rect(Rect2(pos.x - 8, pos.y - 8, 16, 6), Palette.INK, false, 1.0)
