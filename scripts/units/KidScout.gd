class_name KidScout
extends Unit
## DZIECIAK Z TRZEPAKA – zwiadowca / kurier.
## Umiejętność „Przez piwnicę!” działa zależnie od miejsca:
##  * z rezerwy – biegnie piwnicami (omija przeszkody) i zanosi herbatę wskazanej
##    osobie w kolejce, odnawiając jej Cierpliwość;
##  * w kolejce – przemyka piwnicą i wyprzedza osobę stojącą przed nim.


func _get_specific_block_reason(ctrl: DayPhaseController) -> String:
	if on_errand:
		return "Dzieciak już biegnie."
	if state == State.RESERVE:
		if fatigue_left > 0.0:
			return "Dzieciak łapie oddech (%ds)." % ceili(fatigue_left)
		for unit in ctrl.get_queued_units():
			if unit != self:
				return ""
		return "Nikt z komitetu nie stoi w kolejce."
	if state == State.QUEUED:
		if ctrl.queue.index_of(self) <= 0:
			return "Dzieciak jest już pierwszy!"
		return ""
	return "Dzieciak nie bierze już udziału."


func ability_needs_target(_ctrl: DayPhaseController) -> bool:
	return state == State.RESERVE


func is_valid_ability_target(_ctrl: DayPhaseController, target: Unit) -> bool:
	return state == State.RESERVE and target != null and target != self and target.state == State.QUEUED


func get_target_prompt(_ctrl: DayPhaseController) -> String:
	return "Przez piwnicę: komu zanieść herbatę?"


func get_ability_hint(_ctrl: DayPhaseController) -> String:
	if state == State.QUEUED:
		return "W kolejce: przemyka piwnicą i wyprzedza osobę stojącą przed nim (mało podejrzane)."
	return "Z rezerwy: biegnie piwnicą z herbatą do wskazanej osoby w kolejce (+%d Cierpliwości)." \
			% int(DayPhaseController.KID_DELIVERY_HEAL)


func perform_ability(ctrl: DayPhaseController, target: Unit) -> bool:
	if state == State.RESERVE:
		return ctrl.perform_cellar_delivery(self, target)
	return ctrl.perform_cellar_shortcut(self)


func _draw_body() -> Dictionary:
	if _sprite_sheet != null:
		return super._draw_body()
	var a := PixelArt.draw_person(self, _base_style())
	var head_top: int = a["head_top"]
	var hx: int = a["hx"]
	var head_w: int = a["head_w"]
	var torso_top: int = a["torso_top"]
	var hw: int = a["hw"]
	# Koszulka w paski
	draw_rect(Rect2(-hw, torso_top + 2, hw * 2, 1), Palette.CREAM)
	draw_rect(Rect2(-hw, torso_top + 4, hw * 2, 1), Palette.CREAM)
	# Czapka z daszkiem
	draw_rect(Rect2(hx, head_top - 1, head_w, 2), data.accent_color)
	var visor_x := hx + head_w if facing > 0 else hx - 2
	draw_rect(Rect2(visor_x, head_top, 2, 1), data.accent_color)
	return a
