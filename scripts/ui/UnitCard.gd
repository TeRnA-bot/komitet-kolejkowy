class_name UnitCard
extends PanelContainer
## Karta pojedynczej jednostki w dolnym HUD fazy dziennej.
## Pokazuje stan, Cierpliwość, ryzyko, przyciski zarządzania kolejką i umiejętność.

@onready var portrait_rect: TextureRect = $VBox/Header/Portrait
@onready var name_label: Label = $VBox/Header/TitleCol/NameLabel
@onready var status_label: Label = $VBox/Header/TitleCol/StatusLabel
@onready var patience_bar: SegmentedBar = $VBox/StatsRow/PatienceWrap/PatienceBar
@onready var patience_label: Label = $VBox/StatsRow/PatienceWrap/PatienceLabel
@onready var risk_label: Label = $VBox/StatsRow/RiskLabel
@onready var info_label: Label = $VBox/InfoLabel
@onready var actions_box: VBoxContainer = $VBox/ActionsBox
@onready var primary_btn: Button = $VBox/ActionsBox/Row1/PrimaryBtn
@onready var swap_btn: Button = $VBox/ActionsBox/Row1/SwapBtn
@onready var stool_btn: Button = $VBox/ActionsBox/Row1/StoolBtn
@onready var tea_btn: Button = $VBox/ActionsBox/Row2/TeaBtn
@onready var ability_btn: Button = $VBox/ActionsBox/Row2/AbilityBtn
@onready var pick_target_btn: Button = $VBox/PickTargetBtn

var controller: DayPhaseController
var unit: Unit
var hotkey := 1

var _panel_normal: StyleBoxFlat
var _panel_selected: StyleBoxFlat
var _panel_target: StyleBoxFlat
var _panel_shielded: StyleBoxFlat


func _ready() -> void:
	_panel_normal = ThemeBuilder.make_panel(Palette.UI_PANEL, Palette.UI_BORDER_LIGHT)
	_panel_selected = ThemeBuilder.make_panel(Palette.UI_PANEL_LIGHT, Palette.CREAM)
	_panel_target = ThemeBuilder.make_panel(Color("3c341d"), Palette.NEON_YELLOW)
	_panel_shielded = ThemeBuilder.make_panel(Color("283b28"), Palette.AMBER_LAMP)

	primary_btn.pressed.connect(_on_primary_pressed)
	swap_btn.pressed.connect(_on_swap_pressed)
	stool_btn.pressed.connect(_on_stool_pressed)
	tea_btn.pressed.connect(_on_tea_pressed)
	ability_btn.pressed.connect(_on_ability_pressed)
	pick_target_btn.pressed.connect(_on_pick_target_pressed)
	gui_input.connect(_on_gui_input)


func bind(ctrl: DayPhaseController, target_unit: Unit, index: int) -> void:
	controller = ctrl
	unit = target_unit
	hotkey = index + 1
	name_label.text = "[%d] %s" % [hotkey, unit.display_name]
	var p_path := "res://assets/portraits/%s.png" % String(unit.data.id)
	if ResourceLoader.exists(p_path):
		portrait_rect.texture = load(p_path) as Texture2D
	tooltip_text = "%s (%s)\n%s" % [unit.data.display_name, unit.data.role, unit.data.description]
	refresh()


func refresh() -> void:
	if controller == null or unit == null:
		return

	var targeting := controller.target_mode != DayPhaseController.TargetMode.NONE
	var valid_target := targeting and controller.is_valid_target(unit)

	# Sprawdzenie czy jednostka stoi pod aktywną osłoną Babci (sama Babcia lub slot bezpośrednio za nią!)
	var shielded_left := 0.0
	if unit.blocks_push():
		shielded_left = unit.ability_active_left
	elif unit.state == Unit.State.QUEUED:
		var my_i := controller.queue.index_of(unit)
		if my_i > 0:
			var ahead := controller.queue.get_at(my_i - 1) as Unit
			if ahead != null and ahead.protects_unit_behind():
				shielded_left = ahead.ability_active_left

	# Styl ramki
	if valid_target:
		add_theme_stylebox_override("panel", _panel_target)
	elif shielded_left > 0.0:
		add_theme_stylebox_override("panel", _panel_shielded)
	elif controller.selected_unit == unit:
		add_theme_stylebox_override("panel", _panel_selected)
	else:
		add_theme_stylebox_override("panel", _panel_normal)

	# Status jednostki
	match unit.state:
		Unit.State.QUEUED:
			var pos_num := controller.queue.index_of(unit) + 1
			status_label.text = "MIEJSCE #%d" % pos_num
			status_label.add_theme_color_override("font_color", Palette.NEON_YELLOW)
		Unit.State.RESERVE:
			status_label.text = "PIWNICA..." if unit.on_errand else "REZERWA"
			status_label.add_theme_color_override("font_color", Palette.NEON_TURQUOISE)
		Unit.State.SERVED:
			status_label.text = "OBSŁUŻ.%s" % ("A" if unit.data.feminine else "Y")
			status_label.add_theme_color_override("font_color", Palette.PATIENCE_HIGH)
		Unit.State.RESIGNED:
			status_label.text = "REZYGNACJA"
			status_label.add_theme_color_override("font_color", Palette.PATIENCE_LOW)

	# Cierpliwość i ryzyko
	var ratio := unit.get_patience_ratio()
	patience_bar.ratio = ratio
	patience_bar.fill_color = Palette.patience_color(ratio)
	patience_label.text = "%d/%d" % [roundi(unit.patience), roundi(unit.data.max_patience)]

	var risk := roundi(unit.get_risk())
	risk_label.text = "R:%d%%" % risk
	risk_label.tooltip_text = "Ryzyko wpadki u Patrolu MO (bazowe %d%% + kombinowanie %d%%)." \
			% [roundi(unit.data.base_risk), roundi(unit.heat)]
	if risk >= 40:
		risk_label.add_theme_color_override("font_color", Palette.PATIENCE_LOW)
	elif risk >= 20:
		risk_label.add_theme_color_override("font_color", Palette.PATIENCE_MID)
	else:
		risk_label.add_theme_color_override("font_color", Palette.CONCRETE_LIGHT)

	# Wiersz pomocniczy (aktywna osłona / chroniony przez Babcię / zadyszka / rola)
	if unit.blocks_push() and unit.ability_active_left > 0.0:
		info_label.text = "OSŁONA: %ds (2 sloty!)" % ceili(unit.ability_active_left)
		info_label.add_theme_color_override("font_color", Palette.AMBER_LAMP)
	elif shielded_left > 0.0:
		info_label.text = "✓ CHRONIONY (%ds)" % ceili(shielded_left)
		info_label.add_theme_color_override("font_color", Color("7fe685"))
	elif unit.ability_active_left > 0.0:
		info_label.text = "AKTYWNA: %ds!" % ceili(unit.ability_active_left)
		info_label.add_theme_color_override("font_color", Palette.NEON_GREEN)
	elif unit.on_errand:
		info_label.text = "Biegnie przez piwnicę..."
		info_label.add_theme_color_override("font_color", Palette.NEON_TURQUOISE)
	elif unit.fatigue_left > 0.0:
		info_label.text = "Zadyszka: %ds" % ceili(unit.fatigue_left)
		info_label.add_theme_color_override("font_color", Palette.PATIENCE_MID)
	else:
		info_label.text = unit.data.role
		info_label.add_theme_color_override("font_color", Palette.PAPER)

	# Tryb wyboru celu pokazuje czytelny przycisk WYBIERZ CEL
	if valid_target:
		actions_box.visible = false
		pick_target_btn.visible = true
		pick_target_btn.disabled = controller.finished
		return

	actions_box.visible = true
	pick_target_btn.visible = false

	var active := unit.is_active() and not controller.finished
	var movable := active and unit.can_be_moved()

	# Wiersz 1 przycisków (ruch)
	if unit.state == Unit.State.QUEUED:
		primary_btn.text = "Wycofaj"
		primary_btn.disabled = not movable
		primary_btn.tooltip_text = "Wycofuje na przystanek (odpoczynek i regeneracja Cierpliwości)."

		var swap_reason := controller.get_swap_block_reason(unit)
		swap_btn.text = "Zamień"
		swap_btn.disabled = not active or swap_reason != ""
		swap_btn.tooltip_text = "Zamień miejsce z inną osobą w kolejce albo wpuść zmiennika z rezerwy." if swap_reason == "" else swap_reason

		stool_btn.visible = true
		stool_btn.text = "Stołek"
		stool_btn.disabled = not movable or GameState.stools <= 0
		stool_btn.tooltip_text = "Wycofuje na przystanek i zostawia stołek trzymający miejsce przez %ds (stołki: %d)." \
				% [int(DayPhaseController.STOOL_DURATION), GameState.stools]
	elif unit.state == Unit.State.RESERVE:
		var stool := controller.get_frontmost_stool()
		if stool != null:
			var slot_num := controller.queue.index_of(stool) + 1
			primary_btn.text = "Na stołek #%d" % slot_num
			primary_btn.disabled = not movable
			primary_btn.tooltip_text = "Zajmuje miejsce #%d trzymane przez stołek." % slot_num
		else:
			primary_btn.text = "Do kolejki"
			primary_btn.disabled = not movable or controller.queue.is_full()
			primary_btn.tooltip_text = "Staje na końcu kolejki." if not controller.queue.is_full() else "Kolejka jest pełna."

		var swap_reason := controller.get_swap_block_reason(unit)
		swap_btn.text = "Zmiennik"
		swap_btn.disabled = not active or swap_reason != ""
		swap_btn.tooltip_text = "Wchodzi do kolejki w miejsce wybranej osoby z komitetu." if swap_reason == "" else swap_reason

		stool_btn.visible = false
	else:
		primary_btn.text = "-"
		primary_btn.disabled = true
		swap_btn.text = "-"
		swap_btn.disabled = true
		stool_btn.visible = false

	# Wiersz 2 przycisków (herbata + umiejętność specjalna)
	var needs_tea := unit.patience < unit.data.max_patience - 0.5
	tea_btn.text = "Herbata"
	tea_btn.disabled = not active or GameState.thermoses <= 0 or not needs_tea
	if GameState.thermoses <= 0:
		tea_btn.tooltip_text = "Brak termosów (przygotowuje się je nocą)."
	elif not needs_tea:
		tea_btn.tooltip_text = "Pełna Cierpliwość."
	else:
		tea_btn.tooltip_text = "Podaje herbatę z termosu (+%d Cierpliwości, termosy: %d)." \
				% [int(DayPhaseController.THERMOS_HEAL), GameState.thermoses]

	var ab_reason := unit.get_ability_block_reason(controller)
	if unit.blocks_push() and unit.ability_active_left > 0.0:
		ability_btn.text = "OSŁONA %ds" % ceili(unit.ability_active_left)
	elif unit.ability_active_left > 0.0:
		ability_btn.text = "%ds!" % ceili(unit.ability_active_left)
	elif unit.ability_cooldown_left > 0.0:
		ability_btn.text = "Odnow. %ds" % ceili(unit.ability_cooldown_left)
	else:
		ability_btn.text = _short_ability_name()
	ability_btn.disabled = not active or ab_reason != ""
	ability_btn.tooltip_text = unit.get_ability_hint(controller) if ab_reason == "" else "%s\n(%s)" % [unit.get_ability_hint(controller), ab_reason]


func _short_ability_name() -> String:
	return unit.data.ability_name


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if controller == null or unit == null:
			return
		if controller.target_mode != DayPhaseController.TargetMode.NONE and controller.is_valid_target(unit):
			controller.confirm_target(unit)
		else:
			controller.select_unit(unit)


func _on_primary_pressed() -> void:
	if unit.state == Unit.State.QUEUED:
		controller.withdraw_unit(unit, false)
	elif unit.state == Unit.State.RESERVE:
		controller.enter_queue(unit)


func _on_swap_pressed() -> void:
	controller.begin_swap_targeting(unit)


func _on_stool_pressed() -> void:
	controller.withdraw_unit(unit, true)


func _on_tea_pressed() -> void:
	controller.use_thermos_on(unit)


func _on_ability_pressed() -> void:
	controller.begin_ability(unit)


func _on_pick_target_pressed() -> void:
	controller.confirm_target(unit)
