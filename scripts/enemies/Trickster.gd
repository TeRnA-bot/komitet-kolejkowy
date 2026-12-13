class_name Trickster
extends Enemy
## CWANIAK Z INNEGO OSIEDLA – naciska na kolejkę.
## Wybiera słabą jednostkę (niska odporność), podchodzi, przez chwilę telegrafuje,
## a potem próbuje wepchnąć kumpla tuż przed nią – cel i wszyscy za nim cofają się
## o jedno miejsce, a kumpel zjada część towaru.
## Kontra: „A ja tu stałam!” Babci blokuje przepchnięcie jej i osoby tuż ZA nią;
## sama obecność Babci przed celem obniża szansę cwaniaka o połowę.

const SIDE_OFFSET := -16.0
const LOUNGE_OFFSET := -28.0

var target_unit: Unit = null


func _on_setup() -> void:
	var slot := float(controller.queue.size()) * 0.6
	position = controller.queue_path.get_side_position(slot, LOUNGE_OFFSET)


func _enemy_process(_delta: float) -> void:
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
	if target == null or target.state != Unit.State.QUEUED:
		say("Eee, nieważne...")
		_retreat()
		schedule_next_action()
		return
	if controller.queue.index_of(target) <= 0:
		say("Za późno, kurde.")
		_retreat()
		schedule_next_action()
		return
	if is_target_protected(target):
		say("Dobra, dobra, babciu!")
		controller.log_event("„A ja tu stałam!” – cwaniak odbija się od Babci i odchodzi z kwitkiem.", &"good")
		_retreat()
		schedule_next_action(get_action_interval() + data.stun_on_fail + 3.0)
		return
	if controller.rng.randf() < get_push_chance(target):
		say("Siema, ziom!")
		controller.trickster_cut_in(target, self, data.patience_damage)
		_retreat()
		schedule_next_action()
	else:
		say("Ała! Dobra, już...")
		controller.log_event("%s nie daje się przepchnąć cwaniakowi!" % target.display_name, &"good")
		_retreat()
		schedule_next_action(get_action_interval() + data.stun_on_fail + target.get_push_resist_bonus_stun())


func is_target_protected(target: Unit) -> bool:
	if target.blocks_push():
		return true
	var ahead := controller.queue.get_at(controller.queue.index_of(target) - 1) as Unit
	return ahead != null and ahead.protects_unit_behind()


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
	if _sprite_sheet != null:
		var res := super._draw_body()
		if phase == Phase.WINDUP and fmod(anim_time, 0.3) < 0.15:
			draw_rect(Rect2(-9, -26, 18, 27), Palette.NEON_PINK, false, 1.0)
		return res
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
	# Dres z paskami, złoty łańcuch, ciemne okulary
	draw_rect(Rect2(-hw, torso_top, 1, torso_h), data.accent_color)
	draw_rect(Rect2(hw - 1, torso_top, 1, torso_h), data.accent_color)
	draw_rect(Rect2(-2, torso_top + 1, 4, 1), Palette.NEON_YELLOW)
	var shades_x := hx + head_w - 4 if facing > 0 else hx
	draw_rect(Rect2(shades_x, head_top + 3, 4, 1), Palette.INK)
	if phase == Phase.WINDUP and fmod(anim_time, 0.3) < 0.15:
		draw_rect(Rect2(-hw - 2, head_top - 2, hw * 2 + 4, -head_top + 2), Palette.NEON_PINK, false, 1.0)
	return a
