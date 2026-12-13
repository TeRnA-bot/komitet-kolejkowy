class_name CampaignManager
extends RefCounted
## 7-dniowa kampania Rozdziału I oraz struktura czterech rozdziałów fabularnych.
## Każdy z 7 dni ma własne wprowadzenie fabularne, niepowtarzalny zestaw zadań i wydarzenie.

const CHAPTER_1_DAYS := 7

const CHAPTERS := [
	{
		"number": 1,
		"roman": "I",
		"title": "Tu się mieszka, tu się kombinuje",
		"description": "Siedem kluczowych dni formowania Komitetu w Bloku 14 – od pierwszego zebrania po wielkie głosowanie dzielnicy.",
		"goal": "Przetrwaj 7 dni, utrzymaj Zaufanie ≥ 60 i wygraj rywalizację z Blokiem 16.",
	},
	{
		"number": 2,
		"roman": "II",
		"title": "Każdy zna każdego",
		"description": "Rozwijamy relacje na sąsiednich ulicach, ulepszamy zaplecze i rozszerzamy działalność Komitetu.",
		"goal": "Wykup wszystkie ulepszenia osiedla i utrzymaj Zaufanie powyżej 75%.",
	},
	{
		"number": 3,
		"roman": "III",
		"title": "Wielka kombinacja",
		"description": "Organizujemy większe dostawy i logistykę dla całej dzielnicy.",
		"goal": "Opanuj dostawy w całym sektorze przy Podejrzeniach poniżej 50.",
	},
	{
		"number": 4,
		"roman": "IV",
		"title": "Święta idą!",
		"description": "Wielki finał przed świętami – szynka, pralka Frania i spokojna wigilia.",
		"goal": "Zostań legendarnym Komitetem Osiedlowym.",
	},
]

const DAY_SCRIPTS := [
	{
		"day": 1,
		"title": "Dzień 1 – Pierwsze zebranie",
		"intro": "W piwnicy Bloku 14 zapłonęła żarówka. Mieszkańcy mają dość pustych półek, zepsutej windy i kłótni na klatce – czas pokazać, że Komitet potrafi działać.",
		"mission_ids": [&"mission_meat_queue", &"mission_elevator_repair", &"mission_neighbor_conflict"],
		"event_id": &"day1_rival_rumor",
	},
	{
		"day": 2,
		"title": "Dzień 2 – Awaria na osiedlu",
		"intro": "Nad ranem zaczął mżyć deszcz. W pionie B padło światło i ogrzewanie, w piwnicy kapie z rury, a do Spożywczego rzucili partię mąki i kawy.",
		"mission_ids": [&"mission_grocery_queue", &"mission_heating_repair", &"mission_drying_room_conflict"],
		"event_id": &"day2_pipes_leak",
	},
	{
		"day": 3,
		"title": "Dzień 3 – Konkurencyjny Komitet",
		"intro": "Gęsta mgła spowiła bloki. Konkurencyjny Komitet z Bloku 16 próbuje przejąć listę pod sklepem i podkupić naszego fachowca!",
		"mission_ids": [&"mission_sugar_queue", &"mission_garage_gate_repair", &"mission_rival_dispute"],
		"event_id": &"day3_rival_poach",
	},
	{
		"day": 4,
		"title": "Dzień 4 – Zaginiony Wigry 3",
		"intro": "Chmury się rozeszły, ale na podwórku wrze: zniknął składak Wigry 3 syna Pani Halinki, pod garażami wrze spór, a do kiosku i sklepu rzucili papier toaletowy.",
		"mission_ids": [&"mission_tp_queue", &"mission_intercom_repair", &"mission_garage_conflict"],
		"event_id": &"day4_missing_bike",
	},
	{
		"day": 5,
		"title": "Dzień 5 – Wielka dostawa",
		"intro": "Leje jak z cebra, ale pod pawilon zajeżdża dostawczy Star 200! Wielki rzut deficytowych towarów, podczas gdy transformator przy sklepie grozi awarią.",
		"mission_ids": [&"mission_big_delivery_queue", &"mission_transformer_repair", &"mission_manager_talks"],
		"event_id": &"day5_star_delivery",
	},
	{
		"day": 6,
		"title": "Dzień 6 – Kontrola administracji",
		"intro": "Prószy wczesny śnieg, a po osiedlu krąży inspektor z administracji dzielnicowej. Trzeba szybko naprawić instalację, zaopatrzyć blok i załagodzić kontrolę.",
		"mission_ids": [&"mission_winter_queue", &"mission_panel_repair", &"mission_inspector_conflict"],
		"event_id": &"day6_admin_check",
	},
	{
		"day": 7,
		"title": "Dzień 7 – Wielkie zebranie",
		"intro": "Siódmy dzień próby! Wieczorem mieszkańcy Bloku 14 i 16 ocenią dorobek obu Komitetów. Dopnij ostatnie sprawy i przypieczętuj zwycięstwo naszego osiedla!",
		"mission_ids": [&"mission_final_queue", &"mission_clubroom_repair", &"mission_final_assembly"],
		"event_id": &"day7_final_vote",
	},
]

var day_number: int = 1
var current_chapter: int = 1
var completed_missions_total: int = 0
var failed_missions_total: int = 0
var dismissed_events_total: int = 0
var chapter_1_completed: bool = false
var chapter_1_summary_shown: bool = false
var failure_consequences: Array[String] = []


func reset() -> void:
	day_number = 1
	current_chapter = 1
	completed_missions_total = 0
	failed_missions_total = 0
	dismissed_events_total = 0
	chapter_1_completed = false
	chapter_1_summary_shown = false
	failure_consequences.clear()


func record_failure_consequence(note: String) -> void:
	if note != "" and not failure_consequences.has(note):
		failure_consequences.append(note)


func get_display_day_in_chapter() -> int:
	if current_chapter == 1:
		return clampi(day_number, 1, CHAPTER_1_DAYS)
	return day_number


func is_chapter_1_final_day() -> bool:
	return current_chapter == 1 and day_number >= CHAPTER_1_DAYS


func get_day_script(day_num: int = -1) -> Dictionary:
	var d := day_number if day_num < 0 else day_num
	if d >= 1 and d <= DAY_SCRIPTS.size():
		return DAY_SCRIPTS[d - 1]
	# Po Dniu 7 (tryb Rozdziału II+) – rotacja scenariuszy z opisem kolejnego dnia
	var base: Dictionary = DAY_SCRIPTS[(d - 1) % DAY_SCRIPTS.size()].duplicate(true)
	base["day"] = d
	base["title"] = "Dzień %d – Osiedle w Rozdziale %s" % [d, get_chapter_info().get("roman", "II")]
	return base


func should_show_chapter_1_summary() -> bool:
	return day_number >= CHAPTER_1_DAYS and not chapter_1_summary_shown


func evaluate_achievements(resident_trust: int, rival_influence: int, suspicion: float, upgrades_count: int) -> Array[String]:
	var out: Array[String] = []
	if failed_missions_total == 0 and completed_missions_total >= 5:
		out.append("BEZ SKAZY — zero nieudanych misji przez cały tydzień")
	if resident_trust >= 75:
		out.append("ZAUFANY KOMITET — poparcie mieszkańców przekroczyło 75%")
	if rival_influence <= 30:
		out.append("LIDER DZIELNICY — zdominowano konkurencję z Bloku 16")
	if suspicion <= 35.0:
		out.append("CICHOCIEMNA PIWNICA — utrzymano niskie Podejrzenia (≤35)")
	if upgrades_count >= 2:
		out.append("GOSPODARNE OSIEDLE — zrealizowano co najmniej 2 ulepszenia")
	if out.is_empty():
		out.append("PIERWSZY TYDZIEŃ PRZETRWANY — Komitet Bloku 14 utrzymał działalność")
	return out


func mark_chapter_1_completed() -> void:
	chapter_1_completed = true
	chapter_1_summary_shown = true
	if current_chapter < 2:
		current_chapter = 2


func advance_day(resident_trust: int, upgrades_count: int) -> String:
	day_number += 1
	var note := ""
	if day_number > CHAPTER_1_DAYS and current_chapter == 1:
		current_chapter = 2
		chapter_1_completed = true
		note = "Rozpoczynasz Rozdział II: „Każdy zna każdego”!"
	elif current_chapter == 2 and upgrades_count >= 3 and resident_trust >= 78:
		current_chapter = 3
		note = "Awans do Rozdziału III: „Wielka kombinacja”!"
	return note


func get_chapter_info(chapter_num: int = -1) -> Dictionary:
	var num := current_chapter if chapter_num < 0 else chapter_num
	var idx := clampi(num - 1, 0, CHAPTERS.size() - 1)
	return CHAPTERS[idx]


func to_dict() -> Dictionary:
	return {
		"day_number": day_number,
		"current_chapter": current_chapter,
		"completed_missions_total": completed_missions_total,
		"failed_missions_total": failed_missions_total,
		"dismissed_events_total": dismissed_events_total,
		"chapter_1_completed": chapter_1_completed,
		"chapter_1_summary_shown": chapter_1_summary_shown,
		"failure_consequences": failure_consequences.duplicate(),
	}


func from_dict(d: Dictionary) -> void:
	day_number = maxi(1, int(d.get("day_number", 1)))
	current_chapter = clampi(int(d.get("current_chapter", 1)), 1, CHAPTERS.size())
	completed_missions_total = maxi(0, int(d.get("completed_missions_total", 0)))
	failed_missions_total = maxi(0, int(d.get("failed_missions_total", 0)))
	dismissed_events_total = maxi(0, int(d.get("dismissed_events_total", 0)))
	chapter_1_completed = bool(d.get("chapter_1_completed", false))
	chapter_1_summary_shown = bool(d.get("chapter_1_summary_shown", false))
	failure_consequences.clear()
	for fc in d.get("failure_consequences", []):
		failure_consequences.append(String(fc))
