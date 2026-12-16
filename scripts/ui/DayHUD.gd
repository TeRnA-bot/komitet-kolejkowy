class_name DayHUD
extends CanvasLayer
## Taktyczny HUD fazy dziennej: górny pasek (czas, towar, Podejrzenia, zasoby, pauza),
## dolny panel z kartami jednostek i dziennikiem, podpowiedzi oraz ekrany pauzy/pomocy.

const UNIT_CARD_SCENE := preload("res://scenes/ui/UnitCard.tscn")

@onready var time_label: Label = $Root/TopBar/HBox/TimeLabel
@onready var stock_label: Label = $Root/TopBar/HBox/StockLabel
@onready var suspicion_bar: SegmentedBar = $Root/TopBar/HBox/SuspicionWrap/SuspicionBar
@onready var suspicion_label: Label = $Root/TopBar/HBox/SuspicionWrap/SuspicionLabel
@onready var resources_label: Label = $Root/TopBar/HBox/ResourcesLabel
@onready var help_btn: Button = $Root/TopBar/HBox/HelpBtn
@onready var pause_btn: Button = $Root/TopBar/HBox/PauseBtn

@onready var event_banner: PanelContainer = $Root/EventBanner
@onready var event_banner_label: Label = $Root/EventBanner/Label

@onready var target_banner: PanelContainer = $Root/TargetBanner
@onready var target_label: Label = $Root/TargetBanner/HBox/PromptLabel
@onready var cancel_target_btn: Button = $Root/TargetBanner/HBox/CancelBtn

@onready var hint_banner: PanelContainer = $Root/HintBanner
@onready var hint_label: Label = $Root/HintBanner/HBox/HintLabel
@onready var close_hint_btn: Button = $Root/HintBanner/HBox/CloseBtn

@onready var finish_banner_panel: PanelContainer = $Root/FinishBanner
@onready var finish_banner_label: Label = $Root/FinishBanner/Label

@onready var cards_box: HBoxContainer = $Root/BottomBar/HBox/CardsBox
@onready var event_log: EventLog = $Root/BottomBar/HBox/EventLog

@onready var pause_overlay: ColorRect = $Root/PauseOverlay
@onready var resume_btn: Button = $Root/PauseOverlay/Center/Panel/VBox/ResumeBtn
@onready var restart_btn: Button = $Root/PauseOverlay/Center/Panel/VBox/RestartBtn
@onready var pause_help_btn: Button = $Root/PauseOverlay/Center/Panel/VBox/HelpBtn
@onready var menu_btn: Button = $Root/PauseOverlay/Center/Panel/VBox/MenuBtn

@onready var help_overlay: ColorRect = $Root/HelpOverlay
@onready var close_help_btn: Button = $Root/HelpOverlay/Center/Panel/VBox/CloseBtn

var controller: DayPhaseController
var cards: Array[UnitCard] = []

var _hint_time := 0.0
var _paused_by_help := false

# Elementy Kolejki 2.0 (Etap A, Etap B, panel zapasów 5.1, baner osłony Babci, reakcja na zdarzenie i role 5.3)
var _stage_panel: PanelContainer = null
var _stage_title_lbl: Label = null
var _stage_desc_lbl: Label = null
var _stage_actions_box: HBoxContainer = null
var _stock_info_bar: PanelContainer = null
var _stock_info_lbl: Label = null
var _shield_banner: PanelContainer = null
var _shield_banner_lbl: Label = null
var _event_react_panel: PanelContainer = null
var _event_react_lbl: Label = null
var _event_react_btn: Button = null
var _tactics_bar: PanelContainer = null
var _talk_btn: Button = null
var _negotiate_btn: Button = null
var _counter_btn: Button = null
var _uncle_btn: Button = null
var _neighbor_btn: Button = null
var _stage_badge_lbl: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	help_btn.pressed.connect(_open_help)
	pause_btn.pressed.connect(_toggle_pause)
	cancel_target_btn.pressed.connect(_on_cancel_target)
	close_hint_btn.pressed.connect(_hide_hint)

	resume_btn.pressed.connect(_resume_game)
	restart_btn.pressed.connect(func() -> void: GameManager.restart_level())
	pause_help_btn.pressed.connect(_open_help)
	menu_btn.pressed.connect(func() -> void: GameManager.go_to_main_menu())
	close_help_btn.pressed.connect(_close_help)
	if GameState.campaign_mode:
		restart_btn.text = "Wróć na mapę osiedla"

	event_banner.visible = false
	target_banner.visible = false
	hint_banner.visible = false
	finish_banner_panel.visible = false
	pause_overlay.visible = false
	help_overlay.visible = false


func bind(ctrl: DayPhaseController) -> void:
	controller = ctrl
	controller.log_message.connect(event_log.add_entry)
	controller.hint_requested.connect(_show_hint)
	controller.targeting_changed.connect(_on_targeting_changed)
	controller.stage_changed.connect(_on_stage_changed)
	controller.level_ended.connect(_on_level_ended)

	for child in cards_box.get_children():
		child.queue_free()
	cards.clear()

	for i in range(controller.units.size()):
		var card := UNIT_CARD_SCENE.instantiate() as UnitCard
		cards_box.add_child(card)
		card.bind(controller, controller.units[i], i)
		cards.append(card)

	_build_queue_v2_ui()
	_rebuild_stage_panel()
	_refresh_all()


func _build_queue_v2_ui() -> void:
	var root := $Root
	if _stage_panel != null and is_instance_valid(_stage_panel):
		return
	# Kompaktowy panel Etapu A (Przed dostawą) / Etapu B (Dostawa) u góry planszy (nie zasłania kart jednostek!)
	_stage_panel = PanelContainer.new()
	_stage_panel.name = "QueueV2StagePanel"
	_stage_panel.position = Vector2(18, 28)
	_stage_panel.size = Vector2(604, 72)
	_stage_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_metal_panel(Color("222526e8")))
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 3)
	_stage_panel.add_child(sv)

	_stage_title_lbl = Label.new()
	_stage_title_lbl.add_theme_font_size_override("font_size", 8)
	_stage_title_lbl.add_theme_color_override("font_color", Palette.AMBER_LAMP)
	sv.add_child(_stage_title_lbl)

	_stage_desc_lbl = Label.new()
	_stage_desc_lbl.add_theme_font_size_override("font_size", 7)
	_stage_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(_stage_desc_lbl)

	_stage_actions_box = HBoxContainer.new()
	_stage_actions_box.add_theme_constant_override("separation", 6)
	sv.add_child(_stage_actions_box)
	root.add_child(_stage_panel)

	# Panel szczegółowych zapasów i szacunków (Etap 5.1) — widoczny w Etapie C pod górnym paskiem!
	_stock_info_bar = PanelContainer.new()
	_stock_info_bar.name = "StockEstimateBar"
	_stock_info_bar.position = Vector2(10, 26)
	_stock_info_bar.size = Vector2(620, 18)
	_stock_info_bar.add_theme_stylebox_override("panel", ThemeBuilder.make_metal_panel(Color("1a1e1fd8")))
	_stock_info_lbl = Label.new()
	_stock_info_lbl.add_theme_font_size_override("font_size", 7)
	_stock_info_lbl.add_theme_color_override("font_color", Palette.CREAM)
	_stock_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stock_info_bar.add_child(_stock_info_lbl)
	root.add_child(_stock_info_bar)

	# Baner aktywnej osłony Babci „A ja tu stałam!” (Etap 4)
	_shield_banner = PanelContainer.new()
	_shield_banner.name = "GrandmaShieldBanner"
	_shield_banner.visible = false
	_shield_banner.position = Vector2(120, 46)
	_shield_banner.size = Vector2(400, 18)
	_shield_banner.add_theme_stylebox_override("panel", ThemeBuilder.make_stamp_button(Color("243b24e8"), Palette.AMBER_LAMP))
	_shield_banner_lbl = Label.new()
	_shield_banner_lbl.add_theme_font_size_override("font_size", 7)
	_shield_banner_lbl.add_theme_color_override("font_color", Palette.AMBER_LAMP)
	_shield_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shield_banner.add_child(_shield_banner_lbl)
	root.add_child(_shield_banner)

	# Baner aktywnego wydarzenia kolejkowego z przyciskiem REAKCJI gracza (Etap 5.2)
	_event_react_panel = PanelContainer.new()
	_event_react_panel.name = "EventReactionPanel"
	_event_react_panel.visible = false
	_event_react_panel.position = Vector2(10, 66)
	_event_react_panel.size = Vector2(620, 24)
	_event_react_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_metal_panel(Color("3a231ce8")))
	var erh := HBoxContainer.new()
	erh.add_theme_constant_override("separation", 6)
	_event_react_panel.add_child(erh)
	_event_react_lbl = Label.new()
	_event_react_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_event_react_lbl.clip_text = true
	_event_react_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_event_react_lbl.add_theme_font_size_override("font_size", 7)
	_event_react_lbl.add_theme_color_override("font_color", Palette.CREAM)
	erh.add_child(_event_react_lbl)
	_event_react_btn = Button.new()
	_event_react_btn.add_theme_font_size_override("font_size", 6)
	_event_react_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.AMBER_LAMP))
	_event_react_btn.pressed.connect(func() -> void: controller.react_to_active_event())
	erh.add_child(_event_react_btn)
	root.add_child(_event_react_panel)

	# Pasek aktywnych interakcji i ról Komitetu (Etap 5.3) w Etapie C (Sprzedaż)
	_tactics_bar = PanelContainer.new()
	_tactics_bar.name = "QueueV2TacticsBar"
	_tactics_bar.position = Vector2(6, 224)
	_tactics_bar.size = Vector2(628, 22)
	_tactics_bar.add_theme_stylebox_override("panel", ThemeBuilder.make_metal_panel(Color("1e2122d8")))
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 4)
	_tactics_bar.add_child(th)

	_stage_badge_lbl = Label.new()
	_stage_badge_lbl.add_theme_font_size_override("font_size", 6)
	_stage_badge_lbl.add_theme_color_override("font_color", Palette.AMBER_LAMP)
	th.add_child(_stage_badge_lbl)

	_talk_btn = Button.new()
	_talk_btn.add_theme_font_size_override("font_size", 6)
	_talk_btn.text = "Rozmowa"
	_talk_btn.tooltip_text = "Zagadaj kolejkę żartem: +12 Cierpliwości dla wszystkich w szyku, ale +2.5s opóźnienia kasy."
	_talk_btn.pressed.connect(func() -> void: controller.talk_to_neighbors())
	th.add_child(_talk_btn)

	_negotiate_btn = Button.new()
	_negotiate_btn.add_theme_font_size_override("font_size", 6)
	_negotiate_btn.text = "Kierowniczka"
	_negotiate_btn.tooltip_text = "Kończy Przerwę techniczną lub dokłada towar spod lady (+2..+6 Podejrzeń; Babcia zniża ryzyko!)."
	_negotiate_btn.pressed.connect(func() -> void: controller.negotiate_manager())
	th.add_child(_negotiate_btn)

	_counter_btn = Button.new()
	_counter_btn.add_theme_font_size_override("font_size", 6)
	_counter_btn.text = "Kontra"
	_counter_btn.tooltip_text = "Odpycha Cwaniaka na 7s (-10 Cierpliwości wybranej jednostki, +5 Podejrzeń)."
	_counter_btn.pressed.connect(func() -> void: controller.counter_shove())
	th.add_child(_counter_btn)

	_uncle_btn = Button.new()
	_uncle_btn.add_theme_font_size_override("font_size", 6)
	_uncle_btn.text = "Wujek: Przerwa"
	_uncle_btn.tooltip_text = "Wujek rozmawia z kierowniczką: kończy i blokuje przerwy na 35s, kasa +20% (18s) i +12s do zamknięcia!"
	_uncle_btn.pressed.connect(func() -> void: controller.uncle_support_action())
	th.add_child(_uncle_btn)

	_neighbor_btn = Button.new()
	_neighbor_btn.add_theme_font_size_override("font_size", 6)
	_neighbor_btn.text = "Sąsiad: Podmiana"
	_neighbor_btn.tooltip_text = "Sąsiad ze stołkiem podmienia zmęczoną jednostkę ze świeżą z rezerwy BEZ utraty miejsca (+1 Stołek, lub +24 Cierpliwości)!"
	_neighbor_btn.pressed.connect(func() -> void: controller.neighbor_support_action())
	th.add_child(_neighbor_btn)

	root.add_child(_tactics_bar)


func _on_stage_changed(_stage: int) -> void:
	_rebuild_stage_panel()


func _rebuild_stage_panel() -> void:
	if controller == null or _stage_panel == null:
		return
	for ch in _stage_actions_box.get_children():
		_stage_actions_box.remove_child(ch)
		ch.queue_free()

	var dinfo: Dictionary = DayPhaseController.DIFFICULTY_INFO[controller.difficulty_tier]
	if controller.queue_stage == DayPhaseController.QueueStage.PRE_DELIVERY:
		_stage_panel.visible = true
		_tactics_bar.visible = false
		_stage_title_lbl.text = "ETAP A · PRZED DOSTAWĄ — %s (%s)" % [
			String(dinfo["name"]).to_upper(), controller.level.goods_name.to_upper()
		]
		_stage_desc_lbl.text = "%s Ustaw kolejność kartami na dole (Zamień / Rezerwa / Stołek), gdy gotowe — wpuść dostawę!" % String(dinfo["desc"])
		var go_btn := Button.new()
		go_btn.add_theme_font_size_override("font_size", 8)
		go_btn.text = "ROZPOCZNIJ PRZYJAZD DOSTAWY →"
		go_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
		go_btn.pressed.connect(func() -> void: controller.advance_to_delivery())
		_stage_actions_box.add_child(go_btn)
	elif controller.queue_stage == DayPhaseController.QueueStage.DELIVERY:
		_stage_panel.visible = true
		_tactics_bar.visible = false
		var tw: Dictionary = controller.current_delivery_twist
		_stage_title_lbl.text = "ETAP B · DOSTAWA — %s" % String(tw.get("headline", "Samochód dostawczy pod sklepem!"))
		_stage_desc_lbl.text = String(tw.get("detail", "Wybierz taktykę otwarcia przed ruszeniem sprzedaży:"))
		var opts := [
			"1. Negocjuj z kierowniczką (+3 towaru)",
			"2. Uspokój kolejkę żartem (+14 Cierpl.)",
			"3. Twardy szyk (+2 miejsca, +7 Podejrzeń)",
		]
		for i in range(opts.size()):
			var b := Button.new()
			b.add_theme_font_size_override("font_size", 7)
			b.text = opts[i]
			b.pressed.connect(func() -> void: controller.confirm_delivery_choice(i))
			_stage_actions_box.add_child(b)
	else:
		_stage_panel.visible = false
		_tactics_bar.visible = not controller.finished


func _process(delta: float) -> void:
	if controller == null:
		return
	if _hint_time > 0.0 and not get_tree().paused:
		_hint_time -= delta
		if _hint_time <= 0.0:
			hint_banner.visible = false
	_refresh_all()


func _unhandled_input(event: InputEvent) -> void:
	if controller == null or controller.finished:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if key == KEY_ESCAPE:
			if help_overlay.visible:
				_close_help()
				get_viewport().set_input_as_handled()
			elif pause_overlay.visible:
				_resume_game()
				get_viewport().set_input_as_handled()
			elif controller.target_mode == DayPhaseController.TargetMode.NONE:
				_toggle_pause()
				get_viewport().set_input_as_handled()
		elif key == KEY_P or key == KEY_SPACE:
			if not help_overlay.visible:
				_toggle_pause()
				get_viewport().set_input_as_handled()


func _refresh_all() -> void:
	# Czas do zamknięcia
	var secs := ceili(controller.time_left)
	var mins := secs / 60
	var rem := secs % 60
	time_label.text = "Czas %02d:%02d" % [mins, rem]
	if secs <= 20:
		time_label.add_theme_color_override("font_color", Palette.PATIENCE_LOW)
	else:
		time_label.add_theme_color_override("font_color", Palette.CREAM)

	# Towar
	var short_goods := controller.level.goods_short_name if controller.level != null else "Towar"
	stock_label.text = "%s: %d/%d" % [short_goods, controller.stock, controller.max_stock]
	if controller.stock <= 6:
		stock_label.add_theme_color_override("font_color", Palette.PATIENCE_LOW)
	else:
		stock_label.add_theme_color_override("font_color", Palette.NEON_YELLOW)

	# Podejrzenia
	var tier := GameState.get_suspicion_tier()
	suspicion_bar.ratio = GameState.suspicion / 100.0
	suspicion_bar.fill_color = SuspicionSystem.tier_color(tier)
	suspicion_label.text = "Podejrz. %d%% (%s)" % [roundi(GameState.suspicion), SuspicionSystem.tier_name(tier)]

	# Zasoby z fazy nocnej
	resources_label.text = "Term:%d  Listy:%d  Stoł:%d" % [GameState.thermoses, GameState.queue_lists, GameState.stools]
	resources_label.tooltip_text = "Zasoby z przygotowań:\n• Termosy (%d): +35 Cierpliwości\n• Listy społeczne (%d): umiejętność Kuzyna\n• Stołki (%d): trzymają miejsce po wycofaniu" \
			% [GameState.thermoses, GameState.queue_lists, GameState.stools]

	# Panel ilości towaru i prognozy (Sekcja 6.2 v1.0) — wyraźne rozróżnienie pewnych danych i szacunku!
	var selling := (controller.queue_stage == DayPhaseController.QueueStage.SELLING and not controller.finished)
	if _stock_info_bar != null:
		_stock_info_bar.visible = selling
		if selling:
			var est := controller.get_stock_estimate()
			var dep_s := ceili(float(est["est_depletion_sec"]))
			var dep_m := dep_s / 60
			var dep_r := dep_s % 60
			_stock_info_lbl.text = "%s: %d/%d PORCJI · Sprzedano: %d · Przed ladą: %d · Do zamk.: %02d:%02d · PROGNOZA (szac.): ~%02d:%02d" % [
				short_goods.to_upper(), int(est["current"]), int(est["max"]), int(est["issued"]),
				int(est["clients_before_counter"]), mins, rem, dep_m, dep_r
			]

	# Baner aktywnej osłony Babci „A ja tu stałam!” (Etap 4)
	if _shield_banner != null:
		var sh := controller.get_active_grandma_shield()
		_shield_banner.visible = bool(sh["active"]) and not controller.finished
		if _shield_banner.visible:
			var behind_txt := String(sh["behind_name"])
			if behind_txt != "":
				_shield_banner_lbl.text = "BABCIA: „A JA TU STAŁAM!” — OSŁONA %ds (chroni #%d oraz %s)" % [
					ceili(float(sh["time_left"])), int(sh["grandma_slot"]), behind_txt
				]
			else:
				_shield_banner_lbl.text = "BABCIA: „A JA TU STAŁAM!” — OSŁONA %ds (chroni Babcię #%d i slot za nią)" % [
					ceili(float(sh["time_left"])), int(sh["grandma_slot"])
				]

	# Aktywne wydarzenie z możliwością reakcji gracza (Etap 5.2)
	var ev_text := controller.day_events.get_status_text()
	var has_react := selling and controller.day_events.reaction_available and not controller.day_events.active_event_data.is_empty()
	if _event_react_panel != null:
		_event_react_panel.visible = has_react
		if has_react:
			var evd := controller.day_events.active_event_data
			_event_react_lbl.text = "! %s" % String(evd.get("title", ""))
			_event_react_lbl.tooltip_text = String(evd.get("desc", ""))
			_event_react_btn.text = String(evd.get("reaction_label", "Reaguj!"))
	event_banner.visible = ev_text != "" and not has_react and selling
	if event_banner.visible:
		event_banner_label.text = ev_text

	if _tactics_bar != null and _tactics_bar.visible:
		var dinfo: Dictionary = DayPhaseController.DIFFICULTY_INFO[controller.difficulty_tier]
		_stage_badge_lbl.text = "%s:" % String(dinfo["name"]).to_upper().replace("DOSTAWA ", "")
		_talk_btn.disabled = controller.talk_cooldown > 0.0
		_talk_btn.text = "Rozm.(%ds)" % ceili(controller.talk_cooldown) if controller.talk_cooldown > 0.0 else "Rozmowa (+12)"
		_negotiate_btn.disabled = controller.negotiate_cooldown > 0.0
		_negotiate_btn.text = "Neg.(%ds)" % ceili(controller.negotiate_cooldown) if controller.negotiate_cooldown > 0.0 else ("Skróć przerwę!" if controller.day_events.is_serving_paused() else "Kierowniczka")
		_counter_btn.disabled = controller.counter_shove_cooldown > 0.0
		_counter_btn.text = "Kontr.(%ds)" % ceili(controller.counter_shove_cooldown) if controller.counter_shove_cooldown > 0.0 else "Kontra"
		_uncle_btn.disabled = controller.uncle_cooldown > 0.0
		_uncle_btn.text = "Wujek(%ds)" % ceili(controller.uncle_cooldown) if controller.uncle_cooldown > 0.0 else "Wujek: Przerwa"
		_neighbor_btn.disabled = controller.neighbor_cooldown > 0.0
		_neighbor_btn.text = "Sąs.(%ds)" % ceili(controller.neighbor_cooldown) if controller.neighbor_cooldown > 0.0 else "Sąsiad: Podmiana"

	for card in cards:
		card.refresh()


func _on_targeting_changed(prompt: String) -> void:
	target_banner.visible = prompt != ""
	target_label.text = prompt


func _on_cancel_target() -> void:
	if controller != null:
		controller.cancel_targeting()


func _show_hint(text: String) -> void:
	hint_label.text = "Podpowiedź: " + text
	hint_banner.visible = true
	_hint_time = 9.0


func _hide_hint() -> void:
	hint_banner.visible = false
	_hint_time = 0.0


func _on_level_ended(_result: Dictionary) -> void:
	target_banner.visible = false
	event_banner.visible = false
	finish_banner_label.text = controller.finish_banner
	finish_banner_panel.visible = true


func _toggle_pause() -> void:
	if controller == null or controller.finished:
		return
	if get_tree().paused:
		_resume_game()
	else:
		get_tree().paused = true
		pause_overlay.visible = true
		pause_btn.text = "►"


func _resume_game() -> void:
	pause_overlay.visible = false
	help_overlay.visible = false
	_paused_by_help = false
	get_tree().paused = false
	pause_btn.text = "||"


func _open_help() -> void:
	_paused_by_help = not get_tree().paused
	get_tree().paused = true
	help_overlay.visible = true


func _close_help() -> void:
	help_overlay.visible = false
	if _paused_by_help and not pause_overlay.visible:
		get_tree().paused = false
	_paused_by_help = false
