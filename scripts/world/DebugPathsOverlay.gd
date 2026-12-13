class_name DebugPathsOverlay
extends Node2D
## Warstwa diagnostyczna v0.4 (1280×720, przełączana klawiszem F3 lub w Opcjach).
## Wyświetla trasy Path2D/Curve2D pojazdów, przystanek autobusowy, punkty zatrzymania,
## graf nawigacji AStar2D pieszych z przejściami zebra oraz cele mieszkańców.

var traffic_ref: TrafficSystem = null
var npc_ref: AmbientNPCSystem = null
var enabled := false


func set_enabled(v: bool) -> void:
	enabled = v
	visible = v
	queue_redraw()


func _process(_delta: float) -> void:
	if enabled:
		queue_redraw()


func _draw() -> void:
	if not enabled:
		return
	if npc_ref != null:
		npc_ref.draw_debug_on(self)
	if traffic_ref != null:
		traffic_ref.draw_debug_on(self)
	draw_rect(Rect2(430, 405, 310, 14), Color(0.08, 0.10, 0.12, 0.86))
	draw_rect(Rect2(430, 405, 310, 14), Color(0.35, 0.95, 0.85, 0.92), false, 1.0)
	PixelArt.draw_text_centered(self, 585.0, 415.0, "DEBUG ŚCIEŻEK [F3]: Path2D (asfalt 100%) + AStar2D", 6, Color(0.55, 1.0, 0.9))
