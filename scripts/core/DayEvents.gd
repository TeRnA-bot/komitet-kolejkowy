class_name DayEvents
extends Node
## Losowe warunki dnia: przerwa techniczna (kasa stoi, nerwy szybciej puszczają)
## i mżawka (szybszy spadek Cierpliwości). Udostępnia ich wpływ kontrolerowi.

signal event_started(title: String, description: String)
signal event_ended(title: String)

const BREAK_TITLE := "Przerwa techniczna"
const DRIZZLE_TITLE := "Mżawka"

var break_left := 0.0
var drizzle_left := 0.0

var _level: LevelData
var _running := false
var _elapsed := 0.0
var _break_at := -1.0
var _drizzle_at := -1.0


func setup(level: LevelData, rng: RandomNumberGenerator) -> void:
	_level = level
	_elapsed = 0.0
	_break_at = -1.0
	_drizzle_at = -1.0
	if level.technical_break_duration > 0.0:
		_break_at = rng.randf_range(level.technical_break_window.x, level.technical_break_window.y)
	if level.drizzle_duration > 0.0:
		_drizzle_at = rng.randf_range(level.drizzle_window.x, level.drizzle_window.y)


func start() -> void:
	_running = true


func stop() -> void:
	_running = false
	break_left = 0.0
	drizzle_left = 0.0


func _process(delta: float) -> void:
	if not _running or _level == null:
		return
	_elapsed += delta

	if _break_at >= 0.0 and _elapsed >= _break_at:
		_break_at = -1.0
		break_left = _level.technical_break_duration
		event_started.emit(BREAK_TITLE, "kasa nie obsługuje przez %d s, a nerwy puszczają szybciej." % int(break_left))
	if _drizzle_at >= 0.0 and _elapsed >= _drizzle_at:
		_drizzle_at = -1.0
		drizzle_left = _level.drizzle_duration
		event_started.emit(DRIZZLE_TITLE, "zaczyna kropić – Cierpliwość spada szybciej.")

	if break_left > 0.0:
		break_left -= delta
		if break_left <= 0.0:
			break_left = 0.0
			event_ended.emit(BREAK_TITLE)
	if drizzle_left > 0.0:
		drizzle_left -= delta
		if drizzle_left <= 0.0:
			drizzle_left = 0.0
			event_ended.emit(DRIZZLE_TITLE)


func is_serving_paused() -> bool:
	return break_left > 0.0


func is_raining() -> bool:
	return drizzle_left > 0.0


func get_drain_multiplier() -> float:
	var multiplier := 1.0
	if _level == null:
		return multiplier
	if break_left > 0.0:
		multiplier *= _level.technical_break_drain_multiplier
	if drizzle_left > 0.0:
		multiplier *= _level.drizzle_drain_multiplier
	return multiplier


func get_status_text() -> String:
	var parts: PackedStringArray = []
	if break_left > 0.0:
		parts.append("%s %ds" % [BREAK_TITLE.to_upper(), ceili(break_left)])
	if drizzle_left > 0.0:
		parts.append("%s %ds" % [DRIZZLE_TITLE, ceili(drizzle_left)])
	return "  ·  ".join(parts)
