class_name Unit
extends QueueMember
## Jednostka gracza (członek komitetu). Statystyki pochodzą z zasobu UnitData,
## więc balans odbywa się w res://data/units/*.tres.
##
## Cierpliwość działa jak punkty życia: spada w kolejce, rośnie w rezerwie.
## Przy zerze jednostka rezygnuje i idzie do domu.
## Umiejętność specjalną implementują klasy pochodne (Grandma, Cousin, KidScout)
## przez nadpisanie metod z sekcji "Umiejętność".

enum State { RESERVE, QUEUED, SERVED, RESIGNED }

signal state_changed(unit: Unit)
signal resigned(unit: Unit)

## Bazowa "zadyszka" po zmianie miejsca (s), dzielona przez mobilność.
const FATIGUE_BASE := 4.0
## Ile punktów ryzyka ("kombinowania") znika na sekundę.
const HEAT_DECAY := 2.0

@export var data: UnitData

var patience: float = 100.0
var state: State = State.RESERVE
## Tymczasowe ryzyko po kombinowaniu (zamiany, lista) – widoczne jako czerwone kropki.
var heat: float = 0.0
var fatigue_left: float = 0.0
var ability_cooldown_left: float = 0.0
var ability_active_left: float = 0.0
## Dzieciak w trakcie biegu przez piwnicę.
var on_errand := false
## Stałe miejsce na przystanku (rezerwa).
var reserve_index: int = 0
var highlight_target := false
var selected := false
var threat_time := 0.0
var threat_color := Palette.NEON_PINK
var flash_time := 0.0
var flash_color := Color.WHITE
var _sprite_sheet: Texture2D


func _ready() -> void:
	super._ready()
	kind = Kind.UNIT
	if data == null:
		push_error("Jednostka %s nie ma przypisanego UnitData – używam wartości domyślnych." % name)
		data = UnitData.new()
	display_name = data.short_name
	patience = data.max_patience
	var tex_path := "res://assets/sprites/characters/%s.png" % String(data.id)
	if ResourceLoader.exists(tex_path):
		_sprite_sheet = load(tex_path) as Texture2D


# --- Stan ---------------------------------------------------------------------

func is_active() -> bool:
	return state == State.RESERVE or state == State.QUEUED


func can_be_moved() -> bool:
	return is_active() and fatigue_left <= 0.0 and not on_errand


func get_patience_ratio() -> float:
	return patience / maxf(data.max_patience, 1.0)


func get_risk() -> float:
	return data.base_risk + heat


func set_state(new_state: State) -> void:
	if state == new_state:
		return
	state = new_state
	if state != State.QUEUED:
		threat_time = 0.0
	state_changed.emit(self)


## Polska forma zależna od rodzaju: g("poszedł", "poszła").
func g(masculine: String, feminine_form: String) -> String:
	return feminine_form if data.feminine else masculine


func add_fatigue() -> void:
	fatigue_left = FATIGUE_BASE / maxf(data.mobility, 0.1)


func change_patience(amount: float) -> void:
	if not is_active():
		return
	patience = clampf(patience + amount, 0.0, data.max_patience)
	if patience <= 0.0:
		set_state(State.RESIGNED)
		resigned.emit(self)


func heal_patience(amount: float) -> void:
	if amount > 0.0:
		change_patience(amount)


func flash(color: Color) -> void:
	flash_color = color
	flash_time = 0.35


func mark_threat(duration: float, color: Color) -> void:
	threat_time = duration
	threat_color = color


## Wywoływane co klatkę przez kontroler (dzięki temu pauza zatrzymuje wszystko).
func advance_time(delta: float, queue_drain: float, reserve_regen: float) -> void:
	heat = maxf(0.0, heat - HEAT_DECAY * delta)
	fatigue_left = maxf(0.0, fatigue_left - delta)
	threat_time = maxf(0.0, threat_time - delta)
	flash_time = maxf(0.0, flash_time - delta)
	if ability_active_left > 0.0:
		ability_active_left -= delta
		if ability_active_left <= 0.0:
			ability_active_left = 0.0
			ability_cooldown_left = data.ability_cooldown
	elif ability_cooldown_left > 0.0:
		ability_cooldown_left = maxf(0.0, ability_cooldown_left - delta)

	if state == State.QUEUED:
		change_patience(-queue_drain * delta)
	elif state == State.RESERVE and patience < data.max_patience:
		change_patience(reserve_regen * delta)


# --- Umiejętność (nadpisywane w klasach pochodnych) ---------------------------------

## Zwraca "" gdy umiejętność można użyć, w przeciwnym razie powód (podpowiedź w UI).
func get_ability_block_reason(ctrl: DayPhaseController) -> String:
	if not is_active():
		return "%s nie bierze już udziału." % display_name
	if ability_active_left > 0.0:
		return "Umiejętność już działa (%ds)." % ceili(ability_active_left)
	if ability_cooldown_left > 0.0:
		return "Odnowienie: %ds." % ceili(ability_cooldown_left)
	return _get_specific_block_reason(ctrl)


func _get_specific_block_reason(_ctrl: DayPhaseController) -> String:
	return ""


func ability_needs_target(_ctrl: DayPhaseController) -> bool:
	return false


func is_valid_ability_target(_ctrl: DayPhaseController, _target: Unit) -> bool:
	return false


func get_target_prompt(_ctrl: DayPhaseController) -> String:
	return "Wybierz cel umiejętności."


func get_ability_hint(_ctrl: DayPhaseController) -> String:
	return data.ability_description


## Faktyczny efekt umiejętności. Zwraca true, jeśli się wydarzyła (wtedy rusza odnowienie).
func perform_ability(_ctrl: DayPhaseController, _target: Unit) -> bool:
	return false


func use_ability(ctrl: DayPhaseController, target: Unit = null) -> bool:
	if get_ability_block_reason(ctrl) != "":
		return false
	if ability_needs_target(ctrl) and not is_valid_ability_target(ctrl, target):
		return false
	if not perform_ability(ctrl, target):
		return false
	if data.ability_duration > 0.0:
		ability_active_left = data.ability_duration
	else:
		ability_cooldown_left = data.ability_cooldown
	return true


## Czy jednostki nie da się teraz przepchnąć do tyłu.
func blocks_push() -> bool:
	return false


## Czy chroni jednostkę stojącą bezpośrednio za nią.
func protects_unit_behind() -> bool:
	return false


## Mnożnik szansy przepchnięcia osoby stojącej tuż ZA tą jednostką (1 = brak wpływu).
func get_guard_factor() -> float:
	return 1.0


## Dodatkowa przerwa dla cwaniaka, gdy nie uda mu się przepchnąć tej jednostki.
func get_push_resist_bonus_stun() -> float:
	return 0.0


# --- Rysowanie --------------------------------------------------------------------

func _base_style() -> Dictionary:
	return {
		"body": data.body_color,
		"legs": data.legs_color,
		"hair": data.hair_color,
		"facing": facing,
		"step": get_walk_step(),
		"bob": get_bob(),
		"small": data.small_body,
	}


## Rysuje przygotowany 3-klatkowy sprite pixel-art PNG (z fallbackiem proceduralnym).
func _draw_body() -> Dictionary:
	if _sprite_sheet != null:
		var frame := get_walk_step()
		var bob := get_bob()
		var fw := float(_sprite_sheet.get_width()) / 3.0
		var fh := float(_sprite_sheet.get_height())
		var src := Rect2(frame * fw, 0.0, fw, fh)
		var draw_h := 30.0 if data.small_body else 34.0
		var draw_w := draw_h * (fw / maxf(1.0, fh))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))
		draw_texture_rect_region(_sprite_sheet, Rect2(-draw_w * 0.5, -draw_h + 3.0 + bob, draw_w, draw_h), src)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return {"head_top": -27 if data.small_body else -31}
	return PixelArt.draw_person(self, _base_style())


func _draw_ability_aura(_head_top: int) -> void:
	pass


func _draw() -> void:
	var anchors := _draw_body()
	var head_top: int = anchors.get("head_top", -20)

	if flash_time > 0.0:
		draw_rect(Rect2(-5, head_top, 10, -head_top), Color(flash_color, 0.45))
	if ability_active_left > 0.0:
		_draw_ability_aura(head_top)
	if selected:
		draw_rect(Rect2(-6, -2, 12, 3), Palette.CREAM, false, 1.0)

	if is_active():
		var bar_y := head_top - 5
		var ratio := get_patience_ratio()
		PixelArt.draw_bar(self, Vector2(-6, bar_y), 12, ratio, Palette.patience_color(ratio))
		var pips := clampi(int(get_risk() / 20.0), 0, 4)
		for i in range(pips):
			draw_rect(Rect2(-6 + i * 3, bar_y - 3, 2, 1), Palette.PATIENCE_LOW)
		if fatigue_left > 0.0:
			var zx := 8
			var zy := head_top - 1
			draw_rect(Rect2(zx, zy, 3, 1), Color(1, 1, 1, 0.7))
			draw_rect(Rect2(zx + 1, zy + 1, 1, 1), Color(1, 1, 1, 0.7))
			draw_rect(Rect2(zx, zy + 2, 3, 1), Color(1, 1, 1, 0.7))

	if highlight_target and fmod(anim_time, 0.6) < 0.4:
		draw_rect(Rect2(-7, head_top - 7, 14, -head_top + 8), Palette.NEON_YELLOW, false, 1.0)

	if threat_time > 0.0 and fmod(anim_time, 0.4) < 0.28:
		var y := head_top - 15
		draw_rect(Rect2(-1, y, 2, 5), threat_color)
		draw_rect(Rect2(-1, y + 6, 2, 2), threat_color)
