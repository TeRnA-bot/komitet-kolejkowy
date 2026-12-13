class_name Palette
extends RefCounted
## Spójna paleta brutalistycznej Polski lat 70./80. i ciemnogranatowego UI z referencji.

const INK := Color("0f121a")
const NIGHT := Color("161c29")
const CONCRETE_DARK := Color("3d4148")
const CONCRETE := Color("666a6e")
const CONCRETE_LIGHT := Color("8f918c")
const SIDEWALK := Color("7d776b")
const SIDEWALK_LINE := Color("6a645a")
const ASPHALT := Color("34363b")
const GRASS := Color("4e6238")
const GRASS_DARK := Color("394a28")
const MUD := Color("635540")
const SAND := Color("c2ad78")
const WOOD := Color("7a5534")
const WOOD_DARK := Color("4f3622")
const CREAM := Color("ece4ce")
const PAPER := Color("d6cbb0")
const PRL_RED := Color("b8342e")
const DARK_RED := Color("75201e")
const NEON_PINK := Color("d93b8a")
const NEON_TURQUOISE := Color("36a69d")
const NEON_YELLOW := Color("e8ca4a")
const NEON_GREEN := Color("62b849")
const WINDOW_LIT := Color("e6bc5c")
const WINDOW_DARK := Color("242b3b")
const SKIN := Color("efb78f")
const MO_BLUE := Color("3e588c")

# Granatowo-grafitowy styl interfejsu z referencji
const UI_BG_DARK := Color("171d2b")
const UI_PANEL := Color("202838")
const UI_PANEL_LIGHT := Color("2b364c")
const UI_BORDER := Color("0c0f17")
const UI_BORDER_LIGHT := Color("56647d")
const UI_BTN := Color("2c3c57")
const UI_BTN_HOVER := Color("394e70")
const UI_BTN_PRESSED := Color("1d283d")
const UI_BTN_GREEN := Color("2f7d3a")
const UI_BTN_GREEN_HOVER := Color("3c9949")
const UI_ACCENT := Color("d9a441")

const PATIENCE_HIGH := Color("63b849")
const PATIENCE_MID := Color("deaa3c")
const PATIENCE_LOW := Color("c94238")


static func patience_color(ratio: float) -> Color:
	if ratio > 0.6:
		return PATIENCE_HIGH
	if ratio > 0.3:
		return PATIENCE_MID
	return PATIENCE_LOW
