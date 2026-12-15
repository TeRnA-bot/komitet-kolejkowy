class_name Grandma
extends Unit
## BABCIA Z SIATKĄ – tank / obrońca (Etap 4 v0.8).
## Umiejętność „A ja tu stałam!”:
## • Po aktywacji Babcia wykonuje gest siatką i pojawia się dymek „A JA TU STAŁAM!”.
## • Przez 8 sekund otacza wyraźną tarczą SIEBIE oraz OSOBĘ STOJĄCĄ BEZPOŚREDNIO ZA NIĄ (slot + 1).
## • Cwaniak próbujący przepchnąć chronioną osobę zostaje zatrzymany i odbity z animacją.
## • Nie wpływa na osoby stojące 2 lub więcej miejsc dalej. Po 8 s wchodzi w 16 s odnowienia.

var gesture_timer: float = 0.0
var shield_bubble_timer: float = 0.0
var last_ctrl: DayPhaseController = null
var _protected_behind_offset: Vector2 = Vector2(-24.0, 0.0)
var _protected_behind_name: String = ""


func _get_specific_block_reason(_ctrl: DayPhaseController) -> String:
	if state != State.QUEUED:
		return "Babcia musi stać w kolejce."
	return ""


func get_ability_hint(ctrl: DayPhaseController) -> String:
	var behind_info := "osobę stojącą bezpośrednio za nią"
	if ctrl != null and state == State.QUEUED:
		var idx := ctrl.queue.index_of(self)
		var behind := ctrl.queue.get_at(idx + 1)
		if behind != null:
			behind_info = "%s (#%d)" % [behind.display_name, idx + 2]
	return "„A ja tu stałam!” (%ds ochrony, %ds odnowienia):\nBlokuje przepychanki Cwaniaka wobec Babci i %s.\nNie obejmuje osób stojących 2+ miejsca dalej." % [
		int(data.ability_duration), int(data.ability_cooldown), behind_info
	]


func perform_ability(ctrl: DayPhaseController, _target: Unit) -> bool:
	last_ctrl = ctrl
	gesture_timer = 0.75
	shield_bubble_timer = 4.5
	_update_behind_visual(ctrl)

	var my_idx := ctrl.queue.index_of(self)
	var behind := ctrl.queue.get_at(my_idx + 1)
	if behind != null:
		ctrl.log_event("%s: „A JA TU STAŁAM!” – osłona na %ds! Chroni siebie (#%d) oraz %s (#%d)."
				% [display_name, int(data.ability_duration), my_idx + 1, behind.display_name, my_idx + 2], &"good")
	else:
		ctrl.log_event("%s: „A JA TU STAŁAM!” – osłona na %ds! Chroni siebie (#%d) i miejsce bezpośrednio za nią."
				% [display_name, int(data.ability_duration), my_idx + 1], &"good")
	flash(Palette.AMBER_LAMP)
	if ctrl.effects_node != null:
		FloatingText.spawn(ctrl.effects_node, position + Vector2(0, -34), "A JA TU STAŁAM!", Palette.AMBER_LAMP)
	if AudioManager != null:
		AudioManager.play_stamp()
	return true


func advance_time(delta: float, queue_drain: float, reserve_regen: float) -> void:
	super.advance_time(delta, queue_drain, reserve_regen)
	if gesture_timer > 0.0:
		gesture_timer = maxf(0.0, gesture_timer - delta)
	if shield_bubble_timer > 0.0:
		shield_bubble_timer = maxf(0.0, shield_bubble_timer - delta)
	if ability_active_left > 0.0 and last_ctrl != null:
		_update_behind_visual(last_ctrl)
	else:
		_protected_behind_name = ""


func _update_behind_visual(ctrl: DayPhaseController) -> void:
	if ctrl == null or state != State.QUEUED:
		return
	var my_idx := ctrl.queue.index_of(self)
	if my_idx < 0:
		return
	var behind := ctrl.queue.get_at(my_idx + 1)
	if behind != null:
		_protected_behind_offset = behind.position - position
		_protected_behind_name = behind.display_name
	elif my_idx + 1 < ctrl.queue.capacity:
		_protected_behind_offset = ctrl.queue_path.get_slot_position(my_idx + 1) - position
		_protected_behind_name = ""
	else:
		_protected_behind_offset = Vector2(-24.0 * float(idle_facing), 0.0)
		_protected_behind_name = ""


func get_protected_behind_name() -> String:
	return _protected_behind_name


func blocks_push() -> bool:
	return ability_active_left > 0.0


func protects_unit_behind() -> bool:
	return ability_active_left > 0.0


func get_guard_factor() -> float:
	return 0.5


func get_push_resist_bonus_stun() -> float:
	return 4.0


func _draw_body() -> Dictionary:
	# Charakterystyczny gest Babci po aktywacji: lekki podskok i uniesiona siatka!
	var gesture_lift := -sin(gesture_timer * PI / 0.75) * 4.0 if gesture_timer > 0.0 else 0.0
	if _sprite_sheet != null:
		var frame := get_walk_step()
		var bob := get_bob() + gesture_lift
		var fw := float(_sprite_sheet.get_width()) / 3.0
		var fh := float(_sprite_sheet.get_height())
		var src := Rect2(frame * fw, 0.0, fw, fh)
		var draw_h := 34.0
		var draw_w := draw_h * (fw / maxf(1.0, fh))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))
		draw_texture_rect_region(_sprite_sheet, Rect2(-draw_w * 0.5, -draw_h + 3.0 + bob, draw_w, draw_h), src)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if gesture_timer > 0.0:
			# Uniesiona siatka ostrzegawcza nad ramieniem Babci!
			var bag_pos := Vector2(10.0 * float(facing), -24.0 + gesture_lift)
			draw_rect(Rect2(bag_pos, Vector2(6, 7)), Color("d8b96a"))
			draw_rect(Rect2(bag_pos, Vector2(6, 7)), Palette.INK, false, 1.0)
			draw_rect(Rect2(bag_pos + Vector2(1, 2), Vector2(4, 3)), Palette.PRL_RED)
		return {"head_top": -31 + int(gesture_lift)}
	var style := _base_style()
	style["long_coat"] = true
	var a := PixelArt.draw_person(self, style)
	var head_top: int = a["head_top"]
	var hx: int = a["hx"]
	var head_w: int = a["head_w"]
	var torso_top: int = a["torso_top"]
	draw_rect(Rect2(hx - 1, head_top - 1, head_w + 2, 3), data.accent_color)
	var back_x := hx - 1 if facing > 0 else hx + head_w
	draw_rect(Rect2(back_x, head_top + 2, 1, 3), data.accent_color)
	draw_rect(Rect2(hx + 1, head_top, 1, 1), data.accent_color.lightened(0.4))
	var bag_x := 5 if facing > 0 else -9
	draw_rect(Rect2(bag_x, torso_top + 5 + int(gesture_lift * 1.5), 4, 5), Color("a7c48a"), false, 1.0)
	draw_rect(Rect2(bag_x + 1, torso_top + 7 + int(gesture_lift * 1.5), 2, 2), Palette.PRL_RED)
	return a


func _draw_ability_aura(head_top: int) -> void:
	var pulse := 0.65 + 0.30 * sin(anim_time * 7.0)
	var gold := Color("f0c24b")
	var shield_green := Color("7fe685")

	# 1. Wyraźna osłona na Babci
	draw_circle(Vector2(0, -14), 15.0, Color(gold, 0.16 * pulse))
	draw_arc(Vector2(0, -14), 15.0, 0.0, TAU, 24, Color(gold, pulse), 2.0)
	draw_arc(Vector2(0, -14), 12.5, 0.0, TAU, 20, Color(shield_green, pulse * 0.8), 1.0)

	# 2. Druga tarcza obejmująca osobę stojącą BEZPOŚREDNIO ZA Babcią (slot + 1) + linia osłony
	var behind := _protected_behind_offset + Vector2(0, -14)
	if behind.length() < 64.0:
		draw_line(Vector2(0, -14), behind, Color(gold, 0.55 * pulse), 2.0)
		draw_circle(behind, 12.5, Color(shield_green, 0.16 * pulse))
		draw_arc(behind, 12.5, 0.0, TAU, 20, Color(shield_green, pulse * 0.9), 2.0)
		PixelArt.draw_text_centered(self, behind.x, behind.y + 21.0, "OSŁONA", 5, shield_green)

	# 3. Licznik pozostałego czasu nad głową Babci
	var timer_txt := "OSŁONA %ds" % ceili(ability_active_left)
	draw_rect(Rect2(-24, head_top - 18, 48, 10), Color(0.11, 0.15, 0.11, 0.90))
	draw_rect(Rect2(-24, head_top - 18, 48, 10), gold, false, 1.0)
	PixelArt.draw_text_centered(self, 0.0, head_top - 10.5, timer_txt, 6, gold)

	# 4. Czytelny dymek komiksowy „A JA TU STAŁAM!” po aktywacji!
	if shield_bubble_timer > 0.0:
		var bw := 82.0
		var bh := 13.0
		var bx := -bw * 0.5
		var by := float(head_top) - 34.0
		draw_rect(Rect2(bx, by, bw, bh), Palette.CREAM)
		draw_rect(Rect2(bx, by, bw, bh), Palette.INK, false, 1.0)
		draw_rect(Rect2(-2, by + bh, 4, 3), Palette.CREAM)
		PixelArt.draw_text_centered(self, 0.0, by + 9.5, "A JA TU STAŁAM!", 6, Palette.INK)
