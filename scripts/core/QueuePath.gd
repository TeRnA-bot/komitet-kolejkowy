class_name QueuePath
extends Node2D
## Wyznacza położenie slotów kolejki. Slot 0 stoi tuż przy drzwiach sklepu,
## kolejne sloty idą wzdłuż łamanej `points` w odstępach `slot_spacing`.

@export var points: PackedVector2Array = PackedVector2Array([
	Vector2(546, 124), Vector2(294, 124), Vector2(294, 186), Vector2(546, 186)
])
@export var slot_spacing: float = 18.0
@export var visible_slots: int = 24:
	set(value):
		visible_slots = value
		queue_redraw()
@export var door_position: Vector2 = Vector2(564, 96)


func get_slot_position(index: float) -> Vector2:
	return _point_at_distance(index * slot_spacing)


## Kierunek łamanej w danym slocie (od drzwi w stronę końca kolejki).
func get_direction(index: float) -> Vector2:
	return _direction_at_distance(index * slot_spacing)


## Punkt obok slotu – dodatnie `offset` = "pod" kolejką (od strony ulicy).
func get_side_position(index: float, offset: float) -> Vector2:
	var d := get_direction(index)
	var normal := Vector2(d.y, -d.x)
	return get_slot_position(index) + normal * offset


## Kierunek patrzenia postaci w slocie: przodem do drzwi.
func get_facing(index: float) -> int:
	var d := get_direction(index)
	if d.x > 0.1:
		return -1
	return 1


## Skąd przychodzą nowi obywatele.
func get_entry_position() -> Vector2:
	return get_slot_position(visible_slots + 2)


func _point_at_distance(distance: float) -> Vector2:
	if points.size() < 2:
		return Vector2.ZERO
	var remaining := maxf(distance, 0.0)
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var seg := a.distance_to(b)
		if seg > 0.0 and remaining <= seg:
			return a.lerp(b, remaining / seg)
		remaining -= seg
	var last_dir := (points[points.size() - 1] - points[points.size() - 2]).normalized()
	return points[points.size() - 1] + last_dir * remaining


func _direction_at_distance(distance: float) -> Vector2:
	if points.size() < 2:
		return Vector2.LEFT
	var remaining := maxf(distance, 0.0)
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var seg := a.distance_to(b)
		if seg > 0.0 and remaining <= seg:
			return (b - a).normalized()
		remaining -= seg
	return (points[points.size() - 1] - points[points.size() - 2]).normalized()


func _draw() -> void:
	# Kredowe znaczniki miejsc na chodniku – co piąte miejsce z numerem.
	for i in range(visible_slots):
		var p := get_slot_position(i)
		var color := Color(1, 1, 1, 0.16) if i > 0 else Color(Palette.NEON_YELLOW, 0.6)
		draw_rect(Rect2(p.x - 4, p.y + 2, 8, 1), color)
		if i == 0 or (i + 1) % 5 == 0:
			PixelArt.draw_text_centered(self, p.x, p.y + 10, str(i + 1), 7, Color(1, 1, 1, 0.35), Color(0, 0, 0, 0))
