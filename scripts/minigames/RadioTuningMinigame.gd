class_name RadioTuningMinigame
extends MinigameBase
## 6.6. MINIGRA – RADIO UNITRA (precyzyjne strojenie analogowej skali UKF!).
## Gracz kręci pokrętłem strojenia (suwak / A,D / precyzyjne przyciski), obserwując
## magiczne oko odbioru, poziom szumów i dryfującą falę nośną, aby odebrać 3 komunikaty.

const CHANNELS := [
	{"name": "Pasmo 1: Komunikat o dostawie mięsa", "base_freq": 91.4, "msg": "„Uwaga! Dostawa w PSS Społem jutro od 7:30 — dwa Żuki!”"},
	{"name": "Pasmo 2: Prognoza pogody PRL",        "base_freq": 98.2, "msg": "„W nocy przymrozki — warto sprawdzić kotłownię i uszczelki.”"},
	{"name": "Pasmo 3: Giełda osiedlowa",           "base_freq": 104.6, "msg": "„W Pewexie nowa partia kawy, a blok 16 szykuje zebranie!”"},
]

var channel_idx: int = 0
var current_freq: float = 89.0 # 87.5 .. 108.0 MHz
var target_freq: float = 91.4
var signal_quality: float = 0.0 # 0.0 .. 1.0
var lock_progress: float = 0.0  # cel: 2.6 s na pasmo
var channels_locked: int = 0
var time_left: float = 42.0
var _t: float = 0.0
var _decoded_log: Array[String] = []
var _canvas: Control
var _slider: HSlider


func _ready() -> void:
	init_minigame(&"radio_unitra", "Strojenie odbiornika Radio Unitra")
	time_left = 46.0 - float(difficulty) * 4.0
	_load_channel(0)
	_build_ui()
	build_tutorial_banner(self, "Przesuwaj suwak lub klawisze A/D, aż zielone „magiczne oko” zaświeci na maksimum (>80%) i utrzyma sygnał przez 2.5 s!", 6.0)


func _load_channel(idx: int) -> void:
	channel_idx = idx
	target_freq = float(CHANNELS[idx]["base_freq"])
	lock_progress = 0.0


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_radio)
	add_child(_canvas)

	_slider = HSlider.new()
	_slider.position = Vector2(72, 232)
	_slider.size = Vector2(496, 22)
	_slider.min_value = 87.5
	_slider.max_value = 108.0
	_slider.step = 0.05
	_slider.value = current_freq
	_slider.value_changed.connect(func(v: float) -> void: current_freq = v)
	add_child(_slider)

	var hbox := HBoxContainer.new()
	hbox.position = Vector2(72, 266)
	hbox.size = Vector2(496, 30)
	hbox.add_theme_constant_override("separation", 8)
	add_child(hbox)

	for pair in [["◄◄ -1.0 MHz", -1.0], ["◄ -0.2 MHz [A]", -0.2], ["+0.2 MHz [D] ►", 0.2], ["+1.0 MHz ►►", 1.0]]:
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 7)
		b.text = pair[0]
		var step_v: float = pair[1]
		b.pressed.connect(func() -> void: tune_by(step_v))
		hbox.add_child(b)

	var done_btn := Button.new()
	done_btn.position = Vector2(210, 312)
	done_btn.size = Vector2(220, 32)
	done_btn.add_theme_font_size_override("font_size", 8)
	done_btn.text = "Zakończ nasłuch"
	done_btn.pressed.connect(_conclude)
	add_child(done_btn)


func tune_by(delta_mhz: float) -> void:
	if finished: return
	current_freq = clampf(current_freq + delta_mhz, 87.5, 108.0)
	if _slider != null:
		_slider.value = current_freq


func set_frequency(freq: float) -> void:
	current_freq = clampf(freq, 87.5, 108.0)
	if _slider != null:
		_slider.value = current_freq


func _process(delta: float) -> void:
	if finished:
		return
	elapsed_time += delta
	_t += delta
	time_left = maxf(0.0, time_left - delta)

	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		tune_by(-3.2 * delta)
	elif Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		tune_by(3.2 * delta)

	# Subtelny dryf fali nośnej (mniejszy z Wujkiem / Dzieciakiem!)
	var drift_amp := 0.28 if (has_member(&"uncle") or has_member(&"kid")) else (0.45 + 0.15 * float(difficulty))
	var live_target := float(CHANNELS[channel_idx]["base_freq"]) + sin(_t * 1.15) * drift_amp
	target_freq = live_target

	var dist := absf(current_freq - live_target)
	signal_quality = clampf(1.0 - (dist / 1.85), 0.0, 1.0)
	if signal_quality >= 0.78:
		lock_progress += delta
		if lock_progress >= 2.4:
			channels_locked += 1
			_decoded_log.append(String(CHANNELS[channel_idx]["msg"]))
			if AudioManager != null: AudioManager.play_stamp()
			if channels_locked >= CHANNELS.size():
				_conclude()
				return
			_load_channel(channels_locked)
	else:
		lock_progress = maxf(0.0, lock_progress - delta * 0.45)

	_canvas.queue_redraw()
	if time_left <= 0.0:
		_conclude()


func _conclude() -> void:
	var tier := OutcomeTier.FAIL
	if channels_locked >= 3 and time_left >= 10.0:
		tier = OutcomeTier.PERFECT
	elif channels_locked >= 3:
		tier = OutcomeTier.SUCCESS
	elif channels_locked >= 1:
		tier = OutcomeTier.PARTIAL
	var score := channels_locked * 30 + int(time_left * 0.6)
	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"trust_delta": 8, "suspicion_delta": -5.0, "set_flag": &"radio_tuned"}
			msg = "Krystaliczny odbiór wszystkich 3 pasm Radia Unitra! Komitet zna plany dostaw i kontroli (+8 Zaufania, -5 Podejrzeń)."
		OutcomeTier.SUCCESS:
			eff = {"trust_delta": 6, "suspicion_delta": -3.0, "set_flag": &"radio_tuned"}
			msg = "Wszystkie 3 komunikaty odebrane wyraźnie (+6 Zaufania, -3 Podejrzeń)."
		OutcomeTier.PARTIAL:
			eff = {"trust_delta": 3}
			msg = "Odebrano %d/3 pasma w trzaskach — mamy przynajmniej część informacji (+3 Zaufania)." % channels_locked
		_:
			eff = {"trust_delta": -2}
			msg = "Tylko szum i zakłócenia — nie udało się nastroić żadnego pasma."
	complete_minigame(tier, score, msg, eff, {}, ["Nasłuch UKF Unitra"])


func _draw_radio() -> void:
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("1f1c19"))
	# Drewniana obudowa odbiornika Unitra
	_canvas.draw_rect(Rect2(36, 42, 568, 178), Color("4e3422"))
	_canvas.draw_rect(Rect2(44, 50, 552, 162), Color("1b1d1c"))
	_canvas.draw_rect(Rect2(44, 50, 552, 162), Palette.AMBER_LAMP, false, 1.5)

	PixelArt.draw_text(_canvas, 56.0, 66.0, "UNITRA DIORA · SKALA UKF (87.5 – 108.0 MHz)", 8, Palette.AMBER_LAMP)
	PixelArt.draw_text(_canvas, 408.0, 66.0, "Czas: %ds · Pasma: %d/3" % [ceili(time_left), channels_locked], 7, Palette.CREAM)
	PixelArt.draw_text(_canvas, 56.0, 84.0, String(CHANNELS[mini(channel_idx, 2)]["name"]), 7, Color("d8cfb5"))

	# Podświetlana szyba skali analogowej
	var dial := Rect2(64, 96, 444, 54)
	_canvas.draw_rect(dial, Color("292316"))
	_canvas.draw_rect(dial, Color("c49b42"), false, 1.5)
	for f in range(88, 109, 2):
		var tx := dial.position.x + ((float(f) - 87.5) / 20.5) * dial.size.x
		_canvas.draw_line(Vector2(tx, dial.position.y + 8), Vector2(tx, dial.position.y + 32), Color("c49b42", 0.7), 1.0)
		PixelArt.draw_text_centered(_canvas, tx, dial.position.y + 46, str(f), 6, Color("e6c873"))

	# Subtelny widmowy szum i fala nośna (zdradza bliskość sygnału bez pokazywania suchej kropki!)
	var noise_amp := (1.0 - signal_quality) * 10.0 + 1.5
	var wave := PackedVector2Array()
	for i in range(44):
		var wx := dial.position.x + 4.0 + float(i) * 10.0
		var wy := dial.position.y + 22.0 + sin(_t * 16.0 + float(i) * (0.9 + noise_amp * 0.25)) * noise_amp
		wave.append(Vector2(wx, wy))
	_canvas.draw_polyline(wave, Color("7ee883") if signal_quality >= 0.78 else Color("e09c44", 0.65), 1.5)

	# Czerwona igła strojenia
	var needle_x := dial.position.x + ((current_freq - 87.5) / 20.5) * dial.size.x
	_canvas.draw_line(Vector2(needle_x, dial.position.y + 2), Vector2(needle_x, dial.position.y + dial.size.y - 2), Palette.PRL_RED, 2.0)

	# Magiczne oko odbioru po prawej
	var eye_c := Vector2(548, 124)
	_canvas.draw_circle(eye_c, 26.0, Color("101511"))
	_canvas.draw_circle(eye_c, 24.0 * signal_quality, Color(0.24, 0.90, 0.36, 0.35 + 0.6 * signal_quality))
	_canvas.draw_arc(eye_c, 26.0, 0.0, TAU, 28, Palette.AMBER_LAMP, 1.5)
	PixelArt.draw_text_centered(_canvas, eye_c.x, eye_c.y + 3.0, "%d%%" % roundi(signal_quality * 100.0), 8, Palette.CREAM)

	# Pasek stabilizacji odbioru
	var bar_r := Rect2(64, 162, 444, 14)
	_canvas.draw_rect(bar_r, Color("141617"))
	_canvas.draw_rect(Rect2(bar_r.position, Vector2(bar_r.size.x * clampf(lock_progress / 2.4, 0.0, 1.0), bar_r.size.y)), Color("5ed46a"))
	_canvas.draw_rect(bar_r, Color("7c8285"), false, 1.0)
	PixelArt.draw_text(_canvas, 64.0, 194.0, "Częstotliwość: %.2f MHz · %s" % [
		current_freq,
		"CZYSTY SYGNAŁ — TRZYMAJ!" if signal_quality >= 0.78 else ("Blisko! Doprecyzuj pokrętłem..." if signal_quality >= 0.45 else "Szum w eterze — szukaj pasma...")
	], 7, Palette.PATIENCE_HIGH if signal_quality >= 0.78 else Palette.CREAM)
