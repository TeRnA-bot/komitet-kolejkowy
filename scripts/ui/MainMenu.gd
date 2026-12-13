class_name MainMenu
extends Control
## Menu główne v0.2 stylizowane na tablicę informacyjną administracji osiedla PRL.
## Obsługuje: Nowa gra, Kontynuuj, Wczytaj grę (3 sloty + autosave), Opcje (muzyka + SFX) i Wyjście.

@onready var stamp_panel: PanelContainer = $Center/Panel/VBox/StampRow/StampPanel
@onready var new_game_btn: Button = $Center/Panel/VBox/NewGameBtn
@onready var continue_btn: Button = $Center/Panel/VBox/ContinueBtn
@onready var load_game_btn: Button = $Center/Panel/VBox/LoadGameBtn
@onready var quick_queue_btn: Button = $Center/Panel/VBox/QuickQueueBtn
@onready var options_btn: Button = $Center/Panel/VBox/OptionsBtn
@onready var quit_btn: Button = $Center/Panel/VBox/QuitBtn

@onready var load_overlay: ColorRect = $LoadOverlay
@onready var load_slots_box: VBoxContainer = $LoadOverlay/Center/Panel/VBox/SlotsBox
@onready var load_status_lbl: Label = $LoadOverlay/Center/Panel/VBox/StatusLbl
@onready var close_load_btn: Button = $LoadOverlay/Center/Panel/VBox/CloseBtn

@onready var options_overlay: ColorRect = $OptionsOverlay
@onready var fullscreen_check: CheckBox = $OptionsOverlay/Center/Panel/VBox/FullscreenCheck
@onready var music_slider: HSlider = $OptionsOverlay/Center/Panel/VBox/MusicRow/MusicSlider
@onready var music_value: Label = $OptionsOverlay/Center/Panel/VBox/MusicRow/MusicValue
@onready var sfx_slider: HSlider = $OptionsOverlay/Center/Panel/VBox/SfxRow/SfxSlider
@onready var sfx_value: Label = $OptionsOverlay/Center/Panel/VBox/SfxRow/SfxValue
@onready var close_options_btn: Button = $OptionsOverlay/Center/Panel/VBox/CloseBtn


func _ready() -> void:
	ThemeBuilder.style_primary_action_button(new_game_btn)
	ThemeBuilder.style_stamp_panel(stamp_panel)

	new_game_btn.pressed.connect(func() -> void: GameManager.new_game())
	continue_btn.pressed.connect(func() -> void: GameManager.continue_game())
	load_game_btn.pressed.connect(_open_load_menu)
	quick_queue_btn.pressed.connect(func() -> void: GameManager.start_quick_queue())
	options_btn.pressed.connect(_open_options)
	quit_btn.pressed.connect(func() -> void: GameManager.quit_game())

	close_load_btn.pressed.connect(func() -> void: load_overlay.visible = false)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	close_options_btn.pressed.connect(_close_options)

	var can_cont := GameManager.can_continue()
	continue_btn.disabled = not can_cont
	if not can_cont:
		continue_btn.tooltip_text = "Brak rozpoczętej kampanii lub automatycznego zapisu."

	load_game_btn.disabled = not SaveSystem.has_any_save()
	if load_game_btn.disabled:
		load_game_btn.tooltip_text = "Brak zapisanych teczek w archiwum."

	load_overlay.visible = false
	options_overlay.visible = false
	_sync_options_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			if load_overlay.visible:
				load_overlay.visible = false
				get_viewport().set_input_as_handled()
			elif options_overlay.visible:
				_close_options()
				get_viewport().set_input_as_handled()


func _open_load_menu() -> void:
	AudioManager.play_click()
	load_overlay.visible = true
	load_status_lbl.text = "Wybierz teczkę z archiwum Komitetu:"
	for ch in load_slots_box.get_children():
		load_slots_box.remove_child(ch)
		ch.queue_free()

	var all_slots := [SaveSystem.AUTOSAVE_SLOT]
	all_slots.append_array(SaveSystem.MANUAL_SLOTS)

	for slot_id in all_slots:
		var info := SaveSystem.read_slot_summary(slot_id)
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 8)
		if info.get("valid", false):
			var meta: Dictionary = info.get("meta", {})
			btn.text = "%s — %s (Rozdz. %s)\nZaufanie %d%% · Podejrzenia %d%% · %s · %s" % [
				info["label"],
				meta.get("day_title", "Dzień %d" % int(meta.get("day", 1))),
				meta.get("chapter_roman", "I"),
				int(meta.get("trust", 50)),
				int(meta.get("suspicion", 15)),
				meta.get("weather", "Pochmurno"),
				info.get("saved_at", ""),
			]
			btn.pressed.connect(_on_load_slot_pressed.bind(slot_id))
		elif info.get("exists", false):
			btn.text = "%s — [USZKODZONY PLIK: %s]" % [info["label"], info.get("error", "błąd")]
			btn.disabled = true
		else:
			btn.text = "%s — (pusta teczka)" % info["label"]
			btn.disabled = true
		load_slots_box.add_child(btn)


func _on_load_slot_pressed(slot_id: String) -> void:
	var res := GameManager.load_saved_game(slot_id)
	if not res.get("ok", false):
		load_status_lbl.text = "Błąd wczytywania: %s" % res.get("message", "")


func _sync_options_ui() -> void:
	fullscreen_check.set_pressed_no_signal(bool(GameState.settings.get("fullscreen", false)))
	var m_vol: float = float(GameState.settings.get("music_volume", 0.65))
	var s_vol: float = float(GameState.settings.get("sfx_volume", 0.80))
	music_slider.set_value_no_signal(m_vol * 100.0)
	music_value.text = "%d%%" % roundi(m_vol * 100.0)
	sfx_slider.set_value_no_signal(s_vol * 100.0)
	sfx_value.text = "%d%%" % roundi(s_vol * 100.0)


func _open_options() -> void:
	AudioManager.play_click()
	_sync_options_ui()
	options_overlay.visible = true


func _close_options() -> void:
	options_overlay.visible = false


func _on_fullscreen_toggled(pressed: bool) -> void:
	GameState.set_fullscreen(pressed)


func _on_music_changed(val: float) -> void:
	music_value.text = "%d%%" % roundi(val)
	GameState.set_music_volume(val / 100.0)


func _on_sfx_changed(val: float) -> void:
	sfx_value.text = "%d%%" % roundi(val)
	GameState.set_sfx_volume(val / 100.0)
