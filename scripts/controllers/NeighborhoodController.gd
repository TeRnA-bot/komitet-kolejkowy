class_name NeighborhoodController
extends Node2D
## Główna scena gry v0.2 – Żyjąca Mapa Osiedla z wielkiej płyty.
## Integruje: 11 interaktywnych lokacji, animowanych mieszkańców (AmbientNPCSystem),
## ruch uliczny PRL z autobusami i Starem (TrafficSystem), 6 wariantów pogody (WeatherOverlay),
## 4 pory dnia i oświetlenie (CanvasModulate + LocationAnimationController),
## widoczne wydarzenia, panel 5 członków z XP/statusami oraz ręczny zapis w piwnicy.

const LOCATIONS := [
	{
		"id": &"block_flats",
		"name": "Blok 14",
		"pos": Vector2(142, 86),
		"npc": "Wujek z wąsem",
		"portrait": "res://assets/portraits/uncle.png",
		"desc": "Nasz blok z wielkiej płyty. Klatki schodowe, maszynownia windy i mieszkania sąsiadów.",
		"side_label": "Obchód klatki (+3 Zaufania)",
	},
	{
		"id": &"cellar_hq",
		"name": "Piwnica (Baza)",
		"pos": Vector2(150, 148),
		"npc": "Sąsiad ze stołkiem",
		"portrait": "res://assets/portraits/neighbor.png",
		"desc": "Siedziba Komitetu Osiedlowego. Powielacz, termosy, stołki, archiwum zapisów i plany rozwoju.",
		"side_label": "",
	},
	{
		"id": &"courtyard",
		"name": "Podwórko / Trzepak",
		"pos": Vector2(318, 66),
		"npc": "Babcia z siatką",
		"portrait": "res://assets/portraits/grandma.png",
		"desc": "Centrum życia towarzyskiego między blokami. Tu rodzą się plotki i gasną sąsiedzkie spory.",
		"side_label": "Spotkanie przy ławce (+3 Zaufania)",
	},
	{
		"id": &"playground",
		"name": "Plac zabaw",
		"pos": Vector2(398, 92),
		"npc": "Dzieciak z trzepaka",
		"portrait": "res://assets/portraits/kid.png",
		"desc": "Piaskownica i wkopane opony. Dzieciak zbiera tu informacje z całego podwórka.",
		"side_label": "Turniej w kapsle (+6 Zaufania, +10 XP Dzieciak)",
	},
	{
		"id": &"grocery_shop",
		"name": "Sklep spożywczy",
		"pos": Vector2(464, 118),
		"npc": "Kierowniczka sklepu",
		"portrait": "res://assets/portraits/manager.png",
		"desc": "Lewa część pawilonu handlowego. Rzucają tu mąkę, kawę, cukier i papier toaletowy.",
		"side_label": "Zagadaj kierowniczkę (+1 Mąka i kawa)",
	},
	{
		"id": &"butcher_shop",
		"name": "Sklep mięsny",
		"pos": Vector2(544, 144),
		"npc": "Kierowniczka sklepu",
		"portrait": "res://assets/portraits/manager.png",
		"desc": "Prawa część pawilonu. Szynka przed 1 Maja i świętami – tu toczą się bitwy kolejkowe.",
		"side_label": "Porozmawiaj z kierowniczką (-4 Podejrzeń)",
	},
	{
		"id": &"kiosk",
		"name": "Kiosk Ruchu",
		"pos": Vector2(400, 178),
		"npc": "Babcia z siatką",
		"portrait": "res://assets/portraits/grandma.png",
		"desc": "Gazety, bilety, sznurowadła i najlepsza osiedlowa giełda informacji.",
		"side_label": "Uspokój plotki w kiosku (-8 Podejrzeń, +4 Zaufania)",
	},
	{
		"id": &"garages",
		"name": "Garaże",
		"pos": Vector2(166, 224),
		"npc": "Kuzyn-kombinator",
		"portrait": "res://assets/portraits/cousin.png",
		"desc": "Blaszaki i murowane boksy. Zawsze znajdzie się bezpiecznik, pasek klinowy albo znajomy mechanik.",
		"side_label": "Poszukaj zapasowych części (+2 Części)",
	},
	{
		"id": &"repair_point",
		"name": "Punkt napraw",
		"pos": Vector2(72, 254),
		"npc": "Wujek z wąsem",
		"portrait": "res://assets/portraits/uncle.png",
		"desc": "Warsztat i szopa z narzędziami. Stąd bierzemy materiały do remontów i napraw w bloku.",
		"side_label": "Zbierz materiały remontowe (+2 Materiały)",
	},
	{
		"id": &"bus_stop",
		"name": "Przystanek",
		"pos": Vector2(326, 252),
		"npc": "Sąsiad ze stołkiem",
		"portrait": "res://assets/portraits/neighbor.png",
		"desc": "Zatrzymują się tu autobusy Jelcz. Czasem kierowca PKS podrzuci paczkę ze wsi.",
		"side_label": "Odbierz paczkę z PKS (+1 Mąka, +2 Podejrzeń)",
	},
	{
		"id": &"rival_block",
		"name": "Blok 16 (Rywal)",
		"pos": Vector2(562, 248),
		"npc": "Rywal z sąsiedniego bloku",
		"portrait": "res://assets/portraits/rival.png",
		"desc": "Teren Konkurencyjnego Komitetu z Bloku 16 oraz przejście do kolejnych części dzielnicy.",
		"side_label": "Pokaż siłę naszego Komitetu (Rywal -6, +3 Podejrzeń)",
	},
]

# Warstwy żyjącego świata
@onready var world_modulate: CanvasModulate = $WorldModulate
@onready var ambient_npcs: AmbientNPCSystem = $MapWorld/AmbientNPCs
@onready var traffic: TrafficSystem = $MapWorld/Traffic
@onready var location_anims: LocationAnimationController = $EffectsLayer/EffectsRoot/LocationAnims
@onready var weather_overlay: WeatherOverlay = $EffectsLayer/EffectsRoot/WeatherOverlay

# Warstwa interfejsu PRL
@onready var top_bar: TopStatusBar = $UILayer/UIRoot/TopStatusBar
@onready var pins_layer: Control = $UILayer/UIRoot/PinsLayer
@onready var event_card: PanelContainer = $UILayer/UIRoot/EventCard
@onready var event_card_title: Label = $UILayer/UIRoot/EventCard/VBox/TitleLbl
@onready var event_card_btn: Button = $UILayer/UIRoot/EventCard/VBox/GoEventBtn

@onready var ap_lbl: Label = $UILayer/UIRoot/BottomBar/HBox/StatsCol/ApLbl
@onready var rival_lbl: Label = $UILayer/UIRoot/BottomBar/HBox/StatsCol/RivalLbl
@onready var committee_btn: Button = $UILayer/UIRoot/BottomBar/HBox/CommitteeBtn
@onready var upgrades_btn: Button = $UILayer/UIRoot/BottomBar/HBox/UpgradesBtn
@onready var save_btn: Button = $UILayer/UIRoot/BottomBar/HBox/SaveBtn
@onready var end_day_btn: Button = $UILayer/UIRoot/BottomBar/HBox/EndDayBtn
@onready var toast_panel: PanelContainer = $UILayer/UIRoot/ToastPanel
@onready var toast_lbl: Label = $UILayer/UIRoot/ToastPanel/Label

@onready var loc_overlay: ColorRect = $UILayer/UIRoot/LocationOverlay
@onready var loc_title: Label = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/Header/Title
@onready var loc_portrait: TextureRect = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/Body/Portrait
@onready var loc_npc_lbl: Label = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/Body/InfoCol/NpcLbl
@onready var loc_desc_lbl: Label = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/Body/InfoCol/DescLbl
@onready var loc_actions_box: VBoxContainer = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/ActionsBox
@onready var loc_close_btn: Button = $UILayer/UIRoot/LocationOverlay/Center/Panel/VBox/Header/CloseBtn

@onready var modal_overlay: ColorRect = $UILayer/UIRoot/ModalOverlay
@onready var modal_title: Label = $UILayer/UIRoot/ModalOverlay/Center/Panel/VBox/Header/Title
@onready var modal_content: VBoxContainer = $UILayer/UIRoot/ModalOverlay/Center/Panel/VBox/Scroll/Content
@onready var modal_close_btn: Button = $UILayer/UIRoot/ModalOverlay/Center/Panel/VBox/Header/CloseBtn

var _pin_buttons: Dictionary = {}
var _selected_loc: Dictionary = {}
var _toast_timer := 0.0
var _pulse_time := 0.0


func _ready() -> void:
	if not GameState.campaign_mode:
		GameState.start_new_campaign()
	GameState.begin_phase(&"hub")

	ThemeBuilder.style_primary_action_button(end_day_btn)
	ThemeBuilder.style_alert_button(event_card_btn)
	committee_btn.pressed.connect(_open_committee_modal)
	upgrades_btn.pressed.connect(_open_upgrades_modal)
	save_btn.pressed.connect(_open_save_modal)
	event_card_btn.pressed.connect(_on_event_btn_pressed)
	end_day_btn.pressed.connect(func() -> void: GameManager.go_to_evening_summary())
	loc_close_btn.pressed.connect(func() -> void: loc_overlay.visible = false)
	modal_close_btn.pressed.connect(func() -> void: modal_overlay.visible = false)
	traffic.delivery_truck_arrived.connect(_on_delivery_truck_arrived)

	loc_overlay.visible = false
	modal_overlay.visible = false
	toast_panel.visible = false

	_create_map_pins()
	_refresh()


func _process(delta: float) -> void:
	_pulse_time += delta
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_panel.visible = false
	var pulse := 0.88 + 0.12 * sin(_pulse_time * 4.5)
	for loc_id in _pin_buttons:
		var btn: Button = _pin_buttons[loc_id]
		if btn.has_meta("has_mission") and btn.get_meta("has_mission"):
			btn.modulate = Color(1.0, pulse, 0.78 + 0.22 * pulse)
		else:
			btn.modulate = Color.WHITE


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			if loc_overlay.visible:
				loc_overlay.visible = false
				get_viewport().set_input_as_handled()
			elif modal_overlay.visible:
				modal_overlay.visible = false
				get_viewport().set_input_as_handled()


func _create_map_pins() -> void:
	for ch in pins_layer.get_children():
		pins_layer.remove_child(ch)
		ch.queue_free()
	_pin_buttons.clear()

	for loc in LOCATIONS:
		var btn := Button.new()
		btn.add_theme_font_size_override("font_size", 7)
		btn.text = loc["name"]
		var pos: Vector2 = loc["pos"]
		btn.position = pos - Vector2(40, 10)
		btn.custom_minimum_size = Vector2(78, 18)
		btn.pressed.connect(_open_location.bind(loc))
		pins_layer.add_child(btn)
		_pin_buttons[loc["id"]] = btn


func _refresh() -> void:
	GameState.time_of_day.sync_with_cycle(&"hub", GameState.day_ap, GameState.day_ap_max)
	var period_name := GameState.time_of_day.get_name_pl().to_upper()
	var clock_txt := GameState.time_of_day.get_clock_text()
	top_bar.set_phase_title("DZ.%d · %s · %s" % [GameState.campaign.day_number, clock_txt, period_name])
	top_bar.refresh()

	# Oświetlenie pory dnia (CanvasModulate) + pogoda + żyjące warstwy!
	var w_tint: Color = GameState.weather.get_info().get("tint", Color.WHITE)
	world_modulate.color = GameState.time_of_day.get_modulate(w_tint)
	weather_overlay.set_weather(GameState.weather.current_weather)

	var has_delivery := GameState.missions.has_active_delivery_at(&"butcher_shop") or GameState.missions.has_active_delivery_at(&"grocery_shop")
	ambient_npcs.set_environment_state(GameState.time_of_day.get_npc_activity(), has_delivery)
	traffic.set_delivery_active(has_delivery)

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
	location_anims.set_state(active_map, GameState.time_of_day.get_lights_alpha())

	# Panel bieżącego wydarzenia na mapie (lewy górny róg mapy)
	event_card.visible = has_ev
	if has_ev:
		var ev := GameState.random_events.active_event
		event_card_title.text = "%s %s" % [GameState.random_events.get_event_badge_text(), ev.get("title", "")]
		event_card_btn.text = "Przejdź do: %s >>" % _location_name(ev_loc)

	var done := GameState.missions.count_completed_today()
	var total := GameState.missions.today_missions.size()
	ap_lbl.text = "AKCJE DNIA: %d / %d  ·  Misje: %d/%d  ·  %s" % [
		GameState.day_ap, GameState.day_ap_max, done, total, GameState.campaign.get_day_script().get("title", "")
	]
	rival_lbl.text = "Blok 16 (Rywal): %d%% — %s  |  Pogoda: %s" % [
		GameState.relationships.rival_influence, GameState.relationships.get_rival_status_text(),
		GameState.weather.get_name_pl()
	]

	# Brutalistyczne tabliczki lokacji na mapie
	for loc in LOCATIONS:
		var lid: StringName = loc["id"]
		var btn: Button = _pin_buttons.get(lid)
		if btn == null:
			continue
		var loc_missions := GameState.missions.get_missions_at_location(lid)
		var active_mission := false
		var completed_mission := false
		for m in loc_missions:
			if GameState.missions.is_available(m.id):
				active_mission = true
			else:
				completed_mission = true

		btn.set_meta("has_mission", active_mission)
		if active_mission:
			btn.text = "! %s" % loc["name"]
			btn.add_theme_color_override("font_color", Palette.AMBER_LAMP)
			btn.add_theme_stylebox_override("normal", ThemeBuilder.make_panel(Color("3b3322"), Palette.AMBER_LAMP))
		elif lid == ev_loc:
			btn.text = "★ %s" % loc["name"]
			btn.add_theme_color_override("font_color", Color("f2a89b"))
			btn.add_theme_stylebox_override("normal", ThemeBuilder.make_panel(Color("45221e"), Palette.PRL_RED))
		elif completed_mission:
			btn.text = "✓ %s" % loc["name"]
			btn.add_theme_color_override("font_color", Color("9cd184"))
			btn.add_theme_stylebox_override("normal", ThemeBuilder.make_panel(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
		else:
			btn.text = loc["name"]
			btn.add_theme_color_override("font_color", Palette.CREAM)
			btn.add_theme_stylebox_override("normal", ThemeBuilder.make_panel(Color("262927dd"), Palette.UI_BORDER_LIGHT))


func _location_name(loc_id: StringName) -> String:
	for loc in LOCATIONS:
		if loc["id"] == loc_id:
			return String(loc["name"])
	return String(loc_id)


func _on_delivery_truck_arrived() -> void:
	_show_toast("Pod pawilon podjechała ciężarówka dostawcza Star 200! Sprawdź dostawę w sklepie.")


func _open_location(loc: Dictionary) -> void:
	if AudioManager != null:
		AudioManager.play_click()
	_selected_loc = loc
	modal_overlay.visible = false
	loc_overlay.visible = true
	loc_title.text = "LOKACJA: %s" % loc["name"].to_upper()
	loc_npc_lbl.text = "Na miejscu: %s" % loc["npc"]
	loc_desc_lbl.text = loc["desc"]
	loc_portrait.texture = load(loc["portrait"]) as Texture2D

	for ch in loc_actions_box.get_children():
		loc_actions_box.remove_child(ch)
		ch.queue_free()

	var lid: StringName = loc["id"]

	# 1. Misje w tej lokacji
	for m in GameState.missions.get_missions_at_location(lid):
		var status := GameState.missions.get_status(m.id)
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 8)
		if status == &"available":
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
			btn.text = "► MISJA: %s (%d AP)%s\n   Skład: %s — %s" % [m.title, m.action_cost, warn, crew_txt, m.summary]
			ThemeBuilder.style_primary_action_button(btn)
			btn.disabled = GameState.day_ap < m.action_cost
			btn.pressed.connect(_start_mission.bind(m))
		else:
			var tag := "UKOŃCZONO ✓" if status == &"done_success" else "NIEPOWODZENIE ✗"
			btn.text = "   %s (%s)" % [m.title, tag]
			btn.disabled = true
		loc_actions_box.add_child(btn)

	# 2. Aktywne wydarzenie w tej lokacji
	if GameState.random_events.has_unresolved_event():
		var ev := GameState.random_events.active_event
		if StringName(ev.get("location_id", &"")) == lid:
			var ev_btn := Button.new()
			ev_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			ev_btn.add_theme_font_size_override("font_size", 8)
			ThemeBuilder.style_alert_button(ev_btn)
			ev_btn.text = "! WYDARZENIE (1 AP): %s\n   %s" % [ev.get("title", ""), ev.get("resolve_label", "")]
			ev_btn.disabled = GameState.day_ap < 1
			ev_btn.pressed.connect(_resolve_event_here)
			loc_actions_box.add_child(ev_btn)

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
				side_btn.text = "✓ Dzisiejsza akcja lokalna już wykonana"
				side_btn.disabled = true
			else:
				side_btn.text = "• Akcja na miejscu (1 AP): %s" % side_lbl
				side_btn.disabled = GameState.day_ap < 1
				side_btn.pressed.connect(_do_side_action.bind(lid))
			loc_actions_box.add_child(side_btn)


func _start_mission(mission: MissionData) -> void:
	if not GameManager.launch_mission(mission):
		_show_toast("Nie można uruchomić misji (brak Punktów Dnia lub już ukończona).")


func _resolve_event_here() -> void:
	if AudioManager != null:
		AudioManager.play_stamp()
	var res := GameState.resolve_random_event()
	_show_toast(res.get("message", ""))
	if res.get("ok", false):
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
		head.text = ("%s (ZATWIERDZONE ✓)" % u.title) if owned else u.title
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
	_toast_timer = 5.0
