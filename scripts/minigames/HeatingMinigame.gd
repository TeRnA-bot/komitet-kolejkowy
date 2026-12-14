class_name HeatingMinigame
extends MinigameBase
## 6.3. MINIGRA – REGULACJA OGRZEWANIA (3 sprzężone wskazówki analogowe w kotłowni!).
## Gracz przez 22 s utrzymuje Temperaturę (55–78°C), Ciśnienie (40–70%) i Przepływ (45–75%)
## w zielonych przedziałach za pomocą 4 zaworów węzła cieplnego.

var temp_val: float = 64.0     # cel: 50..78
var press_val: float = 54.0    # cel: 38..70
var flow_val: float = 58.0     # cel: 44..76
var time_left: float = 22.0
var total_duration: float = 22.0
var green_time: float = 0.0
var overload_events: int = 0
var _drift_t: float = 0.0
var _status_msg: String = "Utrzymaj wszystkie 3 mierniki w zielonej strefie!"
var _canvas: Control


func _ready() -> void:
	init_minigame(&"heating_control", "Regulacja ogrzewania (Kotłownia)")
	total_duration = 20.0 + float(difficulty) * 3.0
	time_left = total_duration
	_build_ui()
	build_tutorial_banner(self, "Każdy zawór wpływa na 2 mierniki naraz! Dmuchawa grzeje (ale podnosi ciśnienie), Odpowietrznik zbija ciśnienie, Pompa podbija przepływ.")


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_panel)
	add_child(_canvas)

	var hbox := HBoxContainer.new()
	hbox.position = Vector2(26, 294)
	hbox.size = Vector2(588, 52)
	hbox.add_theme_constant_override("separation", 6)
	add_child(hbox)

	var controls := [
		["Dmuchawa +\n(+Temp, +Ciśn)", Callable(self, "act_blower")],
		["Odpowietrznik\n(-Ciśn, -Temp)", Callable(self, "act_vent")],
		["Pompa obiegu\n(+Przepł, -Temp)", Callable(self, "act_pump")],
		["Zawór powrotny\n(-Przepł, +Ciśn)", Callable(self, "act_return_valve")],
	]
	for c in controls:
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 7)
		btn.text = c[0]
		btn.pressed.connect(c[1])
		hbox.add_child(btn)


func act_blower() -> void:
	if finished: return
	temp_val = clampf(temp_val + 11.0, 0.0, 100.0)
	press_val = clampf(press_val + 7.5, 0.0, 100.0)
	_status_msg = "Dmuchawa: ogień rośnie (+Temp, +Ciśnienie)!"
	if AudioManager != null: AudioManager.play_click()


func act_vent() -> void:
	if finished: return
	press_val = clampf(press_val - 13.0, 0.0, 100.0)
	temp_val = clampf(temp_val - 5.0, 0.0, 100.0)
	_status_msg = "Pssst! Odpowietrznik spuścił parę (-Ciśnienie, -Temp)."
	if AudioManager != null: AudioManager.play_click()


func act_pump() -> void:
	if finished: return
	flow_val = clampf(flow_val + 14.0, 0.0, 100.0)
	temp_val = clampf(temp_val - 4.5, 0.0, 100.0)
	_status_msg = "Pompa podbiła obieg na wyższe piętra (+Przepływ)."
	if AudioManager != null: AudioManager.play_click()


func act_return_valve() -> void:
	if finished: return
	flow_val = clampf(flow_val - 12.0, 0.0, 100.0)
	press_val = clampf(press_val + 6.0, 0.0, 100.0)
	_status_msg = "Zawór powrotny przydławiony (-Przepływ, +Ciśnienie)."
	if AudioManager != null: AudioManager.play_click()


func is_all_green() -> bool:
	return temp_val >= 50.0 and temp_val <= 78.0 and press_val >= 38.0 and press_val <= 70.0 and flow_val >= 44.0 and flow_val <= 76.0


func _process(delta: float) -> void:
	if finished:
		return
	elapsed_time += delta
	_drift_t += delta
	time_left = maxf(0.0, time_left - delta)

	var mult := (0.78 if has_member(&"uncle") else 1.0) * (0.9 + 0.22 * float(difficulty))
	temp_val = clampf(temp_val + (-4.6 + 3.4 * sin(_drift_t * 1.1)) * mult * delta, 0.0, 100.0)
	press_val = clampf(press_val + (3.2 + 4.1 * cos(_drift_t * 0.9)) * mult * delta, 0.0, 100.0)
	flow_val = clampf(flow_val + (-3.8 + 2.8 * sin(_drift_t * 1.4 + 1.2)) * mult * delta, 0.0, 100.0)

	if is_all_green():
		green_time += delta
	if press_val >= 95.0 or temp_val <= 8.0 or flow_val <= 8.0:
		overload_events += 1
		press_val = clampf(press_val, 22.0, 82.0)
		temp_val = clampf(temp_val, 25.0, 85.0)
		flow_val = clampf(flow_val, 25.0, 85.0)
		_status_msg = "AWARYJNY ZAWÓR BEZPIECZEŃSTWA! Rury dudnią w całym Bloku 14!"

	_canvas.queue_redraw()
	if time_left <= 0.0:
		_conclude()


func _conclude() -> void:
	var ratio := green_time / maxf(1.0, total_duration)
	var score := clampi(roundi(ratio * 100.0) - overload_events * 15, 0, 100)
	var tier := OutcomeTier.FAIL
	if ratio >= 0.78 and overload_events == 0:
		tier = OutcomeTier.PERFECT
	elif ratio >= 0.56:
		tier = OutcomeTier.SUCCESS
	elif ratio >= 0.34:
		tier = OutcomeTier.PARTIAL
	var skills: Array[String] = []
	if has_member(&"uncle"):
		skills.append("Wujek (stabilny dryf pieca)")
	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"building_delta": 12, "trust_delta": 10, "set_flag": &"heating_stable"}
			msg = "Kaloryfery gorące od parteru po 4. piętro! Utrzymano parametry przez %d%% czasu (+12 Stanu, +10 Zaufania)." % roundi(ratio * 100.0)
		OutcomeTier.SUCCESS:
			eff = {"building_delta": 8, "trust_delta": 6, "set_flag": &"heating_stable"}
			msg = "Ogrzewanie wyregulowane poprawnie (%d%% w normie). Mieszkańcy chwalą Komitet (+8 Stanu, +6 Zaufania)." % roundi(ratio * 100.0)
		OutcomeTier.PARTIAL:
			eff = {"building_delta": 3, "trust_delta": 1}
			msg = "Grzejniki lekko letnie (%d%% w normie) — przeżyjemy do jutra (+3 Stanu)." % roundi(ratio * 100.0)
		_:
			eff = {"building_delta": -8, "trust_delta": -6, "set_flag": &"heating_cold"}
			msg = "Piec stracił parametry! W Bloku nr 14 wszyscy siedzą w swetrach (-8 Stanu, -6 Zaufania)."
	complete_minigame(tier, score, msg, eff, {}, skills)


func _draw_panel() -> void:
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("222425"))
	_canvas.draw_rect(Rect2(16, 10, 608, 22), Color("17191a"))
	_canvas.draw_rect(Rect2(16, 10, 608, 22), Palette.UI_BORDER_LIGHT, false, 1.0)
	PixelArt.draw_text(_canvas, 24.0, 24.0, "WĘZEŁ CIEPLNY · REGULACJA OGRZEWANIA 1984", 8, Palette.AMBER_LAMP)
	var pct := roundi((green_time / maxf(1.0, total_duration)) * 100.0)
	PixelArt.draw_text(_canvas, 390.0, 24.0, "Pozostało: %ds · W normie: %d%%" % [ceili(time_left), pct], 7, Palette.PATIENCE_HIGH if is_all_green() else Palette.CREAM)

	var gauges := [
		{"name": "TEMPERATURA (°C)", "val": temp_val, "lo": 50.0, "hi": 78.0, "x": 124.0, "col": Color("e06a3c")},
		{"name": "CIŚNIENIE (atm)",  "val": press_val, "lo": 38.0, "hi": 70.0, "x": 320.0, "col": Color("d9b24a")},
		{"name": "PRZEPŁYW (l/min)", "val": flow_val, "lo": 44.0, "hi": 76.0, "x": 516.0, "col": Color("58a8d4")},
	]
	for g in gauges:
		var cx: float = g["x"]
		var cy := 164.0
		var r := 68.0
		_canvas.draw_rect(Rect2(cx - 88, 72, 176, 180), Color("2b2e30"))
		_canvas.draw_rect(Rect2(cx - 88, 72, 176, 180), Palette.UI_BORDER_LIGHT, false, 1.5)
		PixelArt.draw_text_centered(_canvas, cx, 90.0, g["name"], 7, Palette.CREAM)
		_canvas.draw_circle(Vector2(cx, cy), r, Color("1a1c1d"))
		_canvas.draw_arc(Vector2(cx, cy), r, 0.0, TAU, 36, Color("666c6f"), 2.0)
		# Zielony łuk bezpiecznego zakresu
		var a_lo := PI * 0.75 + (float(g["lo"]) / 100.0) * (PI * 1.5)
		var a_hi := PI * 0.75 + (float(g["hi"]) / 100.0) * (PI * 1.5)
		_canvas.draw_arc(Vector2(cx, cy), r - 8.0, a_lo, a_hi, 24, Color("49b35a"), 8.0)
		# Wskazówka
		var v: float = g["val"]
		var ang := PI * 0.75 + (v / 100.0) * (PI * 1.5)
		var tip := Vector2(cx + cos(ang) * (r - 12.0), cy + sin(ang) * (r - 12.0))
		_canvas.draw_line(Vector2(cx, cy), tip, g["col"], 2.5)
		_canvas.draw_circle(Vector2(cx, cy), 5.0, Palette.CREAM)
		var in_g := v >= float(g["lo"]) and v <= float(g["hi"])
		PixelArt.draw_text_centered(_canvas, cx, 242.0, "%d%% %s" % [roundi(v), "OK" if in_g else "POZA!"], 8, Palette.PATIENCE_HIGH if in_g else Color("eb8078"))

	PixelArt.draw_text_centered(_canvas, 320.0, 276.0, _status_msg, 7, Palette.AMBER_LAMP)
