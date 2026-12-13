class_name SegmentedBar
extends Control
## Segmentowany pasek statusu (Cierpliwość / Podejrzenia / Zaufanie) w stylu 1. referencji.

@export var segments: int = 12
@export var ratio: float = 0.5:
	set(v):
		ratio = clampf(v, 0.0, 1.0)
		queue_redraw()
@export var fill_color: Color = Palette.PATIENCE_HIGH:
	set(v):
		fill_color = v
		queue_redraw()
@export var empty_color: Color = Color("121722")


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 2.0 or h <= 2.0 or segments <= 0:
		return
	draw_rect(Rect2(0, 0, w, h), Palette.UI_BORDER)
	draw_rect(Rect2(1, 1, w - 2, h - 2), empty_color)
	var inner_w := w - 4.0
	var inner_h := h - 4.0
	var gap := 1.0
	var seg_w := maxf(1.0, (inner_w - gap * (segments - 1)) / float(segments))
	var lit_count := int(roundf(ratio * segments))
	if ratio > 0.0 and lit_count == 0:
		lit_count = 1
	for i in range(segments):
		var sx := 2.0 + i * (seg_w + gap)
		var col := fill_color if i < lit_count else Color("202838")
		draw_rect(Rect2(sx, 2.0, seg_w, inner_h), col)
		if i < lit_count and inner_h >= 4.0:
			draw_rect(Rect2(sx, 2.0, seg_w, 1.0), col.lightened(0.22))
