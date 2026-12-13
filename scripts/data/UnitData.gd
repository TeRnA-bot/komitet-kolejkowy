class_name UnitData
extends Resource
## Statyczny opis typu jednostki gracza.
## Balans zmienia się w plikach res://data/units/*.tres – bez dotykania kodu.

@export var id: StringName = &"unit"
@export var display_name: String = "Jednostka"
## Krótka nazwa na kartę w HUD.
@export var short_name: String = "Jednostka"
@export var role: String = ""
@export_multiline var description: String = ""
## Do polskich form czasowników w komunikatach ("poszedł" / "poszła").
@export var feminine: bool = false

@export_group("Statystyki")
@export var max_patience: float = 100.0
## 0..1 – odporność na przepychanki (1 = nie da się przepchnąć).
@export_range(0.0, 1.0, 0.01) var resistance: float = 0.3
## Mobilność: im wyższa, tym krótsza "zadyszka" po zmianie miejsca.
@export var mobility: float = 1.0
## Bazowe ryzyko (0..100) sprawdzane przez Patrol MO.
@export var base_risk: float = 10.0
## Postać rysowana jako niższa (dziecko).
@export var small_body: bool = false

@export_group("Umiejętność")
@export var ability_name: String = ""
@export_multiline var ability_description: String = ""
@export var ability_cooldown: float = 15.0
## 0 = natychmiastowa; > 0 = efekt trwa tyle sekund, odnowienie liczy się po nim.
@export var ability_duration: float = 0.0

@export_group("Wygląd")
@export var body_color: Color = Color(0.5, 0.5, 0.5)
@export var legs_color: Color = Color(0.15, 0.15, 0.2)
@export var accent_color: Color = Color(1, 1, 1)
@export var hair_color: Color = Color(0.1, 0.1, 0.1)
