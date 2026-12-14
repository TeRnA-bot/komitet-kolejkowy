class_name DayEvents
extends Node
## System 12 niepowtarzających się wydarzeń kolejkowych v0.7 (Kolejka 2.0).
## Obsługuje przerwę techniczną, mżawkę oraz 10 dodatkowych zwrotów akcji epoki 1984
## (mniejsza dostawa, niewłaściwy produkt, „Stałem od piątej rano!”, konkurencyjny Komitet,
## plotka o innym sklepie, zabawna sprzeczka, przejazd MO itd.) — nigdy nie powtarza
## tego samego wydarzenia w kolejnych wywołaniach!

signal event_started(title: String, description: String)
signal event_ended(title: String)
signal queue_twist_triggered(event_data: Dictionary)

const BREAK_TITLE := "Przerwa techniczna"
const DRIZZLE_TITLE := "Mżawka"

const EVENT_POOL := [
	{
		"id": &"smaller_delivery",
		"title": "Dostawa mniejsza niż zapowiedziano",
		"desc": "Kierowniczka: „Z centrali przywieźli o 3 porcje mniej! Nie pchać się!”",
		"kind": &"stock_delta",
		"amount": -3,
	},
	{
		"id": &"wrong_product",
		"title": "Niewłaściwy produkt w skrzynce",
		"desc": "Zamiast części mięsa przywieźli herbatę gruzińską (+1 Termos za darmo, -2 szt. towaru).",
		"kind": &"wrong_product",
	},
	{
		"id": &"stood_since_morning",
		"title": "„Pan tu nie stał! Stałem od piątej rano!”",
		"desc": "Krzykliwy obywatel próbuje wcisnąć się do przodu — nerwy w kolejce rosną!",
		"kind": &"cut_in_front",
	},
	{
		"id": &"technical_break",
		"title": "Przerwa techniczna",
		"desc": "Kierowniczka liczy kartki na zapleczu — kasa stoi! (Można skrócić negocjacją).",
		"kind": &"break",
		"duration": 11.0,
	},
	{
		"id": &"impatient_client",
		"title": "Niecierpliwy klient w szyku",
		"desc": "Ktoś głośno narzeka i zaraża kolejkę nerwowością (Cierpliwość spada szybciej przez 11 s).",
		"kind": &"nerves",
		"duration": 11.0,
	},
	{
		"id": &"rival_committee",
		"title": "Konkurencyjny Komitet z Bloku nr 16!",
		"desc": "Delegacja z szesnastki próbuje przejąć miejsce przed nami! Użyj szyku albo kontry.",
		"kind": &"rival_push",
	},
	{
		"id": &"substitute_arrived",
		"title": "Klient ze zmiennikiem",
		"desc": "„Ja tylko na chwilę wyszedłem, tu żona stała!” — przybywa 1 dodatkowa osoba w kolejce.",
		"kind": &"extra_citizen",
	},
	{
		"id": &"rumor_other_shop",
		"title": "Plotka: rzucili cukier w PSS Społem!",
		"desc": "Dwóch klientów przed nami biegnie do Społem — kolejka przesuwa się do przodu!",
		"kind": &"citizens_leave",
		"amount": 2,
	},
	{
		"id": &"priority_argument",
		"title": "Zabawna sprzeczka o pierwszeństwo",
		"desc": "„A co rzucili?” „Nie wiem, ale kolejka już jest!” — wszyscy się śmieją (+10 Cierpliwości).",
		"kind": &"humor_boost",
	},
	{
		"id": &"milicja_passby",
		"title": "Przejazd Nysy MO obok sklepu",
		"desc": "Cwaniak chowa się za przystankiem (spokój przez 8 s), ale Podejrzenia +4.",
		"kind": &"milicja_pass",
	},
	{
		"id": &"drizzle",
		"title": "Jesienna mżawka przed sklepem",
		"desc": "Zaczyna kropić — bez herbaty z termosu Cierpliwość spada szybciej.",
		"kind": &"drizzle",
		"duration": 14.0,
	},
	{
		"id": &"manager_backroom",
		"title": "Komunikat kierowniczki",
		"desc": "„Towar jest. Ale nie wiadomo, czy będzie do sprzedaży.” (Negocjacja odblokuje +3 szt.!)",
		"kind": &"backroom_opportunity",
	},
]

var break_left := 0.0
var drizzle_left := 0.0
var nerves_left := 0.0
var active_twist_banner := ""
var active_twist_timer := 0.0
var triggered_history: Array[StringName] = []

var _level: LevelData
var _rng: RandomNumberGenerator
var _running := false
var _elapsed := 0.0
var _next_twist_at := 18.0
var _twist_interval := 24.0
var _break_at := -1.0
var _drizzle_at := -1.0
var _used_ids: Dictionary = {}


func setup(level: LevelData, rng: RandomNumberGenerator, difficulty_tier: int = 0) -> void:
	_level = level
	_rng = rng
	_elapsed = 0.0
	break_left = 0.0
	drizzle_left = 0.0
	nerves_left = 0.0
	active_twist_banner = ""
	active_twist_timer = 0.0
	_used_ids.clear()
	triggered_history.clear()
	_break_at = -1.0
	_drizzle_at = -1.0
	if level.technical_break_duration > 0.0:
		_break_at = rng.randf_range(level.technical_break_window.x, level.technical_break_window.y)
	if level.drizzle_duration > 0.0:
		_drizzle_at = rng.randf_range(level.drizzle_window.x, level.drizzle_window.y)
	# Trudność zmienia rytm i intensywność zwrotów akcji (nie tylko spadek Cierpliwości!)
	_twist_interval = 28.0 if difficulty_tier == 0 else (21.0 if difficulty_tier == 1 else 16.0)
	_next_twist_at = rng.randf_range(12.0, 18.0)


func start() -> void:
	_running = true


func stop() -> void:
	_running = false
	break_left = 0.0
	drizzle_left = 0.0
	nerves_left = 0.0
	active_twist_timer = 0.0


func end_break_early() -> bool:
	if break_left > 0.0:
		break_left = 0.0
		event_ended.emit(BREAK_TITLE)
		return true
	return false


func pick_next_unique_twist() -> Dictionary:
	var candidates: Array[Dictionary] = []
	for ev in EVENT_POOL:
		var eid: StringName = ev["id"]
		if not _used_ids.has(eid):
			candidates.append(ev)
	if candidates.is_empty():
		_used_ids.clear()
		for ev in EVENT_POOL:
			candidates.append(ev)
	var chosen: Dictionary = candidates[_rng.randi() % candidates.size()] if _rng != null else candidates[0]
	_used_ids[chosen["id"]] = true
	triggered_history.append(chosen["id"])
	return chosen


func trigger_specific_twist(ev: Dictionary) -> void:
	var kind: StringName = ev.get("kind", &"")
	var title := String(ev.get("title", "Wydarzenie"))
	var desc := String(ev.get("desc", ""))
	if kind == &"break":
		break_left = float(ev.get("duration", 10.0))
	elif kind == &"drizzle":
		drizzle_left = float(ev.get("duration", 14.0))
	elif kind == &"nerves":
		nerves_left = float(ev.get("duration", 11.0))
	active_twist_banner = title
	active_twist_timer = 7.0
	event_started.emit(title, desc)
	queue_twist_triggered.emit(ev)


func _process(delta: float) -> void:
	if not _running or _level == null:
		return
	_elapsed += delta

	if _break_at >= 0.0 and _elapsed >= _break_at:
		_break_at = -1.0
		_used_ids[&"technical_break"] = true
		break_left = _level.technical_break_duration
		event_started.emit(BREAK_TITLE, "kasa nie obsługuje przez %d s — możesz negocjować z kierowniczką!" % int(break_left))
	if _drizzle_at >= 0.0 and _elapsed >= _drizzle_at:
		_drizzle_at = -1.0
		_used_ids[&"drizzle"] = true
		drizzle_left = _level.drizzle_duration
		event_started.emit(DRIZZLE_TITLE, "zaczyna kropić – Cierpliwość spada szybciej.")

	if _elapsed >= _next_twist_at:
		_next_twist_at = _elapsed + _twist_interval
		var ev := pick_next_unique_twist()
		trigger_specific_twist(ev)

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
	if nerves_left > 0.0:
		nerves_left = maxf(0.0, nerves_left - delta)
	if active_twist_timer > 0.0:
		active_twist_timer = maxf(0.0, active_twist_timer - delta)
		if active_twist_timer <= 0.0:
			active_twist_banner = ""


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
	if nerves_left > 0.0:
		multiplier *= 1.25
	return multiplier


func get_status_text() -> String:
	var parts: PackedStringArray = []
	if break_left > 0.0:
		parts.append("%s %ds" % [BREAK_TITLE.to_upper(), ceili(break_left)])
	if drizzle_left > 0.0:
		parts.append("%s %ds" % [DRIZZLE_TITLE, ceili(drizzle_left)])
	if nerves_left > 0.0:
		parts.append("Nerwy w kolejce %ds" % ceili(nerves_left))
	if active_twist_banner != "" and parts.is_empty():
		parts.append(active_twist_banner)
	return "  ·  ".join(parts)
