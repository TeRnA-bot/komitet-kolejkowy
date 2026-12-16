extends Node
## Autoload: przejścia między wszystkimi scenami v0.2 (z Podsumowaniem Rozdziału I,
## wczytywaniem ze slotów SaveSystem, dźwiękiem przejść i automatycznym motywem PRL).

const SCENE_MAIN_MENU := "res://scenes/MainMenu.tscn"
const SCENE_MORNING := "res://scenes/MorningPlanning.tscn"
const SCENE_HUB := "res://scenes/NeighborhoodHub.tscn"
const SCENE_DAY_QUEUE := "res://scenes/DayPhase.tscn"
const SCENE_REPAIR := "res://scenes/RepairMission.tscn"
const SCENE_CONFLICT := "res://scenes/ResidentConflict.tscn"
const SCENE_WATER_LEAK := "res://scenes/WaterLeakMission.tscn"
const SCENE_INVESTIGATION := "res://scenes/InvestigationMission.tscn"
const SCENE_EVENING := "res://scenes/EveningSummary.tscn"
const SCENE_CHAPTER_SUMMARY := "res://scenes/ChapterSummary.tscn"
const SCENE_RESULTS := "res://scenes/ResultsScreen.tscn"

## Katalog 11 dedykowanych scen minigier v0.8 (wspólna baza MinigameBase!)
const MINIGAME_SCENES := {
	&"pipe_repair":          "res://scenes/minigames/PipeRepairMinigame.tscn",
	&"heating_control":      "res://scenes/minigames/HeatingMinigame.tscn",
	&"wigry_investigation":  "res://scenes/minigames/WigryInvestigationMinigame.tscn",
	&"cargo_logistics":      "res://scenes/minigames/CargoLogisticsMinigame.tscn",
	&"radio_unitra":         "res://scenes/minigames/RadioTuningMinigame.tscn",
	&"meeting_seating":      "res://scenes/minigames/MeetingSeatingMinigame.tscn",
	&"pewex_budget":         "res://scenes/minigames/PewexBudgetMinigame.tscn",
	&"inspection_audit":     "res://scenes/minigames/InspectionAuditMinigame.tscn",
	&"post_office":          "res://scenes/minigames/PostOfficeMinigame.tscn",
	&"coal_transport":       "res://scenes/minigames/CoalTransportMinigame.tscn",
	&"ration_cards":         "res://scenes/minigames/RationCardsMinigame.tscn",
}

var ui_theme: Theme


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ui_theme = ThemeBuilder.build_theme()
	get_tree().root.theme = ui_theme
	get_tree().node_added.connect(_on_node_added)
	if get_tree().current_scene is Control:
		(get_tree().current_scene as Control).theme = ui_theme


func _on_node_added(node: Node) -> void:
	if ui_theme == null:
		return
	if node is Control:
		var p := node.get_parent()
		if p != null and not (p is Control):
			if (node as Control).theme == null:
				(node as Control).theme = ui_theme


func new_game() -> void:
	if AudioManager != null:
		AudioManager.play_door_creak()
	GameState.start_new_campaign()
	go_to_morning_planning()


func start_quick_queue() -> void:
	if AudioManager != null:
		AudioManager.play_click()
	GameState.start_new_run()
	_change_scene(SCENE_DAY_QUEUE)


func can_continue() -> bool:
	return (GameState.run_active and GameState.current_phase != &"") or SaveSystem.slot_exists(SaveSystem.AUTOSAVE_SLOT)


func continue_game() -> void:
	if GameState.run_active and GameState.current_phase != &"":
		_change_scene(_scene_for_phase(GameState.current_phase))
		return
	if SaveSystem.slot_exists(SaveSystem.AUTOSAVE_SLOT):
		load_saved_game(SaveSystem.AUTOSAVE_SLOT)
		return
	new_game()


func load_saved_game(slot_id: String) -> Dictionary:
	var res := SaveSystem.load_from_slot(slot_id)
	if res.get("ok", false):
		if AudioManager != null:
			AudioManager.play_stamp()
		_change_scene(_scene_for_phase(GameState.current_phase))
	return res


func go_to_morning_planning() -> void:
	GameState.begin_phase(&"morning")
	_change_scene(SCENE_MORNING)


func go_to_neighborhood_hub() -> void:
	GameState.begin_phase(&"hub")
	_change_scene(SCENE_HUB)


func get_minigame_id_for_mission(mission: MissionData) -> StringName:
	if mission == null:
		return &""
	if mission.id == &"mission_water_leak" or mission.type == MissionData.MissionType.WATER_LEAK:
		return &"pipe_repair"
	if mission.id == &"mission_wigry_investigation":
		return &"wigry_investigation"
	if mission.id == &"mission_admin_inspection":
		return &"inspection_audit"
	if mission.id == &"mission_heating_repair" or mission.repair_scenario_id == &"heating":
		return &"heating_control"
	return &""


func launch_minigame(mg_id: StringName) -> bool:
	if not MINIGAME_SCENES.has(mg_id):
		return false
	var scene_path := String(MINIGAME_SCENES[mg_id])
	if not ResourceLoader.exists(scene_path):
		return false
	# Globalna blokada 1 próby tej samej minigry dziennie (Etap 3)!
	var check := GameState.can_play_minigame_today(mg_id)
	if not bool(check.get("ok", true)):
		GameState.last_block_message = String(check.get("message", "Ta aktywność została już dzisiaj rozegrana. Wróć do niej jutro."))
		if AudioManager != null:
			AudioManager.play_error()
		return false
	if AudioManager != null:
		AudioManager.play_click()
	GameState.register_minigame_attempt_start(mg_id)
	GameState.begin_phase(mg_id)
	_change_scene(scene_path)
	return true


func launch_mission(mission: MissionData) -> bool:
	var mapped_mg := get_minigame_id_for_mission(mission)
	if mapped_mg != &"":
		var check := GameState.can_play_minigame_today(mapped_mg)
		if not bool(check.get("ok", true)):
			GameState.last_block_message = String(check.get("message", "Ta aktywność została już dzisiaj rozegrana. Wróć do niej jutro."))
			if AudioManager != null:
				AudioManager.play_error()
			return false
	if not GameState.start_mission(mission):
		return false
	if AudioManager != null:
		AudioManager.play_click()
	if mapped_mg != &"":
		GameState.register_minigame_attempt_start(mapped_mg)
		GameState.begin_phase(mapped_mg)
		_change_scene(MINIGAME_SCENES[mapped_mg])
		return true

	match mission.type:
		MissionData.MissionType.QUEUE:
			GameState.begin_phase(&"day")
			_change_scene(SCENE_DAY_QUEUE)
		MissionData.MissionType.REPAIR:
			GameState.begin_phase(&"repair")
			_change_scene(SCENE_REPAIR)
		MissionData.MissionType.CONFLICT:
			GameState.begin_phase(&"conflict")
			_change_scene(SCENE_CONFLICT)
		MissionData.MissionType.INVESTIGATION:
			GameState.begin_phase(&"investigation")
			_change_scene(SCENE_INVESTIGATION)
	return true


func go_to_evening_summary(force: bool = false) -> bool:
	if GameState.campaign_mode and not force:
		var gate := GameState.can_advance_day()
		if not bool(gate.get("ok", false)):
			return false
	if AudioManager != null:
		AudioManager.play_door_creak()
	GameState.build_evening_summary()
	GameState.begin_phase(&"evening")
	# Automatyczny zapis po zakończeniu dnia!
	if GameState.campaign_mode:
		SaveSystem.autosave()
	_change_scene(SCENE_EVENING)
	return true


func start_next_day() -> void:
	if AudioManager != null:
		AudioManager.play_stamp()
	if GameState.campaign_mode and GameState.campaign.should_show_chapter_1_summary():
		GameState.campaign.mark_chapter_1_completed()
		SaveSystem.autosave()
		_change_scene(SCENE_CHAPTER_SUMMARY)
		return
	GameState.advance_to_next_day()
	GameState.begin_phase(&"morning")
	if GameState.campaign_mode:
		SaveSystem.autosave()
	_change_scene(SCENE_MORNING)


func continue_after_chapter_1() -> void:
	GameState.advance_to_next_day()
	GameState.begin_phase(&"morning")
	SaveSystem.autosave()
	_change_scene(SCENE_MORNING)


func restart_level() -> void:
	if GameState.campaign_mode:
		go_to_neighborhood_hub()
		return
	var path := GameState.DEFAULT_LEVEL
	if GameState.level != null and GameState.level.resource_path != "":
		path = GameState.level.resource_path
	GameState.start_new_run(path)
	_change_scene(SCENE_DAY_QUEUE)


func show_results(result: Dictionary) -> void:
	if GameState.campaign_mode and GameState.missions.active_mission != null:
		var summary: String = result.get("reason", "Zakończono dostawę.")
		GameState.complete_active_mission(bool(result.get("victory", false)), summary, result)
	else:
		GameState.finish_level(result)
	_change_scene(SCENE_RESULTS)


func go_to_main_menu() -> void:
	if AudioManager != null:
		AudioManager.stop_ambient()
	_change_scene(SCENE_MAIN_MENU)


func quit_game() -> void:
	get_tree().quit()


func _scene_for_phase(phase: StringName) -> String:
	match phase:
		&"morning":
			return SCENE_MORNING
		&"hub":
			return SCENE_HUB
		&"day":
			return SCENE_DAY_QUEUE
		&"repair":
			return SCENE_REPAIR
		&"conflict":
			return SCENE_CONFLICT
		&"water_leak":
			return SCENE_WATER_LEAK
		&"investigation":
			return SCENE_INVESTIGATION
		&"evening":
			return SCENE_EVENING
		&"results":
			return SCENE_RESULTS
	return SCENE_MORNING


func _change_scene(path: String) -> void:
	get_tree().paused = false
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Nie udało się wczytać sceny %s (błąd %d)." % [path, err])
