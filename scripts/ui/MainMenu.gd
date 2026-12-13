class_name MainMenu
extends Control
## Ekran główny gry „Komitet Kolejkowy – Strategia Osiedlowa”.
## Tło pixel-art PRL, uruchomienie kampanii osiedlowej, szybka kolejka, opcje i wyjście.

@onready var new_game_btn: Button = $Center/Panel/VBox/NewGameBtn
@onready var continue_btn: Button = $Center/Panel/VBox/ContinueBtn
@onready var quick_queue_btn: Button = $Center/Panel/VBox/QuickQueueBtn
@onready var options_btn: Button = $Center/Panel/VBox/OptionsBtn
@onready var quit_btn: Button = $Center/Panel/VBox/QuitBtn

@onready var options_overlay: ColorRect = $OptionsOverlay
@onready var fullscreen_check: CheckBox = $OptionsOverlay/Center/Panel/VBox/FullscreenCheck
@onready var volume_slider: HSlider = $OptionsOverlay/Center/Panel/VBox/VolumeRow/VolumeSlider
@onready var volume_value: Label = $OptionsOverlay/Center/Panel/VBox/VolumeRow/VolumeValue
@onready var close_options_btn: Button = $OptionsOverlay/Center/Panel/VBox/CloseBtn


func _ready() -> void:
	ThemeBuilder.style_primary_action_button(new_game_btn)
	new_game_btn.pressed.connect(func() -> void: GameManager.new_game())
	continue_btn.pressed.connect(func() -> void: GameManager.continue_game())
	quick_queue_btn.pressed.connect(func() -> void: GameManager.start_quick_queue())
	options_btn.pressed.connect(_open_options)
	quit_btn.pressed.connect(func() -> void: GameManager.quit_game())

	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	volume_slider.value_changed.connect(_on_volume_changed)
	close_options_btn.pressed.connect(_close_options)

	var can_cont := GameManager.can_continue()
	continue_btn.disabled = not can_cont
	if not can_cont:
		continue_btn.tooltip_text = "Brak rozpoczętej kampanii."

	options_overlay.visible = false
	_sync_options_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE and options_overlay.visible:
			_close_options()
			get_viewport().set_input_as_handled()


func _sync_options_ui() -> void:
	fullscreen_check.set_pressed_no_signal(GameState.settings.get("fullscreen", false))
	var vol: float = GameState.settings.get("volume", 0.8)
	volume_slider.set_value_no_signal(vol * 100.0)
	volume_value.text = "%d%%" % roundi(vol * 100.0)


func _open_options() -> void:
	_sync_options_ui()
	options_overlay.visible = true


func _close_options() -> void:
	options_overlay.visible = false


func _on_fullscreen_toggled(pressed: bool) -> void:
	GameState.set_fullscreen(pressed)


func _on_volume_changed(val: float) -> void:
	volume_value.text = "%d%%" % roundi(val)
	GameState.set_volume(val / 100.0)
