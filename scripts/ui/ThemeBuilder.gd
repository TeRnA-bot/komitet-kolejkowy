class_name ThemeBuilder
extends RefCounted
## Ciemnogranatowo-grafitowy motyw pixel-art UI inspirowany 1. referencją.


static func build_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 10

	var panel := make_panel(Palette.UI_PANEL, Palette.UI_BORDER_LIGHT)
	theme.set_stylebox("panel", "PanelContainer", panel)
	theme.set_stylebox("panel", "Panel", panel)

	theme.set_stylebox("normal", "Button", _button_box(Palette.UI_BTN, Palette.UI_BORDER_LIGHT))
	theme.set_stylebox("hover", "Button", _button_box(Palette.UI_BTN_HOVER, Palette.NEON_YELLOW))
	theme.set_stylebox("pressed", "Button", _button_box(Palette.UI_BTN_PRESSED, Palette.UI_ACCENT))
	theme.set_stylebox("disabled", "Button", _button_box(Color("1c212b"), Color("343c4d")))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_color", "Button", Palette.CREAM)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Palette.NEON_YELLOW)
	theme.set_color("font_focus_color", "Button", Palette.CREAM)
	theme.set_color("font_disabled_color", "Button", Color("697385"))

	theme.set_color("font_color", "Label", Palette.CREAM)
	theme.set_color("font_color", "CheckBox", Palette.CREAM)

	theme.set_stylebox("background", "ProgressBar", _box(Color("111520"), Palette.UI_BORDER_LIGHT, 1, 0))
	theme.set_stylebox("fill", "ProgressBar", make_flat(Palette.PATIENCE_HIGH))

	theme.set_stylebox("panel", "TooltipPanel", _box(Palette.UI_BG_DARK, Palette.UI_ACCENT, 1, 4))
	theme.set_color("font_color", "TooltipLabel", Palette.CREAM)
	theme.set_font_size("font_size", "TooltipLabel", 9)

	theme.set_constant("separation", "HBoxContainer", 4)
	theme.set_constant("separation", "VBoxContainer", 3)

	theme.set_color("default_color", "RichTextLabel", Palette.CREAM)
	theme.set_font_size("normal_font_size", "RichTextLabel", 9)
	theme.set_font_size("bold_font_size", "RichTextLabel", 9)
	return theme


static func make_flat(color: Color) -> StyleBoxFlat:
	return _box(color, Color(0, 0, 0, 0), 0, 0)


static func make_panel(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := _box(bg, border, 1, 4)
	sb.shadow_color = Palette.UI_BORDER
	sb.shadow_size = 1
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


static func make_green_button() -> StyleBoxFlat:
	var sb := _button_box(Palette.UI_BTN_GREEN, Color("84d97c"))
	sb.border_width_bottom = 2
	return sb


static func make_green_button_hover() -> StyleBoxFlat:
	var sb := _button_box(Palette.UI_BTN_GREEN_HOVER, Palette.NEON_YELLOW)
	sb.border_width_bottom = 2
	return sb


static func style_primary_action_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", make_green_button())
	btn.add_theme_stylebox_override("hover", make_green_button_hover())
	btn.add_theme_stylebox_override("pressed", _button_box(Color("225c2b"), Palette.NEON_YELLOW))
	btn.add_theme_color_override("font_color", Color.WHITE)


static func _box(bg: Color, border: Color, border_width: int, margin: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = false
	return sb


static func _button_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := _box(bg, border, 1, 2)
	sb.border_width_bottom = 2
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	return sb
