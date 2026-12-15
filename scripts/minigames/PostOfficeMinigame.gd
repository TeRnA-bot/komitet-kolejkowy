class_name PostOfficeMinigame
extends MinigameBase
## ETAP 6.1 (v0.8) – POCZTA: SORTOWANIE PRZESYŁEK (drag & drop kopert do 6 przegródek!).
## Mechanika:
## • Gracz chwyta górną przesyłkę ze stosu i przeciąga ją myszą do jednej z 6 przegródek.
## • Przesyłki PILNE / POLECONE mają dodatkowy licznik czasu!
## • Nieczytelne / rozmazane adresy wymagają użycia Lupy i Spisu lokatorów [L] przed wrzuceniem.
## • Pomyłki bezpośrednio pogarszają relacje z mieszkańcami w GameState.relationships!

const BINS := [
	{"id": 0, "title": "BLOK 14 · kl. I",  "sub": "mieszkania 1–12",  "rect": Rect2(292, 74, 158, 72),  "col": Color("33443a")},
	{"id": 1, "title": "BLOK 14 · kl. II", "sub": "mieszkania 13–24", "rect": Rect2(462, 74, 158, 72),  "col": Color("34404a")},
	{"id": 2, "title": "BLOK NR 16",       "sub": "wszystkie m.",     "rect": Rect2(292, 156, 158, 72), "col": Color("4a3b31")},
	{"id": 3, "title": "BLOK 18 / 20",     "sub": "północna strona",  "rect": Rect2(462, 156, 158, 72), "col": Color("3f3848")},
	{"id": 4, "title": "SKLEPY / PEWEX",   "sub": "Społem, Kiosk",    "rect": Rect2(292, 238, 158, 72), "col": Color("47432c")},
	{"id": 5, "title": "DO WYJAŚNIENIA",   "sub": "błędny / zwrot",   "rect": Rect2(462, 238, 158, 72), "col": Color("4d2d2d")},
]

const STACK_RECT := Rect2(28, 102, 236, 132)

const LETTER_TEMPLATES := [
	{
		"recipient": "Ob. Zofia Wiśniewska (Babcia)",
		"address": "os. Słoneczne, Blok 14 m. 4",
		"blurred_addr": "os. Słoneczne, Bl. 1? m. ? (rozmazane!)",
		"bin": 0, "urgent": false, "blurred": false, "resident": &"resident_halinka",
		"stamp": "ZWYKŁY · 5 zł",
	},
	{
		"recipient": "Kierowniczka PSS Społem",
		"address": "Pawilon Handlowy PSS Społem",
		"blurred_addr": "Pawilon Handl… [zalane tuszem]",
		"bin": 4, "urgent": true, "blurred": false, "resident": &"resident_halinka",
		"stamp": "POLECONY · PILNE!",
	},
	{
		"recipient": "Ob. Kazimierz Kotłowy",
		"address": "os. Słoneczne, Blok 14 m. 19",
		"blurred_addr": "os. Sło… Bl. 14 m. 1? [plama]",
		"bin": 1, "urgent": false, "blurred": true, "resident": &"resident_kazimierz",
		"stamp": "URZĘDOWY · SPÓŁDZIELNIA",
	},
	{
		"recipient": "Komitet Osiedlowy Bloku 16",
		"address": "os. Słoneczne, Blok 16 m. 2",
		"blurred_addr": "Blok 16…",
		"bin": 2, "urgent": false, "blurred": false, "resident": &"resident_marek",
		"stamp": "ZWYKŁY · 5 zł",
	},
	{
		"recipient": "Pan Stefan – Kiosk Ruchu",
		"address": "Kiosk Ruchu przy przystanku",
		"blurred_addr": "Kiosk… przy… [rozmazane]",
		"bin": 4, "urgent": true, "blurred": true, "resident": &"resident_stefan",
		"stamp": "PRENUMERATA · PILNE!",
	},
	{
		"recipient": "Ob. Marek Listonosz",
		"address": "os. Słoneczne, Blok 18 m. 7",
		"blurred_addr": "Blok 18 m. 7",
		"bin": 3, "urgent": false, "blurred": false, "resident": &"resident_marek",
		"stamp": "POCZTÓWKA · 3 zł",
	},
	{
		"recipient": "Nieznany adresat (brak w spisie!)",
		"address": "ul. Kwiatowa 99 (brak na osiedlu!)",
		"blurred_addr": "ul. Kwi… 9? [nieczytelne!]",
		"bin": 5, "urgent": false, "blurred": true, "resident": &"resident_marek",
		"stamp": "ZWROT · NIEZNANY",
	},
	{
		"recipient": "Ob. Zdzisław Mechanik",
		"address": "os. Słoneczne, Blok 14 m. 9",
		"blurred_addr": "Blok 14 m. 9",
		"bin": 0, "urgent": true, "blurred": false, "resident": &"resident_zdzislaw",
		"stamp": "AWIZO · PILNE!",
	},
	{
		"recipient": "Ob. Halina Sąsiadka",
		"address": "os. Słoneczne, Blok 14 m. 22",
		"blurred_addr": "Blok 14 m. 22",
		"bin": 1, "urgent": false, "blurred": false, "resident": &"resident_halinka",
		"stamp": "ZWYKŁY · 5 zł",
	},
	{
		"recipient": "Punkt Skupu / Blok 20",
		"address": "os. Słoneczne, Blok 20 m. 11",
		"blurred_addr": "Blok 20 m. 11",
		"bin": 3, "urgent": false, "blurred": false, "resident": &"resident_mietek",
		"stamp": "POLECONY · 15 zł",
	},
]

var queue_letters: Array[Dictionary] = []
var current_idx: int = 0
var correct_count: int = 0
var mistakes_count: int = 0
var urgent_missed: int = 0
var time_left: float = 65.0
var urgent_timer: float = 0.0
var urgent_max: float = 12.0
var dragging: bool = false
var drag_pos := Vector2.ZERO
var hovered_bin: int = -1
var feedback_flash_bin: int = -1
var feedback_flash_ok: bool = true
var feedback_flash_time: float = 0.0
var _resident_penalties: Dictionary = {}
var _status_msg: String = "Chwyć kopertę po lewej i przeciągnij ją do właściwej przegródki!"

var _desk: Control
var _loupe_btn: Button
var _finish_btn: Button


func _ready() -> void:
	init_minigame(&"post_office", "Poczta Osiedlowa – sortowanie przesyłek")
	time_left = 72.0 - float(difficulty) * 7.0 + (10.0 if has_member(&"kid") else 0.0)
	_build_letter_stack()
	_build_ui()
	build_tutorial_banner(self, "Przeciągnij kopertę myszą do właściwej przegródki (1–6). Przy nieczytelnym adresie kliknij [Lupa / Spis lokatorów], a przesyłki PILNE sortuj przed końcem paska!")


func _build_letter_stack() -> void:
	queue_letters.clear()
	for tpl in LETTER_TEMPLATES:
		var item: Dictionary = (tpl as Dictionary).duplicate(true)
		item["inspected"] = not bool(item.get("blurred", false))
		queue_letters.append(item)
	current_idx = 0
	_setup_current_letter_timer()


func _setup_current_letter_timer() -> void:
	if current_idx >= queue_letters.size():
		urgent_timer = 0.0
		return
	var cur := queue_letters[current_idx]
	if bool(cur.get("urgent", false)):
		urgent_max = 13.0 - float(difficulty) * 1.5
		urgent_timer = urgent_max
	else:
		urgent_timer = 0.0


func _build_ui() -> void:
	_desk = Control.new()
	_desk.name = "PostOfficeDesk"
	_desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	_desk.mouse_filter = Control.MOUSE_FILTER_STOP
	_desk.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_desk.draw.connect(_draw_desk)
	_desk.gui_input.connect(_on_desk_gui_input)
	add_child(_desk)

	var bar := HBoxContainer.new()
	bar.position = Vector2(28, 318)
	bar.size = Vector2(592, 32)
	bar.z_index = 8
	bar.add_theme_constant_override("separation", 6)
	add_child(bar)

	_loupe_btn = Button.new()
	_loupe_btn.add_theme_font_size_override("font_size", 8)
	_loupe_btn.text = "LUPA / SPIS LOKATORÓW [L]"
	_loupe_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Color("3f3620"), Palette.AMBER_LAMP))
	_loupe_btn.pressed.connect(inspect_with_loupe)
	bar.add_child(_loupe_btn)

	_finish_btn = Button.new()
	_finish_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_finish_btn.add_theme_font_size_override("font_size", 8)
	_finish_btn.text = "ZAMKNIJ WOREK POCZTOWY I ZAKOŃCZ ZMIANĘ →"
	_finish_btn.pressed.connect(finish_sorting)
	bar.add_child(_finish_btn)

	_refresh_controls()


func _refresh_controls() -> void:
	if _loupe_btn != null:
		var needs_loupe := current_idx < queue_letters.size() and not bool(queue_letters[current_idx]["inspected"])
		_loupe_btn.disabled = not needs_loupe or finished
		_loupe_btn.text = "► ODCZYTAJ ADRES LUPĄ [L]" if needs_loupe else "Lupa / Spis (czytelny)"
	if _desk != null:
		_desk.queue_redraw()


func inspect_with_loupe() -> bool:
	if finished or current_idx >= queue_letters.size():
		return false
	var cur := queue_letters[current_idx]
	if bool(cur["inspected"]):
		return false
	cur["inspected"] = true
	time_left = maxf(1.0, time_left - 1.5)
	if AudioManager != null:
		AudioManager.play_click()
	_status_msg = "Lupa + Spis lokatorów: odczytano → %s!" % String(cur["address"])
	_refresh_controls()
	return true


func _bin_at_point(p: Vector2) -> int:
	for b in BINS:
		var r: Rect2 = b["rect"]
		if r.has_point(p):
			return int(b["id"])
	return -1


func _on_desk_gui_input(event: InputEvent) -> void:
	if finished or current_idx >= queue_letters.size():
		return
	var mp := _desk.get_local_mouse_position()
	if event is InputEventMouseMotion:
		drag_pos = mp
		hovered_bin = _bin_at_point(mp)
		_desk.queue_redraw()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			drag_pos = mp
			hovered_bin = _bin_at_point(mp)
			if mb.pressed:
				if STACK_RECT.has_point(mp):
					dragging = true
					_status_msg = "Przeciągnij kopertę nad właściwą przegródkę (1–6) i puść!"
					_desk.queue_redraw()
				elif hovered_bin >= 0:
					# Pomocniczo: jeśli gracz kliknął bezpośrednio przegródkę po przeczytaniu koperty
					drop_current_letter_into_bin(hovered_bin)
			elif not mb.pressed and dragging:
				dragging = false
				if hovered_bin >= 0:
					drop_current_letter_into_bin(hovered_bin)
				else:
					_status_msg = "Upuszczono poza regałem — przeciągnij kopertę na jedną z 6 przegródek!"
					_desk.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if finished:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_L:
			inspect_with_loupe()
			get_viewport().set_input_as_handled()
		elif k >= KEY_1 and k <= KEY_6:
			drop_current_letter_into_bin(k - KEY_1)
			get_viewport().set_input_as_handled()


func drop_current_letter_into_bin(bin_idx: int) -> bool:
	if finished or current_idx >= queue_letters.size() or bin_idx < 0 or bin_idx >= BINS.size():
		return false
	var cur := queue_letters[current_idx]
	var expected := int(cur["bin"])
	var was_inspected := bool(cur["inspected"])
	var ok := (bin_idx == expected and was_inspected)
	feedback_flash_bin = bin_idx
	feedback_flash_ok = ok
	feedback_flash_time = 0.55

	if ok:
		correct_count += 1
		if AudioManager != null:
			AudioManager.play_stamp()
		_status_msg = "✓ Dobrze! „%s” trafiło do przegródki %s." % [String(cur["recipient"]), String(BINS[bin_idx]["title"])]
	else:
		mistakes_count += 1
		var rid: StringName = cur.get("resident", &"resident_marek")
		_resident_penalties[rid] = int(_resident_penalties.get(rid, 0)) - 6
		if AudioManager != null:
			AudioManager.play_error()
		if not was_inspected:
			_status_msg = "✗ BŁĄD! Wrzucenie bez sprawdzenia rozmazanego adresu lupą [L]! Mieszkaniec jest zły."
		else:
			_status_msg = "✗ Zła przegródka! Powinno trafić do: %s (relacje z mieszkańcem -6)." % String(BINS[expected]["title"])

	current_idx += 1
	dragging = false
	if current_idx >= queue_letters.size():
		finish_sorting()
	else:
		_setup_current_letter_timer()
		_refresh_controls()
	return ok


func _process(delta: float) -> void:
	if finished:
		return
	elapsed_time += delta
	time_left = maxf(0.0, time_left - delta)
	if feedback_flash_time > 0.0:
		feedback_flash_time = maxf(0.0, feedback_flash_time - delta)
	if current_idx < queue_letters.size() and bool(queue_letters[current_idx].get("urgent", false)):
		urgent_timer -= delta
		if urgent_timer <= 0.0:
			urgent_missed += 1
			mistakes_count += 1
			var rid: StringName = queue_letters[current_idx].get("resident", &"resident_marek")
			_resident_penalties[rid] = int(_resident_penalties.get(rid, 0)) - 5
			_status_msg = "✗ Przeterminowany POLECONY! Przesyłka pilna straciła termin."
			current_idx += 1
			dragging = false
			if current_idx >= queue_letters.size():
				finish_sorting()
				return
			_setup_current_letter_timer()
			_refresh_controls()
	_desk.queue_redraw()
	if time_left <= 0.0:
		finish_sorting()


func finish_sorting() -> void:
	if finished:
		return
	var total := queue_letters.size()
	var tier := OutcomeTier.FAIL
	if correct_count == total and mistakes_count == 0:
		tier = OutcomeTier.PERFECT
	elif correct_count >= 7:
		tier = OutcomeTier.SUCCESS
	elif correct_count >= 5:
		tier = OutcomeTier.PARTIAL

	var score := maxi(0, correct_count * 10 - mistakes_count * 4 + int(time_left * 0.3))
	var npc_aff := _resident_penalties.duplicate(true)
	if tier == OutcomeTier.PERFECT or tier == OutcomeTier.SUCCESS:
		npc_aff[&"resident_marek"] = int(npc_aff.get(&"resident_marek", 0)) + (12 if tier == OutcomeTier.PERFECT else 7)
	var skills: Array[String] = []
	if has_member(&"kid"):
		skills.append("Dzieciak (+10s, zna wszystkie klatki)")
	if has_member(&"grandma"):
		skills.append("Babcia (zna lokatorów Bloku 14)")

	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"trust_delta": 10, "rival_delta": -4, "npc_affinity": npc_aff}
			msg = "Wzorowa zmiana na Poczcie (%d/%d bez błędów)! Listonosz Marek zachwycony (+10 Zaufania, +12 relacji z Markiem)." % [correct_count, total]
		OutcomeTier.SUCCESS:
			eff = {"trust_delta": 6, "npc_affinity": npc_aff}
			msg = "Poczta posortowana sprawnie (%d/%d, błędy: %d). Mieszkańcy dostali listy na czas (+6 Zaufania)." % [correct_count, total, mistakes_count]
		OutcomeTier.PARTIAL:
			eff = {"trust_delta": 1, "npc_affinity": npc_aff}
			msg = "Część przesyłek trafiła pod złe drzwi (%d/%d, błędy: %d). Sąsiedzi sami powymieniali listy." % [correct_count, total, mistakes_count]
		_:
			eff = {"trust_delta": -8, "rival_delta": 5, "npc_affinity": npc_aff}
			msg = "Bałagan w sortowni (%d/%d, błędy: %d)! Ważne awiza zaginęły — relacje z mieszkańcami spadły (-8 Zaufania)." % [correct_count, total, mistakes_count]
	complete_minigame(tier, score, msg, eff, {}, skills)


func _draw_desk() -> void:
	_desk.draw_rect(Rect2(0, 0, 640, 360), Color("25221d"))
	# Górny nagłówek PRL
	_desk.draw_rect(Rect2(14, 8, 612, 24), Color("191b1c"))
	_desk.draw_rect(Rect2(14, 8, 612, 24), Palette.UI_BORDER_LIGHT, false, 1.0)
	PixelArt.draw_text(_desk, 22.0, 23.0, "POCZTA OSIEDLOWA · SORTOWANIE PRZESYŁEK (1984)", 8, Palette.AMBER_LAMP)
	var t_col := Palette.PATIENCE_LOW if time_left <= 12.0 else Palette.CREAM
	PixelArt.draw_text(_desk, 412.0, 23.0, "Czas: %ds · Poprawne: %d/%d · Błędy: %d" % [
		ceili(time_left), correct_count, queue_letters.size(), mistakes_count
	], 7, t_col)

	# Lewa część: biurko sortownika i stos listów
	_desk.draw_rect(Rect2(20, 74, 254, 236), Color("362d24"))
	_desk.draw_rect(Rect2(20, 74, 254, 236), Palette.UI_BORDER_LIGHT, false, 1.0)
	var remaining := maxi(0, queue_letters.size() - current_idx)
	PixelArt.draw_text(_desk, 28.0, 91.0, "STOS PRZESYŁEK (pozostało: %d):" % remaining, 7, Palette.AMBER_LAMP)

	# Efekt stosu kopert pod spodem
	for s in range(mini(remaining - 1, 3), 0, -1):
		var sr := Rect2(STACK_RECT.position + Vector2(s * 3, s * 3), STACK_RECT.size)
		_desk.draw_rect(sr, Color("bdb296"))
		_desk.draw_rect(sr, Color("5a5241"), false, 1.0)

	# Prawa część: 6 przegródek pocztowych
	for b in BINS:
		var bid: int = int(b["id"])
		var r: Rect2 = b["rect"]
		var col: Color = b["col"]
		if hovered_bin == bid and dragging:
			col = col.lightened(0.28)
		if feedback_flash_time > 0.0 and feedback_flash_bin == bid:
			col = Color("2d6634") if feedback_flash_ok else Color("7a2626")
		_desk.draw_rect(r, col)
		var border := Palette.AMBER_LAMP if (hovered_bin == bid and dragging) else Palette.UI_BORDER_LIGHT
		_desk.draw_rect(r, border, false, 2.0 if hovered_bin == bid else 1.0)
		# Drewniana tabliczka przegródki
		_desk.draw_rect(Rect2(r.position.x + 4, r.position.y + 4, r.size.x - 8, 18), Color("1b1d1e"))
		PixelArt.draw_text(_desk, r.position.x + 8, r.position.y + 16, "[%d] %s" % [bid + 1, String(b["title"])], 7, Palette.CREAM)
		PixelArt.draw_text(_desk, r.position.x + 8, r.position.y + 38, String(b["sub"]), 7, Color("c4bfb2"))
		# Szczelina wrzutowa
		_desk.draw_rect(Rect2(r.position.x + 14, r.position.y + 52, r.size.x - 28, 10), Color("141516"))

	# Pasek pilności i pasek statusu na dole biurka rysowane PRZED przeciąganą kopertą (nigdy nie zasłaniają koperty!)
	if current_idx < queue_letters.size():
		var cur_bar := queue_letters[current_idx]
		if bool(cur_bar.get("urgent", false)):
			var ratio := clampf(urgent_timer / maxf(1.0, urgent_max), 0.0, 1.0)
			_desk.draw_rect(Rect2(28, 242, 236, 14), Color("281818"))
			_desk.draw_rect(Rect2(30, 244, 232.0 * ratio, 10), Color("d9453a"))
			PixelArt.draw_text(_desk, 34.0, 252.0, "PILNY POLECONY! Pozostało: %.1fs" % urgent_timer, 6, Palette.CREAM)
		elif not bool(cur_bar["inspected"]):
			_desk.draw_rect(Rect2(28, 242, 236, 14), Color("3b3119"))
			PixelArt.draw_text(_desk, 34.0, 252.0, "! ADRES NIECZYTELNY — użyj Lupy [L]!", 6, Palette.AMBER_LAMP)

	_desk.draw_rect(Rect2(28, 264, 236, 38), Color("1a1b1c"))
	_desk.draw_rect(Rect2(28, 264, 236, 38), Palette.UI_BORDER_LIGHT, false, 1.0)
	PixelArt.draw_text(_desk, 34.0, 279.0, _status_msg.left(42), 6, Palette.CREAM)
	if _status_msg.length() > 42:
		PixelArt.draw_text(_desk, 34.0, 293.0, _status_msg.substr(42, 42), 6, Color("c4bfb2"))

	# Bieżąca koperta na stosie LUB zgrabna przeciągana koperta ZAWSZE na samym wierzchu!
	if current_idx < queue_letters.size():
		var cur := queue_letters[current_idx]
		var drag_sz := Vector2(162, 92)
		var env_rect := Rect2(drag_pos - drag_sz * 0.5, drag_sz) if dragging else STACK_RECT
		if dragging:
			_desk.draw_rect(Rect2(env_rect.position + Vector2(5, 6), env_rect.size), Color(0, 0, 0, 0.45))
		_draw_envelope(env_rect, cur, dragging)


func _draw_ink_text(x: float, y: float, text: String, size: int, col: Color) -> void:
	_desk.draw_string(ThemeDB.fallback_font, Vector2(roundf(x), roundf(y)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw_envelope(r: Rect2, letter: Dictionary, compact: bool = false) -> void:
	var paper := Color("ede4cd") if bool(letter["inspected"]) else Color("d6cbb2")
	_desk.draw_rect(r, paper)
	_desk.draw_rect(r, Palette.PRL_RED if bool(letter.get("urgent", false)) else Color("3b362d"), false, 2.0)
	# Znaczek pocztowy PRL w prawym górnym rogu
	var st_w := 24.0 if compact else 30.0
	var st_h := 18.0 if compact else 24.0
	var st := Rect2(r.position.x + r.size.x - st_w - 6.0, r.position.y + 6.0, st_w, st_h)
	_desk.draw_rect(st, Color("3c6e85"))
	_desk.draw_rect(st, Palette.CREAM, false, 1.0)
	_draw_ink_text(st.position.x + 3.0, st.position.y + (12.0 if compact else 15.0), "PRL", 6, Palette.CREAM)
	# Pieczątka stempla
	var stamp_col := Palette.PRL_RED if bool(letter.get("urgent", false)) else Color("3d4e61")
	var sw := r.size.x - st_w - 22.0
	_desk.draw_rect(Rect2(r.position.x + 6, r.position.y + 6, sw, 14), Color(stamp_col, 0.14))
	_desk.draw_rect(Rect2(r.position.x + 6, r.position.y + 6, sw, 14), stamp_col, false, 1.0)
	_draw_ink_text(r.position.x + 10, r.position.y + 16, String(letter["stamp"]).left(20 if compact else 26), 6, stamp_col)

	# Czysty atrament na papierze bez podwójnego cienia!
	var addr_txt := String(letter["address"]) if bool(letter["inspected"]) else String(letter["blurred_addr"])
	var addr_col := Palette.INK_TEXT if bool(letter["inspected"]) else Color("8a3e33")
	if compact:
		_draw_ink_text(r.position.x + 8, r.position.y + 42, String(letter["recipient"]).left(22), 7, Palette.INK_TEXT)
		_desk.draw_line(Vector2(r.position.x + 8, r.position.y + 48), Vector2(r.position.x + r.size.x - 8, r.position.y + 48), Color("9a917e"), 1.0)
		_draw_ink_text(r.position.x + 8, r.position.y + 66, addr_txt.left(24), 7, addr_col)
		_draw_ink_text(r.position.x + 8, r.position.y + 84, "PUŚĆ NAD PRZEGRÓDKĄ ↓", 6, Color("5a5244"))
	else:
		_draw_ink_text(r.position.x + 12, r.position.y + 48, "DO:", 6, Color("5a5244"))
		_draw_ink_text(r.position.x + 12, r.position.y + 64, String(letter["recipient"]).left(32), 8, Palette.INK_TEXT)
		_desk.draw_line(Vector2(r.position.x + 12, r.position.y + 72), Vector2(r.position.x + r.size.x - 12, r.position.y + 72), Color("9a917e"), 1.0)
		_draw_ink_text(r.position.x + 12, r.position.y + 92, addr_txt.left(34), 8, addr_col)
		if not bool(letter["inspected"]):
			_desk.draw_circle(Vector2(r.position.x + 158, r.position.y + 88), 10.0, Color(0.18, 0.22, 0.38, 0.42))
			_desk.draw_circle(Vector2(r.position.x + 170, r.position.y + 92), 6.0, Color(0.18, 0.22, 0.38, 0.36))
		_draw_ink_text(r.position.x + 12, r.position.y + 118, "CHWYĆ I PRZECIĄGNIJ NA PRZEGRÓDKĘ →", 6, Color("5a5244"))
