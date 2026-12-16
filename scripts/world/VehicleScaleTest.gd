class_name VehicleScaleTest
extends Node2D
## Scena kontrolna wspólnej skali świata v1.0 (640 × 360, Polska 1984).
## Prezentuje obok siebie w identycznej skali i perspektywie 3/4 z góry:
## Człowieka (1,72 m = 27 px) oraz Fiat 126p (1.0×), Syrenę 105 (1.4×), Fiat 125p (1.4×),
## Poloneza (1.5×), Żuka A07 (1.5×), Nysę 522 (1.6×), Stara 200 (2.4×), Jelcza PR110 (4.0×) i Ikarusa 280 (5.4×).

const ROW_TOP := [
	{"kind": "human",    "label": "Człowiek\n27 px"},
	{"kind": "fiat126p", "label": "Fiat 126p\n36 px (1.0×)"},
	{"kind": "syrena",   "label": "Syrena 105\n50 px (1.4×)"},
	{"kind": "fiat125p", "label": "Fiat 125p\n50 px (1.4×)"},
	{"kind": "polonez",  "label": "Polonez\n54 px (1.5×)"},
	{"kind": "zuk",      "label": "Żuk A07\n54 px (1.5×)"},
	{"kind": "nysa",     "label": "Nysa 522\n58 px (1.6×)"},
	{"kind": "star200",  "label": "Star 200\n86 px (2.4×)"},
]

const ROW_BOTTOM := [
	{"kind": "human",       "label": "Człowiek\n1,72 m"},
	{"kind": "fiat126p",    "label": "Maluch\n36 px (1.0×)"},
	{"kind": "jelcz_pr110", "label": "Jelcz PR110\n144 px (4.0×)"},
	{"kind": "ikarus_280",  "label": "Ikarus 280 (przegubowy)\n194 px (5.4×)"},
]

var spawned_items: Array[Dictionary] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spawn_lineup()


func _spawn_lineup() -> void:
	_build_row(ROW_TOP, 136.0, 22.0, 18.0)
	_build_row(ROW_BOTTOM, 294.0, 56.0, 32.0)


func _build_row(items: Array, baseline_y: float, start_x: float, gap: float) -> void:
	var x := start_x
	for item in items:
		var kind: String = item["kind"]
		var spr := Sprite2D.new()
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var visual_w := 22.0
		if kind == "human":
			var tex := load("res://assets/sprites/characters/npc_worker.png") as Texture2D
			spr.texture = tex
			spr.hframes = 6
			spr.frame = 0
			spr.scale = Vector2(0.86, 0.86)
			spr.offset = Vector2(0, -16)
			visual_w = 22.0
		else:
			var spec: Dictionary = TrafficSystem.VEHICLE_SPECS[kind]
			var tex := load("res://assets/sprites/vehicles/%s_se.png" % kind) as Texture2D
			var frames := int(spec.get("frames", 1))
			if tex != null and frames == 2 and tex.get_width() < tex.get_height() * 2.2:
				frames = 1
			spr.texture = tex
			spr.hframes = frames
			spr.frame = 0
			var sc := TrafficSystem.compute_sprite_scale(kind, tex, frames)
			spr.scale = Vector2(sc, sc)
			# Wyrównaj najniższy nieprzezroczysty piksel pojazdu dokładnie do linii bazowej!
			var extra_lift := 0.0
			if tex != null:
				var img := tex.get_image()
				if img != null and not img.is_empty():
					var fw := maxi(1, int(tex.get_width() / maxi(1, frames)))
					var r := img.get_region(Rect2i(0, 0, fw, tex.get_height())).get_used_rect()
					if r.size.y > 0:
						extra_lift = float(r.end.y) - tex.get_height() * 0.5
			spr.offset = Vector2(0.0, -extra_lift)
			visual_w = float(spec.get("target_len_px", 54.0))
		var center_x := x + visual_w * 0.5
		spr.position = Vector2(center_x, baseline_y).round()
		add_child(spr)
		spawned_items.append({
			"kind": kind,
			"label": item["label"],
			"pos": Vector2(center_x, baseline_y),
			"visual_w": visual_w,
		})
		x += visual_w + gap


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("26282a"))
	draw_rect(Rect2(0, 0, 640, 26), Color("1b1d1e"))
	draw_line(Vector2(0, 26), Vector2(640, 26), Color("a8893c"), 1.5)
	PixelArt.draw_text_centered(self, 320.0, 17.0, "TEST SKALI POJAZDÓW 1984 v1.0 (CZŁOWIEK 27 PX · MALUCH 1.0× · JELCZ 4.0× · IKARUS 5.4×)", 7, Color("f0e6cc"))

	for by in [136.0, 294.0]:
		draw_rect(Rect2(10, by - 72, 620, 82), Color("36383a"))
		draw_line(Vector2(10, by + 2), Vector2(630, by + 2), Color("d6c98e", 0.55), 1.0)
		draw_rect(Rect2(10, by - 72, 620, 82), Color("525658"), false, 1.0)

	for it in spawned_items:
		var p: Vector2 = it["pos"]
		var w: float = it["visual_w"]
		draw_line(Vector2(p.x - w * 0.5, p.y + 8), Vector2(p.x + w * 0.5, p.y + 8), Color("67d47a"), 1.5)
		var lines := String(it["label"]).split("\n")
		for li in range(lines.size()):
			PixelArt.draw_text_centered(self, p.x, p.y + 21.0 + li * 9.0, lines[li], 6, Color("e6dfcc") if li == 0 else Color("a8b89a"))
