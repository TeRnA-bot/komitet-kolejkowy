class_name MemberData
extends Resource
## Definicja członka Komitetu Osiedlowego (5 grywalnych postaci w systemie Komitetu).

@export var id: StringName = &"member"
@export var display_name: String = "Członek Komitetu"
@export var short_name: String = "Członek"
@export var role: String = ""
@export_multiline var bio: String = ""
@export var feminine: bool = false

@export_group("Grafika")
@export var portrait_path: String = ""
@export var sprite_path: String = ""

@export_group("Parametry i specjalizacje (1-5)")
@export_range(1, 5) var stat_social: int = 2
@export_range(1, 5) var stat_logistics: int = 2
@export_range(1, 5) var stat_scout: int = 2
@export_range(1, 5) var stat_repair: int = 2
@export_range(1, 5) var stat_support: int = 2
@export var base_trust: int = 60
@export var skills: PackedStringArray = PackedStringArray()
@export var queue_unit_scene_path: String = ""
@export_multiline var mission_bonus_summary: String = ""
