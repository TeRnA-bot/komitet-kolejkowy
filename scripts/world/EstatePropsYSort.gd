class_name EstatePropsYSort
extends Node2D
## Warstwa Y-sortowanych obiektów otoczenia (drzewa jesienne, latarnie, trzepak, słup ogłoszeniowy,
## ogrodzenia) w natywnym pixel-arcie TEXTURE_FILTER_NEAREST (Etap 1 v0.8).
## Dzięki umieszczeniu wewnątrz YSortWorld przechodnie i pojazdy mogą przechodzić przed lub za
## drzewami, latarniami i trzepakiem!

const PROP_PLACEMENTS := [
	# Drzewa jesienne na skrajach podwórka, parku i chodników (poza trasami AStar2D i asfaltem!)
	{"tex": "res://assets/props/courtyard/tree_autumn_a.png", "pos": Vector2(1096, 526), "off": Vector2(0, -24), "min_lod": 0},
	{"tex": "res://assets/props/courtyard/tree_autumn_b.png", "pos": Vector2(932, 514),  "off": Vector2(0, -22), "min_lod": 0},
	{"tex": "res://assets/props/courtyard/tree_autumn_a.png", "pos": Vector2(1706, 682), "off": Vector2(0, -24), "min_lod": 0},
	{"tex": "res://assets/props/courtyard/tree_autumn_b.png", "pos": Vector2(1842, 748), "off": Vector2(0, -22), "min_lod": 0},
	{"tex": "res://assets/props/courtyard/tree_autumn_a.png", "pos": Vector2(616, 268),  "off": Vector2(0, -24), "min_lod": 0},
	{"tex": "res://assets/props/courtyard/tree_autumn_b.png", "pos": Vector2(226, 378),  "off": Vector2(0, -22), "min_lod": 0},
	# Stalowy trzepak z dywanem na Centralnym Podwórku
	{"tex": "res://assets/props/courtyard/carpet_rack_full.png", "pos": Vector2(1020, 560), "off": Vector2(0, -12), "min_lod": 1},
	# Okrągły słup ogłoszeniowy przy przystanku
	{"tex": "res://assets/props/streets/advertising_pillar.png", "pos": Vector2(898, 822), "off": Vector2(0, -17), "min_lod": 1},
	# Latarnie uliczne PRL wzdłuż głównej alei i parku
	{"tex": "res://assets/props/courtyard/street_lamp.png", "pos": Vector2(368, 668), "off": Vector2(0, -19), "min_lod": 1},
	{"tex": "res://assets/props/courtyard/street_lamp.png", "pos": Vector2(698, 766), "off": Vector2(0, -19), "min_lod": 1},
	{"tex": "res://assets/props/courtyard/street_lamp.png", "pos": Vector2(1292, 650), "off": Vector2(0, -19), "min_lod": 1},
	# Ogrodzenia trawnika na Centralnym Podwórku (wewnątrz dziedzińca, z dala od dachu!)
	{"tex": "res://assets/props/courtyard/fence_segment.png", "pos": Vector2(968, 536), "off": Vector2(0, -8), "min_lod": 2},
	{"tex": "res://assets/props/courtyard/fence_segment.png", "pos": Vector2(1078, 542), "off": Vector2(0, -8), "min_lod": 2},
]

var _prop_nodes: Array[Dictionary] = []
var lod_tier: int = 1


func _ready() -> void:
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for item in PROP_PLACEMENTS:
		if not ResourceLoader.exists(item["tex"]):
			continue
		var spr := Sprite2D.new()
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.texture = load(item["tex"]) as Texture2D
		spr.position = (item["pos"] as Vector2).round()
		spr.offset = item["off"]
		add_child(spr)
		_prop_nodes.append({"node": spr, "min_lod": int(item["min_lod"])})
	set_lod_tier(lod_tier)


func set_lod_tier(tier: int) -> void:
	lod_tier = clampi(tier, 0, 2)
	for entry in _prop_nodes:
		var spr: Sprite2D = entry["node"]
		if is_instance_valid(spr):
			spr.visible = lod_tier >= int(entry["min_lod"])
