class_name EveningSummaryController
extends Control
## Faza WIECZÓR v0.2 – oficjalny papierowy raport administracji osiedlowej.
## Wyświetla podsumowanie dnia, pieczątkę urzędową, XP/poziomy członków, zapowiedź
## kolejnego dnia, autosave, wymianę barterową oraz rozwój osiedla.

@onready var top_bar: TopStatusBar = $TopStatusBar
@onready var report_panel: PanelContainer = $MainArea/LeftCol/ReportPanel
@onready var stamp_panel: PanelContainer = $MainArea/LeftCol/ReportPanel/VBox/HeaderRow/StampPanel
@onready var stamp_lbl: Label = $MainArea/LeftCol/ReportPanel/VBox/HeaderRow/StampPanel/StampLbl
@onready var summary_text: RichTextLabel = $MainArea/LeftCol/ReportPanel/VBox/SummaryText
@onready var members_box: HBoxContainer = $MainArea/LeftCol/MembersPanel/VBox/MembersBox

@onready var barter_tab_btn: Button = $MainArea/RightCol/ManagePanel/VBox/TabRow/BarterTabBtn
@onready var upgrade_tab_btn: Button = $MainArea/RightCol/ManagePanel/VBox/TabRow/UpgradeTabBtn
@onready var right_hint_lbl: Label = $MainArea/RightCol/ManagePanel/VBox/HintLbl
@onready var offers_list: VBoxContainer = $MainArea/RightCol/ManagePanel/VBox/Scroll/OffersList

@onready var status_lbl: Label = $BottomBar/HBox/StatusLbl
@onready var save_btn: Button = $BottomBar/HBox/SaveBtn
@onready var next_day_btn: Button = $BottomBar/HBox/NextDayBtn

var _active_tab := &"barter"


func _ready() -> void:
	if not GameState.campaign_mode:
		GameState.start_new_campaign()
	if GameState.evening_report.is_empty():
		GameState.build_evening_summary()
	GameState.begin_phase(&"evening")

	report_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_paper_form())
	ThemeBuilder.style_stamp_panel(stamp_panel)
	ThemeBuilder.style_primary_action_button(next_day_btn)

	barter_tab_btn.pressed.connect(func() -> void: _switch_tab(&"barter"))
	upgrade_tab_btn.pressed.connect(func() -> void: _switch_tab(&"upgrades"))
	save_btn.pressed.connect(_on_quick_save)
	next_day_btn.pressed.connect(func() -> void: GameManager.start_next_day())

	_refresh()
	ThemeBuilder.animate_stamp(stamp_panel)


func _switch_tab(tab: StringName) -> void:
	AudioManager.play_click()
	_active_tab = tab
	_refresh_right_panel()


func _on_quick_save() -> void:
	AudioManager.play_stamp()
	var res := SaveSystem.save_to_slot("slot_1")
	status_lbl.text = res.get("message", "") + " (Autosave również aktualny.)"


func _refresh() -> void:
	var report := GameState.evening_report
	var day_num: int = int(report.get("day", GameState.campaign.day_number))
	top_bar.set_phase_title("DZ.%d · 19:50 · WIECZÓR" % day_num)
	top_bar.refresh()
	stamp_lbl.text = "ZATWIERDZONO · DZ.%d" % day_num

	if GameState.campaign.should_show_chapter_1_summary():
		next_day_btn.text = "PODSUMOWANIE ROZDZIAŁU I >>"
	else:
		next_day_btn.text = "ROZPOCZNIJ DZIEŃ %d >>" % (day_num + 1)

	# Papierowy raport administracji osiedlowej (ciemny tusz maszynowy na kremowym tle!)
	var lines: Array[String] = []
	var ch: Dictionary = report.get("chapter_info", GameState.campaign.get_chapter_info())
	lines.append("[color=#1c1e1c][b]RAPORT: %s (ROZDZIAŁ %s)[/b][/color]" % [
		String(report.get("day_title", "Dzień %d" % day_num)).to_upper(), ch.get("roman", "I")
	])

	var log_entries: Array = report.get("log", [])
	if log_entries.is_empty():
		lines.append("[color=#4a4d4a]• Dziś nie wpisano żadnych zrealizowanych zadań.[/color]")
	else:
		for item in log_entries:
			var ok := bool(item.get("victory", true))
			var col := "#2b5e24" if ok else "#8c261f"
			var badge := "[ZAŁATWIONE]" if ok else "[NIEZAŁATWIONE]"
			lines.append("[color=%s]• [b]%s %s:[/b] %s[/color]" % [col, badge, item.get("title", ""), item.get("summary", "")])

	for note in report.get("notes", []):
		lines.append("[color=#8c261f]• UWAGA: %s[/color]" % note)

	lines.append("")
	lines.append("[color=#1c1e1c][b]Stan Techniczny Budynku:[/b] %d/100 (%s)[/color]" % [
		GameState.building_condition, GameState.get_building_condition_tier()
	])
	lines.append("[color=#1c1e1c][b]Zaufanie:[/b] %d/100 (%s)  |  [b]Podejrzenia:[/b] %d/100 (%s)[/color]" % [
		GameState.relationships.resident_trust, GameState.relationships.get_trust_tier_name(),
		roundi(GameState.suspicion), SuspicionSystem.tier_name(GameState.get_suspicion_tier())
	])
	lines.append("[color=#1c1e1c][b]Blok mieszkalny nr 16 (Rywal):[/b] %d/100 — %s[/color]" % [
		GameState.relationships.rival_influence, GameState.relationships.get_rival_status_text()
	])
	var r_notes: Array = report.get("resident_notes", [])
	if not r_notes.is_empty():
		lines.append("[color=#2a4230][b]Relacje mieszkańców:[/b] %s[/color]" % String(r_notes[r_notes.size() - 1]))
	lines.append("[color=#3a4630][b]Zapowiedź na jutro:[/b] %s  [i](Autosave ✓)[/i][/color]" % report.get("tomorrow_preview", ""))
	summary_text.text = "\n".join(lines)

	# Karty 5 członków z poziomem XP i zaufaniem
	for child in members_box.get_children():
		members_box.remove_child(child)
		child.queue_free()
	for m in GameState.members:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(26, 26)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture = load(m.portrait_path) as Texture2D
		box.add_child(pic)
		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 7)
		lbl.text = "%s\nP.%d · %d%%" % [
			m.short_name,
			GameState.progression.get_level(m.id),
			GameState.relationships.get_member_trust(m.id),
		]
		box.add_child(lbl)
		members_box.add_child(box)

	_refresh_right_panel()


func _refresh_right_panel() -> void:
	for child in offers_list.get_children():
		offers_list.remove_child(child)
		child.queue_free()

	barter_tab_btn.add_theme_color_override("font_color", Palette.AMBER_LAMP if _active_tab == &"barter" else Palette.CREAM)
	upgrade_tab_btn.add_theme_color_override("font_color", Palette.AMBER_LAMP if _active_tab == &"upgrades" else Palette.CREAM)

	# Jednorazowe wydarzenie wieczorne z naprawy rury: Zaproszenie na domowy obiad u Pani Halinki! (Etap 2)
	if GameState.rewards.has_pending_dinner_invite():
		var dcard := PanelContainer.new()
		dcard.add_theme_stylebox_override("panel", ThemeBuilder.make_stamp_button(Color("2b4028"), Palette.AMBER_LAMP))
		var dv := VBoxContainer.new()
		dv.add_theme_constant_override("separation", 3)
		dcard.add_child(dv)
		var dlbl := Label.new()
		dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dlbl.add_theme_font_size_override("font_size", 7)
		dlbl.add_theme_color_override("font_color", Palette.CREAM)
		dlbl.text = "★ WYDARZENIE WIECZORNE: Pani Halinka zaprasza ekipę na domowy obiad z kompotem (+10 relacja z Halinką, +3 Zaufania, regeneracja członka Komitetu)!"
		dv.add_child(dlbl)
		var dbtn := Button.new()
		dbtn.add_theme_font_size_override("font_size", 7)
		dbtn.text = "Przyjmij zaproszenie na obiad u Pani Halinki →"
		dbtn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
		dbtn.pressed.connect(func() -> void:
			var r := GameState.accept_halinka_dinner()
			status_lbl.text = String(r.get("message", ""))
			if AudioManager != null: AudioManager.play_stamp()
			_refresh()
		)
		dv.add_child(dbtn)
		offers_list.add_child(dcard)

	if _active_tab == &"barter":
		var cousin_bonus := GameState.relationships.get_member_trust(&"cousin") >= 65
		right_hint_lbl.text = "Wymiana towarów bez gotówki." + (" ★ Bonus Kuzyna (+1 szt.)!" if cousin_bonus else " Zaufanie Kuzyna ≥65% daje +1 szt.")
		for offer in GameState.resources.get_barter_offers(cousin_bonus):
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.add_theme_font_size_override("font_size", 8)
			var give_str := _format_dict(offer["give"])
			var rec_str := _format_dict(offer["receive"])
			var susp_cost: int = maxi(0, int(offer["suspicion"]) - (2 if GameState.progression.get_level(&"cousin") >= 2 else 0))
			btn.text = "%s  →  %s  (+%d Podejrzeń)\n%s" % [give_str, rec_str, susp_cost, offer["title"]]
			btn.disabled = not GameState.resources.has_enough(offer["give"])
			btn.pressed.connect(_on_barter_pressed.bind(offer))
			offers_list.add_child(btn)
	else:
		right_hint_lbl.text = "Trwałe inwestycje w piwnicę, warsztat i infrastrukturę osiedla."
		for u in GameState.upgrades:
			var owned := GameState.has_upgrade(u.id)
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.add_theme_font_size_override("font_size", 8)
			var costs := _upgrade_cost_text(u)
			if owned:
				btn.text = "✓ %s (ZATWIERDZONE)\n%s" % [u.title, u.effect_summary]
				btn.disabled = true
			else:
				btn.text = "%s  [%s]\n%s" % [u.title, costs, u.effect_summary]
				btn.disabled = not GameState.can_buy_upgrade(u)
			btn.tooltip_text = u.description
			btn.pressed.connect(_on_upgrade_pressed.bind(u))
			offers_list.add_child(btn)


func _on_barter_pressed(offer: Dictionary) -> void:
	AudioManager.play_click()
	var res := GameState.execute_barter(offer)
	status_lbl.text = res.get("message", "")
	_refresh()
	ThemeBuilder.animate_stamp(stamp_panel)


func _on_upgrade_pressed(u: UpgradeData) -> void:
	AudioManager.play_stamp()
	var res := GameState.buy_upgrade(u)
	status_lbl.text = res.get("message", "")
	_refresh()
	ThemeBuilder.animate_stamp(stamp_panel)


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
