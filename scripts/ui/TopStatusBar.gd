class_name TopStatusBar
extends PanelContainer
## Brutalistyczny górny panel administracji osiedlowej (v0.4):
## Zaufanie, Stan Techniczny Budynku, Podejrzenia, zasoby, pogoda, zegar i Menu.

@onready var trust_bar: SegmentedBar = $HBox/TrustBox/TrustBar
@onready var trust_val: Label = $HBox/TrustBox/TrustVal
@onready var build_bar: SegmentedBar = $HBox/BuildBox/BuildBar
@onready var build_val: Label = $HBox/BuildBox/BuildVal
@onready var build_box: HBoxContainer = $HBox/BuildBox
@onready var susp_bar: SegmentedBar = $HBox/SuspBox/SuspBar
@onready var susp_val: Label = $HBox/SuspBox/SuspVal
@onready var meat_lbl: Label = $HBox/ResBox/MeatLbl
@onready var flour_lbl: Label = $HBox/ResBox/FlourLbl
@onready var parts_lbl: Label = $HBox/ResBox/PartsLbl
@onready var mat_lbl: Label = $HBox/ResBox/MatLbl
@onready var usd_lbl: Label = $HBox/ResBox/UsdLbl
@onready var usd_icon: TextureRect = $HBox/ResBox/UsdIcon
@onready var weather_icon: TextureRect = $HBox/WeatherBox/WeatherIcon
@onready var weather_lbl: Label = $HBox/WeatherBox/WeatherLbl
@onready var weather_box: HBoxContainer = $HBox/WeatherBox
@onready var phase_lbl: Label = $HBox/PhasePill/PhaseLbl
@onready var menu_btn: Button = $HBox/MenuBtn

var phase_title := "DZ.1 · RANO"
var _last_vals := {"meat": -1, "flour": -1, "parts": -1, "mat": -1, "build": -1}


func _pulse_if_changed(key: String, new_val: int, lbl: Label) -> void:
	var prev: int = int(_last_vals.get(key, -1))
	_last_vals[key] = new_val
	if prev >= 0 and prev != new_val and lbl.is_inside_tree():
		var col := Palette.PATIENCE_HIGH if new_val > prev else Palette.PRL_RED
		lbl.modulate = col
		var tw := create_tween()
		tw.tween_property(lbl, "modulate", Color.WHITE, 0.45)


func _ready() -> void:
	menu_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		GameManager.go_to_main_menu()
	)
	GameState.state_changed.connect(refresh)
	GameState.resources_changed.connect(refresh)
	GameState.suspicion_changed.connect(_on_suspicion_changed)
	GameState.trust_changed.connect(_on_trust_changed)
	GameState.building_condition_changed.connect(_on_building_changed)
	GameState.weather_or_time_changed.connect(refresh)
	refresh()


func _exit_tree() -> void:
	if GameState.state_changed.is_connected(refresh):
		GameState.state_changed.disconnect(refresh)
	if GameState.resources_changed.is_connected(refresh):
		GameState.resources_changed.disconnect(refresh)
	if GameState.suspicion_changed.is_connected(_on_suspicion_changed):
		GameState.suspicion_changed.disconnect(_on_suspicion_changed)
	if GameState.trust_changed.is_connected(_on_trust_changed):
		GameState.trust_changed.disconnect(_on_trust_changed)
	if GameState.building_condition_changed.is_connected(_on_building_changed):
		GameState.building_condition_changed.disconnect(_on_building_changed)
	if GameState.weather_or_time_changed.is_connected(refresh):
		GameState.weather_or_time_changed.disconnect(refresh)


func set_phase_title(text: String) -> void:
	phase_title = text
	if is_node_ready():
		phase_lbl.text = text


func _on_suspicion_changed(_v: float, _t: int) -> void:
	refresh()


func _on_trust_changed(_v: int) -> void:
	refresh()


func _on_building_changed(_v: int) -> void:
	refresh()


func refresh() -> void:
	if not is_node_ready():
		return
	var trust := GameState.relationships.resident_trust
	trust_bar.ratio = float(trust) / 100.0
	trust_bar.fill_color = Palette.PATIENCE_HIGH if trust >= 50 else (Palette.PATIENCE_MID if trust >= 30 else Palette.PATIENCE_LOW)
	trust_val.text = "%d" % trust
	trust_bar.tooltip_text = "Zaufanie mieszkańców: %d/100 (%s)" % [trust, GameState.relationships.get_trust_tier_name()]

	var bcond := GameState.building_condition
	build_bar.ratio = float(bcond) / 100.0
	build_bar.fill_color = GameState.get_building_condition_color()
	build_val.text = "%d" % bcond
	build_box.tooltip_text = "Stan Techniczny Budynku (Blok nr 14): %d/100\n%s" % [bcond, GameState.get_building_condition_tier()]
	_pulse_if_changed("build", bcond, build_val)

	var tier := GameState.get_suspicion_tier()
	susp_bar.ratio = GameState.suspicion / 100.0
	susp_bar.fill_color = SuspicionSystem.tier_color(tier)
	susp_val.text = "%d" % roundi(GameState.suspicion)
	susp_bar.tooltip_text = "Podejrzenia: %d/100 (%s)" % [roundi(GameState.suspicion), SuspicionSystem.tier_name(tier)]

	meat_lbl.text = "%d" % GameState.resources.goods_meat
	flour_lbl.text = "%d" % GameState.resources.goods_flour
	parts_lbl.text = "%d" % GameState.resources.parts
	mat_lbl.text = "%d" % GameState.resources.materials
	if usd_lbl != null:
		usd_lbl.text = "%d$" % GameState.resources.dollars
		var fx_tip := "Dewizy i Pewex:\n• Dolary: %d$\n• Bony Pekao: %d\n• Towary z Pewexu: %d" % [
			GameState.resources.dollars, GameState.resources.pekao_bons, GameState.resources.pewex_goods
		]
		usd_lbl.tooltip_text = fx_tip
		if usd_icon != null:
			usd_icon.tooltip_text = fx_tip
	_pulse_if_changed("meat", GameState.resources.goods_meat, meat_lbl)
	_pulse_if_changed("flour", GameState.resources.goods_flour, flour_lbl)
	_pulse_if_changed("parts", GameState.resources.parts, parts_lbl)
	_pulse_if_changed("mat", GameState.resources.materials, mat_lbl)

	var w_tex := load(GameState.weather.get_icon_path()) as Texture2D
	if w_tex != null:
		weather_icon.texture = w_tex
	weather_lbl.text = GameState.weather.get_name_pl()
	weather_box.tooltip_text = "Pogoda: %s\n%s" % [GameState.weather.get_name_pl(), GameState.weather.get_effect_text()]

	phase_lbl.text = phase_title
