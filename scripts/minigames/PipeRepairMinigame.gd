class_name PipeRepairMinigame
extends MinigameBase
## 6.1. MINIGRA – NAPRAWA RURY (refleks i precyzja z oscylującym wskaźnikiem!).
## W piwnicy cieknie woda, poziom zalania rośnie wokół kartonów i narzędzi.
## Gracz zatrzymuje chwiejący się wskaźnik w zielonym polu na 4 coraz trudniejszych etapach.
## Wujek z wąsem poszerza zieloną strefę; Sąsiad ze stołkiem obniża początkowy poziom wody.

const STAGE_NAMES := [
	"Etap 1/4: Poluzuj zardzewiałą nakrętkę",
	"Etap 2/4: Oczyść pęknięcie z kamienia",
	"Etap 3/4: Nawiń pakuły i pastę uszczelniającą",
	"Etap 4/4: Zaciśnij opaskę pod ciśnieniem!",
]

var stage: int = 0
var water_level: float = 18.0 # 0..100 (100 = zalanie!)
var pointer_pos: float = 0.0  # -1.0 .. +1.0
var pointer_dir: float = 1.0
var pointer_speed: float = 1.35
var zone_center: float = 0.0
var zone_half_w: float = 0.24
var perfect_hits: int = 0
var misses: int = 0
var time_left: float = 36.0
var _anim_t: float = 0.0
var _feedback_text: String = "Kliknij ZATRZYMAJ (lub SPACJĘ), gdy wskazówka wejdzie w zielone pole!"
var _feedback_col: Color = Palette.AMBER_LAMP
var _rng := RandomNumberGenerator.new()

var _strike_btn: Button
var _bail_btn: Button
var _abort_btn: Button
var _canvas: Control


func _ready() -> void:
	_rng.randomize()
	init_minigame(&"pipe_repair", "Naprawa rury w piwnicy")
	if has_member(&"neighbor"):
		water_level = 8.0
	_setup_stage(0)
	_build_ui()
	build_tutorial_banner(self, "Zatrzymuj chwiejącą wskazówkę w ZIELONYM POLU (klik lub SPACJA). 4 etapy coraz szybsze! Błąd marnuje czas i podnosi poziom wody.")


func _setup_stage(idx: int) -> void:
	stage = idx
	var uncle_bonus := 0.06 if has_member(&"uncle") else 0.0
	var diff_spd := 0.22 * float(difficulty)
	pointer_speed = 1.25 + float(idx) * 0.42 + diff_spd
	zone_half_w = clampf(0.26 - float(idx) * 0.038 - float(difficulty) * 0.02 + uncle_bonus, 0.11, 0.34)
	zone_center = _rng.randf_range(-0.48, 0.48) if idx > 0 else 0.0


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_scene)
	add_child(_canvas)

	var bar := HBoxContainer.new()
	bar.position = Vector2(72, 314)
	bar.size = Vector2(496, 34)
	bar.add_theme_constant_override("separation", 8)
	add_child(bar)

	_strike_btn = Button.new()
	_strike_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strike_btn.add_theme_font_size_override("font_size", 9)
	_strike_btn.text = "ZATRZYMAJ WSKAŹNIK [SPACJA]"
	_strike_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	_strike_btn.pressed.connect(attempt_strike)
	bar.add_child(_strike_btn)

	_bail_btn = Button.new()
	_bail_btn.add_theme_font_size_override("font_size", 8)
	_bail_btn.text = "Wylej wiadro (-18% wody)"
	_bail_btn.pressed.connect(bail_water)
	bar.add_child(_bail_btn)

	_abort_btn = Button.new()
	_abort_btn.add_theme_font_size_override("font_size", 8)
	_abort_btn.text = "Przerwij"
	_abort_btn.pressed.connect(func() -> void: _finish_pipe(OutcomeTier.FAIL))
	bar.add_child(_abort_btn)


func _unhandled_input(event: InputEvent) -> void:
	if finished:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_SPACE:
			attempt_strike()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if finished:
		return
	elapsed_time += delta
	_anim_t += delta
	time_left = maxf(0.0, time_left - delta)

	# Chwiejny ruch wskaźnika (lekka modulacja sinusoidalna utrudniająca przewidywalność)
	var wobble := 1.0 + 0.18 * sin(_anim_t * (3.2 + float(stage) * 0.8))
	pointer_pos += pointer_dir * pointer_speed * wobble * delta
	if pointer_pos >= 1.0:
		pointer_pos = 1.0
		pointer_dir = -1.0
	elif pointer_pos <= -1.0:
		pointer_pos = -1.0
		pointer_dir = 1.0

	# Woda stale kapie i zalewa piwnicę
	var leak_rate := (2.6 + float(difficulty) * 0.55) * maxf(0.35, 1.0 - float(stage) * 0.16)
	water_level = minf(100.0, water_level + leak_rate * delta)
	_canvas.queue_redraw()

	if water_level >= 100.0 or time_left <= 0.0:
		if stage >= 2:
			_finish_pipe(OutcomeTier.PARTIAL)
		else:
			_finish_pipe(OutcomeTier.FAIL)


func bail_water() -> void:
	if finished:
		return
	water_level = maxf(0.0, water_level - 18.0)
	time_left = maxf(0.0, time_left - 2.0)
	_feedback_text = "Wylano wiadro wody (-18% zalania, -2 s czasu)."
	_feedback_col = Color("86c5e8")
	if AudioManager != null:
		AudioManager.play_click()


func attempt_strike() -> bool:
	if finished:
		return false
	var dist := absf(pointer_pos - zone_center)
	if dist <= zone_half_w:
		var is_bull := dist <= zone_half_w * 0.38
		if is_bull:
			perfect_hits += 1
		if AudioManager != null:
			AudioManager.play_stamp()
		stage += 1
		if stage >= STAGE_NAMES.size():
			var tier := OutcomeTier.PERFECT if (misses == 0 and perfect_hits >= 2) else (OutcomeTier.SUCCESS if misses <= 2 else OutcomeTier.PARTIAL)
			_finish_pipe(tier)
			return true
		_feedback_text = ("IDEALNE TRAFIENIE! " if is_bull else "Trafione! ") + STAGE_NAMES[stage]
		_feedback_col = Palette.PATIENCE_HIGH
		_setup_stage(stage)
		return true
	else:
		misses += 1
		water_level = minf(100.0, water_level + 11.0)
		time_left = maxf(0.0, time_left - 2.5)
		_feedback_text = "Klucz się ześlizgnął! Rura sika mocniej (+11% wody, -2.5 s)!"
		_feedback_col = Color("eb8078")
		if AudioManager != null:
			AudioManager.play_click()
		return false


func _finish_pipe(tier: OutcomeTier) -> void:
	var score := maxi(0, stage * 25 + perfect_hits * 12 - misses * 10 + int((100.0 - water_level) * 0.4))
	var skills: Array[String] = []
	if has_member(&"uncle"):
		skills.append("Wujek (szersze zielone pole)")
	if has_member(&"neighbor"):
		skills.append("Sąsiad (odpompowanie wstępne)")
	var effects: Dictionary = {}
	var summary := ""
	match tier:
		OutcomeTier.PERFECT:
			effects = {"building_delta": 14, "trust_delta": 10, "set_flag": &"leak_fixed"}
			summary = "Naprawa PERFEKCYJNA! Piwnica sucha, kartony ocalone, a Wujek aż pokiwał głową. (+14 Stanu Technicznego, +10 Zaufania)."
		OutcomeTier.SUCCESS:
			effects = {"building_delta": 9, "trust_delta": 6, "set_flag": &"leak_fixed"}
			summary = "Rura uszczelniona poprawnie — wyciek opanowany! (+9 Stanu Technicznego, +6 Zaufania)."
		OutcomeTier.PARTIAL:
			effects = {"building_delta": 3, "trust_delta": 2, "set_flag": &"pipe_provisional"}
			summary = "Naprawa PROWIZORYCZNA: wyciek ograniczony opaską, ale rura może się odezwać w kolejnych dniach (+3 Stanu Technicznego)."
		_:
			effects = {"building_delta": -7, "trust_delta": -5, "set_flag": &"leak_worsened"}
			summary = "Piwnica zalana! Dozorca Kazimierz bezradnie rozkłada ręce — woda podmywa zapasy (-7 Stanu Technicznego, -5 Zaufania)."
	complete_minigame(tier, score, summary, effects, {"materials": 1 if misses > 0 else 0}, skills)


func _draw_scene() -> void:
	# Tło piwnicy PRL (cegła, beton, regał z kartonami, rura z kapaniem, rosnąca woda)
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("232120"))
	_canvas.draw_rect(Rect2(16, 10, 608, 22), Color("191b1c"))
	_canvas.draw_rect(Rect2(16, 10, 608, 22), Palette.UI_BORDER_LIGHT, false, 1.0)
	PixelArt.draw_text(_canvas, 24.0, 24.0, "PIWNICA BLOKU NR 14 · NAPRAWA RURY", 8, Palette.AMBER_LAMP)
	PixelArt.draw_text(_canvas, 345.0, 24.0, "Czas: %ds · Zalanie: %d%% · Błędy: %d" % [ceili(time_left), roundi(water_level), misses], 7, Palette.CREAM)

	# Widok piwnicy (środek)
	var room := Rect2(22, 38, 596, 166)
	_canvas.draw_rect(room, Color("312d2a"))
	_canvas.draw_rect(room, Palette.UI_BORDER_LIGHT, false, 1.5)
	# Regały i kartony z zapasami
	_canvas.draw_rect(Rect2(44, 96, 94, 92), Color("463729"))
	for cy in [104, 134, 164]:
		_canvas.draw_rect(Rect2(52, cy, 34, 22), Color("8d704a"))
		_canvas.draw_rect(Rect2(92, cy + 2, 36, 20), Color("79603e"))
	# Skrzynka narzędziowa po prawej
	_canvas.draw_rect(Rect2(506, 154, 78, 36), Color("5c2b26"))
	PixelArt.draw_text_centered(_canvas, 545.0, 176.0, "NARZĘDZIA", 6, Palette.CREAM)

	# Rura hydrauliczna u góry i pęknięcie
	_canvas.draw_rect(Rect2(22, 74, 596, 16), Color("586266"))
	_canvas.draw_rect(Rect2(22, 74, 596, 4), Color("78858a"))
	_canvas.draw_rect(Rect2(294, 70, 52, 24), Color("3c4347")) # złącze/opaska
	if stage < 4:
		var drop_y := 92.0 + fmod(_anim_t * 140.0, 96.0)
		_canvas.draw_rect(Rect2(318, 90, 4, 14), Color("5da7d6", 0.8))
		_canvas.draw_circle(Vector2(320, drop_y), 3.0, Color("7cc6f2"))

	# Podnosząca się woda na podłodze piwnicy
	var wh := clampf(water_level * 0.92, 2.0, 92.0)
	_canvas.draw_rect(Rect2(24, 204 - wh, 592, wh), Color(0.22, 0.45, 0.62, 0.62))
	_canvas.draw_line(Vector2(24, 204 - wh), Vector2(616, 204 - wh), Color("8ad4f5", 0.85), 1.5)

	# Panel oscylującego wskaźnika precyzji!
	var meter := Rect2(44, 218, 552, 86)
	_canvas.draw_rect(meter, Color("1d2021"))
	_canvas.draw_rect(meter, Palette.AMBER_LAMP, false, 1.5)
	PixelArt.draw_text_centered(_canvas, 320.0, 232.0, STAGE_NAMES[mini(stage, 3)], 8, Palette.CREAM)

	# Pasek skali (-1 .. +1)
	var track := Rect2(74, 246, 492, 26)
	_canvas.draw_rect(track, Color("2e3133"))
	_canvas.draw_rect(track, Color("777c7e"), false, 1.0)
	# Zielona strefa trafienia + złote centrum
	var gx0 := track.position.x + ((zone_center - zone_half_w) * 0.5 + 0.5) * track.size.x
	var gw := zone_half_w * track.size.x
	_canvas.draw_rect(Rect2(gx0, track.position.y + 2, gw, track.size.y - 4), Color("3c8f4b"))
	_canvas.draw_rect(Rect2(gx0 + gw * 0.31, track.position.y + 2, gw * 0.38, track.size.y - 4), Color("79df74"))
	# Chwiejąca wskazówka
	var px := track.position.x + (pointer_pos * 0.5 + 0.5) * track.size.x
	_canvas.draw_rect(Rect2(px - 3, track.position.y - 4, 6, track.size.y + 8), Color("f2e6c9"))
	_canvas.draw_rect(Rect2(px - 1, track.position.y - 2, 2, track.size.y + 4), Palette.PRL_RED)

	PixelArt.draw_text_centered(_canvas, 320.0, 294.0, _feedback_text, 7, _feedback_col)
