class_name ZoneOverlay
extends Node2D
## Rysuje nakładki taktyczne na planszy:
## - pulsujące strefy kontroli Patrolu MO,
## - pasek postępu obsługi kasy przy drzwiach sklepu.

var queue_path: QueuePath
var serve_progress := 0.0
var serve_paused := false
var zones: Dictionary = {} # owner_id -> {from, to, color, time_left, max_time}


func show_zone(owner: Node, from_slot: int, to_slot: int, color: Color, duration: float) -> void:
	zones[owner.get_instance_id()] = {
		"from": from_slot,
		"to": to_slot,
		"color": color,
		"time_left": duration,
		"max_time": maxf(duration, 0.1),
	}
	queue_redraw()


func hide_zone(owner: Node) -> void:
	zones.erase(owner.get_instance_id())
	queue_redraw()


func _process(delta: float) -> void:
	var to_remove: Array = []
	for key in zones:
		zones[key]["time_left"] -= delta
		if zones[key]["time_left"] <= 0.0:
			to_remove.append(key)
	for key in to_remove:
		zones.erase(key)
	queue_redraw()


func _draw() -> void:
	if queue_path == null:
		return
	# Strefy kontroli patrolu
	for key in zones:
		var z: Dictionary = zones[key]
		var color: Color = z["color"]
		var from_slot: int = z["from"]
		var to_slot: int = z["to"]
		var ratio: float = clampf(z["time_left"] / z["max_time"], 0.0, 1.0)
		var pulse := 0.28 + 0.14 * sin(Time.get_ticks_msec() * 0.012)
		for i in range(from_slot, to_slot + 1):
			var p := queue_path.get_slot_position(i)
			var rect := Rect2(p.x - 8, p.y - 22, 16, 26)
			draw_rect(rect, Color(color, pulse))
			draw_rect(rect, Color(color.lightened(0.4), 0.85), false, 1.0)
		var mid := queue_path.get_slot_position((from_slot + to_slot) * 0.5)
		PixelArt.draw_text_centered(self, mid.x, mid.y - 26, "KONTROLA!", 7, color.lightened(0.55))
		PixelArt.draw_bar(self, Vector2(mid.x - 10, mid.y - 24), 20, ratio, color.lightened(0.45))

	# Pasek postępu kasy nad drzwiami sklepu
	var door := queue_path.door_position
	var bar_pos := Vector2(door.x - 14, door.y - 58)
	var fill := Palette.PRL_RED if serve_paused else Palette.NEON_YELLOW
	PixelArt.draw_bar(self, bar_pos, 28, serve_progress, fill)
	var label := "PRZERWA" if serve_paused else "KASA"
	PixelArt.draw_text_centered(self, door.x, bar_pos.y - 2, label, 7, Palette.CREAM)
