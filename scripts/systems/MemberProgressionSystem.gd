class_name MemberProgressionSystem
extends RefCounted
## System rozwoju 5 postaci Komitetu Osiedlowego:
## doświadczenie (XP), 3 poziomy rozwoju, odblokowywane umiejętności wpływające na misje
## oraz status dostępności (Dostępny / Przydzielony / Odpoczywający / Niedostępny).

enum Status { AVAILABLE, ASSIGNED, RESTING, UNAVAILABLE }

const MAX_LEVEL := 3
const XP_THRESHOLDS := [0, 30, 75] # Poz 1: 0, Poz 2: 30 XP, Poz 3: 75 XP

const STATUS_NAMES := {
	Status.AVAILABLE: "Dostępny",
	Status.ASSIGNED: "Przydzielony",
	Status.RESTING: "Odpoczywa",
	Status.UNAVAILABLE: "Niedostępny",
}

const PERKS := {
	&"grandma": [
		{"level": 1, "name": "Znajomości na klatce", "desc": "Sprawdzony tank w kolejce i mediator w sporach."},
		{"level": 2, "name": "Żelazna cierpliwość", "desc": "+20 maks. Cierpliwości w kolejce, -6 dodatkowego Napięcia w dialogach."},
		{"level": 3, "name": "Autorytet osiedla", "desc": "+5 dodatkowego Zaufania mieszkańców po każdej wygranej misji z Babcią."},
	],
	&"cousin": [
		{"level": 1, "name": "Spod lady", "desc": "Lista społeczna w kolejce i szybki handel."},
		{"level": 2, "name": "Cichy interes", "desc": "-2 Podejrzeń przy Liście społecznej i wymianach barterowych."},
		{"level": 3, "name": "Znajomy magazynier", "desc": "+1 dodatkowa sztuka towaru po wygranej misji kolejkowej."},
	],
	&"kid": [
		{"level": 1, "name": "Przez piwnicę", "desc": "Szybkie dostawy herbaty i skróty przez bloki."},
		{"level": 2, "name": "Szybkie nogi", "desc": "+10 dodatkowej Cierpliwości z herbaty przez piwnicę i -4s odnowienia."},
		{"level": 3, "name": "Oczy i uszy bloku", "desc": "Poranny zwiad zawsze bez podejrzeń i daje +1 dodatkowy Materiał."},
	],
	&"uncle": [
		{"level": 1, "name": "Uprawnienia SEP", "desc": "Schemat kolejności kroków i 0 kosztu części w naprawach."},
		{"level": 2, "name": "Złota rączka", "desc": "+1 dodatkowy margines błędu w naprawach i 0 kosztu materiałów."},
		{"level": 3, "name": "Weteran administracji", "desc": "-5 Podejrzeń i +4 Zaufania po ukończeniu misji z Wujkiem."},
	],
	&"neighbor": [
		{"level": 1, "name": "Składany stołek", "desc": "+1 darmowy stołek w kolejce i 0 kosztu materiałów w naprawach."},
		{"level": 2, "name": "Solidne zaplecze", "desc": "Stołek w kolejce stoi 45s (zamiast 30s) i daje +1 darmowy termos."},
		{"level": 3, "name": "Kwatermistrz bloku", "desc": "+1 Część zamienna po każdej wygranej misji z Sąsiadem."},
	],
}

## member_id (StringName) -> {xp: int, level: int, status: Status, assigned_mission: StringName}
var state: Dictionary = {}


func reset(members: Array[MemberData]) -> void:
	state.clear()
	for m in members:
		state[m.id] = {
			"xp": 0,
			"level": 1,
			"status": Status.AVAILABLE,
			"assigned_mission": &"",
		}


func ensure_member(member_id: StringName) -> void:
	if not state.has(member_id):
		state[member_id] = {"xp": 0, "level": 1, "status": Status.AVAILABLE, "assigned_mission": &""}


func get_xp(member_id: StringName) -> int:
	ensure_member(member_id)
	return int(state[member_id]["xp"])


func get_level(member_id: StringName) -> int:
	ensure_member(member_id)
	return int(state[member_id]["level"])


func get_next_level_xp(member_id: StringName) -> int:
	var lvl := get_level(member_id)
	if lvl >= MAX_LEVEL:
		return XP_THRESHOLDS[MAX_LEVEL - 1]
	return XP_THRESHOLDS[lvl]


func get_status(member_id: StringName) -> Status:
	ensure_member(member_id)
	return int(state[member_id]["status"]) as Status


func get_status_name(member_id: StringName) -> String:
	return String(STATUS_NAMES.get(get_status(member_id), "Dostępny"))


func get_assigned_mission(member_id: StringName) -> StringName:
	ensure_member(member_id)
	return StringName(state[member_id]["assigned_mission"])


func is_available_for(member_id: StringName, mission_id: StringName) -> bool:
	var st := get_status(member_id)
	if st == Status.AVAILABLE:
		return true
	if st == Status.ASSIGNED and get_assigned_mission(member_id) == mission_id:
		return true
	return false


func set_assigned(member_id: StringName, mission_id: StringName) -> void:
	ensure_member(member_id)
	state[member_id]["status"] = Status.ASSIGNED
	state[member_id]["assigned_mission"] = mission_id


func release_assignment(member_id: StringName) -> void:
	ensure_member(member_id)
	if state[member_id]["status"] == Status.ASSIGNED:
		state[member_id]["status"] = Status.AVAILABLE
		state[member_id]["assigned_mission"] = &""


func is_resting(member_id: StringName) -> bool:
	return get_status(member_id) == Status.RESTING


func wake_from_rest(member_id: StringName) -> void:
	ensure_member(member_id)
	if state[member_id]["status"] == Status.RESTING:
		state[member_id]["status"] = Status.AVAILABLE
		state[member_id]["assigned_mission"] = &""


func set_resting(member_id: StringName) -> void:
	ensure_member(member_id)
	state[member_id]["status"] = Status.RESTING
	state[member_id]["assigned_mission"] = &""


func set_unavailable(member_id: StringName) -> void:
	ensure_member(member_id)
	state[member_id]["status"] = Status.UNAVAILABLE
	state[member_id]["assigned_mission"] = &""


## Nowy dzień budzi odpoczywających i czyści stare przydziały.
func refresh_for_new_day() -> void:
	for mid in state:
		state[mid]["status"] = Status.AVAILABLE
		state[mid]["assigned_mission"] = &""


## Przyznaje XP i zwraca info o ewentualnym awansie poziomu.
func add_xp(member_id: StringName, amount: int) -> Dictionary:
	ensure_member(member_id)
	var before_lvl := int(state[member_id]["level"])
	state[member_id]["xp"] = maxi(0, int(state[member_id]["xp"]) + amount)
	var xp := int(state[member_id]["xp"])
	var new_lvl := before_lvl
	for i in range(XP_THRESHOLDS.size() - 1, -1, -1):
		if xp >= XP_THRESHOLDS[i]:
			new_lvl = maxi(new_lvl, i + 1)
			break
	new_lvl = mini(new_lvl, MAX_LEVEL)
	state[member_id]["level"] = new_lvl
	var perk_name := ""
	if new_lvl > before_lvl:
		var perks := get_unlocked_perks(member_id)
		if not perks.is_empty():
			perk_name = String(perks[perks.size() - 1]["name"])
	return {
		"xp_gained": amount,
		"level": new_lvl,
		"leveled_up": new_lvl > before_lvl,
		"new_perk": perk_name,
	}


func get_unlocked_perks(member_id: StringName) -> Array[Dictionary]:
	var lvl := get_level(member_id)
	var out: Array[Dictionary] = []
	for p in PERKS.get(member_id, []):
		if int(p["level"]) <= lvl:
			out.append(p)
	return out


func get_all_perks(member_id: StringName) -> Array:
	return PERKS.get(member_id, [])


func to_dict() -> Dictionary:
	var out := {}
	for mid in state:
		var s: Dictionary = state[mid]
		out[String(mid)] = {
			"xp": int(s["xp"]),
			"level": int(s["level"]),
			"status": int(s["status"]),
			"assigned_mission": String(s["assigned_mission"]),
		}
	return out


func from_dict(d: Dictionary) -> void:
	state.clear()
	for k in d:
		var v: Dictionary = d[k]
		state[StringName(k)] = {
			"xp": int(v.get("xp", 0)),
			"level": clampi(int(v.get("level", 1)), 1, MAX_LEVEL),
			"status": clampi(int(v.get("status", 0)), 0, 3) as Status,
			"assigned_mission": StringName(String(v.get("assigned_mission", ""))),
		}
