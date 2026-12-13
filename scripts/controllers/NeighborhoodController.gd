class_name NeighborhoodController
extends Node2D
## Główna scena gry v0.4 – „Prawdziwe Życie Osiedla” (Kampania „Zima idzie”, jesień 1984).
## • Rozbudowane osiedle 1280×720 z 24 lokacjami w 5 strefach i płynną kamerą Camera2D
##   (WASD/strzałki/przeciąganie myszą + przełącznik [M] Całe osiedle ↔ Zbliżenie 1:1).
## • PEŁNE NAZWY wszystkich 24 lokacji — ZERO skrótów literowych (KR/HQ/TRZ/GAR/BUS/B14/B16/SP/WAR).
## • 3-wyborowe wydarzenia fabularne i realne decyzje lokacyjne (zero pustych klik-nagród).
## • Kartoteka 8 mieszkańców z historiami i relacjami, widget Radia Unitra oraz debug ścieżek [F3].

const WORLD_SIZE := Vector2(1280.0, 720.0)

## 24 lokacje w 5 strefach — WYŁĄCZNIE pełne polskie nazwy (bez żadnych skrótów w UI!).
const LOCATIONS := [
	# --- STREFА MIESZKALNA ---
	{
		"id": &"block_flats",
		"zone": "Strefa mieszkalna",
		"name": "Blok mieszkalny nr 14",
		"pos": Vector2(565, 220),
		"portrait": "res://assets/portraits/uncle.png",
		"desc": "Nasz blok z wielkiej płyty. Klatki schodowe, maszynownia windy, mieszkanie Babci z radiem Unitra i sąsiedzi czekający na zimę.",
	},
	{
		"id": &"cellar_hq",
		"zone": "Strefa mieszkalna",
		"name": "Siedziba Komitetu Osiedlowego – piwnica",
		"pos": Vector2(555, 255),
		"portrait": "res://assets/portraits/neighbor.png",
		"desc": "Podziemna baza naszego Komitetu w Bloku mieszkalnym nr 14. Powielacz, termosy, stołki, piony wodne, archiwum zapisów i plany rozwoju.",
	},
	{
		"id": &"drying_room",
		"zone": "Strefa mieszkalna",
		"name": "Suszarnia osiedlowa",
		"pos": Vector2(640, 200),
		"portrait": "res://assets/portraits/resident_halinka.png",
		"desc": "Wspólna suszarnia przy klatce Bloku nr 14. Jesienią toczy się tu nieustanna walka o klucz i wolny sznur na pranie.",
	},
	{
		"id": &"rival_block",
		"zone": "Strefa mieszkalna",
		"name": "Blok mieszkalny nr 16 – konkurencyjny Komitet",
		"pos": Vector2(792, 572),
		"portrait": "res://assets/portraits/rival.png",
		"desc": "Siedziba ambitnego, konkurencyjnego Komitetu Osiedlowego po drugiej stronie alei. Rywalizują z nami o dostawy, fachowców i uznanie dzielnicy.",
	},
	{
		"id": &"block_18",
		"zone": "Strefa mieszkalna",
		"name": "Blok mieszkalny nr 18",
		"pos": Vector2(232, 240),
		"portrait": "res://assets/portraits/resident_marek.png",
		"desc": "Zachodni blok z wielkiej płyty. Jego lokatorzy bacznie przyglądają się, który Komitet lepiej poradzi sobie z zimą 1984.",
	},
	{
		"id": &"block_20",
		"zone": "Strefa mieszkalna",
		"name": "Blok mieszkalny nr 20",
		"pos": Vector2(1048, 460),
		"portrait": "res://assets/portraits/manager.png",
		"desc": "Wschodni blok osiedla przy drodze na targowisko. Mieszka tu m.in. Kierowniczka Pani Jadwiga.",
	},
	# --- STREFA REKREACYJNA ---
	{
		"id": &"courtyard",
		"zone": "Strefa rekreacyjna",
		"name": "Podwórko i trzepak",
		"pos": Vector2(675, 218),
		"portrait": "res://assets/portraits/grandma.png",
		"desc": "Serce życia osiedlowego między blokami: żelazny trzepak, ławki z plotkami, sznury z praniem i spotkania mieszkańców.",
	},
	{
		"id": &"playground",
		"zone": "Strefa rekreacyjna",
		"name": "Plac zabaw",
		"pos": Vector2(762, 204),
		"portrait": "res://assets/portraits/kid.png",
		"desc": "Piaskownica, metalowe huśtawki i wkopane opony. Dzieci grają tu w kapsle, a Dzieciak z trzepaka zawsze słyszy najświeższe wieści.",
	},
	{
		"id": &"sports_field",
		"zone": "Strefa rekreacyjna",
		"name": "Boisko osiedlowe",
		"pos": Vector2(970, 134),
		"portrait": "res://assets/portraits/kid.png",
		"desc": "Klepisko z bramkami za pawilonem handlowym. Po południu chłopcy z okolicznych bloków rozgrywają tu mecze piłkarskie.",
	},
	# --- STREFA HANDLOWA ---
	{
		"id": &"grocery_shop",
		"zone": "Strefa handlowa",
		"name": "Sklep spożywczy",
		"pos": Vector2(805, 304),
		"portrait": "res://assets/portraits/manager.png",
		"desc": "Lewa część pawilonu handlowego „Społem”. Dostawy mąki, cukru, masła, kawy i papieru toaletowego.",
	},
	{
		"id": &"butcher_shop",
		"zone": "Strefa handlowa",
		"name": "Sklep mięsny",
		"pos": Vector2(866, 298),
		"portrait": "res://assets/portraits/manager.png",
		"desc": "Prawa część pawilonu z zatoką dostawczą. Kiedy podjeżdża Żuk, Nysa 522 lub Star 200, natychmiast ustawia się tu kolejka.",
	},
	{
		"id": &"kiosk",
		"zone": "Strefa handlowa",
		"name": "Kiosk Ruchu",
		"pos": Vector2(592, 392),
		"portrait": "res://assets/portraits/resident_stefan.png",
		"desc": "Prasa poranna, bilety komunikacji miejskiej i najpewniejsza giełda osiedlowych informacji u Pana Stefana.",
	},
	{
		"id": &"bakery",
		"zone": "Strefa handlowa",
		"name": "Piekarnia",
		"pos": Vector2(1010, 232),
		"portrait": "res://assets/portraits/grandma.png",
		"desc": "Osiedlowa piekarnia z kominem pachnącym chlebem. Tu można zdobyć pieczywo lub pomóc starszym sąsiadom.",
	},
	{
		"id": &"milk_bar",
		"zone": "Strefa handlowa",
		"name": "Bar mleczny „Społem”",
		"pos": Vector2(1110, 194),
		"portrait": "res://assets/portraits/resident_stefan.png",
		"desc": "Tanie obiady, zupa pomidorowa, gorąca herbata w termosie i cicho grające w rogu sali radio Unitra.",
	},
	{
		"id": &"pharmacy",
		"zone": "Strefa handlowa",
		"name": "Apteka osiedlowa",
		"pos": Vector2(1180, 344),
		"portrait": "res://assets/portraits/resident_halinka.png",
		"desc": "Narożna apteka z niebieskim krzyżem. Jesienią lokatorzy polują tu na witaminy i krople przed nadchodzącymi mrozami.",
	},
	{
		"id": &"bottle_return",
		"zone": "Strefa handlowa",
		"name": "Punkt skupu butelek",
		"pos": Vector2(270, 558),
		"portrait": "res://assets/portraits/resident_zdzislaw.png",
		"desc": "Stosy skrzynek po mleku i piwie. Oddając zebrane szkło, Komitet może zdobyć potrzebne materiały budowlane.",
	},
	# --- STREFA USŁUGOWA ---
	{
		"id": &"garages",
		"zone": "Strefa usługowa",
		"name": "Garaże osiedlowe",
		"pos": Vector2(458, 456),
		"portrait": "res://assets/portraits/resident_zdzislaw.png",
		"desc": "Szereg murowanych boksów. Pan Zdzisław naprawia tu swojego Fiata 126p i trzyma zapas rzadkich części.",
	},
	{
		"id": &"repair_point",
		"zone": "Strefa usługowa",
		"name": "Warsztat naprawczy",
		"pos": Vector2(348, 482),
		"portrait": "res://assets/portraits/resident_mietek.png",
		"desc": "Warsztat Pana Mietka z kanałem, narzędziami i grającym radiem. Najlepsze źródło części zamiennych i wsparcia technicznego.",
	},
	{
		"id": &"boiler_house",
		"zone": "Strefa usługowa",
		"name": "Węzeł cieplny – kotłownia",
		"pos": Vector2(438, 120),
		"portrait": "res://assets/portraits/resident_kazimierz.png",
		"desc": "Serce ogrzewania czterech bloków z wysokim ceglanym kominem. Sprawność kotłowni decyduje, czy Blok nr 14 przetrwa zimę!",
	},
	{
		"id": &"housing_admin",
		"zone": "Strefa usługowa",
		"name": "Administracja spółdzielni mieszkaniowej",
		"pos": Vector2(334, 330),
		"portrait": "res://assets/portraits/resident_krawczyk.png",
		"desc": "Biuro spółdzielni i Inspektora Krawczyka. Tu trafiają raporty z napraw, skargi oraz protokół jesiennej kontroli.",
	},
	{
		"id": &"post_office",
		"zone": "Strefa usługowa",
		"name": "Poczta osiedlowa",
		"pos": Vector2(132, 372),
		"portrait": "res://assets/portraits/resident_marek.png",
		"desc": "Urząd pocztowy z czerwoną skrzynką i bazą Listonosza Marka. Pierwsze miejsce, gdzie docierają pisma ze spółdzielni.",
	},
	{
		"id": &"clinic",
		"zone": "Strefa usługowa",
		"name": "Przychodnia rejonowa",
		"pos": Vector2(176, 614),
		"portrait": "res://assets/portraits/resident_halinka.png",
		"desc": "Przychodnia z podjazdem. Pomoc starszym lokatorom w dotarciu do lekarza buduje trwałe zaufanie na osiedlu.",
	},
	# --- STREFA TRANSPORTOWA ---
	{
		"id": &"bus_stop",
		"zone": "Strefa transportowa",
		"name": "Przystanek autobusowy",
		"pos": Vector2(582, 434),
		"portrait": "res://assets/portraits/neighbor.png",
		"desc": "Zatoka autobusowa z czerwoną tablicą i wiatą. Zatrzymują się tu Jelcz PR110 i przegubowy Ikarus 280.",
	},
	{
		"id": &"market_edge",
		"zone": "Strefa transportowa",
		"name": "Targowisko na obrzeżach",
		"pos": Vector2(1196, 588),
		"portrait": "res://assets/portraits/cousin.png",
		"desc": "Polna droga wylotowa i stoiska ze skrzynkami. Okazjonalnie zajeżdża tu chłopska furmanka konna z towarami ze wsi.",
	},
]

# --- Warstwy żyjącego świata 1280×720 ---
@onready var world_modulate: CanvasModulate = $WorldModulate
@onready var map_camera: Camera2D = $MapWorld/MapCamera
@onready var ambient_npcs: AmbientNPCSystem = $MapWorld/YSortWorld/AmbientNPCs
@onready var traffic: TrafficSystem = $MapWorld/YSortWorld/Traffic
@onready var vignettes: AmbientVignetteSystem = $MapWorld/YSortWorld/AmbientVignettes
@onready var location_anims: LocationAnimationController = $MapWorld/LocationAnims
@onready var world_pins: Control = $MapWorld/WorldPins
@onready var debug_overlay: DebugPathsOverlay = $MapWorld/DebugPathsOverlay
@onready var weather_overlay: WeatherOverlay = $EffectsLayer/WeatherOverlay

# --- Warstwa interfejsu PRL ---
@onready var top_bar: TopStatusBar = $UILayer/UIRoot/TopStatusBar
@onready var hover_tooltip: PanelContainer = $UILayer/UIRoot/HoverTooltip
@onready var hover_name_lbl: Label = $UILayer/UIRoot/HoverTooltip/VBox/NameLbl
@onready var hover_info_lbl: Label = $UILayer/UIRoot/HoverTooltip/VBox/InfoLbl

@onready var day_header_lbl: Label = $UILayer/UIRoot/DayProgressCard/VBox/DayHeader
@onready var ap_progress_lbl: Label = $UILayer/UIRoot/DayProgressCard/VBox/ApProgressLbl
@onready var main_mission_lbl: Label = $UILayer/UIRoot/DayProgressCard/VBox/MainMissionLbl
@onready var event_status_lbl: Label = $UILayer/UIRoot/DayProgressCard/VBox/EventStatusLbl
@onready var opt_missions_lbl: Label = $UILayer/UIRoot/DayProgressCard/VBox/OptMissionsLbl
@onready var event_card_btn: Button = $UILayer/UIRoot/DayProgressCard/VBox/GoEventBtn

@onready var radio_widget: PanelContainer = $UILayer/UIRoot/RadioWidget
@onready var radio_source_lbl: Label = $UILayer/UIRoot/RadioWidget/HBox/InfoCol/SourceLbl
@onready var radio_track_lbl: Label = $UILayer/UIRoot/RadioWidget/HBox/InfoCol/TrackLbl
@onready var radio_next_btn: Button = $UILayer/UIRoot/RadioWidget/HBox/NextTrackBtn
@onready var radio_mute_btn: Button = $UILayer/UIRoot/RadioWidget/HBox/MuteRadioBtn

@onready var ap_lbl: Label = $UILayer/UIRoot/BottomBar/HBox/StatsCol/ApLbl
@onready var rival_lbl: Label = $UILayer/UIRoot/BottomBar/HBox/StatsCol/RivalLbl
@onready var zoom_btn: Button = $UILayer/UIRoot/BottomBar/HBox/ZoomBtn
@onready var residents_btn: Button = $UILayer/UIRoot/BottomBar/HBox/ResidentsBtn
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
@onready var loc_situation_lbl: Label = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/Body/InfoCol/SituationLbl
@onready var loc_desc_lbl: Label = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/Body/InfoCol/DescLbl
@onready var loc_actions_box: VBoxContainer = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/ActionsScroll/ActionsBox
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

# Kamera 1280×720
var overview_mode: bool = false
var _cam_target := Vector2(615.0, 320.0)
var _dragging := false
var _drag_start_mouse := Vector2.ZERO
var _drag_start_cam := Vector2.ZERO


func _ready() -> void:
	if not GameState.campaign_mode:
		GameState.start_new_campaign()
	GameState.begin_phase(&"hub")

	ambient_npcs.bind_traffic(traffic)
	vignettes.bind_traffic(traffic)
	debug_overlay.traffic_ref = traffic
	debug_overlay.npc_ref = ambient_npcs
	debug_overlay.set_enabled(bool(GameState.settings.get("debug_paths", false)))

	hover_tooltip.add_theme_stylebox_override("panel", ThemeBuilder.make_paper_form())
	toast_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_paper_form())
	ThemeBuilder.style_alert_button(event_card_btn)

	zoom_btn.pressed.connect(toggle_overview_zoom)
	residents_btn.pressed.connect(_open_residents_modal)
	committee_btn.pressed.connect(_open_committee_modal)
	upgrades_btn.pressed.connect(_open_upgrades_modal)
	save_btn.pressed.connect(_open_save_modal)
	event_card_btn.pressed.connect(_on_event_btn_pressed)
	end_day_btn.pressed.connect(_on_end_day_pressed)
	loc_close_btn.pressed.connect(func() -> void: loc_overlay.visible = false)
	modal_close_btn.pressed.connect(func() -> void: modal_overlay.visible = false)
	radio_next_btn.pressed.connect(_on_radio_next_pressed)
	radio_mute_btn.pressed.connect(_on_radio_mute_pressed)
	traffic.delivery_truck_arrived.connect(_on_delivery_truck_arrived)

	loc_overlay.visible = false
	modal_overlay.visible = false
	toast_panel.visible = false
	hover_tooltip.visible = false

	map_camera.position = _cam_target
	map_camera.make_current()
	_create_map_pins()
	_refresh()


func _process(delta: float) -> void:
	_pulse_time += delta
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_panel.visible = false

	# Płynne panoramowanie kamery klawiszami WASD / strzałkami
	if not loc_overlay.visible and not modal_overlay.visible and not overview_mode:
		var pan := Vector2.ZERO
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			pan.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			pan.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			pan.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			pan.y += 1.0
		if pan != Vector2.ZERO:
			_set_camera_target(_cam_target + pan.normalized() * 320.0 * delta)

	map_camera.position = map_camera.position.lerp(_cam_target, minf(1.0, delta * 10.0))

	# Przestrzenne Audio (pozycja słuchacza + Radio Unitra przy mieszkaniu Babci i lokacjach!)
	if AudioManager != null:
		if AudioManager.has_method("set_listener_position"):
			AudioManager.set_listener_position(map_camera.position)
		if AudioManager.has_method("get_radio_status"):
			var rstat: Dictionary = AudioManager.get_radio_status()
			_update_radio_widget(rstat)

	var pulse := 0.84 + 0.16 * sin(_pulse_time * 4.8)
	for loc_id in _pin_buttons:
		var btn: Button = _pin_buttons[loc_id]
		if btn.has_meta("important") and bool(btn.get_meta("important")):
			btn.modulate = Color(1.0, pulse, 0.78 + 0.22 * pulse)
		else:
			btn.modulate = Color.WHITE


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = mb.pressed and not overview_mode and not loc_overlay.visible and not modal_overlay.visible
			_drag_start_mouse = mb.position
			_drag_start_cam = _cam_target
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and not loc_overlay.visible and not modal_overlay.visible:
			if not overview_mode:
				set_overview_mode(true)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP and not loc_overlay.visible and not modal_overlay.visible:
			if overview_mode:
				set_overview_mode(false)
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		var delta_m := _drag_start_mouse - mm.position
		_set_camera_target(_drag_start_cam + delta_m)
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE:
			if loc_overlay.visible:
				loc_overlay.visible = false
				get_viewport().set_input_as_handled()
			elif modal_overlay.visible:
				modal_overlay.visible = false
				get_viewport().set_input_as_handled()
		elif kc == KEY_M and not loc_overlay.visible and not modal_overlay.visible:
			toggle_overview_zoom()
			get_viewport().set_input_as_handled()
		elif kc == KEY_F3:
			var next_val := not debug_overlay.enabled
			debug_overlay.set_enabled(next_val)
			GameState.set_debug_paths(next_val)
			_show_toast("Tryb debugowania ścieżek [F3]: %s" % ("WŁĄCZONY" if next_val else "WYŁĄCZONY"))
			get_viewport().set_input_as_handled()


func _set_camera_target(pos: Vector2) -> void:
	_cam_target = Vector2(clampf(pos.x, 320.0, 960.0), clampf(pos.y, 146.0, 610.0))


func focus_camera_on(world_pos: Vector2, force_zoom_in: bool = true) -> void:
	if force_zoom_in and overview_mode:
		set_overview_mode(false)
	_set_camera_target(world_pos)
	map_camera.position = _cam_target


func toggle_overview_zoom() -> void:
	set_overview_mode(not overview_mode)


func set_overview_mode(enabled: bool) -> void:
	overview_mode = enabled
	if overview_mode:
		map_camera.zoom = Vector2(0.5, 0.5)
		map_camera.limit_top = -120
		map_camera.limit_bottom = 840
		_cam_target = Vector2(640.0, 360.0)
		map_camera.position = _cam_target
		zoom_btn.text = "Zbliżenie 1:1"
	else:
		map_camera.zoom = Vector2(1.0, 1.0)
		map_camera.limit_top = -54
		map_camera.limit_bottom = 810
		_set_camera_target(_cam_target)
		zoom_btn.text = "Całe osiedle"
	if AudioManager != null:
		AudioManager.play_click()


func _update_radio_widget(rstat: Dictionary) -> void:
	var audible := bool(rstat.get("audible", false))
	var enabled := bool(rstat.get("enabled", true))
	var src_name := String(rstat.get("source_name", "Mieszkanie Babci"))
	var track_title := String(rstat.get("track_title", "Melancholia Jesieni"))
	var artist := String(rstat.get("artist", ""))
	if not enabled:
		radio_source_lbl.text = "RADIO UNITRA · WYCISZONE"
		radio_track_lbl.text = "Kliknij ♪ aby włączyć odbiór"
		radio_widget.modulate = Color(0.75, 0.75, 0.75, 0.85)
	elif audible:
		radio_source_lbl.text = "♪ RADIO UNITRA · %s" % src_name.to_upper()
		radio_track_lbl.text = ("%s — %s" % [artist, track_title]) if artist != "" else track_title
		radio_widget.modulate = Color.WHITE
	else:
		radio_source_lbl.text = "RADIO UNITRA · DALEKO OD ODBIORNIKA"
		radio_track_lbl.text = "Zbliż kamerę do Bloku nr 14 lub Warsztatu"
		radio_widget.modulate = Color(0.84, 0.84, 0.84, 0.86)


func _on_radio_next_pressed() -> void:
	if AudioManager != null and AudioManager.has_method("radio_next_track"):
		AudioManager.radio_next_track()
		var st: Dictionary = AudioManager.get_radio_status()
		_show_toast("Radio Unitra: %s" % String(st.get("track_title", "")))


func _on_radio_mute_pressed() -> void:
	if AudioManager != null and AudioManager.has_method("radio_toggle_enabled"):
		var en: bool = AudioManager.radio_toggle_enabled()
		radio_mute_btn.text = "♪" if en else "✕"


func _create_map_pins() -> void:
	for ch in world_pins.get_children():
		world_pins.remove_child(ch)
		ch.queue_free()
	_pin_buttons.clear()

	# 24 malutkie znaczniki ikonowe (18×14 px) — ZERO skrótów literowych!
	# Pełna nazwa lokacji zawsze pojawia się na dymku hover i w oknie lokacji.
	for loc in LOCATIONS:
		var btn := Button.new()
		btn.add_theme_font_size_override("font_size", 7)
		btn.text = "▪"
		var pos: Vector2 = loc["pos"]
		btn.position = pos - Vector2(9, 7)
		btn.custom_minimum_size = Vector2(18, 14)
		btn.size = Vector2(18, 14)
		btn.clip_text = true
		btn.pressed.connect(_open_location.bind(loc))
		btn.mouse_entered.connect(_on_pin_hover.bind(loc, btn))
		btn.mouse_exited.connect(_on_pin_unhover)
		world_pins.add_child(btn)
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
	btn.size = Vector2(18, 14)


func _on_pin_hover(loc: Dictionary, btn: Button) -> void:
	var lid: StringName = loc["id"]
	location_anims.set_hovered_pos(loc["pos"])
	hover_name_lbl.text = String(loc["name"]).to_upper()

	var details: PackedStringArray = [String(loc.get("zone", "Osiedle"))]
	var res_list := GameState.relationships.get_residents_at_location(lid)
	if not res_list.is_empty():
		var rnames: PackedStringArray = []
		for rp in res_list:
			rnames.append(String(rp["name"]))
		details.append("Mieszkańcy: %s" % ", ".join(rnames))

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
	hover_tooltip.size = hover_tooltip.get_combined_minimum_size()
	var screen_pt := get_viewport().get_canvas_transform() * (btn.position + Vector2(9, 0))
	var screen_pos := screen_pt + Vector2(-hover_tooltip.size.x * 0.5, -hover_tooltip.size.y - 10)
	screen_pos.x = clampf(screen_pos.x, 4.0, 636.0 - hover_tooltip.size.x)
	screen_pos.y = clampf(screen_pos.y, 28.0, 310.0 - hover_tooltip.size.y)
	hover_tooltip.position = screen_pos


func _on_pin_unhover() -> void:
	location_anims.set_hovered_pos(Vector2(-999, -999))
	hover_tooltip.visible = false


func _refresh() -> void:
	GameState.time_of_day.sync_with_cycle(&"hub", GameState.day_ap, GameState.day_ap_max)
	var period := GameState.time_of_day.current_period
	var weather := GameState.weather.current_weather
	var period_name := GameState.time_of_day.get_name_pl().to_upper()
	var clock_txt := GameState.time_of_day.get_clock_text()
	top_bar.set_phase_title("DZ.%d · %s · %s" % [GameState.campaign.day_number, clock_txt, period_name])
	top_bar.refresh()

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

	if _service_spawned_for_day != GameState.campaign.day_number:
		_service_spawned_for_day = GameState.campaign.day_number
		if GameState.campaign.day_number == 6 or GameState.suspicion >= 60.0:
			traffic.spawn_service_vehicle("nysa_mo", false, 18.0)
		elif GameState.campaign.day_number == 2:
			traffic.spawn_service_vehicle("smieciarka_mpo", true, 14.0)

	# Aktywne lokacje dla LocationAnimationController (kluczowane Vector2 pozycji na mapie 1280×720)
	var active_map: Dictionary = {}
	var has_ev := GameState.random_events.has_unresolved_event()
	var ev_loc: StringName = StringName(GameState.random_events.active_event.get("location_id", &"")) if has_ev else &""
	if has_ev and ev_loc != &"":
		active_map[_location_pos(ev_loc)] = &"event"
	for m in GameState.missions.today_missions:
		if GameState.missions.is_available(m.id):
			var kind := &"main" if m.is_main else &"optional"
			active_map[_location_pos(m.location_id)] = kind
	location_anims.set_state(active_map, lights_a)
	location_anims.set_active_radio_pos(Vector2(560, 198))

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

	day_header_lbl.text = "DZIEŃ %d/%d · ZIMA IDZIE · %d" % [day_disp, CampaignManager.CHAPTER_1_DAYS, GameState.CANON_YEAR]
	ap_progress_lbl.text = "Wykorzystane punkty akcji: %d/%d" % [spent, max_ap]
	ap_progress_lbl.add_theme_color_override("font_color", Color("9cd184") if spent >= GameState.MIN_ACTIONS_PER_DAY else Palette.AMBER_LAMP)
	main_mission_lbl.text = "Zadanie główne: %s" % main_st_txt
	main_mission_lbl.add_theme_color_override("font_color", main_col)
	event_status_lbl.text = "Wydarzenie dnia: %s" % GameState.random_events.get_status_text()
	event_status_lbl.add_theme_color_override("font_color", Color("f2a89b") if has_ev else Color("9cd184"))
	opt_missions_lbl.text = "Misje opcjonalne: %d/%d · Stan Tech.: %d%%" % [opt_prog.x, opt_prog.y, GameState.building_condition]

	event_card_btn.visible = has_ev
	if has_ev:
		event_card_btn.text = "! %s >>" % _location_name(ev_loc)

	ap_lbl.text = "WYKORZYSTANE PUNKTY AKCJI: %d/%d (min. %d)  ·  %s" % [
		spent, max_ap, GameState.MIN_ACTIONS_PER_DAY, GameState.campaign.get_day_script().get("title", "")
	]
	rival_lbl.text = "Blok nr 16: %d%% | Stan Tech.: %d%% | WASD/PPM kamera | [M] Mapa" % [
		GameState.relationships.rival_influence, GameState.building_condition
	]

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

	# Aktualizacja 24 dyskretnych pinów ikonowych (ZERO skrótów literowych!)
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
			btn.text = "▪"
			_apply_pin_style(btn, Color("222524c4"), Palette.UI_BORDER_LIGHT, Palette.CREAM)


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


func _location_pos(loc_id: StringName) -> Vector2:
	for loc in LOCATIONS:
		if loc["id"] == loc_id:
			return loc["pos"]
	return Vector2(-999, -999)


func _on_delivery_truck_arrived(kind: String) -> void:
	var truck_label := "ciężarówka Star 200" if kind == "star200" else ("dostawczy Żuk" if kind == "zuk" else "dostawcza Nysa 522")
	_show_toast("Pod Sklep mięsny podjechał %s! Sprawdź dostawę." % truck_label)


func _open_location(loc: Dictionary) -> void:
	if AudioManager != null:
		AudioManager.play_click()
	_selected_loc = loc
	hover_tooltip.visible = false
	location_anims.set_hovered_pos(Vector2(-999, -999))
	modal_overlay.visible = false
	loc_overlay.visible = true
	ThemeBuilder.animate_document_open(loc_panel)

	var lid: StringName = loc["id"]
	loc_title.text = "%s  (%s)" % [String(loc["name"]).to_upper(), String(loc.get("zone", ""))]
	loc_desc_lbl.text = String(loc["desc"])
	loc_portrait.texture = load(loc["portrait"]) as Texture2D

	# Obecni mieszkańcy i ich relacje
	var res_here := GameState.relationships.get_residents_at_location(lid)
	if not res_here.is_empty():
		var parts: PackedStringArray = []
		for rp in res_here:
			var rid: StringName = rp["id"]
			parts.append("%s (%d/100 – %s)" % [rp["name"], GameState.relationships.get_npc_affinity(rid), GameState.relationships.get_npc_relation_label(rid)])
		loc_npc_lbl.text = "Obecni mieszkańcy: " + ", ".join(parts)
		loc_portrait.texture = load(res_here[0]["portrait"]) as Texture2D
	else:
		loc_npc_lbl.text = "Obecni mieszkańcy: spokojny ruch osiedlowy"

	# Aktualna sytuacja lokacji
	loc_situation_lbl.text = _build_location_situation(lid)

	for ch in loc_actions_box.get_children():
		loc_actions_box.remove_child(ch)
		ch.queue_free()

	# 1. Prawdziwe misje w tej lokacji
	for m in GameState.missions.get_missions_at_location(lid):
		var status := GameState.missions.get_status(m.id)
		var main_prefix := "[MISJA GŁÓWNA] " if m.is_main else "[MISJA OPCJONALNA] "
		if status == &"available":
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
			var b_hint := (" · Stan Tech. %+d/%d" % [m.building_condition_reward, m.building_condition_penalty]) if m.building_condition_reward != 0 else ""
			btn.text = "► %s%s (%d AP)%s\n   Skład: %s%s — %s" % [main_prefix, m.title, m.action_cost, warn, crew_txt, b_hint, m.summary]
			ThemeBuilder.style_primary_action_button(btn)
			btn.disabled = GameState.day_ap < m.action_cost
			btn.pressed.connect(_start_mission.bind(m))
			loc_actions_box.add_child(btn)

			var forfeit_btn := Button.new()
			forfeit_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			forfeit_btn.add_theme_font_size_override("font_size", 7)
			forfeit_btn.text = "   [Odstąp / Zamknij jako NIEZAŁATWIONE (0 AP — konsekwencje dla Zaufania i Stanu Tech.)]"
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

	# 2. Wydarzenie fabularne dnia (3 realne decyzje z konsekwencjami!)
	if GameState.random_events.has_unresolved_event():
		var ev := GameState.random_events.active_event
		if StringName(ev.get("location_id", &"")) == lid:
			var ev_box := PanelContainer.new()
			ev_box.add_theme_stylebox_override("panel", ThemeBuilder.make_cork_panel())
			var ev_v := VBoxContainer.new()
			ev_v.add_theme_constant_override("separation", 3)
			ev_box.add_child(ev_v)

			var ev_hdr := Label.new()
			ev_hdr.add_theme_font_size_override("font_size", 8)
			ev_hdr.add_theme_color_override("font_color", Color("f2a89b"))
			ev_hdr.text = "! WYDARZENIE FABULARNE DNIA: %s" % ev.get("title", "")
			ev_v.add_child(ev_hdr)

			var ev_desc := Label.new()
			ev_desc.add_theme_font_size_override("font_size", 7)
			ev_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ev_desc.text = String(ev.get("description", ""))
			ev_v.add_child(ev_desc)

			var choices: Array = ev.get("choices", [])
			for idx in range(choices.size()):
				var ch_dict: Dictionary = choices[idx]
				var cbtn := Button.new()
				cbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
				cbtn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				cbtn.add_theme_font_size_override("font_size", 7)
				cbtn.text = "► %s" % ch_dict.get("label", "Wybierz")
				var ap_need := int(ch_dict.get("ap_cost", 1))
				if ap_need > 0 and GameState.day_ap < ap_need:
					cbtn.disabled = true
				elif not bool(ch_dict.get("is_dismiss", false)):
					ThemeBuilder.style_alert_button(cbtn)
				cbtn.pressed.connect(_resolve_event_choice_here.bind(idx))
				ev_v.add_child(cbtn)
			loc_actions_box.add_child(ev_box)

	# 3. Specjalne akcje Siedziby Komitetu – piwnicy LUB realne decyzje lokacyjne (ZERO pustych klik-nagród!)
	if lid == &"cellar_hq":
		var prep_btn := Button.new()
		prep_btn.add_theme_font_size_override("font_size", 8)
		prep_btn.text = "Stół w piwnicy (Przygotowania i przydział składu, AP rano: %d/%d)" % [GameState.morning_ap, GameState.morning_ap_max]
		prep_btn.pressed.connect(func() -> void: GameManager.go_to_morning_planning())
		loc_actions_box.add_child(prep_btn)

		var save_here_btn := Button.new()
		save_here_btn.add_theme_font_size_override("font_size", 8)
		save_here_btn.text = "Archiwum Komitetu — Zapisz stan kampanii (Teczki 1–3)"
		save_here_btn.pressed.connect(_open_save_modal)
		loc_actions_box.add_child(save_here_btn)

		var com_btn := Button.new()
		com_btn.add_theme_font_size_override("font_size", 8)
		com_btn.text = "Kartoteka Komitetu (5 członków, poziomy XP i statusy)"
		com_btn.pressed.connect(_open_committee_modal)
		loc_actions_box.add_child(com_btn)

		var up_btn := Button.new()
		up_btn.add_theme_font_size_override("font_size", 8)
		up_btn.text = "Rozwój osiedla (ulepszenia piwnicy, warsztatu i bloku)"
		up_btn.pressed.connect(_open_upgrades_modal)
		loc_actions_box.add_child(up_btn)
	else:
		var dec := GameState.random_events.get_location_decision(lid)
		if not dec.is_empty():
			if GameState.visited_side_actions.has(lid):
				var done_lbl := Label.new()
				done_lbl.add_theme_font_size_override("font_size", 7)
				done_lbl.add_theme_color_override("font_color", Palette.PATIENCE_HIGH)
				done_lbl.text = "✓ Dzisiejsza sprawa decyzyjna w tym miejscu została już rozstrzygnięta."
				loc_actions_box.add_child(done_lbl)
			else:
				var d_hdr := Label.new()
				d_hdr.add_theme_font_size_override("font_size", 7)
				d_hdr.add_theme_color_override("font_color", Palette.CREAM)
				d_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				d_hdr.text = "SPRAWA NA MIEJSCU: " + String(dec.get("prompt", ""))
				loc_actions_box.add_child(d_hdr)
				var d_choices: Array = dec.get("choices", [])
				for c_idx in range(d_choices.size()):
					var ch_d: Dictionary = d_choices[c_idx]
					var dbtn := Button.new()
					dbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
					dbtn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					dbtn.add_theme_font_size_override("font_size", 7)
					dbtn.text = "• %s" % ch_d.get("label", "")
					dbtn.disabled = GameState.day_ap < 1
					dbtn.pressed.connect(_do_location_decision.bind(lid, c_idx))
					loc_actions_box.add_child(dbtn)
		elif loc_actions_box.get_child_count() == 0:
			var calm := Label.new()
			calm.add_theme_font_size_override("font_size", 7)
			calm.add_theme_color_override("font_color", Color("b5b2a6"))
			calm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			calm.text = "Spokojny zakątek osiedla — obserwuj tutejsze życie mieszkańców i scenki z 1984 roku. Brak otwartych zadań."
			loc_actions_box.add_child(calm)


func _build_location_situation(lid: StringName) -> String:
	var bits: PackedStringArray = []
	if lid in [&"block_flats", &"cellar_hq", &"boiler_house"]:
		bits.append("Stan Techniczny Budynku: %d/100 (%s)" % [GameState.building_condition, GameState.get_building_condition_tier()])
	if lid == &"block_flats":
		bits.append("♪ W mieszkaniu Babci gra radio Unitra")
	elif lid in [&"cellar_hq", &"repair_point", &"milk_bar", &"grocery_shop"]:
		bits.append("♪ Odbiornik Radia Unitra na miejscu")
	if lid == &"rival_block":
		bits.append("Wpływy Bloku nr 16: %d/100 (%s)" % [GameState.relationships.rival_influence, GameState.relationships.get_rival_status_text()])
	if GameState.random_events.has_unresolved_event():
		var ev := GameState.random_events.active_event
		if StringName(ev.get("location_id", &"")) == lid:
			bits.append("PILNE: %s" % ev.get("title", ""))
	if bits.is_empty():
		bits.append("Pogoda: %s · Pora dnia: %s" % [GameState.weather.get_name_pl(), GameState.time_of_day.get_name_pl()])
	return "Aktualna sytuacja: " + " | ".join(bits)


func _start_mission(mission: MissionData) -> void:
	if not GameManager.launch_mission(mission):
		_show_toast("Nie można uruchomić misji (brak Punktów Akcji lub już rozliczona).")


func _forfeit_mission_here(mission: MissionData) -> void:
	if AudioManager != null:
		AudioManager.play_stamp()
	var res := GameState.forfeit_mission(mission)
	_show_toast(res.get("message", ""))
	loc_overlay.visible = false
	_refresh()


func _resolve_event_choice_here(choice_idx: int) -> void:
	if AudioManager != null:
		AudioManager.play_stamp()
	var res := GameState.resolve_random_event_choice(choice_idx)
	_show_toast(res.get("message", ""))
	if res.get("ok", false):
		loc_overlay.visible = false
	_refresh()


func _do_location_decision(loc_id: StringName, choice_idx: int) -> void:
	if AudioManager != null:
		AudioManager.play_click()
	var res := GameState.resolve_location_decision(loc_id, choice_idx)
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
			focus_camera_on(loc["pos"], true)
			_open_location(loc)
			return


## NOWY MODAL v0.4: Kartoteka 8 mieszkańców osiedla (historie, harmonogramy, relacje i skutki!).
func _open_residents_modal() -> void:
	if AudioManager != null:
		AudioManager.play_click()
	loc_overlay.visible = false
	modal_overlay.visible = true
	ThemeBuilder.animate_document_open(modal_panel)
	modal_title.text = "KARTOTEKA MIESZKAŃCÓW OSIEDLA (8 HISTORII I RELACJI · ROK 1984)"
	for ch in modal_content.get_children():
		modal_content.remove_child(ch)
		ch.queue_free()

	for rid in RelationshipSystem.RESIDENTS_CATALOG:
		var prof: Dictionary = RelationshipSystem.RESIDENTS_CATALOG[rid]
		var aff := GameState.relationships.get_npc_affinity(rid)
		var rel_lbl := GameState.relationships.get_npc_relation_label(rid)

		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", ThemeBuilder.make_metal_panel(Palette.UI_PANEL_LIGHT))
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		panel.add_child(hbox)

		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(36, 36)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture = load(prof["portrait"]) as Texture2D
		hbox.add_child(pic)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 1)
		hbox.add_child(col)

		var head := Label.new()
		head.add_theme_font_size_override("font_size", 8)
		head.add_theme_color_override("font_color", Palette.AMBER_LAMP)
		head.text = "%s (%s) · %s · Relacja: %d/100 (%s)" % [
			prof["name"], prof["age"], prof["home_label"], aff, rel_lbl.to_upper()
		]
		col.add_child(head)

		var body := Label.new()
		body.add_theme_font_size_override("font_size", 7)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.text = "%s\nHarmonogram: %s · Sprawa: %s\nPowiązania: %s" % [
			prof["character"], prof["schedule"], prof["problem"], prof["ties"]
		]
		col.add_child(body)

		var eff := Label.new()
		eff.add_theme_font_size_override("font_size", 7)
		eff.add_theme_color_override("font_color", Color("9cd184"))
		eff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		eff.text = "Skutek w rozgrywce: %s" % prof["effect_hint"]
		col.add_child(eff)

		modal_content.add_child(panel)


func _open_committee_modal() -> void:
	if AudioManager != null:
		AudioManager.play_click()
	loc_overlay.visible = false
	modal_overlay.visible = true
	ThemeBuilder.animate_document_open(modal_panel)
	modal_title.text = "KARTOTEKA KOMITETU (5 CZŁONKÓW · XP I STATUSY · ROK 1984)"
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
	if AudioManager != null:
		AudioManager.play_click()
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
	if AudioManager != null:
		AudioManager.play_click()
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
			btn.text = "Zapisz w: %s  [obecnie: %s, Stan Tech. %d%%, %s]" % [
				info["label"], meta.get("day_title", ""), int(meta.get("building", 52)), info.get("saved_at", "")
			]
		else:
			btn.text = "Zapisz w: %s  (pusta teczka)" % info["label"]
		btn.pressed.connect(func() -> void:
			AudioManager.play_stamp()
			var res := SaveSystem.save_to_slot(slot_id)
			_show_toast(res.get("message", ""))
			modal_overlay.visible = false
		)
		modal_content.add_child(btn)


func _show_toast(msg: String) -> void:
	if msg == "":
		return
	toast_lbl.text = msg
	toast_panel.visible = true
	_toast_timer = 4.2


## Pomocnicze do automatycznego testu weryfikacji braku skrótów w UI.
func get_all_pin_texts() -> Array[String]:
	var out: Array[String] = []
	for lid in _pin_buttons:
		var btn: Button = _pin_buttons[lid]
		out.append(btn.text)
	return out
