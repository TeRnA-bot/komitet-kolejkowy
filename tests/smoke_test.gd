extends Node
## Testy automatyczne MVP Etapu 1 – uruchamiane w Godot 4.8 headless jako normalna scena
## (z pełnym cyklem autoloadów GameState i GameManager):
##   Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn

var _failures: Array[String] = []


func _ready() -> void:
	call_deferred("_run_all")


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		printerr("[FAIL] " + msg)
	else:
		print("[PASS] " + msg)


func _run_all() -> void:
	await get_tree().process_frame
	print("=== START TESTÓW: KOMITET KOLEJKOWY (ETAP 1) ===")

	_test_scene_loading()
	await _test_main_menu_and_results_instantiation()
	await _test_day_phase_mechanics()
	await _test_victory_condition()
	await _test_defeat_condition()
	await _test_restart_clean_state()
	await _test_balance_simulation()

	print("=== PODSUMOWANIE: %d błędów ===" % _failures.size())
	get_tree().quit(0 if _failures.is_empty() else 1)


func _test_scene_loading() -> void:
	var paths := [
		"res://scenes/MainMenu.tscn",
		"res://scenes/DayPhase.tscn",
		"res://scenes/ResultsScreen.tscn",
		"res://scenes/units/Grandma.tscn",
		"res://scenes/units/Cousin.tscn",
		"res://scenes/units/KidScout.tscn",
		"res://scenes/enemies/Trickster.tscn",
		"res://scenes/enemies/PolicePatrol.tscn",
		"res://scenes/ui/DayHUD.tscn",
		"res://scenes/ui/UnitCard.tscn",
		"res://scenes/ui/EventLog.tscn",
	]
	for p in paths:
		var packed := load(p) as PackedScene
		_assert(packed != null, "Załadowano scenę: %s" % p)


func _test_main_menu_and_results_instantiation() -> void:
	var menu := (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate() as MainMenu
	add_child(menu)
	await get_tree().process_frame
	_assert(menu.new_game_btn != null and menu.continue_btn != null and menu.options_btn != null and menu.quit_btn != null,
			"MainMenu ma wszystkie 4 wymagane przyciski")
	_assert(menu.continue_btn.disabled, "Przycisk Kontynuuj jest nieaktywny przed rozpoczęciem gry")
	await _cleanup_node(menu)

	GameState.finish_level({
		"victory": true,
		"reason": "Test",
		"level_title": "Dostawa mięsa przed 1 Maja",
		"goods_name": "szynka konserwowa",
		"units_served": 2,
		"units_total": 3,
		"goods_acquired": 6,
		"remaining_patience": [{"name": "Babcia z siatką", "patience": 50, "max_patience": 120, "state": Unit.State.SERVED}],
		"total_patience_left": 50,
		"final_suspicion": 27,
		"final_suspicion_tier": "Spokój",
		"alarm_triggered": false,
	})
	var res := (load("res://scenes/ResultsScreen.tscn") as PackedScene).instantiate() as ResultsScreen
	add_child(res)
	await get_tree().process_frame
	_assert(res.title_label.text.contains("SUKCES") and res.stats_label.text.contains("6 szt."),
			"ResultsScreen poprawnie wyświetla wynik i zdobyty towar")
	await _cleanup_node(res)


func _spawn_day_phase() -> DayPhaseController:
	GameState.start_new_run()
	var packed := load("res://scenes/DayPhase.tscn") as PackedScene
	var ctrl := packed.instantiate() as DayPhaseController
	add_child(ctrl)
	await get_tree().process_frame
	return ctrl


func _cleanup_node(node: Node) -> void:
	if is_instance_valid(node):
		node.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_day_phase_mechanics() -> void:
	var ctrl := await _spawn_day_phase()
	_assert(ctrl.units.size() == 3, "Załadowano 3 jednostki komitetu")
	_assert(ctrl.enemies.size() == 2, "Załadowano 2 przeciwników")

	var grandma := ctrl.units[0] as Grandma
	var cousin := ctrl.units[1] as Cousin
	var kid := ctrl.units[2] as KidScout
	var trickster: Trickster = null
	for e in ctrl.enemies:
		if e is Trickster:
			trickster = e

	_assert(grandma != null and cousin != null and kid != null, "Typy jednostek: Grandma, Cousin, KidScout")
	_assert(trickster != null, "Obecny przeciwnik Trickster")
	_assert(ctrl.queue.index_of(grandma) == 12, "Babcia startuje na slocie 12 (za 12 obywatelami)")
	_assert(ctrl.queue.index_of(cousin) == 13, "Kuzyn startuje na slocie 13 (za Babcią)")
	_assert(kid.state == Unit.State.RESERVE, "Dzieciak startuje w rezerwie")

	# 1. Zamiana szyku w kolejce
	var swapped := ctrl.perform_swap(grandma, cousin)
	_assert(swapped and ctrl.queue.index_of(cousin) == 12 and ctrl.queue.index_of(grandma) == 13,
			"Zamiana szyku Babcia <-> Kuzyn działa")
	grandma.fatigue_left = 0.0
	cousin.fatigue_left = 0.0
	ctrl.perform_swap(grandma, cousin)
	grandma.fatigue_left = 0.0
	cousin.fatigue_left = 0.0

	# 2. Umiejętność Babci: „A ja tu stałam!” chroni ją i Kuzyna ZA nią
	var ab_grandma := grandma.use_ability(ctrl, null)
	_assert(ab_grandma and grandma.blocks_push() and grandma.protects_unit_behind(),
			"Umiejętność Babci aktywuje tarczę i ochronę osoby za nią")
	_assert(trickster.is_target_protected(grandma) and trickster.is_target_protected(cousin),
			"Trickster rozpoznaje ochronę Babci i Kuzyna stojącego za nią")

	# 3. Umiejętność Kuzyna: „Lista społeczna” przesuwa Babcię do przodu i podnosi Podejrzenia
	var susp_before := GameState.suspicion
	var lists_before := GameState.queue_lists
	var pos_before := ctrl.queue.index_of(grandma)
	var ab_cousin := cousin.use_ability(ctrl, grandma)
	_assert(ab_cousin and ctrl.queue.index_of(grandma) == pos_before - 1,
			"Lista społeczna Kuzyna przesuwa wybraną jednostkę o 1 miejsce do przodu")
	_assert(GameState.queue_lists == lists_before - 1 and GameState.suspicion > susp_before,
			"Lista społeczna zużywa listę i zwiększa Podejrzenia")

	# 4. Stołek + powrót z rezerwy na stołek
	var stools_before := GameState.stools
	var c_idx := ctrl.queue.index_of(cousin)
	var withdrew := ctrl.withdraw_unit(cousin, true)
	_assert(withdrew and cousin.state == Unit.State.RESERVE and GameState.stools == stools_before - 1,
			"Wycofanie ze stołkiem stawia stołek i wysyła jednostkę do rezerwy")
	_assert(ctrl.queue.get_at(c_idx) is Stool, "Stołek trzyma dokładnie ten sam slot #%d" % (c_idx + 1))
	kid.fatigue_left = 0.0
	var entered_stool := ctrl.enter_queue(kid)
	_assert(entered_stool and ctrl.queue.index_of(kid) == c_idx,
			"Dzieciak z rezerwy przejmuje miejsce trzymane stołkiem")

	# 5. Skrót Dzieciaka w kolejce („Przez piwnicę!”)
	var kid_idx := ctrl.queue.index_of(kid)
	var ab_kid_q := kid.use_ability(ctrl, null)
	_assert(ab_kid_q and ctrl.queue.index_of(kid) == kid_idx - 1,
			"Dzieciak w kolejce wyprzedza osobę przed sobą przez piwnicę")

	# 6. Termos z herbatą
	grandma.change_patience(-40.0)
	var pat_before := grandma.patience
	var therm_before := GameState.thermoses
	var used_tea := ctrl.use_thermos_on(grandma)
	_assert(used_tea and grandma.patience > pat_before and GameState.thermoses == therm_before - 1,
			"Termos z herbatą odnawia Cierpliwość i zużywa zasób")

	# 7. Atak Cwaniaka (wpycha kumpla przed słabszą jednostkę)
	grandma.ability_active_left = 0.0
	var kid_pos_before := ctrl.queue.index_of(kid)
	var kid_pat_before := kid.patience
	ctrl.trickster_cut_in(kid, trickster, 12.0)
	_assert(ctrl.queue.index_of(kid) == kid_pos_before + 1 and kid.patience < kid_pat_before,
			"Cwaniak wpycha kumpla przed jednostkę, cofa ją i odbiera Cierpliwość")

	# 8. Patrol MO usuwa jednostkę do rezerwy
	ctrl.patrol_remove_unit(kid)
	_assert(kid.state == Unit.State.RESERVE and not ctrl.queue.has(kid),
			"Patrol MO odsyła spisaną jednostkę do rezerwy")

	# 9. Umiejętność Dzieciaka z rezerwy (dostarcza herbatę przez piwnicę)
	kid.ability_cooldown_left = 0.0
	kid.fatigue_left = 0.0
	grandma.change_patience(-40.0)
	var g_pat := grandma.patience
	var ab_kid_res := kid.use_ability(ctrl, grandma)
	_assert(ab_kid_res and kid.on_errand, "Dzieciak z rezerwy rusza przez piwnicę z herbatą")
	for _f in range(55):
		await get_tree().process_frame
	_assert(grandma.patience > g_pat, "Dzieciak dostarczył herbatę i odnowił Cierpliwość Babci")

	# 10. Alarm 100% Podejrzeń
	GameState.add_suspicion(100.0, "test alarmu")
	_assert(GameState.alarm_penalty_pending and trickster.alarm_mode,
			"Osiągnięcie 100 Podejrzeń uruchamia Alarm i flagę kosztu na kolejną noc")

	await _cleanup_node(ctrl)


func _test_victory_condition() -> void:
	var ctrl := await _spawn_day_phase()
	var grandma := ctrl.units[0]
	var front := ctrl.queue.get_at(0)
	ctrl.queue.swap_members(grandma, front)
	ctrl._on_serve_timer_timeout()
	_assert(ctrl.units_served == 1 and ctrl.goods_acquired == ctrl.level.unit_purchase,
			"Jednostka przy drzwiach zostaje obsłużona i zdobywa towar")
	ctrl.stock = 0
	ctrl._check_end_conditions()
	_assert(ctrl.finished and ctrl._pending_result.get("victory", false) == true,
			"Zakończenie poziomu z ≥1 obsłużoną jednostką daje ZWYCIĘSTWO")
	await _cleanup_node(ctrl)


func _test_defeat_condition() -> void:
	var ctrl := await _spawn_day_phase()
	for unit in ctrl.units:
		unit.change_patience(-999.0)
	_assert(ctrl.finished and ctrl._pending_result.get("victory", true) == false,
			"Utrata Cierpliwości przez wszystkie jednostki daje PORAŻKĘ")
	await _cleanup_node(ctrl)


func _test_restart_clean_state() -> void:
	GameState.add_suspicion(90.0, "brudny stan")
	GameState.use_thermos()
	GameState.start_new_run()
	_assert(is_equal_approx(GameState.suspicion, GameState.level.starting_suspicion),
			"Restart resetuje Podejrzenia do wartości startowej")
	_assert(GameState.thermoses == GameState.level.default_thermoses,
			"Restart resetuje zasoby (termosy)")
	_assert(not GameState.alarm_penalty_pending, "Restart czyści flagę alarmu")


## Szybka symulacja balansu: przyspieszony czas (Engine.time_scale = 20) dla porównania
## gry pasywnej (AFK) oraz gry aktywnej (prosty bot używający termosów, list i umiejętności).
func _test_balance_simulation() -> void:
	var prev_scale := Engine.time_scale
	Engine.time_scale = 20.0
	var afk_wins := 0
	var active_wins := 0
	var active_served_total := 0
	var runs := 6

	for i in range(runs):
		var res_afk := await _simulate_run(false, 1000 + i)
		if res_afk.get("victory", false):
			afk_wins += 1
		var res_act := await _simulate_run(true, 2000 + i)
		if res_act.get("victory", false):
			active_wins += 1
		active_served_total += int(res_act.get("units_served", 0))

	Engine.time_scale = prev_scale
	print("[BALANCE] AFK wygrane: %d/%d | Aktywny gracz wygrane: %d/%d (śr. obsłużonych: %.2f)"
			% [afk_wins, runs, active_wins, runs, float(active_served_total) / runs])
	_assert(active_wins >= 5, "Aktywny gracz wygrywa co najmniej 80%% symulacji (%d/%d)" % [active_wins, runs])
	_assert(afk_wins <= 2, "Pasywna gra (AFK) zazwyczaj przegrywa (%d/%d)" % [afk_wins, runs])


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

	if grandma.get_ability_block_reason(ctrl) == "":
		if grandma.threat_time > 0.0 or cousin.threat_time > 0.0:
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

	var lead := _frontmost_unit(ctrl)
	if lead != null and lead.get_patience_ratio() < 0.30 and lead.can_be_moved():
		for other in ctrl.units:
			if other.state == Unit.State.RESERVE and other.can_be_moved() and other.get_patience_ratio() > 0.75:
				ctrl.perform_swap(lead, other)
				break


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
