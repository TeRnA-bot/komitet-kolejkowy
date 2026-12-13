extends Node
## Kompleksowe testy automatyczne gry „Komitet Kolejkowy v0.2 – Żyjące Osiedle”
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
	print("=== START TESTÓW: KOMITET KOLEJKOWY v0.2 – ŻYJĄCE OSIEDLE ===")

	_test_scene_and_asset_loading()
	await _test_main_menu_v02()
	await _test_assignment_conflicts_and_progression()
	await _test_living_neighborhood_map()
	await _test_three_missions_and_xp_impact()
	await _test_save_and_load_system()
	await _test_seven_day_campaign_and_chapter_summary()
	await _test_day_phase_core_and_balance()

	print("=== PODSUMOWANIE v0.2: %d PASS, %d FAIL ===" % [_passed, _failures.size()])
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
		"res://scenes/ChapterSummary.tscn",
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
		_assert(load(p) is PackedScene, "Załadowano scenę: %s" % p)

	var v_paths := [
		"res://assets/sprites/vehicles/fiat126p.png",
		"res://assets/sprites/vehicles/zuk.png",
		"res://assets/sprites/vehicles/nysa.png",
		"res://assets/sprites/vehicles/autobus_jelcz.png",
		"res://assets/sprites/vehicles/star_delivery.png",
	]
	for vp in v_paths:
		_assert(load(vp) is Texture2D, "Załadowano sprite pojazdu PRL: %s" % vp)

	for audio_name in ["ambient_estate.wav", "ambient_rain.wav", "sfx_click.wav", "sfx_stamp.wav", "sfx_bus_stop.wav", "sfx_door_creak.wav"]:
		_assert(load("res://assets/audio/" + audio_name) is AudioStream, "Załadowano audio: %s" % audio_name)


func _test_main_menu_v02() -> void:
	var menu := (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate() as MainMenu
	add_child(menu)
	await get_tree().process_frame
	_assert(menu.new_game_btn != null and menu.continue_btn != null and menu.load_game_btn != null
			and menu.options_btn != null and menu.quit_btn != null,
			"Menu Główne ma wszystkie 5 przycisków (w tym Wczytaj grę)")
	_assert(menu.music_slider != null and menu.sfx_slider != null,
			"Opcje posiadają oddzielne suwaki głośności otoczenia/muzyki i SFX")
	await _cleanup_node(menu)


func _test_assignment_conflicts_and_progression() -> void:
	GameState.start_new_campaign()

	# 1. Zero duplikatów przydziału na starcie dnia
	var seen: Dictionary = {}
	var has_conflict := false
	for m in GameState.missions.today_missions:
		for mid in GameState.missions.get_assigned(m.id):
			if seen.has(mid):
				has_conflict = true
			seen[mid] = m.id
	_assert(not has_conflict and seen.size() >= 3, "Startowy przydział postaci nie zawiera żadnych konfliktów")

	# 2. Próba przydzielenia osoby zajętej w innej misji zostaje zablokowana!
	var m0 := GameState.missions.today_missions[0]
	var m1 := GameState.missions.today_missions[1]
	var busy_member := GameState.missions.get_assigned(m0.id)[0]
	var try_conflict := GameState.toggle_mission_member(m1.id, busy_member, 2)
	_assert(not try_conflict.get("ok", true), "System blokuje przydzielenie tej samej postaci do 2 misji naraz")

	# 3. Awans doświadczenia (XP -> Poziom 2 i 3)
	var xp1 := GameState.progression.add_xp(&"grandma", 35)
	_assert(xp1.get("leveled_up", false) and GameState.progression.get_level(&"grandma") == 2,
			"Zdobycie 35 XP podnosi Babcię na Poziom 2 i odblokowuje umiejętność")
	var xp2 := GameState.progression.add_xp(&"grandma", 45)
	_assert(xp2.get("leveled_up", false) and GameState.progression.get_level(&"grandma") == 3,
			"Zdobycie 80 XP podnosi Babcię na Poziom 3")


func _test_living_neighborhood_map() -> void:
	GameState.start_new_campaign()
	var hub := (load("res://scenes/NeighborhoodHub.tscn") as PackedScene).instantiate() as NeighborhoodController
	add_child(hub)
	await get_tree().process_frame

	_assert(hub._pin_buttons.size() == 11, "Żyjąca mapa osiedla ma 11 interaktywnych lokacji")
	_assert(hub.ambient_npcs._npcs.size() >= 5, "Mapa posiada animowanych mieszkańców (AmbientNPCSystem)")
	_assert(hub.traffic._vehicles.size() >= 2 and hub.traffic._truck_present,
			"Na ulicach kursują pojazdy PRL, a ciężarówka Star obsługuje aktywną dostawę")
	_assert(hub.event_card.visible, "Wydarzenie dnia jest widoczne bezpośrednio na mapie")
	_assert(not hub.location_anims.active_locations.is_empty(), "Aktywne lokacje mają przypisane animacje")

	# Symuluj kilka klatek i sprawdź czy NPC oraz samochody faktycznie się ruszają!
	var npc_start: Vector2 = hub.ambient_npcs._npcs[0]["pos"]
	var car_start: Vector2 = hub.traffic._vehicles[0]["pos"]
	for _i in range(25):
		await get_tree().process_frame
	var car_moved := car_start.distance_to(hub.traffic._vehicles[0]["pos"]) > 1.0
	_assert(car_moved, "Pojazdy PRL poruszają się po wyznaczonej ulicy")
	var any_npc_moved := false
	for npc in hub.ambient_npcs._npcs:
		if npc.get("walking", false):
			any_npc_moved = true
			break
	_assert(any_npc_moved or npc_start.distance_to(hub.ambient_npcs._npcs[0]["pos"]) > 0.5,
			"Animowani mieszkańcy spacerują po chodnikach osiedla")

	# Test zmiany pory dnia i oświetlenia (Poranek -> Dzień -> Popołudnie -> Wieczór)
	var col_morning: Color = hub.world_modulate.color
	GameState.day_ap = 0
	hub._refresh()
	var col_evening: Color = hub.world_modulate.color
	_assert(col_evening.r < col_morning.r and hub.location_anims.lights_alpha >= 0.85,
			"Wieczór przyciemnia mapę przez CanvasModulate i zapala światła w oknach/latarniach")

	# Test zmiany pogody (Śnieg / Ulewa / Mgła)
	GameState.weather.current_weather = WeatherSystem.Weather.SNOW
	hub._refresh()
	_assert(hub.weather_overlay.weather == WeatherSystem.Weather.SNOW, "WeatherOverlay synchronizuje wariant pogody (Śnieg)")

	await _cleanup_node(hub)


func _test_three_missions_and_xp_impact() -> void:
	GameState.start_new_campaign()
	# Podnieś Babcię na Poz. 2 i Wujka na Poz. 2, aby sprawdzić realny wpływ na misje!
	GameState.progression.add_xp(&"grandma", 35)
	GameState.progression.add_xp(&"uncle", 35)

	# 1. Kolejka: sprawdź bonus Babci Poz. 2 (+20 maks. Cierpliwości -> 140!)
	var m_queue := GameState.missions.today_missions[0]
	_assert(GameState.start_mission(m_queue), "Uruchomiono misję kolejki z kampanii")
	var day_ctrl := (load("res://scenes/DayPhase.tscn") as PackedScene).instantiate() as DayPhaseController
	add_child(day_ctrl)
	await get_tree().process_frame
	_assert(is_equal_approx(day_ctrl.units[0].data.max_patience, 140.0),
			"Rozwój postaci działa w kolejce: Babcia Poz. 2 ma 140 maks. Cierpliwości (+20)")
	await _cleanup_node(day_ctrl)
	GameState.complete_active_mission(true, "Szynka zdobyta!", {"goods_acquired": 3, "units_served": 1})

	# 2. Naprawa windy: sprawdź bonus Wujka Poz. 2 (0 kosztu materiałów i extra próba) + status RESTING po misji
	var m_rep := GameState.missions.today_missions[1]
	_assert(GameState.start_mission(m_rep), "Uruchomiono misję Naprawa windy")
	var rep := (load("res://scenes/RepairMission.tscn") as PackedScene).instantiate() as RepairMissionController
	add_child(rep)
	await get_tree().process_frame
	rep._select_specialist(&"uncle")
	_assert(rep._get_material_cost() == 0 and rep.max_attempts >= 5,
			"Rozwój postaci działa w naprawie: Wujek Poz. 2 ma 0 kosztu materiałów i +2 marginesu błędu")
	rep._select_tool(&"tester")
	rep._on_module_clicked(0)
	rep._select_tool(&"part")
	rep._on_module_clicked(1)
	rep._select_tool(&"material")
	rep._on_module_clicked(2)
	rep._select_tool(&"switch")
	rep._on_module_clicked(3)
	_assert(rep.finished and GameState.missions.get_status(m_rep.id) == &"done_success", "Naprawa windy ukończona sukcesem")
	_assert(GameState.progression.get_status(&"uncle") == MemberProgressionSystem.Status.RESTING,
			"Po ukończeniu misji główny wykonawca (Wujek) przechodzi w status Odpoczywa")
	await _cleanup_node(rep)

	# 3. Konflikt sąsiedzki
	var m_conf := GameState.missions.today_missions[2]
	_assert(GameState.start_mission(m_conf), "Uruchomiono misję Konflikt sąsiedzki")
	var conf := (load("res://scenes/ResidentConflict.tscn") as PackedScene).instantiate() as ResidentConflictController
	add_child(conf)
	await get_tree().process_frame
	conf._select_mediator(&"grandma")
	for _r in range(3):
		var st := conf._get_stages()
		conf._on_choice_picked(st[conf.stage_index]["choices"][0])
	_assert(conf.finished and GameState.missions.get_status(m_conf.id) == &"done_success", "Konflikt sąsiedzki ukończony sukcesem")
	await _cleanup_node(conf)


func _test_save_and_load_system() -> void:
	GameState.start_new_campaign()
	GameState.campaign.day_number = 4
	GameState.weather.set_for_day(4)
	GameState.relationships.resident_trust = 73
	GameState.resources.goods_meat = 9
	GameState.progression.add_xp(&"uncle", 40)
	GameState.unlocked_upgrades.append(&"cellar_reno")
	GameState.begin_phase(&"hub")

	var save_res := SaveSystem.save_to_slot("slot_2")
	_assert(save_res.get("ok", false) and SaveSystem.slot_exists("slot_2"), "Ręczny zapis do Teczki 2 powiódł się")
	var auto_res := SaveSystem.autosave()
	_assert(auto_res.get("ok", false), "Automatyczny zapis (Autosave) powiódł się")

	# Zmień bieżący stan w pamięci, a potem wczytaj slot_2
	GameState.start_new_campaign()
	_assert(GameState.campaign.day_number == 1 and GameState.resources.goods_meat == 2, "Stan zresetowany przed wczytaniem")

	var load_res := SaveSystem.load_from_slot("slot_2")
	_assert(load_res.get("ok", false), "Wczytanie Teczki 2 powiodło się")
	_assert(GameState.campaign.day_number == 4 and GameState.relationships.resident_trust == 73
			and GameState.resources.goods_meat == 9 and GameState.progression.get_level(&"uncle") == 2
			and GameState.has_upgrade(&"cellar_reno"),
			"Wczytany zapis dokładnie odtwarza dzień, Zaufanie, zasoby, XP/poziom i ulepszenia")

	# Zabezpieczenie przed uszkodzonym zapisem (slot_3)
	var bad_path := SaveSystem.get_slot_path("slot_3")
	var f := FileAccess.open(bad_path, FileAccess.WRITE)
	f.store_string("{ USZKODZONY JSON !!!")
	f.close()
	var sum_bad := SaveSystem.read_slot_summary("slot_3")
	var load_bad := SaveSystem.load_from_slot("slot_3")
	_assert(not sum_bad.get("valid", true) and not load_bad.get("ok", true),
			"SaveSystem bezpiecznie odrzuca uszkodzony plik JSON bez awarii")

	# Posprzątaj testowe pliki zapisu
	SaveSystem.delete_slot("slot_2")
	SaveSystem.delete_slot("slot_3")
	SaveSystem.delete_slot(SaveSystem.AUTOSAVE_SLOT)


func _test_seven_day_campaign_and_chapter_summary() -> void:
	GameState.start_new_campaign()
	var day_titles: Dictionary = {}
	var seen_weathers: Dictionary = {}

	for d in range(1, 8):
		_assert(GameState.campaign.day_number == d, "Kampania: aktywny Dzień %d/7" % d)
		var script_d := GameState.campaign.get_day_script()
		day_titles[script_d["title"]] = true
		seen_weathers[GameState.weather.current_weather] = true
		_assert(GameState.missions.today_missions.size() == 3, "Dzień %d posiada 3 unikalne misje" % d)
		_assert(not GameState.random_events.active_event.is_empty(), "Dzień %d posiada wydarzenie" % d)
		# Ukończ po 1 misji dziennie
		var m := GameState.missions.today_missions[0]
		GameState.start_mission(m)
		GameState.complete_active_mission(true, "Zadanie dnia %d wykonane!" % d, {"goods_acquired": 3})
		GameState.build_evening_summary()
		if d < 7:
			GameState.advance_to_next_day()

	_assert(day_titles.size() == 7, "Wszystkie 7 dni Rozdziału I mają unikalne tytuły i scenariusze")
	_assert(seen_weathers.size() >= 5, "Pogoda zmienia się przez różne warianty w trakcie 7 dni (%d wariantów)" % seen_weathers.size())
	_assert(GameState.campaign.should_show_chapter_1_summary(), "Po 7. dniu aktywuje się ekran Podsumowania Rozdziału I")

	var chap := (load("res://scenes/ChapterSummary.tscn") as PackedScene).instantiate() as ChapterSummaryController
	add_child(chap)
	await get_tree().process_frame
	_assert(chap.body_lbl.text.contains("PROTOKÓŁ PODSUMOWANIA 7 DNI"), "Ekran Podsumowania Rozdziału I renderuje raport 7 dni")
	await _cleanup_node(chap)


func _test_day_phase_core_and_balance() -> void:
	var prev_scale := Engine.time_scale
	Engine.time_scale = 20.0
	var afk_wins := 0
	var active_wins := 0
	var runs := 4

	for i in range(runs):
		if (await _simulate_queue(false, 1000 + i)).get("victory", false):
			afk_wins += 1
		if (await _simulate_queue(true, 2000 + i)).get("victory", false):
			active_wins += 1

	Engine.time_scale = prev_scale
	print("[BALANCE] Kolejka AFK: %d/%d | Aktywny gracz: %d/%d" % [afk_wins, runs, active_wins, runs])
	_assert(active_wins >= 3, "Balans kolejki: aktywny gracz wygrywa (%d/%d)" % [active_wins, runs])
	_assert(afk_wins <= 1, "Balans kolejki: AFK przegrywa (%d/%d)" % [afk_wins, runs])


func _simulate_queue(active_player: bool, seed_val: int) -> Dictionary:
	GameState.start_new_run()
	var ctrl := (load("res://scenes/DayPhase.tscn") as PackedScene).instantiate() as DayPhaseController
	add_child(ctrl)
	await get_tree().process_frame
	ctrl.rng.seed = seed_val
	ctrl.day_events.setup(ctrl.level, ctrl.rng)
	ctrl.day_events.start()
	var frames := 0
	while not ctrl.finished and frames < 1500:
		if active_player and frames % 5 == 0:
			_run_bot(ctrl)
		await get_tree().process_frame
		frames += 1
	var result := ctrl._pending_result.duplicate()
	ctrl._results_sent = true
	await _cleanup_node(ctrl)
	return result


func _run_bot(ctrl: DayPhaseController) -> void:
	var grandma := ctrl.units[0]
	var cousin := ctrl.units[1]
	var kid := ctrl.units[2]
	if grandma.get_ability_block_reason(ctrl) == "" and (grandma.threat_time > 0.0 or cousin.threat_time > 0.0):
		grandma.use_ability(ctrl, null)
	if cousin.get_ability_block_reason(ctrl) == "":
		var lead := _frontmost(ctrl)
		if lead != null and cousin.is_valid_ability_target(ctrl, lead):
			cousin.use_ability(ctrl, lead)
	if kid.state == Unit.State.RESERVE and kid.get_ability_block_reason(ctrl) == "":
		var tired := _most_tired(ctrl)
		if tired != null and tired.patience <= tired.data.max_patience - 28.0:
			kid.use_ability(ctrl, tired)
	if GameState.thermoses > 0:
		var tired := _most_tired(ctrl)
		if tired != null and tired.get_patience_ratio() < 0.55:
			ctrl.use_thermos_on(tired)


func _frontmost(ctrl: DayPhaseController) -> Unit:
	var best: Unit = null
	var best_idx := 9999
	for u in ctrl.get_queued_units():
		var idx := ctrl.queue.index_of(u)
		if idx >= 0 and idx < best_idx:
			best_idx = idx
			best = u
	return best


func _most_tired(ctrl: DayPhaseController) -> Unit:
	var best: Unit = null
	for u in ctrl.get_queued_units():
		if best == null or u.patience < best.patience:
			best = u
	return best
