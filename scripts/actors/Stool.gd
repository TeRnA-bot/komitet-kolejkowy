class_name Stool
extends QueueMember
## Składany stołek trzymający miejsce wycofanej jednostki przez ograniczony czas.
## Gdy dojdzie do drzwi albo skończy się czas – przepada.

signal expired(stool: Stool)

const STOOL_TEX := preload("res://assets/sprites/stool.png")

var max_time := 30.0
var time_left := 30.0
var _expired_sent := false


func _init() -> void:
	kind = Kind.STOOL
	display_name = "stołek"


func setup(duration: float) -> void:
	max_time = maxf(duration, 1.0)
	time_left = max_time


func _process(delta: float) -> void:
	super._process(delta)
	if _expired_sent:
		return
	time_left -= delta
	if time_left <= 0.0:
		_expired_sent = true
		expired.emit(self)


func _draw() -> void:
	draw_texture(STOOL_TEX, Vector2(-12, -21))
	PixelArt.draw_bar(self, Vector2(-6, -18), 12, time_left / max_time, Palette.UI_ACCENT)
