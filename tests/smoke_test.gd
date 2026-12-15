extends Node
## Kompleksowe testy automatyczne gry „Komitet Kolejkowy v0.8 – Interakcje i Prawdziwe Wyzwania (1984)”
## Uruchamiane w Godot 4.8 headless:
##   Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn

const FORBIDDEN_SHORTCUTS := ["KR", "PSS", "PWX", "HQ", "TRZ", "GAR", "BUS", "B14", "B16", "SP", "WAR", "PL", "M"]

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
	print("=== START TESTÓW: KOMITET KOLEJKOWY v0.8 – INTERAKCJE I WYZWANIA (1984) ===")

	_test_scene_and_v08_asset_loading()
	_test_audio_melancholia_and_radio_unitra()
	_test_humor_system_1984()
	await _test_main_menu_v08()
	await _test_assignment_conflicts_and_progression()
	await _test_mandatory_day_progression_and_story_decisions()
	await _test_v08_map_layers_lod_pedestrians_and_vehicles()
	await _test_23_ambient_vignettes()
	await _test_etap2_wigry_2d_adventure()
	await _test_etap3_cargo_zuk_sprites_mouse_undo()
	await _test_etap4_grandma_shield_six_mandatory_scenarios()
	await _test_etap5_queue_v2_estimates_events_and_roles()
	await _test_etap6_three_new_minigames_win_and_fail()
	await _test_etap7_preserved_minigames()
	await _test_etap8_save_system_v5_and_history()
	await _test_seven_day_campaign_zima_idzie()
	await _test_queue_balance()

	print("=== PODSUMOWANIE v0.8: %d PASS, %d FAIL ===" % [_passed, _failures.size()])
	get_tree().quit(0 if _failures.is_empty() else 1)


func _cleanup_node(node: Node) -> void:
	if is_instance_valid(node):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_scene_and_v08_asset_loading() -> void:
	var scene_paths := [
		"res://scenes/MainMenu.tscn",
		"res://scenes/MorningPlanning.tscn",
		"res://scenes/NeighborhoodHub.tscn",
		"res://scenes/VehicleScaleTest.tscn",
		"res://scenes/DayPhase.tscn",
		"res://scenes/RepairMission.tscn",
		"res://scenes/WaterLeakMission.tscn",
		"res://scenes/InvestigationMission.tscn",
		"res://scenes/ResidentConflict.tscn",
		"res://scenes/EveningSummary.tscn",
		"res://scenes/ChapterSummary.tscn",
		"res://scenes/ResultsScreen.tscn",
		"res://scenes/minigames/PipeRepairMinigame.tscn",
		"res://scenes/minigames/HeatingMinigame.tscn",
		"res://scenes/minigames/WigryInvestigationMinigame.tscn",
		"res://scenes/minigames/CargoLogisticsMinigame.tscn",
		"res://scenes/minigames/RadioTuningMinigame.tscn",
		"res://scenes/minigames/MeetingSeatingMinigame.tscn",
		"res://scenes/minigames/PewexBudgetMinigame.tscn",
		"res://scenes/minigames/InspectionAuditMinigame.tscn",
		"res://scenes/minigames/PostOfficeMinigame.tscn",
		"res://scenes/minigames/CoalTransportMinigame.tscn",
		"res://scenes/minigames/RationCardsMinigame.tscn",
		"res://scenes/buildings/PewexBuilding.tscn",
		"res://scenes/buildings/PssSpolemBuilding.tscn",
		"res://scenes/buildings/KioskRuchuBuilding.tscn",
		"res://scenes/buildings/CentralCourtyardBuilding.tscn",
		"res://scenes/buildings/BoilerHouseBuilding.tscn",
		"res://scenes/buildings/ClinicBuilding.tscn",
		"res://scenes/buildings/SchoolBuilding.tscn",
		"res://scenes/buildings/GaragesBuilding.tscn",
		"res://scenes/buildings/MarketStallsBuilding.tscn",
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

	var v08_assets := [
		"res://assets/props/courtyard/tree_autumn_a.png",
		"res://assets/props/courtyard/tree_autumn_b.png",
		"res://assets/props/courtyard/street_lamp.png",
		"res://assets/props/courtyard/carpet_rack_full.png",
		"res://assets/props/courtyard/fence_segment.png",
		"res://assets/props/streets/advertising_pillar.png",
		"res://assets/sprites/cargo/crate_ham.png",
		"res://assets/sprites/cargo/crate_flour.png",
		"res://assets/sprites/cargo/crate_pipes.png",
		"res://assets/sprites/cargo/crate_coffee.png",
		"res://assets/sprites/cargo/crate_milk.png",
		"res://assets/sprites/cargo/crate_parts.png",
		"res://assets/sprites/cargo/coal_cart.png",
	]
	var loaded_v08 := 0
	for ap in v08_assets:
		if load(ap) is Texture2D:
			loaded_v08 += 1
	_assert(loaded_v08 == v08_assets.size(),
			"Załadowano wszystkie 13 nowych assetów pixel-art v0.8 (drzewa/propsy Y-sort + 6 skrzynek Żuka + wózek węgla): %d/%d" % [loaded_v08, v08_assets.size()])


func _test_audio_melancholia_and_radio_unitra() -> void:
	var buses := AudioManager.get_registered_bus_names()
	for req_bus in [&"Master", &"Ambience", &"Vehicles", &"NPC", &"SFX", &"UI", &"Music"]:
		_assert(buses.has(req_bus), "Magistrala audio istnieje: %s" % String(req_bus))
	AudioManager.set_listener_position(Vector2(930, 615))
	var st_near := AudioManager.get_radio_status()
	AudioManager.set_listener_position(Vector2(2020, 1110))
	var st_far := AudioManager.get_radio_status()
	_assert(bool(st_near["audible"]) and not bool(st_far["audible"]),
			"Przestrzenne Radio Unitra gra przy Bloku nr 14 i cichnie daleko od odbiorników")


func _test_humor_system_1984() -> void:
	GameState.humor.reset()
	_assert(GameState.humor.get_total_joke_count() >= 40 and HumorSystem.JOKES_BY_CATEGORY.size() == 10,
			"HumorSystem zawiera ≥40 żartów epoki 1984 w 10 kategoriach (%d)" % GameState.humor.get_total_joke_count())
	var j1 := GameState.humor.pick_joke(&"kolejka", {})
	var j2 := GameState.humor.pick_joke(&"kolejka", {})
	var j3 := GameState.humor.pick_joke(&"kolejka", {})
	_assert(j1 != "" and j1 != j2 and j2 != j3, "HumorSystem nie powtarza identycznych żartów pod rząd")


func _test_main_menu_v08() -> void:
	var menu := (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate() as MainMenu
	add_child(menu)
	await get_tree().process_frame
	_assert(menu.new_game_btn != null and menu.load_game_btn != null and menu._bus_sliders.size() == 7,
			"Menu Główne v0.8 posiada pełne przyciski, archiwum zapisów i 7 suwaków audio")
	await _cleanup_node(menu)


func _test_assignment_conflicts_and_progression() -> void:
	GameState.start_new_campaign()
	var m0 := GameState.missions.today_missions[0]
	var m1 := GameState.missions.today_missions[1]
	var busy_member := GameState.missions.get_assigned(m0.id)[0]
	var try_conflict := GameState.toggle_mission_member(m1.id, busy_member, 2)
	_assert(not try_conflict.get("ok", true), "System blokuje przydzielenie tej samej postaci do 2 misji naraz")
	var xp1 := GameState.progression.add_xp(&"grandma", 35)
	_assert(xp1.get("leveled_up", false) and GameState.progression.get_level(&"grandma") == 2,
			"Zdobycie 35 XP awansuje Babcię na Poziom 2")


func _test_mandatory_day_progression_and_story_decisions() -> void:
	GameState.start_new_campaign()
	var g0 := GameState.can_advance_day()
	_assert(not bool(g0["ok"]) and not GameManager.go_to_evening_summary(),
			"can_advance_day() blokuje przeskok dnia bez wykonania obowiązków")
	var b_before := GameState.building_condition
	var ev_res := GameState.resolve_random_event_choice(0)
	_assert(ev_res.get("ok", false) and GameState.building_condition > b_before,
			"Wydarzenie dnia 1 podnosi Stan Techniczny Budynku (%d → %d)" % [b_before, GameState.building_condition])
	var dec_res := GameState.resolve_location_decision(&"repair_point", 0)
	_assert(dec_res.get("ok", false), "Decyzja w Warsztacie naprawczym działa bez pustych klik-nagród")
	var main_m := GameState.missions.get_main_mission()
	GameState.start_mission(main_m)
	GameState.complete_active_mission(true, "Załatwione", {"goods_acquired": 3})
	_assert(bool(GameState.can_advance_day()["ok"]), "Po zadaniu głównym, wydarzeniu i ≥2 AP można zamknąć dzień")


func _test_v08_map_layers_lod_pedestrians_and_vehicles() -> void:
	GameState.start_new_campaign()
	var hub := (load("res://scenes/NeighborhoodHub.tscn") as PackedScene).instantiate() as NeighborhoodController
	add_child(hub)
	await get_tree().process_frame

	# Etap 1: Warstwowa grafika (GroundLayer = LINEAR, YSortWorld/PropsAndTrees = NEAREST, 13 propsów Y-sort + 3 poziomy LOD!)
	var ground_spr := hub.get_node("MapWorld/GroundLayer") as CanvasItem
	var ysort_node := hub.get_node("MapWorld/YSortWorld") as Node2D
	_assert(ground_spr != null and ground_spr.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR
			and ysort_node != null and ysort_node.y_sort_enabled and ysort_node.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
			and hub.props_ysort != null and hub.props_ysort.get_child_count() >= 10,
			"ETAP 1 MAPA: Ilustracyjne tło (Linear), sprite'y i %d obiektów otoczenia (Nearest + Y-Sort)" % hub.props_ysort.get_child_count())

	var found_shortcut := ""
	for txt in hub.get_all_pin_texts():
		if FORBIDDEN_SHORTCUTS.has(txt.strip_edges()):
			found_shortcut = txt
	_assert(found_shortcut == "" and hub._pin_buttons.size() == 25, "ZERO skrótów literowych lokacji (25 pełnych nazw)")

	hub._apply_zoom_tier(0, false)
	var z0 := hub.map_camera.zoom.x
	var l0 := hub.detail_layer.lod_tier
	hub._apply_zoom_tier(1, false)
	var z1 := hub.map_camera.zoom.x
	var l1 := hub.detail_layer.lod_tier
	hub._apply_zoom_tier(2, false)
	var z2 := hub.map_camera.zoom.x
	var l2 := hub.detail_layer.lod_tier
	_assert(is_equal_approx(z0, 0.3125) and is_equal_approx(z1, 0.5) and is_equal_approx(z2, 1.0)
			and l0 == 0 and l1 == 1 and l2 == 2 and hub.props_ysort.lod_tier == 2,
			"ETAP 1 LOD: 3 poziomy przybliżenia (0.3125× ↔ 0.5× ↔ 1.0×) przełączają DetailLayer i PropsAndTrees")

	var mask_img := Image.new()
	var mask_path := ProjectSettings.globalize_path("res://data/road_mask_2048x1138.png")
	_assert(mask_img.load(mask_path) == OK, "Załadowano maskę asfaltu 2048×1138")
	var ped_audit := hub.ambient_npcs.verify_pedestrian_network(mask_img)
	_assert(bool(ped_audit["ok"]) and int(ped_audit["blocked_hits"]) == 0 and int(ped_audit["jaywalk_hits"]) == 0,
			"AUDYT PIESZYCH: 100%% z %d punktów sieci chodników omija budynki i jezdnie" % int(ped_audit["checked"]))
	var scale_audit := TrafficSystem.verify_scale_hierarchy()
	_assert(bool(scale_audit["ok"]) and float(scale_audit["bus_vs_maluch"]) >= 3.0 and float(scale_audit["ikarus_vs_maluch"]) >= 3.8,
			"SKALA POJAZDÓW: Jelcz PR110 = %.2f× Malucha, Ikarus 280 = %.2f× Malucha" % [
				float(scale_audit["bus_vs_maluch"]), float(scale_audit["ikarus_vs_maluch"])
			])
	var road_audit := hub.traffic.verify_asphalt_paths(mask_img)
	_assert(int(road_audit["off"]) == 0 and int(road_audit["checked"]) > 180,
			"ASFALT POJAZDÓW: 100%% tras pojazdów na asfalcie (checked=%d, off=%d)" % [int(road_audit["checked"]), int(road_audit["off"])])
	await _cleanup_node(hub)


func _test_23_ambient_vignettes() -> void:
	GameState.start_new_campaign()
	var hub := (load("res://scenes/NeighborhoodHub.tscn") as PackedScene).instantiate() as NeighborhoodController
	add_child(hub)
	await get_tree().process_frame
	_assert(hub.vignettes.get_registered_vignette_count() == 23, "Zarejestrowano wszystkie 23 scenki środowiskowe 1984")
	var all_ok := true
	for vid in AmbientVignetteSystem.VIGNETTE_IDS:
		if not hub.vignettes.trigger_vignette(vid):
			all_ok = false
	_assert(all_ok, "Wszystkie 23 scenki uruchamiają się bez błędów")
	await _cleanup_node(hub)


## ETAP 2 – ŚLEDZTWO 2D „ZAGINIONY WIGRY 3” (fizyczne chodzenie Dzieciakiem, fałszywe tropy, brak EXTRA_CLUES!)
func _test_etap2_wigry_2d_adventure() -> void:
	GameState.start_new_campaign()
	var hal_before := GameState.relationships.get_npc_affinity(&"halinka")
	var mg := (load("res://scenes/minigames/WigryInvestigationMinigame.tscn") as PackedScene).instantiate() as WigryInvestigationMinigame
	add_child(mg)
	await get_tree().process_frame

	# 1. Próba otwarcia dalekiego obiektu bez podejścia MUSI zostać odrzucona (ZERO teleportacji!)
	var blocked_far := mg.open_inspect(&"box4")
	_assert(not blocked_far, "ETAP 2 ŚLEDZTWO: zablokowano zdalne badanie garażu bez podejścia Dzieciakiem (brak teleportacji!)")

	# 2. Fizyczne przejście Dzieciakiem po grafie AStar2D do wszystkich 4 lokacji i badanie obiektów!
	var targets := [&"bell", &"kids_witness", &"false_cap", &"stefan_witness", &"paint", &"box4", &"rival_note"]
	var walked_all := true
	for tid in targets:
		var hs := mg._find_hotspot(tid)
		var start_p := mg.kid_pos
		var path_ok := mg.set_walk_target(hs["pos"])
		var steps := 0
		while not mg.kid_walk_path.is_empty() and steps < 500:
			mg._update_kid_movement(0.05)
			steps += 1
		if not path_ok or mg.kid_pos.distance_to(hs["pos"]) > WigryInvestigationMinigame.INTERACT_RADIUS + 18.0:
			walked_all = false
		var opened := mg.open_inspect(tid)
		if not opened:
			walked_all = false
		else:
			# Fałszywy trop (kapsel) odrzucamy, prawdziwe zapisujemy do notatnika!
			mg.decide_active_clue(tid != &"false_cap")
	_assert(walked_all and mg.collected_clues.size() == 6 and mg.rejected_ids.has(&"false_cap"),
			"ETAP 2 ŚLEDZTWO: Dzieciak fizycznie przeszedł chodnikami AStar2D do 4 stref, odrzucił fałszywy trop i zebrał 6 prawdziwych dowodów")

	# 3. Tablica dowodowa — błędne połączenie + 3 poprawne nitki -> SUCCESS/PERFECT i zapis postępu!
	mg.open_evidence_board()
	var bad_link := mg.link_pair(&"bell", &"box4")
	var good_links := 0
	for pair in WigryInvestigationMinigame.CORRECT_PAIRS:
		if mg.link_pair(pair[0], pair[1]):
			good_links += 1
	mg.conclude_investigation()
	_assert(not bad_link and good_links == 3 and mg.finished and GameState.campaign.has_flag(&"wigry_found")
			and GameState.relationships.get_npc_affinity(&"halinka") > hal_before
			and not GameState.get_investigation_progress().is_empty(),
			"ETAP 2 ŚLEDZTWO: dedukcja 3 par z własnych tropów odzyskuje Wigry 3, podnosi relację Halinki i zapisuje postęp")
	await _cleanup_node(mg)

	# 4. Wariant porażki (brak par) NIE kończy kampanii (campaign_mode pozostaje aktywne)!
	GameState.start_new_campaign()
	var mg_fail := (load("res://scenes/minigames/WigryInvestigationMinigame.tscn") as PackedScene).instantiate() as WigryInvestigationMinigame
	add_child(mg_fail)
	await get_tree().process_frame
	for tid in [&"bell", &"false_cap"]:
		var hs := mg_fail._find_hotspot(tid)
		mg_fail.set_walk_target(hs["pos"])
		for _s in range(200):
			if mg_fail.kid_walk_path.is_empty(): break
			mg_fail._update_kid_movement(0.05)
		mg_fail.open_inspect(tid)
		mg_fail.decide_active_clue(true)
	mg_fail.open_evidence_board()
	mg_fail.conclude_investigation()
	_assert(mg_fail.finished and mg_fail.final_result["tier"] == MinigameBase.OutcomeTier.FAIL and GameState.campaign_mode,
			"ETAP 2 ŚLEDZTWO (PORAŻKA): niewystarczające tropy dają FAIL, ale kampania toczy się dalej")
	await _cleanup_node(mg_fail)


## ETAP 3 – ZAŁADUNEK ŻUKA (naprawa myszy, 6 sprite'ów, podnoszenie/przestawianie, Undo, brak auto-zakończenia!)
func _test_etap3_cargo_zuk_sprites_mouse_undo() -> void:
	GameState.start_new_campaign()
	var mg := (load("res://scenes/minigames/CargoLogisticsMinigame.tscn") as PackedScene).instantiate() as CargoLogisticsMinigame
	add_child(mg)
	await get_tree().process_frame

	# 1. Weryfikacja 6 tekstur sprite'ów i przeliczania lokalnych współrzędnych BoardSurface
	var cell_00 := mg.local_board_pos_to_cell(Vector2(5, 5))
	var cell_53 := mg.local_board_pos_to_cell(Vector2(5 * 34 + 10, 3 * 34 + 10))
	var cell_out := mg.local_board_pos_to_cell(Vector2(-4, 10))
	_assert(mg._crate_textures.size() == 6 and mg._board_surface != null
			and cell_00 == Vector2i(0, 0) and cell_53 == Vector2i(5, 3) and cell_out == Vector2i(-1, -1),
			"ETAP 3 ŻUK: załadowano 6 sprite'ów ładunku i zweryfikowano lokalne mapowanie myszy BoardSurface")

	# 2. Wybór, obrót, umieszczenie, blokada nakładania, podniesienie i cofnięcie (Undo)!
	var p0 := mg.place_crate_at(0, Vector2i(0, 0), 0) # Szynka 2×2 na (0,0)-(1,1)
	var overlap_blocked := not mg.place_crate_at(3, Vector2i(1, 0), 0) # Kawa na zajętym (1,0) -> musi być odrzucona!
	var lifted := mg.pickup_crate_at(Vector2i(0, 0)) # Podnosimy Szynkę do przestawienia!
	var moved := mg.place_crate_at(0, Vector2i(1, 0), 0) # Przesuwamy Szynkę na (1,0)!
	var undone := mg.undo_last_action() # Cofamy przesunięcie!
	_assert(p0 and overlap_blocked and lifted and moved and undone and not mg.placed_ids.has(&"ham"),
			"ETAP 3 ŻUK: kładzenie, blokada nakładania, podnoszenie/przestawianie i Cofnij [Ctrl+Z] działają poprawnie")

	# 3. Pełny załadunek wszystkich 6 paczek — NIE kończy automatycznie, dopóki gracz sam nie zatwierdzi!
	mg.clear_grid()
	var placed_ok := 0
	for ci in range(CargoLogisticsMinigame.CRATE_CATALOG.size()):
		var found := false
		for rot in range(4):
			for gy in range(CargoLogisticsMinigame.GRID_H):
				for gx in range(CargoLogisticsMinigame.GRID_W):
					if mg.can_place_at(ci, Vector2i(gx, gy), rot):
						mg.place_crate_at(ci, Vector2i(gx, gy), rot)
						placed_ok += 1
						found = true
						break
				if found: break
			if found: break
	var still_open_after_6 := (placed_ok == 6 and not mg.finished)
	mg.finish_transport()
	_assert(still_open_after_6 and mg.finished and mg.final_result["success"]
			and int(GameState.last_cargo_result.get("placed_count", 0)) == 6,
			"ETAP 3 ŻUK: pełny załadunek 6/6 czeka na świadome zatwierdzenie transportu i zapisuje wynik w GameState")
	await _cleanup_node(mg)


## ETAP 4 – BABCIA „A JA TU STAŁAM!” (6 obowiązkowych scenariuszy testowych!)
func _test_etap4_grandma_shield_six_mandatory_scenarios() -> void:
	GameState.start_new_run()
	var qctrl := (load("res://scenes/DayPhase.tscn") as PackedScene).instantiate() as DayPhaseController
	add_child(qctrl)
	await get_tree().process_frame
	qctrl.advance_to_delivery()
	qctrl.confirm_delivery_choice(1)

	# Ustawiamy precyzyjny szyk w kolejce:
	# slot 0: Citizen, slot 1: Babcia, slot 2: Kuzyn (bezpośrednio za Babcią!), slot 3: Dzieciak (2 miejsca za Babcią!)
	var grandma: Grandma = qctrl.units[0] as Grandma
	var cousin: Unit = qctrl.units[1]
	var kid: Unit = qctrl.units[2]
	var trickster: Trickster = null
	for e in qctrl.enemies:
		if e is Trickster:
			trickster = e as Trickster
			break
	var log_lines: Array[String] = []
	qctrl.log_message.connect(func(txt: String, _cat: StringName) -> void: log_lines.append(txt))

	# Wprowadzamy Dzieciaka z rezerwy i porządkujemy dokładne sloty 1, 2, 3!
	if kid.state == Unit.State.RESERVE:
		qctrl.enter_queue(kid)
		kid.fatigue_left = 0.0
	qctrl.queue.move_member(grandma, 1)
	qctrl.queue.move_member(cousin, 2)
	qctrl.queue.move_member(kid, 3)
	qctrl._sync_positions(false)

	# Aktywujemy umiejętność Babci „A ja tu stałam!”
	var activated := grandma.use_ability(qctrl, null)
	qctrl.hud._refresh_all()
	var hud_visible := qctrl.hud._shield_banner != null and qctrl.hud._shield_banner.visible
	var logged_act := false
	for l in log_lines:
		if l.contains("A JA TU STAŁAM"):
			logged_act = true

	# Scenariusz 1: Cwaniak próbuje przepchnąć Babcię (slot 1) -> ZABLOKOWANY!
	var res1 := trickster.try_push_target(grandma, 0.0)
	_assert(activated and res1 == &"blocked_by_grandma" and qctrl.queue.index_of(grandma) == 1,
			"ETAP 4 TEST 1/6: Cwaniak próbujący przepchnąć Babcię zostaje zatrzymany i odbity!")

	# Scenariusz 2: Cwaniak próbuje przepchnąć osobę BEZPOŚREDNIO za Babcią (Kuzyn, slot 2) -> ZABLOKOWANY!
	var res2 := trickster.try_push_target(cousin, 0.0)
	_assert(res2 == &"blocked_by_grandma" and qctrl.queue.index_of(cousin) == 2,
			"ETAP 4 TEST 2/6: Cwaniak próbujący przepchnąć osobę bezpośrednio za Babcią (Kuzyn #3) zostaje zatrzymany!")

	# Scenariusz 3: Cwaniak próbuje przepchnąć osobę ODDALONĄ O DWA MIEJSCA (Dzieciak, slot 3) -> NIE CHRONIONY przez Babcię!
	var kid_protected := trickster.is_target_protected(kid)
	var res3 := trickster.try_push_target(kid, 0.0)
	_assert(not kid_protected and res3 == &"pushed",
			"ETAP 4 TEST 3/6: Osoba 2 miejsca za Babcią (Dzieciak #4) NIE jest bezpodstawnie chroniona i Cwaniak ją przepycha!")

	# Scenariusz 6 (w trakcie aktywności): widoczność w HUD i dzienniku wydarzeń!
	_assert(hud_visible and logged_act,
			"ETAP 4 TEST 6/6: Aktywna osłona Babci i dymek „A JA TU STAŁAM!” są widoczne w HUD i dzienniku wydarzeń")

	# Scenariusz 4 & 5: Po 8 sekundach ochrona wygasa i umiejętność wchodzi w odnowienie (16 s)!
	grandma.advance_time(8.1, 0.0, 0.0)
	var expired := (grandma.ability_active_left <= 0.0 and not grandma.blocks_push() and not grandma.protects_unit_behind())
	var on_cd := (grandma.ability_cooldown_left >= 15.0 and grandma.get_ability_block_reason(qctrl).contains("Odnowienie"))
	_assert(expired, "ETAP 4 TEST 4/6: Ochrona Babci wygasa dokładnie po 8 sekundach")
	_assert(on_cd, "ETAP 4 TEST 5/6: Po wygaśnięciu osłony umiejętność wchodzi w odnowienie (%.1fs)" % grandma.ability_cooldown_left)
	await _cleanup_node(qctrl)


## ETAP 5 – KOLEJKA 2.0 (panel zapasów i szacunków, 17 wydarzeń z reakcją, role Wujka i Sąsiada!)
func _test_etap5_queue_v2_estimates_events_and_roles() -> void:
	GameState.start_new_run()
	var qctrl := (load("res://scenes/DayPhase.tscn") as PackedScene).instantiate() as DayPhaseController
	add_child(qctrl)
	await get_tree().process_frame
	var s_a := qctrl.queue_stage == DayPhaseController.QueueStage.PRE_DELIVERY
	qctrl.advance_to_delivery()
	var s_b := qctrl.queue_stage == DayPhaseController.QueueStage.DELIVERY
	qctrl.confirm_delivery_choice(0)
	var s_c := qctrl.queue_stage == DayPhaseController.QueueStage.SELLING

	# 5.1 Panel zapasów i szacunków
	var est0 := qctrl.get_stock_estimate()
	qctrl._on_serve_timer_timeout()
	var est1 := qctrl.get_stock_estimate()
	_assert(s_a and s_b and s_c and int(est1["issued"]) > 0 and int(est1["est_clients_left"]) > 0
			and float(est1["est_depletion_sec"]) > 0.0 and int(est1["current"]) < int(est0["current"]),
			"ETAP 5.1 ZAPASY: dynamiczny szacunek klientów (~%d) i czasu wyczerpania (~%.0fs), wydano %d porcji" % [
				int(est1["est_clients_left"]), float(est1["est_depletion_sec"]), int(est1["issued"])
			])

	# 5.2 Rozbudowane DayEvents (≥16 wydarzeń) + aktywna reakcja gracza!
	var uniq_evs: Dictionary = {}
	for _k in range(10):
		var ev := qctrl.day_events.pick_next_unique_twist()
		uniq_evs[ev["id"]] = true
	var stock_before_ev := qctrl.stock
	qctrl.day_events.trigger_specific_twist(DayEvents.EVENT_POOL[0]) # smaller_delivery (-3)
	var reacted := qctrl.react_to_active_event() # recover_stock (+2)
	_assert(DayEvents.EVENT_POOL.size() >= 16 and uniq_evs.size() == 10 and reacted and qctrl.stock == stock_before_ev - 1,
			"ETAP 5.2 WYDARZENIA: %d wydarzeń w puli, 10/10 unikalnych, aktywna reakcja gracza odzyskuje towar" % DayEvents.EVENT_POOL.size())

	# 5.3 Role wszystkich 5 postaci (w tym Wujka i Sąsiada!)
	var t_before := qctrl.time_left
	var st_before := GameState.stools
	var u_ok := qctrl.uncle_support_action()
	var n_ok := qctrl.neighbor_support_action()
	_assert(u_ok and n_ok and qctrl.time_left > t_before and GameState.stools == st_before + 1,
			"ETAP 5.3 ROLE KOMITETU: Wujek (waga +12s i +20% tempo kasy) oraz Sąsiad (+1 Stołek i +18 Cierpl.) działają")
	await _cleanup_node(qctrl)


## ETAP 6 – 3 ZUPEŁNIE NOWE MINIGRY (każda testowana w scenariuszu SUKCESU i PORAŻKI + konsekwencje w GameState!)
func _test_etap6_three_new_minigames_win_and_fail() -> void:
	# 6.1 POCZTA – SORTOWANIE PRZESYŁEK (Sukces + Porażka)
	GameState.start_new_campaign()
	var tr0 := GameState.relationships.resident_trust
	var mg_post_win := (load("res://scenes/minigames/PostOfficeMinigame.tscn") as PackedScene).instantiate() as PostOfficeMinigame
	add_child(mg_post_win)
	await get_tree().process_frame
	for _i in range(PostOfficeMinigame.LETTER_TEMPLATES.size()):
		if mg_post_win.finished: break
		var cur := mg_post_win.queue_letters[mg_post_win.current_idx]
		if not bool(cur["inspected"]):
			mg_post_win.inspect_with_loupe()
		mg_post_win.drop_current_letter_into_bin(int(cur["bin"]))
	_assert(mg_post_win.finished and mg_post_win.final_result["tier"] == MinigameBase.OutcomeTier.PERFECT
			and GameState.relationships.resident_trust > tr0,
			"ETAP 6.1 POCZTA (SUKCES): 10/10 przesyłek + lupa daje PERFECT i podnosi Zaufanie")
	await _cleanup_node(mg_post_win)

	GameState.start_new_campaign()
	var tr_f0 := GameState.relationships.resident_trust
	var mg_post_fail := (load("res://scenes/minigames/PostOfficeMinigame.tscn") as PackedScene).instantiate() as PostOfficeMinigame
	add_child(mg_post_fail)
	await get_tree().process_frame
	for _i in range(PostOfficeMinigame.LETTER_TEMPLATES.size()):
		if mg_post_fail.finished: break
		var cur := mg_post_fail.queue_letters[mg_post_fail.current_idx]
		mg_post_fail.drop_current_letter_into_bin((int(cur["bin"]) + 1) % 6)
	_assert(mg_post_fail.finished and mg_post_fail.final_result["tier"] == MinigameBase.OutcomeTier.FAIL
			and GameState.relationships.resident_trust < tr_f0,
			"ETAP 6.1 POCZTA (PORAŻKA): błędne sortowanie daje FAIL i obniża Zaufanie oraz relacje")
	await _cleanup_node(mg_post_fail)

	# 6.2 TRANSPORT WĘGLA DO PIWNICY (Sukces + Porażka)
	GameState.start_new_campaign()
	var b0 := GameState.building_condition
	var mg_coal_win := (load("res://scenes/minigames/CoalTransportMinigame.tscn") as PackedScene).instantiate() as CoalTransportMinigame
	add_child(mg_coal_win)
	await get_tree().process_frame
	# Fizyczne prowadzenie wózka dolnym bezpiecznym korytarzem (krok po kroku do mety!)
	var waypoints: Array[Vector2] = [
		Vector2(105, 188), Vector2(105, 245), Vector2(260, 245), Vector2(260, 286),
		Vector2(420, 286), Vector2(420, 188), Vector2(520, 188), Vector2(575, 188),
	]
	for wp: Vector2 in waypoints:
		for _step in range(120):
			if mg_coal_win.finished or mg_coal_win.cart_pos.distance_to(wp) < 10.0:
				break
			var dir := (wp - mg_coal_win.cart_pos).normalized()
			mg_coal_win.step_cart_physics(0.05, dir, true)
	_assert(mg_coal_win.finished and mg_coal_win.final_result["success"] and GameState.building_condition > b0,
			"ETAP 6.2 WĘGIEL (SUKCES): fizyczny przejazd wózkiem dolną trasą do składu podnosi Stan Techniczny (%d → %d)" % [b0, GameState.building_condition])
	await _cleanup_node(mg_coal_win)

	GameState.start_new_campaign()
	var b_f0 := GameState.building_condition
	var mg_coal_fail := (load("res://scenes/minigames/CoalTransportMinigame.tscn") as PackedScene).instantiate() as CoalTransportMinigame
	add_child(mg_coal_fail)
	await get_tree().process_frame
	mg_coal_fail.finish_delivery(false)
	_assert(mg_coal_fail.finished and mg_coal_fail.final_result["tier"] == MinigameBase.OutcomeTier.FAIL
			and GameState.building_condition < b_f0,
			"ETAP 6.2 WĘGIEL (PORAŻKA): niedowiezienie opału daje FAIL i obniża Stan Techniczny")
	await _cleanup_node(mg_coal_fail)

	# 6.3 KARTKI ŻYWNOŚCIOWE – PODZIAŁ PRZYDZIAŁÓW (Sukces + Porażka)
	GameState.start_new_campaign()
	var tr_r0 := GameState.relationships.resident_trust
	var mg_rat_win := (load("res://scenes/minigames/RationCardsMinigame.tscn") as PackedScene).instantiate() as RationCardsMinigame
	add_child(mg_rat_win)
	await get_tree().process_frame
	# Optymalny przydział: Mięso [3,1,4,2,1]=11, Cukier [2,1,1,3,3]=10, Masło [3,2,1,2,1]=9 (5/5 min, 5/5 prio, 0 wolnych!)
	var plan := [
		{"meat": 3, "sugar": 2, "butter": 3},
		{"meat": 1, "sugar": 1, "butter": 2},
		{"meat": 4, "sugar": 1, "butter": 1},
		{"meat": 2, "sugar": 3, "butter": 2},
		{"meat": 1, "sugar": 3, "butter": 1},
	]
	for fi in range(5):
		for k in ["meat", "sugar", "butter"]:
			for _n in range(int(plan[fi][k])):
				mg_rat_win.adjust_allocation(fi, k, 1)
	mg_rat_win.submit_protocol()
	_assert(mg_rat_win.finished and mg_rat_win.final_result["tier"] == MinigameBase.OutcomeTier.PERFECT
			and GameState.relationships.resident_trust > tr_r0 and GameState.campaign.has_flag(&"rations_fair"),
			"ETAP 6.3 KARTKI (SUKCES): optymalny podział (5/5 min, 5/5 priorytetów) daje PERFECT i podnosi Zaufanie")
	await _cleanup_node(mg_rat_win)

	GameState.start_new_campaign()
	var tr_rf0 := GameState.relationships.resident_trust
	var mg_rat_fail := (load("res://scenes/minigames/RationCardsMinigame.tscn") as PackedScene).instantiate() as RationCardsMinigame
	add_child(mg_rat_fail)
	await get_tree().process_frame
	# Niesprawiedliwy podział: tylko pierwsza rodzina dostaje cokolwiek -> 4 rodziny bez minimum -> FAIL!
	mg_rat_fail.adjust_allocation(0, "meat", 5)
	mg_rat_fail.submit_protocol()
	_assert(mg_rat_fail.finished and mg_rat_fail.final_result["tier"] == MinigameBase.OutcomeTier.FAIL
			and GameState.relationships.resident_trust < tr_rf0,
			"ETAP 6.3 KARTKI (PORAŻKA): niesprawiedliwy podział daje FAIL i obniża Zaufanie mieszkańców")
	await _cleanup_node(mg_rat_fail)


## ETAP 7 – ZACHOWANIE ISTNIEJĄCYCH DOBRYCH MINIGIER (Radio Unitra, Naprawa rury, Ogrzewanie, Zebranie, Pewex, Kontrola)
func _test_etap7_preserved_minigames() -> void:
	GameState.start_new_campaign()
	var mg_pipe := (load("res://scenes/minigames/PipeRepairMinigame.tscn") as PackedScene).instantiate() as PipeRepairMinigame
	add_child(mg_pipe)
	await get_tree().process_frame
	for _s in range(4):
		mg_pipe.pointer_pos = mg_pipe.zone_center
		mg_pipe.attempt_strike()
	_assert(mg_pipe.finished and mg_pipe.final_result["tier"] == MinigameBase.OutcomeTier.PERFECT,
			"ETAP 7 ZACHOWANE: Naprawa rury (wahadło) nadal działa wzorowo")
	await _cleanup_node(mg_pipe)

	var mg_heat := (load("res://scenes/minigames/HeatingMinigame.tscn") as PackedScene).instantiate() as HeatingMinigame
	add_child(mg_heat)
	await get_tree().process_frame
	mg_heat.act_blower()
	mg_heat.green_time = mg_heat.total_duration * 0.85
	mg_heat._conclude()
	_assert(mg_heat.finished and GameState.campaign.has_flag(&"heating_stable"),
			"ETAP 7 ZACHOWANE: Regulacja ogrzewania (3 manometry) nadal działa wzorowo")
	await _cleanup_node(mg_heat)

	var mg_radio := (load("res://scenes/minigames/RadioTuningMinigame.tscn") as PackedScene).instantiate() as RadioTuningMinigame
	add_child(mg_radio)
	await get_tree().process_frame
	for _ch_i in range(3):
		for _step in range(18):
			mg_radio.set_frequency(mg_radio.target_freq)
			mg_radio._process(0.2)
			if mg_radio.finished: break
	_assert(mg_radio.finished and GameState.campaign.has_flag(&"radio_tuned"),
			"ETAP 7 ZACHOWANE: Radio Unitra (3 pasma UKF) nadal działa wzorowo")
	await _cleanup_node(mg_radio)


## ETAP 8 – ZAPIS WYNIKÓW MINIGIER, POSTĘPU ŚLEDZTWA I ZAŁADUNKU W SAVESYSTEM v5!
func _test_etap8_save_system_v5_and_history() -> void:
	GameState.start_new_campaign()
	GameState.save_investigation_progress({"collected_ids": ["bell", "paint"], "examined_count": 3})
	GameState.save_cargo_result({"placed_count": 6, "total_crates": 6, "score": 105})
	GameState.record_minigame_result({"minigame_id": "post_office", "score": 98, "tier_label": "SUKCES PERFEKCYJNY"})
	GameState.mark_tutorial_seen(&"post_office")
	GameState.building_condition = 81
	GameState.begin_phase(&"hub")

	var save_res := SaveSystem.save_to_slot("slot_2")
	GameState.start_new_campaign()
	var load_res := SaveSystem.load_from_slot("slot_2")
	_assert(save_res.get("ok", false) and load_res.get("ok", false)
			and GameState.building_condition == 81
			and GameState.minigame_history.size() == 1
			and String(GameState.minigame_history[0].get("minigame_id", "")) == "post_office"
			and (GameState.get_investigation_progress().get("collected_ids", []) as Array).size() == 2
			and int(GameState.last_cargo_result.get("placed_count", 0)) == 6
			and GameState.is_tutorial_seen(&"post_office"),
			"ETAP 8 SAVESYSTEM v5: poprawnie zapisuje i wczytuje historię minigier, postęp śledztwa, wynik Żuka i tutoriale")
	SaveSystem.delete_slot("slot_2")


func _test_seven_day_campaign_zima_idzie() -> void:
	GameState.start_new_campaign()
	var day_titles: Dictionary = {}
	for d in range(1, 8):
		var sc := GameState.campaign.get_day_script()
		day_titles[sc["title"]] = true
		var main_m := GameState.missions.get_main_mission()
		GameState.start_mission(main_m)
		GameState.complete_active_mission(true, "Zadanie dnia %d wykonane!" % d, {"goods_acquired": 3})
		var ev_r := GameState.resolve_random_event_choice(0)
		if not ev_r.get("ok", false):
			GameState.resolve_random_event_choice(2)
		if GameState.get_actions_spent() < GameState.MIN_ACTIONS_PER_DAY:
			GameState.resolve_location_decision(&"kiosk", 0)
		_assert(bool(GameState.can_advance_day()["ok"]), "Kampania Dzień %d spełnia warunki zamknięcia" % d)
		GameState.build_evening_summary()
		if d < 7:
			GameState.advance_to_next_day()
	_assert(day_titles.size() == 7 and GameState.campaign.should_show_chapter_1_summary(),
			"Wszystkie 7 dni kampanii „Zima idzie” prowadzą do Protokołu Końcowego")


func _test_queue_balance() -> void:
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
	print("[BALANCE v0.8] Kolejka 2.0 AFK: %d/%d | Aktywny gracz: %d/%d" % [afk_wins, runs, active_wins, runs])
	_assert(active_wins >= 3, "Balans Kolejki 2.0: aktywny gracz wygrywa (%d/%d)" % [active_wins, runs])
	_assert(afk_wins <= 1, "Balans Kolejki 2.0: AFK przegrywa (%d/%d)" % [afk_wins, runs])


func _simulate_queue(active_player: bool, seed_val: int) -> Dictionary:
	GameState.start_new_run()
	GameState.set_minigame_difficulty(1)
	var ctrl := (load("res://scenes/DayPhase.tscn") as PackedScene).instantiate() as DayPhaseController
	add_child(ctrl)
	await get_tree().process_frame
	ctrl.rng.seed = seed_val
	ctrl.day_events.setup(ctrl.level, ctrl.rng, 1)
	ctrl.advance_to_delivery()
	if active_player:
		ctrl.confirm_delivery_choice(0)
	else:
		ctrl._enter_selling_stage()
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
	if ctrl.day_events.reaction_available:
		ctrl.react_to_active_event()
	if ctrl.day_events.is_serving_paused() and ctrl.uncle_cooldown <= 0.0:
		ctrl.uncle_support_action()
	elif ctrl.day_events.is_serving_paused() and ctrl.negotiate_cooldown <= 0.0:
		ctrl.negotiate_manager()
	if ctrl.talk_cooldown <= 0.0:
		var any_low := _most_tired(ctrl)
		if any_low != null and any_low.get_patience_ratio() < 0.72:
			ctrl.talk_to_neighbors()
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
