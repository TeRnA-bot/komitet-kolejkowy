class_name PewexBudgetMinigame
extends MinigameBase
## 6.8. MINIGRA – ZAKUPY W PEWEXIE (planowanie ograniczonego budżetu w bonach Pekao i dolarach!).
## Gracz kompletuje zlecenie mieszkańca przez 3 tury zmieniających się cen i dostępności na półkach,
## mogąc dodatkowo wymienić walutę u Cinkciarza Waldka (za cenę Podejrzeń!).

const ITEMS := [
	{"id": &"coffee",    "name": "Kawa ziarnista Jacobs",   "priority": true,  "base_bons": 3, "alt_usd": 2},
	{"id": &"chocolate", "name": "Czekolada szwajcarska",   "priority": true,  "base_bons": 2, "alt_usd": 2},
	{"id": &"cassette",  "name": "Kaseta TDK C-90",         "priority": true,  "base_bons": 3, "alt_usd": 3},
	{"id": &"jeans",     "name": "Dżinsy z Pewexu",         "priority": false, "base_bons": 5, "alt_usd": 4},
	{"id": &"soap",      "name": "Mydło toaletowe Lux",     "priority": false, "base_bons": 2, "alt_usd": 1},
]

# 3 tury: ceny i dostępność zmieniają się dynamicznie!
const TURN_MODS := [
	{"title": "Tura 1/3 · Poranne otwarcie Pewexu",      "mult": {&"coffee": 1, &"chocolate": 0, &"cassette": 1, &"jeans": 0, &"soap": 0}, "sold_out": [&"jeans"]},
	{"title": "Tura 2/3 · Nowa dostawa z centrali!",     "mult": {&"coffee": -1, &"chocolate": 0, &"cassette": 0, &"jeans": -1, &"soap": 0}, "sold_out": [&"cassette"]},
	{"title": "Tura 3/3 · Ostatnie minuty przed zamknięciem", "mult": {&"coffee": 0, &"chocolate": -1, &"cassette": -1, &"jeans": 0, &"soap": 0}, "sold_out": [&"coffee"]},
]

var turn_idx: int = 0
var budget_bons: int = 7
var budget_usd: int = 3
var bought_ids: Array[StringName] = []
var cinkciarz_used: int = 0
var _status_msg: String = "Zaplanuj zakupy na 3 tury — ceny i dostępność zmieniają się w każdej turze!"
var _canvas: Control
var _shelf_box: VBoxContainer
var _hdr_lbl: Label


func _ready() -> void:
	init_minigame(&"pewex_budget", "Zakupy w Pewexie (Budżet dewizowy)")
	budget_bons = 8 - difficulty + (2 if has_member(&"cousin") else 0)
	budget_usd = 3 + (1 if has_member(&"cousin") else 0)
	_build_ui()
	build_tutorial_banner(self, "Skompletuj 3 towary PRIORYTETOWE (★) w ramach budżetu! Czekanie na kolejną turę może obniżyć cenę, ale część towaru bywa wykupiona.", 244.0)


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_pewex)
	add_child(_canvas)

	_hdr_lbl = Label.new()
	_hdr_lbl.position = Vector2(24, 46)
	_hdr_lbl.size = Vector2(592, 24)
	_hdr_lbl.add_theme_font_size_override("font_size", 8)
	_hdr_lbl.add_theme_color_override("font_color", Palette.AMBER_LAMP)
	add_child(_hdr_lbl)

	_shelf_box = VBoxContainer.new()
	_shelf_box.position = Vector2(28, 76)
	_shelf_box.size = Vector2(584, 214)
	_shelf_box.add_theme_constant_override("separation", 5)
	add_child(_shelf_box)

	var foot := HBoxContainer.new()
	foot.position = Vector2(28, 310)
	foot.size = Vector2(584, 34)
	foot.add_theme_constant_override("separation", 8)
	add_child(foot)

	var waldek_btn := Button.new()
	waldek_btn.add_theme_font_size_override("font_size", 7)
	waldek_btn.text = "Cinkciarz Waldek: 1$ → +2 Bony (+3 Podejrzeń)"
	waldek_btn.pressed.connect(use_cinkciarz_exchange)
	foot.add_child(waldek_btn)

	var next_btn := Button.new()
	next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_btn.add_theme_font_size_override("font_size", 8)
	next_btn.text = "NASTĘPNA TURA / ZAKOŃCZ ZAKUPY →"
	next_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	next_btn.pressed.connect(advance_turn)
	foot.add_child(next_btn)

	_refresh_shelf()


func get_item_bons_price(item: Dictionary) -> int:
	var tm: Dictionary = TURN_MODS[clampi(turn_idx, 0, 2)]
	var mod := int((tm["mult"] as Dictionary).get(item["id"], 0))
	return maxi(1, int(item["base_bons"]) + mod)


func is_item_sold_out(item_id: StringName) -> bool:
	var tm: Dictionary = TURN_MODS[clampi(turn_idx, 0, 2)]
	return (tm["sold_out"] as Array).has(item_id)


func buy_item(item_id: StringName, pay_usd: bool = false) -> bool:
	if finished or bought_ids.has(item_id) or is_item_sold_out(item_id):
		return false
	for it in ITEMS:
		if it["id"] == item_id:
			if pay_usd:
				var cost_u := int(it["alt_usd"])
				if budget_usd < cost_u:
					return false
				budget_usd -= cost_u
			else:
				var cost_b := get_item_bons_price(it)
				if budget_bons < cost_b:
					return false
				budget_bons -= cost_b
			bought_ids.append(item_id)
			_status_msg = "Kupiono: %s!" % it["name"]
			if AudioManager != null: AudioManager.play_stamp()
			_refresh_shelf()
			return true
	return false


func use_cinkciarz_exchange() -> bool:
	if finished or budget_usd < 1:
		return false
	budget_usd -= 1
	budget_bons += 2
	cinkciarz_used += 1
	GameState.add_suspicion(3.0, "Szybka wymiana u Cinkciarza przed Pewexem")
	_status_msg = "Waldek spod Pewexu wymienił 1$ na 2 Bony Pekao (+3 Podejrzeń)!"
	if AudioManager != null: AudioManager.play_click()
	_refresh_shelf()
	return true


func advance_turn() -> void:
	if finished: return
	if turn_idx < 2:
		turn_idx += 1
		_status_msg = "Nowa dostawa na półkach Pewexu — sprawdź zmienione ceny!"
		if AudioManager != null: AudioManager.play_click()
		_refresh_shelf()
	else:
		_conclude()


func _refresh_shelf() -> void:
	var tm: Dictionary = TURN_MODS[clampi(turn_idx, 0, 2)]
	_hdr_lbl.text = "%s   |   Budżet: %d Bonów Pekao · %d$   |   Kupiono: %d" % [
		tm["title"], budget_bons, budget_usd, bought_ids.size()
	]
	for ch in _shelf_box.get_children():
		_shelf_box.remove_child(ch)
		ch.queue_free()

	for it in ITEMS:
		var iid: StringName = it["id"]
		var bought := bought_ids.has(iid)
		var sold := is_item_sold_out(iid)
		var price_b := get_item_bons_price(it)
		var price_u := int(it["alt_usd"])

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_shelf_box.add_child(row)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 8)
		var star := "★ PRIORYTET: " if bool(it["priority"]) else "• Dodatek: "
		lbl.text = "%s%s  %s" % [star, it["name"], "[KUPIONO ✓]" if bought else ("[BRAK W TEJ TURZE]" if sold else "")]
		lbl.add_theme_color_override("font_color", Palette.PATIENCE_HIGH if bought else (Color("a09e96") if sold else Palette.CREAM))
		row.add_child(lbl)

		var b_bon := Button.new()
		b_bon.add_theme_font_size_override("font_size", 7)
		b_bon.text = "Kup: %d Bon." % price_b
		b_bon.disabled = bought or sold or budget_bons < price_b
		b_bon.pressed.connect(func() -> void: buy_item(iid, false))
		row.add_child(b_bon)

		var b_usd := Button.new()
		b_usd.add_theme_font_size_override("font_size", 7)
		b_usd.text = "Kup: %d$" % price_u
		b_usd.disabled = bought or sold or budget_usd < price_u
		b_usd.pressed.connect(func() -> void: buy_item(iid, true))
		row.add_child(b_usd)
	_canvas.queue_redraw()


func _conclude() -> void:
	var prio_ok := 0
	for it in ITEMS:
		if bool(it["priority"]) and bought_ids.has(it["id"]):
			prio_ok += 1
	var tier := OutcomeTier.FAIL
	if prio_ok >= 3 and bought_ids.size() >= 4:
		tier = OutcomeTier.PERFECT
	elif prio_ok >= 3:
		tier = OutcomeTier.SUCCESS
	elif prio_ok >= 2 or bought_ids.size() >= 2:
		tier = OutcomeTier.PARTIAL
	var score := prio_ok * 28 + (bought_ids.size() - prio_ok) * 12 + budget_bons * 3
	var skills: Array[String] = []
	if has_member(&"cousin"): skills.append("Kuzyn (+2 Bony i +1$ startowe)")
	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"pewex_delta": 2, "trust_delta": 12, "rival_delta": -5}
			msg = "Wzorowe zakupy w Pewexie (3/3 priorytetów + prezent dodatkowy)! Zyskujesz +2 Towary z Pewexu i +12 Zaufania."
		OutcomeTier.SUCCESS:
			eff = {"pewex_delta": 1, "trust_delta": 8}
			msg = "Wszystkie 3 towary priorytetowe skompletowane (+1 Towar z Pewexu, +8 Zaufania)!"
		OutcomeTier.PARTIAL:
			eff = {"pewex_delta": 1, "trust_delta": 3}
			msg = "Udało się zdobyć część zamówienia (%d/3 priorytetów) — reszta będzie następnym razem (+1 Towar z Pewexu)." % prio_ok
		_:
			eff = {"trust_delta": -5}
			msg = "Puste półki albo przekroczony budżet (%d/3 priorytetów) — wracasz bez zamówienia." % prio_ok
	complete_minigame(tier, score, msg, eff, {}, skills)


func _process(delta: float) -> void:
	if not finished:
		elapsed_time += delta


func _draw_pewex() -> void:
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("1b222c"))
	_canvas.draw_rect(Rect2(16, 10, 608, 24), Color("163661")) # charakterystyczny niebieski szyld PEWEX
	_canvas.draw_rect(Rect2(16, 10, 608, 24), Color("eab938"), false, 1.5)
	PixelArt.draw_text_centered(_canvas, 320.0, 25.0, "PEWEX · PRZEDSIĘBIORSTWO EKSPORTU WEWNĘTRZNEGO · ROK 1984", 8, Color("f5cc4c"))
	_canvas.draw_rect(Rect2(20, 70, 600, 224), Color("222a36"))
	_canvas.draw_rect(Rect2(20, 70, 600, 224), Color("5a6f8c"), false, 1.0)
	PixelArt.draw_text_centered(_canvas, 320.0, 304.0, _status_msg, 7, Color("cfd9e8"))
