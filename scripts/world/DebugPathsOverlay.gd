class_name DebugPathsOverlay
extends Node2D
## Warstwa diagnostyczna v0.6 (2048 × 1138, przełączana klawiszem F3 lub w Opcjach).
## Wyświetla trasy Path2D/Curve2D pojazdów 1984, przystanki autobusowe, punkty zatrzymania,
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
	draw_rect(Rect2(870, 445, 340, 16), Color(0.08, 0.10, 0.12, 0.88))
	draw_rect(Rect2(870, 445, 340, 16), Color(0.35, 0.95, 0.85, 0.95), false, 1.5)
	PixelArt.draw_text_centered(self, 1040.0, 457.0, "DEBUG ŚCIEŻEK [F3]: Path2D (asfalt 100%) + AStar2D", 7, Color(0.55, 1.0, 0.9))
