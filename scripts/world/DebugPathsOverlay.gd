class_name DebugPathsOverlay
extends Node2D
## Warstwa diagnostyczna (domyślnie wyłączona; przełączana klawiszem F3 lub w Opcjach).
## Wyświetla punkty i krawędzie grafu AStar2D pieszych, trasy Path2D/Curve2D pojazdów,
## punkty zatrzymania, kierunki jazdy oraz aktualne cele mieszkańców.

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
	# Etykieta trybu debug
	draw_rect(Rect2(4, 272, 232, 14), Color(0.08, 0.10, 0.12, 0.85))
	draw_rect(Rect2(4, 272, 232, 14), Color(0.35, 0.95, 0.85, 0.9), false, 1.0)
	PixelArt.draw_text_centered(self, 120.0, 282.0, "DEBUG ŚCIEŻEK [F3]: Path2D (auta) + AStar2D (piesi)", 6, Color(0.55, 1.0, 0.9))
