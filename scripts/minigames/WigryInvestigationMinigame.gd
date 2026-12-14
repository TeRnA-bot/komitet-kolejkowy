class_name WigryInvestigationMinigame
extends MinigameBase
## 6.4. MINIGRA – ZAGINIONY ROWER WIGRY 3 (2 etapy: Eksploracja osiedla + Tablica dowodowa z czerwonymi nitkami!).
## Etap 1: Odwiedź 4 miejsca i zbierz fizyczne karteczki z poszlakami.
## Etap 2: Na tablicy korkowej połącz 3 pasujące pary dowodów czerwonymi nitkami (Ślad <-> Zeznanie),
## żeby udowodnić co stało się z rowerem Pani Halinki!

const SITES := [
	{"id": &"cellar",    "name": "Piwnica Bloku nr 14",  "clue_id": &"paint",   "card": "Ślad błękitnego lakieru na futrynie piwnicy",   "col": 0},
	{"id": &"courtyard", "name": "Podwórko i trzepak",   "clue_id": &"bell",    "card": "Ułamany dzwonek pod trzepakiem (godz. 18:00)",  "col": 0},
	{"id": &"kiosk",     "name": "Kiosk Ruchu",          "clue_id": &"witness", "card": "Pan Stefan: „Chłopaki z Bloku 16 nieśli ramę!”", "col": 1},
	{"id": &"garages",   "name": "Garaże osiedlowe",     "clue_id": &"box4",    "card": "Boks nr 4: otwarta kłódka i klucz płaski 13",   "col": 1},
]

const EXTRA_CLUES := [
	{"clue_id": &"rival_note", "card": "Kartka rywala: „Wigry do przewiezienia skrzynek”", "col": 0},
	{"clue_id": &"kids_ball",  "card": "Dzieci przy trzepaku: „Dzwonek odpadł przy bramie!”", "col": 1},
]

## 3 poprawne pary dowodów do połączenia czerwoną nitką:
const CORRECT_PAIRS := [
	[&"paint", &"box4"],
	[&"bell", &"kids_ball"],
	[&"rival_note", &"witness"],
]

var phase: int = 0 # 0=Eksploracja, 1=Tablica dowodowa
var visited_sites: Array[StringName] = []
var collected_clues: Array[Dictionary] = []
var selected_clue_id: StringName = &""
var linked_pairs: Array = [] # Array of [StringName, StringName]
var wrong_links: int = 0
var _status_msg: String = "ETAP 1: Zbadaj 4 miejsca na osiedlu i zbierz poszlaki!"
var _canvas: Control
var _ui_container: Control
var _card_rects: Dictionary = {} # clue_id -> Rect2


func _ready() -> void:
	init_minigame(&"wigry_investigation", "Śledztwo: Zaginiony rower Wigry 3")
	_build_ui()
	build_tutorial_banner(self, "Najpierw odwiedź miejsca zwiadu i zbierz karteczki. Potem na tablicy korkowej połącz pasujące dowody czerwoną nitką (3 pary)!")


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_board)
	add_child(_canvas)

	_ui_container = Control.new()
	_ui_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_ui_container)
	_rebuild_phase_ui()


func _rebuild_phase_ui() -> void:
	for ch in _ui_container.get_children():
		_ui_container.remove_child(ch)
		ch.queue_free()
	_card_rects.clear()

	if phase == 0:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.position = Vector2(40, 82)
		grid.size = Vector2(560, 174)
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		_ui_container.add_child(grid)

		for s in SITES:
			var sid: StringName = s["id"]
			var done := visited_sites.has(sid)
			var btn := Button.new()
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.add_theme_font_size_override("font_size", 8)
			btn.disabled = done
			btn.text = ("%s\n%s" % [s["name"], ("ZBADANE ✓: " + String(s["card"])) if done else "Kliknij, aby przeszukać i popytać świadków"])
			btn.pressed.connect(func() -> void: visit_site(sid))
			grid.add_child(btn)

		var next_btn := Button.new()
		next_btn.position = Vector2(180, 304)
		next_btn.size = Vector2(280, 36)
		next_btn.add_theme_font_size_override("font_size", 8)
		next_btn.disabled = visited_sites.size() < 2
		next_btn.text = "OTWÓRZ TABLICĘ DOWODOWĄ (%d/4) →" % visited_sites.size()
		next_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
		next_btn.pressed.connect(open_evidence_board)
		_ui_container.add_child(next_btn)
	else:
		# Tablica dowodowa: lewa kolumna (ślady fizyczne) + prawa kolumna (zeznania/lokacje)
		var left_cards: Array[Dictionary] = []
		var right_cards: Array[Dictionary] = []
		for cl in collected_clues:
			if int(cl["col"]) == 0:
				left_cards.append(cl)
			else:
				right_cards.append(cl)

		for i in range(left_cards.size()):
			var cl: Dictionary = left_cards[i]
			var r := Rect2(32, 82 + i * 68, 224, 54)
			_card_rects[cl["clue_id"]] = r
			_spawn_clue_button(cl, r)
		for i in range(right_cards.size()):
			var cl: Dictionary = right_cards[i]
			var r := Rect2(384, 82 + i * 68, 224, 54)
			_card_rects[cl["clue_id"]] = r
			_spawn_clue_button(cl, r)

		var finish_btn := Button.new()
		finish_btn.position = Vector2(180, 308)
		finish_btn.size = Vector2(280, 34)
		finish_btn.add_theme_font_size_override("font_size", 8)
		finish_btn.text = "ZAMKNIJ ŚLEDZTWO I WYDAJ WERDYKT (%d/3 par) →" % linked_pairs.size()
		finish_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
		finish_btn.pressed.connect(conclude_investigation)
		_ui_container.add_child(finish_btn)
	_canvas.queue_redraw()


func _spawn_clue_button(cl: Dictionary, r: Rect2) -> void:
	var cid: StringName = cl["clue_id"]
	var btn := Button.new()
	btn.position = r.position
	btn.size = r.size
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.add_theme_font_size_override("font_size", 7)
	var is_sel := (selected_clue_id == cid)
	btn.text = ("► " if is_sel else "• ") + String(cl["card"])
	if is_sel:
		btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Color("5e4a22"), Palette.AMBER_LAMP))
	btn.pressed.connect(func() -> void: click_clue(cid))
	_ui_container.add_child(btn)


func visit_site(site_id: StringName) -> bool:
	if finished or visited_sites.has(site_id):
		return false
	for s in SITES:
		if s["id"] == site_id:
			visited_sites.append(site_id)
			collected_clues.append({"clue_id": s["clue_id"], "card": s["card"], "col": s["col"]})
			_status_msg = "Zebrano poszlakę (%s): %s" % [s["name"], s["card"]]
			if AudioManager != null: AudioManager.play_click()
			# Bonus Dzieciaka lub po odwiedzeniu 3 miejsc: dodatkowe 2 karteczki uzupełniające 3 pary!
			if visited_sites.size() == 3 or (has_member(&"kid") and visited_sites.size() == 2):
				for ex in EXTRA_CLUES:
					var already := false
					for c in collected_clues:
						if c["clue_id"] == ex["clue_id"]:
							already = true
					if not already:
						collected_clues.append(ex.duplicate())
			_rebuild_phase_ui()
			return true
	return false


func open_evidence_board() -> void:
	if finished or visited_sites.size() < 2:
		return
	for ex in EXTRA_CLUES:
		var already := false
		for c in collected_clues:
			if c["clue_id"] == ex["clue_id"]:
				already = true
		if not already:
			collected_clues.append(ex.duplicate())
	phase = 1
	_status_msg = "ETAP 2: Kliknij poszlakę z LEWEJ i pasujący dowód z PRAWEJ, aby połączyć je czerwoną nitką!"
	if AudioManager != null: AudioManager.play_stamp()
	_rebuild_phase_ui()


func click_clue(cid: StringName) -> bool:
	if finished or phase != 1:
		return false
	if selected_clue_id == &"":
		selected_clue_id = cid
		_rebuild_phase_ui()
		return true
	if selected_clue_id == cid:
		selected_clue_id = &""
		_rebuild_phase_ui()
		return false
	var ok := link_pair(selected_clue_id, cid)
	selected_clue_id = &""
	_rebuild_phase_ui()
	return ok


func link_pair(a: StringName, b: StringName) -> bool:
	var is_correct := false
	for cp in CORRECT_PAIRS:
		if (cp[0] == a and cp[1] == b) or (cp[0] == b and cp[1] == a):
			is_correct = true
			break
	if is_correct:
		for lp in linked_pairs:
			if (lp[0] == a and lp[1] == b) or (lp[0] == b and lp[1] == a):
				return true
		linked_pairs.append([a, b])
		_status_msg = "BRAWO! Pasująca nitka dowodowa (%d/3)!" % linked_pairs.size()
		if AudioManager != null: AudioManager.play_stamp()
		_rebuild_phase_ui()
		return true
	else:
		wrong_links += 1
		_status_msg = "Te dwa tropy nie pasują do siebie! Przyjrzyj się miejscom i zeznaniom."
		if AudioManager != null: AudioManager.play_click()
		return false


func conclude_investigation() -> void:
	if finished: return
	var matched := linked_pairs.size()
	var tier := OutcomeTier.FAIL
	if matched >= 3 and wrong_links == 0:
		tier = OutcomeTier.PERFECT
	elif matched >= 3:
		tier = OutcomeTier.SUCCESS
	elif matched >= 2:
		tier = OutcomeTier.PARTIAL
	var score := matched * 30 + visited_sites.size() * 4 - wrong_links * 8
	var skills: Array[String] = []
	if has_member(&"kid"): skills.append("Dzieciak (szybkie tropy)")
	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"trust_delta": 14, "rival_delta": -8, "set_flag": &"wigry_found", "npc_affinity": {&"halinka": 16, &"stefan": 6}}
			msg = "Mistrzowska dedukcja (3/3 czerwone nitki bez błędu)! Składak Wigry 3 wraca cały do Pani Halinki, a Blok nr 16 przeprasza!"
		OutcomeTier.SUCCESS:
			eff = {"trust_delta": 10, "rival_delta": -5, "set_flag": &"wigry_found", "npc_affinity": {&"halinka": 12}}
			msg = "Wszystkie 3 tropy połączone! Odzyskano rower Wigry 3 z boksu nr 4 (+10 Zaufania, relacja Halinki w górę)."
		OutcomeTier.PARTIAL:
			eff = {"parts_delta": 2, "trust_delta": 3, "set_flag": &"wigry_parts_only", "npc_affinity": {&"halinka": 2}}
			msg = "Odnaleziono część roweru i zapasowe podzespoły (%d/3 par), ale sprawca zdążył przestawić składak (+2 Części)." % matched
		_:
			eff = {"trust_delta": -6, "npc_affinity": {&"halinka": -10}}
			msg = "Błędna dedukcja (%d/3 par) — Pani Halinka zawiedziona, a sprawa składaka pozostaje nierozwiązana." % matched
	complete_minigame(tier, maxi(0, score), msg, eff, {}, skills)


func _process(delta: float) -> void:
	if not finished:
		elapsed_time += delta


func _draw_board() -> void:
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("28211b"))
	# Tablica korkowa w siedzibie Komitetu
	_canvas.draw_rect(Rect2(16, 40, 608, 256), Color("5c442f") if phase == 1 else Color("2a2c2d"))
	_canvas.draw_rect(Rect2(16, 40, 608, 256), Color("362619"), false, 3.0)
	_canvas.draw_rect(Rect2(16, 10, 608, 22), Color("181a1b"))
	_canvas.draw_rect(Rect2(16, 10, 608, 22), Palette.UI_BORDER_LIGHT, false, 1.0)
	PixelArt.draw_text(_canvas, 24.0, 24.0, "ŚLEDZTWO: ZAGINIONY ROWER WIGRY 3 · %s" % ("ETAP 1: ZWIAD" if phase == 0 else "ETAP 2: TABLICA DOWODOWA"), 8, Palette.AMBER_LAMP)

	# Czerwone nitki detektywistyczne między połączonymi karteczkami!
	if phase == 1:
		for lp in linked_pairs:
			if _card_rects.has(lp[0]) and _card_rects.has(lp[1]):
				var ra: Rect2 = _card_rects[lp[0]]
				var rb: Rect2 = _card_rects[lp[1]]
				var pa := Vector2(ra.position.x + ra.size.x, ra.position.y + ra.size.y * 0.5)
				var pb := Vector2(rb.position.x, rb.position.y + rb.size.y * 0.5)
				_canvas.draw_line(pa, pb, Color("d9322c"), 2.5)
				_canvas.draw_circle(pa, 4.0, Color("f04d43"))
				_canvas.draw_circle(pb, 4.0, Color("f04d43"))

	PixelArt.draw_text_centered(_canvas, 320.0, 286.0, _status_msg, 7, Palette.CREAM)
