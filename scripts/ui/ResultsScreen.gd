class_name ResultsScreen
extends Control
## Ekran podsumowania poziomu: wynik, obsłużone jednostki, zdobyty towar,
## pozostała Cierpliwość i końcowe Podejrzenia.

@onready var banner_rect: ColorRect = $Center/Panel/VBox/Banner
@onready var title_label: Label = $Center/Panel/VBox/Banner/Title
@onready var reason_label: Label = $Center/Panel/VBox/ReasonLabel
@onready var stats_label: RichTextLabel = $Center/Panel/VBox/StatsLabel
@onready var retry_btn: Button = $Center/Panel/VBox/Buttons/RetryBtn
@onready var menu_btn: Button = $Center/Panel/VBox/Buttons/MenuBtn


func _ready() -> void:
	retry_btn.pressed.connect(func() -> void: GameManager.restart_level())
	menu_btn.pressed.connect(func() -> void: GameManager.go_to_main_menu())
	_populate(GameState.last_result)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Palette.NIGHT)
	draw_rect(Rect2(0, 260, 640, 100), Palette.CONCRETE_DARK)


func _populate(result: Dictionary) -> void:
	if result.is_empty():
		title_label.text = "BRAK DANYCH PODSUMOWANIA"
		reason_label.text = "Uruchom poziom z menu głównego."
		stats_label.text = ""
		return

	var victory: bool = result.get("victory", false)
	var level_title: String = result.get("level_title", "Poziom")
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
		banner_rect.color = Color("3a6b2d")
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

	var susp_line := "[b]Końcowe Podejrzenia:[/b] %d/100 (%s)" % [suspicion, tier_name]
	if alarm:
		susp_line += "\n[color=#d6453a]Uwaga: Alarm 100%! Kolejna noc w piwnicy zacznie się z dodatkowym kosztem.[/color]"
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
