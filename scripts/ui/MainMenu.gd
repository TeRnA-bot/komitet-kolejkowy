class_name MainMenu
extends Control
## Ekran główny gry z proceduralnym tłem osiedla i działającym panelem opcji.

@onready var new_game_btn: Button = $Center/Panel/VBox/NewGameBtn
@onready var continue_btn: Button = $Center/Panel/VBox/ContinueBtn
@onready var options_btn: Button = $Center/Panel/VBox/OptionsBtn
@onready var quit_btn: Button = $Center/Panel/VBox/QuitBtn

@onready var options_overlay: ColorRect = $OptionsOverlay
@onready var fullscreen_check: CheckBox = $OptionsOverlay/Center/Panel/VBox/FullscreenCheck
@onready var volume_slider: HSlider = $OptionsOverlay/Center/Panel/VBox/VolumeRow/VolumeSlider
@onready var volume_value: Label = $OptionsOverlay/Center/Panel/VBox/VolumeRow/VolumeValue
@onready var close_options_btn: Button = $OptionsOverlay/Center/Panel/VBox/CloseBtn


func _ready() -> void:
	new_game_btn.pressed.connect(func() -> void: GameManager.new_game())
	continue_btn.pressed.connect(func() -> void: GameManager.continue_game())
	options_btn.pressed.connect(_open_options)
	quit_btn.pressed.connect(func() -> void: GameManager.quit_game())

	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	volume_slider.value_changed.connect(_on_volume_changed)
	close_options_btn.pressed.connect(_close_options)

	var can_cont := GameManager.can_continue()
	continue_btn.disabled = not can_cont
	if not can_cont:
		continue_btn.tooltip_text = "Brak rozpoczętego przebiegu."

	options_overlay.visible = false
	_sync_options_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE and options_overlay.visible:
			_close_options()
			get_viewport().set_input_as_handled()


func _draw() -> void:
	# Nocne/poranne blokowisko PRL w tle menu
	draw_rect(Rect2(0, 0, 640, 360), Palette.NIGHT)
	# Pas świtu nad horyzontem
	draw_rect(Rect2(0, 150, 640, 40), Color("363854"))
	draw_rect(Rect2(0, 190, 640, 30), Color("5a4956"))
	# Sylwetki bloków z wielkiej płyty
	var blocks := [
		Rect2(12, 110, 118, 170),
		Rect2(142, 74, 134, 206),
		Rect2(290, 126, 108, 154),
		Rect2(412, 84, 122, 196),
		Rect2(546, 118, 86, 162),
	]
	for b in blocks:
		draw_rect(b, Palette.CONCRETE_DARK)
		draw_rect(b, Palette.INK, false, 2.0)
		var x := int(b.position.x) + 10
		while x < int(b.end.x) - 12:
			var y := int(b.position.y) + 12
			while y < int(b.end.y) - 24:
				var lit := ((x * 7 + y * 13) % 11) < 3
				draw_rect(Rect2(x, y, 10, 8), Palette.WINDOW_LIT if lit else Palette.WINDOW_DARK)
				y += 18
			x += 20
	# Chodnik i ulica u dołu
	draw_rect(Rect2(0, 276, 640, 44), Palette.SIDEWALK)
	draw_rect(Rect2(0, 320, 640, 40), Palette.ASPHALT)
	for lx in range(18, 640, 44):
		draw_rect(Rect2(lx, 338, 22, 2), Color(Palette.CREAM, 0.35))
	# Mały neon "MIĘSNY" po prawej
	draw_rect(Rect2(468, 240, 92, 36), Color("9e8d70"))
	draw_rect(Rect2(474, 244, 80, 11), Palette.PRL_RED)
	PixelArt.draw_text_centered(self, 514, 253, "MIĘSNY", 8, Palette.NEON_YELLOW)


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
