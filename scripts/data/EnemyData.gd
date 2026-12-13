class_name EnemyData
extends Resource
## Parametry przeciwnika (res://data/enemies/*.tres).

@export var id: StringName = &"enemy"
@export var display_name: String = "Przeciwnik"
@export_multiline var description: String = ""

@export_group("Rytm działania")
## Średni czas między akcjami (s).
@export var action_interval: float = 10.0
@export var first_action_delay: float = 8.0
## Czas telegrafowania akcji – gracz może wtedy zareagować.
@export var windup_time: float = 2.5
## Dodatkowa przerwa po nieudanej akcji.
@export var stun_on_fail: float = 3.0
## Mnożnik odstępu między akcjami przy Podejrzeniach na poziomie ALARM.
@export var alarm_interval_multiplier: float = 0.6

@export_group("Siła")
## Cwaniak: bazowa szansa wepchnięcia (0..1). Patrol: mnożnik ryzyka jednostek.
@export var power: float = 0.9
@export var patience_damage: float = 12.0
## Patrol: ile miejsc w każdą stronę od jego pozycji jest sprawdzanych.
@export var zone_radius: int = 1
## Prędkość chodu w pikselach na sekundę.
@export var move_speed: float = 60.0

@export_group("Wygląd")
@export var body_color: Color = Color(1, 0.3, 0.7)
@export var accent_color: Color = Color(1, 1, 1)
