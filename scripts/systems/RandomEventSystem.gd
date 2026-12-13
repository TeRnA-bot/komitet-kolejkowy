class_name RandomEventSystem
extends RefCounted
## Rozbudowany system wydarzeń na osiedlu (widocznych bezpośrednio na mapie!).
## Każde wydarzenie ma typ, lokację, dzień, wagę, powiązanie z rozgrywką i konsekwencje.

const EVENTS_CATALOG := {
	&"day1_rival_rumor": {
		"id": &"day1_rival_rumor",
		"type": &"rival",
		"severity": &"medium",
		"title": "Lista konkurencji z Bloku 16",
		"description": "Sąsiedzi z Bloku 16 wywiesili na tablicy własną listę społeczną. Reakcja przy Bloku 16 ostudzi ich zapał.",
		"location_id": &"rival_block",
		"needs_reaction": true,
		"resolve_label": "Wyjaśnij sprawę przy Bloku 16 (-1 Materiał)",
		"cost_key": "materials",
		"cost_amount": 1,
		"resolve_trust": 6,
		"resolve_rival": -8,
		"resolve_suspicion": 0.0,
		"ignore_trust": -6,
		"ignore_rival": 10,
		"ignore_text": "Komitet z Bloku 16 chwalił się wyłącznością na listy (Zaufanie -6, Rywal +10).",
	},
	&"day2_pipes_leak": {
		"id": &"day2_pipes_leak",
		"type": &"breakdown",
		"severity": &"high",
		"title": "Wyciek rury w piwnicy",
		"description": "Pękła uszczelka przy pionie w korytarzu piwnicznym. Szybka łata uratuje nasze zapasy przed zalaniem.",
		"location_id": &"cellar_hq",
		"needs_reaction": true,
		"resolve_label": "Załataj uszczelkę w piwnicy (-1 Część)",
		"cost_key": "parts",
		"cost_amount": 1,
		"resolve_trust": 8,
		"resolve_rival": 0,
		"resolve_suspicion": 0.0,
		"ignore_trust": -8,
		"ignore_rival": 4,
		"ignore_text": "Woda podtopiła korytarz piwnicy, sąsiedzi narzekają (Zaufanie -8).",
	},
	&"day3_rival_poach": {
		"id": &"day3_rival_poach",
		"type": &"rival",
		"severity": &"high",
		"title": "Blok 16 kusi Wujka z wąsem",
		"description": "Rywal z sąsiedniego bloku obiecał Wujkowi paczkę kawy za naprawę ich zsypu. Przebij ofertę przy Bloku 16!",
		"location_id": &"rival_block",
		"needs_reaction": true,
		"resolve_label": "Zaproponuj Wujkowi kolację Komitetu (-1 Szynka)",
		"cost_key": "meat",
		"cost_amount": 1,
		"resolve_trust": 7,
		"resolve_rival": -10,
		"resolve_suspicion": 0.0,
		"ignore_trust": -6,
		"ignore_rival": 12,
		"ignore_text": "Blok 16 wykorzystał zamieszanie i zyskał przewagę w dzielnicy (Rywal +12).",
	},
	&"day4_missing_bike": {
		"id": &"day4_missing_bike",
		"type": &"lost_item",
		"severity": &"medium",
		"title": "Zaginiony rower Wigry 3",
		"description": "Ktoś schował składak syna Pani Halinki za boksami garażowymi! Przeszukaj garaże, zanim zrobi się afera.",
		"location_id": &"garages",
		"needs_reaction": true,
		"resolve_label": "Odszukaj Wigry 3 za garażami (bez kosztu!)",
		"cost_key": "",
		"cost_amount": 0,
		"resolve_trust": 11,
		"resolve_rival": -5,
		"resolve_suspicion": 0.0,
		"ignore_trust": -8,
		"ignore_rival": 5,
		"ignore_text": "Rower Wigry 3 nie został odnaleziony przed zmrokiem (Zaufanie -8).",
	},
	&"day5_star_delivery": {
		"id": &"day5_star_delivery",
		"type": &"delivery",
		"severity": &"high",
		"title": "Ciężarówka Star 200 pod sklepem!",
		"description": "Pod pawilon zajechał dostawczy Star z dodatkową skrzynią towaru! Pomóż przy rozładunku przy Mięsnym.",
		"location_id": &"butcher_shop",
		"needs_reaction": true,
		"resolve_label": "Pomóż w rozładunku Stara (+2 Szynki, +5 Zaufania)",
		"cost_key": "",
		"cost_amount": 0,
		"reward_key": "meat",
		"reward_amount": 2,
		"resolve_trust": 5,
		"resolve_rival": -6,
		"resolve_suspicion": 2.0,
		"ignore_trust": -4,
		"ignore_rival": 8,
		"ignore_text": "Blok 16 pomógł kierowcy Stara zamiast nas (Rywal +8).",
	},
	&"day6_admin_check": {
		"id": &"day6_admin_check",
		"type": &"inspection",
		"severity": &"high",
		"title": "Kontrola administracji osiedlowej",
		"description": "Inspektor sprawdza porządek w piwnicy i klatkach Bloku 14. Udobruchaj go, zanim trafi na nasz powielacz!",
		"location_id": &"cellar_hq",
		"needs_reaction": true,
		"resolve_label": "Uporządkuj korytarz i poczęstuj kawą (-1 Mąka/kawa)",
		"cost_key": "flour",
		"cost_amount": 1,
		"resolve_trust": 6,
		"resolve_rival": 0,
		"resolve_suspicion": -14.0,
		"ignore_trust": -6,
		"ignore_rival": 6,
		"ignore_suspicion": 12.0,
		"ignore_text": "Inspektor sporządził notatkę z kontroli (+12 Podejrzeń, Zaufanie -6).",
	},
	&"day7_final_vote": {
		"id": &"day7_final_vote",
		"type": &"conflict",
		"severity": &"high",
		"title": "Zebranie mieszkańców na podwórku",
		"description": "Przy trzepaku zbierają się mieszkańcy przed wieczornym podsumowaniem tygodnia. Rozdaj ulotki i herbatę!",
		"location_id": &"courtyard",
		"needs_reaction": true,
		"resolve_label": "Przygotuj poczęstunek na podwórku (-1 Szynka)",
		"cost_key": "meat",
		"cost_amount": 1,
		"resolve_trust": 12,
		"resolve_rival": -10,
		"resolve_suspicion": -4.0,
		"ignore_trust": -5,
		"ignore_rival": 8,
		"ignore_text": "Blok 16 przejął mikrofon na podwórku (Rywal +8, Zaufanie -5).",
	},
}

var active_event: Dictionary = {}
var resolved_today := false
var dismissed_today := false
var _history: Array[StringName] = []


func reset() -> void:
	active_event = {}
	resolved_today = false
	dismissed_today = false
	_history.clear()


func set_event_by_id(event_id: StringName, day_number: int) -> Dictionary:
	resolved_today = false
	dismissed_today = false
	if EVENTS_CATALOG.has(event_id):
		active_event = (EVENTS_CATALOG[event_id] as Dictionary).duplicate(true)
		active_event["day"] = day_number
		if not _history.has(event_id):
			_history.append(event_id)
		return active_event
	return roll_for_day(day_number, 20.0, 25)


func roll_for_day(day_number: int, suspicion: float, rival_influence: int) -> Dictionary:
	resolved_today = false
	dismissed_today = false
	var keys := EVENTS_CATALOG.keys()
	var chosen_id: StringName = keys[(day_number - 1) % keys.size()]
	if suspicion >= 60.0 and not _history.has(&"day6_admin_check"):
		chosen_id = &"day6_admin_check"
	elif rival_influence >= 55 and not _history.has(&"day3_rival_poach"):
		chosen_id = &"day3_rival_poach"
	return set_event_by_id(chosen_id, day_number)


func has_unresolved_event() -> bool:
	return not active_event.is_empty() and bool(active_event.get("needs_reaction", false)) and not resolved_today and not dismissed_today


func get_status_text() -> String:
	if active_event.is_empty():
		return "BRAK"
	if resolved_today:
		return "ZAŁATWIONE"
	if dismissed_today:
		return "NIEZAŁATWIONE"
	return "WYMAGA REAKCJI"


func get_event_badge_text() -> String:
	if not has_unresolved_event():
		return ""
	match StringName(active_event.get("type", &"")):
		&"delivery":
			return "DOSTAWA!"
		&"breakdown":
			return "AWARIA!"
		&"inspection":
			return "KONTROLA!"
		&"lost_item":
			return "ZAGINIONE!"
		&"rival":
			return "BLOK 16!"
	return "WYDARZENIE!"


func to_dict() -> Dictionary:
	var hist: Array[String] = []
	for h in _history:
		hist.append(String(h))
	return {
		"event_id": String(active_event.get("id", "")),
		"day": int(active_event.get("day", 1)),
		"resolved_today": resolved_today,
		"dismissed_today": dismissed_today,
		"history": hist,
	}


func from_dict(d: Dictionary) -> void:
	_history.clear()
	for h in d.get("history", []):
		_history.append(StringName(String(h)))
	var eid := StringName(String(d.get("event_id", "")))
	var day_n := int(d.get("day", 1))
	if eid != &"" and EVENTS_CATALOG.has(eid):
		active_event = (EVENTS_CATALOG[eid] as Dictionary).duplicate(true)
		active_event["day"] = day_n
	else:
		active_event = {}
	resolved_today = bool(d.get("resolved_today", false))
	dismissed_today = bool(d.get("dismissed_today", false))
