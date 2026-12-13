extends Node
## Autoload: stan bieżącego przebiegu gry. Przetrwa zmianę scen, więc decyzje
## z fazy nocnej (Etap 2) będą czytane przez fazę dzienną bez dodatkowych zależności.

signal suspicion_changed(value: float, tier: int)
signal resources_changed
signal alarm_triggered

const MAX_SUSPICION := 100.0
const DEFAULT_LEVEL := "res://data/levels/level_01_meat_delivery.tres"
const SETTINGS_PATH := "user://settings.cfg"

var run_active := false
var level: LevelData
var current_phase: StringName = &""
var suspicion := 0.0
var thermoses := 0
var stools := 0
var queue_lists := 0
## Czy nocny zwiad się udał (Etap 2).
var scouted := false
## Ustawiane po osiągnięciu 100 Podejrzeń – koszt w kolejnej fazie nocnej (Etap 2).
var alarm_penalty_pending := false
var last_result: Dictionary = {}
var settings := {"fullscreen": false, "volume": 0.8}

var _phase_snapshot: Dictionary = {}


func _ready() -> void:
	_load_settings()
	apply_settings()


## Pełny reset stanu – nowa gra albo restart poziomu.
func start_new_run(level_path: String = DEFAULT_LEVEL) -> void:
	var loaded := load(level_path) as LevelData
	if loaded == null:
		push_error("Nie udało się wczytać poziomu: %s – używam wartości domyślnych." % level_path)
		loaded = LevelData.new()
	level = loaded
	suspicion = clampf(level.starting_suspicion, 0.0, MAX_SUSPICION)
	thermoses = maxi(level.default_thermoses, 0)
	stools = maxi(level.default_stools, 0)
	queue_lists = maxi(level.default_queue_lists, 0)
	scouted = false
	alarm_penalty_pending = false
	last_result = {}
	current_phase = &""
	_phase_snapshot = {}
	run_active = true
	resources_changed.emit()
	suspicion_changed.emit(suspicion, get_suspicion_tier())


## Zapamiętuje stan na początku fazy – "Kontynuuj" wraca do tego punktu.
func begin_phase(phase: StringName) -> void:
	current_phase = phase
	_phase_snapshot = {
		"suspicion": suspicion,
		"thermoses": thermoses,
		"stools": stools,
		"queue_lists": queue_lists,
		"scouted": scouted,
		"alarm_penalty_pending": alarm_penalty_pending,
	}


func restore_phase_snapshot() -> void:
	if _phase_snapshot.is_empty():
		return
	suspicion = _phase_snapshot.get("suspicion", suspicion)
	thermoses = _phase_snapshot.get("thermoses", thermoses)
	stools = _phase_snapshot.get("stools", stools)
	queue_lists = _phase_snapshot.get("queue_lists", queue_lists)
	scouted = _phase_snapshot.get("scouted", scouted)
	alarm_penalty_pending = _phase_snapshot.get("alarm_penalty_pending", alarm_penalty_pending)
	resources_changed.emit()
	suspicion_changed.emit(suspicion, get_suspicion_tier())


func finish_level(result: Dictionary) -> void:
	last_result = result
	run_active = false
	current_phase = &"results"


# --- Podejrzenia -------------------------------------------------------------

func get_suspicion_tier() -> int:
	return SuspicionSystem.get_tier(suspicion)


func add_suspicion(amount: float, _reason: String = "") -> void:
	var before := suspicion
	suspicion = clampf(suspicion + amount, 0.0, MAX_SUSPICION)
	if is_equal_approx(before, suspicion):
		return
	suspicion_changed.emit(suspicion, get_suspicion_tier())
	if suspicion >= MAX_SUSPICION and before < MAX_SUSPICION:
		alarm_penalty_pending = true
		alarm_triggered.emit()


# --- Zasoby z fazy nocnej ------------------------------------------------------

func use_thermos() -> bool:
	if thermoses <= 0:
		return false
	thermoses -= 1
	resources_changed.emit()
	return true


func use_stool() -> bool:
	if stools <= 0:
		return false
	stools -= 1
	resources_changed.emit()
	return true


func use_queue_list() -> bool:
	if queue_lists <= 0:
		return false
	queue_lists -= 1
	resources_changed.emit()
	return true


# --- Ustawienia ----------------------------------------------------------------

func set_fullscreen(enabled: bool) -> void:
	settings["fullscreen"] = enabled
	apply_settings()
	save_settings()


func set_volume(value: float) -> void:
	settings["volume"] = clampf(value, 0.0, 1.0)
	apply_settings()
	save_settings()


func apply_settings() -> void:
	var volume: float = settings.get("volume", 0.8)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	if DisplayServer.get_name() == "headless":
		return
	var fullscreen: bool = settings.get("fullscreen", false)
	var wanted := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var current := DisplayServer.window_get_mode()
	var is_full := current == DisplayServer.WINDOW_MODE_FULLSCREEN or current == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen != is_full:
		DisplayServer.window_set_mode(wanted)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in settings:
		cfg.set_value("settings", key, settings[key])
	var err := cfg.save(SETTINGS_PATH)
	if err != OK:
		push_warning("Nie udało się zapisać ustawień (błąd %d)." % err)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	for key in settings.keys():
		settings[key] = cfg.get_value("settings", key, settings[key])
