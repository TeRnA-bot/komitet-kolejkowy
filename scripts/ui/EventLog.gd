class_name EventLog
extends PanelContainer
## Dziennik wydarzeń rozgrywki z kolorowaniem kategorii i automatycznym przewijaniem.

const MAX_LINES := 40
const CATEGORY_COLORS := {
	&"info": "#efe4c4",
	&"good": "#71c94b",
	&"warn": "#e0c341",
	&"enemy": "#ff6ec7",
	&"patrol": "#7aa8ff",
	&"event": "#f5e04a",
}

@onready var text_label: RichTextLabel = $VBox/Text

var _lines: Array[String] = []


func _ready() -> void:
	text_label.bbcode_enabled = true
	text_label.scroll_following = true


func clear_log() -> void:
	_lines.clear()
	text_label.text = ""


func add_entry(message: String, category: StringName = &"info") -> void:
	var hex: String = CATEGORY_COLORS.get(category, "#efe4c4")
	var safe := message.replace("[", "[lb]")
	_lines.append("[color=%s]• %s[/color]" % [hex, safe])
	if _lines.size() > MAX_LINES:
		_lines.pop_front()
	text_label.text = "\n".join(_lines)
