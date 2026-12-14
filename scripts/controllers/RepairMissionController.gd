class_name RepairMissionController
extends Control
## MINIGRA 2 – „Winda nie działa” (oraz wariant Dnia 2: „Awaria węzła i światła”).
## Prosta, atrakcyjna minigra logiczna wymagająca właściwej kolejności czynności,
## doboru narzędzia/części i wykorzystania specjalizacji wybranego fachowca z Komitetu.

const SCENARIOS := {
	&"elevator": {
		"title": "AWARIA WINDY W BLOKU 14",
		"subtitle": "Maszynownia na ostatnim piętrze. Wykonaj 4 kroki w bezpiecznej kolejności.",
		"steps": [
			{
				"id": &"power_off",
				"name": "Wyłącznik główny 380V",
				"tool": &"tester",
				"hint": "Zawsze zacznij od odcięcia zasilania próbnikiem!",
				"done_msg": "Zasilanie 380V bezpiecznie odłączone. Można otworzyć skrzynkę.",
			},
			{
				"id": &"fuse",
				"name": "Skrzynka bezpieczników (16A)",
				"tool": &"part",
				"hint": "Wymień przepalony topik nową częścią zamienną (po odcięciu prądu!).",
				"done_msg": "Przepalony bezpiecznik 16A wymieniony na sprawny.",
			},
			{
				"id": &"pulley",
				"name": "Koło pasowe i przekładnia",
				"tool": &"material",
				"hint": "Ustabilizuj przekładnię i nasmaruj prowadnicę materiałem warsztatowym.",
				"done_msg": "Przekładnia wyregulowana i nasmarowana – liny pracują lekko.",
			},
			{
				"id": &"startup",
				"name": "Przekaźnik rozruchowy (TEST)",
				"tool": &"switch",
				"hint": "Gdy wszystko gotowe, załącz przekaźnik rozruchowy i przetestuj windę.",
				"done_msg": "Silnik ruszył równo! Winda znów wozi mieszkańców Bloku 14!",
			},
		],
	},
	&"heating": {
		"title": "AWARIA WĘZŁA I ŚWIATŁA NA KLATCE",
		"subtitle": "Węzeł techniczny przy warsztacie. Przywróć prąd i ciepło we właściwej kolejności.",
		"steps": [
			{
				"id": &"power_off",
				"name": "Zawór główny i bezpiecznik fazy",
				"tool": &"tester",
				"hint": "Najpierw odetnij obwód i zamknij dopływ próbnikiem/kluczem.",
				"done_msg": "Obwód i zawór główny odcięte. Bezpiecznie można pracować.",
			},
			{
				"id": &"fuse",
				"name": "Stycznik oświetlenia klatki",
				"tool": &"part",
				"hint": "Wstaw sprawny stycznik z puli części zamiennych.",
				"done_msg": "Nowy stycznik zamontowany w rozdzielnicy.",
			},
			{
				"id": &"pulley",
				"name": "Uszczelka zaworu i odpowietrznik",
				"tool": &"material",
				"hint": "Uszczelnij złącze materiałem remontowym i odpowietrz pion.",
				"done_msg": "Wyciek zatamowany, powietrze zeszło z pionu grzewczego.",
			},
			{
				"id": &"startup",
				"name": "Otwarcie obiegu i test fazy",
				"tool": &"switch",
				"hint": "Otwórz zawór i przełącz bezpiecznik główny na start.",
				"done_msg": "Żarówki na klatce świecą, a kaloryfery robią się gorące!",
			},
		],
	},
}

@onready var title_lbl: Label = $TopBar/HBox/TitleLbl
@onready var attempts_lbl: Label = $TopBar/HBox/AttemptsLbl
@onready var resources_lbl: Label = $TopBar/HBox/ResourcesLbl
@onready var back_btn: Button = $TopBar/HBox/BackBtn

@onready var specialist_portrait: TextureRect = $MainArea/LeftCol/SpecPanel/VBox/SpecRow/Portrait
@onready var specialist_name_lbl: Label = $MainArea/LeftCol/SpecPanel/VBox/SpecRow/InfoCol/NameLbl
@onready var specialist_bonus_lbl: Label = $MainArea/LeftCol/SpecPanel/VBox/SpecRow/InfoCol/BonusLbl
@onready var spec_buttons_row: HBoxContainer = $MainArea/LeftCol/SpecPanel/VBox/SpecBtns
@onready var cousin_hack_btn: Button = $MainArea/LeftCol/SpecPanel/VBox/CousinHackBtn
@onready var progress_bar: SegmentedBar = $MainArea/LeftCol/StatusPanel/VBox/ProgressBar
@onready var hint_lbl: Label = $MainArea/LeftCol/StatusPanel/VBox/HintLbl
@onready var log_lbl: RichTextLabel = $MainArea/LeftCol/StatusPanel/VBox/LogLbl

@onready var panel_board: PanelContainer = $MainArea/RightCol/PanelBoard
@onready var modules_box: VBoxContainer = $MainArea/RightCol/PanelBoard/VBox/ModulesBox
@onready var tools_box: HBoxContainer = $BottomBar/HBox/ToolsBox
@onready var selected_tool_lbl: Label = $BottomBar/HBox/SelectedToolLbl

@onready var result_overlay: ColorRect = $ResultOverlay
@onready var result_title: Label = $ResultOverlay/Center/Panel/VBox/Title
@onready var result_body: Label = $ResultOverlay/Center/Panel/VBox/Body
@onready var result_btn: Button = $ResultOverlay/Center/Panel/VBox/ReturnBtn

var scenario_id: StringName = &"elevator"
var scenario: Dictionary = {}
var specialist_id: StringName = &"uncle"
var current_step: int = 0
var attempts_left: int = 3
var max_attempts: int = 3
var selected_tool: StringName = &"tester"
var finished := false
var started_work := false
var _log_lines: Array[String] = []
var _module_buttons: Array[Button] = []
var _tool_buttons: Dictionary = {}
var _spec_buttons: Dictionary = {}


func _ready() -> void:
	if not GameState.campaign_mode:
		GameState.start_new_campaign()
	var m := GameState.missions.active_mission
	if m != null:
		scenario_id = m.repair_scenario_id
		var assigned := GameState.missions.get_assigned(m.id)
		if not assigned.is_empty():
			specialist_id = assigned[0]
			if assigned.has(&"uncle"):
				specialist_id = &"uncle"
	scenario = SCENARIOS.get(scenario_id, SCENARIOS[&"elevator"])

	panel_board.add_theme_stylebox_override("panel", ThemeBuilder.make_industrial_panel())
	ThemeBuilder.style_primary_action_button(result_btn)
	back_btn.pressed.connect(_on_back_pressed)
	cousin_hack_btn.pressed.connect(_on_cousin_hack_pressed)
	result_btn.pressed.connect(_return_to_hub)
	result_overlay.visible = false

	_build_specialist_buttons()
	_build_tool_buttons()
	_build_module_buttons()
	_apply_specialist(specialist_id)
	_append_log("Wejście do maszynowni: %s" % scenario["subtitle"], "#e8ca4a")
	_refresh()


func _build_specialist_buttons() -> void:
	for ch in spec_buttons_row.get_children():
		ch.queue_free()
	_spec_buttons.clear()
	for mem in GameState.members:
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 7)
		btn.text = mem.short_name
		btn.tooltip_text = "%s – %s" % [mem.display_name, mem.mission_bonus_summary]
		btn.pressed.connect(_select_specialist.bind(mem.id))
		spec_buttons_row.add_child(btn)
		_spec_buttons[mem.id] = btn


func _build_tool_buttons() -> void:
	for ch in tools_box.get_children():
		ch.queue_free()
	_tool_buttons.clear()
	var tools := [
		{"id": &"tester", "label": "1. Próbnik / Odcięcie", "icon": "res://assets/icons/clock.png"},
		{"id": &"part", "label": "2. Część zamienna", "icon": "res://assets/icons/parts.png"},
		{"id": &"material", "label": "3. Materiał / Smar", "icon": "res://assets/icons/materials.png"},
		{"id": &"switch", "label": "4. Rozruch / Test", "icon": "res://assets/icons/star.png"},
	]
	for t in tools:
		var btn := Button.new()
		btn.add_theme_font_size_override("font_size", 8)
		btn.text = t["label"]
		btn.icon = load(t["icon"]) as Texture2D
		btn.pressed.connect(_select_tool.bind(t["id"]))
		tools_box.add_child(btn)
		_tool_buttons[t["id"]] = btn


func _build_module_buttons() -> void:
	for ch in modules_box.get_children():
		ch.queue_free()
	_module_buttons.clear()
	var steps: Array = scenario["steps"]
	# Celowo wyświetlamy moduły w układzie szafy sterowniczej (nie po kolei 1-2-3-4),
	# żeby kolejność była prawdziwą zagadką logiczną!
	var display_order := [1, 3, 0, 2]
	for step_idx in display_order:
		var st: Dictionary = steps[step_idx]
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 36)
		btn.add_theme_font_size_override("font_size", 8)
		btn.set_meta("step_idx", step_idx)
		btn.pressed.connect(_on_module_clicked.bind(step_idx))
		modules_box.add_child(btn)
		_module_buttons.append(btn)


func _select_specialist(member_id: StringName) -> void:
	if started_work or finished:
		return
	_apply_specialist(member_id)
	_refresh()


func _apply_specialist(member_id: StringName) -> void:
	specialist_id = member_id
	var weather_pen := int(GameState.weather.get_info().get("repair_extra_risk", 0)) if GameState.campaign_mode else 0
	max_attempts = 3 + GameState.get_repair_extra_attempts() - weather_pen
	if specialist_id == &"uncle":
		max_attempts += 1
		if GameState.progression.get_level(&"uncle") >= 2:
			max_attempts += 1
	max_attempts = maxi(2, max_attempts)
	attempts_left = max_attempts


func _select_tool(tool_id: StringName) -> void:
	if finished:
		return
	selected_tool = tool_id
	_refresh()


func _get_part_cost() -> int:
	var cost := 1
	if specialist_id == &"uncle":
		cost = 0
	if GameState.relationships.get_npc_affinity(&"mietek") >= 65:
		cost = 0
	cost = maxi(0, cost - GameState.get_repair_part_discount())
	return cost


func _get_material_cost() -> int:
	if specialist_id == &"neighbor":
		return 0
	if specialist_id == &"uncle" and GameState.progression.get_level(&"uncle") >= 2:
		return 0
	return 1


func _on_cousin_hack_pressed() -> void:
	if finished or specialist_id != &"cousin":
		return
	GameState.resources.add("parts", 1)
	GameState.add_suspicion(6.0, "Część spod lady do windy")
	_append_log("Kuzyn wykonał telefon do magazynu: załatwił brakującą część (+1 Część, +6 Podejrzeń).", "#e8ca4a")
	_refresh()


func _on_module_clicked(step_idx: int) -> void:
	if finished:
		return
	started_work = true
	var steps: Array = scenario["steps"]
	var target_step: Dictionary = steps[step_idx]

	if step_idx < current_step:
		_append_log("Moduł „%s” jest już sprawny." % target_step["name"], "#8f98ab")
		return

	# Sprawdź kolejność czynności!
	if step_idx != current_step:
		attempts_left -= 1
		if current_step == 0:
			_append_log("ZWARCIE! Dotknięto „%s” przed odcięciem zasilania! (-1 próba)" % target_step["name"], "#e06258")
		else:
			_append_log("Zła kolejność! Najpierw trzeba zająć się wcześniejszym etapem mechanizmu (-1 próba).", "#e06258")
		_check_fail()
		_refresh()
		return

	# Sprawdź wybrane narzędzie / część
	var needed_tool: StringName = target_step["tool"]
	if selected_tool != needed_tool:
		attempts_left -= 1
		_append_log("Niewłaściwe narzędzie do „%s”! Spróbuj innego elementu z zestawu (-1 próba)." % target_step["name"], "#e06258")
		_check_fail()
		_refresh()
		return

	# Sprawdź i pobierz zasób (jeśli wymagany)
	if needed_tool == &"part":
		var p_cost := _get_part_cost()
		if p_cost > 0:
			if GameState.resources.get_amount("parts") < p_cost:
				_append_log("Brak części zamiennych! (Kuzyn może skombinować część lub wróć po zapasy w garażach.)", "#e0a93b")
				_refresh()
				return
			GameState.resources.add("parts", -p_cost)
	elif needed_tool == &"material":
		var m_cost := _get_material_cost()
		if m_cost > 0:
			if GameState.resources.get_amount("materials") < m_cost:
				_append_log("Brak materiałów remontowych! Zbierz materiały w Punkcie napraw lub użyj Sąsiada.", "#e0a93b")
				_refresh()
				return
			GameState.resources.add("materials", -m_cost)

	# Krok zaliczony!
	current_step += 1
	_append_log("✓ %s" % target_step["done_msg"], "#63b849")

	if current_step >= steps.size():
		_finish_mission(true)
	_refresh()


func _check_fail() -> void:
	if attempts_left <= 0:
		_finish_mission(false)


func _finish_mission(victory: bool) -> void:
	finished = true
	var summary := ""
	var details := {"specialist": specialist_id}
	var is_partial := (not victory and current_step >= 2)
	if victory:
		var is_perfect := attempts_left == max_attempts
		details["outcome_tier"] = 0 if is_perfect else 1
		details["building_delta"] = 12 if is_perfect else 8
		details["set_flag"] = &"elevator_fixed"
		summary = ("Naprawa PERFEKCYJNA (%s bez ani jednego błędu)! Winda chodzi jak szwajcarski zegarek." if is_perfect else "Naprawa zakończona sukcesem (%s spisał się na medal)!") % _specialist_name()
		details["trust_delta"] = 16
		details["rival_delta"] = -5
		GameState.relationships.change_member_trust(specialist_id, 8)
	elif is_partial:
		victory = true
		details["outcome_tier"] = 2
		details["building_delta"] = 3
		details["trust_delta"] = 4
		details["set_flag"] = &"elevator_limited"
		summary = "SUKCES CZĘŚCIOWY: Winda ruszyła, ale z ograniczeniem udźwigu! Wujek: „Technicznie rzecz biorąc, winda działa — przynajmniej do drugiego piętra!”"
	else:
		details["outcome_tier"] = 3
		details["building_delta"] = -6
		details["set_flag"] = &"elevator_failed"
		summary = "Awaria mechanizmu! Babcia: „To czemu od trzech dni stoi?” Wujek: „Bo działa na poziomie parteru.”"
		details["trust_delta"] = -10
		details["rival_delta"] = 6
		details["suspicion_delta"] = 8.0

	var res := GameState.complete_active_mission(victory, summary, details)
	AudioManager.play_stamp()
	result_overlay.visible = true
	result_title.text = "NAPRAWA UDANA!" if victory else "AWARIA — ZWARCIE!"
	result_title.add_theme_color_override("font_color", Palette.PATIENCE_HIGH if victory else Palette.PATIENCE_LOW)
	var extra_text := ""
	var b_delta := int(res.get("building_delta", 0))
	if b_delta != 0:
		extra_text += "\nStan Techniczny Budynku: %+d (obecnie %d/100)" % [b_delta, GameState.building_condition]
	if res.get("goods_note", "") != "":
		extra_text += "\nZdobyto: %s" % res["goods_note"]
	var xp_list: Array = res.get("xp_notes", [])
	if not xp_list.is_empty():
		extra_text += "\nDoświadczenie: %s" % ", ".join(xp_list)
	result_body.text = "%s\n\nZaufanie mieszkańców: %+d (obecnie %d/100)\nWpływy Bloku nr 16: %+d%s" % [
		summary,
		int(res.get("trust_delta", 0)),
		GameState.relationships.resident_trust,
		int(res.get("rival_delta", 0)),
		extra_text,
	]


func _specialist_name() -> String:
	var m := GameState.get_member(specialist_id)
	return m.display_name if m != null else "Fachowiec"


func _on_back_pressed() -> void:
	if started_work and not finished:
		_finish_mission(false)
		return
	GameState.missions.active_mission = null
	GameManager.go_to_neighborhood_hub()


func _return_to_hub() -> void:
	GameManager.go_to_neighborhood_hub()


func _append_log(msg: String, hex_col: String) -> void:
	_log_lines.append("[color=%s]• %s[/color]" % [hex_col, msg])
	if _log_lines.size() > 14:
		_log_lines.pop_front()
	log_lbl.text = "\n".join(_log_lines)


func _refresh() -> void:
	title_lbl.text = scenario.get("title", "NAPRAWA")
	attempts_lbl.text = "Bezpieczeństwo: %d / %d" % [attempts_left, max_attempts]
	attempts_lbl.add_theme_color_override("font_color", Palette.PATIENCE_LOW if attempts_left <= 1 else Palette.PATIENCE_HIGH)
	resources_lbl.text = "Części: %d  ·  Materiały: %d" % [GameState.resources.parts, GameState.resources.materials]
	back_btn.text = "Przerwij" if started_work else "Wróć na mapę"

	var mem := GameState.get_member(specialist_id)
	if mem != null:
		specialist_portrait.texture = load(mem.portrait_path) as Texture2D
		specialist_name_lbl.text = "Fachowiec: %s" % mem.display_name
		match specialist_id:
			&"uncle":
				specialist_bonus_lbl.text = "Bonus: schemat kolejności kroków, 0 kosztu części, +1 margines błędu!"
			&"neighbor":
				specialist_bonus_lbl.text = "Bonus: przynosi własne materiały (0 kosztu materiałów)."
			&"cousin":
				specialist_bonus_lbl.text = "Bonus: potrafi załatwić brakującą część spod lady (+6 Podejrzeń)."
			_:
				specialist_bonus_lbl.text = "Standardowa naprawa (koszt: %d Część, %d Materiał)." % [_get_part_cost(), _get_material_cost()]

	cousin_hack_btn.visible = specialist_id == &"cousin" and not finished

	for mid in _spec_buttons:
		var btn: Button = _spec_buttons[mid]
		btn.disabled = started_work or finished
		btn.add_theme_color_override("font_color", Palette.NEON_YELLOW if mid == specialist_id else Palette.CREAM)

	var steps: Array = scenario["steps"]
	progress_bar.segments = steps.size()
	progress_bar.ratio = float(current_step) / float(max(steps.size(), 1))

	if current_step < steps.size():
		if specialist_id == &"uncle":
			var st: Dictionary = steps[current_step]
			hint_lbl.text = "SCHEMAT WUJKA (Krok %d/4): %s → %s" % [current_step + 1, st["name"], st["hint"]]
			hint_lbl.add_theme_color_override("font_color", Palette.PATIENCE_HIGH)
		else:
			hint_lbl.text = "Krok %d/4: Najpierw odetnij prąd, potem wymień uszkodzony element, uszczelnij mechanizm i włącz rozruch." % (current_step + 1)
			hint_lbl.add_theme_color_override("font_color", Palette.PAPER)
	else:
		hint_lbl.text = "Mechanizm w pełni sprawny!"

	for btn in _module_buttons:
		var idx: int = btn.get_meta("step_idx")
		var st: Dictionary = steps[idx]
		if idx < current_step:
			btn.text = "  [✓ SPRAWNE]  %s" % st["name"]
			btn.add_theme_color_override("font_color", Palette.PATIENCE_HIGH)
			btn.disabled = true
		else:
			var marker := "► [SCHEMAT] " if (specialist_id == &"uncle" and idx == current_step) else "  [● USTERKA] "
			btn.text = "%s%s" % [marker, st["name"]]
			btn.add_theme_color_override("font_color", Palette.NEON_YELLOW if (specialist_id == &"uncle" and idx == current_step) else Palette.CREAM)
			btn.disabled = finished

	for tid in _tool_buttons:
		var tbtn: Button = _tool_buttons[tid]
		tbtn.disabled = finished
		tbtn.add_theme_color_override("font_color", Palette.NEON_YELLOW if tid == selected_tool else Palette.CREAM)

	var tool_names := {
		&"tester": "Próbnik / Odcięcie",
		&"part": "Część zamienna (koszt: %d)" % _get_part_cost(),
		&"material": "Materiał / Smar (koszt: %d)" % _get_material_cost(),
		&"switch": "Rozruch / Test",
	}
	selected_tool_lbl.text = "Wybrano: %s → kliknij moduł na szafie" % tool_names.get(selected_tool, "")
