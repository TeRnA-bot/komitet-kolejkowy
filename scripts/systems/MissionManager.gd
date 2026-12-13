class_name MissionManager
extends RefCounted
## Zarządza katalogiem misji, aktywnymi misjami dnia, przydziałem członków Komitetu
## oraz rozliczaniem wyników misji do raportu wieczornego.

const MISSION_PATHS := [
	"res://data/missions/mission_meat_queue.tres",
	"res://data/missions/mission_elevator_repair.tres",
	"res://data/missions/mission_neighbor_conflict.tres",
	"res://data/missions/mission_grocery_queue.tres",
	"res://data/missions/mission_heating_repair.tres",
	"res://data/missions/mission_rival_dispute.tres",
]

var all_missions: Array[MissionData] = []
var today_missions: Array[MissionData] = []
## mission_id -> &"available" | &"done_success" | &"done_fail"
var mission_status: Dictionary = {}
## mission_id -> Array[StringName] przydzielonych członków Komitetu (z porannego planowania)
var assigned_members: Dictionary = {}
## Zestawienie wydarzeń i wyników dzisiejszego dnia do ekranu podsumowania wieczornego
var today_log: Array[Dictionary] = []
## Aktualnie rozgrywana misja
var active_mission: MissionData = null


func load_catalog() -> void:
	all_missions.clear()
	for p in MISSION_PATHS:
		var m := load(p) as MissionData
		if m != null:
			all_missions.append(m)
		else:
			push_error("Nie udało się wczytać misji: %s" % p)


func reset() -> void:
	if all_missions.is_empty():
		load_catalog()
	today_missions.clear()
	mission_status.clear()
	assigned_members.clear()
	today_log.clear()
	active_mission = null


func prepare_day(day_number: int) -> void:
	if all_missions.is_empty():
		load_catalog()
	today_missions.clear()
	mission_status.clear()
	assigned_members.clear()
	today_log.clear()
	active_mission = null

	if day_number == 1:
		# Dzień 1 zawsze zawiera 3 kluczowe, różnorodne misje z planu (Kolejka, Winda, Konflikt)
		for mid in [&"mission_meat_queue", &"mission_elevator_repair", &"mission_neighbor_conflict"]:
			var m := _find_by_id(mid)
			if m != null:
				_add_today_mission(m)
	else:
		# Kolejne dni rotują misje dnia 2+ i powracające dostawy
		var day2_ids := [&"mission_grocery_queue", &"mission_heating_repair", &"mission_rival_dispute"]
		var chosen := day2_ids if (day_number % 2 == 0) else [&"mission_meat_queue", &"mission_elevator_repair", &"mission_rival_dispute"]
		for mid in chosen:
			var m := _find_by_id(mid)
			if m != null:
				_add_today_mission(m)


func _add_today_mission(m: MissionData) -> void:
	today_missions.append(m)
	mission_status[m.id] = &"available"
	var defaults: Array[StringName] = []
	for rec in m.recommended_members:
		defaults.append(StringName(rec))
	assigned_members[m.id] = defaults


func _find_by_id(mid: StringName) -> MissionData:
	for m in all_missions:
		if m.id == mid:
			return m
	return null


func get_missions_at_location(loc_id: StringName) -> Array[MissionData]:
	var result: Array[MissionData] = []
	for m in today_missions:
		if m.location_id == loc_id:
			result.append(m)
	return result


func is_available(mid: StringName) -> bool:
	return mission_status.get(mid, &"") == &"available"


func get_status(mid: StringName) -> StringName:
	return mission_status.get(mid, &"available")


func get_assigned(mid: StringName) -> Array[StringName]:
	var arr: Array[StringName] = []
	if assigned_members.has(mid):
		for item in assigned_members[mid]:
			arr.append(StringName(item))
	return arr


func toggle_assigned(mid: StringName, member_id: StringName, max_count: int = 3) -> void:
	var list := get_assigned(mid)
	if list.has(member_id):
		if list.size() > 1:
			list.erase(member_id)
	else:
		if list.size() >= max_count:
			list.pop_front()
		list.append(member_id)
	assigned_members[mid] = list


func set_primary_member(mid: StringName, member_id: StringName) -> void:
	var list := get_assigned(mid)
	list.erase(member_id)
	list.push_front(member_id)
	assigned_members[mid] = list


func record_result(mission: MissionData, victory: bool, summary: String, details: Dictionary = {}) -> void:
	if mission != null:
		mission_status[mission.id] = &"done_success" if victory else &"done_fail"
	today_log.append({
		"title": mission.title if mission != null else details.get("title", "Zadanie"),
		"victory": victory,
		"summary": summary,
		"details": details,
	})
	active_mission = null


func count_completed_today() -> int:
	var count := 0
	for mid in mission_status:
		if mission_status[mid] != &"available":
			count += 1
	return count
