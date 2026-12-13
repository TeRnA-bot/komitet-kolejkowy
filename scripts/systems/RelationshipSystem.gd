class_name RelationshipSystem
extends RefCounted
## Zaufanie mieszkańców osiedla, relacje członków Komitetu oraz wpływy Konkurencyjnego Komitetu.

const MIN_VAL := 0
const MAX_VAL := 100

var resident_trust: int = 50
var rival_influence: int = 25
var member_trust: Dictionary = {} # StringName -> int


func reset(members: Array[MemberData]) -> void:
	resident_trust = 50
	rival_influence = 25
	member_trust.clear()
	for m in members:
		member_trust[m.id] = m.base_trust


func change_resident_trust(delta: int) -> int:
	var before := resident_trust
	resident_trust = clampi(resident_trust + delta, MIN_VAL, MAX_VAL)
	return resident_trust - before


func change_rival_influence(delta: int) -> int:
	var before := rival_influence
	rival_influence = clampi(rival_influence + delta, MIN_VAL, MAX_VAL)
	return rival_influence - before


func get_member_trust(member_id: StringName) -> int:
	return int(member_trust.get(member_id, 50))


func change_member_trust(member_id: StringName, delta: int) -> int:
	var before := get_member_trust(member_id)
	var after := clampi(before + delta, MIN_VAL, MAX_VAL)
	member_trust[member_id] = after
	return after - before


func get_trust_tier_name() -> String:
	if resident_trust >= 80:
		return "Wzór dzielnicy"
	if resident_trust >= 60:
		return "Zaufany Komitet"
	if resident_trust >= 40:
		return "Ostrożna sympatia"
	if resident_trust >= 20:
		return "Narzekania na klatce"
	return "Kryzys zaufania"


func get_rival_status_text() -> String:
	if rival_influence >= 70:
		return "Blok 16 przejmuje osiedle!"
	if rival_influence >= 45:
		return "Rywal depcze po piętach"
	return "Blok 16 trzyma dystans"


func to_dict() -> Dictionary:
	var mt := {}
	for k in member_trust:
		mt[String(k)] = int(member_trust[k])
	return {
		"resident_trust": resident_trust,
		"rival_influence": rival_influence,
		"member_trust": mt,
	}


func from_dict(d: Dictionary) -> void:
	resident_trust = clampi(int(d.get("resident_trust", 50)), MIN_VAL, MAX_VAL)
	rival_influence = clampi(int(d.get("rival_influence", 25)), MIN_VAL, MAX_VAL)
	member_trust.clear()
	var mt: Dictionary = d.get("member_trust", {})
	for k in mt:
		member_trust[StringName(k)] = clampi(int(mt[k]), MIN_VAL, MAX_VAL)
