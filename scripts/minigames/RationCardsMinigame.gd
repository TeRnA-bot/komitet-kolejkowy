class_name RationCardsMinigame
extends MinigameBase
## ETAP 6.3 (v0.8) – KARTKI ŻYWNOŚCIOWE: PODZIAŁ PRZYDZIAŁÓW (logiczne zarządzanie zasobami!).
## Mechanika:
## • Ograniczona wspólna pula kartek (Mięso M-I: 11, Cukier C-II: 10, Masło T-I: 9) jest mniejsza
##   niż łączne żądania 5 rodzin Bloku nr 14 (14 / 12 / 12).
## • Gracz logicznie rozdziela kartki pomiędzy 5 gospodarstw o różnej liczbie domowników i
##   sprzecznych priorytetach, pilnując minimów, sprawiedliwości i unikając konfliktów!
## • Wynik bezpośrednio wpływa na Zaufanie mieszkańców, wpływy Bloku nr 16 i relacje z lokatorami.

const GOODS := [
	{"key": "meat",   "code": "M-I",  "label": "Mięso",  "pool": 11, "col": Color("c96960")},
	{"key": "sugar",  "code": "C-II", "label": "Cukier", "pool": 10, "col": Color("d9cfad")},
	{"key": "butter", "code": "T-I",  "label": "Masło",  "pool": 9,  "col": Color("e3be5b")},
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
var allocations: Array[Dictionary] = [] # [{meat: int, sugar: int, butter: int}, ...]
var _status_msg: String = "Rozdziel kartki M-I, C-II i T-I tak, aby żadna rodzina nie spadła poniżej minimum!"

var _canvas: Control
var _pool_lbl: Label
var _fairness_lbl: Label
var _row_val_labels: Array = [] # Array of Dictionary (key -> Label)
var _row_status_labels: Array[Label] = []


func _ready() -> void:
	init_minigame(&"ration_cards", "Kartki żywnościowe – podział przydziałów")
	for g in GOODS:
		var bonus := 1 if (has_member(&"grandma") and String(g["key"]) == "butter") else 0
		pool_limits[String(g["key"])] = int(g["pool"]) + bonus
	allocations.clear()
	for _f in FAMILIES:
		allocations.append({"meat": 0, "sugar": 0, "butter": 0})
	_build_ui()
	build_tutorial_banner(self, "Każda z 5 rodzin ma inne MINIMUM i PRIORYTET, a wspólna pula kartek jest ograniczona! Rozdziel kartki [+/-], dopilnuj minimów oraz sprawiedliwości, a potem ostempluj protokół.")


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.name = "RationCanvas"
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_table_bg)
	add_child(_canvas)

	# Pasek pozostałej puli kartek
	var top_card := PanelContainer.new()
	top_card.position = Vector2(18, 36)
	top_card.size = Vector2(604, 28)
	top_card.add_theme_stylebox_override("panel", ThemeBuilder.make_paper_card())
	add_child(top_card)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 10)
	top_card.add_child(th)

	_pool_lbl = Label.new()
	_pool_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pool_lbl.add_theme_font_size_override("font_size", 8)
	_pool_lbl.add_theme_color_override("font_color", Palette.INK_TEXT)
	th.add_child(_pool_lbl)

	_fairness_lbl = Label.new()
	_fairness_lbl.add_theme_font_size_override("font_size", 8)
	_fairness_lbl.add_theme_color_override("font_color", Palette.INK_TEXT)
	th.add_child(_fairness_lbl)

	# Tabela 5 gospodarstw domowych
	var list_box := VBoxContainer.new()
	list_box.position = Vector2(18, 70)
	list_box.size = Vector2(604, 232)
	list_box.add_theme_constant_override("separation", 4)
	add_child(list_box)

	_row_val_labels.clear()
	_row_status_labels.clear()

	for fi in range(FAMILIES.size()):
		var fam: Dictionary = FAMILIES[fi]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(0, 42)
		card.add_theme_stylebox_override("panel", ThemeBuilder.make_metal_panel(Color("242728")))
		list_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		# Nazwa i priorytet gospodarstwa
		var info_col := VBoxContainer.new()
		info_col.custom_minimum_size = Vector2(216, 0)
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
			minus_b.custom_minimum_size = Vector2(20, 18)
			minus_b.add_theme_font_size_override("font_size", 8)
			minus_b.text = "-"
			minus_b.pressed.connect(adjust_allocation.bind(fi, gkey, -1))
			ctrl.add_child(minus_b)

			var v_lbl := Label.new()
			v_lbl.custom_minimum_size = Vector2(22, 18)
			v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			v_lbl.add_theme_font_size_override("font_size", 8)
			v_lbl.text = "0"
			ctrl.add_child(v_lbl)
			vals_dict[gkey] = v_lbl

			var plus_b := Button.new()
			plus_b.custom_minimum_size = Vector2(20, 18)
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
	bot.position = Vector2(18, 314)
	bot.size = Vector2(604, 34)
	bot.add_theme_constant_override("separation", 6)
	add_child(bot)

	var clear_btn := Button.new()
	clear_btn.add_theme_font_size_override("font_size", 7)
	clear_btn.text = "Wyzeruj podział"
	clear_btn.pressed.connect(reset_allocations)
	bot.add_child(clear_btn)

	var submit_btn := Button.new()
	submit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	submit_btn.add_theme_font_size_override("font_size", 8)
	submit_btn.text = "ZATWIERDŹ I OSTEMPLUJ PROTOKÓŁ PRZYDZIAŁÓW →"
	submit_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	submit_btn.pressed.connect(submit_protocol)
	bot.add_child(submit_btn)

	_refresh_ui()


func get_used_of(good_key: String) -> int:
	var s := 0
	for a in allocations:
		s += int(a.get(good_key, 0))
	return s


func get_remaining_of(good_key: String) -> int:
	return int(pool_limits.get(good_key, 0)) - get_used_of(good_key)


func adjust_allocation(family_idx: int, good_key: String, delta: int) -> bool:
	if finished or family_idx < 0 or family_idx >= allocations.size():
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
	if AudioManager != null:
		AudioManager.play_click()
	_refresh_ui()
	return true


func reset_allocations() -> void:
	if finished:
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

	var unused := get_remaining_of("meat") + get_remaining_of("sugar") + get_remaining_of("butter")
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
	if _pool_lbl != null:
		_pool_lbl.text = "WOLNE KARTKI: Mięso M-I: %d/%d  ·  Cukier C-II: %d/%d  ·  Masło T-I: %d/%d" % [
			get_remaining_of("meat"), int(pool_limits["meat"]),
			get_remaining_of("sugar"), int(pool_limits["sugar"]),
			get_remaining_of("butter"), int(pool_limits["butter"]),
		]
	if _fairness_lbl != null:
		_fairness_lbl.text = "Minima: %d/5 · Priorytety: %d/5" % [int(ev["families_met_min"]), int(ev["priorities_met"])]
		var ok_all := int(ev["families_met_min"]) == FAMILIES.size()
		_fairness_lbl.add_theme_color_override("font_color", Color("1f6b2a") if ok_all else Color("9e2922"))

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


func submit_protocol() -> void:
	if finished:
		return
	var ev := evaluate_plan()
	var tier: OutcomeTier = ev["tier"]
	var score: int = int(ev["score"])
	var met: int = int(ev["families_met_min"])
	var prio: int = int(ev["priorities_met"])
	var npc_aff: Dictionary = ev["npc_deltas"]
	var skills: Array[String] = []
	if has_member(&"grandma"):
		skills.append("Babcia (+1 dodatkowa kartka na Masło T-I)")
	if has_member(&"cousin"):
		skills.append("Kuzyn (sprawny podział przydziałów)")

	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"trust_delta": 12, "rival_delta": -6, "npc_affinity": npc_aff, "set_flag": &"rations_fair"}
			msg = "Wzorowy i sprawiedliwy podział kartek (5/5 rodzin z minimum, %d/5 priorytetów)! Cały Blok nr 14 chwali Komitet (+12 Zaufania, -6 Rywal)." % prio
		OutcomeTier.SUCCESS:
			eff = {"trust_delta": 7, "rival_delta": -3, "npc_affinity": npc_aff, "set_flag": &"rations_fair"}
			msg = "Sprawiedliwy protokół przydziałów (5/5 rodzin z minimum, %d/5 priorytetów). Uniknięto kłótni na klatce (+7 Zaufania)." % prio
		OutcomeTier.PARTIAL:
			eff = {"trust_delta": 1, "npc_affinity": npc_aff}
			msg = "Podział kompromisowy (%d/5 rodzin dostało minimum) — jedna rodzina wyszła z zebrania niezadowolona (+1 Zaufania)." % met
		_:
			eff = {"trust_delta": -10, "rival_delta": 7, "npc_affinity": npc_aff}
			msg = "Awantura o kartki (%d/5 rodzin poniżej minimum)! Mieszkańcy oskarżają Komitet o faworyzowanie (-10 Zaufania, +7 Blok nr 16)." % (FAMILIES.size() - met)
	complete_minigame(tier, score, msg, eff, {}, skills)


func _process(delta: float) -> void:
	if finished:
		return
	elapsed_time += delta


func _draw_table_bg() -> void:
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("1f2120"))
	_canvas.draw_rect(Rect2(14, 8, 612, 24), Color("151718"))
	_canvas.draw_rect(Rect2(14, 8, 612, 24), Palette.UI_BORDER_LIGHT, false, 1.0)
	PixelArt.draw_text(_canvas, 22.0, 23.0, "KOMISJA PRZYDZIAŁÓW · KARTKI ŻYWNOŚCIOWE (M-I · C-II · T-I · 1984)", 8, Palette.AMBER_LAMP)
	PixelArt.draw_text(_canvas, 20.0, 308.0, _status_msg, 6, Palette.CREAM)
