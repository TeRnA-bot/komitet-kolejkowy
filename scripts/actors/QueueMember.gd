class_name QueueMember
extends Node2D
## Baza wszystkiego, co może zajmować slot w kolejce: jednostki gracza,
## obywatele (NPC), kumple cwaniaka i stołki.

enum Kind { CITIZEN, UNIT, STOOL }

signal move_finished(member: QueueMember)

## Prędkość chodu między slotami (px/s) – czas animacji zależy od dystansu.
const MOVE_SPEED := 70.0

var kind: Kind = Kind.CITIZEN
var display_name: String = "Obywatel"
var facing: int = 1
## Kierunek, w którym postać patrzy po dojściu na miejsce (przodem do drzwi).
var idle_facing: int = 1
var is_moving: bool = false
var anim_time: float = 0.0

var _move_tween: Tween


func _ready() -> void:
	anim_time = randf() * 10.0


func _process(delta: float) -> void:
	anim_time += delta
	queue_redraw()


## Płynne przejście do `target`. Zwraca tween (albo null, gdy już jest na miejscu).
func walk_to(target: Vector2, speed_mult: float = 1.0) -> Tween:
	stop_walking()
	var dist := position.distance_to(target)
	if dist < 0.5:
		position = target
		facing = idle_facing
		return null
	if absf(target.x - position.x) > 0.5:
		facing = 1 if target.x > position.x else -1
	is_moving = true
	var duration := clampf(dist / (MOVE_SPEED * maxf(speed_mult, 0.05)), 0.15, 3.0)
	_move_tween = create_tween()
	_move_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_move_tween.tween_property(self, "position", target, duration)
	_move_tween.finished.connect(_on_walk_finished)
	return _move_tween


func stop_walking() -> void:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	_move_tween = null
	is_moving = false


func _on_walk_finished() -> void:
	is_moving = false
	facing = idle_facing
	move_finished.emit(self)


## Klatka animacji chodu: 0 = stoi, 1/2 = naprzemiennie uniesione nogi.
func get_walk_step() -> int:
	if not is_moving:
		return 0
	return 1 + (int(anim_time * 8.0) % 2)


## Delikatne "oddychanie" stojącej postaci.
func get_bob() -> int:
	if is_moving:
		return 0
	return -1 if fmod(anim_time, 2.4) < 0.3 else 0


func is_player_unit() -> bool:
	return kind == Kind.UNIT


## Ile sztuk towaru ten członek zabiera przy ladzie.
func roll_purchase(_rng: RandomNumberGenerator, _level: LevelData) -> int:
	return 0
