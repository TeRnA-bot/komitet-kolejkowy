class_name UpgradeData
extends Resource
## Definicja ulepszenia osiedla / siedziby Komitetu.

@export var id: StringName = &"upgrade"
@export var title: String = "Ulepszenie"
@export_multiline var description: String = ""
@export var effect_summary: String = ""
@export var cost_materials: int = 1
@export var cost_parts: int = 0
@export var cost_meat: int = 0
@export var cost_flour: int = 0
@export var bonus_morning_ap: int = 0
@export var bonus_day_ap: int = 0
@export var bonus_trust_on_buy: int = 0
@export var repair_part_discount: int = 0
@export var repair_extra_attempts: int = 0
@export var suspicion_gain_multiplier: float = 1.0
