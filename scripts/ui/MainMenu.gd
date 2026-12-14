class_name MainMenu
extends Control
## Menu główne v0.3 stylizowane na tablicę informacyjną administracji osiedla (Rok 1984).
## Obsługuje: Nowa gra, Kontynuuj, Wczytaj grę (3 sloty + autosave), Opcje (mikser 7 grup audio,
## intensywność ruchu ulicznego 1984, tryb debugowania ścieżek) oraz Wyjście.

const BUS_SLIDER_DEFS := [
	{"key": "bus_master", "label": "Ogólna (Master):"},
	{"key": "bus_ambience", "label": "Otoczenie (Ambience):"},
	{"key": "bus_vehicles", "label": "Pojazdy (Vehicles):"},
	{"key": "bus_npc", "label": "Mieszkańcy (NPC):"},
	{"key": "bus_sfx", "label": "Efekty (SFX):"},
	{"key": "bus_ui", "label": "Interfejs (UI):"},
	{"key": "bus_music", "label": "Muzyka (Music):"},
]

@onready var stamp_panel: PanelContainer = $Center/Panel/VBox/StampRow/StampPanel
@onready var new_game_btn: Button = $Center/Panel/VBox/NewGameBtn
@onready var continue_btn: Button = $Center/Panel/VBox/ContinueBtn
@onready var load_game_btn: Button = $Center/Panel/VBox/LoadGameBtn
@onready var quick_queue_btn: Button = $Center/Panel/VBox/QuickQueueBtn
@onready var options_btn: Button = $Center/Panel/VBox/OptionsBtn
@onready var quit_btn: Button = $Center/Panel/VBox/QuitBtn

@onready var load_overlay: ColorRect = $LoadOverlay
@onready var load_panel: PanelContainer = $LoadOverlay/Center/Panel
@onready var load_slots_box: VBoxContainer = $LoadOverlay/Center/Panel/VBox/SlotsBox
@onready var load_status_lbl: Label = $LoadOverlay/Center/Panel/VBox/StatusLbl
@onready var close_load_btn: Button = $LoadOverlay/Center/Panel/VBox/CloseBtn

@onready var options_overlay: ColorRect = $OptionsOverlay
@onready var options_panel: PanelContainer = $OptionsOverlay/Center/Panel
@onready var fullscreen_check: CheckBox = $OptionsOverlay/Center/Panel/VBox/TopChecks/FullscreenCheck
@onready var debug_paths_check: CheckBox = $OptionsOverlay/Center/Panel/VBox/TopChecks/DebugPathsCheck
@onready var traffic_option: OptionButton = $OptionsOverlay/Center/Panel/VBox/TrafficRow/TrafficOption
@onready var bus_sliders_box: VBoxContainer = $OptionsOverlay/Center/Panel/VBox/BusSlidersBox
@onready var close_options_btn: Button = $OptionsOverlay/Center/Panel/VBox/CloseBtn

var _bus_sliders: Dictionary = {}
var _bus_labels: Dictionary = {}


func _ready() -> void:
	ThemeBuilder.style_primary_action_button(new_game_btn)
	ThemeBuilder.style_stamp_panel(stamp_panel)
	ThemeBuilder.animate_stamp(stamp_panel)

	new_game_btn.pressed.connect(func() -> void: GameManager.new_game())
	continue_btn.pressed.connect(func() -> void: GameManager.continue_game())
	load_game_btn.pressed.connect(_open_load_menu)
	quick_queue_btn.pressed.connect(func() -> void: GameManager.start_quick_queue())
	options_btn.pressed.connect(_open_options)
	quit_btn.pressed.connect(func() -> void: GameManager.quit_game())

	close_load_btn.pressed.connect(func() -> void: load_overlay.visible = false)
	fullscreen_check.toggled.connect(func(p: bool) -> void: GameState.set_fullscreen(p))
	debug_paths_check.toggled.connect(func(p: bool) -> void: GameState.set_debug_paths(p))
	traffic_option.item_selected.connect(func(idx: int) -> void: GameState.set_traffic_density(idx))
	close_options_btn.pressed.connect(_close_options)

	traffic_option.clear()
	traffic_option.add_item("Bardzo rzadki (spokojne osiedle)")
	traffic_option.add_item("Realistyczny 1984 (domyślny)")
	traffic_option.add_item("Wzmożony ruch miejski")

	_build_audio_bus_sliders()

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


func _build_audio_bus_sliders() -> void:
	for ch in bus_sliders_box.get_children():
		bus_sliders_box.remove_child(ch)
		ch.queue_free()
	_bus_sliders.clear()
	_bus_labels.clear()

	for def in BUS_SLIDER_DEFS:
		var key: String = def["key"]
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.custom_minimum_size = Vector2(126, 0)
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.text = def["label"]
		row.add_child(lbl)

		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 100.0
		sl.step = 1.0
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(sl)

		var val_lbl := Label.new()
		val_lbl.custom_minimum_size = Vector2(30, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.add_theme_font_size_override("font_size", 8)
		val_lbl.text = "80%"
		row.add_child(val_lbl)

		sl.value_changed.connect(func(v: float) -> void:
			val_lbl.text = "%d%%" % roundi(v)
			GameState.set_bus_volume(key, v / 100.0)
		)
		bus_sliders_box.add_child(row)
		_bus_sliders[key] = sl
		_bus_labels[key] = val_lbl

	# Regulacja trudności minigier i kolejki (v0.7)
	var drow := HBoxContainer.new()
	var dlbl := Label.new()
	dlbl.custom_minimum_size = Vector2(126, 0)
	dlbl.add_theme_font_size_override("font_size", 8)
	dlbl.text = "Trudność minigier:"
	drow.add_child(dlbl)
	var dopt := OptionButton.new()
	dopt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dopt.add_theme_font_size_override("font_size", 8)
	dopt.add_item("Łatwa (Spokojna)", 0)
	dopt.add_item("Normalna (1984)", 1)
	dopt.add_item("Trudna (Kryzysowa)", 2)
	dopt.select(GameState.get_minigame_difficulty())
	dopt.item_selected.connect(func(i: int) -> void: GameState.set_minigame_difficulty(i))
	drow.add_child(dopt)
	bus_sliders_box.add_child(drow)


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
	ThemeBuilder.animate_document_open(load_panel)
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
			btn.text = "%s — %s (Rozdz. %s)\nZaufanie %d%% · Stan Tech. %d%% · Podejrzenia %d%% · %s" % [
				info["label"],
				meta.get("day_title", "Dzień %d" % int(meta.get("day", 1))),
				meta.get("chapter_roman", "I"),
				int(meta.get("trust", 50)),
				int(meta.get("building", 52)),
				int(meta.get("suspicion", 15)),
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
	debug_paths_check.set_pressed_no_signal(bool(GameState.settings.get("debug_paths", false)))
	traffic_option.select(clampi(int(GameState.settings.get("traffic_density", 1)), 0, 2))
	for def in BUS_SLIDER_DEFS:
		var key: String = def["key"]
		var v := float(GameState.settings.get(key, 0.75))
		var sl: HSlider = _bus_sliders.get(key)
		var lbl: Label = _bus_labels.get(key)
		if sl != null:
			sl.set_value_no_signal(v * 100.0)
		if lbl != null:
			lbl.text = "%d%%" % roundi(v * 100.0)


func _open_options() -> void:
	AudioManager.play_click()
	_sync_options_ui()
	options_overlay.visible = true
	ThemeBuilder.animate_document_open(options_panel)


func _close_options() -> void:
	options_overlay.visible = false
