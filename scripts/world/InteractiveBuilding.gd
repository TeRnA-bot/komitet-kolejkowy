class_name InteractiveBuilding
extends Node2D
## Osobny obiekt interaktywnego budynku / punktu handlowego na mapie 2048×1138.
## Zapewnia obszar interakcji, podświetlenie przy najechaniu, wieczorne światło witryn,
## powiązanie z lokacją w GameState oraz kartę graficzną z planszy (bez dublowania bryły tła!).

signal building_clicked(building_id: StringName)
signal building_hovered(building_id: StringName, global_pos: Vector2)
signal building_unhovered(building_id: StringName)

@export var building_id: StringName = &""
@export var display_name: String = ""
@export var zone_name: String = ""
@export var sign_text: String = ""
@export var sign_bg_color: Color = Color(0.12, 0.24, 0.44, 0.92)
@export var sign_text_color: Color = Color(0.95, 0.80, 0.26, 1.0)
@export var show_sign_badge: bool = false
@export var card_texture_path: String = ""
@export var hotspot_size: Vector2 = Vector2(120, 74)
@export var glow_color: Color = Color(0.95, 0.78, 0.34, 1.0)

var hovered := false
var evening_glow := 0.0
var lod_tier: int = 1
var _t := 0.0
var _btn: Button


func _ready() -> void:
	_btn = Button.new()
	_btn.name = "HotspotBtn"
	_btn.flat = true
	_btn.focus_mode = Control.FOCUS_NONE
	_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_btn.position = -hotspot_size * 0.5
	_btn.size = hotspot_size
	var empty_sb := StyleBoxEmpty.new()
	_btn.add_theme_stylebox_override("normal", empty_sb)
	_btn.add_theme_stylebox_override("hover", empty_sb)
	_btn.add_theme_stylebox_override("pressed", empty_sb)
	_btn.add_theme_stylebox_override("focus", empty_sb)
	_btn.pressed.connect(func() -> void: building_clicked.emit(building_id))
	_btn.mouse_entered.connect(func() -> void:
		hovered = true
		building_hovered.emit(building_id, global_position)
		queue_redraw()
	)
	_btn.mouse_exited.connect(func() -> void:
		hovered = false
		building_unhovered.emit(building_id)
		queue_redraw()
	)
	add_child(_btn)


func _process(delta: float) -> void:
	_t += delta
	if hovered or evening_glow > 0.05 or show_sign_badge:
		queue_redraw()


func set_evening_glow(alpha: float) -> void:
	evening_glow = clampf(alpha, 0.0, 1.0)
	queue_redraw()


func set_lod_tier(tier: int) -> void:
	var next := clampi(tier, 0, 2)
	if next != lod_tier:
		lod_tier = next
		queue_redraw()


func _draw() -> void:
	var half := hotspot_size * 0.5
	# Subtelne podświetlenie obrysu budynku przy najechaniu kursorem
	if hovered:
		var pulse := 0.65 + 0.35 * sin(_t * 6.5)
		draw_rect(Rect2(-half, hotspot_size), Color(glow_color, 0.12 * pulse))
		draw_rect(Rect2(-half, hotspot_size), Color(glow_color, 0.78 * pulse), false, 2.0)

	# Wieczorny blask witryn sklepowych (unshaded na warstwie budynków/efektów)
	if evening_glow > 0.05:
		draw_rect(Rect2(-half.x * 0.65, half.y * 0.15, hotspot_size.x * 0.65, hotspot_size.y * 0.25),
				Color(glow_color, 0.18 * evening_glow))

	# Ostre szyldy pixel-art w Widoku Normalnym (LOD 1) i Zbliżeniu (LOD 2) — ZERO skrótów!
	var show_sign := (show_sign_badge or lod_tier >= 2) and sign_text != ""
	if show_sign:
		var bw := clampf(float(sign_text.length()) * 5.2 + 12.0, 56.0, 148.0)
		var rect := Rect2((-bw * 0.5), (-half.y - 16.0), bw, 13.0)
		rect.position = rect.position.round()
		draw_rect(rect, sign_bg_color)
		draw_rect(rect, sign_text_color, false, 1.0)
		PixelArt.draw_text_centered(self, 0.0, rect.position.y + 9.5, sign_text, 7, sign_text_color)
