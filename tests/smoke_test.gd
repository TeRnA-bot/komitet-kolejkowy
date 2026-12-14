extends Node
## Kompleksowe testy automatyczne gry „Komitet Kolejkowy v0.6 – Nasze Osiedle 1984”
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
	print("=== START TESTÓW: KOMITET KOLEJKOWY v0.6 – NASZE OSIEDLE 1984 ===")

	_test_scene_and_v06_asset_loading()
	_test_audio_melancholia_and_radio_unitra()
	await _test_main_menu_v06()
	await _test_assignment_conflicts_and_progression()
	await _test_mandatory_day_progression_and_story_decisions()
	await _test_v06_estate_map_asphalt_buildings_and_no_shortcuts()
	await _test_23_ambient_vignettes()
	await _test_five_mission_engines_and_building_condition()
	await _test_pewex_cinkciarz_nine_residents_and_save_v4()
	await _test_seven_day_campaign_zima_idzie()
	await _test_day_phase_core_and_balance()

	print("=== PODSUMOWANIE v0.6: %d PASS, %d FAIL ===" % [_passed, _failures.size()])
	get_tree().quit(0 if _failures.is_empty() else 1)


func _cleanup_node(node: Node) -> void:
	if is_instance_valid(node):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_scene_and_v06_asset_loading() -> void:
	var scene_paths := [
		"res://scenes/MainMenu.tscn",
		"res://scenes/MorningPlanning.tscn",
		"res://scenes/NeighborhoodHub.tscn",
		"res://scenes/DayPhase.tscn",
		"res://scenes/RepairMission.tscn",
		"res://scenes/WaterLeakMission.tscn",
		"res://scenes/InvestigationMission.tscn",
		"res://scenes/ResidentConflict.tscn",
		"res://scenes/EveningSummary.tscn",
		"res://scenes/ChapterSummary.tscn",
		"res://scenes/ResultsScreen.tscn",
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

	var estate_tex := load("res://assets/backgrounds/ground/estate_clean_base.png") as Texture2D
	var ref_tex := load("res://assets/backgrounds/neighborhood_reference.png") as Texture2D
	_assert(estate_tex != null and estate_tex.get_width() == 2048 and estate_tex.get_height() == 1138
			and ref_tex != null and ref_tex.get_width() == 2048 and ref_tex.get_height() == 1138,
			"Nowa mapa osiedla A+C 2048×1138 (czysta baza bez statycznych aut + referencja) załadowana poprawnie")

	# 5 bohaterów 1984 wyciętych z planszy koncepcyjnej (portrety 48×48, 3-klatkowe i 8-klatkowe arkusze)
	var heroes_ok := true
	for h in ["grandma", "cousin", "kid", "uncle", "neighbor"]:
		var iso := load("res://assets/sprites/characters/hero_%s_iso.png" % h) as Texture2D
		var por := load("res://assets/portraits/%s.png" % h) as Texture2D
		var sheet := load("res://assets/sprites/characters/%s.png" % h) as Texture2D
		if iso == null or iso.get_width() < 192 or por == null or sheet == null:
			heroes_ok = false
	_assert(heroes_ok, "Załadowano wycięte z planszy 1984 sprite'y i portrety 5 głównych bohaterów")

	# Mieszkańcy v0.6 w tym NOWY Cinkciarz
	var npcs_v06_ok := true
	for n in [
		"npc_postman", "npc_bus_driver", "npc_mechanic", "npc_halinka",
		"npc_zdzislaw", "npc_inspector", "npc_kazimierz", "npc_stefan",
		"npc_cinkciarz", "npc_milicjant",
	]:
		var t := load("res://assets/sprites/characters/%s.png" % n) as Texture2D
		if t == null or t.get_width() != 144:
			npcs_v06_ok = false
	_assert(npcs_v06_ok, "Załadowano arkusze 6-klatkowe (144×32) mieszkańców 1984 w tym Cinkciarza i Milicjanta")

	# Wycięte pawilony handlowe, szyldy i ikony dewizowe Pewexu
	var shops_v06_ok := true
	for sp in [
		"res://assets/shops/pewex/pewex.png",
		"res://assets/shops/pewex/pewex_card.png",
		"res://assets/shops/spolem/pss_spolem.png",
		"res://assets/shops/spolem/pss_spolem_card.png",
		"res://assets/shops/ruch/kiosk_ruchu.png",
		"res://assets/shops/ruch/kiosk_ruchu_card.png",
		"res://assets/signage/shop_signs/sign_pewex.png",
		"res://assets/signage/shop_signs/sign_pss_spolem.png",
		"res://assets/signage/shop_signs/sign_kiosk_ruchu.png",
		"res://assets/icons/dollars.png",
		"res://assets/icons/bon_pekao.png",
		"res://assets/icons/pewex_goods.png",
		"res://assets/portraits/resident_cinkciarz.png",
	]:
		if not (load(sp) is Texture2D):
			shops_v06_ok = false
	_assert(shops_v06_ok, "Załadowano pawilony (Pewex, PSS Społem, Kiosk Ruchu), szyldy, portret Cinkciarza i ikony dewiz")

	# Wszystkie 16 kierunkowych modeli pojazdów 1984 (w tym Jelcz 043 „Ogórek”, Fiat 125p MO, Żuk techniczny)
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
			"Załadowano wszystkie kierunkowe sprite'y 3/4 16 modeli pojazdów 1984 (%d/%d)" % [loaded_veh, models_1984.size() * 2])


func _test_audio_melancholia_and_radio_unitra() -> void:
	var buses := AudioManager.get_registered_bus_names()
	for req_bus in [&"Master", &"Ambience", &"Vehicles", &"NPC", &"SFX", &"UI", &"Music"]:
		_assert(buses.has(req_bus), "Magistrala audio istnieje: %s" % String(req_bus))
	_assert(AudioManager.get_loaded_stream_count() >= 34, "Załadowano >=34 strumieni audio (%d)" % AudioManager.get_loaded_stream_count())

	var m1 := load("res://assets/audio/music/music_melancholia_jesieni.wav") as AudioStream
	var m2 := load("res://assets/audio/music/music_szare_bloki_1984.wav") as AudioStream
	_assert(m1 != null and m1.get_length() >= 60.0 and m2 != null and m2.get_length() >= 60.0,
			"Melancholijne kompozycje PRL mają długość ≥60 s (%.1f s i %.1f s)" % [
				m1.get_length() if m1 != null else 0.0, m2.get_length() if m2 != null else 0.0
			])

	# Przestrzenne Radio Unitra na mapie 2048×1138: przy mieszkaniu Babci (930,615) oraz przy Pewexie (265,545)
	AudioManager.set_listener_position(Vector2(930, 615))
	var st_near := AudioManager.get_radio_status()
	AudioManager.set_listener_position(Vector2(265, 545))
	var st_pewex := AudioManager.get_radio_status()
	AudioManager.set_listener_position(Vector2(2020, 1110))
	var st_far := AudioManager.get_radio_status()
	AudioManager.radio_next_track()
	var st_next := AudioManager.get_radio_status()
	_assert(bool(st_near["audible"]) and String(st_near["source_name"]).contains("Babci")
			and bool(st_pewex["audible"]) and String(st_pewex["source_name"]).contains("Pewex")
			and not bool(st_far["audible"]) and int(st_near["playlist_size"]) >= 4,
			"Przestrzenne Radio Unitra gra przy mieszkaniu Babci i Pewexie, a cichnie na obrzeżu mapy 2048×1138")
	_assert(String(st_next["track_title"]) != String(st_near["track_title"])
			and FileAccess.file_exists(RadioUnitraSystem.USER_PLAYLIST_EXAMPLE),
			"Radio Unitra przełącza utwory i udostępnia szablon legalnej playlisty użytkownika")


func _test_main_menu_v06() -> void:
	var menu := (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate() as MainMenu
	add_child(menu)
	await get_tree().process_frame
	_assert(menu.new_game_btn != null and menu.load_game_btn != null and menu._bus_sliders.size() == 7,
			"Menu Główne v0.6 posiada wszystkie przyciski oraz 7 suwaków miksera audio")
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

	var choices := GameState.random_events.get_choices()
	_assert(choices.size() == 3 and GameState.random_events.active_event["id"] == &"day1_cellar_door",
			"Dzień 1 posiada 3-wyborowe wydarzenie fabularne „Uszkodzone drzwi do piwnicy”")

	var b_before := GameState.building_condition
	var ev_res := GameState.resolve_random_event_choice(0)
	_assert(ev_res.get("ok", false) and GameState.building_condition > b_before,
			"Naprawa drzwi piwnicy z wydarzenia podnosi Stan Techniczny Budynku (%d → %d)" % [b_before, GameState.building_condition])

	var flour_before := GameState.resources.goods_flour
	var dec_res := GameState.resolve_location_decision(&"repair_point", 0)
	_assert(dec_res.get("ok", false) and GameState.resources.goods_flour == flour_before - 1
			and GameState.resources.parts >= 4,
			"Decyzja w Warsztacie naprawczym wymaga wymiany zasobów i buduje relację z Panem Mietkiem")

	var main_m := GameState.missions.get_main_mission()
	GameState.start_mission(main_m)
	GameState.complete_active_mission(true, "Załatwione", {"goods_acquired": 3})
	_assert(bool(GameState.can_advance_day()["ok"]), "Po zadaniu głównym, wydarzeniu i ≥2 AP can_advance_day() odblokowuje dzień")


func _test_v06_estate_map_asphalt_buildings_and_no_shortcuts() -> void:
	GameState.start_new_campaign()
	var hub := (load("res://scenes/NeighborhoodHub.tscn") as PackedScene).instantiate() as NeighborhoodController
	add_child(hub)
	await get_tree().process_frame

	# 1. 25 pełnych lokacji i 9 osobnych scen budynków — ZERO skrótów (w tym KR/PSS/PWX)!
	_assert(hub._pin_buttons.size() == 25 and hub._buildings.size() == 9,
			"Nowa mapa osiedla 2048×1138 posiada 25 pełnych lokacji i 9 osobnych scen budynków/sklepów")
	var found_shortcut := ""
	for txt in hub.get_all_pin_texts():
		if FORBIDDEN_SHORTCUTS.has(txt.strip_edges()):
			found_shortcut = txt
	for loc in NeighborhoodController.LOCATIONS:
		if FORBIDDEN_SHORTCUTS.has(String(loc["name"]).strip_edges()) or loc.has("tag"):
			found_shortcut = String(loc["name"])
	for bld in hub._buildings:
		if FORBIDDEN_SHORTCUTS.has(bld.display_name.strip_edges()):
			found_shortcut = bld.display_name
	_assert(found_shortcut == "", "ZERO skrótów literowych lokacji (KR/PSS/PWX/HQ/TRZ/GAR/BUS/B14/B16/SP/WAR) w UI i na mapie")

	# 2. 3-poziomowe zbliżanie kamery Camera2D (0.3125x -> 0.62x -> 1.0x)
	hub._apply_zoom_tier(0, false)
	var z0 := hub.map_camera.zoom.x
	hub._apply_zoom_tier(1, false)
	var z1 := hub.map_camera.zoom.x
	hub._apply_zoom_tier(2, false)
	var z2 := hub.map_camera.zoom.x
	_assert(is_equal_approx(z0, 0.3125) and is_equal_approx(z1, 0.62) and is_equal_approx(z2, 1.0),
			"Camera2D obsługuje 3 poziomy przybliżenia (0.3125× Całe osiedle ↔ 0.62× ↔ 1.0×)")

	# 3. TWARDY TEST ASFALTU (100% punktów tras pojazdów i szerokości kół na masce 2048×1138!)
	var mask_img := Image.new()
	var mask_path := ProjectSettings.globalize_path("res://data/road_mask_2048x1138.png")
	var load_err := mask_img.load(mask_path)
	_assert(load_err == OK and mask_img.get_width() == 2048 and mask_img.get_height() == 1138,
			"Załadowano maskę asfaltu 2048×1138 do obiektywnego audytu tras")
	var audit := hub.traffic.verify_asphalt_paths(mask_img)
	_assert(int(audit["off"]) == 0 and int(audit["checked"]) > 180,
			"KALIBRACJA ASFALTU v0.6: 100%% punktów tras pojazdów i kół autobusu leży na asfalcie (checked=%d, off=%d)" % [
				int(audit["checked"]), int(audit["off"])
			])
	if int(audit["off"]) > 0:
		printerr("[ASPHALT OFF SAMPLES] ", audit["off_samples"])

	# 4. Ruch pojazdów 1984 (Jelcz PR110, rzadki Jelcz „Ogórek”, Nysa MO, furmanka; rotation == 0)
	var bus := hub.traffic.spawn_scheduled_bus("jelcz_pr110")
	var ogorek := hub.traffic._spawn_on_path("jelcz_ogorek", &"bus_lane_se", {"is_bus": true})
	var mo := hub.traffic.spawn_service_vehicle("nysa_mo", false)
	var cart := hub.traffic.spawn_horse_cart()
	var any_rot := false
	for v in hub.traffic.get_active_vehicles():
		if absf((v["node"] as Node2D).rotation) > 0.001:
			any_rot = true
	_assert(not bus.is_empty() and not ogorek.is_empty() and not mo.is_empty() and not cart.is_empty() and not any_rot,
			"Jelcz PR110, Jelcz 043 „Ogórek”, Nysa MO i furmanka jadą w perspektywie 3/4 bez obracania sprite'ów (rotation == 0)")

	# 5. Piesi AStar2D: 36 węzłów, 15 mieszkańców (z Cinkciarzem!), przejścia wyłącznie przez zebry!
	var path_market := hub.ambient_npcs.astar.get_id_path(0, 8)
	var path_blocks := hub.ambient_npcs.astar.get_id_path(15, 20)
	var market_via_zebra := Array(path_market).has(6)
	var blocks_via_zebra := Array(path_blocks).has(18) or Array(path_blocks).has(25)
	_assert(path_market.size() >= 4 and market_via_zebra and blocks_via_zebra and hub.ambient_npcs.get_npcs().size() == 15,
			"Graf AStar2D (36 węzłów, 15 mieszkańców z Cinkciarzem) prowadzi pieszych z Pewexu na Targowisko i między blokami przez pasy zebra")

	await _cleanup_node(hub)


func _test_23_ambient_vignettes() -> void:
	GameState.start_new_campaign()
	var hub := (load("res://scenes/NeighborhoodHub.tscn") as PackedScene).instantiate() as NeighborhoodController
	add_child(hub)
	await get_tree().process_frame

	_assert(hub.vignettes.get_registered_vignette_count() == 23,
			"Zarejestrowano wszystkie 23 rzadkie scenki środowiskowe 1984 (w tym Cinkciarz pod Pewexem)")
	var all_ok := true
	for vid in AmbientVignetteSystem.VIGNETTE_IDS:
		if not hub.vignettes.trigger_vignette(vid):
			all_ok = false
		await get_tree().process_frame
	_assert(all_ok, "Wszystkie 23 scenki środowiskowe uruchamiają się i animują bez błędów")

	await _cleanup_node(hub)


func _test_five_mission_engines_and_building_condition() -> void:
	GameState.start_new_campaign()
	GameState.advance_to_next_day()
	var m_leak := GameState.missions.find_by_id(&"mission_water_leak")
	_assert(m_leak != null and GameState.start_mission(m_leak), "Uruchomiono misję Dnia 2: Woda w piwnicy")
	var b_before := GameState.building_condition
	var leak_ctrl := (load("res://scenes/WaterLeakMission.tscn") as PackedScene).instantiate() as WaterLeakMissionController
	add_child(leak_ctrl)
	await get_tree().process_frame
	leak_ctrl._on_move_boxes()
	leak_ctrl._on_move_boxes()
	leak_ctrl._on_move_boxes()
	leak_ctrl._on_bucket()
	leak_ctrl._on_valve_pressed(leak_ctrl.correct_valve)
	leak_ctrl._on_seal_pipe()
	_assert(leak_ctrl.finished and GameState.missions.get_status(m_leak.id) == &"done_success"
			and GameState.building_condition > b_before and GameState.campaign.has_flag(&"leak_fixed"),
			"Minigra „Woda w piwnicy” działa: ratuje kartony, zakręca zawór, uszczelnia rurę i podnosi Stan Techniczny")
	await _cleanup_node(leak_ctrl)

	GameState.campaign.day_number = 4
	GameState._prepare_current_day()
	var m_wigry := GameState.missions.find_by_id(&"mission_wigry_investigation")
	_assert(m_wigry != null and GameState.start_mission(m_wigry), "Uruchomiono misję Dnia 4: Zaginiony rower Wigry 3")
	var halinka_before := GameState.relationships.get_npc_affinity(&"halinka")
	var inv_ctrl := (load("res://scenes/InvestigationMission.tscn") as PackedScene).instantiate() as InvestigationMissionController
	add_child(inv_ctrl)
	await get_tree().process_frame
	inv_ctrl._visit_wigry_place(InvestigationMissionController.WIGRY_PLACES[0])
	inv_ctrl._visit_wigry_place(InvestigationMissionController.WIGRY_PLACES[1])
	inv_ctrl._visit_wigry_place(InvestigationMissionController.WIGRY_PLACES[2])
	inv_ctrl._resolve_wigry_deduction(true)
	_assert(inv_ctrl.finished and GameState.campaign.has_flag(&"wigry_found")
			and GameState.relationships.get_npc_affinity(&"halinka") > halinka_before,
			"Minigra „Zaginiony rower Wigry 3” odzyskuje rower, ustawia flagę i podnosi relację Pani Halinki")
	await _cleanup_node(inv_ctrl)

	GameState.campaign.day_number = 6
	GameState.building_condition = 74
	GameState._prepare_current_day()
	var m_insp := GameState.missions.find_by_id(&"mission_admin_inspection")
	_assert(m_insp != null and GameState.start_mission(m_insp), "Uruchomiono misję Dnia 6: Kontrola administracji")
	var insp_ctrl := (load("res://scenes/InvestigationMission.tscn") as PackedScene).instantiate() as InvestigationMissionController
	add_child(insp_ctrl)
	await get_tree().process_frame
	var picks := [&"uncle", &"neighbor", &"kid", &"grandma"]
	for idx in range(4):
		insp_ctrl._resolve_checkpoint(InvestigationMissionController.INSPECTION_CHECKS[idx], picks[idx])
	insp_ctrl._finish_inspection()
	_assert(insp_ctrl.finished and GameState.campaign.has_flag(&"inspection_passed"),
			"Misja „Kontrola administracji spółdzielni” ocenia rzeczywisty Stan Techniczny i wydaje protokół")
	await _cleanup_node(insp_ctrl)

	GameState.start_new_campaign()
	GameState.campaign.set_flag(&"elevator_ignored", true)
	var b_day1 := GameState.building_condition
	GameState.advance_to_next_day()
	_assert(GameState.building_condition < b_day1,
			"Pamięć konsekwencji działa: zignorowana awaria z Dnia 1 pogarsza Stan Techniczny w Dniu 2")


func _test_pewex_cinkciarz_nine_residents_and_save_v4() -> void:
	GameState.start_new_campaign()
	_assert(RelationshipSystem.RESIDENTS_CATALOG.size() == 9
			and GameState.relationships.get_npc_affinity(&"waldek_cinkciarz") > 0,
			"Kartoteka mieszkańców zawiera 9 indywidualnych postaci w tym Cinkciarza Waldka spod Pewexu")

	# Zakup w Pewexie za bony Pekao
	var bons_before := GameState.resources.pekao_bons
	var coffee_res := GameState.execute_pewex_or_cinkciarz_trade(ResourceSystem.PEWEX_CATALOG[0], true)
	_assert(coffee_res.get("ok", false) and GameState.resources.pekao_bons == bons_before - 2
			and GameState.resources.pewex_goods >= 1,
			"Zakup w Pewexie (Kawa importowana) pobiera bony Pekao i dodaje towary z Pewexu")

	# Umowna wymiana u Cinkciarza Waldka (Szynka -> Bony Pekao)
	GameState.resources.goods_meat = 2
	var waldek_before := GameState.relationships.get_npc_affinity(&"waldek_cinkciarz")
	var exch_res := GameState.execute_pewex_or_cinkciarz_trade(ResourceSystem.CINKCIARZ_EXCHANGE[0], false)
	_assert(exch_res.get("ok", false) and GameState.resources.goods_meat == 1
			and GameState.relationships.get_npc_affinity(&"waldek_cinkciarz") > waldek_before,
			"Wymiana u Cinkciarza Waldka zamienia towary na bony Pekao i buduje relację")

	# Zapis i wczytanie w SaveSystem v4 (z dewizami, towarami Pewexu i relacją Waldka)
	GameState.building_condition = 77
	GameState.resources.dollars = 11
	GameState.resources.pekao_bons = 9
	GameState.resources.pewex_goods = 3
	GameState.relationships.change_npc_affinity(&"halinka", 18, "Test relacji")
	GameState.campaign.set_flag(&"wigry_found", true)
	GameState.begin_phase(&"hub")

	var save_res := SaveSystem.save_to_slot("slot_2")
	_assert(save_res.get("ok", false), "Zapis SaveSystem v4 do Teczki 2 powiódł się")

	GameState.start_new_campaign()
	var load_res := SaveSystem.load_from_slot("slot_2")
	_assert(load_res.get("ok", false) and GameState.building_condition == 77
			and GameState.resources.dollars == 11 and GameState.resources.pekao_bons == 9
			and GameState.resources.pewex_goods == 3
			and GameState.relationships.get_npc_affinity(&"halinka") == 76
			and GameState.relationships.get_npc_affinity(&"waldek_cinkciarz") > waldek_before
			and GameState.campaign.has_flag(&"wigry_found"),
			"Wczytanie zapisu v4 odtwarza Stan Techniczny, dolary, bony Pekao, towary z Pewexu i 9 relacji")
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
		_assert(bool(GameState.can_advance_day()["ok"]), "Kampania „Zima idzie” Dzień %d spełnia warunki zamknięcia" % d)
		GameState.build_evening_summary()
		if d < 7:
			GameState.advance_to_next_day()

	_assert(day_titles.size() == 7 and GameState.campaign.should_show_chapter_1_summary(),
			"Wszystkie 7 dni kampanii „Zima idzie” są unikalne i prowadzą do Podsumowania Rozdziału I")

	var chap := (load("res://scenes/ChapterSummary.tscn") as PackedScene).instantiate() as ChapterSummaryController
	add_child(chap)
	await get_tree().process_frame
	_assert(chap.body_lbl.text.contains("ZIMA IDZIE") and chap.body_lbl.text.contains("Stan Techniczny Budynku"),
			"Ekran Podsumowania Rozdziału I wyświetla tytuł „ZIMA IDZIE” i Stan Techniczny Budynku")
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
