class_name CampaignManager
extends RefCounted
## 7-dniowa kampania „ZIMA IDZIE” (Jesień 1984) z wyraźnym ciągiem fabularnym
## oraz pamięcią konsekwencji między dniami (story_flags).

const CHAPTER_1_DAYS := 7

const CHAPTERS := [
	{
		"number": 1,
		"roman": "I",
		"title": "Zima idzie",
		"description": "Jesień 1984 roku. Blok mieszkalny nr 14 ma coraz więcej usterek, a spółdzielnia zapowiedziała kontrolę techniczną. Przygotuj budynek i mieszkańców do zimy, zanim Blok nr 16 przejmie osiedle.",
		"goal": "Doprowadź Stan Techniczny Budynku ≥ 65, Zaufanie ≥ 60 i zdaj Kontrolę Administracji.",
	},
	{
		"number": 2,
		"roman": "II",
		"title": "Każdy zna każdego",
		"description": "Po zdanej kontroli jesiennej rozwijamy sieć sąsiedzką w sąsiednich blokach 18 i 20.",
		"goal": "Wykup wszystkie ulepszenia i utrzymaj Stan Techniczny oraz Zaufanie powyżej 75.",
	},
	{
		"number": 3,
		"roman": "III",
		"title": "Wielka kombinacja",
		"description": "Organizujemy logistykę i dostawy zimowe dla całej dzielnicy.",
		"goal": "Opanuj dostawy w całym sektorze przy Podejrzeniach poniżej 50.",
	},
	{
		"number": 4,
		"roman": "IV",
		"title": "Święta idą!",
		"description": "Wielki finał przed świętami — spokojna zima w całym Bloku nr 14.",
		"goal": "Zostań legendarnym Komitetem Osiedlowym.",
	},
]

const DAY_SCRIPTS := [
	{
		"day": 1,
		"title": "Dzień 1 – Pierwsze zebranie Komitetu",
		"intro": "Jesień 1984. W Bloku mieszkalnym nr 14 stanęła winda, a spółdzielnia zapowiedziała kontrolę przed zimą. Czas zwołać Komitet, zdobyć zapasy i pokazać mieszkańcom, że potrafimy działać.",
		"mission_ids": [&"mission_meat_queue", &"mission_elevator_repair", &"mission_neighbor_conflict"],
		"event_id": &"day1_cellar_door",
	},
	{
		"day": 2,
		"title": "Dzień 2 – Woda w piwnicy",
		"intro": "Nad ranem mży deszcz, a z pionu w Siedzibie Komitetu w piwnicy leje się woda! Mokną kartony z zapasami. Trzeba natychmiast zatamować wyciek, zanim podmyje fundamenty.",
		"mission_ids": [&"mission_water_leak", &"mission_grocery_queue", &"mission_drying_room_conflict"],
		"event_id": &"day2_pipes_leak",
	},
	{
		"day": 3,
		"title": "Dzień 3 – Problemy z ogrzewaniem",
		"intro": "Mglisty, zimny poranek. W Węźle cieplnym – kotłowni spadło ciśnienie i kaloryfery w Bloku nr 14 stygną! Tymczasem Blok nr 16 próbuje podkupić naszych fachowców.",
		"mission_ids": [&"mission_heating_repair", &"mission_sugar_queue", &"mission_rival_dispute"],
		"event_id": &"day3_rival_poach",
	},
	{
		"day": 4,
		"title": "Dzień 4 – Zaginiony Wigry 3",
		"intro": "Z podwórka zniknął składak Wigry 3 syna Pani Halinki! Dzieciak z trzepaka rusza na śledztwo po osiedlu — porozmawiaj z mieszkańcami, przeanalizuj tropy i odzyskaj rower.",
		"mission_ids": [&"mission_wigry_investigation", &"mission_tp_queue", &"mission_garage_conflict"],
		"event_id": &"day4_missing_bike",
	},
	{
		"day": 5,
		"title": "Dzień 5 – Wielka dostawa",
		"intro": "W ulewie pod Sklep mięsny zajeżdża ciężarówka Star 200 z największym rzutem towaru przed zimą! Jednocześnie w rozdzielnicy przy pawilonie iskrzy od wilgoci.",
		"mission_ids": [&"mission_big_delivery_queue", &"mission_transformer_repair", &"mission_manager_talks"],
		"event_id": &"day5_star_delivery",
	},
	{
		"day": 6,
		"title": "Dzień 6 – Kontrola administracji",
		"intro": "Pierwszy śnieg! Inspektor Krawczyk z Administracji spółdzielni mieszkaniowej wchodzi na obchód Bloku nr 14. Przeprowadź kontrolę, dopnij instalację i obron nasz Komitet!",
		"mission_ids": [&"mission_admin_inspection", &"mission_panel_repair", &"mission_inspector_conflict"],
		"event_id": &"day6_admin_check",
	},
	{
		"day": 7,
		"title": "Dzień 7 – Wielkie zebranie i podsumowanie",
		"intro": "Siódmy dzień kampanii „Zima idzie”! Mieszkańcy czterech bloków ocenią stan techniczny naszego budynku, zapasy na zimę oraz dorobek obu Komitetów.",
		"mission_ids": [&"mission_final_assembly", &"mission_final_queue", &"mission_clubroom_repair"],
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
var story_flags: Dictionary = {} # StringName -> bool (pamięć skutków między dniami!)


func reset() -> void:
	day_number = 1
	current_chapter = 1
	completed_missions_total = 0
	failed_missions_total = 0
	dismissed_events_total = 0
	chapter_1_completed = false
	chapter_1_summary_shown = false
	failure_consequences.clear()
	story_flags.clear()


func set_flag(flag: StringName, val: bool = true) -> void:
	if flag != &"":
		story_flags[flag] = val


func has_flag(flag: StringName) -> bool:
	return bool(story_flags.get(flag, false))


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
	var base: Dictionary = DAY_SCRIPTS[(d - 1) % DAY_SCRIPTS.size()].duplicate(true)
	base["day"] = d
	base["title"] = "Dzień %d – Osiedle w Rozdziale %s" % [d, get_chapter_info().get("roman", "II")]
	return base


func should_show_chapter_1_summary() -> bool:
	return day_number >= CHAPTER_1_DAYS and not chapter_1_summary_shown


func evaluate_achievements(resident_trust: int, rival_influence: int, suspicion: float, upgrades_count: int, building_cond: int = 50) -> Array[String]:
	var out: Array[String] = []
	if building_cond >= 75:
		out.append("GOTOWI NA ZIMĘ — Stan Techniczny Budynku przekroczył 75/100")
	if has_flag(&"wigry_found"):
		out.append("DETEKTYW Z TRZEPAKA — odzyskano rower Wigry 3 Pani Halinki")
	if has_flag(&"inspection_passed"):
		out.append("PROTOKÓŁ BEZ ZASTRZEŻEŃ — zdano Kontrolę Administracji")
	if failed_missions_total == 0 and completed_missions_total >= 5:
		out.append("BEZ SKAZY — zero nieudanych misji przez cały tydzień")
	if resident_trust >= 75:
		out.append("ZAUFANY KOMITET — poparcie mieszkańców przekroczyło 75%")
	if rival_influence <= 30:
		out.append("LIDER DZIELNICY — zdominowano konkurencję z Bloku nr 16")
	if suspicion <= 35.0:
		out.append("CICHOCIEMNA PIWNICA — utrzymano niskie Podejrzenia (≤35)")
	if upgrades_count >= 2:
		out.append("GOSPODARNE OSIEDLE — zrealizowano co najmniej 2 ulepszenia")
	if out.is_empty():
		out.append("ZIMA PRZETRWANA — Komitet Bloku nr 14 utrzymał działalność")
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
	var fl := {}
	for k in story_flags:
		fl[String(k)] = bool(story_flags[k])
	return {
		"day_number": day_number,
		"current_chapter": current_chapter,
		"completed_missions_total": completed_missions_total,
		"failed_missions_total": failed_missions_total,
		"dismissed_events_total": dismissed_events_total,
		"chapter_1_completed": chapter_1_completed,
		"chapter_1_summary_shown": chapter_1_summary_shown,
		"failure_consequences": failure_consequences.duplicate(),
		"story_flags": fl,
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
	story_flags.clear()
	var fl: Dictionary = d.get("story_flags", {})
	for k in fl:
		story_flags[StringName(k)] = bool(fl[k])
