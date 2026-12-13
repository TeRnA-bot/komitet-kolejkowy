class_name RandomEventSystem
extends RefCounted
## Wydarzenia losowe urozmaicające kolejne dni (w tym działania Konkurencyjnego Komitetu).
## Część wymaga reakcji przed wieczorem – zignorowanie powoduje konsekwencje.

var active_event: Dictionary = {}
var resolved_today := false
var _history: Array[StringName] = []


func reset() -> void:
	active_event = {}
	resolved_today = false
	_history.clear()


func roll_for_day(day_number: int, suspicion: float, rival_influence: int) -> Dictionary:
	resolved_today = false
	if day_number == 1:
		active_event = {
			"id": &"day1_rival_rumor",
			"title": "Konkurencyjny Komitet z Bloku 16",
			"description": "Sąsiedzi z Bloku 16 wywiesili na tablicy własną listę społeczną! Jeśli nie zareagujesz dzisiaj, podbiorą część zaufania mieszkańców.",
			"location_id": &"rival_block",
			"needs_reaction": true,
			"resolve_label": "Wyjaśnij sytuację przy Kiosku / Bloku 16 (-1 Materiał lub Zwiad)",
			"cost_key": "materials",
			"cost_amount": 1,
			"resolve_trust": 6,
			"resolve_rival": -8,
			"resolve_suspicion": 0.0,
			"ignore_trust": -6,
			"ignore_rival": 10,
			"ignore_text": "Komitet z Bloku 16 przechwalał się na całym osiedlu (Zaufanie -6, Rywal +10).",
		}
		return active_event

	var pool: Array[Dictionary] = [
		{
			"id": &"missing_bike",
			"title": "Zaginiony rower Wigry 3",
			"description": "Ktoś schował składak syna Pani Halinki za garażami! Dzieciak może go odszukać, jeśli przeznaczysz chwilę na osiedlu.",
			"location_id": &"garages",
			"needs_reaction": true,
			"resolve_label": "Odszukaj rower za garażami (Dzieciak pomaga za darmo!)",
			"cost_key": "",
			"cost_amount": 0,
			"resolve_trust": 10,
			"resolve_rival": -4,
			"resolve_suspicion": 0.0,
			"ignore_trust": -7,
			"ignore_rival": 4,
			"ignore_text": "Rower Wigry 3 nie został odnaleziony na czas (Zaufanie -7).",
		},
		{
			"id": &"admin_check",
			"title": "Wizyta kontroli z administracji",
			"description": "Inspektor administracji chodzi po klatkach i sprawdza porządek w piwnicach. Warto go udobruchać, zanim znajdzie nasz powielacz!",
			"location_id": &"cellar_hq",
			"needs_reaction": true,
			"resolve_label": "Uporządkuj korytarz i poczęstuj herbatą (-1 Mąka/kawa)",
			"cost_key": "flour",
			"cost_amount": 1,
			"resolve_trust": 5,
			"resolve_rival": 0,
			"resolve_suspicion": -12.0,
			"ignore_trust": -4,
			"ignore_rival": 5,
			"ignore_text": "Inspektor dopatrzył się bałaganu w piwnicy (+10 Podejrzeń, Zaufanie -4).",
			"ignore_suspicion": 10.0,
		},
		{
			"id": &"rival_poach",
			"title": "Blok 16 kusi naszego fachowca",
			"description": "Rywal z sąsiedniego bloku obiecał Wujkowi paczkę kawy za naprawę ich zsypu. Lepiej przebić ofertę i zadbać o naszych.",
			"location_id": &"rival_block",
			"needs_reaction": true,
			"resolve_label": "Zaproponuj Wujkowi wspólną kolację (-1 Szynka)",
			"cost_key": "meat",
			"cost_amount": 1,
			"resolve_trust": 7,
			"resolve_rival": -10,
			"resolve_suspicion": 0.0,
			"ignore_trust": -6,
			"ignore_rival": 12,
			"ignore_text": "Blok 16 wykorzystał zamieszanie i zyskał przewagę w dzielnicy (Rywal +12).",
		},
		{
			"id": &"pipes_leak",
			"title": "Problem z kanalizacją w piwnicy",
			"description": "Pękła uszczelka przy pionie w korytarzu piwnicznym. Szybka łata z części zamiennych uratuje zapasy.",
			"location_id": &"cellar_hq",
			"needs_reaction": true,
			"resolve_label": "Załataj rurę (-1 Część zamienna)",
			"cost_key": "parts",
			"cost_amount": 1,
			"resolve_trust": 8,
			"resolve_rival": 0,
			"resolve_suspicion": 0.0,
			"ignore_trust": -8,
			"ignore_rival": 4,
			"ignore_text": "Woda zalała korytarz piwnicy, mieszkańcy narzekają (Zaufanie -8).",
		},
	]

	# Przy wysokich Podejrzeniach priorytet ma kontrola administracji
	if suspicion >= 55.0 and not _history.has(&"admin_check"):
		active_event = pool[1]
	elif rival_influence >= 50 and not _history.has(&"rival_poach"):
		active_event = pool[2]
	else:
		var fresh := pool.filter(func(ev: Dictionary) -> bool: return not _history.has(ev["id"]))
		if fresh.is_empty():
			_history.clear()
			fresh = pool
		active_event = fresh[(day_number - 2) % fresh.size()]

	_history.append(active_event["id"])
	return active_event


func has_unresolved_event() -> bool:
	return not active_event.is_empty() and bool(active_event.get("needs_reaction", false)) and not resolved_today
