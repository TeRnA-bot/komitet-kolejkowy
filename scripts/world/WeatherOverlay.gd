class_name WeatherOverlay
extends Node2D
## Ostry, pikselowy renderer wszystkich 6 wariantów pogody (bez rozmycia):
## Pochmurno, Lekki deszcz, Ulewa, Śnieg, Mgła, Przejaśnienia.

var weather: WeatherSystem.Weather = WeatherSystem.Weather.CLOUDY
var _t := 0.0
var _drops: Array[Vector3] = [] # x, y, speed
var _flakes: Array[Vector3] = [] # x, y, drift


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1979
	for _i in range(95):
		_drops.append(Vector3(rng.randf_range(0, 640), rng.randf_range(0, 290), rng.randf_range(135, 195)))
	for _i in range(75):
		_flakes.append(Vector3(rng.randf_range(0, 640), rng.randf_range(0, 290), rng.randf_range(0.0, TAU)))


func set_weather(w: WeatherSystem.Weather) -> void:
	weather = w
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if weather != WeatherSystem.Weather.CLOUDY:
		queue_redraw()


func _draw() -> void:
	match weather:
		WeatherSystem.Weather.LIGHT_RAIN:
			_draw_rain(45, 0.14)
		WeatherSystem.Weather.HEAVY_RAIN:
			_draw_rain(95, 0.26)
		WeatherSystem.Weather.SNOW:
			_draw_snow()
		WeatherSystem.Weather.FOG:
			_draw_fog()
		WeatherSystem.Weather.CLEARING:
			_draw_clearing()


func _draw_rain(count: int, dim_alpha: float) -> void:
	draw_rect(Rect2(0, 0, 640, 290), Color(0.11, 0.15, 0.21, dim_alpha))
	# Mokry asfalt i pikselowe kałuże z migotaniem kropel
	var puddles := [Vector2(385, 250), Vector2(460, 212), Vector2(215, 240), Vector2(485, 152)]
	for p in puddles:
		draw_rect(Rect2(p.x - 10, p.y - 2, 20, 4), Color(0.45, 0.58, 0.70, 0.30))
		if fmod(_t * 3.0 + p.x * 0.05, 1.0) < 0.35:
			draw_rect(Rect2(p.x - 3, p.y - 1, 6, 2), Color(0.75, 0.85, 0.92, 0.45), false, 1.0)

	var drop_col := Color(0.72, 0.83, 0.92, 0.55 if count > 50 else 0.40)
	for i in range(mini(count, _drops.size())):
		var d := _drops[i]
		var y := fmod(d.y + _t * d.z, 294.0) - 4.0
		var x := fmod(d.x - _t * 38.0 + 640.0 * 10.0, 640.0)
		draw_line(Vector2(x, y), Vector2(x - 2, y + (7 if count > 50 else 5)), drop_col, 1.0)


func _draw_snow() -> void:
	# Chłodniejsza kolorystyka i delikatnie przyprószony teren
	draw_rect(Rect2(0, 0, 640, 290), Color(0.78, 0.86, 0.96, 0.10))
	var drifts := [Rect2(20, 14, 150, 4), Rect2(455, 68, 120, 3), Rect2(85, 218, 115, 3), Rect2(315, 224, 52, 2)]
	for dr in drifts:
		draw_rect(dr, Color(0.92, 0.95, 0.98, 0.42))
	var col := Color(0.94, 0.97, 1.0, 0.82)
	for f in _flakes:
		var y := fmod(f.y + _t * 24.0, 292.0)
		var x := fmod(f.x + sin(_t * 1.4 + f.z) * 14.0 + 640.0, 640.0)
		draw_rect(Rect2(roundf(x), roundf(y), 2, 2), col)


func _draw_fog() -> void:
	# Stonowanie dalszych budynków w górnej części mapy
	draw_rect(Rect2(0, 0, 640, 130), Color(0.78, 0.80, 0.78, 0.24))
	draw_rect(Rect2(0, 130, 640, 160), Color(0.76, 0.78, 0.76, 0.12))
	var shift := fmod(_t * 10.0, 640.0)
	for band in range(4):
		var by := 18.0 + band * 58.0
		var bx := fmod(shift + band * 170.0, 640.0) - 140.0
		draw_rect(Rect2(bx, by, 260, 18), Color(0.84, 0.86, 0.84, 0.16))
		draw_rect(Rect2(bx + 360, by + 12, 220, 14), Color(0.82, 0.84, 0.82, 0.14))


func _draw_clearing() -> void:
	# Subtelna ciepła smuga słońca zza chmur
	var pulse := 0.06 + 0.02 * sin(_t * 1.5)
	draw_colored_polygon(
		PackedVector2Array([Vector2(380, 0), Vector2(640, 0), Vector2(560, 290), Vector2(220, 290)]),
		Color(1.0, 0.94, 0.74, pulse)
	)
