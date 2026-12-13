class_name Palette
extends RefCounted
## Ograniczona paleta kolorów wspólna dla proceduralnego pixel-artu i interfejsu.

const INK := Color("16161d")
const NIGHT := Color("1d2236")
const CONCRETE_DARK := Color("3d4148")
const CONCRETE := Color("666a6e")
const CONCRETE_LIGHT := Color("8f918c")
const SIDEWALK := Color("7d776b")
const SIDEWALK_LINE := Color("6a645a")
const ASPHALT := Color("34363b")
const GRASS := Color("4e6a37")
const GRASS_DARK := Color("3b5229")
const MUD := Color("6a5a42")
const SAND := Color("c9b37a")
const WOOD := Color("7a5534")
const WOOD_DARK := Color("4f3622")
const CREAM := Color("efe4c4")
const PAPER := Color("d9cba3")
const PRL_RED := Color("c4302b")
const DARK_RED := Color("7a1f1f")
const NEON_PINK := Color("ff4fb0")
const NEON_TURQUOISE := Color("33e0cf")
const NEON_YELLOW := Color("f5e04a")
const NEON_GREEN := Color("7dff5a")
const WINDOW_LIT := Color("f2c75c")
const WINDOW_DARK := Color("2a3140")
const SKIN := Color("e8b48f")
const MO_BLUE := Color("4a5f86")
const UI_PANEL := Color("2b2a33")
const UI_PANEL_LIGHT := Color("3a3844")
const UI_BORDER := Color("0f0f14")
const UI_ACCENT := Color("d9a441")
const PATIENCE_HIGH := Color("71c94b")
const PATIENCE_MID := Color("e0c341")
const PATIENCE_LOW := Color("d6453a")


static func patience_color(ratio: float) -> Color:
	if ratio > 0.6:
		return PATIENCE_HIGH
	if ratio > 0.3:
		return PATIENCE_MID
	return PATIENCE_LOW
