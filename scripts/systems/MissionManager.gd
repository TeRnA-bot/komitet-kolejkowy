class_name MissionManager
extends RefCounted
## Katalog misji kampanii „Zima idzie” (v0.4):
## 5 prawdziwych silników misji (Kolejka, Naprawa techniczna, Woda w piwnicy,
## Śledztwo/Kontrola administracji, Konflikt sąsiedzki), powiązanych ze Stanem Technicznym Budynku,
## indywidualnymi relacjami mieszkańców i pamięcią flag fabularnych.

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
var mission_status: Dictionary = {}
var assigned_members: Dictionary = {}
var today_log: Array[Dictionary] = []
var active_mission: MissionData = null


func load_catalog() -> void:
	all_missions.clear()
	for p in MISSION_PATHS:
		var m := load(p) as MissionData
		if m != null:
			_enrich_base_mission(m)
			all_missions.append(m)
		else:
			push_error("Nie udało się wczytać misji: %s" % p)
	_register_extended_campaign_missions()


func _enrich_base_mission(m: MissionData) -> void:
	match m.id:
		&"mission_meat_queue":
			m.resident_id = &"jadwiga"
			m.story_flag_win = &"day1_meat_ok"
		&"mission_elevator_repair":
			m.building_condition_reward = 14
			m.building_condition_penalty = -10
			m.resident_id = &"kazimierz"
			m.story_flag_win = &"elevator_fixed"
			m.story_flag_fail = &"elevator_ignored"
		&"mission_neighbor_conflict":
			m.resident_id = &"zdzislaw"
			m.story_flag_win = &"neighbors_reconciled"
		&"mission_grocery_queue":
			m.resident_id = &"jadwiga"
		&"mission_heating_repair":
			m.location_id = &"boiler_house"
			m.title = "Awaria w Węźle cieplnym – kotłowni"
			m.summary = "Spadło ciśnienie w kotłowni — przywróć ogrzewanie Bloku nr 14 przed mrozami!"
			m.building_condition_reward = 16
			m.building_condition_penalty = -12
			m.resident_id = &"kazimierz"
			m.story_flag_win = &"heating_fixed"
			m.story_flag_fail = &"heating_failed"
		&"mission_rival_dispute":
			m.resident_id = &"jadwiga"


func _register_extended_campaign_missions() -> void:
	# NOWA MINIGRA: Dzień 2 (Główna) — Woda w piwnicy!
	_add_runtime_mission(&"mission_water_leak", "Woda w piwnicy – ratowanie pionu", &"cellar_hq",
			MissionData.MissionType.WATER_LEAK, 2, &"cellar_pipe", "",
			"Pękła rura w piwnicy Bloku nr 14! Ocal kartony z zapasami, zakręć zawory i uszczelnij wyciek.",
			PackedStringArray(["uncle", "neighbor"]), "materials", 1, 15, -10, 1, 16, -14, &"leak_fixed", &"leak_worsened", &"kazimierz")

	# Dzień 2 opcjonalna — suszarnia
	_add_runtime_mission(&"mission_drying_room_conflict", "Spór o klucz do suszarni", &"drying_room",
			MissionData.MissionType.CONFLICT, 2, &"noisy_radio", "",
			"Sąsiadki spierają się o grafik suszenia prania przed jesienną słotą.",
			PackedStringArray(["grandma", "neighbor"]), "materials", 1, 12, -7, 1, 4, -2, &"", &"", &"halinka")

	# Dzień 3 opcjonalna — zakupy w Sklepie spożywczym
	_add_runtime_mission(&"mission_sugar_queue", "Bitwa o cukier i masło przed zimą", &"grocery_shop",
			MissionData.MissionType.QUEUE, 3, &"", "res://data/levels/level_02_grocery_supply.tres",
			"W Sklepie spożywczym rzucili masło i cukier — Blok nr 16 już zajmuje kolejkę!",
			PackedStringArray(["grandma", "cousin", "kid"]), "flour", 3, 14, -8, 1, 0, 0, &"", &"", &"jadwiga")

	# NOWA MINIGRA ŚLEDCZA: Dzień 4 (Główna) — Zaginiony rower Wigry 3!
	_add_runtime_mission(&"mission_wigry_investigation", "Zaginiony rower Wigry 3", &"courtyard",
			MissionData.MissionType.INVESTIGATION, 4, &"wigry_3", "",
			"Wyślij Dzieciaka po osiedlu: przepytaj Panią Halinkę, Pana Stefana i Zdzisława, skojarz tropy i odzyskaj rower!",
			PackedStringArray(["kid", "grandma"]), "parts", 2, 18, -10, 1, 4, 0, &"wigry_found", &"wigry_lost", &"halinka")

	_add_runtime_mission(&"mission_tp_queue", "Dostawa papieru i pieczywa", &"bakery",
			MissionData.MissionType.QUEUE, 4, &"", "res://data/levels/level_02_grocery_supply.tres",
			"Rarytas tygodnia przy Piekarni i pawilonie — kolejka ustawia się od świtu.",
			PackedStringArray(["grandma", "cousin", "kid"]), "flour", 4, 14, -8, 1, 0, 0, &"", &"", &"jadwiga")

	_add_runtime_mission(&"mission_garage_conflict", "Kłótnia o miejsce przy garażach", &"garages",
			MissionData.MissionType.CONFLICT, 4, &"noisy_radio", "",
			"Właściciel Malucha zastawił boks Zdzisławowi — emocje pod Garażami osiedlowymi sięgają zenitu.",
			PackedStringArray(["grandma", "uncle"]), "parts", 1, 13, -8, 1, 2, 0, &"", &"", &"zdzislaw")

	# Dzień 5 (Główna, 2 AP) — Wielka dostawa przed zimą
	_add_runtime_mission(&"mission_big_delivery_queue", "Wielka dostawa ze Stara 200", &"butcher_shop",
			MissionData.MissionType.QUEUE, 5, &"", "res://data/levels/level_01_meat_delivery.tres",
			"Ciężarówka Star 200 przywiozła największy rzut towaru jesieni — wielka akcja Komitetu (2 AP)!",
			PackedStringArray(["grandma", "cousin", "kid"]), "meat", 5, 20, -12, 2, 4, 0, &"big_delivery_ok", &"", &"jadwiga")

	_add_runtime_mission(&"mission_transformer_repair", "Awaria zasilania pawilonu", &"repair_point",
			MissionData.MissionType.REPAIR, 5, &"elevator", "",
			"W ulewie zaiskrzyło w rozdzielnicy przy Warsztacie — uratuj prąd w pawilonie!",
			PackedStringArray(["uncle", "neighbor"]), "materials", 2, 14, -9, 1, 12, -10, &"power_fixed", &"", &"mietek")

	_add_runtime_mission(&"mission_manager_talks", "Rozmowa z Kierowniczką Jadwigą", &"butcher_shop",
			MissionData.MissionType.CONFLICT, 5, &"rival_committee", "",
			"Blok nr 16 doniósł na nasz Komitet — obron naszą reputację przy Sklepie mięsnym.",
			PackedStringArray(["grandma", "cousin"]), "meat", 2, 14, -9, 1, 0, 0, &"", &"", &"jadwiga")

	# NOWA MISJA: Dzień 6 (Główna) — Kontrola administracji spółdzielni!
	_add_runtime_mission(&"mission_admin_inspection", "Kontrola administracji spółdzielni", &"housing_admin",
			MissionData.MissionType.INVESTIGATION, 6, &"admin_inspection", "",
			"Inspektor Krawczyk sprawdza Blok nr 14 przed zimą! Przydziel ekipę do klatki, kotłowni i piwnicy oraz obroń protokół.",
			PackedStringArray(["uncle", "grandma", "neighbor"]), "materials", 2, 18, -12, 1, 12, -12, &"inspection_passed", &"inspection_failed", &"krawczyk")

	_add_runtime_mission(&"mission_panel_repair", "Pilny remont instalacji klatki", &"block_flats",
			MissionData.MissionType.REPAIR, 6, &"heating", "",
			"Tablica bezpieczników w Bloku mieszkalnym nr 14 wymaga szybkiego przeglądu.",
			PackedStringArray(["uncle", "neighbor"]), "parts", 2, 14, -9, 1, 12, -8, &"", &"", &"kazimierz")

	_add_runtime_mission(&"mission_inspector_conflict", "Mediacja z Inspektorem Krawczykiem", &"housing_admin",
			MissionData.MissionType.CONFLICT, 6, &"rival_committee", "",
			"Inspektor spółdzielni i przedstawiciel Bloku nr 16 kwestionują nasz nieformalny Komitet.",
			PackedStringArray(["uncle", "grandma"]), "parts", 1, 15, -10, 1, 6, -6, &"", &"", &"krawczyk")

	# Dzień 7 — Wielkie zebranie i podsumowanie
	_add_runtime_mission(&"mission_final_assembly", "Wielkie zebranie mieszkańców osiedla", &"courtyard",
			MissionData.MissionType.CONFLICT, 7, &"rival_committee", "",
			"Finałowa debata na Podwórku i trzepaku! Przedstaw stan Bloku nr 14 przed zimą i przypieczętuj zwycięstwo.",
			PackedStringArray(["grandma", "cousin", "uncle"]), "flour", 2, 22, -14, 1, 8, -6, &"assembly_won", &"", &"halinka")

	_add_runtime_mission(&"mission_final_queue", "Finałowa dostawa zapasów na zimę", &"butcher_shop",
			MissionData.MissionType.QUEUE, 7, &"", "res://data/levels/level_01_meat_delivery.tres",
			"Ostatni rzut przed zimą — zaopatrz mieszkańców Bloku nr 14 na mrozy!",
			PackedStringArray(["grandma", "cousin", "kid"]), "meat", 4, 16, -10, 1, 0, 0, &"", &"", &"jadwiga")

	_add_runtime_mission(&"mission_clubroom_repair", "Ostatni przegląd grzejników i świetlicy", &"boiler_house",
			MissionData.MissionType.REPAIR, 7, &"elevator", "",
			"Doreguluj zawory przed wielkim zebraniem i nadchodzącymi mrozami.",
			PackedStringArray(["uncle", "neighbor"]), "materials", 2, 15, -9, 1, 14, -8, &"", &"", &"kazimierz")


func _add_runtime_mission(id: StringName, title: String, loc: StringName, mtype: MissionData.MissionType,
		min_day: int, sub_scenario: StringName, level_path: String, summary: String,
		recs: PackedStringArray, reward_key: String, reward_amt: int, r_trust: int, p_trust: int,
		ap_cost: int = 1, b_rew: int = 0, b_pen: int = 0, flag_w: StringName = &"", flag_f: StringName = &"", res_id: StringName = &"") -> void:
	if find_by_id(id) != null:
		return
	var m := MissionData.new()
	m.id = id
	m.title = title
	m.location_id = loc
	m.type = mtype
	m.min_day = min_day
	m.action_cost = ap_cost
	m.summary = summary
	m.briefing = summary
	m.recommended_members = recs
	m.queue_level_path = level_path
	if mtype == MissionData.MissionType.REPAIR or mtype == MissionData.MissionType.WATER_LEAK:
		m.repair_scenario_id = sub_scenario
	elif mtype == MissionData.MissionType.CONFLICT or mtype == MissionData.MissionType.INVESTIGATION:
		m.conflict_scenario_id = sub_scenario
	m.reward_goods_key = reward_key
	m.reward_goods_amount = reward_amt
	m.reward_trust = r_trust
	m.penalty_trust = p_trust
	m.building_condition_reward = b_rew
	m.building_condition_penalty = b_pen
	m.story_flag_win = flag_w
	m.story_flag_fail = flag_f
	m.resident_id = res_id
	all_missions.append(m)


func reset() -> void:
	if all_missions.is_empty():
		load_catalog()
	today_missions.clear()
	mission_status.clear()
	assigned_members.clear()
	today_log.clear()
	active_mission = null


func prepare_day(mission_ids: Array, progression: MemberProgressionSystem) -> void:
	if all_missions.is_empty():
		load_catalog()
	today_missions.clear()
	mission_status.clear()
	assigned_members.clear()
	today_log.clear()
	active_mission = null

	for idx in range(mission_ids.size()):
		var mid := StringName(mission_ids[idx])
		var m := find_by_id(mid)
		if m == null:
			continue
		m.is_main = (idx == 0)
		today_missions.append(m)
		mission_status[m.id] = &"available"
		assigned_members[m.id] = []

	for m in today_missions:
		var slots := 2 if m.type == MissionData.MissionType.QUEUE else 1
		var list: Array[StringName] = []
		for rec in m.recommended_members:
			var r_id := StringName(rec)
			if list.size() < slots and progression.is_available_for(r_id, m.id):
				list.append(r_id)
				progression.set_assigned(r_id, m.id)
		assigned_members[m.id] = list


func find_by_id(mid: StringName) -> MissionData:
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


func toggle_assigned(mid: StringName, member_id: StringName, progression: MemberProgressionSystem, max_count: int = 3) -> Dictionary:
	if not is_available(mid):
		return {"ok": false, "message": "Ta misja została już rozliczona."}
	var list := get_assigned(mid)
	if list.has(member_id):
		list.erase(member_id)
		progression.release_assignment(member_id)
		assigned_members[mid] = list
		return {"ok": true, "message": "Zwolniono postać z tej misji."}

	var st := progression.get_status(member_id)
	if st == MemberProgressionSystem.Status.RESTING:
		return {"ok": false, "message": "Ta postać odpoczywa po poprzednim zadaniu i wróci jutro rano."}
	if st == MemberProgressionSystem.Status.UNAVAILABLE:
		return {"ok": false, "message": "Ta postać jest obecnie niedostępna."}
	if st == MemberProgressionSystem.Status.ASSIGNED:
		var other_id := progression.get_assigned_mission(member_id)
		if other_id != mid:
			var other_m := find_by_id(other_id)
			var other_name := other_m.title if other_m != null else String(other_id)
			return {"ok": false, "message": "Konflikt składu! Ta osoba jest już przydzielona do: „%s”." % other_name}

	if list.size() >= max_count:
		var removed: StringName = list.pop_front()
		progression.release_assignment(removed)
	list.append(member_id)
	progression.set_assigned(member_id, mid)
	assigned_members[mid] = list
	return {"ok": true, "message": "Przydzielono postać do misji."}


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


func get_main_mission() -> MissionData:
	for m in today_missions:
		if m.is_main:
			return m
	return today_missions[0] if not today_missions.is_empty() else null


func is_main_mission_resolved() -> bool:
	var main_m := get_main_mission()
	if main_m == null:
		return true
	return get_status(main_m.id) != &"available"


func get_optional_progress() -> Vector2i:
	var done := 0
	var total := 0
	var main_m := get_main_mission()
	for m in today_missions:
		if main_m != null and m.id == main_m.id:
			continue
		total += 1
		if get_status(m.id) != &"available":
			done += 1
	return Vector2i(done, total)


func has_active_delivery_at(loc_id: StringName) -> bool:
	for m in today_missions:
		if m.location_id == loc_id and m.type == MissionData.MissionType.QUEUE and is_available(m.id):
			return true
	return false


func to_dict() -> Dictionary:
	var ids: Array[String] = []
	for m in today_missions:
		ids.append(String(m.id))
	var statuses := {}
	for k in mission_status:
		statuses[String(k)] = String(mission_status[k])
	var assigns := {}
	for k in assigned_members:
		var arr: Array[String] = []
		for mid in assigned_members[k]:
			arr.append(String(mid))
		assigns[String(k)] = arr
	return {
		"today_ids": ids,
		"mission_status": statuses,
		"assigned_members": assigns,
		"today_log": today_log.duplicate(true),
	}


func from_dict(d: Dictionary) -> void:
	if all_missions.is_empty():
		load_catalog()
	today_missions.clear()
	mission_status.clear()
	assigned_members.clear()
	active_mission = null
	var today_raw: Array = d.get("today_ids", [])
	for idx in range(today_raw.size()):
		var m := find_by_id(StringName(String(today_raw[idx])))
		if m != null:
			m.is_main = (idx == 0)
			today_missions.append(m)
	var st_map: Dictionary = d.get("mission_status", {})
	for k in st_map:
		mission_status[StringName(k)] = StringName(String(st_map[k]))
	var as_map: Dictionary = d.get("assigned_members", {})
	for k in as_map:
		var arr: Array[StringName] = []
		for mid in as_map[k]:
			arr.append(StringName(String(mid)))
		assigned_members[StringName(k)] = arr
	today_log.clear()
	for entry in d.get("today_log", []):
		if entry is Dictionary:
			today_log.append(entry)
