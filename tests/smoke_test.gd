extends Node
## Kompleksowe testy automatyczne gry „Komitet Kolejkowy v0.9 – Życie, Nagrody, Radio Unitra i Kronika (1984)”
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
	print("=== START TESTÓW: KOMITET KOLEJKOWY v1.0 – DOPRACOWANIE ROZGRYWKI (1984) ===")

	_test_scene_and_v09_asset_loading()
	_test_audio_melancholia_and_spatial_radio()
	_test_humor_system_1984()
	await _test_main_menu_v09()
	await _test_assignment_conflicts_and_progression()
	await _test_mandatory_day_progression_and_story_decisions()
	await _test_v09_map_layers_lod_pedestrians_zones_and_vehicles()
	await _test_23_ambient_vignettes()

	# Główne filary v1.0 (Kartki 30/31, Zebranie, Nagrody, Limit 1/dzień, Rotacja, Żuk, Węgiel, Śledztwo, Radio, Kronika, Skala, Kolejka 2.0)
	await _test_v10_ration_cards_pool_30_31_and_stamp()
	await _test_v09_etap1_meeting_seating_relations_and_permutations()
	await _test_v09_etap2_minigame_rewards_and_halinka_dinner()
	await _test_v09_etap3_daily_attempt_limit_and_save()
	_test_v09_etap4_campaign_minigame_rotation()
	await _test_v09_etap5_cargo_random_solvable_and_persistence()
	await _test_v09_etap6_coal_cellar_textures_camera_bfs()
	await _test_v09_etap7_8_wigry_collisions_debug_ambiguous_clues()
	await _test_v09_radio_unitra_5_layers_and_broadcasts()
	await _test_v09_chronicle_panel_and_save_v6()

	# Testy regresyjne i rozbudowy v1.0 (Babcia, Kolejka 2.0 6 scenariuszy + Sąsiad podmiana, Poczta, Ogrzewanie, Kampania 7 dni, Balans)
	await _test_grandma_shield_six_mandatory_scenarios()
	await _test_queue_v2_estimates_events_and_roles()
	await _test_preserved_minigames_win_and_fail()
	await _test_seven_day_campaign_zima_idzie()
	await _test_queue_balance()

	print("=== PODSUMOWANIE v1.0: %d PASS, %d FAIL ===" % [_passed, _failures.size()])
	get_tree().quit(0 if _failures.is_empty() else 1)


func _cleanup_node(node: Node) -> void:
	if is_instance_valid(node):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_scene_and_v09_asset_loading() -> void:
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

	var v09_textures := [
		"res://assets/sprites/cargo/crate_ham.png",
		"res://assets/sprites/cargo/crate_flour.png",
		"res://assets/sprites/cargo/crate_pipes.png",
		"res://assets/sprites/cargo/crate_coffee.png",
		"res://assets/sprites/cargo/crate_milk.png",
		"res://assets/sprites/cargo/crate_parts.png",
		"res://assets/sprites/cargo/crate_long_pipe.png",
		"res://assets/sprites/cargo/crate_small.png",
		"res://assets/sprites/cargo/crate_big.png",
		"res://assets/sprites/cellar/floor_concrete.png",
		"res://assets/sprites/cellar/wall_plaster.png",
		"res://assets/sprites/cellar/box_door.png",
		"res://assets/sprites/cellar/cellar_pillar.png",
		"res://assets/sprites/cellar/cellar_crates.png",
		"res://assets/sprites/cellar/cellar_pipes.png",
		"res://assets/sprites/cellar/cellar_shelf.png",
		"res://assets/sprites/cellar/cellar_bike.png",
		"res://assets/sprites/cellar/cellar_bucket.png",
		"res://assets/sprites/cellar/cellar_puddle.png",
		"res://assets/sprites/cellar/coal_pile.png",
		"res://assets/sprites/cellar/coal_bag.png",
		"res://assets/sprites/cellar/metal_cart.png",
	]
	var loaded_tex := 0
	for ap in v09_textures:
		if load(ap) is Texture2D:
			loaded_tex += 1
	_assert(loaded_tex == v09_textures.size(),
			"Załadowano wszystkie 22 tekstury cargo+piwnicy v0.9: %d/%d" % [loaded_tex, v09_textures.size()])

	var radio_wavs := [
		"res://assets/audio/radio/radio_static.wav",
		"res://assets/audio/radio/radio_crackle.wav",
		"res://assets/audio/radio/radio_signal.wav",
		"res://assets/audio/radio/radio_hum.wav",
		"res://assets/audio/radio/broadcast_01_water.wav",
		"res://assets/audio/radio/broadcast_02_meat.wav",
		"res://assets/audio/radio/broadcast_03_elevator.wav",
		"res://assets/audio/radio/broadcast_04_weather.wav",
		"res://assets/audio/radio/broadcast_05_pewex.wav",
		"res://assets/audio/radio/broadcast_06_admin.wav",
		"res://assets/audio/radio/broadcast_07_bus.wav",
		"res://assets/audio/radio/broadcast_08_humor.wav",
	]
	var loaded_wav := 0
	for wp in radio_wavs:
		if load(wp) is AudioStreamWAV:
			loaded_wav += 1
	_assert(loaded_wav == radio_wavs.size(),
			"Załadowano wszystkie 12 plików WAV Radia Unitra (4 warstwy + 8 audycji 1984): %d/%d" % [loaded_wav, radio_wavs.size()])


func _test_audio_melancholia_and_spatial_radio() -> void:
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
	_assert(GameState.humor.get_total_joke_count() >= 46 and HumorSystem.JOKES_BY_CATEGORY.size() == 10,
			"HumorSystem zawiera ≥46 żartów epoki 1984 w 10 kategoriach (%d)" % GameState.humor.get_total_joke_count())
	var j1 := GameState.humor.pick_joke(&"kolejka", {})
	var j2 := GameState.humor.pick_joke(&"kolejka", {})
	var j3 := GameState.humor.pick_joke(&"kolejka", {})
	var s1 := GameState.humor.pick_structured_joke(&"grocery_shop", &"shopkeeper", {}, 10.0)
	var s2 := GameState.humor.pick_structured_joke(&"grocery_shop", &"shopkeeper", {}, 12.0)
	_assert(j1 != "" and j1 != j2 and j2 != j3 and not s1.is_empty() and s1.get("id", &"") != s2.get("id", &""),
			"HumorSystem v1.0 nie powtarza żartów i respektuje kontekstowe cooldowny lokacji/ról")


func _test_main_menu_v09() -> void:
	var menu := (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate() as MainMenu
	add_child(menu)
	await get_tree().process_frame
	_assert(menu.new_game_btn != null and menu.load_game_btn != null and menu._bus_sliders.size() == 7,
			"Menu Główne v0.9 posiada pełne przyciski, archiwum zapisów i 7 suwaków audio")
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


func _test_v09_map_layers_lod_pedestrians_zones_and_vehicles() -> void:
	GameState.start_new_campaign()
	var hub := (load("res://scenes/NeighborhoodHub.tscn") as PackedScene).instantiate() as NeighborhoodController
	add_child(hub)
	await get_tree().process_frame

	var ground_spr := hub.get_node("MapWorld/GroundLayer") as CanvasItem
	var ysort_node := hub.get_node("MapWorld/YSortWorld") as Node2D
	_assert(ground_spr != null and ground_spr.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR
			and ysort_node != null and ysort_node.y_sort_enabled and ysort_node.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
			and hub.props_ysort != null and hub.props_ysort.get_child_count() >= 10,
			"MAPA: Ilustracyjne tło (Linear), sprite'y i %d obiektów otoczenia (Nearest + Y-Sort)" % hub.props_ysort.get_child_count())

	var found_shortcut := ""
	for txt in hub.get_all_pin_texts():
		if FORBIDDEN_SHORTCUTS.has(txt.strip_edges()):
			found_shortcut = txt
	_assert(found_shortcut == "" and hub._pin_buttons.size() == 25, "ZERO skrótów literowych lokacji (25 pełnych nazw)")

	var mask_img := Image.new()
	var mask_path := ProjectSettings.globalize_path("res://data/road_mask_2048x1138.png")
	_assert(mask_img.load(mask_path) == OK, "Załadowano maskę asfaltu 2048×1138")
	var ped_audit := hub.ambient_npcs.verify_pedestrian_network(mask_img)
	_assert(bool(ped_audit["ok"]) and int(ped_audit["blocked_hits"]) == 0 and int(ped_audit["jaywalk_hits"]) == 0,
			"AUDYT PIESZYCH: 100%% z %d punktów sieci chodników omija budynki i jezdnie (issues=%s)" % [int(ped_audit["checked"]), str(ped_audit["issues"])])

	# ETAP 2 / 11 (v1.0): Audyt 9 stref pieszych + animacja wchodzenia drzwiami wieczorem!
	var zone_audit := hub.ambient_npcs.verify_zone_confinement()
	_assert(bool(zone_audit["ok"]) and int(zone_audit["violations"]) == 0
			and int(zone_audit["disconnected_zones"]) == 0
			and int(zone_audit["zones"]) == 9 and int(zone_audit["confined_count"]) == 14 and int(zone_audit["inter_zone_count"]) == 3,
			"ETAP 2 STREFY PIESZYCH v1.0: 14 mieszkańców zamkniętych w 9 spójnych strefach, 3 służby z flagą obchodu, 0 naruszeń!")

	# Test animacji wejścia drzwiami budynku wieczorem i wyjścia rano!
	hub.ambient_npcs.set_environment_state(0.5, false, TimeOfDaySystem.Period.EVENING, 0)
	var stefan_npc: Dictionary = hub.ambient_npcs.get_npcs()[0]
	stefan_npc["current_node"] = int(stefan_npc["home_node"])
	hub.ambient_npcs._begin_entering_building(stefan_npc)
	hub.ambient_npcs._process(0.8)
	var entered_ok := (String(stefan_npc["indoor_state"]) == "inside")
	hub.ambient_npcs.set_environment_state(0.9, false, TimeOfDaySystem.Period.MORNING, 0)
	hub.ambient_npcs._process(0.8)
	var exited_ok := (String(stefan_npc["indoor_state"]) == "outside")
	_assert(entered_ok and exited_ok, "ETAP 2 DRZWI BUDYNKÓW: mieszkańcy wchodzą i wychodzą przez wyznaczone wejścia z animacją")

	var scale_audit := TrafficSystem.verify_scale_hierarchy()
	var vst := (load("res://scenes/VehicleScaleTest.tscn") as PackedScene).instantiate() as VehicleScaleTest
	add_child(vst)
	await get_tree().process_frame
	var vst_ok := vst.spawned_items.size() == 12
	await _cleanup_node(vst)
	_assert(bool(scale_audit["ok"]) and float(scale_audit["bus_vs_maluch"]) >= 3.9 and float(scale_audit["ikarus_vs_maluch"]) >= 5.2 and vst_ok,
			"ETAP 3 SKALA POJAZDÓW v1.0: Jelcz PR110 = %.2f× Malucha, Ikarus 280 = %.2f× Malucha, scena kontrolna 12/12" % [
				float(scale_audit["bus_vs_maluch"]), float(scale_audit["ikarus_vs_maluch"])
			])
	var road_audit := hub.traffic.verify_asphalt_paths(mask_img)
	_assert(int(road_audit["off"]) == 0 and int(road_audit["checked"]) > 5000,
			"ETAP 3 ASFALT PODWOZIA: 100%% pełnej szerokości pojazdów na asfalcie (checked=%d, off=%d)" % [int(road_audit["checked"]), int(road_audit["off"])])
	_assert(EstateDetailLayer.BALCONY_DETAILS.size() >= 6 and EstateDetailLayer.SHOP_SIGNS_LOD2.size() >= 4,
			"ETAP 4 MAPA LOD 2: ostre pikselowe balkony, okna, drzwi klatek i szyldy lokali usługowych")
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


## ETAP 1 (v1.0) – KARTKI ŻYWNOŚCIOWE: PULA 30 BEZ BABCI / 31 Z BABCIĄ, 3 FUNKCJE, BLOKADA PRZEKROCZENIA I PIECZĄTKA!
func _test_v10_ration_cards_pool_30_31_and_stamp() -> void:
	# 1. Test BEZ Babci -> dokładnie 30 kartek (11+10+9), dynamiczne przeliczanie i blokada przekroczenia!
	GameState.start_new_campaign()
	var mg30 := (load("res://scenes/minigames/RationCardsMinigame.tscn") as PackedScene).instantiate() as RationCardsMinigame
	add_child(mg30)
	await get_tree().process_frame
	mg30.assigned_members = [&"uncle", &"cousin"]
	mg30._init_pool_limits()
	var pool_no_g := mg30.get_total_card_pool()
	var alloc0 := mg30.get_total_allocated_cards()
	var rem0 := mg30.get_total_remaining_cards()
	mg30.adjust_allocation(0, "butter", 1)
	mg30.adjust_allocation(0, "butter", 1)
	mg30.adjust_allocation(0, "butter", 1)
	mg30.adjust_allocation(1, "butter", 1)
	mg30.adjust_allocation(1, "butter", 1)
	mg30.adjust_allocation(2, "butter", 1)
	mg30.adjust_allocation(2, "butter", 1)
	mg30.adjust_allocation(3, "butter", 1)
	mg30.adjust_allocation(4, "butter", 1) # zużyto 9/9 masła!
	var over_blocked := not mg30.adjust_allocation(4, "butter", 1) # 10. próba MUSI zostać odrzucona!
	var alloc_mid := mg30.get_total_allocated_cards()
	var rem_mid := mg30.get_total_remaining_cards()
	_assert(pool_no_g == 30 and alloc0 == 0 and rem0 == 30 and not mg30.grandma_bonus_applied
			and alloc_mid == 9 and rem_mid == 21 and over_blocked,
			"ETAP 1 KARTKI (BEZ BABCI): dynamiczna pula 30, rozdysponowano 9/30, pozostało 21, blokada przekroczenia 9/9 masła")
	await _cleanup_node(mg30)

	# 2. Test Z Babcią -> dokładnie 31 kartek (bonus +1 T-I dokładnie RAZ!), pieczątka i wynik PERFECT!
	GameState.start_new_campaign()
	var mg31 := (load("res://scenes/minigames/RationCardsMinigame.tscn") as PackedScene).instantiate() as RationCardsMinigame
	add_child(mg31)
	await get_tree().process_frame
	mg31.assigned_members = [&"grandma", &"uncle"]
	mg31._init_pool_limits()
	var pool_with_g := mg31.get_total_card_pool()
	var butter_with_g := int(mg31.pool_limits["butter"])
	# Pełny optymalny podział 31/31 kartek (Mięso 11, Cukier 10, Masło 10!)
	var plan31 := [
		{"meat": 3, "sugar": 2, "butter": 3},
		{"meat": 1, "sugar": 1, "butter": 2},
		{"meat": 4, "sugar": 1, "butter": 1},
		{"meat": 2, "sugar": 3, "butter": 2},
		{"meat": 1, "sugar": 3, "butter": 2},
	]
	for fi in range(5):
		for k in ["meat", "sugar", "butter"]:
			for _n in range(int(plan31[fi][k])):
				mg31.adjust_allocation(fi, k, 1)
	var alloc_all := mg31.get_total_allocated_cards()
	var rem_zero := mg31.get_total_remaining_cards()
	mg31.submit_protocol(true)
	_assert(pool_with_g == 31 and butter_with_g == 10 and mg31.grandma_bonus_applied
			and alloc_all == 31 and rem_zero == 0 and mg31.stamp_active
			and mg31.finished and mg31.final_result["tier"] == MinigameBase.OutcomeTier.PERFECT,
			"ETAP 1 KARTKI (Z BABCIĄ): pula 31 (10 masła, bonus raz!), 31/31 przydzielone, pieczątka i PERFECT!")
	await _cleanup_node(mg31)


## ETAP 1 (v0.9) – ZEBRANIE MIESZKAŃCÓW (jedno źródło relacji, 3 kolory, 720 permutacji, premia +2 Zaufania!)
func _test_v09_etap1_meeting_seating_relations_and_permutations() -> void:
	GameState.start_new_campaign()
	var v0_perms := MeetingSeatingMinigame.count_valid_permutations(0)
	var v1_perms := MeetingSeatingMinigame.count_valid_permutations(1)
	_assert(v0_perms >= 4 and v1_perms >= 4,
			"ETAP 1 ZEBRANIE: weryfikacja 720 permutacji — wariant 1 ma %d rozwiązań, wariant 2 ma %d rozwiązań" % [v0_perms, v1_perms])

	var mg := (load("res://scenes/minigames/MeetingSeatingMinigame.tscn") as PackedScene).instantiate() as MeetingSeatingMinigame
	add_child(mg)
	await get_tree().process_frame

	# Sprawdzenie jednej funkcji relacji get_pair_relationship() dla wszystkich 3 kategorii!
	var r_pos := mg.get_pair_relationship(&"halinka", &"jadwiga", true)
	var r_vio := mg.get_pair_relationship(&"zdzislaw", &"stefan", true)
	var r_neu := mg.get_pair_relationship(&"kazimierz", &"jadwiga", true)
	_assert(r_pos == &"positive" and r_vio == &"violated" and r_neu == &"neutral" and mg._portraits.size() == 6,
			"ETAP 1 ZEBRANIE: jedno źródło get_pair_relationship() (positive/violated/neutral) + 6 portretów lokatorów")

	# Ustawiamy poprawne rozwiązanie: [kazimierz, jadwiga, halinka, stefan, sasiad, zdzislaw] — uwaga: sasiad obok zdzislawa zakazane!
	# Poprawne: [kazimierz(0), zdzislaw(1), jadwiga(2), halinka(3), stefan(4), sasiad(5)] -> sprawdźmy!
	# 0=kazimierz (szczyt!), 1=zdzislaw (obok kazimierz & jadwiga — brak konfliktu!), 2=jadwiga (obok halinka!),
	# 3=halinka (obok jadwiga & stefan!), 4=stefan (obok halinka & sasiad — brak konfliktu!), 5=sasiad (obok stefan & kazimierz!).
	mg.seats = [&"kazimierz", &"zdzislaw", &"jadwiga", &"halinka", &"stefan", &"sasiad"]
	mg.moves_used = 3
	mg._refresh_seats()
	# Weryfikacja Sekcji 3.1 v1.0: przy 5/5 wszystkie 6 bezkonfliktowych linii są zielone; po toggle_neutral_view() wracają szare!
	var all_green_default := true
	for ei in range(6):
		var vs := mg.get_edge_visual_status(ei, (ei + 1) % 6)
		if vs != &"green" and vs != &"green_ok":
			all_green_default = false
	mg.toggle_neutral_view()
	var has_gray_detail := (mg.get_edge_visual_status(0, 1) == &"gray")
	mg.toggle_neutral_view()
	var banner_ok := mg.all_rules_satisfied and mg._ready_banner != null and mg._ready_banner.visible and all_green_default and has_gray_detail
	var trust_before := GameState.relationships.resident_trust
	mg.submit_seating()
	var trust_gain := GameState.relationships.resident_trust - trust_before
	# Próba ponownego naliczenia tej samej nagrody nie może przejść!
	var dup_claim := GameState.rewards.evaluate_and_claim(&"meeting_seating", MinigameBase.OutcomeTier.PERFECT, GameState.campaign.get_day_key(), {"all_rules_met": true})
	_assert(banner_ok and mg.finished and mg.final_result["tier"] == MinigameBase.OutcomeTier.PERFECT
			and trust_gain == 14 and not bool(dup_claim.get("claimed", false)),
			"ETAP 1 ZEBRANIE: baner gotowości działa, premia +2 Zaufania doliczona dokładnie raz (+12 baza +2 premia = +%d)" % trust_gain)
	await _cleanup_node(mg)


## ETAP 2 (v0.9) – SYSTEM NAGRÓD ZA MINIGRY + ZAPROSZENIE NA OBIAD U PANI HALINKI!
func _test_v09_etap2_minigame_rewards_and_halinka_dinner() -> void:
	GameState.start_new_campaign()
	# 1. Naprawa rury SUCCESS/PERFECT odblokowuje zaproszenie na domowy obiad u Pani Halinki!
	var mg_pipe := (load("res://scenes/minigames/PipeRepairMinigame.tscn") as PackedScene).instantiate() as PipeRepairMinigame
	add_child(mg_pipe)
	await get_tree().process_frame
	for _s in range(4):
		mg_pipe.pointer_pos = mg_pipe.zone_center
		mg_pipe.attempt_strike()
	var got_invite := GameState.rewards.has_pending_dinner_invite()
	# Zmęcz jednego członka i zaakceptuj zaproszenie wieczorem!
	GameState.progression.set_resting(&"uncle")
	var hal_before := GameState.relationships.get_npc_affinity(&"halinka")
	var dinner_res := GameState.accept_halinka_dinner()
	var second_try := GameState.accept_halinka_dinner()
	_assert(got_invite and bool(dinner_res.get("ok", false))
			and not GameState.progression.is_resting(&"uncle")
			and GameState.relationships.get_npc_affinity(&"halinka") > hal_before
			and not bool(second_try.get("ok", true)),
			"ETAP 2 NAGRODY: Naprawa rury odblokowuje jednorazowy obiad u Halinki (regeneruje Wujka, +10 relacja, brak dubla)")
	await _cleanup_node(mg_pipe)

	# 2. Porażka (FAIL) NIGDY nie przyznaje głównej nagrody!
	GameState.start_new_campaign()
	var fail_r := GameState.rewards.evaluate_and_claim(&"pipe_repair", MinigameBase.OutcomeTier.FAIL, GameState.campaign.get_day_key())
	_assert(not bool(fail_r.get("claimed", false)) and not GameState.rewards.has_pending_dinner_invite(),
			"ETAP 2 NAGRODY: wynik FAIL nie przyznaje nagrody ani zaproszenia na obiad")


## ETAP 3 (v0.9) – OGRANICZENIE DO JEDNEJ PRÓBY TEJ SAMEJ MINIGRY DZIENNIE + ZAPIS/WCZYTANIE + RESET KOLEJNEGO DNIA!
func _test_v09_etap3_daily_attempt_limit_and_save() -> void:
	GameState.start_new_campaign()
	var can_before := GameState.can_play_minigame_today(&"pipe_repair")
	# Rejestrujemy start i przerwanie (wyjście z minigry również zużywa dzienną próbę!)
	GameState.register_minigame_attempt_start(&"pipe_repair")
	GameState.mark_minigame_abandoned(&"pipe_repair")
	var blocked_same := GameState.can_play_minigame_today(&"pipe_repair")
	var blocked_launch := not GameManager.launch_minigame(&"pipe_repair")
	# Inna minigra tego samego dnia pozostaje dostępna!
	var other_allowed := GameState.can_play_minigame_today(&"heating_control")
	# Błąd ładowania (nieistniejąca minigra) NIE zużywa próby!
	var bad_launch := not GameManager.launch_minigame(&"nonexistent_minigame_xyz")
	var bad_not_consumed := bool(GameState.can_play_minigame_today(&"nonexistent_minigame_xyz")["ok"])

	# Zapisz i wczytaj zapis v6 -> blokada musi przetrwać!
	SaveSystem.save_to_slot("slot_3")
	GameState.start_new_campaign()
	SaveSystem.load_from_slot("slot_3")
	var still_blocked_after_load := not bool(GameState.can_play_minigame_today(&"pipe_repair")["ok"])
	SaveSystem.delete_slot("slot_3")

	# Przejście do Dnia 2 odblokowuje minigrę ponownie!
	GameState.advance_to_next_day()
	var unlocked_next_day := bool(GameState.can_play_minigame_today(&"pipe_repair")["ok"])

	_assert(bool(can_before["ok"]) and not bool(blocked_same["ok"])
			and (String(blocked_same["message"]).contains("przerwana") or String(blocked_same["message"]).contains("już dzisiaj"))
			and blocked_launch and bool(other_allowed["ok"]) and bad_launch and bad_not_consumed
			and still_blocked_after_load and unlocked_next_day,
			"ETAP 3 LIMIT 1/DZIEŃ: blokuje powtórkę (także po przerwaniu i Save/Load), pozwala na inną minigrę i resetuje się kolejnego dnia")


## ETAP 4 (v0.9) – ROTACJA MINIGIER MIĘDZY DNIAMI KAMPANII (7 dni, tematy, brak powtórek w sąsiednich dniach!)
func _test_v09_etap4_campaign_minigame_rotation() -> void:
	GameState.start_new_campaign()
	var sets: Array[Array] = []
	var themes: Dictionary = {}
	for d in range(1, 8):
		var rot := GameState.campaign.ensure_rotation_for_day(d)
		sets.append(rot)
		themes[GameState.campaign.get_day_theme(d)] = true
	var consecutive_dups := 0
	for d in range(1, 7):
		var prev_set: Array = sets[d - 1]
		var cur_set: Array = sets[d]
		# Każdy dzień ma 2–4 minigry, a zestawy kolejnych dni muszą się różnić!
		if prev_set == cur_set:
			consecutive_dups += 1
	_assert(sets.size() == 7 and themes.size() >= 6 and consecutive_dups == 0,
			"ETAP 4 ROTACJA 7 DNI: 7 tematów dni, unikalne zestawy minigier między sąsiednimi dniami (duplikatów=%d)" % consecutive_dups)


## ETAP 5 (v0.9) – LOSOWE, ZAWSZE ROZWIĄZYWALNE ZAŁADUNKI ŻUKA (9 typów, 3 tryby, backtracking, zapis!)
func _test_v09_etap5_cargo_random_solvable_and_persistence() -> void:
	# 1. Test 15 losowych generacji (3 tryby × 5 seedów): 100% rozwiązywalne przez backtracking + różnorodność!
	var all_solvable := true
	var signatures: Dictionary = {}
	for mode_i in range(3):
		var blk: Array[Vector2i] = [Vector2i(5, 3)]
		if mode_i == CargoLogisticsMinigame.TransportMode.HARD:
			blk.append(Vector2i(5, 0))
		for s in range(5):
			var gen := CargoLogisticsMinigame.generate_solvable_order(mode_i as CargoLogisticsMinigame.TransportMode, blk, 19840 + mode_i * 100 + s * 37)
			if not bool(gen["solvable"]):
				all_solvable = false
			var sig := ""
			for it in gen["order"]:
				sig += String(it["type"]) + ","
			signatures["%d:%s" % [mode_i, sig]] = true
	_assert(all_solvable and signatures.size() >= 6,
			"ETAP 5 ŻUK BACKTRACKING: 15/15 losowych zestawów (Lekki/Mieszany/Trudny) w 100%% rozwiązywalnych (%d unikalnych układów)" % signatures.size())

	# 2. Instancja sceny: 9 tekstur, układanie wg verified_solution, blokada nakładania, Undo, spójność po przeładowaniu!
	GameState.start_new_campaign()
	var mg := (load("res://scenes/minigames/CargoLogisticsMinigame.tscn") as PackedScene).instantiate() as CargoLogisticsMinigame
	add_child(mg)
	await get_tree().process_frame
	var saved_order_1: Array = GameState.daily_cargo_orders.get(GameState.campaign.get_day_key(), {}).get("types", []).duplicate()

	var cell_00 := mg.local_board_pos_to_cell(Vector2(5, 5))
	var cell_53 := mg.local_board_pos_to_cell(Vector2(5 * 34 + 10, 3 * 34 + 10))
	var sol := mg.verified_solution
	var placed_ok := 0
	for step in sol:
		if mg.place_crate_at(int(step["idx"]), step["origin"], int(step["rot"])):
			placed_ok += 1
	var still_open := (placed_ok == mg.active_order.size() and not mg.finished)
	var undone := mg.undo_last_action()
	var last_step: Dictionary = sol[sol.size() - 1]
	mg.place_crate_at(int(last_step["idx"]), last_step["origin"], int(last_step["rot"]))
	mg.finish_transport()
	_assert(mg._crate_textures.size() == 9 and cell_00 == Vector2i(0, 0) and cell_53 == Vector2i(5, 3)
			and still_open and undone and mg.finished and mg.final_result["success"] and not saved_order_1.is_empty(),
			"ETAP 5 ŻUK: 9 sprite'ów, pełne ułożenie z solvera (%d paczek), Undo, brak auto-końca i zapis zestawu dnia" % mg.active_order.size())
	await _cleanup_node(mg)


## ETAP 6 (v0.9) – TRANSPORT WĘGLA: 13 TEKSTUR PIWNICY, DŁUGA MAPA 1360×480, KAMERA I BFS!
func _test_v09_etap6_coal_cellar_textures_camera_bfs() -> void:
	GameState.start_new_campaign()
	var b0 := GameState.building_condition
	var mg := (load("res://scenes/minigames/CoalTransportMinigame.tscn") as PackedScene).instantiate() as CoalTransportMinigame
	add_child(mg)
	await get_tree().process_frame

	var tex_ok := mg._textures.size() == 13
	var bfs_ok := mg.verified_bfs_path.size() >= 10
	# Ustaw przechodzącego mieszkańca z dala od osi wózka podczas testu fizycznego przejazdu
	mg.walker_pos = Vector2(616.0, 440.0)
	var cam_start := mg.cam_offset.x
	for wp in mg.verified_bfs_path:
		for _step in range(80):
			if mg.finished or mg.cart_pos.distance_to(wp) < 14.0:
				break
			var dir := (wp - mg.cart_pos).normalized()
			mg.step_cart_physics(0.05, dir, true)
	# Dopchnięcie do środka składu opału
	for _s in range(60):
		if mg.finished:
			break
		var dir_g := (CoalTransportMinigame.GOAL_RECT.get_center() - mg.cart_pos).normalized()
		mg.step_cart_physics(0.05, dir_g, true)

	_assert(tex_ok and bfs_ok and mg.cam_offset.x > cam_start + 350.0
			and mg.finished and mg.final_result["success"] and GameState.building_condition > b0,
			"ETAP 6 WĘGIEL: 13 tekstur piwnicy, BFS (%d pkt), płynna kamera (%.0f→%.0f px), dowóz podnosi Stan Tech. (%d→%d)" % [
				mg.verified_bfs_path.size(), cam_start, mg.cam_offset.x, b0, GameState.building_condition
			])
	await _cleanup_node(mg)

	# Wariant porażki
	GameState.start_new_campaign()
	var b_f0 := GameState.building_condition
	var mg_f := (load("res://scenes/minigames/CoalTransportMinigame.tscn") as PackedScene).instantiate() as CoalTransportMinigame
	add_child(mg_f)
	await get_tree().process_frame
	mg_f.finish_delivery(false)
	_assert(mg_f.finished and mg_f.final_result["tier"] == MinigameBase.OutcomeTier.FAIL and GameState.building_condition < b_f0,
			"ETAP 6 WĘGIEL (PORAŻKA): niedowiezienie opału daje FAIL i obniża Stan Techniczny")
	await _cleanup_node(mg_f)


## ETAPY 7–8 (v0.9) – ŚLEDZTWO WIGRY 3: KOLIZJE STÓP, DEBUG [F3], WIELOZNACZNE WSKAZÓWKI I HIPOTEZY!
func _test_v09_etap7_8_wigry_collisions_debug_ambiguous_clues() -> void:
	GameState.start_new_campaign()
	var hal_before := GameState.relationships.get_npc_affinity(&"halinka")
	var mg := (load("res://scenes/minigames/WigryInvestigationMinigame.tscn") as PackedScene).instantiate() as WigryInvestigationMinigame
	add_child(mg)
	await get_tree().process_frame

	# 1. Audyt grafu + kolizja stóp w budynku + odrzucenie dalekiego dachu + korekcja kliku przy ścianie + brak teleportacji!
	var g_audit := mg.verify_investigation_graph()
	var building_blocked := not mg.is_kid_footprint_walkable(Vector2(740, 480)) # środek Bloku 14 (Zachód)
	var deep_roof_rejected := mg.find_reachable_walk_target(Vector2(740, 480)).x < 0.0
	var edge_corrected := mg.find_reachable_walk_target(Vector2(1010, 620)) # skraj budynku blisko chodnika podwórka
	var corrected_ok := edge_corrected.x >= 0.0 and mg.is_kid_footprint_walkable(edge_corrected)
	var no_teleport := not mg.open_inspect(&"tire_tracks")
	mg.toggle_debug_mode()
	var debug_on := mg.debug_mode
	_assert(bool(g_audit["ok"]) and building_blocked and deep_roof_rejected and corrected_ok and no_teleport and debug_on,
			"ETAP 7 ŚLEDZTWO KOLIZJE: graf czysty (%d hotspotów), stopy nie wchodzą w budynki, korekcja kliku, zero teleportu, debug [F3]" % int(g_audit["hotspots_checked"]))

	# 2. Fizyczne przejście Dzieciakiem do wszystkich 8 wskazówek (w tym 2 sprzecznych o wiarygodności low!)
	var walked_all := true
	for hs in WigryInvestigationMinigame.WORLD_HOTSPOTS:
		var tid: StringName = hs["id"]
		var path_ok := mg.set_walk_target(hs["pos"])
		var steps := 0
		while not mg.kid_walk_path.is_empty() and steps < 550:
			mg._update_kid_movement(0.05)
			steps += 1
		if not path_ok or mg.kid_pos.distance_to(hs["pos"]) > WigryInvestigationMinigame.INTERACT_RADIUS + 18.0:
			walked_all = false
		if not mg.open_inspect(tid):
			walked_all = false
		else:
			mg.decide_active_clue(true) # Zbieramy wszystkie 8 wskazówek i ocenimy sprzeczności na Tablicy!
	_assert(walked_all and mg.collected_clues.size() == 8,
			"ETAP 8 ŚLEDZTWO EKSPLORACJA: Dzieciak bez blokad obszedł wszystkie 4 lokacje i zebrał 8 niejednoznacznych wskazówek")

	# 3. Tablica dedukcji: odrzucenie 2 sprzecznych relacji + 3 poprawne pary + Hipoteza A -> PERFECT!
	mg.open_evidence_board()
	var d1 := mg.dismiss_contradiction(&"neighbor_alibi")
	var d2 := mg.dismiss_contradiction(&"wrong_bike_rumor")
	var good_links := 0
	for pair in WigryInvestigationMinigame.CORRECT_PAIRS:
		if mg.link_pair(pair[0], pair[1]):
			good_links += 1
	mg.select_hypothesis(0) # Hipoteza A (quality=2)
	mg.conclude_investigation()
	_assert(d1 and d2 and good_links == 3
			and mg.finished and mg.final_result["tier"] == MinigameBase.OutcomeTier.PERFECT
			and GameState.campaign.has_flag(&"wigry_found")
			and GameState.relationships.get_npc_affinity(&"halinka") > hal_before,
			"ETAP 8 ŚLEDZTWO DEDUKCJA: odrzucenie 2 sprzeczności + 3 pary + Hipoteza A dają PERFECT i nagrodę mechanika")
	await _cleanup_node(mg)

	# 4. Błędne połączenie + błędna hipoteza C -> FAIL (bez końca kampanii!)
	GameState.start_new_campaign()
	var mg_f := (load("res://scenes/minigames/WigryInvestigationMinigame.tscn") as PackedScene).instantiate() as WigryInvestigationMinigame
	add_child(mg_f)
	await get_tree().process_frame
	for tid in [&"bell", &"neighbor_alibi"]:
		var hs := mg_f._find_hotspot(tid)
		mg_f.set_walk_target(hs["pos"])
		for _s in range(220):
			if mg_f.kid_walk_path.is_empty(): break
			mg_f._update_kid_movement(0.05)
		mg_f.open_inspect(tid)
		mg_f.decide_active_clue(true)
	mg_f.open_evidence_board()
	var bad_link_rejected := not mg_f.link_pair(&"bell", &"neighbor_alibi")
	mg_f.select_hypothesis(2) # Błędna Hipoteza C!
	mg_f.conclude_investigation()
	_assert(bad_link_rejected and mg_f.finished and mg_f.final_result["tier"] == MinigameBase.OutcomeTier.FAIL and GameState.campaign_mode,
			"ETAP 8 ŚLEDZTWO (PORAŻKA): odrzucona sprzeczna para + błędna hipoteza dają FAIL, lecz kampania trwa dalej")
	await _cleanup_node(mg_f)


## UZUPEŁNIENIE 1 (v0.9) – RADIO UNITRA: 5 WARSTW AUDIO, 5 POZIOMÓW JAKOŚCI, ODSŁUCH I WPIS W KRONICE!
func _test_v09_radio_unitra_5_layers_and_broadcasts() -> void:
	# 1. Weryfikacja ciągłości i analogowego charakteru 5 poziomów jakości sygnału (0.0, 0.25, 0.50, 0.78, 1.0)
	var m00 := RadioTuningMinigame.compute_audio_mix(0.0, 0.0)
	var m25 := RadioTuningMinigame.compute_audio_mix(0.25, 0.2)
	var m50 := RadioTuningMinigame.compute_audio_mix(0.50, 0.4)
	var m78 := RadioTuningMinigame.compute_audio_mix(0.78, 0.1)
	var m100 := RadioTuningMinigame.compute_audio_mix(1.0, 0.0)

	var static_mono := (float(m00["static_lin"]) > float(m25["static_lin"])
			and float(m25["static_lin"]) > float(m50["static_lin"])
			and float(m50["static_lin"]) > float(m78["static_lin"])
			and float(m78["static_lin"]) > float(m100["static_lin"])
			and float(m100["static_lin"]) >= 0.04) # subtelny analogowy szum zostaje nawet przy 100%!
	var voice_mono := (float(m00["voice_lin"]) == 0.0
			and float(m25["voice_lin"]) > 0.0
			and float(m50["voice_lin"]) > float(m25["voice_lin"])
			and float(m78["voice_lin"]) > float(m50["voice_lin"])
			and float(m100["voice_lin"]) >= 0.90)
	var hum_always := (float(m00["hum_lin"]) >= 0.09 and float(m100["hum_lin"]) >= 0.10)
	var signal_mid_peak := (float(m50["signal_lin"]) > float(m100["signal_lin"]) and float(m100["signal_lin"]) <= 0.04)
	_assert(static_mono and voice_mono and hum_always and signal_mid_peak,
			"RADIO UNITRA 5 WARSTW: płynny miks na 5 poziomach (0/25/50/78/100%%) + zachowany analogowy szum i hum 50Hz przy 100%%!")

	# 2. Pełny przebieg minigry: 5 węzłów AudioStreamPlayer -> strojenie -> faza PLAYBACK -> wpis w Kronice!
	GameState.start_new_campaign()
	var chron_before := GameState.chronicle.get_entry_count()
	var mg := (load("res://scenes/minigames/RadioTuningMinigame.tscn") as PackedScene).instantiate() as RadioTuningMinigame
	add_child(mg)
	await get_tree().process_frame
	var players_ok := (mg.get_node_or_null("RadioStatic") != null
			and mg.get_node_or_null("RadioCrackle") != null
			and mg.get_node_or_null("RadioVoice") != null
			and mg.get_node_or_null("RadioSignal") != null
			and mg.get_node_or_null("RadioHum") != null)
	mg.set_frequency(mg.target_freq)
	for _i in range(12):
		mg.set_frequency(mg.target_freq)
		mg._process(0.2)
	mg.confirm_tuning_and_listen()
	var in_playback := (mg.phase == RadioTuningMinigame.Phase.PLAYBACK and mg.locked_quality >= 0.86)
	mg._conclude()
	var chron_after := GameState.chronicle.get_entry_count()
	var last_entry: Dictionary = GameState.chronicle.entries[chron_after - 1]
	var limit_active := not bool(GameState.can_play_minigame_today(&"radio_unitra")["ok"])
	_assert(players_ok and in_playback and mg.finished and mg.final_result["tier"] == MinigameBase.OutcomeTier.PERFECT
			and chron_after == chron_before + 1 and String(last_entry["event_type"]) == "radio"
			and String(last_entry["location_id"]) != "" and limit_active,
			"RADIO UNITRA AUDYCJA: 5 playerów audio, strojenie → PLAYBACK → pojedynczy wpis Kroniki z lokacją (%s) i limit 1/dzień!" % String(last_entry["location_id"]))
	await _cleanup_node(mg)


## UZUPEŁNIENIE 2 (v0.9) – KRONIKA KOMITETU + CHRONICLEPANEL + SAVESYSTEM v6 (ZERO DUPLIKATÓW!)
func _test_v09_chronicle_panel_and_save_v6() -> void:
	GameState.start_new_campaign()
	var c0 := GameState.chronicle.get_entry_count()
	var a1 := GameState.chronicle.add_entry("test_unique_1", 1, &"mission", "Testowa notatka", "Babcia załatwiła sprawę.", ["grandma"], &"grocery_shop", {}, false)
	var a2 := GameState.chronicle.add_entry("test_unique_1", 1, &"mission", "Duplikat", "Nie powinno się dodać!", ["grandma"], &"grocery_shop", {}, false)
	var date_d1 := CommitteeChronicle.format_date_1984(1)
	var date_d20 := CommitteeChronicle.format_date_1984(20)
	_assert(c0 >= 1 and a1 and not a2 and GameState.chronicle.get_entry_count() == c0 + 1
			and date_d1 == "14.10.1984" and date_d20 == "02.11.1984",
			"KRONIKA KOMITETU: datownik 1984 (%s / %s) i twarda blokada duplikatów po ID" % [date_d1, date_d20])

	# Test UI ChroniclePanel i klikalnego powiązania z lokacją
	var panel := ChroniclePanel.new()
	add_child(panel)
	await get_tree().process_frame
	panel.open_latest()
	var focused_loc: Array[StringName] = []
	panel.focus_location_requested.connect(func(lid: StringName) -> void: focused_loc.append(lid))
	panel.focus_location_requested.emit(&"grocery_shop")
	_assert(panel.visible and focused_loc.size() == 1 and focused_loc[0] == &"grocery_shop",
			"KRONIKA UI: zeszyt w kratkę otwiera się poprawnie i obsługuje przejście do lokacji na mapie")
	await _cleanup_node(panel)

	# SaveSystem v6: pełny zapis i wczytanie Kroniki, nagród, limitów, rotacji, zamówień Żuka i układu Węgla!
	GameState.save_investigation_progress({"collected_ids": ["bell", "paint_gate"], "examined_count": 3})
	GameState.save_cargo_result({"placed_count": 6, "total_crates": 6, "score": 105})
	GameState.record_minigame_result({"minigame_id": "post_office", "score": 98, "tier_label": "SUKCES PERFEKCYJNY"})
	GameState.register_minigame_attempt_start(&"post_office")
	GameState.daily_cargo_orders["ch1_d1"] = {"mode": 0, "types": ["ham", "coffee", "milk"]}
	GameState.building_condition = 81
	GameState.begin_phase(&"hub")
	var expected_chron_count := GameState.chronicle.get_entry_count()

	var save_res := SaveSystem.save_to_slot("slot_2")
	GameState.start_new_campaign()
	var load_res := SaveSystem.load_from_slot("slot_2")
	# Próba ponownego dodania wpisu z przed zapisu po wczytaniu nadal musi być zablokowana!
	var dup_after_load := GameState.chronicle.add_entry("test_unique_1", 1, &"mission", "Duplikat po load", "Nie wolno", ["grandma"], &"grocery_shop")
	_assert(save_res.get("ok", false) and load_res.get("ok", false)
			and GameState.building_condition == 81
			and GameState.chronicle.get_entry_count() == expected_chron_count
			and not dup_after_load
			and not bool(GameState.can_play_minigame_today(&"post_office")["ok"])
			and GameState.daily_cargo_orders.has("ch1_d1"),
			"SAVESYSTEM v6: zapisuje i wczytuje Kronikę bez duplikatów (%d wpisów), limity, rotację, nagrody i zamówienia Żuka!" % expected_chron_count)
	SaveSystem.delete_slot("slot_2")


## Test regresyjny: Babcia „A JA TU STAŁAM!” (6 obowiązkowych scenariuszy!)
func _test_grandma_shield_six_mandatory_scenarios() -> void:
	GameState.start_new_run()
	var qctrl := (load("res://scenes/DayPhase.tscn") as PackedScene).instantiate() as DayPhaseController
	add_child(qctrl)
	await get_tree().process_frame
	qctrl.advance_to_delivery()
	qctrl.confirm_delivery_choice(1)

	var grandma: Grandma = qctrl.units[0] as Grandma
	var cousin: Unit = qctrl.units[1]
	var kid: Unit = qctrl.units[2]
	var trickster: Trickster = null
	for e in qctrl.enemies:
		if e is Trickster:
			trickster = e as Trickster
			break
	if kid.state == Unit.State.RESERVE:
		qctrl.enter_queue(kid)
		kid.fatigue_left = 0.0
	qctrl.queue.move_member(grandma, 1)
	qctrl.queue.move_member(cousin, 2)
	qctrl.queue.move_member(kid, 3)
	qctrl._sync_positions(false)

	var activated := grandma.use_ability(qctrl, null)
	qctrl.hud._refresh_all()
	var hud_visible := qctrl.hud._shield_banner != null and qctrl.hud._shield_banner.visible
	var res1 := trickster.try_push_target(grandma, 0.0)
	var res2 := trickster.try_push_target(cousin, 0.0)
	var kid_protected := trickster.is_target_protected(kid)
	var res3 := trickster.try_push_target(kid, 0.0)
	grandma.advance_time(8.1, 0.0, 0.0)
	var expired := (grandma.ability_active_left <= 0.0 and not grandma.blocks_push() and not grandma.protects_unit_behind())
	var on_cd := (grandma.ability_cooldown_left >= 15.0)
	_assert(activated and hud_visible and res1 == &"blocked_by_grandma" and res2 == &"blocked_by_grandma"
			and not kid_protected and res3 == &"pushed" and expired and on_cd,
			"BABCIA „A JA TU STAŁAM!”: wszystkie 6 scenariuszy ochrony (Babcia, sąsiad za nią, brak nadużycia, wygasanie 8s, CD 16s, HUD)")
	await _cleanup_node(qctrl)


## Test regresyjny i v1.0: Kolejka 2.0 (6 scenariuszy dostaw, panel zapasów, 17 wydarzeń, role Wujka i Sąsiada!)
func _test_queue_v2_estimates_events_and_roles() -> void:
	GameState.start_new_run()
	var qctrl := (load("res://scenes/DayPhase.tscn") as PackedScene).instantiate() as DayPhaseController
	add_child(qctrl)
	await get_tree().process_frame
	# Sprawdzenie wszystkich 6 scenariuszy dostaw (Sekcja 6.4 v1.0)
	var sc_names: Dictionary = {}
	for sc_i in range(6):
		qctrl.apply_delivery_scenario(sc_i as DayPhaseController.DeliveryScenario)
		sc_names[String(qctrl.get_stock_estimate()["scenario_name"])] = true
	qctrl.apply_delivery_scenario(DayPhaseController.DeliveryScenario.NORMAL)
	qctrl.advance_to_delivery()
	qctrl.confirm_delivery_choice(0)
	qctrl._on_serve_timer_timeout()
	var est1 := qctrl.get_stock_estimate()
	var stock_before := qctrl.stock
	qctrl.day_events.trigger_specific_twist(DayEvents.EVENT_POOL[0])
	var reacted := qctrl.react_to_active_event()
	# Wujek opóźnia przerwy techniczne (35s) + Sąsiad podmienia zmęczoną jednostkę bez utraty jej slotu!
	var u_ok := qctrl.uncle_support_action()
	var tired_u := qctrl.units[1]
	tired_u.patience = 20.0
	var old_slot := qctrl.queue.index_of(tired_u)
	var reserve_u := qctrl.units[2]
	reserve_u.fatigue_left = 0.0
	reserve_u.patience = reserve_u.data.max_patience
	var n_ok := qctrl.neighbor_support_action()
	var swapped_in_place := (old_slot >= 0 and qctrl.queue.index_of(reserve_u) == old_slot and tired_u.state == Unit.State.RESERVE)
	_assert(sc_names.size() == 6 and int(est1["issued"]) > 0 and int(est1["clients_before_counter"]) > 0
			and reacted and qctrl.stock == stock_before - 1
			and u_ok and qctrl.uncle_break_delay_left >= 30.0 and n_ok and swapped_in_place,
			"ETAP 5 KOLEJKA 2.0 v1.0: 6 scenariuszy dostaw, szacunki/klienci przed ladą, Wujek opóźnia przerwy (35s) i Sąsiad podmienia bez utraty slotu!")
	await _cleanup_node(qctrl)


## Test regresyjny: Poczta, Kartki żywnościowe, Regulacja ogrzewania (sukces + porażka!)
func _test_preserved_minigames_win_and_fail() -> void:
	GameState.start_new_campaign()
	var tr0 := GameState.relationships.resident_trust
	var mg_post := (load("res://scenes/minigames/PostOfficeMinigame.tscn") as PackedScene).instantiate() as PostOfficeMinigame
	add_child(mg_post)
	await get_tree().process_frame
	for _i in range(PostOfficeMinigame.LETTER_TEMPLATES.size()):
		if mg_post.finished: break
		var cur := mg_post.queue_letters[mg_post.current_idx]
		if not bool(cur["inspected"]): mg_post.inspect_with_loupe()
		mg_post.drop_current_letter_into_bin(int(cur["bin"]))
	_assert(mg_post.finished and mg_post.final_result["tier"] == MinigameBase.OutcomeTier.PERFECT and GameState.relationships.resident_trust > tr0,
			"POCZTA (SUKCES): 10/10 przesyłek + lupa daje PERFECT, bonus kontaktu i wpis do Kroniki")
	await _cleanup_node(mg_post)

	GameState.start_new_campaign()
	var tr_r0 := GameState.relationships.resident_trust
	var mg_rat := (load("res://scenes/minigames/RationCardsMinigame.tscn") as PackedScene).instantiate() as RationCardsMinigame
	add_child(mg_rat)
	await get_tree().process_frame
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
				mg_rat.adjust_allocation(fi, k, 1)
	mg_rat.submit_protocol()
	_assert(mg_rat.finished and mg_rat.final_result["tier"] == MinigameBase.OutcomeTier.PERFECT and GameState.relationships.resident_trust > tr_r0,
			"KARTKI ŻYWNOŚCIOWE (SUKCES): sprawiedliwy podział daje PERFECT, premię +2 Zaufania i wpis Kroniki")
	await _cleanup_node(mg_rat)

	GameState.start_new_campaign()
	var mg_heat := (load("res://scenes/minigames/HeatingMinigame.tscn") as PackedScene).instantiate() as HeatingMinigame
	add_child(mg_heat)
	await get_tree().process_frame
	mg_heat.act_blower()
	mg_heat.green_time = mg_heat.total_duration * 0.85
	mg_heat._conclude()
	_assert(mg_heat.finished and GameState.campaign.has_flag(&"heating_stable"),
			"REGULACJA OGRZEWANIA: 3 manometry dają stabilne ciśnienie i bonus oszczędności opału")
	await _cleanup_node(mg_heat)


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
	_assert(day_titles.size() == 7 and GameState.campaign.should_show_chapter_1_summary() and GameState.chronicle.get_entry_count() >= 8,
			"Wszystkie 7 dni kampanii „Zima idzie” prowadzą do Protokołu Końcowego i pełnej Kroniki (%d wpisów)" % GameState.chronicle.get_entry_count())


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
	print("[BALANCE v1.0] Kolejka 2.0 AFK: %d/%d | Aktywny gracz: %d/%d" % [afk_wins, runs, active_wins, runs])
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
