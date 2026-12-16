class_name RationCardsMinigame
extends MinigameBase
## ETAP 1 (v1.0) – KARTKI ŻYWNOŚCIOWE: PODZIAŁ PRZYDZIAŁÓW (KOMISJA PRZYDZIAŁÓW – 1984).
## • Dynamiczna łączna pula kartek: 30 bez Babci (11 M-I + 10 C-II + 9 T-I) lub 31 z Babcią (+1 Masło T-I dokładnie raz!).
## • Wymagane API dynamicznych obliczeń: get_total_card_pool(), get_total_allocated_cards(), get_total_remaining_cards().
## • Autentyczne graficzne kartki reglamentacyjne PRL (M-I czerwień, C-II brudna biel, T-I wyblakły żółty)
##   z perforowanymi kuponami, animacją odrywania kuponu przy przydziale oraz animacją przybijania pieczątki!
## • Zachowane pełne zasady sprawiedliwości, priorytetów, minimów i oceniania wyniku.

const GOODS := [
	{
		"key": "meat", "code": "M-I", "label": "Mięso", "serial": "Nr 0481/84", "pool": 11,
		"col": Color("d47168"), "card_bg": Color("8a3b37"), "card_ink": Color("f2e6dc"), "card_border": Color("c96b63"),
	},
	{
		"key": "sugar", "code": "C-II", "label": "Cukier", "serial": "Nr 0612/84", "pool": 10,
		"col": Color("ded6bf"), "card_bg": Color("cfc8b2"), "card_ink": Color("23211e"), "card_border": Color("8d8774"),
	},
	{
		"key": "butter", "code": "T-I", "label": "Masło", "serial": "Nr 0295/84", "pool": 9,
		"col": Color("e6c360"), "card_bg": Color("c9aa4b"), "card_ink": Color("241e12"), "card_border": Color("8f762b"),
	},
]

const FAMILIES := [
	{
		"id": &"kowalscy",
		"name": "Rodzina Kowalskich (5 os., 3 dzieci)",
		"note": "Priorytet: MASŁO (dla dzieci) i Mięso",
		"priority": "butter",
		"min": {"meat": 2, "sugar": 2, "butter": 2},
		"want": {"meat": 3, "sugar": 3, "butter": 3},
		"resident": &"resident_halinka",
	},
	{
		"id": &"janina",
		"name": "Pani Janina – seniorka (1 os., chora)",
		"note": "Priorytet: MASŁO (dieta) — potrzebuje opieki",
		"priority": "butter",
		"min": {"meat": 1, "sugar": 1, "butter": 1},
		"want": {"meat": 2, "sugar": 1, "butter": 2},
		"resident": &"resident_halinka",
	},
	{
		"id": &"nowak",
		"name": "Hutnik Nowak z żoną (2 os., ciężka praca)",
		"note": "Priorytet: MIĘSO (kartka M-I dla hutnika!)",
		"priority": "meat",
		"min": {"meat": 3, "sugar": 1, "butter": 1},
		"want": {"meat": 4, "sugar": 2, "butter": 2},
		"resident": &"resident_kazimierz",
	},
	{
		"id": &"zielinscy",
		"name": "Rodzina Zielińskich (4 os., 2 dzieci)",
		"note": "Priorytet: CUKIER (przetwory dla dzieci)",
		"priority": "sugar",
		"min": {"meat": 2, "sugar": 2, "butter": 2},
		"want": {"meat": 3, "sugar": 3, "butter": 3},
		"resident": &"resident_zdzislaw",
	},
	{
		"id": &"stefan",
		"name": "Pan Stefan – kioskarz z żoną (2 os.)",
		"note": "Priorytet: CUKIER (konfitury i kawa w kiosku)",
		"priority": "sugar",
		"min": {"meat": 1, "sugar": 2, "butter": 1},
		"want": {"meat": 2, "sugar": 3, "butter": 2},
		"resident": &"resident_stefan",
	},
]

var pool_limits: Dictionary = {}
var grandma_bonus_applied: bool = false
var allocations: Array[Dictionary] = [] # [{meat: int, sugar: int, butter: int}, ...]
var _status_msg: String = "Rozdziel kartki M-I, C-II i T-I tak, aby żadna rodzina nie spadła poniżej minimum!"

# Animacje zmniejszania puli (odrywane kupony) oraz przybijania pieczątki
var _flying_coupons: Array[Dictionary] = [] # [{pos, vel, col, code, life, max_life}]
var _card_pulse: Dictionary = {"meat": 0.0, "sugar": 0.0, "butter": 0.0}
var stamp_active: bool = false
var stamp_progress: float = 0.0
var stamp_text: String = "ZATWIERDZONO · 1984"
var stamp_color: Color = Color("9e241d")
var _submitting_protocol: bool = false

var _canvas: Control
var _stamp_overlay: Control
var _row_val_labels: Array = [] # Array of Dictionary (key -> Label)
var _row_status_labels: Array[Label] = []
var _submit_btn: Button


func _ready() -> void:
	init_minigame(&"ration_cards", "Kartki żywnościowe – podział przydziałów")
	_init_pool_limits()
	allocations.clear()
	for _f in FAMILIES:
		allocations.append({"meat": 0, "sugar": 0, "butter": 0})
	_build_ui()
	build_tutorial_banner(self, "Rozdziel łączną pulę kartek reglamentacyjnych (%d szt.) między 5 rodzin! Pilnuj minimów i priorytetów, nie zostawiaj pustych kartek, a potem ostempluj protokół." % get_total_card_pool(), 312.0)


## Wylicza pulę startową z dynamicznym i jednorazowym bonusem Babci (+1 Masło T-I -> 30 albo 31 kartek).
func _init_pool_limits() -> void:
	pool_limits.clear()
	grandma_bonus_applied = false
	for g in GOODS:
		var gkey := String(g["key"])
		var base_pool := int(g["pool"])
		if gkey == "butter" and has_member(&"grandma") and not grandma_bonus_applied:
			base_pool += 1
			grandma_bonus_applied = true
		pool_limits[gkey] = base_pool


## Wymagane API v1.0 (Sekcja 2): dynamiczna łączna pula kartek z pool_limits (nigdy na stałe 30/31!).
func get_total_card_pool() -> int:
	var total := 0
	for g in GOODS:
		total += int(pool_limits.get(String(g["key"]), 0))
	return total


## Wymagane API v1.0 (Sekcja 2): łączna liczba już rozdysponowanych kartek z allocations.
func get_total_allocated_cards() -> int:
	var total := 0
	for g in GOODS:
		total += get_used_of(String(g["key"]))
	return total


## Wymagane API v1.0 (Sekcja 2): łączna liczba pozostałych kartek do rozdania.
func get_total_remaining_cards() -> int:
	return get_total_card_pool() - get_total_allocated_cards()


func get_used_of(good_key: String) -> int:
	var s := 0
	for a in allocations:
		s += int(a.get(good_key, 0))
	return s


func get_remaining_of(good_key: String) -> int:
	return int(pool_limits.get(good_key, 0)) - get_used_of(good_key)


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.name = "RationCanvas"
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_table_and_cards)
	add_child(_canvas)

	# Tabela 5 gospodarstw domowych (mieści się dokładnie pod panelem 3 graficznych kartek!)
	var list_box := VBoxContainer.new()
	list_box.position = Vector2(18, 90)
	list_box.size = Vector2(604, 222)
	list_box.add_theme_constant_override("separation", 3)
	add_child(list_box)

	_row_val_labels.clear()
	_row_status_labels.clear()

	for fi in range(FAMILIES.size()):
		var fam: Dictionary = FAMILIES[fi]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(0, 41)
		card.add_theme_stylebox_override("panel", ThemeBuilder.make_metal_panel(Color("242728")))
		list_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		# Nazwa i priorytet gospodarstwa
		var info_col := VBoxContainer.new()
		info_col.custom_minimum_size = Vector2(214, 0)
		info_col.add_theme_constant_override("separation", 1)
		row.add_child(info_col)

		var nm := Label.new()
		nm.add_theme_font_size_override("font_size", 7)
		nm.add_theme_color_override("font_color", Palette.CREAM)
		nm.text = String(fam["name"])
		info_col.add_child(nm)

		var nt := Label.new()
		nt.add_theme_font_size_override("font_size", 6)
		nt.add_theme_color_override("font_color", Palette.AMBER_LAMP)
		nt.text = String(fam["note"])
		info_col.add_child(nt)

		# Kontrolki +/- dla Mięsa, Cukru i Masła
		var vals_dict: Dictionary = {}
		for g in GOODS:
			var gkey := String(g["key"])
			var gcol := VBoxContainer.new()
			gcol.custom_minimum_size = Vector2(96, 0)
			gcol.add_theme_constant_override("separation", 1)
			row.add_child(gcol)

			var g_hdr := Label.new()
			g_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			g_hdr.add_theme_font_size_override("font_size", 6)
			g_hdr.add_theme_color_override("font_color", g["col"])
			var min_v: int = int((fam["min"] as Dictionary)[gkey])
			var want_v: int = int((fam["want"] as Dictionary)[gkey])
			var star := "★" if String(fam["priority"]) == gkey else ""
			g_hdr.text = "%s%s (min %d/cel %d)" % [star, String(g["code"]), min_v, want_v]
			gcol.add_child(g_hdr)

			var ctrl := HBoxContainer.new()
			ctrl.alignment = BoxContainer.ALIGNMENT_CENTER
			ctrl.add_theme_constant_override("separation", 2)
			gcol.add_child(ctrl)

			var minus_b := Button.new()
			minus_b.custom_minimum_size = Vector2(20, 17)
			minus_b.add_theme_font_size_override("font_size", 8)
			minus_b.text = "-"
			minus_b.pressed.connect(adjust_allocation.bind(fi, gkey, -1))
			ctrl.add_child(minus_b)

			var v_lbl := Label.new()
			v_lbl.custom_minimum_size = Vector2(22, 17)
			v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			v_lbl.add_theme_font_size_override("font_size", 8)
			v_lbl.text = "0"
			ctrl.add_child(v_lbl)
			vals_dict[gkey] = v_lbl

			var plus_b := Button.new()
			plus_b.custom_minimum_size = Vector2(20, 17)
			plus_b.add_theme_font_size_override("font_size", 8)
			plus_b.text = "+"
			plus_b.pressed.connect(adjust_allocation.bind(fi, gkey, 1))
			ctrl.add_child(plus_b)

		_row_val_labels.append(vals_dict)

		var st_lbl := Label.new()
		st_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		st_lbl.add_theme_font_size_override("font_size", 7)
		row.add_child(st_lbl)
		_row_status_labels.append(st_lbl)

	# Dolny pasek przycisków
	var bot := HBoxContainer.new()
	bot.position = Vector2(18, 318)
	bot.size = Vector2(604, 32)
	bot.add_theme_constant_override("separation", 6)
	add_child(bot)

	var clear_btn := Button.new()
	clear_btn.add_theme_font_size_override("font_size", 7)
	clear_btn.text = "Wyzeruj podział"
	clear_btn.pressed.connect(reset_allocations)
	bot.add_child(clear_btn)

	_submit_btn = Button.new()
	_submit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_submit_btn.add_theme_font_size_override("font_size", 8)
	_submit_btn.text = "ZATWIERDŹ I OSTEMPLUJ PROTOKÓŁ PRZYDZIAŁÓW →"
	_submit_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	_submit_btn.pressed.connect(func() -> void: submit_protocol(false))
	bot.add_child(_submit_btn)

	# Nakładka na animację odrywanych kuponów i urzędowej pieczątki (ponad tabelą!)
	_stamp_overlay = Control.new()
	_stamp_overlay.name = "StampOverlay"
	_stamp_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stamp_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp_overlay.z_index = 20
	_stamp_overlay.draw.connect(_draw_stamp_and_fx)
	add_child(_stamp_overlay)

	_refresh_ui()


func _process(delta: float) -> void:
	if finished:
		return
	elapsed_time += delta
	var need_redraw := false

	for k in _card_pulse.keys():
		if float(_card_pulse[k]) > 0.0:
			_card_pulse[k] = maxf(0.0, float(_card_pulse[k]) - delta * 3.8)
			need_redraw = true

	var i := _flying_coupons.size() - 1
	while i >= 0:
		var fc: Dictionary = _flying_coupons[i]
		fc["life"] = float(fc["life"]) - delta
		fc["pos"] = (fc["pos"] as Vector2) + (fc["vel"] as Vector2) * delta
		if float(fc["life"]) <= 0.0:
			_flying_coupons.remove_at(i)
		need_redraw = true
		i -= 1

	if stamp_active and stamp_progress < 1.0:
		stamp_progress = minf(1.0, stamp_progress + delta * 4.5)
		need_redraw = true

	if need_redraw:
		if _canvas != null:
			_canvas.queue_redraw()
		if _stamp_overlay != null:
			_stamp_overlay.queue_redraw()


func _spawn_coupon_fx(good_key: String, adding: bool, family_idx: int = 0) -> void:
	var g_idx := 0
	var g_def: Dictionary = GOODS[0]
	for idx in range(GOODS.size()):
		if String(GOODS[idx]["key"]) == good_key:
			g_idx = idx
			g_def = GOODS[idx]
			break
	var card_p := Vector2(18.0 + float(g_idx) * 204.0 + 98.0, 62.0)
	var fam_p := Vector2(280.0 + float(g_idx) * 102.0, 110.0 + float(family_idx) * 44.0)
	var start_p := card_p if adding else fam_p
	var end_p := fam_p if adding else card_p
	var dur := 0.34
	_flying_coupons.append({
		"pos": start_p,
		"vel": (end_p - start_p) / dur,
		"bg": g_def["card_bg"],
		"ink": g_def["card_ink"],
		"code": String(g_def["code"]),
		"sign": "-1" if adding else "+1",
		"life": dur,
		"max_life": dur,
	})
	_card_pulse[good_key] = 1.0


func adjust_allocation(family_idx: int, good_key: String, delta: int) -> bool:
	if finished or _submitting_protocol or family_idx < 0 or family_idx >= allocations.size():
		return false
	if not pool_limits.has(good_key):
		return false
	var cur := int(allocations[family_idx].get(good_key, 0))
	var next_val := cur + delta
	if next_val < 0:
		return false
	if delta > 0 and get_remaining_of(good_key) < delta:
		_status_msg = "Brak wolnych kartek tego typu w puli! Zabierz kartkę z innego gospodarstwa."
		_refresh_ui()
		return false
	if next_val > 5:
		return false
	allocations[family_idx][good_key] = next_val
	_spawn_coupon_fx(good_key, delta > 0, family_idx)
	if AudioManager != null:
		AudioManager.play_click()
	_refresh_ui()
	return true


func reset_allocations() -> void:
	if finished or _submitting_protocol:
		return
	for i in range(allocations.size()):
		allocations[i] = {"meat": 0, "sugar": 0, "butter": 0}
	_status_msg = "Wyczyszczono tabelę — rozdziel kartki od nowa."
	_refresh_ui()


func evaluate_plan() -> Dictionary:
	var families_met_min := 0
	var priorities_met := 0
	var total_shortfall := 0
	var family_states: Array[String] = []
	var npc_deltas: Dictionary = {}

	for fi in range(FAMILIES.size()):
		var fam: Dictionary = FAMILIES[fi]
		var alloc: Dictionary = allocations[fi]
		var mins: Dictionary = fam["min"]
		var wants: Dictionary = fam["want"]
		var prio_key := String(fam["priority"])
		var fam_ok := true
		var fam_full := true
		for g in GOODS:
			var k := String(g["key"])
			var got := int(alloc.get(k, 0))
			var mn := int(mins[k])
			var wn := int(wants[k])
			if got < mn:
				fam_ok = false
				total_shortfall += (mn - got)
			if got < wn:
				fam_full = false
		if fam_ok:
			families_met_min += 1
		if int(alloc.get(prio_key, 0)) >= int(wants[prio_key]):
			priorities_met += 1

		var rid: StringName = fam["resident"]
		if not fam_ok:
			family_states.append("BRAK MIN!")
			npc_deltas[rid] = int(npc_deltas.get(rid, 0)) - 6
		elif fam_full:
			family_states.append("PEŁNY ✓")
			npc_deltas[rid] = int(npc_deltas.get(rid, 0)) + 5
		elif int(alloc.get(prio_key, 0)) >= int(wants[prio_key]):
			family_states.append("PRIORYTET ✓")
			npc_deltas[rid] = int(npc_deltas.get(rid, 0)) + 4
		else:
			family_states.append("MINIMUM")
			npc_deltas[rid] = int(npc_deltas.get(rid, 0)) + 1

	var unused := get_total_remaining_cards()
	var score := clampi(families_met_min * 14 + priorities_met * 6 - total_shortfall * 10 - unused * 3, 0, 100)
	var tier := OutcomeTier.FAIL
	if families_met_min == FAMILIES.size() and priorities_met >= 4 and unused == 0:
		tier = OutcomeTier.PERFECT
	elif families_met_min == FAMILIES.size():
		tier = OutcomeTier.SUCCESS
	elif families_met_min == FAMILIES.size() - 1:
		tier = OutcomeTier.PARTIAL

	return {
		"tier": tier,
		"score": score,
		"families_met_min": families_met_min,
		"priorities_met": priorities_met,
		"unused": unused,
		"shortfall": total_shortfall,
		"family_states": family_states,
		"npc_deltas": npc_deltas,
	}


func _refresh_ui() -> void:
	var ev := evaluate_plan()
	var states: Array = ev["family_states"]
	for fi in range(FAMILIES.size()):
		var fam: Dictionary = FAMILIES[fi]
		var alloc: Dictionary = allocations[fi]
		var mins: Dictionary = fam["min"]
		var vals_dict: Dictionary = _row_val_labels[fi]
		for g in GOODS:
			var k := String(g["key"])
			var v := int(alloc[k])
			var lbl: Label = vals_dict[k]
			lbl.text = str(v)
			if v < int(mins[k]):
				lbl.add_theme_color_override("font_color", Palette.PATIENCE_LOW)
			elif v >= int((fam["want"] as Dictionary)[k]):
				lbl.add_theme_color_override("font_color", Color("8fe885"))
			else:
				lbl.add_theme_color_override("font_color", Palette.CREAM)
		var st_lbl := _row_status_labels[fi]
		st_lbl.text = String(states[fi])
		st_lbl.add_theme_color_override("font_color", Palette.PATIENCE_LOW if String(states[fi]) == "BRAK MIN!" else Color("8fe885"))
	if _canvas != null:
		_canvas.queue_redraw()
	if _stamp_overlay != null:
		_stamp_overlay.queue_redraw()


## Zatwierdza protokół: uruchamia animację urzędowej pieczątki (a w headless lub immediate=true od razu kończy).
func submit_protocol(immediate: bool = false) -> void:
	if finished or _submitting_protocol:
		return
	_submitting_protocol = true
	if is_instance_valid(_tutorial_box):
		_tutorial_box.visible = false
	var ev := evaluate_plan()
	var tier: OutcomeTier = ev["tier"]
	stamp_active = true
	stamp_progress = 1.0 if (immediate or DisplayServer.get_name() == "headless") else 0.0
	if tier == OutcomeTier.FAIL:
		stamp_text = "BRAKI W PRZYDZIAŁACH · 1984"
		stamp_color = Color("b02a24")
	elif tier == OutcomeTier.PERFECT:
		stamp_text = "ZATWIERDZONO WZOROWO · 1984"
		stamp_color = Color("1f6e2e")
	else:
		stamp_text = "ZATWIERDZONO · KOMITET 1984"
		stamp_color = Color("9e241d")

	if AudioManager != null:
		AudioManager.play_stamp()
	if _stamp_overlay != null:
		_stamp_overlay.queue_redraw()

	if immediate or DisplayServer.get_name() == "headless":
		_finalize_protocol(ev)
	else:
		get_tree().create_timer(0.55).timeout.connect(func() -> void:
			if is_instance_valid(self) and not finished:
				_finalize_protocol(ev)
		)


func _finalize_protocol(ev: Dictionary) -> void:
	if finished:
		return
	var tier: OutcomeTier = ev["tier"]
	var score: int = int(ev["score"])
	var met: int = int(ev["families_met_min"])
	var prio: int = int(ev["priorities_met"])
	var npc_aff: Dictionary = ev["npc_deltas"]
	var skills: Array[String] = []
	if grandma_bonus_applied:
		skills.append("Babcia (+1 dodatkowa kartka na Masło T-I)")
	if has_member(&"cousin"):
		skills.append("Kuzyn (sprawny podział przydziałów)")

	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"trust_delta": 12, "rival_delta": -6, "npc_affinity": npc_aff, "set_flag": &"rations_fair"}
			msg = "Wzorowy i sprawiedliwy podział kartek (%d/%d kartek, 5/5 rodzin z minimum, %d/5 priorytetów)! Cały Blok nr 14 chwali Komitet (+12 Zaufania, -6 Rywal)." % [
				get_total_allocated_cards(), get_total_card_pool(), prio
			]
		OutcomeTier.SUCCESS:
			eff = {"trust_delta": 8, "rival_delta": -3, "npc_affinity": npc_aff, "set_flag": &"rations_fair"}
			msg = "Sprawiedliwy podział przydziałów (%d/%d kartek, wszystkie 5 rodzin z minimum, %d/5 priorytetów)! (+8 Zaufania)." % [
				get_total_allocated_cards(), get_total_card_pool(), prio
			]
		OutcomeTier.PARTIAL:
			eff = {"trust_delta": 2, "npc_affinity": npc_aff}
			msg = "Podział częściowo udany (%d/5 rodzin ma minimum) — jedna rodzina wyszła z żalem (+2 Zaufania)." % met
		_:
			eff = {"trust_delta": -8, "rival_delta": 6, "npc_affinity": npc_aff}
			msg = "Niesprawiedliwy podział kartek (tylko %d/5 rodzin ma minimum)! Na klatce wybuchły pretensje (-8 Zaufania, +6 Rywal)." % met

	complete_minigame(tier, score, msg, eff, {}, skills)


func _draw_table_and_cards() -> void:
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("211d17"))
	# Górny nagłówek Komisji Przydziałów z dynamiczną sumą kartek (30 / 31)!
	var total_pool := get_total_card_pool()
	var total_alloc := get_total_allocated_cards()
	var total_rem := get_total_remaining_cards()
	var ev := evaluate_plan()

	_canvas.draw_rect(Rect2(18, 6, 604, 28), Color("16181a"))
	_canvas.draw_rect(Rect2(18, 6, 604, 28), Palette.AMBER_LAMP, false, 1.2)
	PixelArt.draw_text(_canvas, 26.0, 17.0, "KOMISJA PRZYDZIAŁÓW – 1984", 8, Palette.AMBER_LAMP)
	var bonus_tag := " (+1 BABCI)" if grandma_bonus_applied else ""
	PixelArt.draw_text(_canvas, 26.0, 29.0, "ŁĄCZNA LICZBA KARTEK: %d%s  ·  ROZDYSPONOWANO: %d/%d  ·  POZOSTAŁO: %d" % [
		total_pool, bonus_tag, total_alloc, total_pool, total_rem
	], 7, Color("8fe885") if total_rem == 0 else Palette.CREAM)

	var ok_min := int(ev["families_met_min"]) == FAMILIES.size()
	PixelArt.draw_text(_canvas, 476.0, 17.0, "Minima: %d/5 · Prio: %d/5" % [
		int(ev["families_met_min"]), int(ev["priorities_met"])
	], 7, Color("7ee883") if ok_min else Color("f27c74"))

	# 3 autentyczne graficzne karty reglamentacyjne PRL (Mięso M-I, Cukier C-II, Masło T-I)
	for i in range(GOODS.size()):
		var g: Dictionary = GOODS[i]
		var gkey := String(g["key"])
		var lim := int(pool_limits.get(gkey, 0))
		var rem := get_remaining_of(gkey)
		var pulse := float(_card_pulse.get(gkey, 0.0))
		var rx := 18.0 + float(i) * 204.0
		var r := Rect2(rx, 38.0 - pulse * 2.0, 196.0, 46.0)

		# Cień karty reglamentacyjnej
		_canvas.draw_rect(Rect2(r.position + Vector2(2, 2), r.size), Color(0, 0, 0, 0.42))
		# Tło papieru karty (przygaszona czerwień / brudna biel / wyblakły żółty)
		var bg: Color = g["card_bg"]
		if rem == 0:
			bg = bg.darkened(0.32)
		_canvas.draw_rect(r, bg)
		_canvas.draw_rect(r, Palette.AMBER_LAMP if pulse > 0.1 else (g["card_border"] as Color), false, 1.5)

		# Perforacja boczna autentycznej kartki reglamentacyjnej
		for py in range(4, 44, 6):
			_canvas.draw_circle(Vector2(r.position.x + 2.0, r.position.y + float(py)), 1.5, Color("211d17"))
			_canvas.draw_circle(Vector2(r.end.x - 2.0, r.position.y + float(py)), 1.5, Color("211d17"))

		# Nagłówek karty: kod przydziału, nazwa towaru, numer seryjny, mini-pieczątka i ślady zużycia papieru!
		var ink: Color = g["card_ink"]
		# Delikatne ślady zużycia i zagięcia kartki z 1984 r.
		_canvas.draw_line(Vector2(r.position.x + 8.0, r.position.y + 22.0), Vector2(r.end.x - 8.0, r.position.y + 22.0), Color(ink, 0.22), 1.0)
		_canvas.draw_rect(Rect2(r.end.x - 38.0, r.position.y + 4.0, 30.0, 11.0), Color(0.55, 0.14, 0.12, 0.22))
		_canvas.draw_rect(Rect2(r.end.x - 38.0, r.position.y + 4.0, 30.0, 11.0), Color(0.65, 0.16, 0.14, 0.55), false, 1.0)
		_draw_clean_text(r.end.x - 35.0, r.position.y + 12.0, "PRL 84", 6, Color(0.62, 0.15, 0.13, 0.85) if gkey != "meat" else Color("f2d0c8"))

		var badge_r := Rect2(r.position.x + 8.0, r.position.y + 4.0, 28.0, 14.0)
		_canvas.draw_rect(badge_r, Color(0.10, 0.10, 0.10, 0.25))
		_canvas.draw_rect(badge_r, ink, false, 1.0)
		_draw_clean_text(badge_r.position.x + 3.0, badge_r.position.y + 10.0, String(g["code"]), 7, ink)
		_draw_clean_text(r.position.x + 40.0, r.position.y + 12.0, "%s: %d/%d" % [String(g["label"]), rem, lim], 7, ink)
		_draw_clean_text(r.position.x + 40.0, r.position.y + 20.0, String(g["serial"]), 5, Color(ink, 0.72))

		# Rząd małych odrywanych kuponów (każdy pojedynczy odcinek karty!)
		var slot_w := minf(15.0, (r.size.x - 18.0) / float(maxi(1, lim)))
		for ci in range(lim):
			var cr := Rect2(r.position.x + 9.0 + float(ci) * slot_w, r.position.y + 25.0, slot_w - 2.0, 15.0)
			if ci < rem:
				_canvas.draw_rect(cr, Color(1.0, 1.0, 1.0, 0.22))
				_canvas.draw_rect(cr, ink, false, 1.0)
				_canvas.draw_line(Vector2(cr.position.x + 2, cr.get_center().y), Vector2(cr.end.x - 2, cr.get_center().y), Color(ink, 0.45), 1.0)
			else:
				# Oderwany odcinek — przerywany ślad pustego pola
				_canvas.draw_rect(cr, Color(0, 0, 0, 0.22))
				_canvas.draw_rect(cr, Color(ink, 0.28), false, 1.0)


func _draw_clean_text(x: float, y: float, txt: String, fsize: int, col: Color) -> void:
	var font := ThemeDB.fallback_font
	if font != null:
		_canvas.draw_string(font, Vector2(x, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)


func _draw_stamp_and_fx() -> void:
	# 1. Animacja odrywanych kuponów kartek lecących do tabeli / puli!
	for fc in _flying_coupons:
		var a := clampf(float(fc["life"]) / float(fc["max_life"]), 0.0, 1.0)
		var p: Vector2 = fc["pos"]
		var r := Rect2(p - Vector2(18, 9), Vector2(36, 18))
		_stamp_overlay.draw_rect(r, Color(fc["bg"] as Color, a))
		_stamp_overlay.draw_rect(r, Color(fc["ink"] as Color, a), false, 1.2)
		var font := ThemeDB.fallback_font
		if font != null:
			_stamp_overlay.draw_string(font, p + Vector2(-13, 3), "%s %s" % [String(fc["code"]), String(fc["sign"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(fc["ink"] as Color, a))

	# 2. Animacja urzędowej pieczątki przy zatwierdzaniu protokołu!
	if stamp_active:
		var sc := lerpf(1.75, 1.0, clampf(stamp_progress, 0.0, 1.0))
		var alpha := clampf(stamp_progress * 1.4, 0.0, 0.94)
		var center := Vector2(320.0, 195.0)
		_stamp_overlay.draw_set_transform(center, deg_to_rad(-7.5), Vector2(sc, sc))
		var box := Rect2(-138, -28, 276, 56)
		_stamp_overlay.draw_rect(box, Color(0.95, 0.92, 0.84, alpha * 0.85))
		_stamp_overlay.draw_rect(box, Color(stamp_color, alpha), false, 3.0)
		_stamp_overlay.draw_rect(Rect2(box.position + Vector2(4, 4), box.size - Vector2(8, 8)), Color(stamp_color, alpha), false, 1.2)
		var font := ThemeDB.fallback_font
		if font != null:
			var tw := font.get_string_size(stamp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			_stamp_overlay.draw_string(font, Vector2(-tw * 0.5, 4.0), stamp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(stamp_color, alpha))
		_stamp_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
