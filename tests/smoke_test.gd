extends Node
## Kompleksowe testy automatyczne gry „Komitet Kolejkowy v0.3 – Realistyczne Osiedle (1984)”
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
	print("=== START TESTÓW: KOMITET KOLEJKOWY v0.3 – REALISTYCZNE OSIEDLE (1984) ===")

	_test_scene_and_1984_asset_loading()
	_test_audio_7_buses_and_streams()
	await _test_main_menu_v03()
	await _test_assignment_conflicts_and_progression()
	await _test_mandatory_day_progression_and_no_softlock()
	await _test_realistic_1984_traffic_and_pedestrians()
	await _test_15_ambient_vignettes()
	await _test_three_missions_and_xp_impact()
	await _test_save_and_load_system()
	await _test_seven_day_campaign_and_chapter_summary()
	await _test_day_phase_core_and_balance()

	print("=== PODSUMOWANIE v0.3: %d PASS, %d FAIL ===" % [_passed, _failures.size()])
	get_tree().quit(0 if _failures.is_empty() else 1)


func _cleanup_node(node: Node) -> void:
	if is_instance_valid(node):
		node.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_scene_and_1984_asset_loading() -> void:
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

	# Wszystkie 13 modeli izometrycznych 1984 (NE i SW — brak obracania płaskich grafik!)
	var models_1984 := [
		"fiat126p", "fiat125p", "polonez", "syrena",
		"zuk", "nysa", "star200", "smieciarka_mpo",
		"jelcz_pr110", "ikarus_280", "nysa_mo", "fiat125p_karetka", "star_straz",
	]
	var loaded_veh := 0
	for m in models_1984:
		for d in ["ne", "sw"]:
			var path := "res://assets/sprites/vehicles/%s_%s.png" % [m, d]
			if load(path) is Texture2D:
				loaded_veh += 1
	_assert(loaded_veh == models_1984.size() * 2,
			"Załadowano wszystkie kierunkowe sprite'y 3/4 pojazdów 1984 (%d/%d)" % [loaded_veh, models_1984.size() * 2])

	# 4-klatkowa furmanka konna w 4 kierunkach
	var cart_ok := true
	for d in ["ne", "sw", "nw", "se"]:
		var t := load("res://assets/sprites/vehicles/horse_cart_%s.png" % d) as Texture2D
		if t == null or t.get_width() < 200:
			cart_ok = false
	_assert(cart_ok, "Załadowano 4-klatkową animowaną furmankę konną (NE/SW/NW/SE)")

	# Nowi 6-klatkowi mieszkańcy i rekwizyty 1984
	var npc_ok := true
	for n in ["npc_retiree", "npc_woman_bag", "npc_worker", "npc_janitor", "npc_kid_a", "npc_kid_b", "npc_milicjant", "npc_pickpocket", "npc_babcia_kiosk", "npc_shopkeeper"]:
		var t := load("res://assets/sprites/characters/%s.png" % n) as Texture2D
		if t == null or t.get_width() != 144:
			npc_ok = false
	_assert(npc_ok, "Załadowano 10 arkuszy 6-klatkowych (przód+tył) mieszkańców 1984")

	var props_ok := true
	for pr in ["prop_umbrella", "prop_pigeon", "prop_dog", "prop_ball", "prop_milk_crates", "prop_carpet", "prop_laundry", "prop_dumpster"]:
		if not (load("res://assets/sprites/props/%s.png" % pr) is Texture2D):
			props_ok = false
	_assert(props_ok, "Załadowano wszystkie 8 rekwizytów i zwierząt osiedla 1984")


func _test_audio_7_buses_and_streams() -> void:
	var buses := AudioManager.get_registered_bus_names()
	for req_bus in [&"Master", &"Ambience", &"Vehicles", &"NPC", &"SFX", &"UI", &"Music"]:
		_assert(buses.has(req_bus), "Magistrala audio istnieje: %s" % String(req_bus))
	_assert(AudioManager.get_pool_size() >= 10, "AudioManager posiada pulę >=10 równoczesnych odtwarzaczy (%d)" % AudioManager.get_pool_size())
	_assert(AudioManager.get_loaded_stream_count() >= 30, "Załadowano >=30 strumieni audio v0.3 (%d)" % AudioManager.get_loaded_stream_count())

	# Sprawdź długość głównego ambientu (powinien mieć ~60 s, nie 2 s!)
	var amb_stream := load("res://assets/audio/ambient/amb_estate_day.wav") as AudioStream
	_assert(amb_stream != null and amb_stream.get_length() >= 55.0,
			"Główny ambient osiedla jest długą pętlą (%.1f s >= 55 s)" % (amb_stream.get_length() if amb_stream != null else 0.0))
	var mus_stream := load("res://assets/audio/music/music_prl_nostalgia.wav") as AudioStream
	_assert(mus_stream != null and mus_stream.get_length() >= 55.0,
			"Muzyka tła ma długość %.1f s (>= 55 s)" % (mus_stream.get_length() if mus_stream != null else 0.0))

	# Przełączanie środowiskowe i równoczesne odtwarzanie nie powoduje błędów
	AudioManager.set_environment_audio(WeatherSystem.Weather.HEAVY_RAIN, TimeOfDaySystem.Period.EVENING, &"hub")
	var p1 := AudioManager.play_world_sfx(&"veh_maluch", Vector2(400, 220), &"Vehicles")
	var p2 := AudioManager.play_world_sfx(&"env_dog_bark", Vector2(280, 150), &"NPC")
	_assert(p1 and p2, "Pula audio obsługuje jednoczesne odtwarzanie wielu efektów z tłumieniem odległościowym")


func _test_main_menu_v03() -> void:
	var menu := (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate() as MainMenu
	add_child(menu)
	await get_tree().process_frame
	_assert(menu.new_game_btn != null and menu.continue_btn != null and menu.load_game_btn != null
			and menu.options_btn != null and menu.quit_btn != null,
			"Menu Główne ma wszystkie 5 przycisków (w tym Wczytaj grę)")
	_assert(menu._bus_sliders.size() == 7,
			"Opcje posiadają oddzielne suwaki głośności dla wszystkich 7 grup audio")
	_assert(menu.traffic_option != null and menu.debug_paths_check != null,
			"Opcje zawierają konfigurację gęstości ruchu 1984 i przełącznik debugowania ścieżek")
	await _cleanup_node(menu)


func _test_assignment_conflicts_and_progression() -> void:
	GameState.start_new_campaign()

	var seen: Dictionary = {}
	var has_conflict := false
	for m in GameState.missions.today_missions:
		for mid in GameState.missions.get_assigned(m.id):
			if seen.has(mid):
				has_conflict = true
			seen[mid] = m.id
	_assert(not has_conflict and seen.size() >= 3, "Startowy przydział postaci nie zawiera żadnych konfliktów")

	var m0 := GameState.missions.today_missions[0]
	var m1 := GameState.missions.today_missions[1]
	var busy_member := GameState.missions.get_assigned(m0.id)[0]
	var try_conflict := GameState.toggle_mission_member(m1.id, busy_member, 2)
	_assert(not try_conflict.get("ok", true), "System blokuje przydzielenie tej samej postaci do 2 misji naraz")

	var xp1 := GameState.progression.add_xp(&"grandma", 35)
	_assert(xp1.get("leveled_up", false) and GameState.progression.get_level(&"grandma") == 2,
			"Zdobycie 35 XP podnosi Babcię na Poziom 2 i odblokowuje umiejętność")
	var xp2 := GameState.progression.add_xp(&"grandma", 45)
	_assert(xp2.get("leveled_up", false) and GameState.progression.get_level(&"grandma") == 3,
			"Zdobycie 80 XP podnosi Babcię na Poziom 3")


func _test_mandatory_day_progression_and_no_softlock() -> void:
	GameState.start_new_campaign()
	# 1. Na starcie dnia blokada przejścia do kolejnego dnia!
	var g0 := GameState.can_advance_day()
	_assert(not bool(g0["ok"]) and (g0["reasons"] as Array).size() >= 3,
			"can_advance_day() blokuje zakończenie dnia na starcie (brak akcji, celu głównego i wydarzenia)")
	_assert(not GameManager.go_to_evening_summary(),
			"GameManager.go_to_evening_summary() respektuje can_advance_day() i blokuje przeskok")

	# 2. Wykonaj główną misję (1 AP) — nadal za mało akcji i nierozstrzygnięte wydarzenie!
	var main_m := GameState.missions.get_main_mission()
	_assert(main_m != null and main_m.is_main, "Dzień ma wyznaczone Zadanie Główne")
	GameState.start_mission(main_m)
	GameState.complete_active_mission(true, "Główne zadanie załatwione", {"goods_acquired": 3})
	var g1 := GameState.can_advance_day()
	_assert(not bool(g1["ok"]) and bool(g1["main_resolved"]) and int(g1["actions_spent"]) == 1,
			"Po 1 akcji nadal zablokowane (wymagane min. 2 AP oraz wydarzenie dnia)")

	# 3. Rozwiąż obowiązkowe wydarzenie dnia (2. AP) -> teraz dzień MOŻNA zakończyć!
	var ev_res := GameState.resolve_random_event()
	_assert(ev_res.get("ok", false), "Rozwiązano obowiązkowe wydarzenie dnia")
	var g2 := GameState.can_advance_day()
	_assert(bool(g2["ok"]) and int(g2["actions_spent"]) == 2,
			"Po 2 wykorzystanych akcjach, zadaniu głównym i wydarzeniu can_advance_day() odblokowuje koniec dnia!")

	# 4. Test awaryjnego zamknięcia jako porażki (zero softlocku!)
	GameState.start_new_campaign()
	var m_forfeit := GameState.missions.get_main_mission()
	var ff_res := GameState.forfeit_mission(m_forfeit)
	var dis_res := GameState.dismiss_random_event()
	GameState.perform_location_side_action(&"kiosk")
	GameState.perform_location_side_action(&"garages")
	var g3 := GameState.can_advance_day()
	_assert(ff_res.get("ok", false) and dis_res.get("ok", false) and bool(g3["ok"])
			and GameState.campaign.failed_missions_total == 1 and GameState.campaign.dismissed_events_total == 1,
			"Jawne zamknięcie zadania i wydarzenia jako porażki zapisuje konsekwencje i nie dopuszcza do softlocku")


func _test_realistic_1984_traffic_and_pedestrians() -> void:
	GameState.start_new_campaign()
	var hub := (load("res://scenes/NeighborhoodHub.tscn") as PackedScene).instantiate() as NeighborhoodController
	add_child(hub)
	await get_tree().process_frame

	_assert(hub._pin_buttons.size() == 11, "Mapa osiedla ma 11 dyskretnych znaczników lokacji")
	_assert(hub.traffic.get_active_regular_car_count() == 0,
			"Rzadki ruch 1984: na starcie nie ma sztucznego tłoku samochodów osobowych")
	_assert(hub.traffic.get_path_node(&"lane_sw") != null and hub.traffic.get_path_node(&"lane_ne") != null
			and hub.traffic.get_path_node(&"horse_cart") != null,
			"TrafficSystem korzysta z rzeczywistych ścieżek Path2D/Curve2D dopasowanych do mapy")

	# Zespawnuj autobus, pojazd służb i furmankę, sprawdź brak obrotu sprite'ów (rotation == 0)!
	var bus := hub.traffic.spawn_scheduled_bus("jelcz_pr110")
	var mo := hub.traffic.spawn_service_vehicle("nysa_mo", false, 8.0)
	var cart := hub.traffic.spawn_horse_cart()
	_assert(not bus.is_empty() and not mo.is_empty() and not cart.is_empty(),
			"Autobus Jelcz PR110, Nysa MO i 4-klatkowa furmanka konna uruchamiają się na swoich trasach Path2D")

	var any_rotated := false
	for v in hub.traffic.get_active_vehicles():
		var nd: Node2D = v["node"]
		var sp: Sprite2D = v["sprite"]
		if absf(nd.rotation) > 0.001 or absf(sp.rotation) > 0.001:
			any_rotated = true
	_assert(not any_rotated, "Żaden pojazd nie używa obracania płaskiego sprite'u (rotation == 0.0 dla 100% pojazdów)")

	# Symuluj kilka klatek i sprawdź ruch pojazdów + pieszych AStar2D
	var bus_start: Vector2 = bus["pos"]
	var cart_start: Vector2 = cart["pos"]
	for _i in range(25):
		await get_tree().process_frame
	_assert(bus_start.distance_to(bus["pos"]) > 1.0 and cart_start.distance_to(cart["pos"]) > 0.5,
			"Autobus i furmanka płynnie poruszają się po swoich krzywych Curve2D")

	# Piesi AStar2D
	var astar_path := hub.ambient_npcs.astar.get_id_path(0, 20)
	_assert(astar_path.size() >= 6 and Array(astar_path).has(AmbientNPCSystem.CROSSWALK_NODE),
			"Graf AStar2D pieszych prowadzi z Bloku 14 do Bloku 16 wyłącznie chodnikami i przez przejście (węzeł 18)")
	_assert(hub.ambient_npcs.get_npcs().size() == 9, "Osiedle ma 9 zindywidualizowanych mieszkańców z harmonogramami")

	# Reakcja pieszych na deszcz (parasole!) i wieczór (światła + dzieci wracają do domów)
	GameState.weather.current_weather = WeatherSystem.Weather.LIGHT_RAIN
	hub._refresh()
	var umbrellas := 0
	for npc in hub.ambient_npcs.get_npcs():
		if (npc["umbrella"] as Sprite2D).visible:
			umbrellas += 1
	_assert(umbrellas >= 4, "Podczas deszczu dorośli mieszkańcy niosą parasole (%d parasoli)" % umbrellas)

	var col_day: Color = hub.world_modulate.color
	GameState.day_ap = 0
	hub._refresh()
	var col_ev: Color = hub.world_modulate.color
	_assert(col_ev.r < col_day.r and hub.location_anims.lights_alpha >= 0.85,
			"Wieczór przyciemnia mapę przez CanvasModulate i zapala światła okien, TV i latarni")

	# Debug mode (domyślnie wyłączony, przełączany poprawnie)
	_assert(not hub.debug_overlay.enabled, "Debug ścieżek jest domyślnie wyłączony w normalnej rozgrywce")
	hub.debug_overlay.set_enabled(true)
	await get_tree().process_frame
	_assert(hub.debug_overlay.enabled and hub.debug_overlay.visible, "Tryb debug ścieżek aktywuje nakładkę Path2D + AStar2D")
	hub.debug_overlay.set_enabled(false)

	await _cleanup_node(hub)


func _test_15_ambient_vignettes() -> void:
	GameState.start_new_campaign()
	var hub := (load("res://scenes/NeighborhoodHub.tscn") as PackedScene).instantiate() as NeighborhoodController
	add_child(hub)
	await get_tree().process_frame

	_assert(hub.vignettes.get_registered_vignette_count() == 15,
			"Zarejestrowano wszystkie 15 rzadkich scenek środowiskowych w tle")
	var all_ok := true
	for vid in AmbientVignetteSystem.VIGNETTE_IDS:
		if not hub.vignettes.trigger_vignette(vid):
			all_ok = false
		await get_tree().process_frame
	_assert(all_ok, "Wszystkie 15 scenek środowiskowych uruchamia się i animuje bez błędów")

	await _cleanup_node(hub)


func _test_three_missions_and_xp_impact() -> void:
	GameState.start_new_campaign()
	GameState.progression.add_xp(&"grandma", 35)
	GameState.progression.add_xp(&"uncle", 35)

	# 1. Kolejka
	var m_queue := GameState.missions.today_missions[0]
	_assert(GameState.start_mission(m_queue), "Uruchomiono misję kolejki z kampanii")
	var day_ctrl := (load("res://scenes/DayPhase.tscn") as PackedScene).instantiate() as DayPhaseController
	add_child(day_ctrl)
	await get_tree().process_frame
	_assert(is_equal_approx(day_ctrl.units[0].data.max_patience, 140.0),
			"Rozwój postaci działa w kolejce: Babcia Poz. 2 ma 140 maks. Cierpliwości (+20)")
	await _cleanup_node(day_ctrl)
	GameState.complete_active_mission(true, "Szynka zdobyta!", {"goods_acquired": 3, "units_served": 1})

	# 2. Naprawa windy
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
	GameState.actions_spent_today = 2
	GameState.progression.add_xp(&"uncle", 40)
	GameState.unlocked_upgrades.append(&"cellar_reno")
	GameState.begin_phase(&"hub")

	var save_res := SaveSystem.save_to_slot("slot_2")
	_assert(save_res.get("ok", false) and SaveSystem.slot_exists("slot_2"), "Ręczny zapis v3 do Teczki 2 powiódł się")
	var auto_res := SaveSystem.autosave()
	_assert(auto_res.get("ok", false), "Automatyczny zapis (Autosave) powiódł się")

	GameState.start_new_campaign()
	var load_res := SaveSystem.load_from_slot("slot_2")
	_assert(load_res.get("ok", false), "Wczytanie Teczki 2 powiodło się")
	_assert(GameState.campaign.day_number == 4 and GameState.relationships.resident_trust == 73
			and GameState.resources.goods_meat == 9 and GameState.actions_spent_today == 2
			and GameState.progression.get_level(&"uncle") == 2 and GameState.has_upgrade(&"cellar_reno"),
			"Wczytany zapis v3 dokładnie odtwarza dzień, punkty akcji, Zaufanie, zasoby, XP i ulepszenia")

	var bad_path := SaveSystem.get_slot_path("slot_3")
	var f := FileAccess.open(bad_path, FileAccess.WRITE)
	f.store_string("{ USZKODZONY JSON !!!")
	f.close()
	var sum_bad := SaveSystem.read_slot_summary("slot_3")
	var load_bad := SaveSystem.load_from_slot("slot_3")
	_assert(not sum_bad.get("valid", true) and not load_bad.get("ok", true),
			"SaveSystem bezpiecznie odrzuca uszkodzony plik JSON bez awarii")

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
		# Spełnij wszystkie warunki can_advance_day()!
		var main_m := GameState.missions.get_main_mission()
		GameState.start_mission(main_m)
		GameState.complete_active_mission(true, "Zadanie dnia %d wykonane!" % d, {"goods_acquired": 3})
		var ev_r := GameState.resolve_random_event()
		if not ev_r.get("ok", false):
			GameState.dismiss_random_event()
		if GameState.get_actions_spent() < GameState.MIN_ACTIONS_PER_DAY:
			GameState.perform_location_side_action(&"kiosk")
		_assert(bool(GameState.can_advance_day()["ok"]), "Dzień %d spełnia warunki zamknięcia dnia" % d)
		GameState.build_evening_summary()
		if d < 7:
			GameState.advance_to_next_day()

	_assert(day_titles.size() == 7, "Wszystkie 7 dni Rozdziału I mają unikalne tytuły i scenariusze")
	_assert(seen_weathers.size() >= 5, "Pogoda zmienia się przez różne warianty w trakcie 7 dni (%d wariantów)" % seen_weathers.size())
	_assert(GameState.campaign.should_show_chapter_1_summary(), "Po 7. dniu aktywuje się ekran Podsumowania Rozdziału I")

	var chap := (load("res://scenes/ChapterSummary.tscn") as PackedScene).instantiate() as ChapterSummaryController
	add_child(chap)
	await get_tree().process_frame
	_assert(chap.body_lbl.text.contains("ROK 1984") and chap.body_lbl.text.contains("OSIĄGNIĘCIA KOMITETU"),
			"Ekran Podsumowania Rozdziału I wyświetla raport 1984 i osiągnięcia")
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
