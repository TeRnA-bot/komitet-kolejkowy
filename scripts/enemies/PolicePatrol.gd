class_name PolicePatrol
extends Enemy
## PATROL MO – wykrywa nieprawidłowości (w umownym, humorystycznym wydaniu).
## Spaceruje wzdłuż kolejki i co pewien czas sprawdza krótki odcinek (podświetlony).
## Każda jednostka gracza w strefie może zostać "spisana" z szansą zależną od jej
## ryzyka (bazowe + kombinowanie) i globalnych Podejrzeń. Spisana wraca do rezerwy.
## Przy Wysokim ryzyku patrol idzie prosto do najbardziej podejrzanej jednostki.

const SIDE_OFFSET := 26.0

var patrol_slot := 6.0
var target_slot := 10.0
var check_from := -1
var check_to := -1


func _on_setup() -> void:
	patrol_slot = controller.rng.randf_range(3.0, 10.0)
	position = _slot_to_position(patrol_slot)
	_pick_walk_target()


func _enemy_process(delta: float) -> void:
	if controller == null:
		return
	if phase == Phase.IDLE:
		var speed := data.move_speed / maxf(controller.queue_path.slot_spacing, 1.0)
		if alarm_mode:
			speed *= 1.5
		if absf(target_slot - patrol_slot) < 0.05:
			_pick_walk_target()
		else:
			patrol_slot = move_toward(patrol_slot, target_slot, speed * delta)
	move_target = _slot_to_position(patrol_slot)


func _begin_action() -> void:
	var center := roundi(patrol_slot)
	check_from = maxi(0, center - data.zone_radius)
	check_to = mini(controller.queue.capacity - 1, center + data.zone_radius)
	controller.show_zone(self, check_from, check_to, Palette.MO_BLUE, data.windup_time)
	for unit in _units_in_zone():
		unit.mark_threat(data.windup_time, Palette.MO_BLUE.lightened(0.4))
	say("Kontrola! Dowodzik proszę.", data.windup_time)
	controller.log_event("Patrol MO kontroluje miejsca %d–%d!" % [check_from + 1, check_to + 1], &"patrol")
	controller.hint_once(&"patrol", "Patrol sprawdza podświetlone miejsca. Jednostki z czerwonymi kropkami ryzyka lepiej na chwilę wycofać albo przestawić.")
	start_windup(data.windup_time)


func _resolve_action() -> void:
	controller.hide_zone(self)
	var suspects := _units_in_zone()
	if suspects.is_empty():
		say("Wszystko w porządku.")
	for unit in suspects:
		var weather_mod := GameState.weather.get_patrol_multiplier() if GameState.campaign_mode else 1.0
		var chance := SuspicionSystem.detection_chance(unit.get_risk() * data.power * weather_mod, GameState.suspicion)
		if controller.rng.randf() < chance:
			say(unit.g("Pan pójdzie ze mną!", "Pani pójdzie ze mną!"))
			controller.patrol_remove_unit(unit)
		else:
			controller.log_event("%s ma czyste papiery (szansa wpadki była %d%%)."
					% [unit.display_name, roundi(chance * 100.0)], &"patrol")
	check_from = -1
	check_to = -1
	_pick_walk_target()
	schedule_next_action()


func _units_in_zone() -> Array[Unit]:
	var result: Array[Unit] = []
	if check_from < 0:
		return result
	for unit in controller.get_queued_units():
		var idx := controller.queue.index_of(unit)
		if idx >= check_from and idx <= check_to:
			result.append(unit)
	return result


func _pick_walk_target() -> void:
	var max_slot := maxf(1.0, float(controller.queue.size() - 1))
	if SuspicionSystem.get_tier(GameState.suspicion) >= SuspicionSystem.Tier.HIGH_RISK:
		var risky := _riskiest_unit()
		if risky != null:
			target_slot = float(controller.queue.index_of(risky))
			return
	target_slot = controller.rng.randf_range(1.0, max_slot)


func _riskiest_unit() -> Unit:
	var best: Unit = null
	for unit in controller.get_queued_units():
		if best == null or unit.get_risk() > best.get_risk():
			best = unit
	return best


func _slot_to_position(slot: float) -> Vector2:
	return controller.queue_path.get_side_position(slot, SIDE_OFFSET)


func _draw_body() -> Dictionary:
	if _sprite_sheet != null:
		return super._draw_body()
	var a := PixelArt.draw_person(self, {
		"body": data.body_color,
		"legs": data.body_color.darkened(0.35),
		"hair": Palette.INK,
		"facing": facing,
		"step": get_walk_step(),
	})
	var torso_top: int = a["torso_top"]
	var torso_h: int = a["torso_h"]
	var hw: int = a["hw"]
	var head_top: int = a["head_top"]
	var hx: int = a["hx"]
	var head_w: int = a["head_w"]
	# Pas, czapka z daszkiem i otokiem
	draw_rect(Rect2(-hw, torso_top + torso_h - 3, hw * 2, 1), Palette.CREAM)
	draw_rect(Rect2(-hw + 1, torso_top, 1, torso_h - 3), Palette.CREAM)
	draw_rect(Rect2(hx - 1, head_top - 2, head_w + 2, 3), data.body_color.darkened(0.2))
	draw_rect(Rect2(hx - 1, head_top, head_w + 2, 1), data.accent_color)
	var visor_x := hx + head_w if facing > 0 else hx - 2
	draw_rect(Rect2(visor_x, head_top + 1, 2, 1), Palette.INK)
	return a
