class_name TimeOfDaySystem
extends RefCounted
## Cztery pory dnia powiązane z postępem cyklu kampanii (nie losowa dekoracja):
## Poranek -> Dzień -> Popołudnie -> Wieczór. Steruje oświetleniem CanvasModulate,
## światłami w oknach/latarniach i aktywnością mieszkańców na osiedlu.

enum Period { MORNING, DAY, AFTERNOON, EVENING }

const PERIOD_INFO := {
	Period.MORNING: {
		"name": "Poranek",
		"clock": "07:30",
		"modulate": Color(0.84, 0.89, 0.96, 1.0),
		"lights_alpha": 0.25,
		"npc_activity": 0.65,
		"fog_boost": 0.14,
	},
	Period.DAY: {
		"name": "Dzień",
		"clock": "11:20",
		"modulate": Color(1.0, 1.0, 1.0, 1.0),
		"lights_alpha": 0.0,
		"npc_activity": 1.0,
		"fog_boost": 0.0,
	},
	Period.AFTERNOON: {
		"name": "Popołudnie",
		"clock": "15:45",
		"modulate": Color(1.0, 0.90, 0.78, 1.0),
		"lights_alpha": 0.30,
		"npc_activity": 0.90,
		"fog_boost": 0.0,
	},
	Period.EVENING: {
		"name": "Wieczór",
		"clock": "19:50",
		"modulate": Color(0.50, 0.54, 0.68, 1.0),
		"lights_alpha": 0.92,
		"npc_activity": 0.45,
		"fog_boost": 0.04,
	},
}

var current_period: Period = Period.MORNING


func reset() -> void:
	current_period = Period.MORNING


## Automatycznie aktualizuje porę dnia na podstawie fazy oraz zużytych Punktów Dnia.
func sync_with_cycle(phase: StringName, day_ap: int, day_ap_max: int) -> void:
	if phase == &"morning":
		current_period = Period.MORNING
		return
	if phase == &"evening":
		current_period = Period.EVENING
		return
	# Na mapie osiedla pora płynie wraz z realizacją zadań!
	var spent := maxi(0, day_ap_max - day_ap)
	if day_ap <= 0:
		current_period = Period.EVENING
	elif spent == 0:
		current_period = Period.MORNING
	elif spent == 1:
		current_period = Period.DAY
	else:
		current_period = Period.AFTERNOON


func get_info() -> Dictionary:
	return PERIOD_INFO.get(current_period, PERIOD_INFO[Period.DAY])


func get_name_pl() -> String:
	return String(get_info().get("name", "Dzień"))


func get_clock_text() -> String:
	return String(get_info().get("clock", "12:00"))


func get_modulate(weather_tint: Color = Color.WHITE) -> Color:
	var base: Color = get_info().get("modulate", Color.WHITE)
	return Color(
		base.r * weather_tint.r,
		base.g * weather_tint.g,
		base.b * weather_tint.b,
		1.0
	)


func get_lights_alpha() -> float:
	return float(get_info().get("lights_alpha", 0.0))


func get_npc_activity() -> float:
	return float(get_info().get("npc_activity", 1.0))


func to_dict() -> Dictionary:
	return {"current_period": int(current_period)}


func from_dict(d: Dictionary) -> void:
	var p := int(d.get("current_period", 0))
	current_period = clampi(p, 0, Period.size() - 1) as Period
