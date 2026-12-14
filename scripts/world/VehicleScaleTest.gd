class_name VehicleScaleTest
extends Node2D
## Scena kontrolna wspólnej skali świata v0.7 (640 × 360, 1984).
## Ustawia obok siebie w identycznej skali i perspektywie 3/4:
## Człowieka (1,72 m) oraz Fiat 126p, Syrenę 105, Fiat 125p, Żuka A07, Nysę 522,
## Stara 200, Jelcza 043 „Ogórek”, Jelcza PR110 i przegubowego Ikarusa 280.

const ROW_TOP := [
	{"kind": "human",    "label": "Człowiek\n1,72 m · 27 px"},
	{"kind": "fiat126p", "label": "Fiat 126p\n3,05 m · 42 px"},
	{"kind": "syrena",   "label": "Syrena 105\n4,04 m · 56 px"},
	{"kind": "fiat125p", "label": "Fiat 125p\n4,23 m · 58 px"},
	{"kind": "zuk",      "label": "Żuk A07\n4,31 m · 64 px"},
	{"kind": "nysa",     "label": "Nysa 522\n4,50 m · 68 px"},
	{"kind": "star200",  "label": "Star 200\n6,65 m · 92 px"},
]

const ROW_BOTTOM := [
	{"kind": "human",        "label": "Człowiek\n1,72 m"},
	{"kind": "fiat126p",     "label": "Maluch\n42 px (1.0×)"},
	{"kind": "jelcz_ogorek", "label": "Jelcz 043 „Ogórek”\n10,9 m · 126 px (3.0×)"},
	{"kind": "jelcz_pr110",  "label": "Jelcz PR110\n12,0 m · 136 px (3.24×)"},
	{"kind": "ikarus_280",   "label": "Ikarus 280\n16,5 m · 168 px (4.00×)"},
]

var spawned_items: Array[Dictionary] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spawn_lineup()


func _spawn_lineup() -> void:
	_build_row(ROW_TOP, 148.0, 28.0)
	_build_row(ROW_BOTTOM, 304.0, 22.0)


func _build_row(items: Array, baseline_y: float, start_x: float) -> void:
	var x := start_x
	for item in items:
		var kind: String = item["kind"]
		var spr := Sprite2D.new()
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var visual_w := 24.0
		if kind == "human":
			var tex := load("res://assets/sprites/characters/npc_worker.png") as Texture2D
			spr.texture = tex
			spr.hframes = 6
			spr.frame = 0
			spr.scale = Vector2(0.86, 0.86)
			spr.offset = Vector2(0, -16)
			visual_w = 24.0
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
			var anchor_y := float(spec.get("anchor_y", tex.get_height() * 0.78)) if tex != null else 38.0
			spr.offset = Vector2(0.0, (tex.get_height() * 0.5 - anchor_y) if tex != null else 0.0)
			visual_w = float(spec.get("target_len_px", 58.0))
		var center_x := x + visual_w * 0.5
		spr.position = Vector2(center_x, baseline_y).round()
		add_child(spr)
		spawned_items.append({
			"kind": kind,
			"label": item["label"],
			"pos": Vector2(center_x, baseline_y),
			"visual_w": visual_w,
		})
		x += visual_w + 22.0


func _draw() -> void:
	# Tło tablicy technicznej + pasy asfaltu
	draw_rect(Rect2(0, 0, 640, 360), Color("26282a"))
	draw_rect(Rect2(0, 0, 640, 26), Color("1b1d1e"))
	draw_line(Vector2(0, 26), Vector2(640, 26), Color("a8893c"), 1.5)
	PixelArt.draw_text_centered(self, 320.0, 17.0, "TEST SKALI POJAZDÓW 1984 (WSPÓLNA SKALA ŚWIATA · CZŁOWIEK = 27 PX)", 8, Color("f0e6cc"))

	# Dwie jezdnie asfaltowe dla rzędów kontrolnych
	for by in [148.0, 304.0]:
		draw_rect(Rect2(10, by - 52, 620, 64), Color("36383a"))
		draw_line(Vector2(10, by + 2), Vector2(630, by + 2), Color("d6c98e", 0.55), 1.0)
		draw_rect(Rect2(10, by - 52, 620, 64), Color("525658"), false, 1.0)

	# Podpisy i wymiary pod każdym pojazdem
	for it in spawned_items:
		var p: Vector2 = it["pos"]
		var w: float = it["visual_w"]
		draw_line(Vector2(p.x - w * 0.5, p.y + 8), Vector2(p.x + w * 0.5, p.y + 8), Color("67d47a"), 1.5)
		var lines := String(it["label"]).split("\n")
		for li in range(lines.size()):
			PixelArt.draw_text_centered(self, p.x, p.y + 20.0 + li * 9.0, lines[li], 6, Color("e6dfcc") if li == 0 else Color("a8b89a"))
