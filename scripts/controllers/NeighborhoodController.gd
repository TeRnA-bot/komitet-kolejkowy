class_name NeighborhoodController
extends Node2D
## Główna scena gry v0.3 – Realistyczne Osiedle z roku 1984.
## Integruje: wspólny Y-sort (YSortWorld), izometryczny ruch uliczny 1984 (TrafficSystem),
## pieszych na grafie AStar2D (AmbientNPCSystem), 15 rzadkich scenek w tle (AmbientVignetteSystem),
## lekkie znaczniki lokacji z dymkiem hover i podświetleniem budynku, panel postępu dnia
## spięty z GameState.can_advance_day(), pieczątki ZAŁATWIONE/NIEZAŁATWIONE oraz debug ścieżek [F3].

const LOCATIONS := [
	{
		"id": &"block_flats",
		"name": "Blok 14",
		"tag": "B14",
		"pos": Vector2(182, 84),
		"npc": "Wujek z wąsem",
		"portrait": "res://assets/portraits/uncle.png",
		"desc": "Nasz blok z wielkiej płyty. Klatki schodowe, maszynownia windy i mieszkania sąsiadów.",
		"side_label": "Obchód klatki (+3 Zaufania)",
	},
	{
		"id": &"cellar_hq",
		"name": "Piwnica (Baza)",
		"tag": "HQ",
		"pos": Vector2(154, 134),
		"npc": "Sąsiad ze stołkiem",
		"portrait": "res://assets/portraits/neighbor.png",
		"desc": "Siedziba Komitetu Osiedlowego. Powielacz, termosy, stołki, archiwum zapisów i plany rozwoju.",
		"side_label": "",
	},
	{
		"id": &"courtyard",
		"name": "Podwórko / Trzepak",
		"tag": "TRZ",
		"pos": Vector2(326, 48),
		"npc": "Babcia z siatką",
		"portrait": "res://assets/portraits/grandma.png",
		"desc": "Centrum życia towarzyskiego między blokami. Tu rodzą się plotki i gasną sąsiedzkie spory.",
		"side_label": "Spotkanie przy ławce (+3 Zaufania)",
	},
	{
		"id": &"playground",
		"name": "Plac zabaw",
		"tag": "PL",
		"pos": Vector2(398, 66),
		"npc": "Dzieciak z trzepaka",
		"portrait": "res://assets/portraits/kid.png",
		"desc": "Piaskownica i wkopane opony. Dzieciak zbiera tu informacje z całego podwórka.",
		"side_label": "Turniej w kapsle (+6 Zaufania, +10 XP Dzieciak)",
	},
	{
		"id": &"grocery_shop",
		"name": "Sklep spożywczy",
		"tag": "SP",
		"pos": Vector2(464, 96),
		"npc": "Kierowniczka sklepu",
		"portrait": "res://assets/portraits/manager.png",
		"desc": "Lewa część pawilonu handlowego. Rzucają tu mąkę, kawę, cukier i papier toaletowy.",
		"side_label": "Zagadaj kierowniczkę (+1 Mąka i kawa)",
	},
	{
		"id": &"butcher_shop",
		"name": "Sklep mięsny",
		"tag": "M",
		"pos": Vector2(538, 118),
		"npc": "Kierowniczka sklepu",
		"portrait": "res://assets/portraits/manager.png",
		"desc": "Prawa część pawilonu. Szynka przed 1 Maja i świętami – tu toczą się bitwy kolejkowe.",
		"side_label": "Porozmawiaj z kierowniczką (-4 Podejrzeń)",
	},
	{
		"id": &"kiosk",
		"name": "Kiosk Ruchu",
		"tag": "KR",
		"pos": Vector2(400, 146),
		"npc": "Babcia z siatką",
		"portrait": "res://assets/portraits/grandma.png",
		"desc": "Gazety, bilety, sznurowadła i najlepsza osiedlowa giełda informacji.",
		"side_label": "Uspokój plotki w kiosku (-8 Podejrzeń, +4 Zaufania)",
	},
	{
		"id": &"garages",
		"name": "Garaże",
		"tag": "GAR",
		"pos": Vector2(180, 184),
		"npc": "Kuzyn-kombinator",
		"portrait": "res://assets/portraits/cousin.png",
		"desc": "Blaszaki i murowane boksy. Zawsze znajdzie się bezpiecznik, pasek klinowy albo znajomy mechanik.",
		"side_label": "Poszukaj zapasowych części (+2 Części)",
	},
	{
		"id": &"repair_point",
		"name": "Punkt napraw",
		"tag": "WAR",
		"pos": Vector2(66, 224),
		"npc": "Wujek z wąsem",
		"portrait": "res://assets/portraits/uncle.png",
		"desc": "Warsztat i szopa z narzędziami. Stąd bierzemy materiały do remontów i napraw w bloku.",
		"side_label": "Zbierz materiały remontowe (+2 Materiały)",
	},
	{
		"id": &"bus_stop",
		"name": "Przystanek",
		"tag": "BUS",
		"pos": Vector2(326, 230),
		"npc": "Sąsiad ze stołkiem",
		"portrait": "res://assets/portraits/neighbor.png",
		"desc": "Zatrzymują się tu autobusy Jelcz PR110 i Ikarus 280. Czasem kierowca PKS podrzuci paczkę ze wsi.",
		"side_label": "Odbierz paczkę z PKS (+1 Mąka, +2 Podejrzeń)",
	},
	{
		"id": &"rival_block",
		"name": "Blok 16 (Rywal)",
		"tag": "B16",
		"pos": Vector2(582, 220),
		"npc": "Rywal z sąsiedniego bloku",
		"portrait": "res://assets/portraits/rival.png",
		"desc": "Teren Konkurencyjnego Komitetu z Bloku 16 oraz przejście do kolejnych części dzielnicy.",
		"side_label": "Pokaż siłę naszego Komitetu (Rywal -6, +3 Podejrzeń)",
	},
]

# Warstwy żyjącego świata (wspólny Y-sort!)
@onready var world_modulate: CanvasModulate = $WorldModulate
@onready var ambient_npcs: AmbientNPCSystem = $MapWorld/YSortWorld/AmbientNPCs
@onready var traffic: TrafficSystem = $MapWorld/YSortWorld/Traffic
@onready var vignettes: AmbientVignetteSystem = $MapWorld/YSortWorld/AmbientVignettes
@onready var debug_overlay: DebugPathsOverlay = $MapWorld/DebugPathsOverlay
@onready var location_anims: LocationAnimationController = $EffectsLayer/EffectsRoot/LocationAnims
@onready var weather_overlay: WeatherOverlay = $EffectsLayer/EffectsRoot/WeatherOverlay

# Warstwa interfejsu PRL
@onready var top_bar: TopStatusBar = $UILayer/UIRoot/TopStatusBar
@onready var pins_layer: Control = $UILayer/UIRoot/PinsLayer
@onready var hover_tooltip: PanelContainer = $UILayer/UIRoot/HoverTooltip
@onready var hover_name_lbl: Label = $UILayer/UIRoot/HoverTooltip/VBox/NameLbl
@onready var hover_info_lbl: Label = $UILayer/UIRoot/HoverTooltip/VBox/InfoLbl

@onready var day_header_lbl: Label = $UILayer/UIRoot/DayProgressCard/VBox/DayHeader
@onready var ap_progress_lbl: Label = $UILayer/UIRoot/DayProgressCard/VBox/ApProgressLbl
@onready var main_mission_lbl: Label = $UILayer/UIRoot/DayProgressCard/VBox/MainMissionLbl
@onready var event_status_lbl: Label = $UILayer/UIRoot/DayProgressCard/VBox/EventStatusLbl
@onready var opt_missions_lbl: Label = $UILayer/UIRoot/DayProgressCard/VBox/OptMissionsLbl
@onready var event_card_btn: Button = $UILayer/UIRoot/DayProgressCard/VBox/GoEventBtn

@onready var ap_lbl: Label = $UILayer/UIRoot/BottomBar/HBox/StatsCol/ApLbl
@onready var rival_lbl: Label = $UILayer/UIRoot/BottomBar/HBox/StatsCol/RivalLbl
@onready var committee_btn: Button = $UILayer/UIRoot/BottomBar/HBox/CommitteeBtn
@onready var upgrades_btn: Button = $UILayer/UIRoot/BottomBar/HBox/UpgradesBtn
@onready var save_btn: Button = $UILayer/UIRoot/BottomBar/HBox/SaveBtn
@onready var end_day_btn: Button = $UILayer/UIRoot/BottomBar/HBox/EndDayBtn
@onready var toast_panel: PanelContainer = $UILayer/UIRoot/ToastPanel
@onready var toast_lbl: Label = $UILayer/UIRoot/ToastPanel/Label

@onready var loc_overlay: ColorRect = $UILayer/UIRoot/LocationOverlay
@onready var loc_panel: PanelContainer = $UILayer/UIRoot/LocationOverlay/Center/Panel
@onready var loc_title: Label = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/Header/Title
@onready var loc_portrait: TextureRect = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/Body/Portrait
@onready var loc_npc_lbl: Label = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/Body/InfoCol/NpcLbl
@onready var loc_desc_lbl: Label = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/Body/InfoCol/DescLbl
@onready var loc_actions_box: VBoxContainer = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/ActionsBox
@onready var loc_close_btn: Button = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/Header/CloseBtn

@onready var modal_overlay: ColorRect = $UILayer/UIRoot/ModalOverlay
@onready var modal_panel: PanelContainer = $UILayer/UIRoot/ModalOverlay/Center/Panel
@onready var modal_title: Label = $UILayer/UIRoot/ModalOverlay/Center/Panel/VBox/Header/Title
@onready var modal_content: VBoxContainer = $UILayer/UIRoot/ModalOverlay/Center/Panel/VBox/Scroll/Content
@onready var modal_close_btn: Button = $UILayer/UIRoot/ModalOverlay/Center/Panel/VBox/Header/CloseBtn

var _pin_buttons: Dictionary = {}
var _selected_loc: Dictionary = {}
var _toast_timer := 0.0
var _pulse_time := 0.0
var _service_spawned_for_day := -1


func _ready() -> void:
	if not GameState.campaign_mode:
		GameState.start_new_campaign()
	GameState.begin_phase(&"hub")

	# Połącz żyjące warstwy świata
	ambient_npcs.bind_traffic(traffic)
	vignettes.bind_traffic(traffic)
	debug_overlay.traffic_ref = traffic
	debug_overlay.npc_ref = ambient_npcs
	debug_overlay.set_enabled(bool(GameState.settings.get("debug_paths", false)))

	# Papierowy styl dymku hover i powiadomień (notatki administracyjne!)
	hover_tooltip.add_theme_stylebox_override("panel", ThemeBuilder.make_paper_form())
	toast_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_paper_form())
	ThemeBuilder.style_alert_button(event_card_btn)

	committee_btn.pressed.connect(_open_committee_modal)
	upgrades_btn.pressed.connect(_open_upgrades_modal)
	save_btn.pressed.connect(_open_save_modal)
	event_card_btn.pressed.connect(_on_event_btn_pressed)
	end_day_btn.pressed.connect(_on_end_day_pressed)
	loc_close_btn.pressed.connect(func() -> void: loc_overlay.visible = false)
	modal_close_btn.pressed.connect(func() -> void: modal_overlay.visible = false)
	traffic.delivery_truck_arrived.connect(_on_delivery_truck_arrived)

	loc_overlay.visible = false
	modal_overlay.visible = false
	toast_panel.visible = false
	hover_tooltip.visible = false

	_create_map_pins()
	_refresh()


func _process(delta: float) -> void:
	_pulse_time += delta
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_panel.visible = false
	var pulse := 0.84 + 0.16 * sin(_pulse_time * 4.8)
	for loc_id in _pin_buttons:
		var btn: Button = _pin_buttons[loc_id]
		if btn.has_meta("important") and bool(btn.get_meta("important")):
			btn.modulate = Color(1.0, pulse, 0.78 + 0.22 * pulse)
		else:
			btn.modulate = Color.WHITE


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE:
			if loc_overlay.visible:
				loc_overlay.visible = false
				get_viewport().set_input_as_handled()
			elif modal_overlay.visible:
				modal_overlay.visible = false
				get_viewport().set_input_as_handled()
		elif kc == KEY_F3:
			var next_val := not debug_overlay.enabled
			debug_overlay.set_enabled(next_val)
			GameState.set_debug_paths(next_val)
			_show_toast("Tryb debugowania ścieżek [F3]: %s" % ("WŁĄCZONY" if next_val else "WYŁĄCZONY"))
			get_viewport().set_input_as_handled()


func _create_map_pins() -> void:
	for ch in pins_layer.get_children():
		pins_layer.remove_child(ch)
		ch.queue_free()
	_pin_buttons.clear()

	# Małe, dyskretne znaczniki ikonowe (24x18 px), żeby mapa osiedla była w pełni widoczna!
	for loc in LOCATIONS:
		var btn := Button.new()
		btn.add_theme_font_size_override("font_size", 6)
		btn.text = String(loc["tag"])
		var pos: Vector2 = loc["pos"]
		btn.position = pos - Vector2(11, 7)
		btn.custom_minimum_size = Vector2(22, 14)
		btn.size = Vector2(22, 14)
		btn.clip_text = true
		btn.pressed.connect(_open_location.bind(loc))
		btn.mouse_entered.connect(_on_pin_hover.bind(loc, btn))
		btn.mouse_exited.connect(_on_pin_unhover)
		pins_layer.add_child(btn)
		_pin_buttons[loc["id"]] = btn


func _apply_pin_style(btn: Button, bg: Color, border: Color, font_col: Color) -> void:
	var n_sb := ThemeBuilder.make_map_pin_style(bg, border)
	var h_sb := ThemeBuilder.make_map_pin_style(bg.lightened(0.18), Palette.AMBER_LAMP)
	var p_sb := ThemeBuilder.make_map_pin_style(bg.darkened(0.15), Palette.AMBER_LAMP)
	btn.add_theme_stylebox_override("normal", n_sb)
	btn.add_theme_stylebox_override("hover", h_sb)
	btn.add_theme_stylebox_override("pressed", p_sb)
	btn.add_theme_stylebox_override("disabled", n_sb)
	btn.add_theme_color_override("font_color", font_col)
	btn.size = Vector2(22, 14)


func _on_pin_hover(loc: Dictionary, btn: Button) -> void:
	var lid: StringName = loc["id"]
	location_anims.set_hovered_location(lid)
	hover_name_lbl.text = String(loc["name"]).to_upper()
	var details: PackedStringArray = ["Na miejscu: %s" % loc["npc"]]
	for m in GameState.missions.get_missions_at_location(lid):
		var st := GameState.missions.get_status(m.id)
		var tag := "[GŁÓWNE]" if m.is_main else "[OPCJ.]"
		if st == &"available":
			details.append("%s %s" % [tag, m.title])
		elif st == &"done_success":
			details.append("✓ ZAŁATWIONE: %s" % m.title)
		else:
			details.append("✗ NIEZAŁATWIONE: %s" % m.title)
	if GameState.random_events.has_unresolved_event():
		var ev := GameState.random_events.active_event
		if StringName(ev.get("location_id", &"")) == lid:
			details.append("! WYDARZENIE: %s" % ev.get("title", ""))
	hover_info_lbl.text = "\n".join(details)
	hover_tooltip.visible = true
	hover_tooltip.reset_size()
	var screen_pos := btn.global_position + Vector2(-56, -hover_tooltip.size.y - 6)
	screen_pos.x = clampf(screen_pos.x, 4.0, 636.0 - hover_tooltip.size.x)
	screen_pos.y = clampf(screen_pos.y, 28.0, 310.0 - hover_tooltip.size.y)
	hover_tooltip.position = screen_pos


func _on_pin_unhover() -> void:
	location_anims.set_hovered_location(&"")
	hover_tooltip.visible = false


func _refresh() -> void:
	GameState.time_of_day.sync_with_cycle(&"hub", GameState.day_ap, GameState.day_ap_max)
	var period := GameState.time_of_day.current_period
	var weather := GameState.weather.current_weather
	var period_name := GameState.time_of_day.get_name_pl().to_upper()
	var clock_txt := GameState.time_of_day.get_clock_text()
	top_bar.set_phase_title("DZ.%d · %s · %s" % [GameState.campaign.day_number, clock_txt, period_name])
	top_bar.refresh()

	# Oświetlenie pory dnia (CanvasModulate) + pogoda + żyjące warstwy!
	var w_tint: Color = GameState.weather.get_info().get("tint", Color.WHITE)
	world_modulate.color = GameState.time_of_day.get_modulate(w_tint)
	weather_overlay.set_weather(weather)

	var has_delivery := GameState.missions.has_active_delivery_at(&"butcher_shop") or GameState.missions.has_active_delivery_at(&"grocery_shop")
	var lights_a := GameState.time_of_day.get_lights_alpha()
	var traffic_mult := 0.45 if period == TimeOfDaySystem.Period.EVENING else (1.15 if period == TimeOfDaySystem.Period.AFTERNOON else 0.9)
	var w_speed := 0.72 if weather == WeatherSystem.Weather.SNOW else (0.80 if GameState.weather.is_rainy() else 1.0)
	var truck_kind := "star200" if GameState.campaign.day_number == 5 else ("zuk" if GameState.campaign.day_number % 2 == 1 else "nysa")

	ambient_npcs.set_environment_state(GameState.time_of_day.get_npc_activity(), has_delivery, int(period), int(weather))
	traffic.set_environment_state(traffic_mult, w_speed, lights_a)
	traffic.set_delivery_active(has_delivery, truck_kind)
	vignettes.set_environment_state(int(period), int(weather), GameState.campaign.day_number, GameState.suspicion)

	# Pojazdy służb 1984 pojawiają się WYŁĄCZNIE przy odpowiednich wydarzeniach dnia!
	if _service_spawned_for_day != GameState.campaign.day_number:
		_service_spawned_for_day = GameState.campaign.day_number
		if GameState.campaign.day_number == 6 or GameState.suspicion >= 60.0:
			traffic.spawn_service_vehicle("nysa_mo", false, 18.0)
		elif GameState.campaign.day_number == 2:
			traffic.spawn_service_vehicle("smieciarka_mpo", true, 14.0)

	# Aktywne lokacje dla LocationAnimationController
	var active_map: Dictionary = {}
	var has_ev := GameState.random_events.has_unresolved_event()
	var ev_loc: StringName = StringName(GameState.random_events.active_event.get("location_id", &"")) if has_ev else &""
	if has_ev and ev_loc != &"":
		active_map[ev_loc] = &"event"
	for m in GameState.missions.today_missions:
		if GameState.missions.is_available(m.id):
			var kind := &"queue"
			if m.type == MissionData.MissionType.REPAIR:
				kind = &"repair"
			elif m.type == MissionData.MissionType.CONFLICT:
				kind = &"conflict"
			active_map[m.location_id] = kind
	location_anims.set_state(active_map, lights_a)

	# Panel Postępu Dnia + Bramka can_advance_day()
	var gate := GameState.can_advance_day()
	var spent: int = int(gate["actions_spent"])
	var max_ap: int = int(gate["actions_max"])
	var day_disp := GameState.campaign.get_display_day_in_chapter()
	var main_m := GameState.missions.get_main_mission()
	var main_st_txt := "ROZLICZONE ✓"
	var main_col := Color("9cd184")
	if main_m != null:
		var mst := GameState.missions.get_status(main_m.id)
		if mst == &"available":
			main_st_txt = "DO WYKONANIA (!)"
			main_col = Palette.AMBER_LAMP
		elif mst == &"done_fail":
			main_st_txt = "NIEZAŁATWIONE ✗"
			main_col = Color("f2a89b")
	var opt_prog := GameState.missions.get_optional_progress()

	day_header_lbl.text = "DZIEŃ %d/%d · ROK %d" % [day_disp, CampaignManager.CHAPTER_1_DAYS, GameState.CANON_YEAR]
	ap_progress_lbl.text = "Wykorzystane punkty akcji: %d/%d" % [spent, max_ap]
	ap_progress_lbl.add_theme_color_override("font_color", Color("9cd184") if spent >= GameState.MIN_ACTIONS_PER_DAY else Palette.AMBER_LAMP)
	main_mission_lbl.text = "Zadanie główne: %s" % main_st_txt
	main_mission_lbl.add_theme_color_override("font_color", main_col)
	event_status_lbl.text = "Wydarzenie dnia: %s" % GameState.random_events.get_status_text()
	event_status_lbl.add_theme_color_override("font_color", Color("f2a89b") if has_ev else Color("9cd184"))
	opt_missions_lbl.text = "Misje opcjonalne: %d/%d" % [opt_prog.x, opt_prog.y]

	event_card_btn.visible = has_ev
	if has_ev:
		event_card_btn.text = "Wydarzenie: %s >>" % _location_name(ev_loc)

	ap_lbl.text = "WYKORZYSTANE PUNKTY AKCJI: %d/%d (min. %d)  ·  %s" % [
		spent, max_ap, GameState.MIN_ACTIONS_PER_DAY, GameState.campaign.get_day_script().get("title", "")
	]
	rival_lbl.text = "Blok 16 (Rywal): %d%%  |  Pogoda: %s  |  [F3] Debug ścieżek" % [
		GameState.relationships.rival_influence, GameState.weather.get_name_pl()
	]

	# Przycisk ZAKOŃCZ DZIEŃ — blokowany przez GameState.can_advance_day()!
	var can_end := bool(gate["ok"])
	if can_end:
		end_day_btn.text = "ZAKOŃCZ DZIEŃ >>"
		end_day_btn.tooltip_text = "Wszystkie obowiązki Komitetu rozliczone. Przejdź do raportu wieczornego."
		ThemeBuilder.style_primary_action_button(end_day_btn)
		end_day_btn.modulate = Color.WHITE
	else:
		end_day_btn.text = "ZAKOŃCZ DZIEŃ [X]"
		var reasons: Array = gate.get("reasons", [])
		end_day_btn.tooltip_text = "Nie można jeszcze zakończyć dnia:\n• " + "\n• ".join(reasons)
		end_day_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_map_pin_style(Color("2b2d2c"), Color("5a5e5b")))
		end_day_btn.add_theme_color_override("font_color", Color("9c9f9a"))
		end_day_btn.modulate = Color(0.85, 0.85, 0.85, 1.0)

	# Dyskretne znaczniki ikonowe na mapie (nie zasłaniają budynków ani ruchu!)
	for loc in LOCATIONS:
		var lid: StringName = loc["id"]
		var btn: Button = _pin_buttons.get(lid)
		if btn == null:
			continue
		var loc_missions := GameState.missions.get_missions_at_location(lid)
		var has_main_avail := false
		var has_opt_avail := false
		var any_success := false
		var any_fail := false
		for m in loc_missions:
			var st := GameState.missions.get_status(m.id)
			if st == &"available":
				if m.is_main:
					has_main_avail = true
				else:
					has_opt_avail = true
			elif st == &"done_success":
				any_success = true
			else:
				any_fail = true

		var is_ev := (lid == ev_loc and has_ev)
		btn.set_meta("important", has_main_avail or is_ev)
		if has_main_avail:
			btn.text = "★"
			_apply_pin_style(btn, Color("94621a"), Palette.AMBER_LAMP, Color("fff4cf"))
		elif is_ev:
			btn.text = "!"
			_apply_pin_style(btn, Palette.PRL_RED, Color("f2a89b"), Color("ffe8e0"))
		elif has_opt_avail:
			btn.text = "•"
			_apply_pin_style(btn, Color("3b3322"), Palette.AMBER_LAMP, Palette.AMBER_LAMP)
		elif any_success:
			btn.text = "✓"
			_apply_pin_style(btn, Palette.OLIVE_DARK, Palette.PATIENCE_HIGH, Color("b5e89e"))
		elif any_fail:
			btn.text = "✗"
			_apply_pin_style(btn, Color("422220"), Palette.STAMP_RED, Color("f2a89b"))
		else:
			btn.text = String(loc["tag"])
			_apply_pin_style(btn, Color("222524cc"), Palette.UI_BORDER_LIGHT, Palette.CREAM)


func _on_end_day_pressed() -> void:
	var gate := GameState.can_advance_day()
	if not bool(gate.get("ok", false)):
		if AudioManager != null:
			AudioManager.play_click()
		var reasons: Array = gate.get("reasons", [])
		_show_toast("Zablokowano koniec dnia: " + " | ".join(reasons))
		return
	GameManager.go_to_evening_summary()


func _location_name(loc_id: StringName) -> String:
	for loc in LOCATIONS:
		if loc["id"] == loc_id:
			return String(loc["name"])
	return String(loc_id)


func _on_delivery_truck_arrived(kind: String) -> void:
	var truck_label := "ciężarówka Star 200" if kind == "star200" else ("dostawczy Żuk" if kind == "zuk" else "dostawcza Nysa 522")
	_show_toast("Pod pawilon podjechał %s! Sprawdź dostawę w sklepie." % truck_label)


func _open_location(loc: Dictionary) -> void:
	if AudioManager != null:
		AudioManager.play_click()
	_selected_loc = loc
	hover_tooltip.visible = false
	location_anims.set_hovered_location(&"")
	modal_overlay.visible = false
	loc_overlay.visible = true
	ThemeBuilder.animate_document_open(loc_panel)

	loc_title.text = "LOKACJA: %s" % loc["name"].to_upper()
	loc_npc_lbl.text = "Na miejscu: %s" % loc["npc"]
	loc_desc_lbl.text = loc["desc"]
	loc_portrait.texture = load(loc["portrait"]) as Texture2D

	for ch in loc_actions_box.get_children():
		loc_actions_box.remove_child(ch)
		ch.queue_free()

	var lid: StringName = loc["id"]

	# 1. Misje w tej lokacji (z pieczątką ZAŁATWIONE / NIEZAŁATWIONE i awaryjnym zamknięciem)
	for m in GameState.missions.get_missions_at_location(lid):
		var status := GameState.missions.get_status(m.id)
		var main_prefix := "[GŁÓWNE] " if m.is_main else "[OPCJ.] "
		if status == &"available":
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.add_theme_font_size_override("font_size", 8)
			var assigned_names: PackedStringArray = []
			var has_spec := false
			for mid in GameState.missions.get_assigned(m.id):
				var mem := GameState.get_member(mid)
				if mem != null:
					assigned_names.append("%s (P.%d)" % [mem.short_name, GameState.progression.get_level(mid)])
				if m.recommended_members.has(String(mid)):
					has_spec = true
			var crew_txt := ", ".join(assigned_names) if not assigned_names.is_empty() else "BRAK SKŁADU (trudniej!)"
			var warn := "" if has_spec else " [brak specjalisty]"
			btn.text = "► %s%s (%d AP)%s\n   Skład: %s — %s" % [main_prefix, m.title, m.action_cost, warn, crew_txt, m.summary]
			ThemeBuilder.style_primary_action_button(btn)
			btn.disabled = GameState.day_ap < m.action_cost
			btn.pressed.connect(_start_mission.bind(m))
			loc_actions_box.add_child(btn)

			# Opcja jawnego zamknięcia zadania jako porażki (brak softlocku!)
			var forfeit_btn := Button.new()
			forfeit_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			forfeit_btn.add_theme_font_size_override("font_size", 7)
			forfeit_btn.text = "   [Odstąp / Zamknij jako NIEZAŁATWIONE (0 AP — kara Zaufania i Rywala)]"
			forfeit_btn.pressed.connect(_forfeit_mission_here.bind(m))
			loc_actions_box.add_child(forfeit_btn)
		else:
			var row := HBoxContainer.new()
			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.add_theme_font_size_override("font_size", 8)
			lbl.text = "%s%s" % [main_prefix, m.title]
			row.add_child(lbl)

			var stamp := PanelContainer.new()
			var is_ok := (status == &"done_success")
			ThemeBuilder.style_stamp_panel(stamp, is_ok)
			var s_lbl := Label.new()
			s_lbl.add_theme_font_size_override("font_size", 7)
			s_lbl.add_theme_color_override("font_color", Palette.PATIENCE_HIGH if is_ok else Palette.STAMP_RED)
			s_lbl.text = "ZAŁATWIONE" if is_ok else "NIEZAŁATWIONE"
			stamp.add_child(s_lbl)
			row.add_child(stamp)
			loc_actions_box.add_child(row)

	# 2. Aktywne wydarzenie w tej lokacji (z opcją rozwiązania LUB jawnego zamknięcia z konsekwencją)
	if GameState.random_events.has_unresolved_event():
		var ev := GameState.random_events.active_event
		if StringName(ev.get("location_id", &"")) == lid:
			var ev_btn := Button.new()
			ev_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			ev_btn.add_theme_font_size_override("font_size", 8)
			ThemeBuilder.style_alert_button(ev_btn)
			ev_btn.text = "! WYDARZENIE DNIA (1 AP): %s\n   %s" % [ev.get("title", ""), ev.get("resolve_label", "")]
			ev_btn.disabled = GameState.day_ap < 1
			ev_btn.pressed.connect(_resolve_event_here)
			loc_actions_box.add_child(ev_btn)

			var dis_btn := Button.new()
			dis_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			dis_btn.add_theme_font_size_override("font_size", 7)
			dis_btn.text = "   [Zignoruj wydarzenie / Zamknij jako NIEZAŁATWIONE (0 AP — konsekwencje)]"
			dis_btn.pressed.connect(_dismiss_event_here)
			loc_actions_box.add_child(dis_btn)

	# 3. Specjalne akcje Piwnicy (bazy Komitetu)
	if lid == &"cellar_hq":
		var prep_btn := Button.new()
		prep_btn.add_theme_font_size_override("font_size", 8)
		prep_btn.text = "Stół w piwnicy (Przygotowania i zmiana składu, AP rano: %d/%d)" % [GameState.morning_ap, GameState.morning_ap_max]
		prep_btn.pressed.connect(func() -> void: GameManager.go_to_morning_planning())
		loc_actions_box.add_child(prep_btn)

		var save_here_btn := Button.new()
		save_here_btn.add_theme_font_size_override("font_size", 8)
		save_here_btn.text = "Archiwum Komitetu — Zapisz stan gry (Teczki 1–3)"
		save_here_btn.pressed.connect(_open_save_modal)
		loc_actions_box.add_child(save_here_btn)

		var com_btn := Button.new()
		com_btn.add_theme_font_size_override("font_size", 8)
		com_btn.text = "Kartoteka Komitetu (5 członków, XP, poziomy i statusy)"
		com_btn.pressed.connect(_open_committee_modal)
		loc_actions_box.add_child(com_btn)

		var up_btn := Button.new()
		up_btn.add_theme_font_size_override("font_size", 8)
		up_btn.text = "Rozwój osiedla (ulepszenia piwnicy i warsztatu)"
		up_btn.pressed.connect(_open_upgrades_modal)
		loc_actions_box.add_child(up_btn)
	else:
		var side_lbl: String = loc.get("side_label", "")
		if side_lbl != "":
			var side_btn := Button.new()
			side_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			side_btn.add_theme_font_size_override("font_size", 8)
			if GameState.visited_side_actions.has(lid):
				side_btn.text = "✓ ZAŁATWIONE — dzisiejsza akcja lokalna wykonana"
				side_btn.disabled = true
			else:
				side_btn.text = "• Akcja na miejscu (1 AP): %s" % side_lbl
				side_btn.disabled = GameState.day_ap < 1
				side_btn.pressed.connect(_do_side_action.bind(lid))
			loc_actions_box.add_child(side_btn)


func _start_mission(mission: MissionData) -> void:
	if not GameManager.launch_mission(mission):
		_show_toast("Nie można uruchomić misji (brak Punktów Dnia lub już rozliczona).")


func _forfeit_mission_here(mission: MissionData) -> void:
	if AudioManager != null:
		AudioManager.play_stamp()
	var res := GameState.forfeit_mission(mission)
	_show_toast(res.get("message", ""))
	loc_overlay.visible = false
	_refresh()


func _resolve_event_here() -> void:
	if AudioManager != null:
		AudioManager.play_stamp()
	var res := GameState.resolve_random_event()
	_show_toast(res.get("message", ""))
	if res.get("ok", false):
		loc_overlay.visible = false
	_refresh()


func _dismiss_event_here() -> void:
	if AudioManager != null:
		AudioManager.play_stamp()
	var res := GameState.dismiss_random_event()
	_show_toast(res.get("message", ""))
	loc_overlay.visible = false
	_refresh()


func _do_side_action(loc_id: StringName) -> void:
	if AudioManager != null:
		AudioManager.play_click()
	var res := GameState.perform_location_side_action(loc_id)
	_show_toast(res.get("message", ""))
	if res.get("ok", false):
		loc_overlay.visible = false
	_refresh()


func _on_event_btn_pressed() -> void:
	if not GameState.random_events.has_unresolved_event():
		return
	var target_id := StringName(GameState.random_events.active_event.get("location_id", &""))
	for loc in LOCATIONS:
		if loc["id"] == target_id:
			_open_location(loc)
			return


func _open_committee_modal() -> void:
	loc_overlay.visible = false
	modal_overlay.visible = true
	ThemeBuilder.animate_document_open(modal_panel)
	modal_title.text = "KARTOTEKA KOMITETU (5 CZŁONKÓW · XP I STATUSY)"
	for ch in modal_content.get_children():
		modal_content.remove_child(ch)
		ch.queue_free()

	for m in GameState.members:
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", ThemeBuilder.make_metal_panel(Palette.UI_PANEL_LIGHT))
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		panel.add_child(hbox)

		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(36, 36)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture = load(m.portrait_path) as Texture2D
		hbox.add_child(pic)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 1)
		hbox.add_child(col)

		var lvl := GameState.progression.get_level(m.id)
		var xp := GameState.progression.get_xp(m.id)
		var next_xp := GameState.progression.get_next_level_xp(m.id)
		var st_name := GameState.progression.get_status_name(m.id)
		var head := Label.new()
		head.add_theme_font_size_override("font_size", 8)
		head.add_theme_color_override("font_color", Palette.AMBER_LAMP)
		head.text = "%s · POZ. %d (XP %d/%d) · [%s] · Zaufanie %d%%" % [
			m.display_name, lvl, xp, next_xp, st_name.to_upper(), GameState.relationships.get_member_trust(m.id)
		]
		col.add_child(head)

		var unlocked := GameState.progression.get_unlocked_perks(m.id)
		var perk_names: PackedStringArray = []
		for p in unlocked:
			perk_names.append("%s" % p["name"])
		var stats := Label.new()
		stats.add_theme_font_size_override("font_size", 7)
		stats.add_theme_color_override("font_color", Color("9cd184"))
		stats.text = "Odblokowane: %s" % " · ".join(perk_names)
		stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(stats)

		var desc := Label.new()
		desc.add_theme_font_size_override("font_size", 7)
		desc.text = "Kontakty:%d Logistyka:%d Zwiad:%d Naprawa:%d Wsparcie:%d — %s" % [
			m.stat_social, m.stat_logistics, m.stat_scout, m.stat_repair, m.stat_support, m.mission_bonus_summary
		]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(desc)

		modal_content.add_child(panel)


func _open_upgrades_modal() -> void:
	loc_overlay.visible = false
	modal_overlay.visible = true
	ThemeBuilder.animate_document_open(modal_panel)
	modal_title.text = "ROZWÓJ OSIEDLA I ZAPLECZA KOMITETU"
	for ch in modal_content.get_children():
		modal_content.remove_child(ch)
		ch.queue_free()

	for u in GameState.upgrades:
		var panel := PanelContainer.new()
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		panel.add_child(hbox)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 1)
		hbox.add_child(col)

		var owned := GameState.has_upgrade(u.id)
		var head := Label.new()
		head.add_theme_font_size_override("font_size", 9)
		head.add_theme_color_override("font_color", Palette.PATIENCE_HIGH if owned else Palette.AMBER_LAMP)
		head.text = ("%s [ZAŁATWIONE ✓]" % u.title) if owned else u.title
		col.add_child(head)

		var eff := Label.new()
		eff.add_theme_font_size_override("font_size", 8)
		eff.text = "%s\n%s" % [u.effect_summary, u.description]
		eff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(eff)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(98, 26)
		btn.add_theme_font_size_override("font_size", 8)
		if owned:
			btn.text = "Gotowe"
			btn.disabled = true
		else:
			var parts: PackedStringArray = []
			if u.cost_materials > 0:
				parts.append("%d Mat" % u.cost_materials)
			if u.cost_parts > 0:
				parts.append("%d Części" % u.cost_parts)
			if u.cost_meat > 0:
				parts.append("%d Szynka" % u.cost_meat)
			if u.cost_flour > 0:
				parts.append("%d Mąka" % u.cost_flour)
			btn.text = "Wykonaj\n(%s)" % ", ".join(parts)
			btn.disabled = not GameState.can_buy_upgrade(u)
			btn.pressed.connect(func() -> void:
				AudioManager.play_stamp()
				var res := GameState.buy_upgrade(u)
				_show_toast(res.get("message", ""))
				_open_upgrades_modal()
				_refresh()
			)
		hbox.add_child(btn)
		modal_content.add_child(panel)


func _open_save_modal() -> void:
	loc_overlay.visible = false
	modal_overlay.visible = true
	ThemeBuilder.animate_document_open(modal_panel)
	modal_title.text = "ARCHIWUM PIWNICY — ZAPIS KAMPANII (3 TECZKI)"
	for ch in modal_content.get_children():
		modal_content.remove_child(ch)
		ch.queue_free()

	for slot_id in SaveSystem.MANUAL_SLOTS:
		var info := SaveSystem.read_slot_summary(slot_id)
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 8)
		if info.get("valid", false):
			var meta: Dictionary = info.get("meta", {})
			btn.text = "Zapisz w: %s  (nadpisze: %s, Zaufanie %d%%, %s)" % [
				info["label"], meta.get("day_title", ""), int(meta.get("trust", 50)), info.get("saved_at", "")
			]
		elif info.get("exists", false):
			btn.text = "Zapisz w: %s  (uszkodzony plik — nadpisz)" % info["label"]
		else:
			btn.text = "Zapisz w: %s  (pusta teczka)" % info["label"]
		btn.pressed.connect(func() -> void:
			AudioManager.play_stamp()
			var res := SaveSystem.save_to_slot(slot_id)
			_show_toast(res.get("message", ""))
			_open_save_modal()
		)
		modal_content.add_child(btn)


func _show_toast(msg: String) -> void:
	if msg == "":
		return
	toast_lbl.text = msg
	toast_panel.visible = true
	ThemeBuilder.animate_document_open(toast_panel)
	_toast_timer = 5.5
