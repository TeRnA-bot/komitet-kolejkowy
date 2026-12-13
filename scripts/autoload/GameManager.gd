extends Node
## Autoload: przejścia między scenami i globalny motyw interfejsu.

const SCENE_MAIN_MENU := "res://scenes/MainMenu.tscn"
const SCENE_DAY := "res://scenes/DayPhase.tscn"
const SCENE_RESULTS := "res://scenes/ResultsScreen.tscn"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.theme = ThemeBuilder.build_theme()


func new_game() -> void:
	GameState.start_new_run()
	# Etap 2: tutaj wejdzie faza nocna (NightPhase.tscn) przed dzienną.
	_change_scene(SCENE_DAY)


func can_continue() -> bool:
	return GameState.run_active and GameState.current_phase != &""


func continue_game() -> void:
	if not can_continue():
		new_game()
		return
	GameState.restore_phase_snapshot()
	_change_scene(_scene_for_phase(GameState.current_phase))


func restart_level() -> void:
	var path := GameState.DEFAULT_LEVEL
	if GameState.level != null and GameState.level.resource_path != "":
		path = GameState.level.resource_path
	GameState.start_new_run(path)
	_change_scene(SCENE_DAY)


func show_results(result: Dictionary) -> void:
	GameState.finish_level(result)
	_change_scene(SCENE_RESULTS)


func go_to_main_menu() -> void:
	_change_scene(SCENE_MAIN_MENU)


func quit_game() -> void:
	get_tree().quit()


func _scene_for_phase(phase: StringName) -> String:
	match phase:
		&"day":
			return SCENE_DAY
		&"results":
			return SCENE_RESULTS
	return SCENE_DAY


func _change_scene(path: String) -> void:
	get_tree().paused = false
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Nie udało się wczytać sceny %s (błąd %d)." % [path, err])
