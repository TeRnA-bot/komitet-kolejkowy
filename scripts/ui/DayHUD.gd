class_name DayHUD
extends CanvasLayer
## Taktyczny HUD fazy dziennej: górny pasek (czas, towar, Podejrzenia, zasoby, pauza),
## dolny panel z kartami jednostek i dziennikiem, podpowiedzi oraz ekrany pauzy/pomocy.

const UNIT_CARD_SCENE := preload("res://scenes/ui/UnitCard.tscn")

@onready var time_label: Label = $Root/TopBar/HBox/TimeLabel
@onready var stock_label: Label = $Root/TopBar/HBox/StockLabel
@onready var suspicion_bar: ProgressBar = $Root/TopBar/HBox/SuspicionWrap/SuspicionBar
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

var _suspicion_fill: StyleBoxFlat
var _hint_time := 0.0
var _paused_by_help := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_suspicion_fill = ThemeBuilder.make_flat(Palette.PATIENCE_HIGH)
	suspicion_bar.add_theme_stylebox_override("fill", _suspicion_fill)

	help_btn.pressed.connect(_open_help)
	pause_btn.pressed.connect(_toggle_pause)
	cancel_target_btn.pressed.connect(_on_cancel_target)
	close_hint_btn.pressed.connect(_hide_hint)

	resume_btn.pressed.connect(_resume_game)
	restart_btn.pressed.connect(func() -> void: GameManager.restart_level())
	pause_help_btn.pressed.connect(_open_help)
	menu_btn.pressed.connect(func() -> void: GameManager.go_to_main_menu())
	close_help_btn.pressed.connect(_close_help)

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
	controller.level_ended.connect(_on_level_ended)

	for child in cards_box.get_children():
		child.queue_free()
	cards.clear()

	for i in range(controller.units.size()):
		var card := UNIT_CARD_SCENE.instantiate() as UnitCard
		cards_box.add_child(card)
		card.bind(controller, controller.units[i], i)
		cards.append(card)

	_refresh_all()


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
	suspicion_bar.value = GameState.suspicion
	_suspicion_fill.bg_color = SuspicionSystem.tier_color(tier)
	suspicion_label.text = "Podejrz. %d%% (%s)" % [roundi(GameState.suspicion), SuspicionSystem.tier_name(tier)]

	# Zasoby z fazy nocnej
	resources_label.text = "Term:%d  Listy:%d  Stoł:%d" % [GameState.thermoses, GameState.queue_lists, GameState.stools]
	resources_label.tooltip_text = "Zasoby z przygotowań:\n• Termosy (%d): +35 Cierpliwości\n• Listy społeczne (%d): umiejętność Kuzyna\n• Stołki (%d): trzymają miejsce po wycofaniu" \
			% [GameState.thermoses, GameState.queue_lists, GameState.stools]

	# Wydarzenia (przerwa techniczna / mżawka)
	var ev_text := controller.day_events.get_status_text()
	event_banner.visible = ev_text != "" and not controller.finished
	if event_banner.visible:
		event_banner_label.text = ev_text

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
