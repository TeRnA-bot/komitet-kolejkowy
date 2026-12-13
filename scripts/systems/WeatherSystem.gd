class_name WeatherSystem
extends RefCounted
## System 6 wariantów pogody powiązany z dniami kampanii i wpływający na rozgrywkę.

enum Weather { CLOUDY, LIGHT_RAIN, HEAVY_RAIN, SNOW, FOG, CLEARING }

const WEATHER_INFO := {
	Weather.CLOUDY: {
		"name": "Pochmurno",
		"icon": "res://assets/icons/weather_cloudy.png",
		"effect": "Typowy szary dzień na osiedlu (brak modyfikatorów).",
		"queue_drain_mult": 1.0,
		"repair_extra_risk": 0,
		"is_rainy": false,
		"tint": Color(0.95, 0.96, 0.98, 1.0),
	},
	Weather.LIGHT_RAIN: {
		"name": "Lekki deszcz",
		"icon": "res://assets/icons/weather_light_rain.png",
		"effect": "Mokre chodniki: Cierpliwość w kolejce spada o 12% szybciej.",
		"queue_drain_mult": 1.12,
		"repair_extra_risk": 0,
		"is_rainy": true,
		"tint": Color(0.86, 0.90, 0.95, 1.0),
	},
	Weather.HEAVY_RAIN: {
		"name": "Ulewa",
		"icon": "res://assets/icons/weather_heavy_rain.png",
		"effect": "Ulewa i kałuże: Cierpliwość spada o 25% szybciej, wyższa wilgoć przy naprawach.",
		"queue_drain_mult": 1.25,
		"repair_extra_risk": 1,
		"is_rainy": true,
		"tint": Color(0.76, 0.81, 0.88, 1.0),
	},
	Weather.SNOW: {
		"name": "Śnieg",
		"icon": "res://assets/icons/weather_snow.png",
		"effect": "Mróz i śnieg: Cierpliwość w kolejce spada o 25% szybciej, wolniejszy ruch.",
		"queue_drain_mult": 1.25,
		"repair_extra_risk": 1,
		"is_rainy": false,
		"tint": Color(0.88, 0.93, 1.0, 1.0),
	},
	Weather.FOG: {
		"name": "Mgła",
		"icon": "res://assets/icons/weather_fog.png",
		"effect": "Gęsta mgła osiedlowa: Patrol MO mniej skuteczny (-15% szansy wykrycia).",
		"queue_drain_mult": 1.0,
		"repair_extra_risk": 0,
		"is_rainy": false,
		"tint": Color(0.90, 0.92, 0.91, 1.0),
	},
	Weather.CLEARING: {
		"name": "Przejaśnienia",
		"icon": "res://assets/icons/weather_clearing.png",
		"effect": "Lepszy nastrój na podwórku: Cierpliwość spada o 10% wolniej.",
		"queue_drain_mult": 0.90,
		"repair_extra_risk": 0,
		"is_rainy": false,
		"tint": Color(1.03, 1.01, 0.96, 1.0),
	},
}

## Zaplanowany przebieg pogody w 7-dniowym Rozdziale I (powiązany z wydarzeniami).
const CAMPAIGN_SCHEDULE := [
	Weather.CLOUDY,      # Dzień 1: Pierwsze zebranie
	Weather.LIGHT_RAIN,  # Dzień 2: Awaria na osiedlu
	Weather.FOG,         # Dzień 3: Konkurencyjny Komitet
	Weather.CLEARING,    # Dzień 4: Zaginiony Wigry 3
	Weather.HEAVY_RAIN,  # Dzień 5: Wielka dostawa
	Weather.SNOW,        # Dzień 6: Kontrola administracji
	Weather.CLEARING,    # Dzień 7: Wielkie zebranie
]

var current_weather: Weather = Weather.CLOUDY


func reset() -> void:
	current_weather = Weather.CLOUDY


func set_for_day(day_number: int) -> void:
	var idx := clampi(day_number - 1, 0, CAMPAIGN_SCHEDULE.size() - 1)
	if day_number > CAMPAIGN_SCHEDULE.size():
		idx = (day_number - 1) % CAMPAIGN_SCHEDULE.size()
	current_weather = CAMPAIGN_SCHEDULE[idx]


func get_info() -> Dictionary:
	return WEATHER_INFO.get(current_weather, WEATHER_INFO[Weather.CLOUDY])


func get_name_pl() -> String:
	return String(get_info().get("name", "Pochmurno"))


func get_effect_text() -> String:
	return String(get_info().get("effect", ""))


func get_icon_path() -> String:
	return String(get_info().get("icon", "res://assets/icons/weather_cloudy.png"))


func get_queue_drain_multiplier() -> float:
	return float(get_info().get("queue_drain_mult", 1.0))


func get_patrol_multiplier() -> float:
	return 0.85 if current_weather == Weather.FOG else 1.0


func is_rainy() -> bool:
	return bool(get_info().get("is_rainy", false))


func to_dict() -> Dictionary:
	return {"current_weather": int(current_weather)}


func from_dict(d: Dictionary) -> void:
	var w := int(d.get("current_weather", 0))
	current_weather = clampi(w, 0, Weather.size() - 1) as Weather
