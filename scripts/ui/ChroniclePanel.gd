class_name ChroniclePanel
extends ColorRect
## Osobny ekran/nakładka KRONIKI KOMITETU OSIEDLOWEGO (zeszyt w kratkę z 1984 roku!).
## Wyświetla chronologiczne strony wpisów z datownikiem, pieczątkami, miniaturami portretów
## i klikalnym odnośnikiem „Pokaż na mapie →” do powiązanej lokacji!

signal closed
signal focus_location_requested(loc_id: StringName)

const ENTRIES_PER_PAGE := 3

var current_page: int = 0
var filter_mode: StringName = &"all"

var _notebook_bg: Control
var _page_lbl: Label
var _entries_box: VBoxContainer
var _prev_btn: Button
var _next_btn: Button
var _filter_btns: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	color = Color(0.05, 0.06, 0.06, 0.80)
	z_index = 45
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	refresh()


func _build_ui() -> void:
	# Tło rozłożonego zeszytu w kratkę z 1984 roku (560 × 316 px pośrodku 640×360!)
	var frame := Control.new()
	frame.position = Vector2(40, 22)
	frame.size = Vector2(560, 316)
	add_child(frame)

	_notebook_bg = Control.new()
	_notebook_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_notebook_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notebook_bg.draw.connect(_draw_notebook_paper)
	frame.add_child(_notebook_bg)

	# Nagłówek zeszytu + filtry
	var hdr := HBoxContainer.new()
	hdr.position = Vector2(22, 12)
	hdr.size = Vector2(516, 24)
	hdr.add_theme_constant_override("separation", 5)
	frame.add_child(hdr)

	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 9)
	title.add_theme_color_override("font_color", Color("261f18"))
	title.text = "KRONIKA KOMITETU OSIEDLOWEGO · BLOK NR 14 (1984)"
	hdr.add_child(title)

	for f_pair in [[&"all", "Wszystkie"], [&"radio_intel", "Radio i tropy"], [&"milestones", "Zadania"]]:
		var fb := Button.new()
		fb.add_theme_font_size_override("font_size", 6)
		fb.text = String(f_pair[1])
		var fid: StringName = f_pair[0]
		fb.pressed.connect(func() -> void:
			filter_mode = fid
			current_page = 0
			refresh()
		)
		hdr.add_child(fb)
		_filter_btns[fid] = fb

	# Obszar wpisów (3 wpisy na stronę zeszytu)
	_entries_box = VBoxContainer.new()
	_entries_box.position = Vector2(26, 44)
	_entries_box.size = Vector2(508, 228)
	_entries_box.add_theme_constant_override("separation", 6)
	frame.add_child(_entries_box)

	# Dolny pasek nawigacji stron
	var bot := HBoxContainer.new()
	bot.position = Vector2(22, 278)
	bot.size = Vector2(516, 28)
	bot.add_theme_constant_override("separation", 6)
	frame.add_child(bot)

	_prev_btn = Button.new()
	_prev_btn.add_theme_font_size_override("font_size", 7)
	_prev_btn.text = "◄ Poprzednia strona"
	_prev_btn.pressed.connect(func() -> void:
		current_page = maxi(0, current_page - 1)
		refresh()
	)
	bot.add_child(_prev_btn)

	_page_lbl = Label.new()
	_page_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_page_lbl.add_theme_font_size_override("font_size", 7)
	_page_lbl.add_theme_color_override("font_color", Color("261f18"))
	bot.add_child(_page_lbl)

	_next_btn = Button.new()
	_next_btn.add_theme_font_size_override("font_size", 7)
	_next_btn.text = "Następna strona ►"
	_next_btn.pressed.connect(func() -> void:
		current_page += 1
		refresh()
	)
	bot.add_child(_next_btn)

	var close_btn := Button.new()
	close_btn.add_theme_font_size_override("font_size", 7)
	close_btn.text = "Zamknij zeszyt [Esc]"
	close_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Color("5c2724"), Palette.CREAM))
	close_btn.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	bot.add_child(close_btn)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		visible = false
		closed.emit()
		get_viewport().set_input_as_handled()


func open_latest() -> void:
	visible = true
	var all_e := GameState.chronicle.get_entries_filtered(filter_mode)
	var max_p := maxi(0, (all_e.size() - 1) / ENTRIES_PER_PAGE)
	current_page = max_p
	refresh()


func refresh() -> void:
	if GameState == null or GameState.chronicle == null or _entries_box == null:
		return
	for ch in _entries_box.get_children():
		_entries_box.remove_child(ch)
		ch.queue_free()

	for fid in _filter_btns:
		var b: Button = _filter_btns[fid]
		if fid == filter_mode:
			b.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Color("3b4d37"), Palette.AMBER_LAMP))
		else:
			b.remove_theme_stylebox_override("normal")

	var list := GameState.chronicle.get_entries_filtered(filter_mode)
	var total_pages := maxi(1, int(ceil(float(list.size()) / float(ENTRIES_PER_PAGE))))
	current_page = clampi(current_page, 0, total_pages - 1)

	var start_i := current_page * ENTRIES_PER_PAGE
	var end_i := mini(list.size(), start_i + ENTRIES_PER_PAGE)

	for i in range(start_i, end_i):
		_entries_box.add_child(_make_entry_card(list[i]))

	if list.is_empty():
		var empty := Label.new()
		empty.add_theme_font_size_override("font_size", 8)
		empty.add_theme_color_override("font_color", Color("4d463c"))
		empty.text = "Brak wpisów w tej kategorii Kroniki."
		_entries_box.add_child(empty)

	_page_lbl.text = "Strona %d / %d  ·  Wpisów w Kronice: %d" % [current_page + 1, total_pages, list.size()]
	_prev_btn.disabled = current_page <= 0
	_next_btn.disabled = current_page >= total_pages - 1
	if _notebook_bg != null:
		_notebook_bg.queue_redraw()


func _make_entry_card(e: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 68)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("f2ead5") if not bool(e.get("is_humorous", false)) else Color("f0e4c8")
	style.border_color = Color("8f7f63")
	style.set_border_width_all(1)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	card.add_theme_stylebox_override("panel", style)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	card.add_child(h)

	# Miniatura portretu pierwszego uczestnika (lub pieczątka kategorii)
	var mids: Array = e.get("member_ids", [])
	var port_path := ""
	if not mids.is_empty():
		var first_m := String(mids[0])
		var try_p := "res://assets/portraits/%s.png" % first_m
		if ResourceLoader.exists(try_p):
			port_path = try_p
	if port_path != "":
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(30, 34)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.texture = load(port_path) as Texture2D
		h.add_child(tr)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)

	var top_r := HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 6)
	v.add_child(top_r)

	var date_lbl := Label.new()
	date_lbl.add_theme_font_size_override("font_size", 6)
	date_lbl.add_theme_color_override("font_color", Color("962c24"))
	date_lbl.text = "[%s · DZ.%d]" % [String(e.get("date", "14.10.1984")), int(e.get("day", 1))]
	top_r.add_child(date_lbl)

	var t_lbl := Label.new()
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.add_theme_font_size_override("font_size", 7)
	t_lbl.add_theme_color_override("font_color", Color("1c1915"))
	t_lbl.text = String(e.get("title", "Wpis"))
	top_r.add_child(t_lbl)

	var loc_str := String(e.get("location_id", ""))
	if loc_str != "":
		var loc_btn := Button.new()
		loc_btn.add_theme_font_size_override("font_size", 6)
		loc_btn.text = "Pokaż na mapie →"
		var lid := StringName(loc_str)
		loc_btn.pressed.connect(func() -> void:
			visible = false
			focus_location_requested.emit(lid)
		)
		top_r.add_child(loc_btn)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 7)
	body.add_theme_color_override("font_color", Color("2b261f"))
	body.text = String(e.get("text", ""))
	v.add_child(body)

	return card


func _draw_notebook_paper() -> void:
	var r := Rect2(Vector2.ZERO, _notebook_bg.size)
	# Twarda okładka zeszytu A5 PRL + kremowa kartka w kratkę!
	_notebook_bg.draw_rect(Rect2(r.position - Vector2(6, 6), r.size + Vector2(12, 12)), Color("423225"))
	_notebook_bg.draw_rect(Rect2(r.position - Vector2(6, 6), r.size + Vector2(12, 12)), Color("1a1510"), false, 2.0)
	_notebook_bg.draw_rect(r, Color("ebe2ca"))
	# Kratka szkolna/zeszytowa (co 12 px)
	var grid_col := Color(0.45, 0.56, 0.68, 0.22)
	for x in range(12, int(r.size.x), 12):
		_notebook_bg.draw_line(Vector2(x, 0), Vector2(x, r.size.y), grid_col, 1.0)
	for y in range(12, int(r.size.y), 12):
		_notebook_bg.draw_line(Vector2(0, y), Vector2(r.size.x, y), grid_col, 1.0)
	# Czerwony pionowy margines zeszytu po lewej
	_notebook_bg.draw_line(Vector2(18, 0), Vector2(18, r.size.y), Color(0.76, 0.25, 0.22, 0.55), 1.5)
	# Czerwona pieczątka urzędowa w prawym dolnym narożniku
	_notebook_bg.draw_rect(Rect2(r.size.x - 134, 4, 122, 10), Color(0.72, 0.18, 0.16, 0.12))
