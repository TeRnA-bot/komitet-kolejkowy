class_name FloatingText
extends Node2D
## Krótki napis unoszący się nad postacią ("+35", "LISTA!", "SPISANY!").

var text := ""
var color := Color.WHITE
var life := 1.3
var age := 0.0


static func spawn(parent: Node, pos: Vector2, message: String, tint: Color) -> FloatingText:
	var label := FloatingText.new()
	label.text = message
	label.color = tint
	label.position = pos
	label.z_index = 10
	parent.add_child(label)
	return label


func _process(delta: float) -> void:
	age += delta
	position.y -= 14.0 * delta
	if age >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var alpha := 1.0 - clampf((age - life * 0.6) / (life * 0.4), 0.0, 1.0)
	PixelArt.draw_text_centered(self, 0.0, 0.0, text, 8, Color(color, alpha), Color(0, 0, 0, alpha * 0.9))
