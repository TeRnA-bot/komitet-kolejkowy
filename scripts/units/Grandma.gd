class_name Grandma
extends Unit
## BABCIA Z SIATKĄ – tank / obrońca.
## Umiejętność „A ja tu stałam!”: przez kilka sekund nikt nie przepchnie jej do tyłu,
## a jednostka stojąca bezpośrednio ZA nią też jest chroniona. Odnowienie po zakończeniu.
## Pasywnie: osoba tuż za Babcią jest trudniejsza do przepchnięcia, a zbesztany
## cwaniak odpuszcza na dłużej.


func _get_specific_block_reason(_ctrl: DayPhaseController) -> String:
	if state != State.QUEUED:
		return "Babcia musi stać w kolejce."
	return ""


func perform_ability(ctrl: DayPhaseController, _target: Unit) -> bool:
	ctrl.log_event("%s: „A ja tu stałam!” – przez %ds nikt nie przepchnie jej ani osoby za nią."
			% [display_name, int(data.ability_duration)], &"good")
	flash(Palette.CREAM)
	return true


func blocks_push() -> bool:
	return ability_active_left > 0.0


func protects_unit_behind() -> bool:
	return ability_active_left > 0.0


func get_guard_factor() -> float:
	return 0.5


func get_push_resist_bonus_stun() -> float:
	return 4.0


func _draw_body() -> Dictionary:
	if _sprite_sheet != null:
		return super._draw_body()
	var style := _base_style()
	style["long_coat"] = true
	var a := PixelArt.draw_person(self, style)
	var head_top: int = a["head_top"]
	var hx: int = a["hx"]
	var head_w: int = a["head_w"]
	var torso_top: int = a["torso_top"]
	# Chustka na głowie
	draw_rect(Rect2(hx - 1, head_top - 1, head_w + 2, 3), data.accent_color)
	var back_x := hx - 1 if facing > 0 else hx + head_w
	draw_rect(Rect2(back_x, head_top + 2, 1, 3), data.accent_color)
	draw_rect(Rect2(hx + 1, head_top, 1, 1), data.accent_color.lightened(0.4))
	# Siatka z zakupami (burak!) w ręce od strony drzwi
	var bag_x := 5 if facing > 0 else -9
	draw_rect(Rect2(bag_x, torso_top + 5, 4, 5), Color("a7c48a"), false, 1.0)
	draw_rect(Rect2(bag_x + 1, torso_top + 7, 2, 2), Palette.PRL_RED)
	return a


func _draw_ability_aura(_head_top: int) -> void:
	var pulse := 0.55 + 0.3 * sin(anim_time * 6.0)
	draw_arc(Vector2(0, -10), 12.0, 0.0, TAU, 18, Color(Palette.CREAM, pulse), 1.0)
	# Tarcza obejmująca osobę za Babcią (po stronie przeciwnej do drzwi)
	var behind := Vector2(-18 * idle_facing, -10)
	draw_arc(behind, 9.0, 0.0, TAU, 14, Color(Palette.CREAM, pulse * 0.6), 1.0)
