class_name PixelArt
extends RefCounted
## Pomocnicze funkcje proceduralnego pixel-artu. Każda postać jest rysowana
## z prostokątów, więc gra działa bez żadnych zewnętrznych grafik.
## Układ współrzędnych: stopy w punkcie (0, 0), oś Y rośnie w dół.


## Rysuje typową postać. Klucze słownika `s` (wszystkie opcjonalne):
## body, legs, skin, hair (Color), facing (1/-1), step (0 stoi, 1/2 klatki chodu),
## bob (0/-1 oddech), small (dziecko), long_coat (płaszcz zakrywający uda).
## Zwraca kotwice przydatne do dorysowania detali (czapki, siatki itp.).
static func draw_person(ci: CanvasItem, s: Dictionary) -> Dictionary:
	var small: bool = s.get("small", false)
	var facing: int = s.get("facing", 1)
	var step: int = s.get("step", 0)
	var bob: int = s.get("bob", 0)
	var long_coat: bool = s.get("long_coat", false)
	var body: Color = s.get("body", Palette.CONCRETE)
	var legs: Color = s.get("legs", Palette.INK)
	var skin: Color = s.get("skin", Palette.SKIN)
	var hair: Color = s.get("hair", Palette.INK)

	var hw: int = 3 if small else 4
	var leg_h: int = 4 if small else 6
	var torso_h: int = 6 if small else 8
	var head_w: int = 5 if small else 6
	var head_h: int = 5 if small else 6
	var hx: int = -(head_w >> 1)

	# Cień
	ci.draw_rect(Rect2(-hw - 1, -1, hw * 2 + 2, 2), Color(0, 0, 0, 0.35))
	# Nogi (przy chodzie jedna noga na zmianę jest uniesiona)
	var lift_l: int = 1 if step == 1 else 0
	var lift_r: int = 1 if step == 2 else 0
	ci.draw_rect(Rect2(-hw + 1, -leg_h, 2, leg_h - lift_l), legs)
	ci.draw_rect(Rect2(hw - 3, -leg_h, 2, leg_h - lift_r), legs)
	# Tułów
	var torso_top: int = -leg_h - torso_h + bob
	var coat: int = 2 if long_coat else 0
	ci.draw_rect(Rect2(-hw, torso_top, hw * 2, torso_h - bob + coat), body)
	var arm := body.darkened(0.25)
	ci.draw_rect(Rect2(-hw - 1, torso_top + 1, 1, torso_h - 3), arm)
	ci.draw_rect(Rect2(hw, torso_top + 1, 1, torso_h - 3), arm)
	ci.draw_rect(Rect2(-hw - 1, torso_top + torso_h - 2, 1, 1), skin)
	ci.draw_rect(Rect2(hw, torso_top + torso_h - 2, 1, 1), skin)
	# Głowa
	var head_top: int = torso_top - head_h
	ci.draw_rect(Rect2(hx, head_top, head_w, head_h), skin)
	ci.draw_rect(Rect2(hx, head_top, head_w, 2), hair)
	var back_x: int = hx if facing > 0 else hx + head_w - 1
	ci.draw_rect(Rect2(back_x, head_top, 1, 4), hair)
	var eye_x: int = hx + head_w - 2 if facing > 0 else hx + 1
	ci.draw_rect(Rect2(eye_x, head_top + 3, 1, 1), Palette.INK)

	return {
		"head_top": head_top,
		"torso_top": torso_top,
		"hx": hx,
		"head_w": head_w,
		"hw": hw,
		"torso_h": torso_h,
		"leg_h": leg_h,
	}


## Mały pasek (np. Cierpliwości) z ciemną ramką.
static func draw_bar(ci: CanvasItem, pos: Vector2, width: int, ratio: float, fill: Color) -> void:
	ci.draw_rect(Rect2(pos.x - 1, pos.y - 1, width + 2, 4), Palette.INK)
	ci.draw_rect(Rect2(pos.x, pos.y, width, 2), Color(0.25, 0.25, 0.28))
	var filled := roundf(width * clampf(ratio, 0.0, 1.0))
	if filled > 0.0:
		ci.draw_rect(Rect2(pos.x, pos.y, filled, 2), fill)


## Tekst z jednopikselowym cieniem, wyśrodkowany w poziomie względem `center_x`.
static func draw_text_centered(ci: CanvasItem, center_x: float, baseline_y: float, text: String,
		font_size: int, color: Color, shadow: Color = Color(0, 0, 0, 0.8)) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := Vector2(roundf(center_x - width * 0.5), baseline_y)
	if shadow.a > 0.0:
		ci.draw_string(font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, shadow)
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Tekst wyrównany do lewej z jednopikselowym cieniem.
static func draw_text(ci: CanvasItem, x: float, baseline_y: float, text: String,
		font_size: int, color: Color, shadow: Color = Color(0, 0, 0, 0.8)) -> void:
	var font := ThemeDB.fallback_font
	var pos := Vector2(roundf(x), baseline_y)
	if shadow.a > 0.0:
		ci.draw_string(font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, shadow)
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
