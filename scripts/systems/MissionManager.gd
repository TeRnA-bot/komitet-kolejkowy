class_name MissionManager
extends RefCounted
## Katalog misji dla całej 7-dniowej kampanii (6 zasobów .tres + dynamiczne misje Dni 2–7),
## bezkonfliktowe przydzielanie członków Komitetu (1 postać = maks. 1 aktywna misja!)
## oraz rozliczanie wyników do wieczornego raportu.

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
var mission_status: Dictionary = {}      # StringName -> &"available" | &"done_success" | &"done_fail"
var assigned_members: Dictionary = {}    # StringName -> Array[StringName]
var today_log: Array[Dictionary] = []
var active_mission: MissionData = null


func load_catalog() -> void:
	all_missions.clear()
	for p in MISSION_PATHS:
		var m := load(p) as MissionData
		if m != null:
			all_missions.append(m)
		else:
			push_error("Nie udało się wczytać misji: %s" % p)
	_register_extended_campaign_missions()


func _register_extended_campaign_missions() -> void:
	# Unikalne misje dla Dni 2–7 kampanii Rozdziału I (korzystają z 3 silników minigier)
	_add_runtime_mission(&"mission_drying_room_conflict", "Spór o klucz do suszarni", &"block_flats",
			MissionData.MissionType.CONFLICT, 2, &"noisy_radio", "",
			"Dwie sąsiadki pokłóciły się o grafik prania w suszarni na parterze.",
			PackedStringArray(["grandma", "neighbor"]), "materials", 1, 13, -7)

	_add_runtime_mission(&"mission_sugar_queue", "Bitwa o cukier i masło", &"grocery_shop",
			MissionData.MissionType.QUEUE, 3, &"", "res://data/levels/level_02_grocery_supply.tres",
			"W Spożywczym rzucili masło i cukier – Blok 16 już ustawia swoją kolejkę!",
			PackedStringArray(["grandma", "cousin", "kid"]), "flour", 3, 14, -8)

	_add_runtime_mission(&"mission_garage_gate_repair", "Zacięta brama garażowa", &"garages",
			MissionData.MissionType.REPAIR, 3, &"elevator", "",
			"Zablokowała się brama wspólnego garażu, w którym stoją zapasy węgla i części.",
			PackedStringArray(["uncle", "neighbor"]), "parts", 2, 15, -9)

	_add_runtime_mission(&"mission_tp_queue", "Dostawa papieru toaletowego", &"grocery_shop",
			MissionData.MissionType.QUEUE, 4, &"", "res://data/levels/level_02_grocery_supply.tres",
			"Rarytas tygodnia! Ludzie biegną z sąsiednich ulic po sznurki papieru.",
			PackedStringArray(["grandma", "cousin", "kid"]), "flour", 4, 15, -8)

	_add_runtime_mission(&"mission_intercom_repair", "Naprawa domofonu i roweru", &"repair_point",
			MissionData.MissionType.REPAIR, 4, &"heating", "",
			"Trzeba zlutować domofon przy wejściu do klatki oraz wycentrować koło w Wigry 3.",
			PackedStringArray(["uncle", "kid"]), "parts", 2, 15, -8)

	_add_runtime_mission(&"mission_garage_conflict", "Kłótnia o miejsce pod garażem", &"garages",
			MissionData.MissionType.CONFLICT, 4, &"noisy_radio", "",
			"Właściciel Malucha zastawił wjazd sąsiadowi z Nysą – emocje sięgają zenitu.",
			PackedStringArray(["grandma", "uncle"]), "materials", 1, 14, -8)

	_add_runtime_mission(&"mission_big_delivery_queue", "Wielki rzut szynki ze Stara", &"butcher_shop",
			MissionData.MissionType.QUEUE, 5, &"", "res://data/levels/level_01_meat_delivery.tres",
			"Ciężarówka Star 200 przywiozła największą dostawę tygodnia – wielka akcja Komitetu (2 AP)!",
			PackedStringArray(["grandma", "cousin", "kid"]), "meat", 5, 20, -12, 2)

	_add_runtime_mission(&"mission_transformer_repair", "Awaria zasilania pawilonu", &"repair_point",
			MissionData.MissionType.REPAIR, 5, &"elevator", "",
			"W ulewie zaiskrzyło w rozdzielnicy przy sklepie – jeśli zgaśnie prąd, zamkną chłodnie!",
			PackedStringArray(["uncle", "neighbor"]), "materials", 2, 16, -10)

	_add_runtime_mission(&"mission_manager_talks", "Rozmowa z kierowniczką", &"butcher_shop",
			MissionData.MissionType.CONFLICT, 5, &"rival_committee", "",
			"Blok 16 doniósł na nasz Komitet kierowniczce sklepu – czas obronić naszą reputację.",
			PackedStringArray(["grandma", "cousin"]), "meat", 2, 15, -9)

	_add_runtime_mission(&"mission_winter_queue", "Zimowa dostawa przed kontrolą", &"butcher_shop",
			MissionData.MissionType.QUEUE, 6, &"", "res://data/levels/level_01_meat_delivery.tres",
			"W śnieżycy ludzie marzną pod mięsnym – gorące termosy będą dziś na wagę złota!",
			PackedStringArray(["grandma", "cousin", "kid"]), "meat", 3, 15, -8)

	_add_runtime_mission(&"mission_panel_repair", "Pilny remont instalacji klatki", &"block_flats",
			MissionData.MissionType.REPAIR, 6, &"heating", "",
			"Przed wizytą inspektora tablica bezpieczników na klatce musi działać bez zarzutu.",
			PackedStringArray(["uncle", "neighbor"]), "materials", 2, 16, -10)

	_add_runtime_mission(&"mission_inspector_conflict", "Mediacja z inspektorem", &"block_flats",
			MissionData.MissionType.CONFLICT, 6, &"rival_committee", "",
			"Inspektor administracji i dozorca spierają się o nasz nieformalny Komitet.",
			PackedStringArray(["uncle", "grandma"]), "parts", 1, 16, -10)

	_add_runtime_mission(&"mission_final_queue", "Finałowa dostawa świąteczna", &"butcher_shop",
			MissionData.MissionType.QUEUE, 7, &"", "res://data/levels/level_01_meat_delivery.tres",
			"Ostatnia wielka dostawa przed zebraniem osiedla – zapewnij zaopatrzenie dla całego bloku!",
			PackedStringArray(["grandma", "cousin", "kid"]), "meat", 4, 18, -10)

	_add_runtime_mission(&"mission_clubroom_repair", "Uruchomienie świetlicy na zebranie", &"block_flats",
			MissionData.MissionType.REPAIR, 7, &"elevator", "",
			"W świetlicy osiedlowej nie działa nagłośnienie i grzejniki – bez tego zebranie się nie odbędzie.",
			PackedStringArray(["uncle", "neighbor"]), "materials", 2, 16, -9)

	_add_runtime_mission(&"mission_final_assembly", "Wielkie zebranie Bloku 14 i 16", &"courtyard",
			MissionData.MissionType.CONFLICT, 7, &"rival_committee", "",
			"Finałowa debata sąsiedzka! Przekonaj mieszkańców, który Komitet lepiej dba o osiedle.",
			PackedStringArray(["grandma", "cousin"]), "flour", 2, 20, -12)


func _add_runtime_mission(id: StringName, title: String, loc: StringName, mtype: MissionData.MissionType,
		min_day: int, sub_scenario: StringName, level_path: String, summary: String,
		recs: PackedStringArray, reward_key: String, reward_amt: int, r_trust: int, p_trust: int, ap_cost: int = 1) -> void:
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
	if mtype == MissionData.MissionType.REPAIR:
		m.repair_scenario_id = sub_scenario
	elif mtype == MissionData.MissionType.CONFLICT:
		m.conflict_scenario_id = sub_scenario
	m.reward_goods_key = reward_key
	m.reward_goods_amount = reward_amt
	m.reward_trust = r_trust
	m.penalty_trust = p_trust
	all_missions.append(m)


func reset() -> void:
	if all_missions.is_empty():
		load_catalog()
	today_missions.clear()
	mission_status.clear()
	assigned_members.clear()
	today_log.clear()
	active_mission = null


## Przygotowuje misje dnia i automatycznie przydziela BEZKONFLIKTOWY skład początkowy
## (każdy członek Komitetu może być przydzielony najwyżej do jednej misji!).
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

	# Rozdziel wstępny, bezkonfliktowy skład (każda postać maks. w 1 misji!)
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


## Bezkonfliktowe przypinanie/odpinanie postaci do misji z walidacją dostępności.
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
			return {"ok": false, "message": "Konflikt składu! Ta osoba jest już przydzielona do: „%s”. Najpierw ją tam zwolnij." % other_name}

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
	for idx in range(d.get("today_ids", []).size()):
		var raw_id = d["today_ids"][idx]
		var m := find_by_id(StringName(String(raw_id)))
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
