class_name MinigameRewardSystem
extends RefCounted
## ETAP 2 (v0.9) – SYSTEM MAŁYCH, TEMATYCZNYCH NAGRÓD ZA MINIGRY.
## • Każda minigra ma unikalną nagrodę fabularno-mechaniczną zależną od poziomu wyniku
##   (PERFECT / SUCCESS / PARTIAL / FAIL — przy FAIL brak głównej nagrody!).
## • Gwarancja jednorazowości: nagroda nigdy nie jest przyznawana dwukrotnie wskutek ponownego
##   odczytu wyniku lub jednoczesnego uruchomienia misji i lokacji.
## • Obsługuje m.in. zaproszenie na darmowy obiad u Pani Halinki (jednorazowe wydarzenie wieczorne!)
##   oraz premię +2 Zaufania za wzorowe zebranie mieszkańców.

const REWARD_CATALOG := {
	&"pipe_repair": {
		"id": &"reward_halinka_dinner",
		"name": "Zaproszenie na domowy obiad u Pani Halinki",
		"desc": "Pani Halinka dowiedziała się o naprawie rury. Zaprasza całą ekipę na domowy obiad. Podobno zrobiła jeszcze kompot.",
		"min_tier": 1, # SUCCESS (1) lub PERFECT (0) — enum: PERFECT=0, SUCCESS=1, PARTIAL=2, FAIL=3
		"kind": &"evening_dinner",
		"icon": "res://assets/portraits/resident_halinka.png",
		"one_time_campaign": true,
		"perfect_extra_text": "Dodatkowo za wzorowe tempo: słoik kompotu i +1 Termos herbaty!",
	},
	&"meeting_seating": {
		"id": &"reward_meeting_harmony",
		"name": "Premia za wzorowe zebranie: +2 Zaufania",
		"desc": "Wszyscy lokatorzy wyszli z zebrania bez ani jednego sporu — na klatce chwalą organizację Komitetu.",
		"min_tier": 1,
		"kind": &"trust",
		"value": 2,
		"icon": "res://assets/icons/star.png",
		"one_time_campaign": false,
		"perfect_extra_text": "Dodatkowe uznanie za krótki czas obrad (+2 relacja z Halinką)!",
	},
	&"cargo_logistics": {
		"id": &"reward_cargo_bonus_parts",
		"name": "Dodatkowa partia materiałów z magazynu",
		"desc": "Magazynier docenił równe ułożenie skrzynek na pace Żuka i dorzucił paczkę zapasowych materiałów (+1 Materiały).",
		"min_tier": 1,
		"kind": &"resources",
		"res_key": "materials",
		"value": 1,
		"icon": "res://assets/sprites/cargo/crate_parts.png",
		"one_time_campaign": false,
		"perfect_extra_text": "Bonus za oszczędność czasu: +1 dodatkowa Część zamienna!",
	},
	&"coal_transport": {
		"id": &"reward_coal_reserve",
		"name": "Dodatkowa porcja opału na zimę",
		"desc": "Dozorca Kazimierz zsypał ekstra worki węgla do zapasowego zasobnika (+3 Stan Techniczny Budynku).",
		"min_tier": 2, # PARTIAL daje mniejszy bonus fabularny, SUCCESS/PERFECT pełny!
		"kind": &"building",
		"value": 3,
		"icon": "res://assets/sprites/cargo/coal_cart.png",
		"one_time_campaign": false,
		"perfect_extra_text": "Bez ani jednego rozsypanego worka: +2 dodatkowy Stan Techniczny!",
	},
	&"wigry_investigation": {
		"id": &"reward_wigry_gratitude",
		"name": "Wdzięczność Pani Halinki i pomoc mechanika",
		"desc": "Pani Halinka dziękuje za odzyskanie składaka, a Pan Mietek z warsztatu dorzuca gratisową część zamienną (+1 Część, +6 relacja z Mietkiem).",
		"min_tier": 1,
		"kind": &"wigry_package",
		"value": 1,
		"icon": "res://assets/portraits/resident_mietek.png",
		"one_time_campaign": true,
		"perfect_extra_text": "Bezbłędna dedukcja: +4 dodatkowa relacja z Panią Halinką!",
	},
	&"heating_control": {
		"id": &"reward_heating_efficiency",
		"name": "Równy ciąg w kotłowni (niższe zużycie opału)",
		"desc": "Ustabilizowane ciśnienie zmniejszyło zużycie węgla i poprawiło Stan Techniczny Budynku (+3 Stan Tech.).",
		"min_tier": 1,
		"kind": &"heating_bonus",
		"value": 3,
		"icon": "res://assets/icons/parts.png",
		"one_time_campaign": false,
		"perfect_extra_text": "Mistrzowskie wyregulowanie: +2 dodatkowy Stan Techniczny na jutro!",
	},
	&"radio_unitra": {
		"id": &"reward_radio_tip",
		"name": "Wskazówka z audycji Radia Unitra",
		"desc": "Odebrany komunikat lokalny zapisano w Kronice Komitetu — daje wczesne ostrzeżenie przed kolejnym wydarzeniem!",
		"min_tier": 2,
		"kind": &"radio_intel",
		"value": 1,
		"icon": "res://assets/icons/star.png",
		"one_time_campaign": false,
		"perfect_extra_text": "Krystaliczny odbiór: ujawniono dodatkową wskazówkę kampanii (+2 Zaufania)!",
	},
	&"ration_cards": {
		"id": &"reward_rations_fairness",
		"name": "Podziękowanie rodzin z Bloku nr 14 (+2 Zaufania)",
		"desc": "Sprawiedliwy podział kartek uciszył plotki na klatce (+2 Zaufania, +4 relacja z Halinką).",
		"min_tier": 1,
		"kind": &"rations_bonus",
		"value": 2,
		"icon": "res://assets/portraits/grandma.png",
		"one_time_campaign": false,
		"perfect_extra_text": "Wszystkie priorytety rodzinne spełnione: +3 relacja ze Stefanem!",
	},
	&"post_office": {
		"id": &"reward_post_contact",
		"name": "Zaufany kontakt na Poczcie Osiedlowej",
		"desc": "Listonosz Marek obiecał dawać znać wcześniej o pismach ze spółdzielni (+5 relacja z Markiem, wskazówka w Kronice).",
		"min_tier": 1,
		"kind": &"post_contact",
		"value": 5,
		"icon": "res://assets/portraits/resident_marek.png",
		"one_time_campaign": true,
		"perfect_extra_text": "Zero pomyłek na zmianie: +2 Zaufania wśród lokatorów!",
	},
	&"inspection_audit": {
		"id": &"reward_audit_commendation",
		"name": "Pochwała w protokole kontroli technicznej",
		"desc": "Inspektor Krawczyk wpisał pozytywną uwagę (+3 Stan Techniczny, -4 Podejrzeń).",
		"min_tier": 1,
		"kind": &"audit_bonus",
		"value": 3,
		"icon": "res://assets/portraits/resident_krawczyk.png",
		"one_time_campaign": true,
		"perfect_extra_text": "Komplet usterek usunięty wzorowo: +2 dodatkowy Stan Techniczny!",
	},
	&"pewex_budget": {
		"id": &"reward_pewex_rebate",
		"name": "Dyskretny rabat przy ladzie Pewexu",
		"desc": "Za sprawne zakupy Cinkciarz Waldek dorzucił rabat (+1 Bon Pekao).",
		"min_tier": 1,
		"kind": &"resources",
		"res_key": "pekao_bons",
		"value": 1,
		"icon": "res://assets/portraits/resident_cinkciarz.png",
		"one_time_campaign": false,
		"perfect_extra_text": "Idealny budżet: +4 relacja z Cinkciarzem Waldkiem!",
	},
}

## Rejestr już przyznanych nagród (klucz -> Dictionary z metadanymi) — zapobiega duplikatom!
var claimed_rewards: Dictionary = {}
## Jednorazowe wydarzenie wieczorne z naprawy rury (obiad u Pani Halinki)
var pending_dinner_invite: bool = false
var dinner_invite_used: bool = false
## Flagi aktywnych bonusów fabularnych
var active_bonuses: Dictionary = {}


func reset() -> void:
	claimed_rewards.clear()
	pending_dinner_invite = false
	dinner_invite_used = false
	active_bonuses.clear()


func has_claimed(claim_key: String) -> bool:
	return claimed_rewards.has(claim_key)


func has_pending_dinner_invite() -> bool:
	return pending_dinner_invite and not dinner_invite_used


func mark_dinner_invite_used() -> void:
	pending_dinner_invite = false
	dinner_invite_used = true


## Rozlicza i zwraca tematyczną nagrodę dla wyniku minigry (JEDNORAZOWO dla danego klucza!).
## tier: 0=PERFECT, 1=SUCCESS, 2=PARTIAL, 3=FAIL.
func evaluate_and_claim(minigame_id: StringName, tier: int, day_key: String, extra_meta: Dictionary = {}) -> Dictionary:
	# FAIL nigdy nie przyznaje głównej nagrody (3.3)!
	if tier >= 3 or not REWARD_CATALOG.has(minigame_id):
		return {"claimed": false, "reason": "no_reward_for_fail"}

	var def: Dictionary = REWARD_CATALOG[minigame_id]
	var min_tier: int = int(def.get("min_tier", 1))
	if tier > min_tier:
		# PARTIAL poniżej progu głównego -> drobna wzmianka bez pełnej nagrody
		if tier == 2:
			return {
				"claimed": false,
				"partial_note": "Częściowy sukces — sąsiedzi docenili wysiłek, lecz na pełną premię zabrakło precyzji.",
			}
		return {"claimed": false, "reason": "tier_too_low"}

	# Szczególny warunek dla Zebrania: wszystkie 5 reguł spełnione!
	if minigame_id == &"meeting_seating" and extra_meta.has("all_rules_met") and not bool(extra_meta["all_rules_met"]):
		return {"claimed": false, "reason": "not_all_rules"}

	var rid := String(def["id"])
	var is_once_campaign := bool(def.get("one_time_campaign", false))
	var claim_key := rid if is_once_campaign else ("%s@%s" % [rid, day_key])
	if claimed_rewards.has(claim_key):
		return {"claimed": false, "already_claimed": true, "reward_id": rid}

	var is_perfect := (tier == 0)
	var is_partial := (tier == 2)
	var kind: StringName = def["kind"]
	var effects: Dictionary = {}
	var bonus_line := String(def["name"])
	var desc_line := String(def["desc"])

	match kind:
		&"evening_dinner":
			pending_dinner_invite = true
			active_bonuses["halinka_dinner_unlocked"] = true
			if is_perfect:
				effects["thermos_delta"] = 1
		&"trust":
			effects["trust_delta"] = int(def.get("value", 2))
			if is_perfect:
				effects["npc_affinity"] = {&"halinka": 2}
		&"resources":
			var rk := String(def.get("res_key", "materials"))
			effects["res_key"] = rk
			effects["res_amount"] = int(def.get("value", 1))
			if is_perfect and minigame_id == &"cargo_logistics":
				effects["parts_delta"] = 1
			elif is_perfect and minigame_id == &"pewex_budget":
				effects["npc_affinity"] = {&"waldek_cinkciarz": 4}
		&"building":
			var bval := 1 if is_partial else int(def.get("value", 3))
			if is_perfect:
				bval += 2
			effects["building_delta"] = bval
		&"wigry_package":
			effects["parts_delta"] = 1
			effects["npc_affinity"] = {&"mietek": 6, &"halinka": (4 if is_perfect else 2)}
		&"heating_bonus":
			var hv := int(def.get("value", 3)) + (2 if is_perfect else 0)
			effects["building_delta"] = hv
			active_bonuses["heating_low_consumption"] = true
		&"radio_intel":
			active_bonuses["radio_intel_unlocked"] = true
			if is_perfect:
				effects["trust_delta"] = 2
			elif is_partial:
				bonus_line = "Fragment komunikatu z Radia Unitra"
				desc_line = "Przez szumy przebiła się część informacji — zapisano notatkę w Kronice."
		&"rations_bonus":
			effects["trust_delta"] = int(def.get("value", 2))
			effects["npc_affinity"] = {&"halinka": 4, &"stefan": (3 if is_perfect else 0)}
		&"post_contact":
			active_bonuses["post_office_contact"] = true
			effects["npc_affinity"] = {&"marek": int(def.get("value", 5))}
			if is_perfect:
				effects["trust_delta"] = 2
		&"audit_bonus":
			effects["building_delta"] = int(def.get("value", 3)) + (2 if is_perfect else 0)
			effects["suspicion_delta"] = -4.0

	var record := {
		"claimed": true,
		"claim_key": claim_key,
		"reward_id": rid,
		"minigame_id": String(minigame_id),
		"name": bonus_line,
		"description": desc_line,
		"perfect_extra": String(def.get("perfect_extra_text", "")) if is_perfect else "",
		"icon": String(def.get("icon", "res://assets/icons/star.png")),
		"tier": tier,
		"day_key": day_key,
		"effects": effects,
	}
	claimed_rewards[claim_key] = record.duplicate(true)
	return record


func get_claimed_count() -> int:
	return claimed_rewards.size()


func to_dict() -> Dictionary:
	return {
		"claimed_rewards": claimed_rewards.duplicate(true),
		"pending_dinner_invite": pending_dinner_invite,
		"dinner_invite_used": dinner_invite_used,
		"active_bonuses": active_bonuses.duplicate(true),
	}


func from_dict(d: Dictionary) -> void:
	reset()
	var cr = d.get("claimed_rewards", {})
	if cr is Dictionary:
		claimed_rewards = (cr as Dictionary).duplicate(true)
	pending_dinner_invite = bool(d.get("pending_dinner_invite", false))
	dinner_invite_used = bool(d.get("dinner_invite_used", false))
	var ab = d.get("active_bonuses", {})
	if ab is Dictionary:
		active_bonuses = (ab as Dictionary).duplicate(true)
