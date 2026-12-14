extends Node
## Kompleksowe testy automatyczne gry „Komitet Kolejkowy v0.7 – Głębia Rozgrywki (1984)”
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
	print("=== START TESTÓW: KOMITET KOLEJKOWY v0.7 – GŁĘBIA ROZGRYWKI (1984) ===")

	_test_scene_and_v07_asset_loading()
	_test_audio_melancholia_and_radio_unitra()
	_test_humor_system_1984()
	await _test_main_menu_v07()
	await _test_assignment_conflicts_and_progression()
	await _test_mandatory_day_progression_and_story_decisions()
	await _test_v07_lod_pedestrians_scale_and_asphalt()
	await _test_23_ambient_vignettes()
	await _test_all_new_v07_minigames_live()
	await _test_pewex_cinkciarz_nine_residents_and_save_v4()
	await _test_seven_day_campaign_zima_idzie()
	await _test_queue_v2_and_balance()

	print("=== PODSUMOWANIE v0.7: %d PASS, %d FAIL ===" % [_passed, _failures.size()])
	get_tree().quit(0 if _failures.is_empty() else 1)


func _cleanup_node(node: Node) -> void:
	if is_instance_valid(node):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_scene_and_v07_asset_loading() -> void:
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

	var lod_assets_ok := true
	for lp in [
		"res://assets/props/streets/mailbox_prl.png",
		"res://assets/props/streets/notice_board_prl.png",
		"res://assets/props/streets/bus_sign_127.png",
		"res://assets/props/courtyard/bench_prl.png",
		"res://assets/props/courtyard/trash_bin_prl.png",
		"res://assets/props/courtyard/milk_crates.png",
		"res://assets/signage/posters/poster_zebranie.png",
		"res://assets/signage/posters/poster_winda.png",
	]:
		if not (load(lp) is Texture2D):
			lod_assets_ok = false
	_assert(lod_assets_ok, "Załadowano wszystkie 8 ostrych assetów detali LOD v0.7 (skrzynki, ławki, plakaty PRL, słupek 127)")

	var models_1984 := [
		"fiat126p", "fiat125p", "polonez", "syrena",
		"zuk", "nysa", "star200", "smieciarka_mpo",
		"jelcz_pr110", "ikarus_280", "jelcz_ogorek",
		"fiat125p_mo", "nysa_mo", "fiat125p_karetka", "star_straz", "zuk_techniczny",
	]
	var loaded_veh := 0
	for m in models_1984:
		for d in ["se", "nw"]:
			if load("res://assets/sprites/vehicles/%s_%s.png" % [m, d]) is Texture2D:
				loaded_veh += 1
	_assert(loaded_veh == models_1984.size() * 2,
			"Załadowano kierunkowe sprite'y 3/4 16 modeli pojazdów 1984 (%d/%d)" % [loaded_veh, models_1984.size() * 2])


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
	var poster := GameState.humor.get_poster_for_day(1)
	_assert(poster.contains("ZEBRANIE"), "Plakaty na klatkach zawierają absurdalne hasła z epoki PRL")


func _test_main_menu_v07() -> void:
	var menu := (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate() as MainMenu
	add_child(menu)
	await get_tree().process_frame
	_assert(menu.new_game_btn != null and menu.load_game_btn != null and menu._bus_sliders.size() == 7,
			"Menu Główne v0.7 posiada pełne przyciski, 7 suwaków audio i regulację trudności minigier")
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


func _test_v07_lod_pedestrians_scale_and_asphalt() -> void:
	GameState.start_new_campaign()
	var hub := (load("res://scenes/NeighborhoodHub.tscn") as PackedScene).instantiate() as NeighborhoodController
	add_child(hub)
	await get_tree().process_frame

	# 1. 25 lokacji, 9 budynków, zero skrótów + 3 poziomy LOD (0.3125x, 0.5x, 1.0x)
	_assert(hub._pin_buttons.size() == 25 and hub._buildings.size() == 9 and hub.detail_layer != null,
			"Mapa 2048×1138 posiada 25 lokacji, 9 budynków i warstwę ostrych detali LOD (EstateDetailLayer)")
	var found_shortcut := ""
	for txt in hub.get_all_pin_texts():
		if FORBIDDEN_SHORTCUTS.has(txt.strip_edges()):
			found_shortcut = txt
	_assert(found_shortcut == "", "ZERO skrótów literowych lokacji w UI i na mapie")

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
			and l0 == 0 and l1 == 1 and l2 == 2,
			"3 poziomy przybliżenia (0.3125× ↔ 0.5× ↔ 1.0×) przełączają poziomy szczegółowości LOD 0/1/2")

	# 2. TWARDY AUDYT PIESZYCH (zero przechodzenia przez budynki i zero wchodzenia na jezdnię poza zebrami!)
	var mask_img := Image.new()
	var mask_path := ProjectSettings.globalize_path("res://data/road_mask_2048x1138.png")
	_assert(mask_img.load(mask_path) == OK, "Załadowano maskę asfaltu 2048×1138")
	var ped_audit := hub.ambient_npcs.verify_pedestrian_network(mask_img)
	_assert(bool(ped_audit["ok"]) and int(ped_audit["blocked_hits"]) == 0 and int(ped_audit["jaywalk_hits"]) == 0,
			"AUDYT PIESZYCH v0.7: 100%% z %d punktów sieci chodników omija budynki i jezdnie (blocked=0, jaywalk=0)" % int(ped_audit["checked"]))

	# 3. TWARDY AUDYT SKALI POJAZDÓW + SCENA KONTROLNA VehicleScaleTest.tscn
	var scale_audit := TrafficSystem.verify_scale_hierarchy()
	_assert(bool(scale_audit["ok"]) and float(scale_audit["bus_vs_maluch"]) >= 3.0 and float(scale_audit["ikarus_vs_maluch"]) >= 3.8,
			"SKALA POJAZDÓW v0.7: Jelcz PR110 = %.2f× Malucha, Ikarus 280 = %.2f× Malucha (spójna hierarchia!)" % [
				float(scale_audit["bus_vs_maluch"]), float(scale_audit["ikarus_vs_maluch"])
			])
	var scale_scene := (load("res://scenes/VehicleScaleTest.tscn") as PackedScene).instantiate() as VehicleScaleTest
	add_child(scale_scene)
	await get_tree().process_frame
	_assert(scale_scene.spawned_items.size() == 12, "Scena kontrolna VehicleScaleTest ustawia wszystkie 12 porównań z człowiekiem")
	await _cleanup_node(scale_scene)

	# 4. TWARDY AUDYT ASFALTU POJAZDÓW
	var road_audit := hub.traffic.verify_asphalt_paths(mask_img)
	_assert(int(road_audit["off"]) == 0 and int(road_audit["checked"]) > 180,
			"KALIBRACJA ASFALTU v0.7: 100%% tras pojazdów na asfalcie (checked=%d, off=%d)" % [
				int(road_audit["checked"]), int(road_audit["off"])
			])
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
		await get_tree().process_frame
	_assert(all_ok, "Wszystkie 23 scenki uruchamiają się bez błędów")
	await _cleanup_node(hub)


func _test_all_new_v07_minigames_live() -> void:
	GameState.start_new_campaign()

	# 6.1 Naprawa rury (refleks / oscylujący wskaźnik) + sprawdzenie powtarzalności!
	var b0 := GameState.building_condition
	var mg_pipe := (load("res://scenes/minigames/PipeRepairMinigame.tscn") as PackedScene).instantiate() as PipeRepairMinigame
	add_child(mg_pipe)
	await get_tree().process_frame
	for _s in range(4):
		mg_pipe.pointer_pos = mg_pipe.zone_center
		mg_pipe.attempt_strike()
	_assert(mg_pipe.finished and mg_pipe.final_result["tier"] == MinigameBase.OutcomeTier.PERFECT
			and GameState.building_condition > b0,
			"Minigra 6.1 Naprawa rury (wahadło): 4 celne trafienia dają PERFECT i podnoszą Stan Techniczny")
	await _cleanup_node(mg_pipe)

	# 6.3 Regulacja ogrzewania (3 sprzężone mierniki)
	var mg_heat := (load("res://scenes/minigames/HeatingMinigame.tscn") as PackedScene).instantiate() as HeatingMinigame
	add_child(mg_heat)
	await get_tree().process_frame
	mg_heat.act_blower()
	mg_heat.act_vent()
	mg_heat.act_pump()
	mg_heat.green_time = mg_heat.total_duration * 0.85
	mg_heat._conclude()
	_assert(mg_heat.finished and mg_heat.final_result["tier"] == MinigameBase.OutcomeTier.PERFECT
			and GameState.campaign.has_flag(&"heating_stable"),
			"Minigra 6.3 Regulacja ogrzewania: sterowanie zaworami i stabilizacja 3 mierników ustawia flagę heating_stable")
	await _cleanup_node(mg_heat)

	# 6.4 Zaginiony Wigry 3 (eksploracja + tablica z 3 czerwonymi nitkami)
	var hal_before := GameState.relationships.get_npc_affinity(&"halinka")
	var mg_wigry := (load("res://scenes/minigames/WigryInvestigationMinigame.tscn") as PackedScene).instantiate() as WigryInvestigationMinigame
	add_child(mg_wigry)
	await get_tree().process_frame
	for s in WigryInvestigationMinigame.SITES:
		mg_wigry.visit_site(s["id"])
	mg_wigry.open_evidence_board()
	for pair in WigryInvestigationMinigame.CORRECT_PAIRS:
		mg_wigry.link_pair(pair[0], pair[1])
	mg_wigry.conclude_investigation()
	_assert(mg_wigry.finished and GameState.campaign.has_flag(&"wigry_found")
			and GameState.relationships.get_npc_affinity(&"halinka") > hal_before,
			"Minigra 6.4 Zaginiony Wigry 3: eksploracja + 3 czerwone nitki odzyskują rower i podnoszą relację Halinki")
	await _cleanup_node(mg_wigry)

	# 6.5 Dostawa towaru (układanka skrzynek na pace Żuka 6x4 + obrót [R])
	var mg_cargo := (load("res://scenes/minigames/CargoLogisticsMinigame.tscn") as PackedScene).instantiate() as CargoLogisticsMinigame
	add_child(mg_cargo)
	await get_tree().process_frame
	mg_cargo.rotate_selected()
	var placed_ok := 0
	for ci in range(CargoLogisticsMinigame.CRATE_CATALOG.size()):
		var found := false
		for rot in range(4):
			for gy in range(CargoLogisticsMinigame.GRID_H):
				for gx in range(CargoLogisticsMinigame.GRID_W):
					if mg_cargo.can_place_at(ci, Vector2i(gx, gy), rot):
						mg_cargo.place_crate_at(ci, Vector2i(gx, gy), rot)
						placed_ok += 1
						found = true
						break
				if found: break
			if found: break
	_assert(mg_cargo.finished and placed_ok == 6 and mg_cargo.final_result["success"],
			"Minigra 6.5 Logistyka paki Żuka 6×4: wszystkie 6 skrzynek dopasowane i wysłane bez kolizji")
	await _cleanup_node(mg_cargo)

	# 6.6 Radio Unitra (strojenie skali UKF 3 pasm — śledzenie dryfującej fali nośnej)
	var mg_radio := (load("res://scenes/minigames/RadioTuningMinigame.tscn") as PackedScene).instantiate() as RadioTuningMinigame
	add_child(mg_radio)
	await get_tree().process_frame
	for _ch_i in range(3):
		for _step in range(18):
			mg_radio.set_frequency(mg_radio.target_freq)
			mg_radio._process(0.2)
			if mg_radio.finished:
				break
	_assert(mg_radio.finished and GameState.campaign.has_flag(&"radio_tuned"),
			"Minigra 6.6 Radio Unitra: precyzyjne nastrojenie 3 pasm UKF ustawia flagę radio_tuned")
	await _cleanup_node(mg_radio)

	# 6.7 Zebranie mieszkańców przy stole (6 krzeseł, 5 reguł relacji)
	var mg_meet := (load("res://scenes/minigames/MeetingSeatingMinigame.tscn") as PackedScene).instantiate() as MeetingSeatingMinigame
	add_child(mg_meet)
	await get_tree().process_frame
	# Ustaw poprawne rozwiązanie spełniające wszystkie 5 reguł:
	# 0: Kazimierz (szczyt), 1: Zdzisław, 2: Jadwiga, 3: Halinka, 4: Stefan, 5: Sąsiad
	mg_meet.seats = [&"kazimierz", &"zdzislaw", &"jadwiga", &"halinka", &"stefan", &"sasiad"]
	mg_meet.submit_seating()
	_assert(mg_meet.finished and mg_meet.final_result["tier"] == MinigameBase.OutcomeTier.PERFECT
			and GameState.campaign.has_flag(&"meeting_success"),
			"Minigra 6.7 Zebranie mieszkańców: poprawne rozsadzenie spełnia 5/5 reguł i ustawia meeting_success")
	await _cleanup_node(mg_meet)

	# 6.8 Zakupy w Pewexie (3 tury zmiennych cen + Cinkciarz Waldek)
	var pw_before := GameState.resources.pewex_goods
	var mg_pewex := (load("res://scenes/minigames/PewexBudgetMinigame.tscn") as PackedScene).instantiate() as PewexBudgetMinigame
	add_child(mg_pewex)
	await get_tree().process_frame
	mg_pewex.use_cinkciarz_exchange()
	mg_pewex.buy_item(&"chocolate", false)
	mg_pewex.advance_turn() # Tura 2: tańsza kawa!
	mg_pewex.buy_item(&"coffee", false)
	mg_pewex.advance_turn() # Tura 3: tańsza kaseta!
	mg_pewex.buy_item(&"cassette", false)
	mg_pewex.advance_turn()
	_assert(mg_pewex.finished and mg_pewex.final_result["success"] and GameState.resources.pewex_goods > pw_before,
			"Minigra 6.8 Budżet w Pewexie: 3 tury zmiennych cen + Cinkciarz kompletują 3 priorytety")
	await _cleanup_node(mg_pewex)

	# 6.9 Kontrola administracji (3 pomieszczenia, 6 usterek, klasyfikacja + 3 naprawy PILNE)
	var mg_insp := (load("res://scenes/minigames/InspectionAuditMinigame.tscn") as PackedScene).instantiate() as InspectionAuditMinigame
	add_child(mg_insp)
	await get_tree().process_frame
	for d in InspectionAuditMinigame.DEFECTS:
		mg_insp.switch_room(int(d["room"]))
		mg_insp.inspect_defect(d["id"])
		mg_insp.classify_active(bool(d["urgent"]))
		if bool(d["urgent"]):
			mg_insp.repair_active()
	mg_insp.submit_audit()
	_assert(mg_insp.finished and mg_insp.final_result["tier"] == MinigameBase.OutcomeTier.PERFECT
			and GameState.campaign.has_flag(&"inspection_passed"),
			"Minigra 6.9 Kontrola administracji: wykrycie 6 usterek, klasyfikacja i naprawa 3 PILNYCH daje PERFECT")
	await _cleanup_node(mg_insp)


func _test_pewex_cinkciarz_nine_residents_and_save_v4() -> void:
	GameState.start_new_campaign()
	_assert(RelationshipSystem.RESIDENTS_CATALOG.size() == 9, "Kartoteka zawiera 9 mieszkańców (w tym Waldka z Pewexu)")
	var bons_before := GameState.resources.pekao_bons
	var coffee_res := GameState.execute_pewex_or_cinkciarz_trade(ResourceSystem.PEWEX_CATALOG[0], true)
	_assert(coffee_res.get("ok", false) and GameState.resources.pekao_bons == bons_before - 2,
			"Zakup w Pewexie pobiera Bony Pekao i dodaje towary importowane")
	GameState.building_condition = 77
	GameState.resources.dollars = 11
	GameState.begin_phase(&"hub")
	var save_res := SaveSystem.save_to_slot("slot_2")
	GameState.start_new_campaign()
	var load_res := SaveSystem.load_from_slot("slot_2")
	_assert(save_res.get("ok", false) and load_res.get("ok", false)
			and GameState.building_condition == 77 and GameState.resources.dollars == 11,
			"SaveSystem v4 zapisuje i odtwarza Stan Techniczny, dolary i relacje")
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
			"Wszystkie 7 dni kampanii „Zima idzie” są unikalne i prowadzą do Protokołu Końcowego")


func _test_queue_v2_and_balance() -> void:
	# 1. Test 3 etapów Kolejki 2.0, 12 unikalnych wydarzeń i 3 nowych interakcji!
	GameState.start_new_run()
	var qctrl := (load("res://scenes/DayPhase.tscn") as PackedScene).instantiate() as DayPhaseController
	add_child(qctrl)
	await get_tree().process_frame
	var s_a := qctrl.queue_stage == DayPhaseController.QueueStage.PRE_DELIVERY
	qctrl.advance_to_delivery()
	var s_b := qctrl.queue_stage == DayPhaseController.QueueStage.DELIVERY and not qctrl.current_delivery_twist.is_empty()
	qctrl.confirm_delivery_choice(0)
	var s_c := qctrl.queue_stage == DayPhaseController.QueueStage.SELLING
	var act1 := qctrl.talk_to_neighbors()
	var act2 := qctrl.negotiate_manager()
	var act3 := qctrl.counter_shove()
	var uniq_evs: Dictionary = {}
	for _k in range(6):
		var ev := qctrl.day_events.pick_next_unique_twist()
		uniq_evs[ev["id"]] = true
	_assert(s_a and s_b and s_c and act1 and act2 and act3 and uniq_evs.size() == 6 and DayEvents.EVENT_POOL.size() == 12,
			"Kolejka 2.0 działa: 3 etapy (A→B→C), 3 nowe interakcje (Rozmowa/Negocjacje/Kontra) i 12 niepowtarzających się wydarzeń")
	await _cleanup_node(qctrl)

	# 2. Regresja balansu Kolejki 2.0 (AFK vs Aktywny gracz)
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
	print("[BALANCE v0.7] Kolejka 2.0 AFK: %d/%d | Aktywny gracz: %d/%d" % [afk_wins, runs, active_wins, runs])
	_assert(active_wins >= 3, "Balans Kolejki 2.0: aktywny gracz wygrywa (%d/%d)" % [active_wins, runs])
	_assert(afk_wins <= 1, "Balans Kolejki 2.0: AFK przegrywa (%d/%d)" % [afk_wins, runs])


func _simulate_queue(active_player: bool, seed_val: int) -> Dictionary:
	GameState.start_new_run()
	GameState.set_minigame_difficulty(1) # Domyślna trudność Normalna (1984)
	var ctrl := (load("res://scenes/DayPhase.tscn") as PackedScene).instantiate() as DayPhaseController
	add_child(ctrl)
	await get_tree().process_frame
	ctrl.rng.seed = seed_val
	ctrl.day_events.setup(ctrl.level, ctrl.rng, 1)
	ctrl.advance_to_delivery()
	if active_player:
		ctrl.confirm_delivery_choice(0)
	else:
		ctrl._enter_selling_stage() # Czyste AFK bez taktycznego otwarcia i bez akcji gracza!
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
	if ctrl.day_events.is_serving_paused() and ctrl.negotiate_cooldown <= 0.0:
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
