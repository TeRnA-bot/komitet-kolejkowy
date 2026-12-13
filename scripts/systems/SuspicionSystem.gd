class_name SuspicionSystem
extends RefCounted
## Wspólne reguły wskaźnika Podejrzeń (sama wartość jest w GameState).
##   0–30  Spokój · 31–60 Czujność · 61–85 Wysokie ryzyko · 86–100 Alarm

enum Tier { CALM, ALERT, HIGH_RISK, ALARM }

const TIER_NAMES := ["Spokój", "Czujność", "Wysokie ryzyko", "Alarm"]
const TIER_COLORS := [Color("71c94b"), Color("e0c341"), Color("e07a35"), Color("d6453a")]


static func get_tier(value: float) -> int:
	if value <= 30.0:
		return Tier.CALM
	if value <= 60.0:
		return Tier.ALERT
	if value <= 85.0:
		return Tier.HIGH_RISK
	return Tier.ALARM


static func tier_name(tier: int) -> String:
	return TIER_NAMES[clampi(tier, 0, TIER_NAMES.size() - 1)]


static func tier_color(tier: int) -> Color:
	return TIER_COLORS[clampi(tier, 0, TIER_COLORS.size() - 1)]


## Mnożnik skuteczności patrolu: 0.5 przy zerowych Podejrzeniach, 1.5 przy pełnym alarmie.
static func detection_multiplier(value: float) -> float:
	return 0.5 + clampf(value, 0.0, 100.0) / 100.0


## Szansa, że patrol "wyłapie" jednostkę o danym ryzyku.
static func detection_chance(risk: float, suspicion: float) -> float:
	return clampf(risk / 100.0 * detection_multiplier(suspicion), 0.02, 0.95)
