class_name Palette
extends RefCounted
## Paleta polskiego brutalizmu lat 70. i 80. – beton, grafit, brudna biel, oliwka,
## rdzawe czerwienie i bursztynowe przełączniki administracji osiedlowej PRL.

const INK := Color("121413")
const INK_TEXT := Color("1c1e1c")
const NIGHT := Color("171b21")
const CONCRETE_DARK := Color("3b3e3c")
const CONCRETE := Color("626562")
const CONCRETE_LIGHT := Color("8d908b")
const SIDEWALK := Color("7a766b")
const SIDEWALK_LINE := Color("636057")
const ASPHALT := Color("303335")
const GRASS := Color("4e5d3a")
const GRASS_DARK := Color("39462a")
const MUD := Color("615441")
const SAND := Color("bdb086")
const WOOD := Color("6e5238")
const WOOD_DARK := Color("473423")
const CORK_BOARD := Color("4a3a2b")
const CREAM := Color("dfd8c5")
const PAPER := Color("cfc6ad")
const PAPER_FORM := Color("dad2be")
const PAPER_EDGE := Color("8c826c")
const PRL_RED := Color("9e322a")
const RUST_RED := Color("872c24")
const DARK_RED := Color("5e1d18")
const STAMP_RED := Color("a82e26")
const OLIVE_METAL := Color("384234")
const OLIVE_DARK := Color("273025")
const AMBER_LAMP := Color("d69e36")

# Zgodność wsteczna nazw z v0.1, dostrojona do zgaszonej palety lat 70./80.
const NEON_PINK := Color("b8446c")
const NEON_TURQUOISE := Color("4e8a84")
const NEON_YELLOW := Color("d9a63a")
const NEON_GREEN := Color("649e4d")
const WINDOW_LIT := Color("e6b85c")
const WINDOW_DARK := Color("252b33")
const SKIN := Color("efb78f")
const MO_BLUE := Color("3b4f6e")

# Brutalistyczny, metalowo-betonowy interfejs administracji osiedlowej
const UI_BG_DARK := Color("1b1d1c")
const UI_PANEL := Color("2b2e2c")
const UI_PANEL_LIGHT := Color("383c39")
const UI_BORDER := Color("101211")
const UI_BORDER_LIGHT := Color("6b6f6a")
const UI_BEVEL_LIGHT := Color("7e827c")
const UI_BTN := Color("3a3f3c")
const UI_BTN_HOVER := Color("4c524d")
const UI_BTN_PRESSED := Color("232624")
const UI_BTN_GREEN := Color("3f5e36")
const UI_BTN_GREEN_HOVER := Color("507545")
const UI_ACCENT := Color("c9922e")

const PATIENCE_HIGH := Color("5e9947")
const PATIENCE_MID := Color("cc9833")
const PATIENCE_LOW := Color("ad3930")


static func patience_color(ratio: float) -> Color:
	if ratio > 0.6:
		return PATIENCE_HIGH
	if ratio > 0.3:
		return PATIENCE_MID
	return PATIENCE_LOW
