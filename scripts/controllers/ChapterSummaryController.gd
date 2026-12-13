class_name ChapterSummaryController
extends Control
## Ekran podsumowania 7-dniowego Rozdziału I („Tu się mieszka, tu się kombinuje”).
## Stylizowany na oficjalny protokół zebrania mieszkańców na papierowym formularzu z pieczątką.

@onready var form_panel: PanelContainer = $Center/FormPanel
@onready var stamp_panel: PanelContainer = $Center/FormPanel/VBox/HeaderRow/StampPanel
@onready var rank_lbl: Label = $Center/FormPanel/VBox/RankLbl
@onready var body_lbl: RichTextLabel = $Center/FormPanel/VBox/BodyLbl
@onready var continue_btn: Button = $Center/FormPanel/VBox/Buttons/ContinueBtn
@onready var new_btn: Button = $Center/FormPanel/VBox/Buttons/NewBtn
@onready var menu_btn: Button = $Center/FormPanel/VBox/Buttons/MenuBtn


func _ready() -> void:
	form_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_paper_form())
	ThemeBuilder.style_stamp_panel(stamp_panel)
	ThemeBuilder.style_primary_action_button(continue_btn)

	continue_btn.pressed.connect(func() -> void: GameManager.continue_after_chapter_1())
	new_btn.pressed.connect(func() -> void: GameManager.new_game())
	menu_btn.pressed.connect(func() -> void: GameManager.go_to_main_menu())

	_populate()


func _populate() -> void:
	var trust := GameState.relationships.resident_trust
	var bcond := GameState.building_condition
	var rival := GameState.relationships.rival_influence
	var completed := GameState.campaign.completed_missions_total
	var failed := GameState.campaign.failed_missions_total
	var ups := GameState.unlocked_upgrades.size()

	var rank := "SOLIDNY KOMITET BLOKU NR 14 — GOTOWI NA JESIEŃ"
	if trust >= 70 and bcond >= 65 and rival <= 40:
		rank = "WZOROWY KOMITET DZIELNICY — BLOK NR 14 GOTOWY NA ZIMĘ!"
	elif trust < 40 or bcond < 40 or rival >= 65:
		rank = "TRUDNA ZIMA PRZED NAMI — BLOK NR 16 ZAGRAŻA OSIEDLU"
	rank_lbl.text = rank

	var insp_status := "ZDANA" if GameState.campaign.has_flag(&"inspection_passed") else ("NIEZDANA" if GameState.campaign.has_flag(&"inspection_failed") else "BRAK PROTOKOŁU")
	var lines: Array[String] = []
	lines.append("[color=#1c1e1c][b]PROTOKÓŁ KOŃCOWY KAMPANII „ZIMA IDZIE” — JESIEŃ 1984[/b][/color]")
	lines.append("[color=#1c1e1c]• Ukończone misje: [b]%d[/b]  |  Niepowodzenia: [b]%d[/b]  |  Pominięte wydarzenia: [b]%d[/b]  |  Ulepszenia: [b]%d / %d[/b][/color]" % [
		completed, failed, GameState.campaign.dismissed_events_total, ups, GameState.upgrades.size()
	])
	lines.append("[color=#1c1e1c]• Stan Techniczny Budynku (Blok nr 14): [b]%d / 100[/b] (%s)  |  Kontrola: [b]%s[/b][/color]" % [
		bcond, GameState.get_building_condition_tier(), insp_status
	])
	lines.append("[color=#1c1e1c]• Końcowe Zaufanie mieszkańców: [b]%d / 100[/b] (%s)[/color]" % [
		trust, GameState.relationships.get_trust_tier_name()
	])
	lines.append("[color=#1c1e1c]• Wpływy Konkurencyjnego Komitetu (Blok nr 16): [b]%d / 100[/b] (%s)[/color]" % [
		rival, GameState.relationships.get_rival_status_text()
	])
	lines.append("[color=#1c1e1c]• Końcowe Podejrzenia: [b]%d / 100[/b] (%s)[/color]" % [
		roundi(GameState.suspicion), SuspicionSystem.tier_name(GameState.get_suspicion_tier())
	])
	lines.append("")
	lines.append("[color=#2b5e24][b]OSIĄGNIĘCIA KOMITETU:[/b][/color]")
	for ach in GameState.campaign.evaluate_achievements(trust, rival, GameState.suspicion, ups, bcond):
		lines.append("[color=#2b5e24]  ★ %s[/color]" % ach)

	if not GameState.campaign.failure_consequences.is_empty():
		lines.append("")
		lines.append("[color=#8c261f][b]KONSEKWENCJE PORAŻEK I ZANIEDBAŃ:[/b][/color]")
		for fc in GameState.campaign.failure_consequences:
			lines.append("[color=#8c261f]  • %s[/color]" % fc)

	lines.append("")
	lines.append("[color=#1c1e1c][b]DOROBEK CZŁONKÓW KOMITETU:[/b][/color]")
	for m in GameState.members:
		var lvl := GameState.progression.get_level(m.id)
		var xp := GameState.progression.get_xp(m.id)
		lines.append("[color=#2b2e2c]  • %s — Poziom %d (%d XP) · Zaufanie %d%%[/color]" % [
			m.display_name, lvl, xp, GameState.relationships.get_member_trust(m.id)
		])

	body_lbl.text = "\n".join(lines)

	# Animacja przybicia pieczątki na protokole końcowym!
	if stamp_panel != null:
		stamp_panel.pivot_offset = stamp_panel.size * 0.5
		stamp_panel.scale = Vector2(1.45, 1.45)
		stamp_panel.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(stamp_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(stamp_panel, "modulate:a", 1.0, 0.16)
