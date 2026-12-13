class_name NeighborhoodController
extends Control
## Główna scena gry – Interaktywna Mapa Osiedla z wielkiej płyty (Faza DZIEŃ).
## Łączy wszystkie 11 lokacji osiedla, uruchamianie misji, wydarzenia losowe,
## panel 5 członków Komitetu oraz panel rozwoju osiedla.

const LOCATIONS := [
	{
		"id": &"block_flats",
		"name": "Blok 14",
		"pos": Vector2(142, 86),
		"npc": "Wujek z wąsem",
		"portrait": "res://assets/portraits/uncle.png",
		"desc": "Nasz blok z wielkiej płyty. Klatki schodowe, maszynownia windy i sąsiedzi z problemami.",
		"side_label": "Obchód klatki (+3 Zaufania)",
	},
	{
		"id": &"cellar_hq",
		"name": "Piwnica (Baza)",
		"pos": Vector2(150, 148),
		"npc": "Sąsiad ze stołkiem",
		"portrait": "res://assets/portraits/neighbor.png",
		"desc": "Siedziba Komitetu Osiedlowego. Powielacz, termosy, stołki, zapasy i plany rozwoju osiedla.",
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
		"side_label": "Turniej w kapsle (+6 Zaufania)",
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
		"desc": "Prawa część pawilonu. Szynka na święta i przed 1 Maja – tu toczą się największe bitwy kolejkowe.",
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
		"desc": "Połączenie z resztą miasta i punkt zbiórki zmienników. Czasem kierowca PKS przywiezie paczkę.",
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

@onready var top_bar: TopStatusBar = $TopStatusBar
@onready var pins_layer: Control = $MapArea/PinsLayer
@onready var ap_lbl: Label = $BottomBar/HBox/StatsCol/ApLbl
@onready var rival_lbl: Label = $BottomBar/HBox/StatsCol/RivalLbl
@onready var committee_btn: Button = $BottomBar/HBox/CommitteeBtn
@onready var upgrades_btn: Button = $BottomBar/HBox/UpgradesBtn
@onready var event_btn: Button = $BottomBar/HBox/EventBtn
@onready var end_day_btn: Button = $BottomBar/HBox/EndDayBtn
@onready var toast_panel: PanelContainer = $ToastPanel
@onready var toast_lbl: Label = $ToastPanel/Label

@onready var loc_overlay: ColorRect = $LocationOverlay
@onready var loc_title: Label = $LocationOverlay/Center/Panel/VBox/Header/Title
@onready var loc_portrait: TextureRect = $LocationOverlay/Center/Panel/VBox/Body/Portrait
@onready var loc_npc_lbl: Label = $LocationOverlay/Center/Panel/VBox/Body/InfoCol/NpcLbl
@onready var loc_desc_lbl: Label = $LocationOverlay/Center/Panel/VBox/Body/InfoCol/DescLbl
@onready var loc_actions_box: VBoxContainer = $LocationOverlay/Center/Panel/VBox/ActionsBox
@onready var loc_close_btn: Button = $LocationOverlay/Center/Panel/VBox/Header/CloseBtn

@onready var modal_overlay: ColorRect = $ModalOverlay
@onready var modal_title: Label = $ModalOverlay/Center/Panel/VBox/Header/Title
@onready var modal_content: VBoxContainer = $ModalOverlay/Center/Panel/VBox/Scroll/Content
@onready var modal_close_btn: Button = $ModalOverlay/Center/Panel/VBox/Header/CloseBtn

var _pin_buttons: Dictionary = {}
var _selected_loc: Dictionary = {}
var _toast_timer := 0.0
var _pulse_time := 0.0


func _ready() -> void:
	if not GameState.campaign_mode:
		GameState.start_new_campaign()
	GameState.begin_phase(&"hub")

	ThemeBuilder.style_primary_action_button(end_day_btn)
	committee_btn.pressed.connect(_open_committee_modal)
	upgrades_btn.pressed.connect(_open_upgrades_modal)
	event_btn.pressed.connect(_on_event_btn_pressed)
	end_day_btn.pressed.connect(func() -> void: GameManager.go_to_evening_summary())
	loc_close_btn.pressed.connect(func() -> void: loc_overlay.visible = false)
	modal_close_btn.pressed.connect(func() -> void: modal_overlay.visible = false)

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
	# Subtelne pulsowanie znaczników z aktywną misją
	var pulse := 0.85 + 0.15 * sin(_pulse_time * 5.0)
	for loc_id in _pin_buttons:
		var btn: Button = _pin_buttons[loc_id]
		if btn.has_meta("has_mission") and btn.get_meta("has_mission"):
			btn.modulate = Color(1.0, pulse, 0.72 + 0.28 * pulse)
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
	top_bar.set_phase_title("DZIEŃ %d · MAPA OSIEDLA" % GameState.campaign.day_number)
	top_bar.refresh()

	var done := GameState.missions.count_completed_today()
	var total := GameState.missions.today_missions.size()
	ap_lbl.text = "AKCJE DNIA: %d / %d  ·  Misje: %d/%d" % [GameState.day_ap, GameState.day_ap_max, done, total]
	rival_lbl.text = "Blok 16 (Rywal): %d%% — %s" % [
		GameState.relationships.rival_influence, GameState.relationships.get_rival_status_text()
	]

	var has_ev := GameState.random_events.has_unresolved_event()
	event_btn.visible = has_ev
	if has_ev:
		event_btn.text = "! Wydarzenie"
		event_btn.tooltip_text = GameState.random_events.active_event.get("title", "")

	# Aktualizacja etykiet na pinach mapy
	var ev_loc: StringName = GameState.random_events.active_event.get("location_id", &"") if has_ev else &""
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
			btn.add_theme_color_override("font_color", Palette.NEON_YELLOW)
			btn.add_theme_stylebox_override("normal", ThemeBuilder.make_panel(Color("3b311a"), Palette.NEON_YELLOW))
		elif lid == ev_loc:
			btn.text = "★ %s" % loc["name"]
			btn.add_theme_color_override("font_color", Color("ff8a75"))
			btn.add_theme_stylebox_override("normal", ThemeBuilder.make_panel(Color("3d1f24"), Color("ff7a66")))
		elif completed_mission:
			btn.text = "✓ %s" % loc["name"]
			btn.add_theme_color_override("font_color", Palette.PATIENCE_HIGH)
			btn.add_theme_stylebox_override("normal", ThemeBuilder.make_panel(Color("1c2e24"), Palette.PATIENCE_HIGH))
		else:
			btn.text = loc["name"]
			btn.add_theme_color_override("font_color", Palette.CREAM)
			btn.add_theme_stylebox_override("normal", ThemeBuilder.make_panel(Color("1d2433d9"), Palette.UI_BORDER_LIGHT))


func _open_location(loc: Dictionary) -> void:
	_selected_loc = loc
	modal_overlay.visible = false
	loc_overlay.visible = true
	loc_title.text = loc["name"].to_upper()
	loc_npc_lbl.text = "Na miejscu: %s" % loc["npc"]
	loc_desc_lbl.text = loc["desc"]
	loc_portrait.texture = load(loc["portrait"]) as Texture2D

	for ch in loc_actions_box.get_children():
		loc_actions_box.remove_child(ch)
		ch.queue_free()

	var lid: StringName = loc["id"]

	# 1. Misje dostępne w tej lokacji
	for m in GameState.missions.get_missions_at_location(lid):
		var status := GameState.missions.get_status(m.id)
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 8)
		if status == &"available":
			var assigned_names: PackedStringArray = []
			for mid in GameState.missions.get_assigned(m.id):
				var mem := GameState.get_member(mid)
				if mem != null:
					assigned_names.append(mem.short_name)
			btn.text = "► MISJA: %s (%d AP)\n   Skład: %s — %s" % [m.title, m.action_cost, ", ".join(assigned_names), m.summary]
			ThemeBuilder.style_primary_action_button(btn)
			btn.disabled = GameState.day_ap < m.action_cost
			if btn.disabled:
				btn.tooltip_text = "Brak Punktów Dnia (zakończ dzień i wróć jutro)."
			btn.pressed.connect(_start_mission.bind(m))
		else:
			var tag := "UKOŃCZONO ✓" if status == &"done_success" else "NIEPOWODZENIE ✗"
			btn.text = "   %s (%s)" % [m.title, tag]
			btn.disabled = true
		loc_actions_box.add_child(btn)

	# 2. Aktywne wydarzenie losowe w tej lokacji
	if GameState.random_events.has_unresolved_event():
		var ev := GameState.random_events.active_event
		if ev.get("location_id", &"") == lid:
			var ev_btn := Button.new()
			ev_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			ev_btn.add_theme_font_size_override("font_size", 8)
			ev_btn.text = "! WYDARZENIE (1 AP): %s\n   %s" % [ev.get("title", ""), ev.get("resolve_label", "")]
			ev_btn.disabled = GameState.day_ap < 1
			ev_btn.pressed.connect(_resolve_event_here)
			loc_actions_box.add_child(ev_btn)

	# 3. Specjalne akcje Piwnicy (bazy Komitetu)
	if lid == &"cellar_hq":
		var prep_btn := Button.new()
		prep_btn.add_theme_font_size_override("font_size", 8)
		prep_btn.text = "Wróć do stołu w piwnicy (Przygotowania rano: %d/%d AP)" % [GameState.morning_ap, GameState.morning_ap_max]
		prep_btn.pressed.connect(func() -> void: GameManager.go_to_morning_planning())
		loc_actions_box.add_child(prep_btn)

		var com_btn := Button.new()
		com_btn.add_theme_font_size_override("font_size", 8)
		com_btn.text = "Przegląd Komitetu (5 członków i relacje)"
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
			var done_side := GameState.visited_side_actions.has(lid)
			if done_side:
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
	var res := GameState.resolve_random_event()
	_show_toast(res.get("message", ""))
	if res.get("ok", false):
		loc_overlay.visible = false
	_refresh()


func _do_side_action(loc_id: StringName) -> void:
	var res := GameState.perform_location_side_action(loc_id)
	_show_toast(res.get("message", ""))
	if res.get("ok", false):
		loc_overlay.visible = false
	_refresh()


func _on_event_btn_pressed() -> void:
	if not GameState.random_events.has_unresolved_event():
		return
	var target_id: StringName = GameState.random_events.active_event.get("location_id", &"")
	for loc in LOCATIONS:
		if loc["id"] == target_id:
			_open_location(loc)
			return


func _open_committee_modal() -> void:
	loc_overlay.visible = false
	modal_overlay.visible = true
	modal_title.text = "KOMITET OSIEDLOWY (5 CZŁONKÓW)"
	for ch in modal_content.get_children():
		modal_content.remove_child(ch)
		ch.queue_free()

	for m in GameState.members:
		var panel := PanelContainer.new()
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

		var head := Label.new()
		head.add_theme_font_size_override("font_size", 9)
		head.add_theme_color_override("font_color", Palette.NEON_YELLOW)
		head.text = "%s — %s (Zaufanie: %d%%)" % [m.display_name, m.role, GameState.relationships.get_member_trust(m.id)]
		col.add_child(head)

		var stats := Label.new()
		stats.add_theme_font_size_override("font_size", 7)
		stats.add_theme_color_override("font_color", Palette.NEON_TURQUOISE)
		stats.text = "Kontakty:%d · Logistyka:%d · Zwiad:%d · Naprawa:%d · Wsparcie:%d | Umiejętności: %s" % [
			m.stat_social, m.stat_logistics, m.stat_scout, m.stat_repair, m.stat_support, ", ".join(m.skills)
		]
		stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(stats)

		var desc := Label.new()
		desc.add_theme_font_size_override("font_size", 7)
		desc.text = m.bio
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(desc)

		modal_content.add_child(panel)


func _open_upgrades_modal() -> void:
	loc_overlay.visible = false
	modal_overlay.visible = true
	modal_title.text = "ROZWÓJ OSIEDLA I SIEDZIBY KOMITETU"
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
		head.add_theme_color_override("font_color", Palette.PATIENCE_HIGH if owned else Palette.NEON_YELLOW)
		head.text = ("%s (ZREALIZOWANO ✓)" % u.title) if owned else u.title
		col.add_child(head)

		var eff := Label.new()
		eff.add_theme_font_size_override("font_size", 8)
		eff.text = "%s\n%s" % [u.effect_summary, u.description]
		eff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(eff)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96, 26)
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
				var res := GameState.buy_upgrade(u)
				_show_toast(res.get("message", ""))
				_open_upgrades_modal()
				_refresh()
			)
		hbox.add_child(btn)
		modal_content.add_child(panel)


func _show_toast(msg: String) -> void:
	if msg == "":
		return
	toast_lbl.text = msg
	toast_panel.visible = true
	_toast_timer = 5.0
