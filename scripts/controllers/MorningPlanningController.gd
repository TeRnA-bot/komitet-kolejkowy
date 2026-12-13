class_name MorningPlanningController
extends Control
## Faza RANO – siedziba Komitetu w piwnicy.
## Przegląd problemów i misji dnia, przydzielanie 5 członków Komitetu do zadań
## oraz przygotowywanie wyposażenia (listy, termosy, stołki, zwiad).

@onready var top_bar: TopStatusBar = $TopStatusBar
@onready var chapter_lbl: Label = $MainArea/LeftCol/ChapterBox/ChapterLbl
@onready var goal_lbl: Label = $MainArea/LeftCol/ChapterBox/GoalLbl
@onready var event_box: PanelContainer = $MainArea/LeftCol/EventBox
@onready var event_title_lbl: Label = $MainArea/LeftCol/EventBox/VBox/EventTitle
@onready var event_desc_lbl: Label = $MainArea/LeftCol/EventBox/VBox/EventDesc
@onready var missions_list: VBoxContainer = $MainArea/LeftCol/MissionsPanel/VBox/MissionsList
@onready var assign_title_lbl: Label = $MainArea/LeftCol/AssignPanel/VBox/AssignTitle
@onready var assign_hint_lbl: Label = $MainArea/LeftCol/AssignPanel/VBox/AssignHint
@onready var roster_grid: HBoxContainer = $MainArea/LeftCol/AssignPanel/VBox/RosterGrid

@onready var ap_lbl: Label = $MainArea/RightCol/PrepPanel/VBox/HeaderRow/ApLbl
@onready var gear_lbl: Label = $MainArea/RightCol/PrepPanel/VBox/GearLbl
@onready var list_btn: Button = $MainArea/RightCol/PrepPanel/VBox/ListBtn
@onready var thermos_btn: Button = $MainArea/RightCol/PrepPanel/VBox/ThermosBtn
@onready var stool_btn: Button = $MainArea/RightCol/PrepPanel/VBox/StoolBtn
@onready var scout_btn: Button = $MainArea/RightCol/PrepPanel/VBox/ScoutBtn
@onready var notes_text: RichTextLabel = $MainArea/RightCol/NotesPanel/VBox/NotesText

@onready var status_lbl: Label = $BottomBar/HBox/StatusLbl
@onready var go_hub_btn: Button = $BottomBar/HBox/GoHubBtn

var selected_mission: MissionData = null
var _mission_buttons: Dictionary = {}
var _member_buttons: Dictionary = {}


func _ready() -> void:
	if not GameState.campaign_mode:
		GameState.start_new_campaign()
	GameState.begin_phase(&"morning")

	ThemeBuilder.style_primary_action_button(go_hub_btn)
	list_btn.pressed.connect(func() -> void: _do_action(&"print_list"))
	thermos_btn.pressed.connect(func() -> void: _do_action(&"make_thermos"))
	stool_btn.pressed.connect(func() -> void: _do_action(&"prep_stools"))
	scout_btn.pressed.connect(func() -> void: _do_action(&"send_scout"))
	go_hub_btn.pressed.connect(func() -> void: GameManager.go_to_neighborhood_hub())

	_build_missions_ui()
	_build_roster_ui()
	if not GameState.missions.today_missions.is_empty():
		_select_mission(GameState.missions.today_missions[0])
	_refresh()


func _build_missions_ui() -> void:
	for ch in missions_list.get_children():
		ch.queue_free()
	_mission_buttons.clear()
	for m in GameState.missions.today_missions:
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 8)
		btn.pressed.connect(_select_mission.bind(m))
		missions_list.add_child(btn)
		_mission_buttons[m.id] = btn


func _build_roster_ui() -> void:
	for ch in roster_grid.get_children():
		ch.queue_free()
	_member_buttons.clear()
	for member in GameState.members:
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(54, 48)
		btn.add_theme_font_size_override("font_size", 7)
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn.expand_icon = true
		var tex := load(member.portrait_path) as Texture2D
		if tex != null:
			btn.icon = tex
		btn.text = member.short_name
		btn.tooltip_text = "%s (%s)\n%s\n\nBonus: %s" % [
			member.display_name, member.role, member.bio, member.mission_bonus_summary
		]
		btn.pressed.connect(_on_member_toggled.bind(member.id))
		roster_grid.add_child(btn)
		_member_buttons[member.id] = btn


func _select_mission(m: MissionData) -> void:
	selected_mission = m
	_refresh()


func _on_member_toggled(member_id: StringName) -> void:
	if selected_mission == null:
		return
	var max_slots := 3 if selected_mission.type == MissionData.MissionType.QUEUE else 2
	GameState.missions.toggle_assigned(selected_mission.id, member_id, max_slots)
	var m := GameState.get_member(member_id)
	if m != null:
		status_lbl.text = "Zaktualizowano skład dla misji „%s”: %s." % [selected_mission.title, m.display_name]
	_refresh()


func _do_action(action_id: StringName) -> void:
	var res := GameState.perform_morning_action(action_id)
	status_lbl.text = res.get("message", "")
	_refresh()


func _refresh() -> void:
	top_bar.set_phase_title("DZIEŃ %d · RANO" % GameState.campaign.day_number)
	top_bar.refresh()

	var ch := GameState.campaign.get_chapter_info()
	chapter_lbl.text = "ROZDZIAŁ %s: %s" % [ch.get("roman", "I"), ch.get("title", "")]
	goal_lbl.text = "Cel: %s" % ch.get("goal", "")

	var ev := GameState.random_events.active_event
	event_box.visible = not ev.is_empty()
	if event_box.visible:
		event_title_lbl.text = "WYDARZENIE DNIA: %s" % ev.get("title", "")
		event_desc_lbl.text = ev.get("description", "")

	# Przyciski misji
	for m in GameState.missions.today_missions:
		var btn: Button = _mission_buttons.get(m.id)
		if btn == null:
			continue
		var type_tag := _type_tag(m.type)
		var assigned_names: PackedStringArray = []
		for mid in GameState.missions.get_assigned(m.id):
			var mem := GameState.get_member(mid)
			if mem != null:
				assigned_names.append(mem.short_name)
		var prefix := "► " if selected_mission == m else "   "
		btn.text = "%s[%s] %s  (%s)" % [prefix, type_tag, m.title, ", ".join(assigned_names)]
		btn.tooltip_text = "%s\nRekomendowani: %s" % [m.briefing, ", ".join(m.recommended_members)]

	# Panel przydziału składu
	if selected_mission != null:
		var max_slots := 3 if selected_mission.type == MissionData.MissionType.QUEUE else 2
		var assigned := GameState.missions.get_assigned(selected_mission.id)
		assign_title_lbl.text = "SKŁAD NA MISJĘ (wybierz do %d): %s" % [max_slots, selected_mission.title]
		assign_hint_lbl.text = selected_mission.summary
		for mem in GameState.members:
			var btn: Button = _member_buttons.get(mem.id)
			if btn == null:
				continue
			var chosen := assigned.has(mem.id)
			var rec := selected_mission.recommended_members.has(String(mem.id))
			var star := "★ " if rec else ""
			btn.text = ("%s%s" % [star, mem.short_name]) if not chosen else ("✓ %s" % mem.short_name)
			if chosen:
				btn.add_theme_color_override("font_color", Palette.NEON_YELLOW)
			elif rec:
				btn.add_theme_color_override("font_color", Palette.PATIENCE_HIGH)
			else:
				btn.add_theme_color_override("font_color", Palette.CREAM)

	# Przygotowania w piwnicy
	ap_lbl.text = "CZAS RANO: %d / %d" % [GameState.morning_ap, GameState.morning_ap_max]
	gear_lbl.text = "Wyposażenie: Termosy %d · Listy %d · Stołki %d · Zwiad: %s" % [
		GameState.thermoses, GameState.queue_lists, GameState.stools,
		"TAK" if GameState.scouted else "NIE"
	]

	var has_ap := GameState.morning_ap > 0
	list_btn.disabled = not has_ap
	thermos_btn.disabled = not has_ap or GameState.resources.get_amount("flour") < 1
	stool_btn.disabled = not has_ap
	scout_btn.disabled = not has_ap or GameState.scouted

	# Dziennik poranny
	if GameState.morning_notes.is_empty():
		notes_text.text = "[color=#b5bfd1]• Komitet zebrał się przy stole w piwnicy. Wykorzystaj poranny czas przed otwarciem sklepów.[/color]"
	else:
		var lines: PackedStringArray = []
		for n in GameState.morning_notes:
			lines.append("[color=#ece4ce]• %s[/color]" % n)
		notes_text.text = "\n".join(lines)


func _type_tag(t: MissionData.MissionType) -> String:
	match t:
		MissionData.MissionType.QUEUE:
			return "KOLEJKA"
		MissionData.MissionType.REPAIR:
			return "NAPRAWA"
		MissionData.MissionType.CONFLICT:
			return "KONFLIKT"
	return "MISJA"
