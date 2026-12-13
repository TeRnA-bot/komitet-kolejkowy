class_name Citizen
extends QueueMember
## Neutralny członek kolejki ("obywatel"). Przy ladzie kupuje towar.
## "Kumpel cwaniaka" to wersja wpychana przez Cwaniaka: jaskrawy dres, większy apetyt.

const COATS := [Color("5b6b7a"), Color("7a5b4a"), Color("55643f"), Color("6e4a5f"),
		Color("8a7d5a"), Color("4a4f6e"), Color("7b7f84"), Color("6b3f3a")]
const HAIRS := [Color("2a211b"), Color("5a4030"), Color("b8b2a6"), Color("8a6a3a"), Color("1a1a1a")]
const HATS := [Color("3a3a44"), Color("6b2f2f"), Color("44553a"), Color("5c4a6e")]
const NAMES := ["Pan Zdzisław", "Pani Halinka", "Pan Mietek", "Pani Grażyna", "Pan Henio",
		"Pani Jadzia", "Pan Stefan", "Pani Krysia", "Pan Waldek", "Pani Bożenka"]

var is_cut_in_mate := false

var _style: Dictionary = {}
var _has_hat := false
var _hat_color := Color.TRANSPARENT
var _sprite_sheet: Texture2D
var _variant_idx := 0


func _init() -> void:
	kind = Kind.CITIZEN
	_variant_idx = randi() % 4
	_style = {
		"body": COATS.pick_random(),
		"legs": Color("2b2b33"),
		"hair": HAIRS.pick_random(),
		"long_coat": randf() < 0.5,
	}
	_has_hat = randf() < 0.35
	if _has_hat:
		_hat_color = HATS.pick_random()
	display_name = NAMES.pick_random()


func _ready() -> void:
	super._ready()
	_load_sprite()


func _load_sprite() -> void:
	var path := "res://assets/sprites/characters/citizen_mate.png" if is_cut_in_mate else "res://assets/sprites/characters/citizen_%d.png" % _variant_idx
	if ResourceLoader.exists(path):
		_sprite_sheet = load(path) as Texture2D


func make_cut_in_mate() -> void:
	is_cut_in_mate = true
	display_name = "kumpel cwaniaka"
	_style = {
		"body": Palette.NEON_TURQUOISE if randf() < 0.5 else Palette.NEON_YELLOW,
		"legs": Color("1e1e2a"),
		"hair": Palette.INK,
		"long_coat": false,
	}
	_has_hat = false
	_load_sprite()


func roll_purchase(rng: RandomNumberGenerator, level: LevelData) -> int:
	if is_cut_in_mate:
		return rng.randi_range(level.mate_purchase_min, level.mate_purchase_max)
	return rng.randi_range(level.citizen_purchase_min, level.citizen_purchase_max)


func _draw() -> void:
	if _sprite_sheet != null:
		var frame := get_walk_step()
		var bob := get_bob()
		var src := Rect2(frame * 24, 0, 24, 32)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))
		draw_texture_rect_region(_sprite_sheet, Rect2(-12, -29 + bob, 24, 32), src)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	_style["facing"] = facing
	_style["step"] = get_walk_step()
	_style["bob"] = get_bob()
	var a := PixelArt.draw_person(self, _style)
	var head_top: int = a["head_top"]
	var hx: int = a["hx"]
	var head_w: int = a["head_w"]
	if _has_hat:
		draw_rect(Rect2(hx - 1, head_top - 1, head_w + 2, 2), _hat_color)
	if is_cut_in_mate:
		var tt: int = a["torso_top"]
		var hw: int = a["hw"]
		var th: int = a["torso_h"]
		draw_rect(Rect2(-hw, tt, 1, th), Color.WHITE)
		draw_rect(Rect2(hw - 1, tt, 1, th), Color.WHITE)
