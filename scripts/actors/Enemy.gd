class_name Enemy
extends Node2D
## Baza przeciwników kolejkowych. Każdy działa na Timerze:
##   1. wybiera cel (_begin_action),
##   2. telegrafuje akcję przez `windup_time` – gracz ma czas zareagować,
##   3. rozstrzyga ją (_resolve_action) i planuje następną.
## Klasy pochodne: Trickster (Cwaniak), PolicePatrol (Patrol MO).

enum Phase { INACTIVE, IDLE, WINDUP }

@export var data: EnemyData

var controller: DayPhaseController
var phase: Phase = Phase.INACTIVE
var facing: int = 1
var anim_time: float = 0.0
var move_target: Vector2 = Vector2.ZERO
var is_walking := false
var alarm_mode := false
var speech_text := ""
var speech_left := 0.0

var _action_timer: Timer
var _windup_timer: Timer
var _sprite_sheet: Texture2D


func _ready() -> void:
	if data == null:
		push_error("%s nie ma przypisanego EnemyData – używam wartości domyślnych." % name)
		data = EnemyData.new()
	var tex_path := "res://assets/sprites/characters/%s.png" % String(data.id)
	if ResourceLoader.exists(tex_path):
		_sprite_sheet = load(tex_path) as Texture2D
	anim_time = randf() * 5.0
	move_target = position
	_action_timer = Timer.new()
	_action_timer.one_shot = true
	add_child(_action_timer)
	_action_timer.timeout.connect(_on_action_timer_timeout)
	_windup_timer = Timer.new()
	_windup_timer.one_shot = true
	add_child(_windup_timer)
	_windup_timer.timeout.connect(_on_windup_timer_timeout)


func setup(ctrl: DayPhaseController) -> void:
	controller = ctrl
	_on_setup()
	move_target = position


func activate() -> void:
	if controller == null:
		push_error("%s: activate() bez setup()." % name)
		return
	phase = Phase.IDLE
	schedule_next_action(data.first_action_delay)


func deactivate() -> void:
	phase = Phase.INACTIVE
	_action_timer.stop()
	_windup_timer.stop()
	speech_left = 0.0


func on_alarm() -> void:
	alarm_mode = true


func get_action_interval() -> float:
	var interval := data.action_interval * controller.rng.randf_range(0.85, 1.15)
	if alarm_mode:
		interval *= data.alarm_interval_multiplier
	return interval


func schedule_next_action(delay: float = -1.0) -> void:
	if phase == Phase.INACTIVE:
		return
	phase = Phase.IDLE
	if delay < 0.0:
		delay = get_action_interval()
	_action_timer.start(maxf(delay, 0.1))


func start_windup(duration: float) -> void:
	phase = Phase.WINDUP
	_windup_timer.start(maxf(duration, 0.1))


func say(text: String, duration: float = 2.0) -> void:
	speech_text = text
	speech_left = duration


func get_walk_step() -> int:
	if not is_walking:
		return 0
	return 1 + (int(anim_time * 8.0) % 2)


func _on_action_timer_timeout() -> void:
	if phase != Phase.IDLE or controller == null or controller.finished:
		return
	_begin_action()


func _on_windup_timer_timeout() -> void:
	if phase != Phase.WINDUP:
		return
	phase = Phase.IDLE
	_resolve_action()


func _process(delta: float) -> void:
	anim_time += delta
	speech_left = maxf(0.0, speech_left - delta)
	_enemy_process(delta)
	var to_target := move_target - position
	is_walking = to_target.length() > 0.5
	if is_walking:
		if absf(to_target.x) > 0.5:
			facing = 1 if to_target.x > 0.0 else -1
		position = position.move_toward(move_target, data.move_speed * delta)
	queue_redraw()


# --- Do nadpisania ----------------------------------------------------------------

func _on_setup() -> void:
	pass


func _begin_action() -> void:
	schedule_next_action()


func _resolve_action() -> void:
	schedule_next_action()


func _enemy_process(_delta: float) -> void:
	pass


func _draw_body() -> Dictionary:
	if _sprite_sheet != null:
		var frame := get_walk_step()
		var src := Rect2(frame * 24, 0, 24, 32)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))
		draw_texture_rect_region(_sprite_sheet, Rect2(-12, -29, 24, 32), src)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return {"head_top": -25}
	return PixelArt.draw_person(self, {"body": data.body_color, "facing": facing, "step": get_walk_step()})


# --- Rysowanie --------------------------------------------------------------------

func _draw() -> void:
	var anchors := _draw_body()
	_draw_speech(anchors)


func _draw_speech(anchors: Dictionary) -> void:
	if speech_left <= 0.0 or speech_text == "":
		return
	var font := ThemeDB.fallback_font
	var font_size := 8
	var text_size := font.get_string_size(speech_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var head_top: float = float(anchors.get("head_top", -20))
	var rect := Rect2(roundf(-text_size.x * 0.5) - 3, head_top - 6 - text_size.y, text_size.x + 6, text_size.y + 2)
	draw_rect(rect, Palette.CREAM)
	draw_rect(rect, Palette.INK, false, 1.0)
	draw_rect(Rect2(-1, rect.end.y, 2, 2), Palette.CREAM)
	var baseline := rect.position.y + 1 + font.get_ascent(font_size)
	draw_string(font, Vector2(rect.position.x + 3, baseline), speech_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Palette.INK)
