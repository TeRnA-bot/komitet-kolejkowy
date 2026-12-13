extends Node
## Autoload: jedyne źródło prawdy o stanie kampanii osiedlowej i bieżącej misji.
## Wersja 0.2: integruje pogodę (WeatherSystem), porę dnia (TimeOfDaySystem),
## rozwój i dostępność 5 postaci (MemberProgressionSystem), 7-dniową kampanię,
## pełną serializację pod SaveSystem oraz osobną regulację głośności muzyki/SFX.

signal suspicion_changed(value: float, tier: int)
signal trust_changed(value: int)
signal resources_changed
signal state_changed
signal alarm_triggered
signal weather_or_time_changed

const MAX_SUSPICION := 100.0
const MIN_ACTIONS_PER_DAY := 2
const CANON_YEAR := 1984
const DEFAULT_LEVEL := "res://data/levels/level_01_meat_delivery.tres"
const SETTINGS_PATH := "user://settings.cfg"

const MEMBER_PATHS := [
	"res://data/members/grandma.tres",
	"res://data/members/cousin.tres",
	"res://data/members/kid.tres",
	"res://data/members/uncle.tres",
	"res://data/members/neighbor.tres",
]

const UPGRADE_PATHS := [
	"res://data/upgrades/cellar_reno.tres",
	"res://data/upgrades/workshop_order.tres",
	"res://data/upgrades/block_shortcut.tres",
	"res://data/upgrades/bulletin_board.tres",
]

# --- Systemy strategiczne ---
var resources := ResourceSystem.new()
var relationships := RelationshipSystem.new()
var progression := MemberProgressionSystem.new()
var campaign := CampaignManager.new()
var missions := MissionManager.new()
var random_events := RandomEventSystem.new()
var weather := WeatherSystem.new()
var time_of_day := TimeOfDaySystem.new()

var members: Array[MemberData] = []
var upgrades: Array[UpgradeData] = []
var unlocked_upgrades: Array[StringName] = []

# --- Cykl dnia ---
var run_active := false
var campaign_mode := false
var current_phase: StringName = &""
var morning_ap: int = 3
var morning_ap_max: int = 3
var day_ap: int = 3
var day_ap_max: int = 3
var actions_spent_today: int = 0
var visited_side_actions: Array[StringName] = []
var morning_notes: Array[String] = []
var evening_report: Dictionary = {}
var last_xp_gains: Array[String] = []

# --- Stan współdzielony z minigrą kolejki ---
var level: LevelData
var suspicion := 15.0
var thermoses := 2
var stools := 1
var queue_lists := 2
var scouted := false
var alarm_penalty_pending := false
var last_result: Dictionary = {}
var settings := {
	"fullscreen": false,
	"music_volume": 0.65,
	"sfx_volume": 0.80,
	"bus_master": 0.90,
	"bus_ambience": 0.72,
	"bus_vehicles": 0.78,
	"bus_npc": 0.75,
	"bus_sfx": 0.80,
	"bus_ui": 0.80,
	"bus_music": 0.55,
	"traffic_density": 1,
	"debug_paths": false,
}

var _phase_snapshot: Dictionary = {}


func _ready() -> void:
	_load_static_catalogs()
	_load_settings()
	apply_settings()


func _load_static_catalogs() -> void:
	members.clear()
	for p in MEMBER_PATHS:
		var m := load(p) as MemberData
		if m != null:
			members.append(m)
	upgrades.clear()
	for p in UPGRADE_PATHS:
		var u := load(p) as UpgradeData
		if u != null:
			upgrades.append(u)
	missions.load_catalog()


func get_member(member_id: StringName) -> MemberData:
	for m in members:
		if m.id == member_id:
			return m
	return null


func has_upgrade(upgrade_id: StringName) -> bool:
	return unlocked_upgrades.has(upgrade_id)


func get_upgrade(upgrade_id: StringName) -> UpgradeData:
	for u in upgrades:
		if u.id == upgrade_id:
			return u
	return null


# --- Start nowej kampanii osiedlowej -----------------------------------------

func start_new_campaign() -> void:
	if members.is_empty():
		_load_static_catalogs()
	campaign_mode = true
	run_active = true
	unlocked_upgrades.clear()
	resources.reset()
	relationships.reset(members)
	progression.reset(members)
	campaign.reset()
	missions.reset()
	random_events.reset()
	weather.reset()
	time_of_day.reset()

	suspicion = 15.0
	thermoses = 2
	stools = 1
	queue_lists = 2
	scouted = false
	alarm_penalty_pending = false
	last_result = {}
	evening_report = {}
	last_xp_gains.clear()
	level = load(DEFAULT_LEVEL) as LevelData

	_prepare_current_day()
	resources_changed.emit()
	suspicion_changed.emit(suspicion, get_suspicion_tier())
	trust_changed.emit(relationships.resident_trust)
	weather_or_time_changed.emit()
	state_changed.emit()


## Zgodność wsteczna dla samodzielnego uruchomienia DayPhase / Szybkiej kolejki.
func start_new_run(level_path: String = DEFAULT_LEVEL) -> void:
	if members.is_empty():
		_load_static_catalogs()
	var loaded := load(level_path) as LevelData
	if loaded == null:
		push_error("Nie udało się wczytać poziomu: %s – używam wartości domyślnych." % level_path)
		loaded = LevelData.new()
	level = loaded
	campaign_mode = false
	weather.reset()
	progression.reset(members)
	suspicion = clampf(level.starting_suspicion, 0.0, MAX_SUSPICION)
	thermoses = maxi(level.default_thermoses, 0)
	stools = maxi(level.default_stools, 0)
	queue_lists = maxi(level.default_queue_lists, 0)
	scouted = false
	alarm_penalty_pending = false
	last_result = {}
	current_phase = &""
	_phase_snapshot = {}
	run_active = true
	resources_changed.emit()
	suspicion_changed.emit(suspicion, get_suspicion_tier())


func _prepare_current_day() -> void:
	var bonus_morning := 0
	var bonus_day := 0
	for uid in unlocked_upgrades:
		var u := get_upgrade(uid)
		if u != null:
			bonus_morning += u.bonus_morning_ap
			bonus_day += u.bonus_day_ap

	morning_ap_max = 3 + bonus_morning
	morning_ap = morning_ap_max
	day_ap_max = 3 + bonus_day
	day_ap = day_ap_max
	actions_spent_today = 0
	scouted = false
	visited_side_actions.clear()
	morning_notes.clear()
	last_xp_gains.clear()
	evening_report = {}

	# Budzi odpoczywających członków Komitetu na nowy dzień
	progression.refresh_for_new_day()

	# Pogoda i scenariusz dnia z 7-dniowej kampanii
	weather.set_for_day(campaign.day_number)
	var day_script := campaign.get_day_script()
	time_of_day.sync_with_cycle(&"morning", day_ap, day_ap_max)

	if alarm_penalty_pending:
		alarm_penalty_pending = false
		morning_ap = maxi(1, morning_ap - 1)
		morning_notes.append("Konsekwencja Alarmu 100%: kontrola na klatce zabrała 1 poranną akcję!")

	morning_notes.append("%s: %s" % [day_script.get("title", ""), day_script.get("intro", "")])
	morning_notes.append("Prognoza: %s — %s" % [weather.get_name_pl(), weather.get_effect_text()])

	missions.prepare_day(day_script.get("mission_ids", []), progression)
	var ev_id := StringName(day_script.get("event_id", &""))
	if ev_id != &"":
		random_events.set_event_by_id(ev_id, campaign.day_number)
	else:
		random_events.roll_for_day(campaign.day_number, suspicion, relationships.rival_influence)


func begin_phase(phase: StringName) -> void:
	current_phase = phase
	time_of_day.sync_with_cycle(phase, day_ap, day_ap_max)
	if AudioManager != null:
		if AudioManager.has_method("set_environment_audio"):
			AudioManager.set_environment_audio(weather.current_weather, time_of_day.current_period, phase)
		else:
			AudioManager.set_ambient_for_weather(weather.is_rainy())
	_phase_snapshot = {
		"suspicion": suspicion,
		"thermoses": thermoses,
		"stools": stools,
		"queue_lists": queue_lists,
		"scouted": scouted,
		"alarm_penalty_pending": alarm_penalty_pending,
	}
	weather_or_time_changed.emit()
	state_changed.emit()


func restore_phase_snapshot() -> void:
	if _phase_snapshot.is_empty():
		return
	suspicion = _phase_snapshot.get("suspicion", suspicion)
	thermoses = _phase_snapshot.get("thermoses", thermoses)
	stools = _phase_snapshot.get("stools", stools)
	queue_lists = _phase_snapshot.get("queue_lists", queue_lists)
	scouted = _phase_snapshot.get("scouted", scouted)
	alarm_penalty_pending = _phase_snapshot.get("alarm_penalty_pending", alarm_penalty_pending)
	resources_changed.emit()
	suspicion_changed.emit(suspicion, get_suspicion_tier())


# --- Akcje poranne w piwnicy -------------------------------------------------

func perform_morning_action(action_id: StringName) -> Dictionary:
	if morning_ap <= 0:
		return {"ok": false, "message": "Brak punktów czasu na kolejne przygotowania rano."}
	match action_id:
		&"print_list":
			morning_ap -= 1
			queue_lists += 1
			var susp_cost := 5.0 if progression.get_level(&"cousin") >= 2 else 7.0
			add_suspicion(susp_cost, "Drukowanie listy kolejkowej")
			var msg := "Wydrukowano listę kolejkową na powielaczu (+1 Lista, +%d Podejrzeń)." % int(susp_cost)
			morning_notes.append(msg)
			resources_changed.emit()
			state_changed.emit()
			return {"ok": true, "message": msg}
		&"make_thermos":
			if resources.get_amount("flour") < 1:
				return {"ok": false, "message": "Brak produktów (wymagane 1× Mąka i kawa na zaparzenie termosów)."}
			morning_ap -= 1
			resources.add("flour", -1)
			thermoses += 2
			var msg := "Przygotowano 2 gorące termosy z herbatą (-1 Mąka i kawa, +2 Termosy)."
			morning_notes.append(msg)
			resources_changed.emit()
			state_changed.emit()
			return {"ok": true, "message": msg}
		&"prep_stools":
			morning_ap -= 1
			stools += 1
			var msg := "Sąsiad sprawdził zawiasy i dorzucił dodatkowy składany stołek (+1 Stołek)."
			morning_notes.append(msg)
			resources_changed.emit()
			state_changed.emit()
			return {"ok": true, "message": msg}
		&"send_scout":
			if scouted:
				return {"ok": false, "message": "Dzieciak już dziś zrobił poranny zwiad po osiedlu."}
			morning_ap -= 1
			scouted = true
			var kid_lvl := progression.get_level(&"kid")
			resources.add("parts", 1)
			if kid_lvl >= 3:
				resources.add("materials", 1)
				var pro_msg := "Zwiad mistrza (Dzieciak Poz. 3)! Zero podejrzeń, znaleziono +1 Część i +1 Materiał."
				morning_notes.append(pro_msg)
				resources_changed.emit()
				state_changed.emit()
				return {"ok": true, "message": pro_msg}
			if suspicion >= 65.0:
				add_suspicion(5.0, "Zwiad zauważony")
				var warn_msg := "Dzieciak sprawdził dostawy (+1 Część), ale dozorca go zauważył (+5 Podejrzeń)."
				morning_notes.append(warn_msg)
				resources_changed.emit()
				state_changed.emit()
				return {"ok": true, "message": warn_msg}
			var ok_msg := "Zwiad udany! Dzieciak rozpoznał sytuację w sklepach i znalazł +1 Część za garażami."
			morning_notes.append(ok_msg)
			resources_changed.emit()
			state_changed.emit()
			return {"ok": true, "message": ok_msg}
	return {"ok": false, "message": "Nieznana akcja poranna."}


# --- Akcje na mapie osiedla i misje ------------------------------------------

func toggle_mission_member(mission_id: StringName, member_id: StringName, max_slots: int = 3) -> Dictionary:
	var res := missions.toggle_assigned(mission_id, member_id, progression, max_slots)
	state_changed.emit()
	return res


func start_mission(mission: MissionData) -> bool:
	if mission == null:
		return false
	if campaign_mode and not missions.is_available(mission.id):
		return false
	if campaign_mode and day_ap < mission.action_cost:
		return false
	missions.active_mission = mission
	if mission.type == MissionData.MissionType.QUEUE:
		var path := mission.queue_level_path if mission.queue_level_path != "" else DEFAULT_LEVEL
		var loaded := load(path) as LevelData
		level = loaded if loaded != null else LevelData.new()
		var assigned := missions.get_assigned(mission.id)
		if assigned.has(&"neighbor"):
			stools += 1
			if progression.get_level(&"neighbor") >= 2:
				thermoses += 1
			resources_changed.emit()
	return true


func complete_active_mission(victory: bool, summary: String, details: Dictionary = {}) -> Dictionary:
	var mission := missions.active_mission
	var trust_delta := 0
	var rival_delta := 0
	var goods_note := ""
	var xp_notes: Array[String] = []

	if mission != null:
		if campaign_mode:
			day_ap = maxi(0, day_ap - mission.action_cost)
			actions_spent_today += mission.action_cost
			time_of_day.sync_with_cycle(&"hub", day_ap, day_ap_max)

		var assigned := missions.get_assigned(mission.id)
		trust_delta = int(details.get("trust_delta", mission.reward_trust if victory else mission.penalty_trust))
		rival_delta = int(details.get("rival_delta", -5 if victory else 6))
		var extra_susp := float(details.get("suspicion_delta", 0.0))

		# Efekty poziomów rozwoju postaci (XP perki!)
		if victory:
			campaign.completed_missions_total += 1
			if assigned.has(&"grandma") and progression.get_level(&"grandma") >= 3:
				trust_delta += 5
			if assigned.has(&"uncle") and progression.get_level(&"uncle") >= 3:
				trust_delta += 4
				extra_susp -= 5.0
			if assigned.has(&"neighbor") and progression.get_level(&"neighbor") >= 3:
				resources.add("parts", 1)
				goods_note += "+1 Część (Sąsiad Poz.3) "
		else:
			campaign.failed_missions_total += 1
			campaign.record_failure_consequence("Dzień %d: niepowodzenie w misji „%s”." % [campaign.day_number, mission.title])

		relationships.change_resident_trust(trust_delta)
		relationships.change_rival_influence(rival_delta)

		# Doświadczenie (XP), awanse poziomów oraz status odpoczynku po misji!
		for i in range(assigned.size()):
			var mid: StringName = assigned[i]
			relationships.change_member_trust(mid, 6 if victory else -3)
			var xp_amt := (30 if mission.recommended_members.has(String(mid)) else 25) if victory else 10
			var xp_res := progression.add_xp(mid, xp_amt)
			var mem := get_member(mid)
			var mname := mem.short_name if mem != null else String(mid)
			if xp_res.get("leveled_up", false):
				var lv_txt := "%s awansuje na Poz. %d (%s)!" % [mname, int(xp_res["level"]), xp_res["new_perk"]]
				xp_notes.append(lv_txt)
				last_xp_gains.append(lv_txt)
			else:
				xp_notes.append("%s +%d XP" % [mname, xp_amt])
			# Pierwszy (główny) wykonawca misji odpoczywa do końca dnia, pozostali wracają do dyspozycji
			if i == 0:
				progression.set_resting(mid)
			else:
				progression.release_assignment(mid)

		if victory:
			if mission.type == MissionData.MissionType.QUEUE:
				var gained := int(details.get("goods_acquired", mission.reward_goods_amount))
				if assigned.has(&"cousin") and progression.get_level(&"cousin") >= 3:
					gained += 1
				if mission.reward_goods_key != "" and gained > 0:
					resources.add(mission.reward_goods_key, gained)
					goods_note += "+%d %s" % [gained, resources.label_of(mission.reward_goods_key)]
			elif mission.reward_goods_key != "" and mission.reward_goods_amount > 0:
				resources.add(mission.reward_goods_key, mission.reward_goods_amount)
				goods_note += "+%d %s" % [mission.reward_goods_amount, resources.label_of(mission.reward_goods_key)]

		if extra_susp != 0.0:
			add_suspicion(extra_susp, mission.title)

		var full_summary := summary
		var meta_parts: PackedStringArray = []
		if goods_note.strip_edges() != "":
			meta_parts.append(goods_note.strip_edges())
		meta_parts.append("Zaufanie %+d" % trust_delta)
		if not xp_notes.is_empty():
			meta_parts.append(", ".join(xp_notes))
		full_summary += " (%s)" % " · ".join(meta_parts)

		missions.record_result(mission, victory, full_summary, details)
		trust_changed.emit(relationships.resident_trust)
		resources_changed.emit()
		weather_or_time_changed.emit()
		state_changed.emit()

	last_result = details.duplicate()
	last_result["victory"] = victory
	last_result["summary"] = summary
	last_result["trust_delta"] = trust_delta
	last_result["rival_delta"] = rival_delta
	last_result["goods_note"] = goods_note.strip_edges()
	last_result["xp_notes"] = xp_notes
	return last_result


func resolve_random_event() -> Dictionary:
	if not random_events.has_unresolved_event():
		return {"ok": false, "message": "Nie ma dziś niezałatwionego wydarzenia."}
	if day_ap < 1:
		return {"ok": false, "message": "Brak Punktów Dnia na reakcję (zakończ dzień wieczorem)."}
	var ev := random_events.active_event
	var cost_key: String = ev.get("cost_key", "")
	var cost_amt: int = int(ev.get("cost_amount", 0))
	if cost_key != "" and cost_amt > 0:
		if resources.get_amount(cost_key) < cost_amt:
			return {"ok": false, "message": "Za mało zasobu: %s (potrzeba %d)." % [resources.label_of(cost_key), cost_amt]}
		resources.add(cost_key, -cost_amt)
	day_ap -= 1
	actions_spent_today += 1
	time_of_day.sync_with_cycle(&"hub", day_ap, day_ap_max)
	random_events.resolved_today = true

	var reward_key: String = ev.get("reward_key", "")
	var reward_amt: int = int(ev.get("reward_amount", 0))
	if reward_key != "" and reward_amt > 0:
		resources.add(reward_key, reward_amt)

	var t_delta: int = int(ev.get("resolve_trust", 5))
	var r_delta: int = int(ev.get("resolve_rival", 0))
	var s_delta: float = float(ev.get("resolve_suspicion", 0.0))
	relationships.change_resident_trust(t_delta)
	relationships.change_rival_influence(r_delta)
	if s_delta != 0.0:
		add_suspicion(s_delta, ev.get("title", "Wydarzenie"))
	var msg := "Załatwiono: %s (Zaufanie %+d, Rywal %+d)." % [ev.get("title", ""), t_delta, r_delta]
	missions.today_log.append({"title": ev.get("title", "Wydarzenie"), "victory": true, "summary": msg, "details": {}})
	trust_changed.emit(relationships.resident_trust)
	resources_changed.emit()
	weather_or_time_changed.emit()
	state_changed.emit()
	return {"ok": true, "message": msg}


func perform_location_side_action(loc_id: StringName) -> Dictionary:
	if visited_side_actions.has(loc_id):
		return {"ok": false, "message": "To miejsce zostało już dziś sprawdzone."}
	if day_ap < 1:
		return {"ok": false, "message": "Brak Punktów Dnia – wróć do piwnicy na rozliczenie wieczorne."}
	day_ap -= 1
	actions_spent_today += 1
	time_of_day.sync_with_cycle(&"hub", day_ap, day_ap_max)
	visited_side_actions.append(loc_id)
	var msg := ""
	match loc_id:
		&"kiosk":
			add_suspicion(-8.0, "Plotki w Kiosku Ruchu")
			relationships.change_resident_trust(4)
			msg = "Rozmowa przy Kiosku Ruchu uspokoiła plotki (-8 Podejrzeń, +4 Zaufania)."
		&"garages":
			resources.add("parts", 2)
			msg = "Wujek i Sąsiad przeszukali garaże: znaleziono bezpieczniki (+2 Części)."
		&"repair_point":
			resources.add("materials", 2)
			msg = "Zebrano listwy, kable i cement z punktu napraw (+2 Materiały)."
		&"playground":
			relationships.change_resident_trust(6)
			relationships.change_member_trust(&"kid", 6)
			progression.add_xp(&"kid", 10)
			msg = "Dzieciak zorganizował turniej w kapsle na placu zabaw (+6 Zaufania, Dzieciak +10 XP)."
		&"bus_stop":
			resources.add("flour", 1)
			add_suspicion(2.0, "Paczka z autobusu PKS")
			msg = "Kierowca PKS podrzucił paczkę od rodziny ze wsi (+1 Mąka i kawa)."
		&"grocery_shop":
			resources.add("flour", 1)
			msg = "Kierowniczka spożywczego odłożyła dla Komitetu worek mąki (+1 Mąka i kawa)."
		&"butcher_shop":
			add_suspicion(-4.0, "Rozmowa z kierowniczką")
			msg = "Babcia zamieniła słowo z kierowniczką mięsnego (-4 Podejrzeń)."
		&"rival_block":
			relationships.change_rival_influence(-6)
			add_suspicion(3.0, "Kontrpropaganda na Bloku 16")
			msg = "Sąsiedzi z Bloku 16 docenili naszą organizację (wpływy Rywala -6)."
		_:
			relationships.change_resident_trust(3)
			msg = "Krótki obchód po osiedlu (+3 Zaufania)."

	missions.today_log.append({"title": "Obchód osiedla", "victory": true, "summary": msg, "details": {}})
	trust_changed.emit(relationships.resident_trust)
	resources_changed.emit()
	weather_or_time_changed.emit()
	state_changed.emit()
	return {"ok": true, "message": msg}


# --- Ulepszenia i barter -----------------------------------------------------

func can_buy_upgrade(u: UpgradeData) -> bool:
	if u == null or has_upgrade(u.id):
		return false
	return resources.has_enough({
		"materials": u.cost_materials,
		"parts": u.cost_parts,
		"meat": u.cost_meat,
		"flour": u.cost_flour,
	})


func buy_upgrade(u: UpgradeData) -> Dictionary:
	if u == null:
		return {"ok": false, "message": "Nieznane ulepszenie."}
	if has_upgrade(u.id):
		return {"ok": false, "message": "To ulepszenie jest już wykonane."}
	var costs := {
		"materials": u.cost_materials,
		"parts": u.cost_parts,
		"meat": u.cost_meat,
		"flour": u.cost_flour,
	}
	if not resources.spend(costs):
		return {"ok": false, "message": "Brakuje zasobów na to ulepszenie."}
	unlocked_upgrades.append(u.id)
	if u.bonus_trust_on_buy != 0:
		relationships.change_resident_trust(u.bonus_trust_on_buy)
		trust_changed.emit(relationships.resident_trust)
	if u.bonus_day_ap > 0 and current_phase == &"hub":
		day_ap += u.bonus_day_ap
		day_ap_max += u.bonus_day_ap
	resources_changed.emit()
	state_changed.emit()
	return {"ok": true, "message": "Zrealizowano ulepszenie: %s!" % u.title}


func execute_barter(offer: Dictionary) -> Dictionary:
	var give: Dictionary = offer.get("give", {})
	var receive: Dictionary = offer.get("receive", {})
	if not resources.spend(give):
		return {"ok": false, "message": "Brakuje towarów do tej wymiany."}
	for k in receive:
		resources.add(k, int(receive[k]))
	var susp := float(offer.get("suspicion", 0.0))
	if progression.get_level(&"cousin") >= 2:
		susp = maxf(0.0, susp - 2.0)
	if susp != 0.0:
		add_suspicion(susp, "Wymiana barterowa")
	resources_changed.emit()
	state_changed.emit()
	return {"ok": true, "message": "Wymiana zakończona pomyślnie."}


func get_repair_part_discount() -> int:
	var disc := 0
	for uid in unlocked_upgrades:
		var u := get_upgrade(uid)
		if u != null:
			disc += u.repair_part_discount
	return disc


func get_repair_extra_attempts() -> int:
	var extra := 0
	for uid in unlocked_upgrades:
		var u := get_upgrade(uid)
		if u != null:
			extra += u.repair_extra_attempts
	return extra


# --- Obowiązkowy postęp dnia i rozliczanie bez softlocku (v0.3) --------------

func get_actions_spent() -> int:
	return maxi(actions_spent_today, maxi(0, day_ap_max - day_ap))


## Jedna nadrzędna bramka przejścia do wieczornego rozliczenia i kolejnego dnia.
## Wszystkie przyciski i wywołania GameManager korzystają wyłącznie z tej funkcji.
func can_advance_day() -> Dictionary:
	var reasons: Array[String] = []
	var spent := get_actions_spent()
	var main_ok := missions.is_main_mission_resolved()
	var event_ok := not random_events.has_unresolved_event()
	var no_active := missions.active_mission == null

	if not no_active:
		reasons.append("Trwa aktywna misja („%s”) – zakończ ją przed zamknięciem dnia." % missions.active_mission.title)
	if spent < MIN_ACTIONS_PER_DAY and day_ap > 0:
		reasons.append("Wykorzystaj minimum %d punkty akcji (obecnie: %d/%d)." % [MIN_ACTIONS_PER_DAY, spent, day_ap_max])
	if not main_ok:
		var main_m := missions.get_main_mission()
		var mtitle := main_m.title if main_m != null else "Zadanie główne"
		reasons.append("Rozlicz zadanie główne dnia: „%s” (lub zamknij je jako porażkę)." % mtitle)
	if not event_ok:
		var etitle := String(random_events.active_event.get("title", "Wydarzenie dnia"))
		reasons.append("Rozstrzygnij obowiązkowe wydarzenie dnia: „%s”." % etitle)

	return {
		"ok": reasons.is_empty(),
		"reasons": reasons,
		"actions_spent": spent,
		"actions_required": MIN_ACTIONS_PER_DAY,
		"actions_max": day_ap_max,
		"main_resolved": main_ok,
		"event_resolved": event_ok,
		"no_active_mission": no_active,
	}


## Jawne zamknięcie zadania jako porażki (zapobiega softlockowi, nakłada konsekwencje).
func forfeit_mission(mission: MissionData) -> Dictionary:
	if mission == null or not missions.is_available(mission.id):
		return {"ok": false, "message": "Ta misja jest już rozliczona."}
	var assigned := missions.get_assigned(mission.id)
	for mid in assigned:
		progression.release_assignment(mid)
	var t_pen := mini(-6, mission.penalty_trust)
	var r_pen := 8
	relationships.change_resident_trust(t_pen)
	relationships.change_rival_influence(r_pen)
	campaign.failed_missions_total += 1
	var note := "Dzień %d: odstąpiono od misji „%s” (Zaufanie %d, Rywal +%d)." % [campaign.day_number, mission.title, t_pen, r_pen]
	campaign.record_failure_consequence(note)
	missions.record_result(mission, false, "NIEZAŁATWIONE — odstąpiono od zadania (Zaufanie %d, Rywal +%d)." % [t_pen, r_pen], {"forfeited": true})
	trust_changed.emit(relationships.resident_trust)
	state_changed.emit()
	return {"ok": true, "message": "Zamknięto misję „%s” jako NIEZAŁATWIONE (Zaufanie %d, Rywal +%d)." % [mission.title, t_pen, r_pen]}


## Jawne zamknięcie obowiązkowego wydarzenia dnia bez realizacji (z natychmiastową karą).
func dismiss_random_event() -> Dictionary:
	if not random_events.has_unresolved_event():
		return {"ok": false, "message": "Brak otwartego wydarzenia do zamknięcia."}
	var ev := random_events.active_event
	var t_pen: int = int(ev.get("ignore_trust", -6))
	var r_pen: int = int(ev.get("ignore_rival", 6))
	var s_pen: float = float(ev.get("ignore_suspicion", 0.0))
	relationships.change_resident_trust(t_pen)
	relationships.change_rival_influence(r_pen)
	if s_pen != 0.0:
		add_suspicion(s_pen, "Nierozwiązane wydarzenie dnia")
	random_events.dismissed_today = true
	campaign.dismissed_events_total += 1
	var ignore_txt: String = ev.get("ignore_text", "Zrezygnowano z reakcji na wydarzenie dnia.")
	campaign.record_failure_consequence("Dzień %d: %s" % [campaign.day_number, ignore_txt])
	missions.today_log.append({
		"title": ev.get("title", "Wydarzenie"),
		"victory": false,
		"summary": "NIEZAŁATWIONE — " + ignore_txt,
		"details": {"dismissed": true},
	})
	trust_changed.emit(relationships.resident_trust)
	state_changed.emit()
	return {"ok": true, "message": "Zamknięto wydarzenie z konsekwencjami: " + ignore_txt}


# --- Wieczorne rozliczenie i kolejny dzień -----------------------------------

func build_evening_summary() -> Dictionary:
	var notes: Array[String] = []

	if random_events.has_unresolved_event():
		var ev := random_events.active_event
		var t_pen: int = int(ev.get("ignore_trust", -5))
		var r_pen: int = int(ev.get("ignore_rival", 5))
		var s_pen: float = float(ev.get("ignore_suspicion", 0.0))
		relationships.change_resident_trust(t_pen)
		relationships.change_rival_influence(r_pen)
		if s_pen != 0.0:
			add_suspicion(s_pen, "Zignorowane wydarzenie")
		random_events.resolved_today = true
		notes.append(ev.get("ignore_text", "Zignorowano dzisiejsze wydarzenie losowe."))

	var missed := 0
	for m in missions.today_missions:
		if missions.is_available(m.id):
			missed += 1
	if missed == missions.today_missions.size() and missed > 0:
		relationships.change_resident_trust(-6)
		notes.append("Nie zrealizowano żadnej misji – mieszkańcy są rozczarowani (-6 Zaufania).")

	var next_script := campaign.get_day_script(campaign.day_number + 1)
	var tomorrow_preview: String = next_script.get("title", "Kolejny dzień na osiedlu")

	evening_report = {
		"day": campaign.day_number,
		"day_title": campaign.get_day_script().get("title", "Dzień %d" % campaign.day_number),
		"chapter_info": campaign.get_chapter_info(),
		"log": missions.today_log.duplicate(true),
		"notes": notes,
		"xp_gains": last_xp_gains.duplicate(),
		"resident_trust": relationships.resident_trust,
		"trust_tier": relationships.get_trust_tier_name(),
		"rival_influence": relationships.rival_influence,
		"rival_status": relationships.get_rival_status_text(),
		"suspicion": roundi(suspicion),
		"suspicion_tier": SuspicionSystem.tier_name(get_suspicion_tier()),
		"tomorrow_preview": tomorrow_preview,
		"weather_today": weather.get_name_pl(),
	}
	trust_changed.emit(relationships.resident_trust)
	state_changed.emit()
	return evening_report


func advance_to_next_day() -> String:
	var chapter_note := campaign.advance_day(relationships.resident_trust, unlocked_upgrades.size())
	suspicion = maxf(0.0, suspicion - 5.0)
	_prepare_current_day()
	if chapter_note != "":
		morning_notes.push_front(chapter_note)
	suspicion_changed.emit(suspicion, get_suspicion_tier())
	resources_changed.emit()
	weather_or_time_changed.emit()
	state_changed.emit()
	return chapter_note


func finish_level(result: Dictionary) -> void:
	last_result = result
	if not campaign_mode:
		run_active = false
		current_phase = &"results"


# --- Serializacja kampanii (wyłącznie czyste słowniki – zero Node!) ----------

func serialize_campaign() -> Dictionary:
	var ups: Array[String] = []
	for uid in unlocked_upgrades:
		ups.append(String(uid))
	var visited: Array[String] = []
	for v in visited_side_actions:
		visited.append(String(v))
	return {
		"campaign_mode": campaign_mode,
		"current_phase": String(current_phase),
		"morning_ap": morning_ap,
		"morning_ap_max": morning_ap_max,
		"day_ap": day_ap,
		"day_ap_max": day_ap_max,
		"actions_spent_today": actions_spent_today,
		"suspicion": suspicion,
		"thermoses": thermoses,
		"stools": stools,
		"queue_lists": queue_lists,
		"scouted": scouted,
		"alarm_penalty_pending": alarm_penalty_pending,
		"unlocked_upgrades": ups,
		"visited_side_actions": visited,
		"morning_notes": morning_notes.duplicate(),
		"last_xp_gains": last_xp_gains.duplicate(),
		"evening_report": evening_report.duplicate(true),
		"campaign": campaign.to_dict(),
		"resources": resources.to_dict(),
		"relationships": relationships.to_dict(),
		"progression": progression.to_dict(),
		"missions": missions.to_dict(),
		"random_events": random_events.to_dict(),
		"weather": weather.to_dict(),
		"time_of_day": time_of_day.to_dict(),
	}


func deserialize_campaign(d: Dictionary) -> bool:
	if members.is_empty():
		_load_static_catalogs()
	campaign_mode = true
	run_active = true

	campaign.from_dict(d.get("campaign", {}))
	resources.from_dict(d.get("resources", {}))
	relationships.from_dict(d.get("relationships", {}))
	progression.from_dict(d.get("progression", {}))
	missions.from_dict(d.get("missions", {}))
	random_events.from_dict(d.get("random_events", {}))
	weather.from_dict(d.get("weather", {}))
	time_of_day.from_dict(d.get("time_of_day", {}))

	morning_ap = maxi(0, int(d.get("morning_ap", 3)))
	morning_ap_max = maxi(1, int(d.get("morning_ap_max", 3)))
	day_ap = maxi(0, int(d.get("day_ap", 3)))
	day_ap_max = maxi(1, int(d.get("day_ap_max", 3)))
	actions_spent_today = maxi(0, int(d.get("actions_spent_today", maxi(0, day_ap_max - day_ap))))
	suspicion = clampf(float(d.get("suspicion", 15.0)), 0.0, MAX_SUSPICION)
	thermoses = maxi(0, int(d.get("thermoses", 2)))
	stools = maxi(0, int(d.get("stools", 1)))
	queue_lists = maxi(0, int(d.get("queue_lists", 2)))
	scouted = bool(d.get("scouted", false))
	alarm_penalty_pending = bool(d.get("alarm_penalty_pending", false))

	unlocked_upgrades.clear()
	for u in d.get("unlocked_upgrades", []):
		unlocked_upgrades.append(StringName(String(u)))
	visited_side_actions.clear()
	for v in d.get("visited_side_actions", []):
		visited_side_actions.append(StringName(String(v)))
	morning_notes.clear()
	for n in d.get("morning_notes", []):
		morning_notes.append(String(n))
	last_xp_gains.clear()
	for x in d.get("last_xp_gains", []):
		last_xp_gains.append(String(x))
	evening_report = d.get("evening_report", {}).duplicate(true) if d.get("evening_report") is Dictionary else {}
	level = load(DEFAULT_LEVEL) as LevelData

	var ph := StringName(String(d.get("current_phase", "morning")))
	if ph not in [&"morning", &"hub", &"evening"]:
		ph = &"hub"
	current_phase = ph

	resources_changed.emit()
	suspicion_changed.emit(suspicion, get_suspicion_tier())
	trust_changed.emit(relationships.resident_trust)
	weather_or_time_changed.emit()
	state_changed.emit()
	return true


# --- Podejrzenia -------------------------------------------------------------

func get_suspicion_tier() -> int:
	return SuspicionSystem.get_tier(suspicion)


func add_suspicion(amount: float, _reason: String = "") -> void:
	var adjusted := amount
	if amount > 0.0:
		for uid in unlocked_upgrades:
			var u := get_upgrade(uid)
			if u != null:
				adjusted *= u.suspicion_gain_multiplier
	var before := suspicion
	suspicion = clampf(suspicion + adjusted, 0.0, MAX_SUSPICION)
	if is_equal_approx(before, suspicion):
		return
	suspicion_changed.emit(suspicion, get_suspicion_tier())
	if suspicion >= MAX_SUSPICION and before < MAX_SUSPICION:
		alarm_penalty_pending = true
		alarm_triggered.emit()


# --- Zasoby kolejkowe --------------------------------------------------------

func use_thermos() -> bool:
	if thermoses <= 0:
		return false
	thermoses -= 1
	resources_changed.emit()
	return true


func use_stool() -> bool:
	if stools <= 0:
		return false
	stools -= 1
	resources_changed.emit()
	return true


func use_queue_list() -> bool:
	if queue_lists <= 0:
		return false
	queue_lists -= 1
	resources_changed.emit()
	return true


# --- Ustawienia (pełny ekran + osobna głośność muzyki/otoczenia i SFX) -------

func set_fullscreen(enabled: bool) -> void:
	settings["fullscreen"] = enabled
	apply_settings()
	save_settings()


func set_music_volume(value: float) -> void:
	settings["music_volume"] = clampf(value, 0.0, 1.0)
	settings["bus_music"] = settings["music_volume"]
	apply_settings()
	save_settings()


func set_sfx_volume(value: float) -> void:
	settings["sfx_volume"] = clampf(value, 0.0, 1.0)
	settings["bus_sfx"] = settings["sfx_volume"]
	apply_settings()
	save_settings()


func set_bus_volume(bus_key: String, value: float) -> void:
	var v := clampf(value, 0.0, 1.0)
	settings[bus_key] = v
	if bus_key == "bus_music":
		settings["music_volume"] = v
	elif bus_key == "bus_sfx":
		settings["sfx_volume"] = v
	apply_settings()
	save_settings()


func set_traffic_density(level_idx: int) -> void:
	settings["traffic_density"] = clampi(level_idx, 0, 2)
	save_settings()
	state_changed.emit()


func set_debug_paths(enabled: bool) -> void:
	settings["debug_paths"] = enabled
	save_settings()
	state_changed.emit()


## Zachowane dla kompatybilności wstecznej.
func set_volume(value: float) -> void:
	set_sfx_volume(value)


func apply_settings() -> void:
	var m_vol: float = float(settings.get("music_volume", 0.65))
	var s_vol: float = float(settings.get("sfx_volume", 0.80))
	if AudioManager != null:
		if AudioManager.has_method("apply_bus_settings"):
			AudioManager.apply_bus_settings(settings)
		else:
			AudioManager.set_volumes(m_vol, s_vol)
	if DisplayServer.get_name() == "headless":
		return
	var fullscreen: bool = bool(settings.get("fullscreen", false))
	var wanted := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var current := DisplayServer.window_get_mode()
	var is_full := current == DisplayServer.WINDOW_MODE_FULLSCREEN or current == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen != is_full:
		DisplayServer.window_set_mode(wanted)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in settings:
		cfg.set_value("settings", key, settings[key])
	var err := cfg.save(SETTINGS_PATH)
	if err != OK:
		push_warning("Nie udało się zapisać ustawień (błąd %d)." % err)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	for key in settings.keys():
		settings[key] = cfg.get_value("settings", key, settings[key])
