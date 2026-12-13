class_name MissionData
extends Resource
## Opis pojedynczej misji osiedlowej (kolejka, naprawa, konflikt sąsiedzki).

enum MissionType { QUEUE, REPAIR, CONFLICT, WATER_LEAK, INVESTIGATION }

@export var id: StringName = &"mission"
@export var title: String = "Misja"
@export var location_id: StringName = &"block_flats"
@export var type: MissionType = MissionType.QUEUE
@export var chapter: int = 1
@export var min_day: int = 1
@export var action_cost: int = 1
@export var is_main: bool = false
@export_multiline var summary: String = ""
@export_multiline var briefing: String = ""
@export var recommended_members: PackedStringArray = PackedStringArray()

@export_group("Specyfika misji")
## Dla QUEUE: ścieżka do LevelData (.tres).
@export var queue_level_path: String = ""
## Dla REPAIR: wariant awarii ("elevator" lub "heating").
@export var repair_scenario_id: StringName = &"elevator"
## Dla CONFLICT: wariant dialogu ("noisy_radio" lub "rival_committee").
@export var conflict_scenario_id: StringName = &"noisy_radio"

@export_group("Nagrody i kary (bazowe)")
@export var reward_trust: int = 12
@export var penalty_trust: int = -8
@export var reward_goods_key: String = ""
@export var reward_goods_amount: int = 0
@export var cost_parts: int = 0
@export var cost_materials: int = 0
@export var suspicion_risk: float = 0.0
@export var building_condition_reward: int = 0
@export var building_condition_penalty: int = 0
@export var story_flag_win: StringName = &""
@export var story_flag_fail: StringName = &""
@export var resident_id: StringName = &""
