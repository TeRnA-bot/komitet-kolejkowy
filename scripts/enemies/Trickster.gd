class_name Trickster
extends Enemy
## CWANIAK Z INNEGO OSIEDLA – naciska na kolejkę (Etap 4 v0.8).
## Wybiera słabą jednostkę, podchodzi, telegrafuje, a potem próbuje wepchnąć kumpla przed nią.
## Kontra: „A ja tu stałam!” Babci zatrzymuje i odrzuca Cwaniaka przy próbie przepchnięcia
## Babci LUB osoby stojącej bezpośrednio ZA nią (slot + 1) — nie wpływa na osoby 2+ miejsca dalej!

const SIDE_OFFSET := -16.0
const LOUNGE_OFFSET := -28.0

var target_unit: Unit = null
var bounce_anim_left: float = 0.0
var last_block_reason: String = ""


func _on_setup() -> void:
	var slot := float(controller.queue.size()) * 0.6
	position = controller.queue_path.get_side_position(slot, LOUNGE_OFFSET)


func stun(duration: float) -> void:
	if phase == Phase.INACTIVE:
		return
	target_unit = null
	_windup_timer.stop()
	_retreat()
	schedule_next_action(maxf(duration, 1.0))


func _enemy_process(delta: float) -> void:
	if bounce_anim_left > 0.0:
		bounce_anim_left = maxf(0.0, bounce_anim_left - delta)
	if phase == Phase.WINDUP and target_unit != null and target_unit.state == Unit.State.QUEUED:
		var idx := controller.queue.index_of(target_unit)
		move_target = controller.queue_path.get_side_position(float(idx) - 0.5, SIDE_OFFSET)


func _begin_action() -> void:
	target_unit = _pick_target()
	if target_unit == null:
		_wander()
		schedule_next_action(3.0)
		return
	target_unit.mark_threat(data.windup_time, Palette.NEON_PINK)
	say("Ej, kolega tu stał!", data.windup_time)
	controller.log_event("Cwaniak upatrzył sobie: %s! (szansa wepchnięcia %d%%)"
			% [target_unit.display_name, roundi(get_push_chance(target_unit) * 100.0)], &"enemy")
	controller.hint_once(&"trickster", "Cwaniak celuje w słabszych. Babcia z „A ja tu stałam!” chroni siebie i osobę stojącą tuż ZA nią.")
	start_windup(data.windup_time)


func _resolve_action() -> void:
	var target := target_unit
	target_unit = null
	try_push_target(target)


## Publiczne rozstrzygnięcie próby przepchnięcia (używane w grze i testach automatycznych Etapu 4!).
## Zwraca: &"blocked_by_grandma" | &"pushed" | &"resisted" | &"invalid".
func try_push_target(target: Unit, forced_roll: float = -1.0) -> StringName:
	last_block_reason = ""
	if target == null or target.state != Unit.State.QUEUED:
		say("Eee, nieważne...")
		_retreat()
		schedule_next_action()
		return &"invalid"
	if controller.queue.index_of(target) <= 0:
		say("Za późno, kurde.")
		_retreat()
		schedule_next_action()
		return &"invalid"

	if is_target_protected(target):
		var protector := get_protector_of(target)
		_bounce_off_shield(target, protector)
		return &"blocked_by_grandma"

	var roll := forced_roll if forced_roll >= 0.0 else controller.rng.randf()
	if roll < get_push_chance(target):
		say("Siema, ziom!")
		controller.trickster_cut_in(target, self, data.patience_damage)
		_retreat()
		schedule_next_action()
		return &"pushed"
	else:
		say("Ała! Dobra, już...")
		controller.log_event("%s nie daje się przepchnąć cwaniakowi!" % target.display_name, &"good")
		_retreat()
		schedule_next_action(get_action_interval() + data.stun_on_fail + target.get_push_resist_bonus_stun())
		return &"resisted"


func _bounce_off_shield(target: Unit, protector: Unit) -> void:
	bounce_anim_left = 0.85
	say("Ała! Dobra, babciu, nie pcham się!", 2.8)
	# Wyraźny odskok Cwaniaka w tył i podświetlenie ochronnej Babci!
	position += Vector2(-14.0, -8.0)
	_retreat()
	if protector != null:
		protector.flash(Palette.AMBER_LAMP)
	target.flash(Color("7fe685"))
	if controller.effects_node != null:
		FloatingText.spawn(controller.effects_node, target.position + Vector2(0, -28), "ODBITO! A JA TU STAŁAM!", Color("7fe685"))
	if AudioManager != null:
		AudioManager.play_stamp()
	if protector != null and protector == target:
		last_block_reason = "Babcia zablokowała próbę przepchnięcia samej siebie!"
		controller.log_event("„A JA TU STAŁAM!” – Cwaniak odbił się od osłony %s i musiał się wycofać!" % target.display_name, &"good")
	elif protector != null:
		last_block_reason = "%s obroniła %s bezpośrednio za sobą!" % [protector.display_name, target.display_name]
		controller.log_event("„A JA TU STAŁAM!” – %s zatrzymała Cwaniaka próbującego przepchnąć %s za jej plecami!" % [
			protector.display_name, target.display_name
		], &"good")
	else:
		last_block_reason = "Osłona zatrzymała Cwaniaka!"
		controller.log_event("„A JA TU STAŁAM!” – Cwaniak odbity od chronionej kolejki!", &"good")
	schedule_next_action(get_action_interval() + data.stun_on_fail + 3.0)


func get_protector_of(target: Unit) -> Unit:
	if target == null or target.state != Unit.State.QUEUED:
		return null
	if target.blocks_push():
		return target
	var idx := controller.queue.index_of(target)
	if idx <= 0:
		return null
	var ahead := controller.queue.get_at(idx - 1) as Unit
	if ahead != null and ahead.protects_unit_behind():
		return ahead
	return null


func is_target_protected(target: Unit) -> bool:
	return get_protector_of(target) != null


func get_push_chance(target: Unit) -> float:
	var chance := data.power * (1.0 - target.data.resistance)
	var ahead := controller.queue.get_at(controller.queue.index_of(target) - 1) as Unit
	if ahead != null:
		chance *= ahead.get_guard_factor()
	return clampf(chance, 0.0, 0.95)


## Losowanie ważone: im mniejsza odporność, tym chętniej wybierany cel.
func _pick_target() -> Unit:
	var candidates: Array[Unit] = []
	var total := 0.0
	for unit in controller.get_queued_units():
		if controller.queue.index_of(unit) < 1:
			continue
		candidates.append(unit)
		total += _target_weight(unit)
	if candidates.is_empty():
		return null
	var roll := controller.rng.randf() * total
	for unit in candidates:
		roll -= _target_weight(unit)
		if roll <= 0.0:
			return unit
	return candidates[candidates.size() - 1]


func _target_weight(unit: Unit) -> float:
	return 1.15 - unit.data.resistance


func _retreat() -> void:
	move_target = position + Vector2(-6, LOUNGE_OFFSET - SIDE_OFFSET)


func _wander() -> void:
	var max_slot := maxf(1.0, float(controller.queue.size() - 1))
	var slot := controller.rng.randf_range(1.0, max_slot)
	move_target = controller.queue_path.get_side_position(slot, LOUNGE_OFFSET)


func _draw_body() -> Dictionary:
	var res: Dictionary
	if _sprite_sheet != null:
		res = super._draw_body()
		if phase == Phase.WINDUP and fmod(anim_time, 0.3) < 0.15:
			draw_rect(Rect2(-9, -26, 18, 27), Palette.NEON_PINK, false, 1.0)
	else:
		var a := PixelArt.draw_person(self, {
			"body": data.body_color,
			"legs": data.body_color.darkened(0.25),
			"hair": Palette.INK,
			"facing": facing,
			"step": get_walk_step(),
		})
		var torso_top: int = a["torso_top"]
		var hw: int = a["hw"]
		var torso_h: int = a["torso_h"]
		var head_top: int = a["head_top"]
		var hx: int = a["hx"]
		var head_w: int = a["head_w"]
		draw_rect(Rect2(-hw, torso_top, 1, torso_h), data.accent_color)
		draw_rect(Rect2(hw - 1, torso_top, 1, torso_h), data.accent_color)
		draw_rect(Rect2(-2, torso_top + 1, 4, 1), Palette.NEON_YELLOW)
		var shades_x := hx + head_w - 4 if facing > 0 else hx
		draw_rect(Rect2(shades_x, head_top + 3, 4, 1), Palette.INK)
		if phase == Phase.WINDUP and fmod(anim_time, 0.3) < 0.15:
			draw_rect(Rect2(-hw - 2, head_top - 2, hw * 2 + 4, -head_top + 2), Palette.NEON_PINK, false, 1.0)
		res = a
	# Animacja odbicia / oszołomienia gwiazdkami po odbiciu od Babci!
	if bounce_anim_left > 0.0:
		var ang := anim_time * 12.0
		for k in range(3):
			var sp := Vector2(cos(ang + k * 2.1) * 9.0, -30.0 + sin(ang + k * 2.1) * 3.0)
			draw_rect(Rect2(sp, Vector2(2, 2)), Palette.AMBER_LAMP)
		draw_rect(Rect2(-11, -28, 22, 30), Color(0.95, 0.35, 0.35, 0.65), false, 1.5)
	return res
