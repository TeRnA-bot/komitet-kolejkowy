class_name MeetingSeatingMinigame
extends MinigameBase
## 6.7. MINIGRA – ZEBRANIE MIESZKAŃCÓW (łamigłówka rozsadzenia 6 osób wokół stołu Komitetu!).
## 6 krzeseł wokół stołu (cykliczne sąsiedztwo 0-1-2-3-4-5-0; szczyty stołu to 0 i 3).
## Gracz zamienia miejsca mieszkańców tak, by spełnić wszystkie 5 reguł sympatii i antypatii!

const GUESTS := [
	{"id": &"kazimierz", "name": "Dozorca Kazimierz"},
	{"id": &"halinka",   "name": "Pani Halinka"},
	{"id": &"jadwiga",   "name": "Pani Jadwiga"},
	{"id": &"stefan",    "name": "Pan Stefan"},
	{"id": &"zdzislaw",  "name": "Pan Zdzisław"},
	{"id": &"sasiad",    "name": "Sąsiad zza ściany"},
]

const SEAT_POS := [
	Vector2(215, 92),  # 0: Szczyt górny
	Vector2(342, 134), # 1: Prawa góra
	Vector2(342, 204), # 2: Prawy dół
	Vector2(215, 246), # 3: Szczyt dolny
	Vector2(88, 204),  # 4: Lewy dół
	Vector2(88, 134),  # 5: Lewa góra
]

# Startowe (celowo konfliktowe!) rozsadzenie, które gracz rozwiązuje:
var seats: Array[StringName] = [&"zdzislaw", &"stefan", &"kazimierz", &"sasiad", &"halinka", &"jadwiga"]
var selected_seat: int = -1
var moves_used: int = 0
var _canvas: Control
var _seat_btns: Array[Button] = []
var _rules_lbl: Label


func _ready() -> void:
	init_minigame(&"meeting_seating", "Zebranie mieszkańców przy stole")
	_build_ui()
	build_tutorial_banner(self, "Kliknij dwa krzesła, aby zamienić mieszkańców miejscami. Spełnij wszystkie 5 reguł sympatii/antypatii po prawej, zanim otworzysz zebranie!", 270.0)


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_table)
	add_child(_canvas)

	_seat_btns.clear()
	for i in range(6):
		var b := Button.new()
		b.position = SEAT_POS[i] - Vector2(56, 15)
		b.size = Vector2(112, 30)
		b.add_theme_font_size_override("font_size", 7)
		var idx := i
		b.pressed.connect(func() -> void: click_seat(idx))
		add_child(b)
		_seat_btns.append(b)

	var rpanel := PanelContainer.new()
	rpanel.position = Vector2(416, 56)
	rpanel.size = Vector2(210, 236)
	rpanel.add_theme_stylebox_override("panel", ThemeBuilder.make_paper_card())
	add_child(rpanel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 4)
	rpanel.add_child(rv)

	var rh := Label.new()
	rh.add_theme_font_size_override("font_size", 8)
	rh.add_theme_color_override("font_color", Palette.INK_TEXT)
	rh.text = "REGUŁY ROZSADZENIA:"
	rv.add_child(rh)

	_rules_lbl = Label.new()
	_rules_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rules_lbl.add_theme_font_size_override("font_size", 7)
	_rules_lbl.add_theme_color_override("font_color", Palette.INK_TEXT)
	rv.add_child(_rules_lbl)

	var start_btn := Button.new()
	start_btn.position = Vector2(140, 310)
	start_btn.size = Vector2(360, 34)
	start_btn.add_theme_font_size_override("font_size", 8)
	start_btn.text = "OTWÓRZ ZEBRANIE KOMITETU →"
	start_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	start_btn.pressed.connect(submit_seating)
	add_child(start_btn)

	_refresh_seats()


func _guest_name(gid: StringName) -> String:
	for g in GUESTS:
		if g["id"] == gid:
			return String(g["name"])
	return String(gid)


func _are_adjacent(a: StringName, b: StringName) -> bool:
	var ia := seats.find(a)
	var ib := seats.find(b)
	if ia < 0 or ib < 0: return false
	var d := absi(ia - ib)
	return d == 1 or d == 5


func evaluate_rules() -> Array[Dictionary]:
	var ik := seats.find(&"kazimierz")
	return [
		{"text": "1. Dozorca Kazimierz u szczytu stołu (krzesło 1 lub 4)", "ok": ik == 0 or ik == 3},
		{"text": "2. Halinka siedzi OBOK Pani Jadwigi (uspokaja ją)",       "ok": _are_adjacent(&"halinka", &"jadwiga")},
		{"text": "3. Pan Zdzisław NIE siedzi obok Pana Stefana",            "ok": not _are_adjacent(&"zdzislaw", &"stefan")},
		{"text": "4. Sąsiad zza ściany NIE siedzi obok Zdzisława",          "ok": not _are_adjacent(&"sasiad", &"zdzislaw")},
		{"text": "5. Pan Stefan siedzi OBOK Pani Halinki (dobra rozmowa)",  "ok": _are_adjacent(&"stefan", &"halinka")},
	]


func click_seat(idx: int) -> void:
	if finished: return
	if selected_seat < 0:
		selected_seat = idx
	elif selected_seat == idx:
		selected_seat = -1
	else:
		swap_seats(selected_seat, idx)
		selected_seat = -1
	_refresh_seats()


func swap_seats(a: int, b: int) -> void:
	var tmp := seats[a]
	seats[a] = seats[b]
	seats[b] = tmp
	moves_used += 1
	if AudioManager != null: AudioManager.play_click()
	_refresh_seats()


func _refresh_seats() -> void:
	for i in range(6):
		var prefix := "[%d] " % (i + 1)
		_seat_btns[i].text = ("%s%s%s" % ["► " if selected_seat == i else "", prefix, _guest_name(seats[i])])
	var rules := evaluate_rules()
	var lines: PackedStringArray = []
	for r in rules:
		lines.append(("%s %s" % ["[✓]" if bool(r["ok"]) else "[✗]", String(r["text"])]))
	_rules_lbl.text = "\n\n".join(lines)
	_canvas.queue_redraw()


func submit_seating() -> void:
	if finished: return
	var rules := evaluate_rules()
	var ok_cnt := 0
	for r in rules:
		if bool(r["ok"]): ok_cnt += 1
	var tier := OutcomeTier.FAIL
	if ok_cnt == 5 and moves_used <= 6:
		tier = OutcomeTier.PERFECT
	elif ok_cnt == 5:
		tier = OutcomeTier.SUCCESS
	elif ok_cnt >= 3:
		tier = OutcomeTier.PARTIAL
	var score := ok_cnt * 20 - maxi(0, moves_used - 5) * 3
	var skills: Array[String] = []
	if has_member(&"grandma"): skills.append("Babcia (dyplomacja)")
	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"trust_delta": 14, "rival_delta": -6, "set_flag": &"meeting_success"}
			msg = "Wzorowe zebranie (5/5 reguł w %d ruchach)! Uchwalono harmonogram przygotowań do zimy (+14 Zaufania, -6 wpływów Bloku 16)." % moves_used
		OutcomeTier.SUCCESS:
			eff = {"trust_delta": 10, "rival_delta": -4, "set_flag": &"meeting_success"}
			msg = "Wszystkie 5 reguł spełnione! Zebranie przebiegło kulturalnie bez ani jednej kłótni (+10 Zaufania)."
		OutcomeTier.PARTIAL:
			eff = {"trust_delta": 4}
			msg = "Zebranie z drobnymi zgrzytami (%d/5 reguł) — ustalono termin kolejnego zebrania (+4 Zaufania)." % ok_cnt
		_:
			eff = {"trust_delta": -7, "rival_delta": 5}
			msg = "Kłótnia przy stole (%d/5 reguł)! Pan Zdzisław wyszedł, trzaskając drzwiami (-7 Zaufania)." % ok_cnt
	complete_minigame(tier, maxi(0, score), msg, eff, {}, skills)


func _process(delta: float) -> void:
	if not finished:
		elapsed_time += delta


func _draw_table() -> void:
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("242220"))
	_canvas.draw_rect(Rect2(16, 10, 608, 22), Color("181a1b"))
	_canvas.draw_rect(Rect2(16, 10, 608, 22), Palette.UI_BORDER_LIGHT, false, 1.0)
	PixelArt.draw_text(_canvas, 24.0, 24.0, "SIEDZIBA KOMITETU · ZEBRANIE MIESZKAŃCÓW (Ruchy: %d)" % moves_used, 8, Palette.AMBER_LAMP)

	# Stół konferencyjny w piwnicy z ceratą
	_canvas.draw_rect(Rect2(148, 122, 134, 94), Color("5e432c"))
	_canvas.draw_rect(Rect2(154, 128, 122, 82), Color("365242")) # zielone sukno / cerata
	_canvas.draw_rect(Rect2(148, 122, 134, 94), Palette.AMBER_LAMP, false, 1.5)
	PixelArt.draw_text_centered(_canvas, 215.0, 166.0, "STÓŁ", 7, Palette.CREAM)
	PixelArt.draw_text_centered(_canvas, 215.0, 178.0, "KOMITETU", 7, Palette.CREAM)

	# Linie relacji sąsiedztwa wokół stołu
	for i in range(6):
		var j := (i + 1) % 6
		var a := seats[i]
		var b := seats[j]
		var col := Color("767b7e", 0.45)
		if (a == &"zdzislaw" and b == &"stefan") or (a == &"stefan" and b == &"zdzislaw") or (a == &"sasiad" and b == &"zdzislaw") or (a == &"zdzislaw" and b == &"sasiad"):
			col = Color("e04c44", 0.9)
		elif (a == &"halinka" and b == &"jadwiga") or (a == &"jadwiga" and b == &"halinka") or (a == &"stefan" and b == &"halinka") or (a == &"halinka" and b == &"stefan"):
			col = Color("5fd96b", 0.9)
		_canvas.draw_line(SEAT_POS[i], SEAT_POS[j], col, 2.0)
