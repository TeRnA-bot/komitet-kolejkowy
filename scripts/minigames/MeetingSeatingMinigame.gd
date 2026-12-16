class_name MeetingSeatingMinigame
extends MinigameBase
## ETAP 1 (v0.9) – ZEBRANIE MIESZKAŃCÓW PRZY STOLE KOMITETU (jedna logika relacji, portrety, animacje!).
## • Jedno źródło prawdy: get_pair_relationship(a, b, adjacent) używane dla rysowania linii,
##   oceny reguł, komentarzy emocji, sprawdzania 720 permutacji oraz obliczania wyniku!
## • 3 czytelne kolory połączeń + legenda:
##     ZIELONA = dobra relacja / zgodność
##     CZERWONA = konflikt / zakazane sąsiedztwo
##     SZARA = relacja neutralna (brak szczególnej zależności — NIE jest błędem!)
## • 2 warianty zagadki (zależnie od dnia kampanii) — każdy matematycznie zweryfikowany na 6! = 720 permutacjach.

const GUESTS := [
	{"id": &"kazimierz", "name": "Dozorca Kazimierz", "short": "Kazimierz", "portrait": "res://assets/portraits/resident_kazimierz.png"},
	{"id": &"halinka",   "name": "Pani Halinka",      "short": "Halinka",   "portrait": "res://assets/portraits/resident_halinka.png"},
	{"id": &"jadwiga",   "name": "Pani Jadwiga",      "short": "Jadwiga",   "portrait": "res://assets/portraits/grandma.png"},
	{"id": &"stefan",    "name": "Pan Stefan",        "short": "Stefan",    "portrait": "res://assets/portraits/resident_stefan.png"},
	{"id": &"zdzislaw",  "name": "Pan Zdzisław",      "short": "Zdzisław",  "portrait": "res://assets/portraits/resident_zdzislaw.png"},
	{"id": &"sasiad",    "name": "Sąsiad zza ściany", "short": "Sąsiad",    "portrait": "res://assets/portraits/neighbor.png"},
]

const SEAT_POS := [
	Vector2(204, 82),  # 0: Szczyt górny
	Vector2(334, 128), # 1: Prawa góra
	Vector2(334, 206), # 2: Prawy dół
	Vector2(204, 252), # 3: Szczyt dolny
	Vector2(74, 206),  # 4: Lewy dół
	Vector2(74, 128),  # 5: Lewa góra
]

const PUZZLE_VARIANTS := [
	{
		"title": "Zebranie organizacyjne Bloku nr 14",
		"head_guest": &"kazimierz",
		"head_seats": [0, 3],
		"head_rule": "Dozorca Kazimierz u szczytu stołu (krzesło 1 lub 4)",
		"positive_pairs": [
			{"a": &"halinka", "b": &"jadwiga", "desc": "Halinka siedzi OBOK Pani Jadwigi (uspokaja ją)"},
			{"a": &"stefan",  "b": &"halinka", "desc": "Pan Stefan siedzi OBOK Pani Halinki (dobra rozmowa)"},
		],
		"forbidden_pairs": [
			{"a": &"zdzislaw", "b": &"stefan",   "desc": "Pan Zdzisław NIE siedzi obok Pana Stefana"},
			{"a": &"sasiad",   "b": &"zdzislaw", "desc": "Sąsiad zza ściany NIE siedzi obok Zdzisława"},
		],
		"start_seats": [&"zdzislaw", &"stefan", &"kazimierz", &"sasiad", &"halinka", &"jadwiga"],
	},
	{
		"title": "Finałowe zebranie przed zimą",
		"head_guest": &"halinka",
		"head_seats": [0, 3],
		"head_rule": "Pani Halinka prowadzi zebranie u szczytu (krzesło 1 lub 4)",
		"positive_pairs": [
			{"a": &"halinka",   "b": &"jadwiga",  "desc": "Pani Halinka siedzi OBOK Pani Jadwigi"},
			{"a": &"kazimierz", "b": &"zdzislaw", "desc": "Kazimierz siedzi OBOK Zdzisława (plan napraw)"},
		],
		"forbidden_pairs": [
			{"a": &"sasiad", "b": &"stefan",    "desc": "Sąsiad zza ściany NIE siedzi obok Pana Stefana"},
			{"a": &"sasiad", "b": &"kazimierz", "desc": "Sąsiad zza ściany NIE siedzi obok Kazimierza"},
		],
		"start_seats": [&"sasiad", &"stefan", &"kazimierz", &"halinka", &"zdzislaw", &"jadwiga"],
	},
]

var variant_idx: int = 0
var seats: Array[StringName] = []
var selected_seat: int = -1
var moves_used: int = 0
var all_rules_satisfied: bool = false
var show_neutral_details: bool = false # false = przy 5/5 wszystkie bezkonfliktowe linie zielone; true = osobny widok neutralnych!
var active_comment_text: String = "Kliknij dwa krzesła, aby zamienić lokatorów miejscami."
var active_comment_speaker: StringName = &""
var _comment_timer: float = 0.0
var _swap_anim_t: float = 0.0
var _swap_a: int = -1
var _swap_b: int = -1
var _anim_clock: float = 0.0

var _portraits: Dictionary = {} # StringName -> Texture2D
var _canvas: Control
var _seat_btns: Array[Button] = []
var _rule_rows: Array[Label] = []
var _ready_banner: PanelContainer
var _ready_banner_lbl: Label
var _comment_lbl: Label
var _start_btn: Button
var _view_toggle_btn: Button


func _ready() -> void:
	init_minigame(&"meeting_seating", "Zebranie mieszkańców przy stole")
	var day_n := GameState.campaign.day_number if GameState.campaign_mode else 1
	variant_idx = 1 if (day_n >= 6) else 0
	_load_variant(variant_idx)
	_load_portraits()
	_build_ui()
	build_tutorial_banner(self, "Kliknij dwa miejsca, aby zamienić lokatorów. Zielona linia = zgodność, czerwona = konflikt, szara = relacja neutralna (brak zależności).", 298.0)


func _load_variant(v_idx: int) -> void:
	variant_idx = clampi(v_idx, 0, PUZZLE_VARIANTS.size() - 1)
	seats.clear()
	for s in PUZZLE_VARIANTS[variant_idx]["start_seats"]:
		seats.append(StringName(s))
	selected_seat = -1
	moves_used = 0


func _load_portraits() -> void:
	_portraits.clear()
	for g in GUESTS:
		var path := String(g["portrait"])
		if ResourceLoader.exists(path):
			_portraits[g["id"]] = load(path) as Texture2D


## JEDNO ŹRÓDŁO PRAWDY (2.2): ocenia relację pary (a, b) wg bieżącego wariantu zagadki!
## Zwraca:
##   &"positive"  -> dobra relacja (wymagane sąsiedztwo — linia ZIELONA)
##   &"violated"  -> zakazana para siedząca obok siebie (konflikt! — linia CZERWONA)
##   &"forbidden" -> zakazana para NIE siedząca obok siebie (konflikt uniknięty)
##   &"neutral"   -> brak szczególnej zależności (linia SZARA — NIE jest błędem!)
static func get_pair_relationship_for_variant(v_idx: int, a: StringName, b: StringName, are_adjacent: bool = true) -> StringName:
	var v: Dictionary = PUZZLE_VARIANTS[clampi(v_idx, 0, PUZZLE_VARIANTS.size() - 1)]
	for p in v["positive_pairs"]:
		if (p["a"] == a and p["b"] == b) or (p["a"] == b and p["b"] == a):
			return &"positive"
	for f in v["forbidden_pairs"]:
		if (f["a"] == a and f["b"] == b) or (f["a"] == b and f["b"] == a):
			return &"violated" if are_adjacent else &"forbidden"
	return &"neutral"


func get_pair_relationship(a: StringName, b: StringName, are_adjacent: bool = true) -> StringName:
	return get_pair_relationship_for_variant(variant_idx, a, b, are_adjacent)


## Jednolite wyznaczenie wizualnego statusu krawędzi stołu (Sekcja 3.1 v1.0):
## • Konflikt ("violated") -> ZAWSZE &"red" (nigdy nie ukrywany!)
## • Wymagana bliskość ("positive") -> ZAWSZE &"green"
## • Relacja neutralna ("neutral"):
##     - gdy wszystkie 5 reguł spełnione i tryb standardowy -> &"green_ok" (wszystkie bezkonfliktowe połączenia zielone!)
##     - w przeciwnym razie lub po włączeniu widoku szczegółów relacji -> &"gray" (neutralna, NIE błąd!)
func get_edge_visual_status(seat_a: int, seat_b: int) -> StringName:
	var rel := get_pair_relationship(seats[seat_a], seats[seat_b], true)
	if rel == &"violated":
		return &"red"
	if rel == &"positive":
		return &"green"
	if all_rules_satisfied and not show_neutral_details:
		return &"green_ok"
	return &"gray"


func toggle_neutral_view() -> void:
	show_neutral_details = not show_neutral_details
	if _view_toggle_btn != null:
		_view_toggle_btn.text = "Widok relacji: Szczegóły (szare)" if show_neutral_details else "Widok relacji: Zgoda przy stole"
	if _canvas != null:
		_canvas.queue_redraw()


static func _are_adjacent_in(arr: Array, a: StringName, b: StringName) -> bool:
	var ia := arr.find(a)
	var ib := arr.find(b)
	if ia < 0 or ib < 0:
		return false
	var d := absi(ia - ib)
	return d == 1 or d == 5


static func evaluate_rules_for(v_idx: int, arrangement: Array) -> Array[Dictionary]:
	var v: Dictionary = PUZZLE_VARIANTS[clampi(v_idx, 0, PUZZLE_VARIANTS.size() - 1)]
	var out: Array[Dictionary] = []
	var head_id: StringName = v["head_guest"]
	var head_seats: Array = v["head_seats"]
	var head_pos := arrangement.find(head_id)
	out.append({
		"text": "1. " + String(v["head_rule"]),
		"ok": head_seats.has(head_pos),
		"kind": &"seat",
	})
	var idx := 2
	for p in v["positive_pairs"]:
		var adj := _are_adjacent_in(arrangement, p["a"], p["b"])
		var rel := get_pair_relationship_for_variant(v_idx, p["a"], p["b"], adj)
		out.append({
			"text": "%d. %s" % [idx, String(p["desc"])],
			"ok": adj and rel == &"positive",
			"kind": &"positive",
		})
		idx += 1
	for f in v["forbidden_pairs"]:
		var adj := _are_adjacent_in(arrangement, f["a"], f["b"])
		var rel := get_pair_relationship_for_variant(v_idx, f["a"], f["b"], adj)
		out.append({
			"text": "%d. %s" % [idx, String(f["desc"])],
			"ok": (not adj) and rel == &"forbidden",
			"kind": &"forbidden",
		})
		idx += 1
	return out


func evaluate_rules() -> Array[Dictionary]:
	return evaluate_rules_for(variant_idx, seats)


## Weryfikacja permutacyjna (2.4): sprawdza WSZYSTKIE 6! = 720 permutacji dla podanego wariantu!
static func count_valid_permutations(v_idx: int) -> int:
	var ids: Array[StringName] = []
	for g in GUESTS:
		ids.append(g["id"])
	var perms: Array = []
	_gen_perms(ids, 0, perms)
	var valid_count := 0
	for p in perms:
		var rules := evaluate_rules_for(v_idx, p)
		var all_ok := true
		for r in rules:
			if not bool(r["ok"]):
				all_ok = false
				break
		if all_ok:
			valid_count += 1
	return valid_count


static func _gen_perms(arr: Array[StringName], start: int, out: Array) -> void:
	if start >= arr.size():
		out.append(arr.duplicate())
		return
	for i in range(start, arr.size()):
		var tmp := arr[start]
		arr[start] = arr[i]
		arr[i] = tmp
		_gen_perms(arr, start + 1, out)
		arr[i] = arr[start]
		arr[start] = tmp


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.name = "MeetingCanvas"
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_table)
	add_child(_canvas)

	_seat_btns.clear()
	for i in range(6):
		var b := Button.new()
		b.position = SEAT_POS[i] - Vector2(62, 16)
		b.size = Vector2(124, 32)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.expand_icon = true
		b.add_theme_font_size_override("font_size", 7)
		var idx := i
		b.pressed.connect(func() -> void: click_seat(idx))
		add_child(b)
		_seat_btns.append(b)

	# Prawy panel: Reguły + Legenda kolorów linii!
	var rpanel := PanelContainer.new()
	rpanel.position = Vector2(404, 38)
	rpanel.size = Vector2(222, 232)
	rpanel.add_theme_stylebox_override("panel", ThemeBuilder.make_paper_card())
	add_child(rpanel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 3)
	rpanel.add_child(rv)

	var rh := Label.new()
	rh.add_theme_font_size_override("font_size", 8)
	rh.add_theme_color_override("font_color", Palette.INK_TEXT)
	rh.text = "REGUŁY ROZSADZENIA (5):"
	rv.add_child(rh)

	_rule_rows.clear()
	for _k in range(5):
		var rl := Label.new()
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.add_theme_font_size_override("font_size", 7)
		rv.add_child(rl)
		_rule_rows.append(rl)

	var sep := HSeparator.new()
	rv.add_child(sep)

	var leg_h := Label.new()
	leg_h.add_theme_font_size_override("font_size", 7)
	leg_h.add_theme_color_override("font_color", Palette.INK_TEXT)
	leg_h.text = "LEGENDA LINII PRZY STOLE:"
	rv.add_child(leg_h)

	for leg_item in [
		["● Zielona – zgodność / brak konfliktu", Color("1c6e29")],
		["● Czerwona – konflikt (zabronione!)", Color("9e241d")],
		["● Szara – neutralna (nie jest błędem)", Color("525659")],
	]:
		var ll := Label.new()
		ll.add_theme_font_size_override("font_size", 6)
		ll.add_theme_color_override("font_color", leg_item[1])
		ll.text = String(leg_item[0])
		rv.add_child(ll)

	_view_toggle_btn = Button.new()
	_view_toggle_btn.add_theme_font_size_override("font_size", 6)
	_view_toggle_btn.text = "Widok relacji: Zgoda przy stole"
	_view_toggle_btn.pressed.connect(toggle_neutral_view)
	rv.add_child(_view_toggle_btn)

	# Pasek komentarzy mieszkańców pod stołem
	var cbox := PanelContainer.new()
	cbox.position = Vector2(14, 276)
	cbox.size = Vector2(612, 26)
	cbox.add_theme_stylebox_override("panel", ThemeBuilder.make_metal_panel(Color("191c1d")))
	add_child(cbox)
	_comment_lbl = Label.new()
	_comment_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_comment_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_comment_lbl.add_theme_font_size_override("font_size", 7)
	_comment_lbl.add_theme_color_override("font_color", Palette.CREAM)
	cbox.add_child(_comment_lbl)

	# Baner po spełnieniu WSZYSTKICH 5 warunków!
	_ready_banner = PanelContainer.new()
	_ready_banner.visible = false
	_ready_banner.position = Vector2(14, 38)
	_ready_banner.size = Vector2(382, 22)
	_ready_banner.add_theme_stylebox_override("panel", ThemeBuilder.make_stamp_button(Color("244226"), Color("8fe885")))
	add_child(_ready_banner)
	_ready_banner_lbl = Label.new()
	_ready_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ready_banner_lbl.add_theme_font_size_override("font_size", 6)
	_ready_banner_lbl.add_theme_color_override("font_color", Color("a6f59e"))
	_ready_banner_lbl.text = "WSZYSTKIE WARUNKI SPEŁNIONE – ZEBRANIE MOŻE SIĘ ROZPOCZĄĆ"
	_ready_banner.add_child(_ready_banner_lbl)

	_start_btn = Button.new()
	_start_btn.position = Vector2(120, 310)
	_start_btn.size = Vector2(400, 34)
	_start_btn.add_theme_font_size_override("font_size", 8)
	_start_btn.text = "OTWÓRZ ZEBRANIE KOMITETU →"
	_start_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	_start_btn.pressed.connect(submit_seating)
	add_child(_start_btn)

	_refresh_seats()


func _guest_info(gid: StringName) -> Dictionary:
	for g in GUESTS:
		if g["id"] == gid:
			return g
	return {"id": gid, "name": String(gid), "short": String(gid)}


func _guest_mood(seat_i: int) -> StringName:
	var gid := seats[seat_i]
	var left_id := seats[(seat_i + 5) % 6]
	var right_id := seats[(seat_i + 1) % 6]
	var r_l := get_pair_relationship(gid, left_id, true)
	var r_r := get_pair_relationship(gid, right_id, true)
	if r_l == &"violated" or r_r == &"violated":
		return &"angry"
	if r_l == &"positive" or r_r == &"positive":
		return &"happy"
	var v: Dictionary = PUZZLE_VARIANTS[variant_idx]
	if gid == v["head_guest"] and not (v["head_seats"] as Array).has(seat_i):
		return &"unhappy_seat"
	return &"neutral"


func _update_comment_after_swap(idx_a: int, idx_b: int) -> void:
	for si in [idx_a, idx_b]:
		var mood := _guest_mood(si)
		var gname := String(_guest_info(seats[si])["name"])
		if mood == &"angry":
			active_comment_speaker = seats[si]
			active_comment_text = "%s: „Tylko nie obok niego! Jeszcze jeden taki pomysł i wychodzę!”" % gname
			_comment_timer = 4.0
			return
	for si in [idx_a, idx_b]:
		var mood := _guest_mood(si)
		var gname := String(_guest_info(seats[si])["name"])
		if mood == &"happy":
			active_comment_speaker = seats[si]
			active_comment_text = "%s: „Z tą sąsiadką mogę siedzieć — tu mi będzie wygodnie!”" % gname
			_comment_timer = 4.0
			return
	active_comment_speaker = seats[idx_b]
	active_comment_text = "%s: „Tu mi będzie wygodnie. Zobaczmy, jak ułożą się pozostali.”" % String(_guest_info(seats[idx_b])["name"])
	_comment_timer = 3.0


func click_seat(idx: int) -> void:
	if finished:
		return
	if selected_seat < 0:
		selected_seat = idx
		active_comment_text = "Wybrano: %s (krzesło %d) — kliknij drugie miejsce, aby zamienić." % [
			String(_guest_info(seats[idx])["name"]), idx + 1
		]
	elif selected_seat == idx:
		selected_seat = -1
		active_comment_text = "Anulowano wybór krzesła."
	else:
		swap_seats(selected_seat, idx)
		selected_seat = -1
	_refresh_seats()


func swap_seats(a: int, b: int) -> void:
	var tmp := seats[a]
	seats[a] = seats[b]
	seats[b] = tmp
	moves_used += 1
	_swap_a = a
	_swap_b = b
	_swap_anim_t = 0.28
	_update_comment_after_swap(a, b)
	if AudioManager != null:
		AudioManager.play_click()
	_refresh_seats()


func _refresh_seats() -> void:
	for i in range(6):
		var gid := seats[i]
		var info := _guest_info(gid)
		var mood := _guest_mood(i)
		var mood_icon := "!" if mood == &"angry" else ("♥" if mood == &"happy" else ("?" if mood == &"unhappy_seat" else "·"))
		_seat_btns[i].text = "%s[%d] %s %s" % ["► " if selected_seat == i else "", i + 1, String(info["short"]), mood_icon]
		var tex: Texture2D = _portraits.get(gid, null)
		if tex != null:
			_seat_btns[i].icon = tex
		if selected_seat == i:
			_seat_btns[i].add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Color("52401f"), Palette.AMBER_LAMP))
		elif mood == &"angry":
			_seat_btns[i].add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Color("4c2222"), Color("eb6b63")))
		elif mood == &"happy":
			_seat_btns[i].add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Color("223d27"), Color("7ce883")))
		else:
			_seat_btns[i].remove_theme_stylebox_override("normal")

	var rules := evaluate_rules()
	var ok_cnt := 0
	for i in range(mini(rules.size(), _rule_rows.size())):
		var r: Dictionary = rules[i]
		var ok := bool(r["ok"])
		if ok:
			ok_cnt += 1
		_rule_rows[i].text = "%s %s" % ["[✓]" if ok else "[✗]", String(r["text"])]
		_rule_rows[i].add_theme_color_override("font_color", Color("1c6e29") if ok else Color("9e241d"))

	all_rules_satisfied = (ok_cnt == rules.size())
	if _ready_banner != null:
		_ready_banner.visible = all_rules_satisfied
	if _comment_lbl != null:
		if all_rules_satisfied:
			_comment_lbl.text = "WSZYSTKIE WARUNKI SPEŁNIONE – ZEBRANIE MOŻE SIĘ ROZPOCZĄĆ (+2 Zaufania premii!)"
			_comment_lbl.add_theme_color_override("font_color", Color("8fe885"))
		else:
			_comment_lbl.text = active_comment_text
			_comment_lbl.add_theme_color_override("font_color", Palette.CREAM)
	if _start_btn != null:
		_start_btn.text = "✓ OTWÓRZ WZOROWE ZEBRANIE KOMITETU (5/5) →" if all_rules_satisfied else "OTWÓRZ ZEBRANIE KOMITETU (%d/5 reguł) →" % ok_cnt
	if _canvas != null:
		_canvas.queue_redraw()


func submit_seating() -> void:
	if finished:
		return
	var rules := evaluate_rules()
	var ok_cnt := 0
	for r in rules:
		if bool(r["ok"]):
			ok_cnt += 1
	var tier := OutcomeTier.FAIL
	if ok_cnt == 5 and moves_used <= 6:
		tier = OutcomeTier.PERFECT
	elif ok_cnt == 5:
		tier = OutcomeTier.SUCCESS
	elif ok_cnt >= 3:
		tier = OutcomeTier.PARTIAL
	var score := maxi(0, ok_cnt * 20 - maxi(0, moves_used - 5) * 3)
	var skills: Array[String] = []
	if has_member(&"grandma"):
		skills.append("Babcia (dyplomacja sąsiedzka)")
	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"trust_delta": 12, "rival_delta": -6, "set_flag": &"meeting_success", "all_rules_met": true}
			msg = "Wzorowe zebranie (5/5 reguł w %d ruchach)! Uchwalono harmonogram przygotowań do zimy (+12 Zaufania, -6 wpływów Bloku 16)." % moves_used
		OutcomeTier.SUCCESS:
			eff = {"trust_delta": 8, "rival_delta": -4, "set_flag": &"meeting_success", "all_rules_met": true}
			msg = "Wszystkie 5 reguł spełnione! Zebranie przebiegło kulturalnie bez ani jednej kłótni (+8 Zaufania)."
		OutcomeTier.PARTIAL:
			eff = {"trust_delta": 4, "all_rules_met": false}
			msg = "Zebranie z drobnymi zgrzytami (%d/5 reguł) — ustalono termin kolejnego zebrania (+4 Zaufania)." % ok_cnt
		_:
			eff = {"trust_delta": -7, "rival_delta": 5, "all_rules_met": false}
			msg = "Kłótnia przy stole (%d/5 reguł)! Pan Zdzisław wyszedł, trzaskając drzwiami (-7 Zaufania)." % ok_cnt
	# Premia „+2 Zaufania za wzorowe zebranie” rozliczana jest JEDNORAZOWO w MinigameRewardSystem (zero dublowania!).
	complete_minigame(tier, score, msg, eff, {}, skills)


func _process(delta: float) -> void:
	if finished:
		return
	elapsed_time += delta
	_anim_clock += delta
	if _comment_timer > 0.0:
		_comment_timer = maxf(0.0, _comment_timer - delta)
	if _swap_anim_t > 0.0:
		_swap_anim_t = maxf(0.0, _swap_anim_t - delta)
		_canvas.queue_redraw()


func _draw_table() -> void:
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("242220"))
	_canvas.draw_rect(Rect2(14, 8, 612, 24), Color("181a1b"))
	_canvas.draw_rect(Rect2(14, 8, 612, 24), Palette.UI_BORDER_LIGHT, false, 1.0)
	var v_title := String(PUZZLE_VARIANTS[variant_idx]["title"]).to_upper()
	PixelArt.draw_text(_canvas, 22.0, 23.0, "SIEDZIBA KOMITETU · %s (Ruchy: %d)" % [v_title, moves_used], 7, Palette.AMBER_LAMP)

	# Linie relacji sąsiedztwa — korzystają z JEDNEJ funkcji get_pair_relationship() + get_edge_visual_status()!
	for i in range(6):
		var j := (i + 1) % 6
		var vis := get_edge_visual_status(i, j)
		var col := Color("8b9094", 0.55) # SZARA = relacja neutralna (brak zależności)
		var width := 2.0
		if vis == &"red":
			col = Color("eb4d44", 0.95) # CZERWONA = konflikt!
			width = 3.0
		elif vis == &"green":
			col = Color("5fd96b", 0.95) # ZIELONA = wymagana dobra relacja!
			width = 3.2
		elif vis == &"green_ok":
			col = Color("64cf70", 0.82) # ZIELONA = brak konfliktu przy spełnionych 5/5 regułach!
			width = 2.6
		_canvas.draw_line(SEAT_POS[i], SEAT_POS[j], col, width)
		# Krótki znacznik środka krawędzi
		var mid: Vector2 = ((SEAT_POS[i] as Vector2) + (SEAT_POS[j] as Vector2)) * 0.5
		if vis == &"red":
			_canvas.draw_circle(mid, 6.0, Color("5c1715"))
			PixelArt.draw_text_centered(_canvas, mid.x, mid.y + 3.0, "!", 7, Color("ff8078"))
		elif vis == &"green" or vis == &"green_ok":
			_canvas.draw_circle(mid, 6.0, Color("1a4722"))
			PixelArt.draw_text_centered(_canvas, mid.x, mid.y + 3.0, "✓", 7, Color("8fe885"))

	# Stół konferencyjny w piwnicy z zielonym suknem + efekt sukcesu przy 5/5!
	if all_rules_satisfied:
		var glow := 0.25 + 0.15 * sin(_anim_clock * 4.5)
		_canvas.draw_rect(Rect2(132, 114, 144, 106), Color(0.45, 0.95, 0.52, glow))
	_canvas.draw_rect(Rect2(138, 120, 132, 94), Color("5e432c"))
	_canvas.draw_rect(Rect2(144, 126, 120, 82), Color("335240"))
	_canvas.draw_rect(Rect2(138, 120, 132, 94), Color("8fe885") if all_rules_satisfied else Palette.AMBER_LAMP, false, 2.0)
	PixelArt.draw_text_centered(_canvas, 204.0, 162.0, "STÓŁ", 8, Palette.CREAM)
	PixelArt.draw_text_centered(_canvas, 204.0, 176.0, "KOMITETU", 8, Palette.CREAM)
	PixelArt.draw_text_centered(_canvas, 204.0, 194.0, "↑ SZCZYTY: 1 i 4 ↓", 6, Color("c4bfb2"))

	# Animacja zamiany miejsc (złoty łuk przelotu!)
	if _swap_anim_t > 0.0 and _swap_a >= 0 and _swap_b >= 0:
		var prog := 1.0 - (_swap_anim_t / 0.28)
		var pa: Vector2 = SEAT_POS[_swap_a].lerp(SEAT_POS[_swap_b], prog)
		var pb: Vector2 = SEAT_POS[_swap_b].lerp(SEAT_POS[_swap_a], prog)
		_canvas.draw_circle(pa, 9.0, Color(Palette.AMBER_LAMP, 0.7))
		_canvas.draw_circle(pb, 9.0, Color(Palette.AMBER_LAMP, 0.7))
		_canvas.draw_line(SEAT_POS[_swap_a], SEAT_POS[_swap_b], Color(Palette.AMBER_LAMP, 0.5), 2.0)
