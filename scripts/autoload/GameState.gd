extends Node
## Autoload: jedyne źródło prawdy o stanie kampanii osiedlowej i bieżącej misji.
## Wersja 0.2: integruje pogodę (WeatherSystem), porę dnia (TimeOfDaySystem),
## rozwój i dostępność 5 postaci (MemberProgressionSystem), 7-dniową kampanię,
## pełną serializację pod SaveSystem oraz osobną regulację głośności muzyki/SFX.

signal suspicion_changed(value: float, tier: int)
signal trust_changed(value: int)
signal building_condition_changed(value: int)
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
var humor := HumorSystem.new()
var rewards := MinigameRewardSystem.new()
var chronicle := CommitteeChronicle.new()

var active_mission: MissionData:
	get:
		return missions.active_mission
var seen_minigame_tutorials: Dictionary = {}
var minigame_history: Array[Dictionary] = []
var minigame_attempts_by_day: Dictionary = {} # "chX_dY::mg_id" -> {chapter, day, minigame_id, status, result, started_at}
var investigation_progress: Dictionary = {}
var last_cargo_result: Dictionary = {}
var daily_cargo_orders: Dictionary = {} # "chX_dY" -> wygenerowane, rozwiązane zamówienie Żuka!
var daily_coal_layouts: Dictionary = {} # "chX_dY" -> układ losowych przeszkód piwnicy!
var last_block_message: String = ""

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
var building_condition: int = 52  # Stan Techniczny Budynku Bloku nr 14 (0–100)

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
	"minigame_difficulty": 1,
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
	rewards.reset()
	chronicle.reset()

	suspicion = 15.0
	building_condition = 52
	thermoses = 2
	stools = 1
	queue_lists = 2
	scouted = false
	alarm_penalty_pending = false
	last_result = {}
	evening_report = {}
	last_xp_gains.clear()
	minigame_history.clear()
	minigame_attempts_by_day.clear()
	investigation_progress.clear()
	last_cargo_result.clear()
	daily_cargo_orders.clear()
	daily_coal_layouts.clear()
	last_block_message = ""
	level = load(DEFAULT_LEVEL) as LevelData

	_prepare_current_day()
	resources_changed.emit()
	suspicion_changed.emit(suspicion, get_suspicion_tier())
	trust_changed.emit(relationships.resident_trust)
	building_condition_changed.emit(building_condition)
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
	campaign.ensure_rotation_for_day(campaign.day_number)
	time_of_day.sync_with_cycle(&"morning", day_ap, day_ap_max)

	if alarm_penalty_pending:
		alarm_penalty_pending = false
		morning_ap = maxi(1, morning_ap - 1)
		morning_notes.append("Konsekwencja Alarmu 100%: kontrola na klatce zabrała 1 poranną akcję!")

	# Pamięć konsekwencji technicznych między dniami (kampania „Zima idzie” + v0.7)
	if campaign.day_number > 1:
		if campaign.has_flag(&"elevator_ignored") and not campaign.has_flag(&"elevator_fixed"):
			change_building_condition(-5)
			morning_notes.append("Nienaprawiona winda pogarsza Stan Techniczny Bloku nr 14 (-5).")
		if campaign.has_flag(&"elevator_limited") and not campaign.has_flag(&"elevator_fixed"):
			change_building_condition(-2)
			morning_notes.append("Winda po prowizorycznej naprawie skrzypi na 2. piętrze (-2 Stan Techniczny).")
		if campaign.has_flag(&"pipe_provisional") and not campaign.has_flag(&"leak_fixed"):
			change_building_condition(-3)
			morning_notes.append("Prowizoryczna opaska na rurze znowu przepuszcza krople (-3 Stan Techniczny).")
		if campaign.has_flag(&"leak_worsened") and not campaign.has_flag(&"leak_fixed"):
			change_building_condition(-7)
			morning_notes.append("Zalegająca woda w piwnicy podmywa tynki i instalację (-7 Stan Techniczny)!")
		if (campaign.has_flag(&"heating_failed") or campaign.has_flag(&"heating_cold")) and not campaign.has_flag(&"heating_stable"):
			change_building_condition(-7)
			relationships.change_resident_trust(-4)
			morning_notes.append("Chłodne grzejniki przed zimą budzą złość lokatorów (-7 Stan Techniczny, -4 Zaufania).")
		if campaign.has_flag(&"meeting_success"):
			relationships.change_resident_trust(3)
			morning_notes.append("Po udanym zebraniu lokatorzy sami pilnują porządku (+3 Zaufania)!")
	morning_notes.append("Ogłoszenie na klatce: %s" % humor.get_poster_for_day(campaign.day_number))

	morning_notes.append("%s (%s): %s" % [day_script.get("title", ""), campaign.get_day_theme(), day_script.get("intro", "")])
	# Efekt bonusu z oszczędnej pracy kotłowni (Etap 2 nagroda za Regulację ogrzewania!)
	if bool(rewards.active_bonuses.get("heating_low_consumption", false)):
		rewards.active_bonuses["heating_low_consumption"] = false
		change_building_condition(2)
		morning_notes.append("Bonus z kotłowni: niższe zużycie opału w nocy poprawia Stan Techniczny (+2)!")
	morning_notes.append("Stan Techniczny Budynku: %d/100 (%s) · Pogoda: %s" % [
		building_condition, get_building_condition_tier(), weather.get_name_pl()
	])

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
		var b_delta := int(details.get("building_delta", mission.building_condition_reward if victory else mission.building_condition_penalty))

		# Efekty poziomów rozwoju postaci (XP perki!)
		if victory:
			campaign.completed_missions_total += 1
			if mission.story_flag_win != &"":
				campaign.set_flag(mission.story_flag_win, true)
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
			if mission.story_flag_fail != &"":
				campaign.set_flag(mission.story_flag_fail, true)
			campaign.record_failure_consequence("Dzień %d: niepowodzenie w misji „%s”." % [campaign.day_number, mission.title])

		relationships.change_resident_trust(trust_delta)
		relationships.change_rival_influence(rival_delta)
		if b_delta != 0:
			change_building_condition(b_delta)
		if details.has("set_flag") and StringName(details["set_flag"]) != &"":
			campaign.set_flag(StringName(details["set_flag"]), true)
		if int(details.get("parts_delta", 0)) != 0:
			resources.add("parts", int(details["parts_delta"]))
		if int(details.get("pewex_delta", 0)) != 0:
			resources.add("pewex_goods", int(details["pewex_delta"]))
		if details.has("npc_affinity") and details["npc_affinity"] is Dictionary:
			var aff_map: Dictionary = details["npc_affinity"]
			for rid in aff_map:
				relationships.change_npc_affinity(StringName(rid), int(aff_map[rid]), mission.title)
		if mission.resident_id != &"":
			relationships.change_npc_affinity(mission.resident_id, 10 if victory else -8, mission.title)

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
		if b_delta != 0:
			meta_parts.append("Stan Tech. %+d" % b_delta)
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
	last_result["building_delta"] = int(details.get("building_delta", mission.building_condition_reward if (mission != null and victory) else (mission.building_condition_penalty if mission != null else 0)))
	last_result["goods_note"] = goods_note.strip_edges()
	last_result["xp_notes"] = xp_notes
	return last_result


func resolve_random_event(choice_idx: int = 0) -> Dictionary:
	return resolve_random_event_choice(choice_idx)


func resolve_random_event_choice(choice_idx: int) -> Dictionary:
	if not random_events.has_unresolved_event():
		return {"ok": false, "message": "Nie ma dziś niezałatwionego wydarzenia."}
	var ev := random_events.active_event
	var choices: Array = ev.get("choices", [])
	if choices.is_empty():
		return dismiss_random_event()
	var idx := clampi(choice_idx, 0, choices.size() - 1)
	var ch: Dictionary = choices[idx]
	var ap_cost: int = int(ch.get("ap_cost", 1))
	if ap_cost > 0 and day_ap < ap_cost:
		return {"ok": false, "message": "Brak Punktów Akcji na tę decyzję (wybierz opcję bez kosztu AP lub zakończ dzień)."}
	var cost_key: String = ch.get("cost_key", "")
	var cost_amt: int = int(ch.get("cost_amount", 0))
	if cost_key != "" and cost_amt > 0:
		if resources.get_amount(cost_key) < cost_amt:
			return {"ok": false, "message": "Za mało zasobu: %s (potrzeba %d)." % [resources.label_of(cost_key), cost_amt]}
		resources.add(cost_key, -cost_amt)

	if ap_cost > 0:
		day_ap = maxi(0, day_ap - ap_cost)
		actions_spent_today += ap_cost
		time_of_day.sync_with_cycle(&"hub", day_ap, day_ap_max)

	var is_dismiss := bool(ch.get("is_dismiss", false))
	if is_dismiss:
		random_events.dismissed_today = true
		campaign.dismissed_events_total += 1
	else:
		random_events.resolved_today = true

	var reward_key: String = ch.get("reward_key", "")
	var reward_amt: int = int(ch.get("reward_amount", 0))
	if reward_key != "" and reward_amt > 0:
		resources.add(reward_key, reward_amt)

	var b_delta: int = int(ch.get("building_delta", 0))
	var t_delta: int = int(ch.get("trust_delta", 0))
	var r_delta: int = int(ch.get("rival_delta", 0))
	var s_delta: float = float(ch.get("suspicion_delta", 0.0))
	if b_delta != 0:
		change_building_condition(b_delta)
	relationships.change_resident_trust(t_delta)
	relationships.change_rival_influence(r_delta)
	if s_delta != 0.0:
		add_suspicion(s_delta, ev.get("title", "Wydarzenie"))
	var res_id := StringName(ch.get("resident_id", &""))
	var res_delta := int(ch.get("resident_delta", 0))
	if res_id != &"" and res_delta != 0:
		relationships.change_npc_affinity(res_id, res_delta, ev.get("title", "Decyzja"))
	var flag_name := StringName(ch.get("flag", &""))
	if flag_name != &"":
		campaign.set_flag(flag_name, true)

	var msg: String = ch.get("result_text", "Rozstrzygnięto wydarzenie: %s." % ev.get("title", ""))
	if is_dismiss:
		campaign.record_failure_consequence("Dzień %d: %s" % [campaign.day_number, msg])
	missions.today_log.append({
		"title": ev.get("title", "Wydarzenie"),
		"victory": not is_dismiss,
		"summary": ("NIEZAŁATWIONE — " if is_dismiss else "") + msg,
		"details": {"choice_idx": idx},
	})
	trust_changed.emit(relationships.resident_trust)
	resources_changed.emit()
	weather_or_time_changed.emit()
	state_changed.emit()
	return {"ok": true, "message": msg, "dismissed": is_dismiss}


## Decyzja lokacyjna z realnym kosztem/wymianą/ryzykiem i relacją mieszkańca (zastępuje puste klik-zadania!).
func resolve_location_decision(loc_id: StringName, choice_idx: int) -> Dictionary:
	if visited_side_actions.has(loc_id):
		return {"ok": false, "message": "W tej lokacji podjęto już dziś decyzję."}
	var dec := random_events.get_location_decision(loc_id)
	if dec.is_empty():
		return {"ok": false, "message": "Brak otwartych spraw decyzyjnych w tym miejscu — to spokojny zakątek osiedla."}
	var choices: Array = dec.get("choices", [])
	if choice_idx < 0 or choice_idx >= choices.size():
		return {"ok": false, "message": "Nieprawidłowy wybór decyzji."}
	if day_ap < 1:
		return {"ok": false, "message": "Brak Punktów Akcji – przejdź do wieczornego rozliczenia."}

	var ch: Dictionary = choices[choice_idx]
	var cost_key: String = ch.get("cost_key", "")
	var cost_amt: int = int(ch.get("cost_amount", 0))
	var disc_res := StringName(ch.get("discount_resident", &""))
	var disc_thr := int(ch.get("discount_threshold", 999))
	var got_discount := false
	if cost_amt > 0 and disc_res != &"" and relationships.get_npc_affinity(disc_res) >= disc_thr:
		cost_amt = maxi(0, cost_amt - 1)
		got_discount = true
	if cost_key != "" and cost_amt > 0:
		if resources.get_amount(cost_key) < cost_amt:
			return {"ok": false, "message": "Za mało zasobu: %s (wymagane %d)." % [resources.label_of(cost_key), cost_amt]}
		resources.add(cost_key, -cost_amt)

	day_ap -= 1
	actions_spent_today += 1
	time_of_day.sync_with_cycle(&"hub", day_ap, day_ap_max)
	visited_side_actions.append(loc_id)

	var reward_key: String = ch.get("reward_key", "")
	var reward_amt: int = int(ch.get("reward_amount", 0))
	if reward_key != "" and reward_amt > 0:
		resources.add(reward_key, reward_amt)
	var ex_key: String = ch.get("extra_reward_key", "")
	var ex_amt: int = int(ch.get("extra_reward_amount", 0))
	if ex_key != "" and ex_amt > 0:
		resources.add(ex_key, ex_amt)
	var th_delta := int(ch.get("thermos_delta", 0))
	if th_delta != 0:
		thermoses = maxi(0, thermoses + th_delta)

	var b_delta := int(ch.get("building_delta", 0))
	if b_delta != 0:
		change_building_condition(b_delta)
	var t_delta := int(ch.get("trust_delta", 0))
	if t_delta != 0:
		relationships.change_resident_trust(t_delta)
	var r_delta := int(ch.get("rival_delta", 0))
	if r_delta != 0:
		relationships.change_rival_influence(r_delta)
	var s_delta := float(ch.get("suspicion_delta", 0.0))
	if got_discount and s_delta > 0.0:
		s_delta = maxf(0.0, s_delta - 2.0)
	if s_delta != 0.0:
		add_suspicion(s_delta, "Decyzja na osiedlu")
	var res_id := StringName(ch.get("resident_id", &""))
	var res_delta := int(ch.get("resident_delta", 0))
	if res_id != &"" and res_delta != 0:
		relationships.change_npc_affinity(res_id, res_delta, "Sprawa na osiedlu")

	var msg: String = ch.get("result", "Podjęto decyzję w lokacji.")
	if got_discount:
		msg += " (Zniżka dzięki dobrej relacji z mieszkańcem!)"
	missions.today_log.append({"title": "Decyzja na osiedlu", "victory": true, "summary": msg, "details": {"loc_id": String(loc_id)}})
	trust_changed.emit(relationships.resident_trust)
	resources_changed.emit()
	weather_or_time_changed.emit()
	state_changed.emit()
	return {"ok": true, "message": msg}


## Zgodność wsteczna — kieruje do systemu realnych decyzji lokacyjnych (zero pustych nagród!).
func perform_location_side_action(loc_id: StringName) -> Dictionary:
	return resolve_location_decision(loc_id, 0)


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


## Zakup w sklepie Pewex (dolary / bony Pekao) lub wymiana walutowa u Cinkciarza Waldka!
func execute_pewex_or_cinkciarz_trade(offer: Dictionary, is_pewex_shop: bool = true) -> Dictionary:
	var cost: Dictionary = offer.get("cost", {})
	var receive: Dictionary = offer.get("receive", {})
	if not resources.spend(cost):
		return {"ok": false, "message": "Brakuje odpowiednich dewiz, bonów lub towarów na tę transakcję."}
	for k in receive:
		resources.add(String(k), int(receive[k]))
	var t_delta := int(offer.get("trust", 0))
	var r_delta := int(offer.get("rival", 0))
	var susp := float(offer.get("suspicion", 0.0))
	if relationships.get_npc_affinity(&"waldek_cinkciarz") >= 60 and susp > 0.0:
		susp = maxf(0.0, susp - 2.0)
	if t_delta != 0:
		relationships.change_resident_trust(t_delta)
		trust_changed.emit(relationships.resident_trust)
	if r_delta != 0:
		relationships.change_rival_influence(r_delta)
	if susp != 0.0:
		add_suspicion(susp, "Transakcja Pewex / Cinkciarz")
	relationships.change_npc_affinity(&"waldek_cinkciarz", 4 if not is_pewex_shop else 2, String(offer.get("title", "Pewex")))
	resources_changed.emit()
	state_changed.emit()
	return {"ok": true, "message": "Zrealizowano: %s!" % String(offer.get("title", "Transakcja"))}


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
	var b_pen := mission.building_condition_penalty
	relationships.change_resident_trust(t_pen)
	relationships.change_rival_influence(r_pen)
	if b_pen != 0:
		change_building_condition(b_pen)
	if mission.story_flag_fail != &"":
		campaign.set_flag(mission.story_flag_fail, true)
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
	var b_pen: int = int(ev.get("ignore_building", 0))
	var s_pen: float = float(ev.get("ignore_suspicion", 0.0))
	relationships.change_resident_trust(t_pen)
	relationships.change_rival_influence(r_pen)
	if b_pen != 0:
		change_building_condition(b_pen)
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
	chronicle.record_day_summary(campaign.day_number, campaign.current_chapter, relationships.resident_trust, building_condition, roundi(suspicion), campaign.story_flags)

	evening_report = {
		"day": campaign.day_number,
		"day_title": campaign.get_day_script().get("title", "Dzień %d" % campaign.day_number),
		"chapter_info": campaign.get_chapter_info(),
		"log": missions.today_log.duplicate(true),
		"notes": notes,
		"xp_gains": last_xp_gains.duplicate(),
		"resident_trust": relationships.resident_trust,
		"trust_tier": relationships.get_trust_tier_name(),
		"building_condition": building_condition,
		"building_tier": get_building_condition_tier(),
		"rival_influence": relationships.rival_influence,
		"rival_status": relationships.get_rival_status_text(),
		"suspicion": roundi(suspicion),
		"suspicion_tier": SuspicionSystem.tier_name(get_suspicion_tier()),
		"tomorrow_preview": tomorrow_preview,
		"weather_today": weather.get_name_pl(),
		"resident_notes": relationships.resident_notes.duplicate(),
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
	var seen_tut: Dictionary = {}
	for k in seen_minigame_tutorials:
		seen_tut[String(k)] = bool(seen_minigame_tutorials[k])
	var hist_clean: Array = []
	for entry in minigame_history:
		hist_clean.append(_json_safe_dict(entry))
	return {
		"campaign_mode": campaign_mode,
		"current_phase": String(current_phase),
		"morning_ap": morning_ap,
		"morning_ap_max": morning_ap_max,
		"day_ap": day_ap,
		"day_ap_max": day_ap_max,
		"actions_spent_today": actions_spent_today,
		"suspicion": suspicion,
		"building_condition": building_condition,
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
		"minigame_history": hist_clean,
		"minigame_attempts_by_day": _json_safe_dict(minigame_attempts_by_day),
		"seen_minigame_tutorials": seen_tut,
		"investigation_progress": _json_safe_dict(investigation_progress),
		"last_cargo_result": _json_safe_dict(last_cargo_result),
		"daily_cargo_orders": _json_safe_dict(daily_cargo_orders),
		"daily_coal_layouts": _json_safe_dict(daily_coal_layouts),
		"rewards": rewards.to_dict(),
		"chronicle": chronicle.to_dict(),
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
	building_condition = clampi(int(d.get("building_condition", 52)), 0, 100)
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
	minigame_history.clear()
	for entry in d.get("minigame_history", []):
		if entry is Dictionary:
			minigame_history.append((entry as Dictionary).duplicate(true))
	minigame_attempts_by_day = d.get("minigame_attempts_by_day", {}).duplicate(true) if d.get("minigame_attempts_by_day") is Dictionary else {}
	seen_minigame_tutorials.clear()
	var saved_tut = d.get("seen_minigame_tutorials", {})
	if saved_tut is Dictionary:
		for k in saved_tut:
			seen_minigame_tutorials[StringName(String(k))] = bool(saved_tut[k])
	investigation_progress = d.get("investigation_progress", {}).duplicate(true) if d.get("investigation_progress") is Dictionary else {}
	last_cargo_result = d.get("last_cargo_result", {}).duplicate(true) if d.get("last_cargo_result") is Dictionary else {}
	daily_cargo_orders = d.get("daily_cargo_orders", {}).duplicate(true) if d.get("daily_cargo_orders") is Dictionary else {}
	daily_coal_layouts = d.get("daily_coal_layouts", {}).duplicate(true) if d.get("daily_coal_layouts") is Dictionary else {}
	if d.get("rewards") is Dictionary:
		rewards.from_dict(d["rewards"])
	else:
		rewards.reset()
	if d.get("chronicle") is Dictionary:
		chronicle.from_dict(d["chronicle"])
	else:
		chronicle.reset()
	level = load(DEFAULT_LEVEL) as LevelData

	var ph := StringName(String(d.get("current_phase", "morning")))
	if ph not in [&"morning", &"hub", &"evening"]:
		ph = &"hub"
	current_phase = ph

	resources_changed.emit()
	suspicion_changed.emit(suspicion, get_suspicion_tier())
	trust_changed.emit(relationships.resident_trust)
	building_condition_changed.emit(building_condition)
	weather_or_time_changed.emit()
	state_changed.emit()
	return true


# --- Stan Techniczny Budynku (Blok mieszkalny nr 14) -------------------------

func change_building_condition(delta: int) -> int:
	var before := building_condition
	building_condition = clampi(building_condition + delta, 0, 100)
	var diff := building_condition - before
	if diff != 0:
		building_condition_changed.emit(building_condition)
	return diff


func get_building_condition_tier() -> String:
	if building_condition >= 80:
		return "Wzorowy – gotowy na mrozy"
	if building_condition >= 65:
		return "Dobry – stabilny przed zimą"
	if building_condition >= 45:
		return "Wymaga napraw i dozoru"
	if building_condition >= 25:
		return "Zły – liczne usterki!"
	return "Krytyczny – grozi awaria!"


func get_building_condition_color() -> Color:
	if building_condition >= 65:
		return Palette.PATIENCE_HIGH
	if building_condition >= 40:
		return Palette.PATIENCE_MID
	return Palette.PATIENCE_LOW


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


func get_minigame_difficulty() -> int:
	return clampi(int(settings.get("minigame_difficulty", 1)), 0, 2)


func set_minigame_difficulty(diff_idx: int) -> void:
	settings["minigame_difficulty"] = clampi(diff_idx, 0, 2)
	save_settings()
	state_changed.emit()


func is_tutorial_seen(mg_id: StringName) -> bool:
	return bool(seen_minigame_tutorials.get(mg_id, false))


func mark_tutorial_seen(mg_id: StringName) -> void:
	seen_minigame_tutorials[mg_id] = true


func pick_contextual_joke(category: StringName, _speaker: StringName = &"") -> String:
	return humor.pick_joke(category, campaign.story_flags)


func record_minigame_result(res: Dictionary) -> void:
	var clean := _json_safe_dict(res)
	clean["day"] = campaign.day_number if campaign_mode else 1
	minigame_history.append(clean)
	state_changed.emit()


# --- ETAP 3 (v0.9): Globalne ograniczenie 1 próby tej samej minigry dziennie --

func get_minigame_attempt_key(mg_id: StringName) -> String:
	return "%s::%s" % [campaign.get_day_key(), String(mg_id)]


func can_play_minigame_today(mg_id: StringName) -> Dictionary:
	if not campaign_mode or mg_id == &"":
		return {"ok": true, "message": ""}
	var key := get_minigame_attempt_key(mg_id)
	if not minigame_attempts_by_day.has(key):
		return {"ok": true, "message": ""}
	var att: Dictionary = minigame_attempts_by_day[key]
	var st := String(att.get("status", "started"))
	var res_d: Dictionary = att.get("result", {}) if att.get("result") is Dictionary else {}
	var msg := "Ta aktywność została już dzisiaj rozegrana. Wróć do niej jutro."
	if st == "abandoned":
		msg = "Dzisiejsza próba została przerwana bez rozstrzygnięcia. Wróć do niej jutro."
	elif st == "completed" and not bool(res_d.get("success", true)):
		msg = "Dzisiejsza próba zakończyła się niepowodzeniem. Wróć do niej jutro."
	return {"ok": false, "message": msg, "attempt": att}


func register_minigame_attempt_start(mg_id: StringName) -> Dictionary:
	if not campaign_mode or mg_id == &"":
		return {"ok": true}
	var key := get_minigame_attempt_key(mg_id)
	if minigame_attempts_by_day.has(key):
		return {"ok": false, "already_registered": true}
	var rec := {
		"chapter": campaign.current_chapter,
		"day": campaign.day_number,
		"day_key": campaign.get_day_key(),
		"minigame_id": String(mg_id),
		"status": "started",
		"result": {},
		"started_at": Time.get_datetime_string_from_system(false, true),
	}
	minigame_attempts_by_day[key] = rec
	state_changed.emit()
	return {"ok": true, "attempt": rec}


func finalize_minigame_attempt(mg_id: StringName, res: Dictionary) -> void:
	if not campaign_mode or mg_id == &"":
		return
	var key := get_minigame_attempt_key(mg_id)
	if not minigame_attempts_by_day.has(key):
		register_minigame_attempt_start(mg_id)
	var rec: Dictionary = minigame_attempts_by_day[key]
	rec["status"] = "completed"
	rec["result"] = {
		"success": bool(res.get("success", false)),
		"tier": int(res.get("tier", 3)),
		"tier_label": String(res.get("tier_label", "")),
		"score": int(res.get("score", 0)),
	}
	minigame_attempts_by_day[key] = rec
	state_changed.emit()


func mark_minigame_abandoned(mg_id: StringName) -> void:
	if not campaign_mode or mg_id == &"":
		return
	var key := get_minigame_attempt_key(mg_id)
	if minigame_attempts_by_day.has(key):
		var rec: Dictionary = minigame_attempts_by_day[key]
		if String(rec.get("status", "")) == "started":
			rec["status"] = "abandoned"
			minigame_attempts_by_day[key] = rec
			state_changed.emit()


# --- ETAP 2 + Kronika: Wspólne rozliczenie nagrody i wpisu Kroniki ------------

func process_minigame_reward_and_chronicle(res: Dictionary) -> Dictionary:
	var mg_id := StringName(String(res.get("minigame_id", "")))
	var tier := int(res.get("tier", 3))
	var day_key := campaign.get_day_key()
	var eff_in: Dictionary = res.get("effects", {}) if res.get("effects") is Dictionary else {}

	finalize_minigame_attempt(mg_id, res)

	var reward := rewards.evaluate_and_claim(mg_id, tier, day_key, eff_in)
	if bool(reward.get("claimed", false)):
		_apply_reward_effects(reward)

	# Rzeczywiste postacie uczestniczące w minigrze (zero przypisywania nieobecnych!)
	var m_ids: Array[String] = []
	var m_names: Array[String] = []
	for mid_s in res.get("assigned_members", []):
		var mid := StringName(String(mid_s))
		var mem := get_member(mid)
		if mem != null:
			m_ids.append(String(mid))
			m_names.append(mem.short_name)

	if mg_id != &"radio_unitra":
		chronicle.record_minigame_outcome(res, reward, campaign.day_number, campaign.current_chapter, m_ids, m_names)
	state_changed.emit()
	return reward


func _apply_reward_effects(reward: Dictionary) -> void:
	var reff: Dictionary = reward.get("effects", {}) if reward.get("effects") is Dictionary else {}
	if int(reff.get("trust_delta", 0)) != 0:
		relationships.change_resident_trust(int(reff["trust_delta"]))
		trust_changed.emit(relationships.resident_trust)
	if int(reff.get("building_delta", 0)) != 0:
		change_building_condition(int(reff["building_delta"]))
	if float(reff.get("suspicion_delta", 0.0)) != 0.0:
		add_suspicion(float(reff["suspicion_delta"]), String(reward.get("name", "Bonus")))
	if int(reff.get("parts_delta", 0)) != 0:
		resources.add("parts", int(reff["parts_delta"]))
	if int(reff.get("thermos_delta", 0)) != 0:
		thermoses += int(reff["thermos_delta"])
	var rkey := String(reff.get("res_key", ""))
	var ramt := int(reff.get("res_amount", 0))
	if rkey != "" and ramt != 0:
		resources.add(rkey, ramt)
	if reff.has("npc_affinity") and reff["npc_affinity"] is Dictionary:
		for rid in reff["npc_affinity"]:
			var delta_v := int(reff["npc_affinity"][rid])
			if delta_v != 0:
				relationships.change_npc_affinity(StringName(String(rid)), delta_v, String(reward.get("name", "Bonus")))
	resources_changed.emit()


## Jednorazowe wydarzenie wieczorne z naprawy rury: darmowy obiad u Pani Halinki!
func accept_halinka_dinner() -> Dictionary:
	if not rewards.has_pending_dinner_invite():
		return {"ok": false, "message": "Zaproszenie na obiad u Pani Halinki zostało już wykorzystane."}
	rewards.mark_dinner_invite_used()
	relationships.change_npc_affinity(&"halinka", 10, "Domowy obiad i kompot")
	relationships.change_resident_trust(3)
	var rested_name := "Ekipa Komitetu"
	var rested_id := "grandma"
	for m in members:
		if progression.is_resting(m.id):
			progression.wake_from_rest(m.id)
			rested_name = m.short_name
			rested_id = String(m.id)
			break
	chronicle.record_dinner_event(campaign.day_number, campaign.current_chapter, rested_name, rested_id)
	trust_changed.emit(relationships.resident_trust)
	state_changed.emit()
	return {
		"ok": true,
		"message": "Domowy obiad i kompot u Pani Halinki! +10 relacja z Halinką, +3 Zaufania, %s odzyskuje pełnię sił!" % rested_name,
	}


func get_investigation_progress() -> Dictionary:
	return investigation_progress.duplicate(true)


func save_investigation_progress(data: Dictionary) -> void:
	investigation_progress = _json_safe_dict(data)
	state_changed.emit()


func save_cargo_result(data: Dictionary) -> void:
	last_cargo_result = _json_safe_dict(data)
	state_changed.emit()


func _json_safe_value(val: Variant) -> Variant:
	if val is StringName:
		return String(val)
	if val is Dictionary:
		return _json_safe_dict(val)
	if val is Array:
		var out: Array = []
		for item in val:
			out.append(_json_safe_value(item))
		return out
	return val


func _json_safe_dict(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in d:
		out[String(k)] = _json_safe_value(d[k])
	return out


func apply_standalone_minigame_result(res: Dictionary) -> void:
	var eff: Dictionary = res.get("effects", {})
	var trust_d := int(eff.get("trust_delta", 0))
	var rival_d := int(eff.get("rival_delta", 0))
	var b_d := int(eff.get("building_delta", 0))
	var susp_d := float(eff.get("suspicion_delta", 0.0))
	if trust_d != 0:
		relationships.change_resident_trust(trust_d)
	if rival_d != 0:
		relationships.change_rival_influence(rival_d)
	if b_d != 0:
		change_building_condition(b_d)
	if susp_d != 0.0:
		add_suspicion(susp_d, String(res.get("title", "Minigra")))
	if int(eff.get("parts_delta", 0)) != 0:
		resources.add("parts", int(eff["parts_delta"]))
	if int(eff.get("pewex_delta", 0)) != 0:
		resources.add("pewex_goods", int(eff["pewex_delta"]))
	if int(eff.get("goods_acquired", 0)) > 0:
		resources.add("flour", int(eff["goods_acquired"]))
	if eff.has("set_flag") and StringName(eff["set_flag"]) != &"":
		campaign.set_flag(StringName(eff["set_flag"]), true)
	if eff.has("npc_affinity") and eff["npc_affinity"] is Dictionary:
		for rid in eff["npc_affinity"]:
			relationships.change_npc_affinity(StringName(rid), int(eff["npc_affinity"][rid]), String(res.get("title", "Minigra")))
	record_minigame_result(res)
	resources_changed.emit()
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
