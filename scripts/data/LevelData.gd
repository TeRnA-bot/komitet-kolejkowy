class_name LevelData
extends Resource
## Pełna definicja jednej misji kolejkowej. Nowa misja = nowy plik .tres.

@export var level_id: StringName = &"level"
@export var title: String = "Poziom"
@export var goods_name: String = "towar"
## Krótka etykieta do HUD ("Szynka").
@export var goods_short_name: String = "Towar"
@export_multiline var briefing: String = ""

@export_group("Sklep")
@export var time_limit: float = 150.0
@export var starting_stock: int = 30
## Co ile sekund kasa obsługuje osobę stojącą przy drzwiach.
@export var serve_interval: float = 6.0
@export var citizen_purchase_min: int = 1
@export var citizen_purchase_max: int = 3
@export var mate_purchase_min: int = 2
@export var mate_purchase_max: int = 3
## Ile sztuk zdobywa każda jednostka gracza, która dotrze do lady.
@export var unit_purchase: int = 3

@export_group("Kolejka")
@export var queue_capacity: int = 24
@export var initial_citizens_ahead: int = 10
@export var initial_citizens_behind: int = 3
@export var citizen_arrival_min: float = 5.0
@export var citizen_arrival_max: float = 9.0
## Utrata Cierpliwości na sekundę w kolejce.
@export var patience_drain_per_sec: float = 1.2
## Odzyskiwanie Cierpliwości na sekundę w rezerwie.
@export var reserve_regen_per_sec: float = 3.0

@export_group("Komitet")
@export var roster: Array[PackedScene] = []
## Id jednostek (UnitData.id), które zaczynają dzień już w kolejce.
@export var starting_queue_ids: PackedStringArray = PackedStringArray()
@export var enemy_scenes: Array[PackedScene] = []

@export_group("Przygotowanie (domyślne, dopóki nie ma fazy nocnej)")
@export var starting_suspicion: float = 15.0
@export var default_thermoses: int = 2
@export var default_queue_lists: int = 2
@export var default_stools: int = 1

@export_group("Wydarzenia")
## Losowe okno startu przerwy technicznej (sekundy od początku poziomu).
@export var technical_break_window: Vector2 = Vector2(45, 85)
@export var technical_break_duration: float = 12.0
@export var technical_break_drain_multiplier: float = 1.5
@export var drizzle_window: Vector2 = Vector2(20, 100)
@export var drizzle_duration: float = 18.0
@export var drizzle_drain_multiplier: float = 1.4
