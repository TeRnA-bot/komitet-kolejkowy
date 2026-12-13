class_name ThemeBuilder
extends RefCounted
## Brutalistyczny motyw interfejsu inspirowany administracją osiedlową PRL (lata 70./80.):
## grube metalowe ramki z nitowanym bevel'em, bakelitowe przełączniki, papierowe formularze,
## tablice ogłoszeniowe i typografia inspirowana maszyną do pisania z pełnymi polskimi znakami.

static var _typewriter_font: SystemFont


static func get_typewriter_font() -> Font:
	if _typewriter_font == null:
		_typewriter_font = SystemFont.new()
		_typewriter_font.font_names = PackedStringArray([
			"Consolas", "Liberation Mono", "DejaVu Sans Mono", "Courier New", "monospace"
		])
		_typewriter_font.hinting = TextServer.HINTING_NORMAL
		_typewriter_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return _typewriter_font


static func build_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = get_typewriter_font()
	theme.default_font_size = 9

	# Metalowa obudowa paneli administracyjnych (gruba ramka + stalowy bevel)
	var panel := make_metal_panel(Palette.UI_PANEL)
	theme.set_stylebox("panel", "PanelContainer", panel)
	theme.set_stylebox("panel", "Panel", panel)

	# Przyciski przypominające stare przełączniki i klawisze maszyn
	theme.set_stylebox("normal", "Button", _switch_box(Palette.UI_BTN, Palette.UI_BEVEL_LIGHT, Palette.UI_BORDER))
	theme.set_stylebox("hover", "Button", _switch_box(Palette.UI_BTN_HOVER, Palette.AMBER_LAMP, Palette.UI_BORDER))
	theme.set_stylebox("pressed", "Button", _switch_pressed(Palette.UI_BTN_PRESSED, Palette.AMBER_LAMP))
	theme.set_stylebox("disabled", "Button", _box(Color("222423"), Color("383b39"), 1, 3))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_color", "Button", Palette.CREAM)
	theme.set_color("font_hover_color", "Button", Color("fff6df"))
	theme.set_color("font_pressed_color", "Button", Palette.AMBER_LAMP)
	theme.set_color("font_focus_color", "Button", Palette.CREAM)
	theme.set_color("font_disabled_color", "Button", Color("6e726d"))

	theme.set_color("font_color", "Label", Palette.CREAM)
	theme.set_color("font_color", "CheckBox", Palette.CREAM)

	theme.set_stylebox("background", "ProgressBar", _box(Color("161817"), Palette.UI_BORDER_LIGHT, 1, 0))
	theme.set_stylebox("fill", "ProgressBar", make_flat(Palette.PATIENCE_HIGH))

	# Papierowy dymek podpowiedzi
	theme.set_stylebox("panel", "TooltipPanel", make_paper_form())
	theme.set_color("font_color", "TooltipLabel", Palette.INK_TEXT)
	theme.set_font_size("font_size", "TooltipLabel", 8)

	theme.set_constant("separation", "HBoxContainer", 4)
	theme.set_constant("separation", "VBoxContainer", 3)

	theme.set_color("default_color", "RichTextLabel", Palette.CREAM)
	theme.set_font_size("normal_font_size", "RichTextLabel", 8)
	theme.set_font_size("bold_font_size", "RichTextLabel", 8)
	return theme


static func make_flat(color: Color) -> StyleBoxFlat:
	return _box(color, Color(0, 0, 0, 0), 0, 0)


static func make_panel(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := _box(bg, border, 2, 4)
	sb.border_width_top = 1
	sb.border_width_left = 1
	sb.shadow_color = Palette.UI_BORDER
	sb.shadow_size = 1
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


## Metalowa skrzynka / tablica z grubą ramką dolną i prawą (styl szafki PRL).
static func make_metal_panel(bg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Palette.UI_BORDER_LIGHT
	sb.border_width_top = 2
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.shadow_color = Palette.UI_BORDER
	sb.shadow_size = 1
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	sb.anti_aliasing = false
	return sb


## Papierowy formularz administracyjny z lekko przybrudzoną krawędzią.
static func make_paper_form() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.PAPER_FORM
	sb.border_color = Palette.PAPER_EDGE
	sb.set_border_width_all(2)
	sb.border_width_bottom = 3
	sb.border_width_right = 3
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	sb.anti_aliasing = false
	return sb


## Tablica korkowa / ogłoszeniowa w drewnianej ramie.
static func make_cork_panel() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.CORK_BOARD
	sb.border_color = Palette.WOOD
	sb.set_border_width_all(2)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	sb.anti_aliasing = false
	return sb


## Panel techniczny (oliwkowa blacha szafy sterowniczej).
static func make_industrial_panel() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.OLIVE_DARK
	sb.border_color = Color("5f6e57")
	sb.set_border_width_all(2)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	sb.anti_aliasing = false
	return sb


## Styl czerwonej pieczątki urzędowej na formularzu.
static func style_stamp_panel(panel: PanelContainer) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Palette.STAMP_RED, 0.14)
	sb.border_color = Palette.STAMP_RED
	sb.set_border_width_all(2)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	sb.anti_aliasing = false
	panel.add_theme_stylebox_override("panel", sb)


## Styl głównego przycisku akcji (oliwkowo-zielona tablica przełącznikowa PRL).
static func style_primary_action_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _switch_box(Palette.UI_BTN_GREEN, Color("86ab75"), Palette.UI_BORDER))
	btn.add_theme_stylebox_override("hover", _switch_box(Palette.UI_BTN_GREEN_HOVER, Palette.AMBER_LAMP, Palette.UI_BORDER))
	btn.add_theme_stylebox_override("pressed", _switch_pressed(Color("2b4225"), Palette.AMBER_LAMP))
	btn.add_theme_color_override("font_color", Palette.CREAM)


## Styl ostrzegawczego / czerwonego przełącznika.
static func style_alert_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _switch_box(Palette.RUST_RED, Color("d47b6e"), Palette.UI_BORDER))
	btn.add_theme_stylebox_override("hover", _switch_box(Palette.PRL_RED, Palette.AMBER_LAMP, Palette.UI_BORDER))
	btn.add_theme_stylebox_override("pressed", _switch_pressed(Palette.DARK_RED, Palette.AMBER_LAMP))
	btn.add_theme_color_override("font_color", Palette.CREAM)


static func _box(bg: Color, border: Color, border_width: int, margin: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = false
	return sb


static func _switch_box(bg: Color, light_edge: Color, dark_edge: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = light_edge
	sb.border_width_top = 1
	sb.border_width_left = 1
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.shadow_color = dark_edge
	sb.shadow_size = 1
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	sb.anti_aliasing = false
	return sb


static func _switch_pressed(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_top = 2
	sb.border_width_left = 2
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.content_margin_left = 6
	sb.content_margin_right = 4
	sb.content_margin_top = 3
	sb.content_margin_bottom = 1
	sb.anti_aliasing = false
	return sb
