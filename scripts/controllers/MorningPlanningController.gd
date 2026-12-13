class_name MorningPlanningController
extends Control
## Faza RANO v0.2 – siedziba Komitetu w piwnicy bloku.
## Tablica korkowa z wydarzeniem dnia i zadaniami, bezkonfliktowy przydział
## 5 członków Komitetu (z poziomami XP i statusami dostępności), przygotowania
## zaplecza oraz ręczny zapis gry w teczkach 1–3.

@onready var top_bar: TopStatusBar = $TopStatusBar
@onready var chapter_lbl: Label = $MainArea/LeftCol/ChapterBox/ChapterLbl
@onready var phone_btn: Button = $MainArea/LeftCol/CellarPropsBar/PhoneBtn
@onready var radio_btn: Button = $MainArea/LeftCol/CellarPropsBar/RadioBtn
@onready var clock_btn: Button = $MainArea/LeftCol/CellarPropsBar/ClockBtn
@onready var wall_map_btn: Button = $MainArea/LeftCol/CellarPropsBar/WallMapBtn
@onready var binder_btn: Button = $MainArea/LeftCol/CellarPropsBar/BinderBtn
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
@onready var save_btn: Button = $MainArea/RightCol/PrepPanel/VBox/SaveBtn
@onready var notes_text: RichTextLabel = $MainArea/RightCol/NotesPanel/VBox/NotesText

@onready var status_lbl: Label = $BottomBar/HBox/StatusLbl
@onready var go_hub_btn: Button = $BottomBar/HBox/GoHubBtn

@onready var save_overlay: ColorRect = $SaveOverlay
@onready var save_panel: PanelContainer = $SaveOverlay/Center/Panel
@onready var save_slots_box: VBoxContainer = $SaveOverlay/Center/Panel/VBox/SlotsBox
@onready var close_save_btn: Button = $SaveOverlay/Center/Panel/VBox/CloseBtn

var selected_mission: MissionData = null
var _mission_buttons: Dictionary = {}
var _member_buttons: Dictionary = {}
var _phone_used_today := false
var _radio_on := false


func _ready() -> void:
	if not GameState.campaign_mode:
		GameState.start_new_campaign()
	GameState.begin_phase(&"morning")

	event_box.add_theme_stylebox_override("panel", ThemeBuilder.make_cork_panel())
	ThemeBuilder.style_primary_action_button(go_hub_btn)
	phone_btn.pressed.connect(_on_phone_pressed)
	radio_btn.pressed.connect(_on_radio_pressed)
	clock_btn.pressed.connect(_on_clock_pressed)
	wall_map_btn.pressed.connect(func() -> void:
		AudioManager.play_door_creak()
		GameManager.go_to_neighborhood_hub()
	)
	binder_btn.pressed.connect(_open_save_overlay)
	list_btn.pressed.connect(func() -> void: _do_action(&"print_list"))
	thermos_btn.pressed.connect(func() -> void: _do_action(&"make_thermos"))
	stool_btn.pressed.connect(func() -> void: _do_action(&"prep_stools"))
	scout_btn.pressed.connect(func() -> void: _do_action(&"send_scout"))
	save_btn.pressed.connect(_open_save_overlay)
	close_save_btn.pressed.connect(func() -> void: save_overlay.visible = false)
	go_hub_btn.pressed.connect(func() -> void:
		AudioManager.play_door_creak()
		GameManager.go_to_neighborhood_hub()
	)

	save_overlay.visible = false
	_build_missions_ui()
	_build_roster_ui()
	if not GameState.missions.today_missions.is_empty():
		_select_mission(GameState.missions.today_missions[0])
	_refresh()


func _build_missions_ui() -> void:
	for ch in missions_list.get_children():
		missions_list.remove_child(ch)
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
		roster_grid.remove_child(ch)
		ch.queue_free()
	_member_buttons.clear()
	for member in GameState.members:
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(54, 52)
		btn.add_theme_font_size_override("font_size", 7)
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn.expand_icon = true
		var tex := load(member.portrait_path) as Texture2D
		if tex != null:
			btn.icon = tex
		btn.text = member.short_name
		btn.pressed.connect(_on_member_toggled.bind(member.id))
		roster_grid.add_child(btn)
		_member_buttons[member.id] = btn


func _select_mission(m: MissionData) -> void:
	selected_mission = m
	_refresh()


func _on_member_toggled(member_id: StringName) -> void:
	if selected_mission == null:
		return
	AudioManager.play_click()
	var max_slots := 3 if selected_mission.type == MissionData.MissionType.QUEUE else 2
	var res := GameState.toggle_mission_member(selected_mission.id, member_id, max_slots)
	status_lbl.text = res.get("message", "")
	_refresh()


func _do_action(action_id: StringName) -> void:
	AudioManager.play_click()
	var res := GameState.perform_morning_action(action_id)
	status_lbl.text = res.get("message", "")
	_refresh()


func _on_phone_pressed() -> void:
	if AudioManager != null:
		if AudioManager.has_method("play_world_sfx"):
			AudioManager.play_world_sfx(&"env_phone", Vector2(320, 180), &"UI")
		else:
			AudioManager.play_click()
	if _phone_used_today:
		status_lbl.text = "Telefon: centrala zajęta — dzisiejszy meldunek już w zeszycie."
		return
	_phone_used_today = true
	var main_m := GameState.missions.get_main_mission()
	var ev := GameState.random_events.active_event
	var msg := "Telefon z centrali: dziś kluczowa jest misja „%s”, a na tablicy wisi sprawa „%s”." % [
		main_m.title if main_m != null else "osiedlowa", ev.get("title", "brak")
	]
	GameState.morning_notes.append(msg)
	status_lbl.text = msg
	_refresh()


func _on_radio_pressed() -> void:
	_radio_on = not _radio_on
	if AudioManager != null:
		if AudioManager.has_method("play_world_sfx"):
			AudioManager.play_world_sfx(&"env_radio", Vector2(320, 180), &"UI")
		else:
			AudioManager.play_click()
	if _radio_on:
		var now_txt := "Melancholia Jesieni"
		if AudioManager != null and AudioManager.has_method("get_radio_status"):
			var rst: Dictionary = AudioManager.get_radio_status()
			now_txt = String(rst.get("track_title", now_txt))
		status_lbl.text = "Radio Unitra (Piwnica, 1984): „%s” · Pogoda: %s." % [
			now_txt, GameState.weather.get_name_pl()
		]
		radio_btn.text = "Radio Unitra [WŁ]"
	else:
		status_lbl.text = "Wyłączono odbiornik Radio Unitra w piwnicy."
		radio_btn.text = "Radio Unitra"


func _on_clock_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_click()
	var gate := GameState.can_advance_day()
	status_lbl.text = "Zegar 07:30 · Dzień %d/7 (1984): do zamknięcia dnia potrzeba min. %d akcji, zadania głównego i rozstrzygnięcia wydarzenia." % [
		GameState.campaign.get_display_day_in_chapter(), int(gate["actions_required"])
	]


func _open_save_overlay() -> void:
	AudioManager.play_click()
	save_overlay.visible = true
	ThemeBuilder.animate_document_open(save_panel)
	for ch in save_slots_box.get_children():
		save_slots_box.remove_child(ch)
		ch.queue_free()
	for slot_id in SaveSystem.MANUAL_SLOTS:
		var info := SaveSystem.read_slot_summary(slot_id)
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 8)
		if info.get("valid", false):
			var meta: Dictionary = info.get("meta", {})
			btn.text = "Zapisz w: %s (obecnie: %s, %s)" % [info["label"], meta.get("day_title", ""), info.get("saved_at", "")]
		else:
			btn.text = "Zapisz w: %s (pusta teczka)" % info["label"]
		btn.pressed.connect(func() -> void:
			AudioManager.play_stamp()
			var res := SaveSystem.save_to_slot(slot_id)
			status_lbl.text = res.get("message", "")
			save_overlay.visible = false
		)
		save_slots_box.add_child(btn)


func _refresh() -> void:
	top_bar.set_phase_title("DZ.%d · 07:30 · RANO" % GameState.campaign.day_number)
	top_bar.refresh()

	var day_script := GameState.campaign.get_day_script()
	var ch := GameState.campaign.get_chapter_info()
	chapter_lbl.text = "%s (1984)  |  ROZDZIAŁ %s: %s" % [
		day_script.get("title", "Dzień 1").to_upper(), ch.get("roman", "I"), ch.get("title", "")
	]

	var ev := GameState.random_events.active_event
	event_box.visible = not ev.is_empty()
	if event_box.visible:
		event_title_lbl.text = "TABLICA OGŁOSZEŃ — %s: %s" % [GameState.random_events.get_event_badge_text(), ev.get("title", "")]
		event_desc_lbl.text = ev.get("description", "")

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
		var crew := ", ".join(assigned_names) if not assigned_names.is_empty() else "BRAK SKŁADU"
		var prefix := "► " if selected_mission == m else "   "
		var main_tag := "★GŁÓWNE " if m.is_main else ""
		var st := GameState.missions.get_status(m.id)
		var done_mark := "" if st == &"available" else (" [ZAŁATWIONE ✓]" if st == &"done_success" else " [NIEZAŁATWIONE ✗]")
		btn.text = "%s%s[%s] %s (%s)%s" % [prefix, main_tag, type_tag, m.title, crew, done_mark]
		btn.tooltip_text = "%s\nRekomendowani: %s" % [m.briefing, ", ".join(m.recommended_members)]

	if selected_mission != null:
		var max_slots := 3 if selected_mission.type == MissionData.MissionType.QUEUE else 2
		var assigned := GameState.missions.get_assigned(selected_mission.id)
		assign_title_lbl.text = "PRZYDZIAŁ (1 osoba = 1 misja, maks. %d): %s" % [max_slots, selected_mission.title]
		assign_hint_lbl.text = selected_mission.summary
		for mem in GameState.members:
			var btn: Button = _member_buttons.get(mem.id)
			if btn == null:
				continue
			var lvl := GameState.progression.get_level(mem.id)
			var xp := GameState.progression.get_xp(mem.id)
			var st := GameState.progression.get_status(mem.id)
			var chosen := assigned.has(mem.id)
			var rec := selected_mission.recommended_members.has(String(mem.id))
			var other_assigned := (st == MemberProgressionSystem.Status.ASSIGNED and not chosen)

			var tag := ""
			if chosen:
				tag = "✓"
				btn.add_theme_color_override("font_color", Palette.AMBER_LAMP)
			elif st == MemberProgressionSystem.Status.RESTING:
				tag = "Zzz"
				btn.add_theme_color_override("font_color", Color("7d827c"))
			elif other_assigned:
				tag = "Inna"
				btn.add_theme_color_override("font_color", Color("bf7e6b"))
			elif rec:
				tag = "★"
				btn.add_theme_color_override("font_color", Color("9cd184"))
			else:
				btn.add_theme_color_override("font_color", Palette.CREAM)

			btn.text = "%s %s\nP.%d" % [tag, mem.short_name, lvl]
			btn.tooltip_text = "%s (Poziom %d, %d XP) — Status: %s\n%s" % [
				mem.display_name, lvl, xp, GameState.progression.get_status_name(mem.id), mem.mission_bonus_summary
			]

	ap_lbl.text = "CZAS RANO: %d / %d" % [GameState.morning_ap, GameState.morning_ap_max]
	gear_lbl.text = "Zapasy: Termosy %d · Listy %d · Stołki %d · Zwiad: %s" % [
		GameState.thermoses, GameState.queue_lists, GameState.stools,
		"TAK" if GameState.scouted else "NIE"
	]

	var has_ap := GameState.morning_ap > 0
	list_btn.disabled = not has_ap
	thermos_btn.disabled = not has_ap or GameState.resources.get_amount("flour") < 1
	stool_btn.disabled = not has_ap
	scout_btn.disabled = not has_ap or GameState.scouted

	var lines: PackedStringArray = []
	for n in GameState.morning_notes:
		lines.append("[color=#dfd8c5]• %s[/color]" % n)
	notes_text.text = "\n".join(lines)


func _type_tag(t: MissionData.MissionType) -> String:
	match t:
		MissionData.MissionType.QUEUE:
			return "KOLEJKA"
		MissionData.MissionType.REPAIR:
			return "NAPRAWA"
		MissionData.MissionType.WATER_LEAK:
			return "WODA W PIWNICY"
		MissionData.MissionType.INVESTIGATION:
			return "ŚLEDZTWO / KONTROLA"
		MissionData.MissionType.CONFLICT:
			return "KONFLIKT"
	return "MISJA"
