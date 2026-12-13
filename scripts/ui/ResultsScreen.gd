class_name ResultsScreen
extends Control
## Ekran podsumowania misji kolejkowej (w kampanii wraca na Mapę Osiedla,
## a w trybie Szybkiej kolejki pozwala zagrać ponownie lub wrócić do menu).

@onready var banner_rect: ColorRect = $Center/Panel/VBox/Banner
@onready var title_label: Label = $Center/Panel/VBox/Banner/Title
@onready var reason_label: Label = $Center/Panel/VBox/ReasonLabel
@onready var stats_label: RichTextLabel = $Center/Panel/VBox/StatsLabel
@onready var retry_btn: Button = $Center/Panel/VBox/Buttons/RetryBtn
@onready var menu_btn: Button = $Center/Panel/VBox/Buttons/MenuBtn


func _ready() -> void:
	ThemeBuilder.style_primary_action_button(retry_btn)
	if GameState.campaign_mode:
		retry_btn.text = "WRÓĆ NA MAPĘ OSIEDLA >>"
		retry_btn.pressed.connect(func() -> void: GameManager.go_to_neighborhood_hub())
		menu_btn.text = "Zakończ dzień (Wieczór)"
		menu_btn.pressed.connect(func() -> void: GameManager.go_to_evening_summary())
	else:
		retry_btn.text = "Zagraj ponownie"
		retry_btn.pressed.connect(func() -> void: GameManager.restart_level())
		menu_btn.text = "Menu główne"
		menu_btn.pressed.connect(func() -> void: GameManager.go_to_main_menu())
	_populate(GameState.last_result)


func _populate(result: Dictionary) -> void:
	if result.is_empty():
		title_label.text = "BRAK DANYCH PODSUMOWANIA"
		reason_label.text = "Uruchom misję z mapy osiedla lub menu głównego."
		stats_label.text = ""
		return

	var victory: bool = result.get("victory", false)
	var level_title: String = result.get("level_title", "Misja kolejkowa")
	var reason: String = result.get("reason", "")
	var served: int = result.get("units_served", 0)
	var total: int = result.get("units_total", 0)
	var goods: int = result.get("goods_acquired", 0)
	var goods_name: String = result.get("goods_name", "towar")
	var total_patience: int = result.get("total_patience_left", 0)
	var suspicion: int = result.get("final_suspicion", 0)
	var tier_name: String = result.get("final_suspicion_tier", "Spokój")
	var alarm: bool = result.get("alarm_triggered", false)

	if victory:
		banner_rect.color = Palette.UI_BTN_GREEN
		title_label.text = "SUKCES! TOWAR ZDOBYTY!"
	else:
		banner_rect.color = Palette.PRL_RED
		title_label.text = "PORAŻKA! PUSTE SIATKI..."

	reason_label.text = "%s  —  %s" % [level_title, reason]

	var lines: Array[String] = []
	lines.append("[b]Jednostki w sklepie:[/b] %d / %d" % [served, total])
	lines.append("[b]Zdobyty towar:[/b] %d szt. (%s)" % [goods, goods_name])
	lines.append("[b]Pozostała Cierpliwość (łącznie):[/b] %d pkt" % total_patience)

	var breakdown: Array = result.get("remaining_patience", [])
	for item in breakdown:
		var status_text := _state_label(item.get("state", 0))
		lines.append("   • %s: %d/%d (%s)" % [
			item.get("name", "?"),
			item.get("patience", 0),
			item.get("max_patience", 0),
			status_text,
		])

	if GameState.campaign_mode:
		lines.append("[b]Wpływ na osiedle:[/b] Zaufanie %+d (obecnie %d/100) · Rywal %+d" % [
			int(result.get("trust_delta", 0)),
			GameState.relationships.resident_trust,
			int(result.get("rival_delta", 0)),
		])

	var susp_line := "[b]Końcowe Podejrzenia:[/b] %d/100 (%s)" % [suspicion, tier_name]
	if alarm:
		susp_line += "\n[color=#e06258]Uwaga: Alarm 100%! Kolejnego ranka kontrola zabierze 1 akcję w piwnicy.[/color]"
	lines.append(susp_line)

	stats_label.text = "\n".join(lines)


func _state_label(state: int) -> String:
	match state:
		Unit.State.SERVED:
			return "zakupy zrobione"
		Unit.State.QUEUED:
			return "w kolejce"
		Unit.State.RESERVE:
			return "na przystanku"
		Unit.State.RESIGNED:
			return "rezygnacja"
	return "-"
