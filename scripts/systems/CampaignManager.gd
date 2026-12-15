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
		"theme": "Dzień zaopatrzenia i zebrania",
		"title": "Dzień 1 – Pierwsze zebranie Komitetu",
		"intro": "Jesień 1984. W Bloku mieszkalnym nr 14 stanęła winda, a spółdzielnia zapowiedziała kontrolę przed zimą. Czas zwołać Komitet, zdobyć zapasy i pokazać mieszkańcom, że potrafimy działać.",
		"mission_ids": [&"mission_meat_queue", &"mission_elevator_repair", &"mission_neighbor_conflict"],
		"available_minigames": [&"meeting_seating", &"cargo_logistics", &"pewex_budget"],
		"event_id": &"day1_cellar_door",
	},
	{
		"day": 2,
		"theme": "Dzień awarii i opału",
		"title": "Dzień 2 – Woda w piwnicy",
		"intro": "Nad ranem mży deszcz, a z pionu w Siedzibie Komitetu w piwnicy leje się woda! Mokną kartony z zapasami. Trzeba natychmiast zatamować wyciek i zwieźć węgiel do składu.",
		"mission_ids": [&"mission_water_leak", &"mission_grocery_queue", &"mission_drying_room_conflict"],
		"available_minigames": [&"pipe_repair", &"coal_transport", &"radio_unitra"],
		"event_id": &"day2_pipes_leak",
	},
	{
		"day": 3,
		"theme": "Dzień ogrzewania i łączności",
		"title": "Dzień 3 – Problemy z ogrzewaniem",
		"intro": "Mglisty, zimny poranek. W Węźle cieplnym – kotłowni spadło ciśnienie i kaloryfery w Bloku nr 14 stygną! Tymczasem Poczta ma stos pism, a pod Społem czeka mieszany transport Żuka.",
		"mission_ids": [&"mission_heating_repair", &"mission_sugar_queue", &"mission_rival_dispute"],
		"available_minigames": [&"heating_control", &"post_office", &"cargo_logistics"],
		"event_id": &"day3_rival_poach",
	},
	{
		"day": 4,
		"theme": "Dzień śledztwa i mieszkańców",
		"title": "Dzień 4 – Zaginiony Wigry 3",
		"intro": "Z podwórka zniknął składak Wigry 3 syna Pani Halinki! Dzieciak z trzepaka rusza na śledztwo po osiedlu, a w świetlicy czekają kartki żywnościowe i nasłuch Radia Unitra.",
		"mission_ids": [&"mission_wigry_investigation", &"mission_tp_queue", &"mission_garage_conflict"],
		"available_minigames": [&"wigry_investigation", &"ration_cards", &"radio_unitra"],
		"event_id": &"day4_missing_bike",
	},
	{
		"day": 5,
		"theme": "Dzień wielkiej dostawy i opału",
		"title": "Dzień 5 – Wielka dostawa",
		"intro": "W ulewie pod Sklep mięsny zajeżdża ciężarówka Star 200 z największym rzutem towaru przed zimą! Trzeba opanować trudny załadunek Żuka, transport węgla i zakupy w Pewexie.",
		"mission_ids": [&"mission_big_delivery_queue", &"mission_transformer_repair", &"mission_manager_talks"],
		"available_minigames": [&"cargo_logistics", &"coal_transport", &"pewex_budget"],
		"event_id": &"day5_star_delivery",
	},
	{
		"day": 6,
		"theme": "Dzień kontroli administracji",
		"title": "Dzień 6 – Kontrola administracji",
		"intro": "Pierwszy śnieg! Inspektor Krawczyk z Administracji spółdzielni mieszkaniowej wchodzi na obchód Bloku nr 14. Przeprowadź kontrolę, dopilnuj poczty i ogrzewania!",
		"mission_ids": [&"mission_admin_inspection", &"mission_panel_repair", &"mission_inspector_conflict"],
		"available_minigames": [&"inspection_audit", &"post_office", &"heating_control"],
		"event_id": &"day6_admin_check",
	},
	{
		"day": 7,
		"theme": "Dzień finałowych przygotowań do zimy",
		"title": "Dzień 7 – Wielkie zebranie i podsumowanie",
		"intro": "Siódmy dzień kampanii „Zima idzie”! Mieszkańcy ocenią stan techniczny budynku, sprawiedliwość przydziałów i dorobek obu Komitetów podczas finałowego zebrania.",
		"mission_ids": [&"mission_final_assembly", &"mission_final_queue", &"mission_clubroom_repair"],
		"available_minigames": [&"meeting_seating", &"ration_cards", &"radio_unitra"],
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
var daily_minigame_rotation: Dictionary = {} # "ch_day" -> Array[String] (zapisana rotacja!)
var campaign_seed: int = 198401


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
	daily_minigame_rotation.clear()
	campaign_seed = 198400 + (Time.get_ticks_msec() % 8999) + 1
	ensure_rotation_for_day(day_number)


func get_day_key(day_num: int = -1, chapter_num: int = -1) -> String:
	var d := day_number if day_num < 0 else day_num
	var ch := current_chapter if chapter_num < 0 else chapter_num
	return "ch%d_d%d" % [ch, d]


func ensure_rotation_for_day(day_num: int = -1) -> Array[StringName]:
	var d := day_number if day_num < 0 else day_num
	var key := get_day_key(d, current_chapter)
	if not daily_minigame_rotation.has(key):
		var sc := get_day_script(d)
		var arr: Array[String] = []
		for m in sc.get("available_minigames", []):
			arr.append(String(m))
		daily_minigame_rotation[key] = arr
	var out: Array[StringName] = []
	for s in daily_minigame_rotation[key]:
		out.append(StringName(String(s)))
	return out


func is_minigame_in_today_rotation(mg_id: StringName) -> bool:
	return ensure_rotation_for_day(day_number).has(mg_id)


func get_day_theme(day_num: int = -1) -> String:
	return String(get_day_script(day_num).get("theme", "Dzień życia osiedla"))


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
		"daily_minigame_rotation": daily_minigame_rotation.duplicate(true),
		"campaign_seed": campaign_seed,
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
	daily_minigame_rotation = d.get("daily_minigame_rotation", {}).duplicate(true) if d.get("daily_minigame_rotation") is Dictionary else {}
	campaign_seed = int(d.get("campaign_seed", 198401))
	ensure_rotation_for_day(day_number)
