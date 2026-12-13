extends Node
## Kompleksowe testy automatyczne gry „Komitet Kolejkowy – Strategia Osiedlowa”
## Uruchamiane w Godot 4.8 headless:
##   Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn

var _failures: Array[String] = []
var _passed: int = 0


func _ready() -> void:
	call_deferred("_run_all")


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		printerr("[FAIL] " + msg)
	else:
		_passed += 1
		print("[PASS] " + msg)


func _run_all() -> void:
	await get_tree().process_frame
	print("=== START TESTÓW: KOMITET KOLEJKOWY – STRATEGIA OSIEDLOWA ===")

	_test_scene_and_asset_loading()
	await _test_main_menu_and_results()
	await _test_full_campaign_day_cycle()
	await _test_day_phase_mechanics()
	await _test_victory_and_defeat_queue()
	await _test_balance_simulation()

	print("=== PODSUMOWANIE: %d PASS, %d FAIL ===" % [_passed, _failures.size()])
	get_tree().quit(0 if _failures.is_empty() else 1)


func _cleanup_node(node: Node) -> void:
	if is_instance_valid(node):
		node.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_scene_and_asset_loading() -> void:
	var scene_paths := [
		"res://scenes/MainMenu.tscn",
		"res://scenes/MorningPlanning.tscn",
		"res://scenes/NeighborhoodHub.tscn",
		"res://scenes/DayPhase.tscn",
		"res://scenes/RepairMission.tscn",
		"res://scenes/ResidentConflict.tscn",
		"res://scenes/EveningSummary.tscn",
		"res://scenes/ResultsScreen.tscn",
		"res://scenes/units/Grandma.tscn",
		"res://scenes/units/Cousin.tscn",
		"res://scenes/units/KidScout.tscn",
		"res://scenes/enemies/Trickster.tscn",
		"res://scenes/enemies/PolicePatrol.tscn",
		"res://scenes/ui/TopStatusBar.tscn",
		"res://scenes/ui/DayHUD.tscn",
		"res://scenes/ui/UnitCard.tscn",
		"res://scenes/ui/EventLog.tscn",
	]
	for p in scene_paths:
		var packed := load(p) as PackedScene
		_assert(packed != null, "Załadowano scenę: %s" % p)

	var bg_paths := [
		"res://assets/backgrounds/bg_queue_street.png",
		"res://assets/backgrounds/bg_neighborhood_map.png",
		"res://assets/backgrounds/bg_cellar_hq.png",
		"res://assets/backgrounds/bg_elevator_room.png",
		"res://assets/backgrounds/bg_staircase.png",
	]
	for b in bg_paths:
		_assert(load(b) is Texture2D, "Załadowano tło PNG: %s" % b)


func _test_main_menu_and_results() -> void:
	GameState.run_active = false
	GameState.current_phase = &""
	var menu := (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate() as MainMenu
	add_child(menu)
	await get_tree().process_frame
	_assert(menu.new_game_btn != null and menu.continue_btn != null and menu.options_btn != null and menu.quit_btn != null,
			"MainMenu ma wszystkie wymagane przyciski")
	_assert(menu.continue_btn.disabled, "Przycisk Kontynuuj wyłączony przed rozpoczęciem gry")
	await _cleanup_node(menu)


func _test_full_campaign_day_cycle() -> void:
	# 1. Start kampanii
	GameState.start_new_campaign()
	_assert(GameState.members.size() == 5, "System Komitetu zawiera 5 członków (Babcia, Kuzyn, Dzieciak, Wujek, Sąsiad)")
	_assert(GameState.upgrades.size() == 4, "Załadowano 4 ulepszenia osiedla")
	_assert(GameState.missions.today_missions.size() == 3, "Dzień 1 ma 3 różnorodne misje (Kolejka, Winda, Konflikt)")
	_assert(GameState.campaign.day_number == 1 and GameState.campaign.current_chapter == 1, "Start kampanii: Dzień 1, Rozdział I")

	# 2. Ekran Porannego Planowania
	var morning := (load("res://scenes/MorningPlanning.tscn") as PackedScene).instantiate() as MorningPlanningController
	add_child(morning)
	await get_tree().process_frame
	var lists_before := GameState.queue_lists
	var ap_before := GameState.morning_ap
	var act_res := GameState.perform_morning_action(&"print_list")
	_assert(act_res.get("ok", false) and GameState.queue_lists == lists_before + 1 and GameState.morning_ap == ap_before - 1,
			"Poranne drukowanie listy dodaje zasób i zużywa 1 poranny AP")
	var scout_res := GameState.perform_morning_action(&"send_scout")
	_assert(scout_res.get("ok", false) and GameState.scouted, "Poranny zwiad Dzieciaka działa")
	morning._on_member_toggled(&"neighbor")
	morning._refresh()
	await _cleanup_node(morning)

	# 3. Mapa Osiedla
	var hub := (load("res://scenes/NeighborhoodHub.tscn") as PackedScene).instantiate() as NeighborhoodController
	add_child(hub)
	await get_tree().process_frame
	_assert(hub._pin_buttons.size() == 11, "Mapa osiedla ma 11 interaktywnych lokacji")
	hub._open_location(NeighborhoodController.LOCATIONS[0])
	_assert(hub.loc_overlay.visible, "Kliknięcie lokacji otwiera okno informacji i misji")
	hub._open_committee_modal()
	_assert(hub.modal_overlay.visible and hub.modal_content.get_child_count() == 5,
			"Panel Komitetu wyświetla karty wszystkich 5 postaci")
	hub._open_upgrades_modal()
	_assert(hub.modal_content.get_child_count() == 4, "Panel rozwoju osiedla wyświetla 4 ulepszenia")
	await _cleanup_node(hub)

	# 4. Misja 2: Winda nie działa (Naprawa)
	var m_repair := GameState.missions.today_missions[1]
	_assert(m_repair.type == MissionData.MissionType.REPAIR, "Druga misja Dnia 1 to Naprawa windy")
	_assert(GameState.start_mission(m_repair), "Uruchomiono misję naprawy windy")
	var rep := (load("res://scenes/RepairMission.tscn") as PackedScene).instantiate() as RepairMissionController
	add_child(rep)
	await get_tree().process_frame
	rep._select_specialist(&"uncle")
	var trust_before_rep := GameState.relationships.resident_trust
	# Błędna kolejność (moduł 1 przed odcięciem zasilania 0) -> zmniejsza attempts_left!
	var att_before := rep.attempts_left
	rep._select_tool(&"part")
	rep._on_module_clicked(1)
	_assert(rep.attempts_left == att_before - 1 and not rep.finished, "Błędna kolejność w naprawie windy powoduje zwarcie (-1 próba)")
	# Poprawna sekwencja 0 -> 1 -> 2 -> 3
	rep._select_tool(&"tester")
	rep._on_module_clicked(0)
	rep._select_tool(&"part")
	rep._on_module_clicked(1)
	rep._select_tool(&"material")
	rep._on_module_clicked(2)
	rep._select_tool(&"switch")
	rep._on_module_clicked(3)
	_assert(rep.finished and rep.result_overlay.visible, "Poprawna sekwencja kończy naprawę windy sukcesem")
	_assert(GameState.relationships.resident_trust > trust_before_rep, "Sukces naprawy windy zwiększa Zaufanie mieszkańców")
	_assert(GameState.missions.get_status(m_repair.id) == &"done_success", "Status misji windy zapisany jako ukończony")
	await _cleanup_node(rep)

	# 5. Misja 3: Konflikt sąsiedzki („Sąsiad zza ściany”)
	var m_conf := GameState.missions.today_missions[2]
	_assert(m_conf.type == MissionData.MissionType.CONFLICT, "Trzecia misja Dnia 1 to Konflikt sąsiedzki")
	_assert(GameState.start_mission(m_conf), "Uruchomiono misję konfliktu sąsiedzkiego")
	var conf := (load("res://scenes/ResidentConflict.tscn") as PackedScene).instantiate() as ResidentConflictController
	add_child(conf)
	await get_tree().process_frame
	conf._select_mediator(&"grandma")
	var trust_before_conf := GameState.relationships.resident_trust
	# Wybieramy pokojowe odpowiedzi (pierwsza opcja w każdej turze)
	for _round in range(3):
		var stages := conf._get_stages()
		conf._on_choice_picked(stages[conf.stage_index]["choices"][0])
	_assert(conf.finished, "Konflikt sąsiedzki zakończył się po 3 turach dialogu")
	_assert(GameState.relationships.resident_trust > trust_before_conf, "Udana mediacja zwiększa Zaufanie mieszkańców")
	_assert(GameState.missions.get_status(m_conf.id) == &"done_success", "Status misji konfliktu zapisany jako ukończony")
	await _cleanup_node(conf)

	# 6. Misja 1: Dostawa mięsa w trybie kampanii (rozliczenie wyniku na zasoby i Zaufanie)
	var m_queue := GameState.missions.today_missions[0]
	_assert(GameState.start_mission(m_queue), "Uruchomiono misję kolejki z mapy osiedla")
	var meat_before := GameState.resources.goods_meat
	GameState.complete_active_mission(true, "Zdobyto szynkę!", {"goods_acquired": 3, "units_served": 1})
	_assert(GameState.resources.goods_meat == meat_before + 3, "Wygrana w kolejce dopisuje zdobytą szynkę do zasobów kampanii")
	_assert(GameState.day_ap == 0, "Wykonanie 3 misji zużyło 3 Punkty Dnia")

	# 7. Wieczorne rozliczenie, barter, ulepszenie osiedla i przejście do Dnia 2
	GameState.build_evening_summary()
	var evening := (load("res://scenes/EveningSummary.tscn") as PackedScene).instantiate() as EveningSummaryController
	add_child(evening)
	await get_tree().process_frame
	_assert(evening.summary_text.text.contains("Podsumowanie Dnia 1"), "Ekran wieczorny wyświetla raport Dnia 1")

	# Zakup ulepszenia Remont piwnicy (+1 poranny AP od kolejnego dnia!)
	var cellar_up := GameState.get_upgrade(&"cellar_reno")
	GameState.resources.add("materials", 2)
	GameState.resources.add("meat", 1)
	var up_res := GameState.buy_upgrade(cellar_up)
	_assert(up_res.get("ok", false) and GameState.has_upgrade(&"cellar_reno"), "Kupiono ulepszenie: Remont piwnicy")

	# Wymiana barterowa (bez waluty)
	var offers := GameState.resources.get_barter_offers(false)
	GameState.resources.add("meat", 2)
	var parts_before := GameState.resources.parts
	var bar_res := GameState.execute_barter(offers[0])
	_assert(bar_res.get("ok", false) and GameState.resources.parts > parts_before, "Wieczorna wymiana barterowa działa")
	await _cleanup_node(evening)

	# 8. Przejście do Dnia 2
	GameState.advance_to_next_day()
	_assert(GameState.campaign.day_number == 2, "Przejście do Dnia 2 kampanii działa")
	_assert(GameState.morning_ap_max == 4, "Ulepszenie Remont piwnicy daje +1 poranny AP (4/4) w Dniu 2")
	_assert(GameState.missions.today_missions.size() == 3 and GameState.missions.today_missions[0].id == &"mission_grocery_queue",
			"Dzień 2 ładuje nowy zestaw misji (mąka, węzeł/światło, spór z Blokiem 16)")


func _spawn_day_phase() -> DayPhaseController:
	GameState.start_new_run()
	var packed := load("res://scenes/DayPhase.tscn") as PackedScene
	var ctrl := packed.instantiate() as DayPhaseController
	add_child(ctrl)
	await get_tree().process_frame
	return ctrl


func _test_day_phase_mechanics() -> void:
	var ctrl := await _spawn_day_phase()
	var grandma := ctrl.units[0] as Grandma
	var cousin := ctrl.units[1] as Cousin
	var kid := ctrl.units[2] as KidScout
	var trickster: Trickster = null
	for e in ctrl.enemies:
		if e is Trickster:
			trickster = e

	_assert(ctrl.units.size() == 3 and ctrl.enemies.size() == 2 and trickster != null,
			"Minigra kolejki: 3 jednostki i 2 przeciwników zachowane")

	# Zamiana szyku
	_assert(ctrl.perform_swap(grandma, cousin) and ctrl.queue.index_of(cousin) == 12, "Kolejka: zamiana szyku działa")
	grandma.fatigue_left = 0.0
	cousin.fatigue_left = 0.0
	ctrl.perform_swap(grandma, cousin)
	grandma.fatigue_left = 0.0
	cousin.fatigue_left = 0.0

	# Tarcza Babci
	_assert(grandma.use_ability(ctrl, null) and trickster.is_target_protected(cousin),
			"Kolejka: „A ja tu stałam!” Babci chroni ją i osobę za nią")

	# Lista społeczna Kuzyna
	var pos_before := ctrl.queue.index_of(grandma)
	_assert(cousin.use_ability(ctrl, grandma) and ctrl.queue.index_of(grandma) == pos_before - 1,
			"Kolejka: „Lista społeczna” Kuzyna przesuwa jednostkę do przodu")

	# Stołek i powrót Dzieciaka
	var c_idx := ctrl.queue.index_of(cousin)
	_assert(ctrl.withdraw_unit(cousin, true) and ctrl.queue.get_at(c_idx) is Stool, "Kolejka: stołek trzyma slot")
	kid.fatigue_left = 0.0
	_assert(ctrl.enter_queue(kid) and ctrl.queue.index_of(kid) == c_idx, "Kolejka: Dzieciak wchodzi na stołek")

	# Skrót Dzieciaka i termos
	var kid_idx := ctrl.queue.index_of(kid)
	_assert(kid.use_ability(ctrl, null) and ctrl.queue.index_of(kid) == kid_idx - 1, "Kolejka: skrót Dzieciaka przez piwnicę")
	grandma.change_patience(-40.0)
	var pat_b := grandma.patience
	_assert(ctrl.use_thermos_on(grandma) and grandma.patience > pat_b, "Kolejka: termos odnawia Cierpliwość")

	# Przeciwnicy i Alarm
	grandma.ability_active_left = 0.0
	var k_pos := ctrl.queue.index_of(kid)
	ctrl.trickster_cut_in(kid, trickster, 12.0)
	_assert(ctrl.queue.index_of(kid) == k_pos + 1, "Kolejka: Cwaniak wpycha kumpla przed słabszą jednostkę")
	ctrl.patrol_remove_unit(kid)
	_assert(kid.state == Unit.State.RESERVE, "Kolejka: Patrol MO odsyła spisaną jednostkę do rezerwy")
	GameState.add_suspicion(100.0, "test")
	_assert(GameState.alarm_penalty_pending and trickster.alarm_mode, "Kolejka: Alarm 100% aktywny")

	await _cleanup_node(ctrl)


func _test_victory_and_defeat_queue() -> void:
	var ctrl := await _spawn_day_phase()
	var grandma := ctrl.units[0]
	ctrl.queue.swap_members(grandma, ctrl.queue.get_at(0))
	ctrl._on_serve_timer_timeout()
	ctrl.stock = 0
	ctrl._check_end_conditions()
	_assert(ctrl.finished and ctrl._pending_result.get("victory", false) == true, "Kolejka: warunek zwycięstwa działa")
	await _cleanup_node(ctrl)

	var ctrl2 := await _spawn_day_phase()
	for u in ctrl2.units:
		u.change_patience(-999.0)
	_assert(ctrl2.finished and ctrl2._pending_result.get("victory", true) == false, "Kolejka: warunek porażki działa")
	await _cleanup_node(ctrl2)


func _test_balance_simulation() -> void:
	var prev_scale := Engine.time_scale
	Engine.time_scale = 20.0
	var afk_wins := 0
	var active_wins := 0
	var runs := 4

	for i in range(runs):
		if (await _simulate_run(false, 1000 + i)).get("victory", false):
			afk_wins += 1
		if (await _simulate_run(true, 2000 + i)).get("victory", false):
			active_wins += 1

	Engine.time_scale = prev_scale
	print("[BALANCE] Kolejka AFK: %d/%d | Aktywny gracz: %d/%d" % [afk_wins, runs, active_wins, runs])
	_assert(active_wins >= 3, "Balans kolejki: aktywny gracz wygrywa (%d/%d)" % [active_wins, runs])
	_assert(afk_wins <= 1, "Balans kolejki: AFK przegrywa (%d/%d)" % [afk_wins, runs])


func _simulate_run(active_player: bool, seed_val: int) -> Dictionary:
	var ctrl := await _spawn_day_phase()
	ctrl.rng.seed = seed_val
	ctrl.day_events.setup(ctrl.level, ctrl.rng)
	ctrl.day_events.start()
	var frames := 0
	while not ctrl.finished and frames < 1500:
		if active_player and frames % 5 == 0:
			_run_simple_bot(ctrl)
		await get_tree().process_frame
		frames += 1
	var result := ctrl._pending_result.duplicate()
	ctrl._results_sent = true
	await _cleanup_node(ctrl)
	return result


func _run_simple_bot(ctrl: DayPhaseController) -> void:
	var grandma := ctrl.units[0]
	var cousin := ctrl.units[1]
	var kid := ctrl.units[2]
	if grandma.get_ability_block_reason(ctrl) == "" and (grandma.threat_time > 0.0 or cousin.threat_time > 0.0):
		grandma.use_ability(ctrl, null)
	if cousin.get_ability_block_reason(ctrl) == "":
		var lead := _frontmost_unit(ctrl)
		if lead != null and cousin.is_valid_ability_target(ctrl, lead):
			cousin.use_ability(ctrl, lead)
	if kid.state == Unit.State.RESERVE and kid.get_ability_block_reason(ctrl) == "":
		var tired := _most_tired_queued(ctrl)
		if tired != null and tired.patience <= tired.data.max_patience - 28.0:
			kid.use_ability(ctrl, tired)
	if GameState.thermoses > 0:
		var tired := _most_tired_queued(ctrl)
		if tired != null and tired.get_patience_ratio() < 0.55:
			ctrl.use_thermos_on(tired)


func _frontmost_unit(ctrl: DayPhaseController) -> Unit:
	var best: Unit = null
	var best_idx := 9999
	for u in ctrl.get_queued_units():
		var idx := ctrl.queue.index_of(u)
		if idx >= 0 and idx < best_idx:
			best_idx = idx
			best = u
	return best


func _most_tired_queued(ctrl: DayPhaseController) -> Unit:
	var best: Unit = null
	for u in ctrl.get_queued_units():
		if best == null or u.patience < best.patience:
			best = u
	return best
