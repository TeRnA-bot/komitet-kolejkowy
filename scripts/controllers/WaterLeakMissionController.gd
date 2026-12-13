class_name WaterLeakMissionController
extends Control
## NOWA MINIGRA v0.4 – „Woda w piwnicy” (Dzień 2 kampanii „Zima idzie”).
## Animowana piwnica Bloku nr 14 z pękniętą rurą, rosnącą kałużą, moknącymi kartonami
## i sąsiadami wynoszącymi zapasy. Gracz ratuje kartony, wylewa wiadro, odnajduje
## właściwy zawór główny i zakłada opaskę uszczelniającą zanim woda zaleje piwnicę.

@onready var flood_lbl: Label = $TopBar/HBox/FloodLbl
@onready var flood_bar: SegmentedBar = $TopBar/HBox/FloodBar
@onready var mat_lbl: Label = $TopBar/HBox/MatLbl
@onready var back_btn: Button = $TopBar/HBox/BackBtn

@onready var leak_canvas: Control = $MainArea/LeftCol/VisualPanel/LeakCanvas
@onready var hint_lbl: Label = $MainArea/LeftCol/LogPanel/VBox/HintLbl
@onready var log_lbl: RichTextLabel = $MainArea/LeftCol/LogPanel/VBox/LogLbl

@onready var leader_portrait: TextureRect = $MainArea/RightCol/CrewPanel/VBox/Row/Portrait
@onready var leader_lbl: Label = $MainArea/RightCol/CrewPanel/VBox/Row/Info/LeaderLbl
@onready var bonus_lbl: Label = $MainArea/RightCol/CrewPanel/VBox/Row/Info/BonusLbl
@onready var leader_btns: HBoxContainer = $MainArea/RightCol/CrewPanel/VBox/LeaderBtns

@onready var move_boxes_btn: Button = $MainArea/RightCol/ActionsPanel/VBox/MoveBoxesBtn
@onready var bucket_btn: Button = $MainArea/RightCol/ActionsPanel/VBox/BucketBtn
@onready var valve_a_btn: Button = $MainArea/RightCol/ActionsPanel/VBox/ValvesRow/ValveABtn
@onready var valve_b_btn: Button = $MainArea/RightCol/ActionsPanel/VBox/ValvesRow/ValveBBtn
@onready var valve_c_btn: Button = $MainArea/RightCol/ActionsPanel/VBox/ValvesRow/ValveCBtn
@onready var seal_btn: Button = $MainArea/RightCol/ActionsPanel/VBox/SealBtn
@onready var status_lbl: Label = $MainArea/RightCol/ActionsPanel/VBox/StatusLbl

@onready var result_overlay: ColorRect = $ResultOverlay
@onready var result_title: Label = $ResultOverlay/Center/Panel/VBox/Title
@onready var result_body: Label = $ResultOverlay/Center/Panel/VBox/Body
@onready var result_btn: Button = $ResultOverlay/Center/Panel/VBox/ReturnBtn

var leader_id: StringName = &"uncle"
var flood_level: float = 18.0
var boxes_saved: int = 0
var boxes_total: int = 3
var boxes_ruined: int = 0
var bucket_timer: float = 0.0
var bucket_cooldown: float = 0.0
var correct_valve: int = 1  # 0=A, 1=B, 2=C
var valve_closed: bool = false
var pipe_sealed: bool = false
var started_work: bool = false
var finished: bool = false
var _anim_t: float = 0.0
var _carry_anim: float = 0.0
var _log_lines: Array[String] = []
var _leader_buttons: Dictionary = {}
var _valve_buttons: Array[Button] = []


func _ready() -> void:
	if not GameState.campaign_mode:
		GameState.start_new_campaign()
	var m := GameState.missions.active_mission
	if m != null:
		var assigned := GameState.missions.get_assigned(m.id)
		if not assigned.is_empty():
			leader_id = assigned[0]
			if assigned.has(&"uncle"):
				leader_id = &"uncle"
	correct_valve = (GameState.campaign.day_number + 1) % 3  # Powtarzalne dla testów, ale nie zawsze ten sam

	_valve_buttons = [valve_a_btn, valve_b_btn, valve_c_btn]
	ThemeBuilder.style_primary_action_button(result_btn)
	ThemeBuilder.style_primary_action_button(seal_btn)
	back_btn.pressed.connect(_on_back_pressed)
	move_boxes_btn.pressed.connect(_on_move_boxes)
	bucket_btn.pressed.connect(_on_bucket)
	valve_a_btn.pressed.connect(_on_valve_pressed.bind(0))
	valve_b_btn.pressed.connect(_on_valve_pressed.bind(1))
	valve_c_btn.pressed.connect(_on_valve_pressed.bind(2))
	seal_btn.pressed.connect(_on_seal_pipe)
	result_btn.pressed.connect(func() -> void: GameManager.go_to_neighborhood_hub())
	leak_canvas.draw.connect(_draw_leak_scene)
	result_overlay.visible = false

	_build_leader_buttons()
	_append_log("W piwnicy Bloku nr 14 strzelił zardzewiały kołnierz na pionie! Woda zalewa kartony!", "#78c2ea")
	if GameState.relationships.get_npc_affinity(&"kazimierz") >= 55:
		_append_log("Dozorca Pan Kazimierz krzyczy ze schodów: „Główny zawór pionu to %s!”" % _valve_letter(correct_valve), "#88d97c")
	_refresh()


func _process(delta: float) -> void:
	_anim_t += delta
	if _carry_anim > 0.0:
		_carry_anim = maxf(0.0, _carry_anim - delta * 1.4)
	if not finished:
		if bucket_timer > 0.0:
			bucket_timer = maxf(0.0, bucket_timer - delta)
		if bucket_cooldown > 0.0:
			bucket_cooldown = maxf(0.0, bucket_cooldown - delta)
		if not valve_closed:
			var rate := 1.15 if bucket_timer > 0.0 else 2.75
			if not started_work:
				rate *= 0.45  # Łagodny start, dopóki gracz czyta ekran
			flood_level = minf(100.0, flood_level + rate * delta)
			# Jeśli poziom przekroczy 72% i na podłodze wciąż stoją kartony, jeden moknie
			if flood_level >= 72.0 and (boxes_saved + boxes_ruined) < boxes_total:
				boxes_ruined += 1
				_append_log("Woda zalała karton na posadzce! Szybko wynieś resztę na półki!", "#e06258")
			if flood_level >= 100.0:
				_finish_mission(false)
		_refresh_live_bars()
	leak_canvas.queue_redraw()


func _build_leader_buttons() -> void:
	for ch in leader_btns.get_children():
		leader_btns.remove_child(ch)
		ch.queue_free()
	_leader_buttons.clear()
	for mem in GameState.members:
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 7)
		b.text = mem.short_name
		b.pressed.connect(func() -> void:
			if not started_work and not finished:
				leader_id = mem.id
				AudioManager.play_click()
				_refresh()
		)
		leader_btns.add_child(b)
		_leader_buttons[mem.id] = b


func _on_move_boxes() -> void:
	if finished:
		return
	started_work = true
	if (boxes_saved + boxes_ruined) >= boxes_total:
		return
	var step := 2 if leader_id == &"neighbor" else 1
	var left := boxes_total - boxes_saved - boxes_ruined
	var moved := mini(step, left)
	boxes_saved += moved
	_carry_anim = 1.0
	AudioManager.play_click()
	_append_log("Sąsiedzi wynieśli %d karton(y) zapasów na górne półki (%d/%d bezpiecznych)!" % [moved, boxes_saved, boxes_total], "#88d97c")
	_refresh()


func _on_bucket() -> void:
	if finished or bucket_cooldown > 0.0:
		return
	started_work = true
	var drop := 22.0 if leader_id == &"kid" else 16.0
	flood_level = maxf(6.0, flood_level - drop)
	bucket_timer = 7.5
	bucket_cooldown = 1.8 if leader_id == &"kid" else 2.8
	AudioManager.play_click()
	_append_log("Podstawiono metalowe wiadro i wylano wodę (-%d%% zalania, spowolniono przybór!)." % int(drop), "#78c2ea")
	_refresh()


func _on_valve_pressed(idx: int) -> void:
	if finished or valve_closed:
		return
	started_work = true
	AudioManager.play_click()
	if idx == correct_valve:
		valve_closed = true
		_append_log("✓ Zawór %s zakręcony! Strumień wody z pionu ustał — można założyć opaskę!" % _valve_letter(idx), "#63b849")
	else:
		flood_level = minf(98.0, flood_level + 8.5)
		_append_log("Zawór %s to nie ten pion! Ciśnienie podbiło wyciek (+9%% zalania)!" % _valve_letter(idx), "#e06258")
	_refresh()


func _get_material_cost() -> int:
	if leader_id == &"neighbor" or (leader_id == &"uncle" and GameState.progression.get_level(&"uncle") >= 2):
		return 0
	return 1


func _on_seal_pipe() -> void:
	if finished:
		return
	started_work = true
	if not valve_closed:
		_append_log("Najpierw zakręć właściwy zawór dopływu (A/B/C) — ciśnienie zrywa opaskę!", "#e8ca4a")
		return
	var cost := _get_material_cost()
	if cost > 0 and GameState.resources.get_amount("materials") < cost:
		_append_log("Brak Materiałów na opaskę — przełącz lub wykorzystaj prowizoryczny klin Sąsiada!", "#e8ca4a")
		# Nie blokuj gracza na twardo: pozwól prowizorycznie uszczelnić z mniejszą premią
		pipe_sealed = true
		_append_log("Zastosowano prowizoryczną łatawkę z dętki rowerowej — wyciek zatamowany!", "#e8ca4a")
		_finish_mission(true, true)
		return
	if cost > 0:
		GameState.resources.add("materials", -cost)
	pipe_sealed = true
	_append_log("✓ Opaska uszczelniająca dociśnięta śrubą! Pion w piwnicy Bloku nr 14 jest szczelny!", "#63b849")
	_finish_mission(true, false)


func _finish_mission(victory: bool, makeshift: bool = false) -> void:
	if finished:
		return
	finished = true
	var summary := ""
	var details := {
		"boxes_saved": boxes_saved,
		"boxes_ruined": boxes_ruined,
		"flood_level": roundi(flood_level),
	}
	if victory:
		var b_bonus := 16 if not makeshift else 10
		if boxes_saved == boxes_total:
			b_bonus += 4
			GameState.resources.add("materials", 1)
			summary = "Wyciek w piwnicy zatamowany i wszystkie 3 kartony zapasów uratowane (+1 Materiał)!"
		else:
			summary = "Wyciek w piwnicy opanowany! Uratowano %d/%d kartonów zapasów." % [boxes_saved, boxes_total]
		details["building_delta"] = b_bonus
		details["trust_delta"] = 14 + boxes_saved
		details["rival_delta"] = -5
	else:
		summary = "Piwnica została zalana! Wilgoć zniszczyła zapasy i osłabiła instalację Bloku nr 14."
		details["building_delta"] = -14
		details["trust_delta"] = -10
		details["rival_delta"] = 7
		if GameState.resources.get_amount("materials") > 0:
			GameState.resources.add("materials", -1)

	var res := GameState.complete_active_mission(victory, summary, details)
	AudioManager.play_stamp()
	result_overlay.visible = true
	result_title.text = "WYCIEK OPANOWANY!" if victory else "PIWNICA ZALANA!"
	result_title.add_theme_color_override("font_color", Palette.PATIENCE_HIGH if victory else Palette.PATIENCE_LOW)
	result_body.text = "%s\n\nStan Techniczny Budynku: %+d (obecnie %d/100)\nZaufanie mieszkańców: %+d (obecnie %d/100)\nOcalone kartony: %d / %d" % [
		summary,
		int(res.get("building_delta", 0)),
		GameState.building_condition,
		int(res.get("trust_delta", 0)),
		GameState.relationships.resident_trust,
		boxes_saved,
		boxes_total,
	]


func _on_back_pressed() -> void:
	if started_work and not finished:
		_finish_mission(false)
		return
	GameState.missions.active_mission = null
	GameManager.go_to_neighborhood_hub()


func _valve_letter(idx: int) -> String:
	return ["A", "B", "C"][clampi(idx, 0, 2)]


func _append_log(msg: String, hex_col: String) -> void:
	_log_lines.append("[color=%s]• %s[/color]" % [hex_col, msg])
	if _log_lines.size() > 12:
		_log_lines.pop_front()
	log_lbl.text = "\n".join(_log_lines)


func _refresh_live_bars() -> void:
	flood_lbl.text = "Zalanie: %d%%" % roundi(flood_level)
	flood_bar.ratio = flood_level / 100.0
	flood_bar.fill_color = Palette.PATIENCE_LOW if flood_level >= 70.0 else (Palette.PATIENCE_MID if flood_level >= 40.0 else Color(0.32, 0.66, 0.86))
	bucket_btn.disabled = finished or bucket_cooldown > 0.0
	if bucket_cooldown > 0.0:
		bucket_btn.text = "2. Wylewanie wiadra (%.1fs)..." % bucket_cooldown
	else:
		var drop := 22 if leader_id == &"kid" else 16
		bucket_btn.text = "2. Podstaw wiadro i wylej wodę (-%d%% zalania)" % drop


func _refresh() -> void:
	_refresh_live_bars()
	mat_lbl.text = "Materiały: %d" % GameState.resources.materials
	back_btn.text = "Przerwij" if started_work else "Wróć"

	var mem := GameState.get_member(leader_id)
	if mem != null:
		leader_portrait.texture = load(mem.portrait_path) as Texture2D
		leader_lbl.text = "Dowódca ekipy: %s" % mem.display_name
		match leader_id:
			&"uncle":
				bonus_lbl.text = "Zna schemat instalacji: właściwy zawór to %s!" % _valve_letter(correct_valve)
			&"neighbor":
				bonus_lbl.text = "Nosi po 2 kartony naraz i zakłada opaskę bez kosztu materiałów!"
			&"kid":
				bonus_lbl.text = "Błyskawicznie wylewa wiadra (-22% zalania, krótszy czas odnowy)."
			_:
				bonus_lbl.text = "Standardowe tempo prac w piwnicy (koszt opaski: %d Materiał)." % _get_material_cost()

	for mid in _leader_buttons:
		var b: Button = _leader_buttons[mid]
		b.disabled = started_work or finished
		b.add_theme_color_override("font_color", Palette.NEON_YELLOW if mid == leader_id else Palette.CREAM)

	var left := boxes_total - boxes_saved - boxes_ruined
	move_boxes_btn.disabled = finished or left <= 0
	move_boxes_btn.text = "1. Przenieś kartony na półkę (ocalono %d/%d)" % [boxes_saved, boxes_total]

	for i in range(3):
		var vb: Button = _valve_buttons[i]
		vb.disabled = finished or valve_closed
		var mark := ""
		if leader_id == &"uncle" and i == correct_valve:
			mark = " ★"
		if valve_closed and i == correct_valve:
			vb.text = "Zawór %s ✓" % _valve_letter(i)
			vb.add_theme_color_override("font_color", Palette.PATIENCE_HIGH)
		else:
			vb.text = "Zawór %s%s" % [_valve_letter(i), mark]
			vb.add_theme_color_override("font_color", Palette.NEON_YELLOW if mark != "" else Palette.CREAM)

	seal_btn.disabled = finished or not valve_closed
	if valve_closed:
		seal_btn.text = "4. Załóż opaskę uszczelniającą (koszt: %d Mat.)" % _get_material_cost()
		status_lbl.text = "Dopływ odcięty! Załóż opaskę, aby zakończyć naprawę pionu."
	else:
		seal_btn.text = "4. Załóż opaskę (najpierw zakręć właściwy zawór!)"
		status_lbl.text = "Woda kapie z pionu — wylewaj wiadro, ratuj kartony i odetnij zawór!"


func _draw_leak_scene() -> void:
	var r := leak_canvas.get_rect()
	var w := r.size.x
	var h := r.size.y
	if w < 10 or h < 10:
		return

	# Ściana ceglana / tynk piwnicy i betonowa posadzka
	leak_canvas.draw_rect(Rect2(0, 0, w, h * 0.68), Color(0.24, 0.25, 0.24, 0.88))
	leak_canvas.draw_rect(Rect2(0, h * 0.68, w, h * 0.32), Color(0.18, 0.19, 0.20, 0.94))
	leak_canvas.draw_line(Vector2(0, h * 0.68), Vector2(w, h * 0.68), Color(0.08, 0.09, 0.10), 2.0)

	# Drewniany regał z półkami na ocalone kartony (lewa strona)
	leak_canvas.draw_rect(Rect2(14, 24, 96, 94), Color(0.26, 0.18, 0.12))
	leak_canvas.draw_rect(Rect2(16, 26, 92, 90), Color(0.16, 0.12, 0.09))
	for py in [54.0, 84.0, 112.0]:
		leak_canvas.draw_rect(Rect2(14, py, 96, 4), Color(0.42, 0.30, 0.19))

	# Ocalone kartony na górnej półce (suche!)
	for i in range(boxes_saved):
		var bx := 20.0 + float(i) * 28.0
		leak_canvas.draw_rect(Rect2(bx, 32, 22, 20), Color(0.68, 0.54, 0.34))
		leak_canvas.draw_rect(Rect2(bx, 32, 22, 20), Color(0.28, 0.20, 0.12), false, 1.0)
		leak_canvas.draw_line(Vector2(bx, 41), Vector2(bx + 22, 41), Color(0.45, 0.34, 0.20), 1.0)

	# Pion wodociągowy i 3 zawory (środek-prawo)
	var pipe_x := w * 0.60
	leak_canvas.draw_rect(Rect2(pipe_x - 8, 0, 16, h * 0.72), Color(0.36, 0.40, 0.43))
	leak_canvas.draw_rect(Rect2(pipe_x - 6, 0, 4, h * 0.72), Color(0.52, 0.57, 0.60))
	# Kołnierz pęknięcia
	var crack_y := h * 0.36
	leak_canvas.draw_rect(Rect2(pipe_x - 11, crack_y - 4, 22, 10), Color(0.48, 0.25, 0.18) if not pipe_sealed else Color(0.24, 0.56, 0.30))

	# 3 zawory (A, B, C) na gałęzi rur
	var v_colors := [Color(0.75, 0.28, 0.24), Color(0.28, 0.52, 0.76), Color(0.80, 0.68, 0.24)]
	for i in range(3):
		var vx := w * 0.75 + float(i) * 24.0
		var vy := h * 0.28
		leak_canvas.draw_line(Vector2(pipe_x + 8, vy), Vector2(vx, vy), Color(0.38, 0.42, 0.45), 4.0)
		var ring_col: Color = v_colors[i]
		if valve_closed and i == correct_valve:
			ring_col = Color(0.42, 0.80, 0.44)
		leak_canvas.draw_circle(Vector2(vx, vy), 8.0, ring_col)
		leak_canvas.draw_circle(Vector2(vx, vy), 4.0, Color(0.14, 0.15, 0.16))

	# Rosnąca kałuża na podłodze (fale + refleksy)
	var puddle_w := clampf(w * (0.18 + flood_level * 0.0082), 28.0, w - 8.0)
	var puddle_h := clampf(10.0 + flood_level * 0.34, 10.0, h * 0.30)
	var px := clampf(pipe_x - puddle_w * 0.55, 4.0, w - puddle_w - 4.0)
	var py_top := h - puddle_h - 4.0
	var wave := sin(_anim_t * 4.0) * 2.0
	leak_canvas.draw_rect(Rect2(px, py_top, puddle_w, puddle_h), Color(0.16, 0.44, 0.62, 0.78))
	leak_canvas.draw_rect(Rect2(px + 6 + wave, py_top + 3, maxf(10.0, puddle_w - 18.0), 3.0), Color(0.55, 0.82, 0.96, 0.55))

	# Kapiąca woda z pękniętej uszczelki
	if not valve_closed:
		for d in range(6):
			var phase := fmod(_anim_t * 2.6 + float(d) * 0.18, 1.0)
			var dy := crack_y + 6.0 + phase * (h * 0.70 - crack_y)
			var dx := pipe_x + sin(float(d) * 1.9) * 5.0
			leak_canvas.draw_rect(Rect2(dx, dy, 3, 6), Color(0.48, 0.84, 0.98, 0.92))

	# Podstawione metalowe wiadro (kiedy aktywne)
	if bucket_timer > 0.0:
		leak_canvas.draw_rect(Rect2(pipe_x - 10, h * 0.64, 20, 16), Color(0.58, 0.62, 0.66))
		leak_canvas.draw_rect(Rect2(pipe_x - 8, h * 0.66, 16, 4), Color(0.32, 0.72, 0.90))

	# Moknące kartony na podłodze (które jeszcze zostały!)
	var left_boxes := boxes_total - boxes_saved - boxes_ruined
	for i in range(left_boxes):
		var bx := 118.0 + float(i) * 28.0
		var wet := flood_level >= 48.0
		var col := Color(0.42, 0.34, 0.24) if wet else Color(0.66, 0.52, 0.32)
		leak_canvas.draw_rect(Rect2(bx, h * 0.64, 22, 20), col)
		leak_canvas.draw_rect(Rect2(bx, h * 0.64, 22, 20), Color(0.20, 0.14, 0.09), false, 1.0)

	# Dwaj sąsiedzi przenoszący rzeczy w korytarzu (animacja kroku)
	var bob := sin(_anim_t * 5.5) * 1.5
	var shift := _carry_anim * 22.0
	for s in range(2):
		var sx := 32.0 + float(s) * 44.0 + (shift if s == 0 else -shift * 0.5)
		var sy := h * 0.56 + (bob if s == 0 else -bob)
		leak_canvas.draw_rect(Rect2(sx, sy + 8, 12, 18), Color(0.32, 0.38, 0.46) if s == 0 else Color(0.46, 0.36, 0.28))
		leak_canvas.draw_rect(Rect2(sx + 2, sy, 8, 8), Color(0.86, 0.72, 0.60))
		if _carry_anim > 0.1 and s == 0:
			leak_canvas.draw_rect(Rect2(sx + 6, sy + 6, 12, 10), Color(0.68, 0.54, 0.34))
