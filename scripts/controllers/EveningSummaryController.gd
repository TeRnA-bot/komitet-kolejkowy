class_name EveningSummaryController
extends Control
## Faza WIECZÓR – rozliczenie dnia w piwnicy Komitetu.
## Raport z misji i wydarzeń, relacje 5 członków, wymiana barterowa towarów
## oraz rozwój osiedla (ulepszenia), a potem przejście do kolejnego dnia kampanii.

@onready var top_bar: TopStatusBar = $TopStatusBar
@onready var summary_text: RichTextLabel = $MainArea/LeftCol/ReportPanel/VBox/SummaryText
@onready var members_box: HBoxContainer = $MainArea/LeftCol/MembersPanel/VBox/MembersBox

@onready var barter_tab_btn: Button = $MainArea/RightCol/ManagePanel/VBox/TabRow/BarterTabBtn
@onready var upgrade_tab_btn: Button = $MainArea/RightCol/ManagePanel/VBox/TabRow/UpgradeTabBtn
@onready var right_hint_lbl: Label = $MainArea/RightCol/ManagePanel/VBox/HintLbl
@onready var offers_list: VBoxContainer = $MainArea/RightCol/ManagePanel/VBox/Scroll/OffersList

@onready var status_lbl: Label = $BottomBar/HBox/StatusLbl
@onready var next_day_btn: Button = $BottomBar/HBox/NextDayBtn

var _active_tab := &"barter"


func _ready() -> void:
	if not GameState.campaign_mode:
		GameState.start_new_campaign()
	if GameState.evening_report.is_empty():
		GameState.build_evening_summary()
	GameState.begin_phase(&"evening")

	ThemeBuilder.style_primary_action_button(next_day_btn)
	barter_tab_btn.pressed.connect(func() -> void: _switch_tab(&"barter"))
	upgrade_tab_btn.pressed.connect(func() -> void: _switch_tab(&"upgrades"))
	next_day_btn.pressed.connect(func() -> void: GameManager.start_next_day())

	_refresh()


func _switch_tab(tab: StringName) -> void:
	_active_tab = tab
	_refresh_right_panel()


func _refresh() -> void:
	var report := GameState.evening_report
	var day_num: int = int(report.get("day", GameState.campaign.day_number))
	top_bar.set_phase_title("DZIEŃ %d · WIECZÓR" % day_num)
	top_bar.refresh()
	next_day_btn.text = "ROZPOCZNIJ DZIEŃ %d >>" % (day_num + 1)

	# Raport dnia
	var lines: Array[String] = []
	var ch: Dictionary = report.get("chapter_info", GameState.campaign.get_chapter_info())
	lines.append("[color=#e8ca4a][b]Podsumowanie Dnia %d — Rozdział %s: %s[/b][/color]" % [
		day_num, ch.get("roman", "I"), ch.get("title", "")
	])

	var log_entries: Array = report.get("log", [])
	if log_entries.is_empty():
		lines.append("[color=#b5bfd1]• Dziś nie podjęto żadnych działań na osiedlu.[/color]")
	else:
		for item in log_entries:
			var ok := bool(item.get("victory", true))
			var col := "#63b849" if ok else "#e06258"
			lines.append("[color=%s]• [b]%s:[/b] %s[/color]" % [col, item.get("title", ""), item.get("summary", "")])

	for note in report.get("notes", []):
		lines.append("[color=#e07a35]• %s[/color]" % note)

	lines.append("")
	lines.append("[b]Zaufanie mieszkańców:[/b] %d/100 (%s)" % [
		GameState.relationships.resident_trust, GameState.relationships.get_trust_tier_name()
	])
	lines.append("[b]Konkurencyjny Komitet (Blok 16):[/b] %d/100 — %s" % [
		GameState.relationships.rival_influence, GameState.relationships.get_rival_status_text()
	])
	lines.append("[b]Podejrzenia:[/b] %d/100 (%s)" % [
		roundi(GameState.suspicion), SuspicionSystem.tier_name(GameState.get_suspicion_tier())
	])
	summary_text.text = "\n".join(lines)

	# Karty relacji 5 członków
	for child in members_box.get_children():
		child.queue_free()
	for m in GameState.members:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(28, 28)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture = load(m.portrait_path) as Texture2D
		box.add_child(pic)
		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 7)
		lbl.text = "%s\n%d%%" % [m.short_name, GameState.relationships.get_member_trust(m.id)]
		box.add_child(lbl)
		members_box.add_child(box)

	_refresh_right_panel()


func _refresh_right_panel() -> void:
	for child in offers_list.get_children():
		offers_list.remove_child(child)
		child.queue_free()

	barter_tab_btn.add_theme_color_override("font_color", Palette.NEON_YELLOW if _active_tab == &"barter" else Palette.CREAM)
	upgrade_tab_btn.add_theme_color_override("font_color", Palette.NEON_YELLOW if _active_tab == &"upgrades" else Palette.CREAM)

	if _active_tab == &"barter":
		var cousin_bonus := GameState.relationships.get_member_trust(&"cousin") >= 65
		right_hint_lbl.text = "Wymiana barterowa bez gotówki." + (" ★ Bonus Kuzyna aktywny (+1 szt.)!" if cousin_bonus else " Podnieś zaufanie Kuzyna do 65%, aby zyskać lepszy przelicznik.")
		for offer in GameState.resources.get_barter_offers(cousin_bonus):
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.add_theme_font_size_override("font_size", 8)
			var give_str := _format_dict(offer["give"])
			var rec_str := _format_dict(offer["receive"])
			btn.text = "%s  →  %s  (+%d Podejrzeń)\n%s" % [give_str, rec_str, int(offer["suspicion"]), offer["title"]]
			btn.disabled = not GameState.resources.has_enough(offer["give"])
			btn.pressed.connect(_on_barter_pressed.bind(offer))
			offers_list.add_child(btn)
	else:
		right_hint_lbl.text = "Trwałe ulepszenia piwnicy, warsztatu i osiedla na kolejne dni kampanii."
		for u in GameState.upgrades:
			var owned := GameState.has_upgrade(u.id)
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.add_theme_font_size_override("font_size", 8)
			var costs := _upgrade_cost_text(u)
			if owned:
				btn.text = "✓ %s (ZREALIZOWANO)\n%s" % [u.title, u.effect_summary]
				btn.disabled = true
			else:
				btn.text = "%s  [%s]\n%s" % [u.title, costs, u.effect_summary]
				btn.disabled = not GameState.can_buy_upgrade(u)
			btn.tooltip_text = u.description
			btn.pressed.connect(_on_upgrade_pressed.bind(u))
			offers_list.add_child(btn)


func _on_barter_pressed(offer: Dictionary) -> void:
	var res := GameState.execute_barter(offer)
	status_lbl.text = res.get("message", "")
	_refresh()


func _on_upgrade_pressed(u: UpgradeData) -> void:
	var res := GameState.buy_upgrade(u)
	status_lbl.text = res.get("message", "")
	_refresh()


func _format_dict(d: Dictionary) -> String:
	var parts: PackedStringArray = []
	for k in d:
		parts.append("%d× %s" % [int(d[k]), GameState.resources.label_of(String(k))])
	return ", ".join(parts)


func _upgrade_cost_text(u: UpgradeData) -> String:
	var parts: PackedStringArray = []
	if u.cost_materials > 0:
		parts.append("%d Mat" % u.cost_materials)
	if u.cost_parts > 0:
		parts.append("%d Części" % u.cost_parts)
	if u.cost_meat > 0:
		parts.append("%d Szynka" % u.cost_meat)
	if u.cost_flour > 0:
		parts.append("%d Mąka" % u.cost_flour)
	return ", ".join(parts)
