class_name Cousin
extends Unit
## KUZYN-KOMBINATOR – sabotażysta / manipulator szyku.
## Umiejętność „Lista społeczna”: przesuwa wybraną jednostkę komitetu o jedno miejsce
## do przodu (zamiana z osobą przed nią). Wymaga listy wydrukowanej nocą,
## podnosi Podejrzenia i ryzyko przesuniętej jednostki.


func _get_specific_block_reason(ctrl: DayPhaseController) -> String:
	if state != State.QUEUED:
		return "Kuzyn musi stać w kolejce, żeby machać listą."
	if GameState.queue_lists <= 0:
		return "Brak list społecznych (drukuje się je nocą w piwnicy)."
	for unit in ctrl.get_queued_units():
		if is_valid_ability_target(ctrl, unit):
			return ""
	return "Nikogo nie da się przesunąć do przodu."


func ability_needs_target(_ctrl: DayPhaseController) -> bool:
	return true


func is_valid_ability_target(ctrl: DayPhaseController, target: Unit) -> bool:
	return target != null and target.state == State.QUEUED and ctrl.queue.index_of(target) >= 1


func get_target_prompt(_ctrl: DayPhaseController) -> String:
	return "Lista społeczna: kogo przesunąć o miejsce do przodu?"


func get_ability_hint(_ctrl: DayPhaseController) -> String:
	return "%s\nPozostałe listy: %d" % [data.ability_description, GameState.queue_lists]


func perform_ability(ctrl: DayPhaseController, target: Unit) -> bool:
	return ctrl.perform_list_jump(self, target)


func _draw_body() -> Dictionary:
	if _sprite_sheet != null:
		return super._draw_body()
	var a := PixelArt.draw_person(self, _base_style())
	var torso_top: int = a["torso_top"]
	var hw: int = a["hw"]
	var torso_h: int = a["torso_h"]
	var head_top: int = a["head_top"]
	var hx: int = a["hx"]
	var head_w: int = a["head_w"]
	# Paski na dresie i zamek
	draw_rect(Rect2(-hw, torso_top, 1, torso_h), data.accent_color)
	draw_rect(Rect2(hw - 1, torso_top, 1, torso_h), data.accent_color)
	draw_rect(Rect2(-1, torso_top, 2, 2), Palette.CREAM)
	# Czeski piłkarz (mullet) i wąs
	var back_x := hx - 1 if facing > 0 else hx + head_w
	draw_rect(Rect2(back_x, head_top + 1, 1, 6), data.hair_color)
	var mustache_x := hx + head_w - 3 if facing > 0 else hx + 1
	draw_rect(Rect2(mustache_x, head_top + 4, 2, 1), data.hair_color)
	return a
