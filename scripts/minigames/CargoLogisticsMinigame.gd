class_name CargoLogisticsMinigame
extends MinigameBase
## ETAP 3 (v0.8) – ZAŁADUNEK PAKI ŻUKA A07 (przestrzenna układanka 6×4 z prawdziwymi sprite'ami).
## Naprawiona obsługa myszy: osobny BoardSurface z _gui_input i get_local_mouse_position()
## (działa przy każdej skali okna canvas_items, aktualizuje komórkę również w momencie kliknięcia).
## Funkcje: wybór z listy, przeciąganie z cieniem pod kursorem, obrót [R]/PPM, podnoszenie i
## przestawianie ułożonych paczek, stos cofania [Ctrl+Z], zielony/czerwony podgląd siatki oraz
## świadome zatwierdzenie transportu (zero automatycznego zakończenia!).

const GRID_W := 6
const GRID_H := 4
const CELL_PX := 34
const GRID_ORIGIN := Vector2(36, 86)

const CRATE_CATALOG := [
	{
		"id": &"ham",
		"name": "Drewniana skrzynia szynki (2×2)",
		"short": "Szynka 2×2",
		"cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
		"base_size": Vector2i(2, 2),
		"tex": "res://assets/sprites/cargo/crate_ham.png",
		"col": Color("b8544b"),
	},
	{
		"id": &"flour",
		"name": "Worki mąki (1×3)",
		"short": "Mąka 1×3",
		"cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
		"base_size": Vector2i(3, 1),
		"tex": "res://assets/sprites/cargo/crate_flour.png",
		"col": Color("c7b27c"),
	},
	{
		"id": &"pipes",
		"name": "Skrzynia metalowych rur (L)",
		"short": "Rury (L)",
		"cells": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)],
		"base_size": Vector2i(2, 2),
		"tex": "res://assets/sprites/cargo/crate_pipes.png",
		"col": Color("5f7e8a"),
	},
	{
		"id": &"coffee",
		"name": "Kartony kawy (2×1)",
		"short": "Kawa 2×1",
		"cells": [Vector2i(0, 0), Vector2i(1, 0)],
		"base_size": Vector2i(2, 1),
		"tex": "res://assets/sprites/cargo/crate_coffee.png",
		"col": Color("7d5536"),
	},
	{
		"id": &"milk",
		"name": "Skrzynka mleka z butelkami (2×1)",
		"short": "Mleko 2×1",
		"cells": [Vector2i(0, 0), Vector2i(1, 0)],
		"base_size": Vector2i(2, 1),
		"tex": "res://assets/sprites/cargo/crate_milk.png",
		"col": Color("9cb0b8"),
	},
	{
		"id": &"parts",
		"name": "Skrzynia części do windy (L)",
		"short": "Części (L)",
		"cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)],
		"base_size": Vector2i(2, 2),
		"tex": "res://assets/sprites/cargo/crate_parts.png",
		"col": Color("678a5c"),
	},
]

var grid: Array = [] # GRID_H x GRID_W: "" wolne, "BLOCKED" koło zapasowe, lub String(id)
var placed_ids: Array[StringName] = []
var placed_crates: Dictionary = {} # StringName -> {"idx": int, "origin": Vector2i, "rot": int}
var selected_crate_idx: int = 0
var rotation_steps: int = 0
var time_left: float = 60.0
var hover_cell := Vector2i(-1, -1)
var is_dragging := false
var drag_mouse_local := Vector2(-999, -999)
var _lifted_backup: Dictionary = {} # jeśli podniesiono ułożoną paczkę, Esc ją przywraca
var _undo_stack: Array[Dictionary] = []

var _status_msg: String = "Wybierz lub przeciągnij skrzynkę na pakę Żuka. Obrót: [R] lub PPM. Kliknij ułożoną, aby przestawić."
var _crate_textures: Dictionary = {} # StringName -> Texture2D
var _canvas: Control
var _board_surface: Control
var _drag_layer: Control
var _crate_btns: Array[Button] = []
var _undo_btn: Button
var _send_btn: Button


func _ready() -> void:
	init_minigame(&"cargo_logistics", "Załadunek paki Żuka A07")
	time_left = 68.0 - float(difficulty) * 6.0 + (12.0 if has_member(&"neighbor") else 0.0)
	_load_crate_textures()
	_init_grid()
	_build_ui()
	build_tutorial_banner(self, "Wybierz lub przeciągnij skrzynki na siatkę 6×4. [R]/PPM obraca, klik na ułożoną paczkę pozwala ją przestawić, a po sprawdzeniu kliknij ZATWIERDŹ I WYŚLIJ TRANSPORT.")


func _load_crate_textures() -> void:
	_crate_textures.clear()
	for c in CRATE_CATALOG:
		var path := String(c["tex"])
		if ResourceLoader.exists(path):
			_crate_textures[c["id"]] = load(path) as Texture2D


func _init_grid() -> void:
	grid.clear()
	for _y in range(GRID_H):
		var row: Array = []
		for _x in range(GRID_W):
			row.append("")
		grid.append(row)
	# Koło zapasowe na pace (Sąsiad potrafi je odkręcić i zyskać wolne pola!)
	if not has_member(&"neighbor"):
		grid[3][5] = "BLOCKED"
		if difficulty >= 2:
			grid[0][5] = "BLOCKED"


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.name = "CargoCanvas"
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_cargo)
	add_child(_canvas)

	# Dedykowana, nieblokowana przez listę zamówień powierzchnia interakcji paki Żuka!
	_board_surface = Control.new()
	_board_surface.name = "BoardSurface"
	_board_surface.position = GRID_ORIGIN
	_board_surface.size = Vector2(GRID_W * CELL_PX, GRID_H * CELL_PX)
	_board_surface.mouse_filter = Control.MOUSE_FILTER_STOP
	_board_surface.z_index = 4
	_board_surface.gui_input.connect(_on_board_gui_input)
	_board_surface.mouse_exited.connect(_on_board_mouse_exited)
	add_child(_board_surface)

	# Prawy panel z listą 6 ładunków (każdy ma ikonkę sprite'a i wspiera klik + przeciągnięcie)
	var right := VBoxContainer.new()
	right.position = Vector2(268, 74)
	right.size = Vector2(354, 224)
	right.z_index = 5
	right.add_theme_constant_override("separation", 3)
	add_child(right)

	var hdr := Label.new()
	hdr.add_theme_font_size_override("font_size", 8)
	hdr.add_theme_color_override("font_color", Palette.AMBER_LAMP)
	hdr.text = "ZAMÓWIENIE (kliknij lub przeciągnij na pakę):"
	right.add_child(hdr)

	_crate_btns.clear()
	for i in range(CRATE_CATALOG.size()):
		var c: Dictionary = CRATE_CATALOG[i]
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 26)
		b.add_theme_font_size_override("font_size", 7)
		b.expand_icon = true
		var tex: Texture2D = _crate_textures.get(c["id"], null)
		if tex != null:
			b.icon = tex
		b.button_down.connect(_on_crate_button_down.bind(i))
		b.pressed.connect(_on_crate_button_pressed.bind(i))
		right.add_child(b)
		_crate_btns.append(b)

	# Dolny pasek przycisków akcji
	var actions := HBoxContainer.new()
	actions.position = Vector2(36, 314)
	actions.size = Vector2(586, 32)
	actions.z_index = 6
	actions.add_theme_constant_override("separation", 5)
	add_child(actions)

	var rot_btn := Button.new()
	rot_btn.add_theme_font_size_override("font_size", 7)
	rot_btn.text = "Obróć 90° [R]"
	rot_btn.pressed.connect(rotate_selected)
	actions.add_child(rot_btn)

	_undo_btn = Button.new()
	_undo_btn.add_theme_font_size_override("font_size", 7)
	_undo_btn.text = "Cofnij ruch [Ctrl+Z]"
	_undo_btn.pressed.connect(undo_last_action)
	actions.add_child(_undo_btn)

	var clr_btn := Button.new()
	clr_btn.add_theme_font_size_override("font_size", 7)
	clr_btn.text = "Wyczyść"
	clr_btn.pressed.connect(clear_grid)
	actions.add_child(clr_btn)

	_send_btn = Button.new()
	_send_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_send_btn.add_theme_font_size_override("font_size", 8)
	_send_btn.text = "ZATWIERDŹ I WYŚLIJ TRANSPORT →"
	_send_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	_send_btn.pressed.connect(finish_transport)
	actions.add_child(_send_btn)

	# Warstwa wierzchnia do rysowania cienia przeciąganej paczki nad całą planszą
	_drag_layer = Control.new()
	_drag_layer.name = "DragPreviewLayer"
	_drag_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_drag_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_drag_layer.z_index = 12
	_drag_layer.draw.connect(_draw_drag_overlay)
	add_child(_drag_layer)

	_refresh_buttons()


func _on_crate_button_down(idx: int) -> void:
	if finished:
		return
	var cid: StringName = CRATE_CATALOG[idx]["id"]
	if placed_ids.has(cid):
		# Kliknięcie już ułożonej pozycji na liście podnosi ją z paki do przestawienia!
		var info: Dictionary = placed_crates.get(cid, {})
		if not info.is_empty():
			pickup_crate_at(info["origin"])
	else:
		_restore_lifted_if_needed()
		selected_crate_idx = idx
		rotation_steps = 0
		_status_msg = "Wybrano: %s — przeciągnij lub kliknij na pace Żuka (obrót [R]/PPM)." % CRATE_CATALOG[idx]["name"]
	is_dragging = true
	drag_mouse_local = _canvas.get_local_mouse_position()
	_refresh_buttons()


func _on_crate_button_pressed(idx: int) -> void:
	if finished:
		return
	var cid: StringName = CRATE_CATALOG[idx]["id"]
	if not placed_ids.has(cid):
		selected_crate_idx = idx
		_refresh_buttons()


## Bezpieczna konwersja lokalnych współrzędnych BoardSurface na komórkę siatki (działa w każdej skali okna!).
func local_board_pos_to_cell(local_pos: Vector2) -> Vector2i:
	var gx := int(floor(local_pos.x / float(CELL_PX)))
	var gy := int(floor(local_pos.y / float(CELL_PX)))
	if gx >= 0 and gx < GRID_W and gy >= 0 and gy < GRID_H:
		return Vector2i(gx, gy)
	return Vector2i(-1, -1)


func _on_board_gui_input(event: InputEvent) -> void:
	if finished:
		return
	# Zawsze wyliczamy współrzędne lokalne przez get_local_mouse_position()!
	var local_pos := _board_surface.get_local_mouse_position()
	hover_cell = local_board_pos_to_cell(local_pos)
	drag_mouse_local = _canvas.get_local_mouse_position()

	if event is InputEventMouseMotion:
		_queue_redraw_all()
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			rotate_selected()
			_board_surface.accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_handle_board_left_click(hover_cell)
				_board_surface.accept_event()
			elif not mb.pressed and is_dragging:
				is_dragging = false
				if hover_cell.x >= 0 and selected_crate_idx >= 0:
					place_crate_at(selected_crate_idx, hover_cell)
				_queue_redraw_all()
				_board_surface.accept_event()


func _handle_board_left_click(cell: Vector2i) -> void:
	if cell.x < 0 or cell.y < 0:
		return
	var occupant := String(grid[cell.y][cell.x])
	# Jeśli mamy aktywną niezaładowaną skrzynkę i mieści się w tym miejscu — stawiamy ją!
	if selected_crate_idx >= 0 and not placed_ids.has(CRATE_CATALOG[selected_crate_idx]["id"]):
		if can_place_at(selected_crate_idx, cell):
			place_crate_at(selected_crate_idx, cell)
			return
		# Jeśli gracz kliknął na już położoną skrzynkę, pozwól mu ją podnieść i przestawić!
		if occupant != "" and occupant != "BLOCKED":
			pickup_crate_at(cell)
			is_dragging = true
			return
		# W przeciwnym razie wyraźny komunikat o błędzie
		place_crate_at(selected_crate_idx, cell)
		return
	# Brak aktywnej skrzynki (np. wszystkie 6 ułożone): klik na ułożoną paczkę podnosi ją do korekty!
	if occupant != "" and occupant != "BLOCKED":
		pickup_crate_at(cell)
		is_dragging = true


func _on_board_mouse_exited() -> void:
	hover_cell = Vector2i(-1, -1)
	_queue_redraw_all()


func _input(event: InputEvent) -> void:
	if finished:
		return
	if event is InputEventMouseMotion:
		drag_mouse_local = _canvas.get_local_mouse_position()
		var board_local := _board_surface.get_local_mouse_position()
		hover_cell = local_board_pos_to_cell(board_local)
		if is_dragging:
			_queue_redraw_all()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and is_dragging:
			is_dragging = false
			var board_local := _board_surface.get_local_mouse_position()
			var cell := local_board_pos_to_cell(board_local)
			hover_cell = cell
			if cell.x >= 0 and selected_crate_idx >= 0 and not placed_ids.has(CRATE_CATALOG[selected_crate_idx]["id"]):
				place_crate_at(selected_crate_idx, cell)
			_queue_redraw_all()
	elif event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_R:
			rotate_selected()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_Z and (ke.ctrl_pressed or ke.meta_pressed):
			undo_last_action()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_ESCAPE:
			cancel_selection()
			get_viewport().set_input_as_handled()


func _push_undo_snapshot() -> void:
	var grid_copy: Array = []
	for row in grid:
		grid_copy.append((row as Array).duplicate())
	_undo_stack.append({
		"grid": grid_copy,
		"placed_ids": placed_ids.duplicate(),
		"placed_crates": placed_crates.duplicate(true),
		"selected_crate_idx": selected_crate_idx,
		"rotation_steps": rotation_steps,
	})
	if _undo_stack.size() > 30:
		_undo_stack.pop_front()


func undo_last_action() -> bool:
	if finished or _undo_stack.is_empty():
		_status_msg = "Brak ruchów do cofnięcia."
		_queue_redraw_all()
		return false
	var snap: Dictionary = _undo_stack.pop_back()
	grid = snap["grid"]
	placed_ids.clear()
	for id_v in snap["placed_ids"]:
		placed_ids.append(StringName(id_v))
	placed_crates = snap["placed_crates"]
	selected_crate_idx = int(snap["selected_crate_idx"])
	rotation_steps = int(snap["rotation_steps"])
	_lifted_backup.clear()
	is_dragging = false
	if AudioManager != null:
		AudioManager.play_click()
	_status_msg = "Cofnięto ostatni ruch (załadowano: %d/6)." % placed_ids.size()
	_refresh_buttons()
	return true


func cancel_selection() -> void:
	is_dragging = false
	_restore_lifted_if_needed()
	_status_msg = "Anulowano przenoszenie — wybierz skrzynkę z listy lub kliknij ułożoną paczkę."
	_refresh_buttons()


func _restore_lifted_if_needed() -> void:
	if _lifted_backup.is_empty():
		return
	var idx: int = int(_lifted_backup["idx"])
	var orig: Vector2i = _lifted_backup["origin"]
	var rot: int = int(_lifted_backup["rot"])
	_lifted_backup.clear()
	if can_place_at(idx, orig, rot):
		var cid: StringName = CRATE_CATALOG[idx]["id"]
		for off in get_rotated_cells(idx, rot):
			grid[orig.y + off.y][orig.x + off.x] = String(cid)
		placed_ids.append(cid)
		placed_crates[cid] = {"idx": idx, "origin": orig, "rot": rot}


func _refresh_buttons() -> void:
	for i in range(_crate_btns.size()):
		var c: Dictionary = CRATE_CATALOG[i]
		var done := placed_ids.has(c["id"])
		var sel := (i == selected_crate_idx and not done)
		_crate_btns[i].disabled = false # Kliknięcie ułożonej też działa (podnosi ją z paki!)
		_crate_btns[i].text = "%s %s (%d pola)" % [
			"[✓]" if done else ("[►]" if sel else "[ ]"),
			c["name"],
			(c["cells"] as Array).size(),
		]
		if sel:
			_crate_btns[i].add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Color("4a3b20"), Palette.AMBER_LAMP))
		elif done:
			_crate_btns[i].add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Color("243628"), Palette.PATIENCE_HIGH))
		else:
			_crate_btns[i].remove_theme_stylebox_override("normal")
	if _undo_btn != null:
		_undo_btn.disabled = _undo_stack.is_empty()
	if _send_btn != null:
		var all_loaded := placed_ids.size() == CRATE_CATALOG.size()
		_send_btn.text = "✓ ZATWIERDŹ I WYŚLIJ PEŁNY TRANSPORT (6/6) →" if all_loaded else "ZATWIERDŹ I WYŚLIJ TRANSPORT (%d/6) →" % placed_ids.size()
		_send_btn.add_theme_stylebox_override(
			"normal",
			ThemeBuilder.make_stamp_button(Color("2d5230") if all_loaded else Palette.OLIVE_DARK, Color("8fe885") if all_loaded else Palette.PATIENCE_HIGH)
		)
	_queue_redraw_all()


func get_rotated_cells(crate_idx: int, rot: int = -1) -> Array[Vector2i]:
	var r := rotation_steps if rot < 0 else rot
	var base: Array = CRATE_CATALOG[crate_idx]["cells"]
	var out: Array[Vector2i] = []
	var min_x := 999
	var min_y := 999
	for p: Vector2i in base:
		var q := p
		for _k in range(r % 4):
			q = Vector2i(-q.y, q.x)
		out.append(q)
		min_x = mini(min_x, q.x)
		min_y = mini(min_y, q.y)
	var norm: Array[Vector2i] = []
	for q in out:
		norm.append(Vector2i(q.x - min_x, q.y - min_y))
	return norm


func rotate_selected() -> void:
	if finished or selected_crate_idx < 0:
		return
	rotation_steps = (rotation_steps + 1) % 4
	if AudioManager != null:
		AudioManager.play_click()
	_status_msg = "Obrócono: %s (%d°)." % [CRATE_CATALOG[selected_crate_idx]["short"], rotation_steps * 90]
	_queue_redraw_all()


func clear_grid() -> void:
	if finished:
		return
	_push_undo_snapshot()
	_lifted_backup.clear()
	placed_ids.clear()
	placed_crates.clear()
	_init_grid()
	selected_crate_idx = 0
	rotation_steps = 0
	is_dragging = false
	_status_msg = "Paka opróżniona — zacznij układać od skrzyni szynki 2×2!"
	_refresh_buttons()


func pickup_crate_at(cell: Vector2i) -> bool:
	if finished or cell.x < 0 or cell.x >= GRID_W or cell.y < 0 or cell.y >= GRID_H:
		return false
	var val := String(grid[cell.y][cell.x])
	if val == "" or val == "BLOCKED":
		return false
	var cid := StringName(val)
	if not placed_crates.has(cid):
		return false
	_restore_lifted_if_needed()
	_push_undo_snapshot()
	var info: Dictionary = placed_crates[cid]
	var idx: int = int(info["idx"])
	var orig: Vector2i = info["origin"]
	var rot: int = int(info["rot"])
	for y in range(GRID_H):
		for x in range(GRID_W):
			if String(grid[y][x]) == val:
				grid[y][x] = ""
	placed_ids.erase(cid)
	placed_crates.erase(cid)
	_lifted_backup = {"idx": idx, "origin": orig, "rot": rot}
	selected_crate_idx = idx
	rotation_steps = rot
	if AudioManager != null:
		AudioManager.play_click()
	_status_msg = "Podniesiono: %s — kliknij nowe miejsce (obrót [R], Esc anuluje)." % CRATE_CATALOG[idx]["name"]
	_refresh_buttons()
	return true


func can_place_at(crate_idx: int, origin: Vector2i, rot: int = -1) -> bool:
	if crate_idx < 0 or crate_idx >= CRATE_CATALOG.size():
		return false
	if placed_ids.has(CRATE_CATALOG[crate_idx]["id"]):
		return false
	for off in get_rotated_cells(crate_idx, rot):
		var cx := origin.x + off.x
		var cy := origin.y + off.y
		if cx < 0 or cx >= GRID_W or cy < 0 or cy >= GRID_H:
			return false
		if String(grid[cy][cx]) != "":
			return false
	return true


func place_crate_at(crate_idx: int, origin: Vector2i, rot: int = -1) -> bool:
	var use_rot := rotation_steps if rot < 0 else (rot % 4)
	if not can_place_at(crate_idx, origin, use_rot):
		_status_msg = "Nie mieści się w tym miejscu (kolizja lub brzeg paki)! Obróć [R] albo przesuń."
		_queue_redraw_all()
		return false
	_push_undo_snapshot()
	_lifted_backup.clear()
	var cid: StringName = CRATE_CATALOG[crate_idx]["id"]
	for off in get_rotated_cells(crate_idx, use_rot):
		grid[origin.y + off.y][origin.x + off.x] = String(cid)
	placed_ids.append(cid)
	placed_crates[cid] = {"idx": crate_idx, "origin": origin, "rot": use_rot}
	if AudioManager != null:
		AudioManager.play_stamp()
	# Automatycznie zaznacz kolejną niezaładowaną skrzynkę (lub -1 gdy wszystkie 6 na pace!)
	selected_crate_idx = -1
	rotation_steps = 0
	for i in range(CRATE_CATALOG.size()):
		if not placed_ids.has(CRATE_CATALOG[i]["id"]):
			selected_crate_idx = i
			break
	if placed_ids.size() == CRATE_CATALOG.size():
		# NIE kończymy automatycznie — gracz sam sprawdza i zatwierdza wysyłkę!
		_status_msg = "Komplet 6/6 paczek ułożony! Sprawdź załadunek i kliknij ZATWIERDŹ I WYŚLIJ TRANSPORT."
	else:
		_status_msg = "Załadowano: %s (%d/6). Wybierz kolejne miejsce lub kliknij ułożoną, by przestawić." % [
			CRATE_CATALOG[crate_idx]["short"], placed_ids.size()
		]
	_refresh_buttons()
	return true


func finish_transport() -> void:
	if finished:
		return
	_restore_lifted_if_needed()
	var cnt := placed_ids.size()
	var tier := OutcomeTier.FAIL
	if cnt == CRATE_CATALOG.size() and time_left >= 12.0:
		tier = OutcomeTier.PERFECT
	elif cnt == CRATE_CATALOG.size():
		tier = OutcomeTier.SUCCESS
	elif cnt >= 4:
		tier = OutcomeTier.PARTIAL
	var score := cnt * 15 + int(time_left * 0.5)
	var skills: Array[String] = []
	if has_member(&"neighbor"):
		skills.append("Sąsiad (więcej czasu i brak koła zapasowego)")
	if has_member(&"cousin"):
		skills.append("Kuzyn (dodatkowe zapasy)")
	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"goods_acquired": 4, "parts_delta": 2, "trust_delta": 10}
			msg = "Wzorowy załadunek Żuka (%d/6 skrzynek, %ds zapasu)! Całe osiedle dostało przydział (+4 towary, +2 Części, +10 Zaufania)." % [cnt, ceili(time_left)]
		OutcomeTier.SUCCESS:
			eff = {"goods_acquired": 3, "parts_delta": 1, "trust_delta": 7}
			msg = "Kompletny transport dostarczony pod PSS Społem (%d/6 skrzynek, +3 towary, +7 Zaufania)." % cnt
		OutcomeTier.PARTIAL:
			eff = {"goods_acquired": 2, "trust_delta": 2}
			msg = "Dostawa częściowa (%d/6 skrzynek) — część towaru została w magazynie (+2 towary)." % cnt
		_:
			eff = {"trust_delta": -6, "rival_delta": 5}
			msg = "Niedostateczny załadunek (%d/6) — kierowca odjechał z połową pustej paki (-6 Zaufania, Blok nr 16 przejmuje resztę)." % cnt

	if GameState != null and GameState.has_method("save_cargo_result"):
		GameState.save_cargo_result({
			"placed_count": cnt,
			"total_crates": CRATE_CATALOG.size(),
			"tier": int(tier),
			"tier_label": tier_label(tier),
			"score": score,
			"time_left": snappedf(time_left, 0.1),
		})
	complete_minigame(tier, score, msg, eff, {}, skills)


func _process(delta: float) -> void:
	if finished:
		return
	elapsed_time += delta
	time_left = maxf(0.0, time_left - delta)
	_queue_redraw_all()
	if time_left <= 0.0:
		finish_transport()


func _queue_redraw_all() -> void:
	if _canvas != null:
		_canvas.queue_redraw()
	if _drag_layer != null:
		_drag_layer.queue_redraw()


func _draw_crate_sprite(canvas: CanvasItem, crate_idx: int, origin_px: Vector2, rot: int, alpha: float = 1.0, with_shadow: bool = false) -> void:
	var c: Dictionary = CRATE_CATALOG[crate_idx]
	var tex: Texture2D = _crate_textures.get(c["id"], null)
	var bsize: Vector2i = c["base_size"]
	var r := rot % 4
	var bw := bsize.x if (r % 2 == 0) else bsize.y
	var bh := bsize.y if (r % 2 == 0) else bsize.x
	var center := origin_px + Vector2(bw * CELL_PX * 0.5, bh * CELL_PX * 0.5)
	var tex_w := float(bsize.x * CELL_PX)
	var tex_h := float(bsize.y * CELL_PX)

	if tex != null:
		if with_shadow:
			canvas.draw_set_transform(center + Vector2(4.0, 5.0), float(r) * PI * 0.5, Vector2.ONE)
			canvas.draw_texture_rect(tex, Rect2(-tex_w * 0.5, -tex_h * 0.5, tex_w, tex_h), false, Color(0.04, 0.04, 0.04, 0.48 * alpha))
		canvas.draw_set_transform(center, float(r) * PI * 0.5, Vector2.ONE)
		canvas.draw_texture_rect(tex, Rect2(-tex_w * 0.5, -tex_h * 0.5, tex_w, tex_h), false, Color(1.0, 1.0, 1.0, alpha))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var col: Color = c["col"]
		for off in get_rotated_cells(crate_idx, r):
			canvas.draw_rect(Rect2(origin_px + Vector2(off.x * CELL_PX, off.y * CELL_PX), Vector2(CELL_PX - 2, CELL_PX - 2)), Color(col, alpha))


func _draw_cargo() -> void:
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("22211f"))
	# Górny nagłówek PRL
	_canvas.draw_rect(Rect2(14, 8, 612, 24), Color("17191a"))
	_canvas.draw_rect(Rect2(14, 8, 612, 24), Palette.UI_BORDER_LIGHT, false, 1.0)
	PixelArt.draw_text(_canvas, 22.0, 23.0, "MAGAZYN PSS SPOŁEM · ZAŁADUNEK PAKI ŻUKA A07 (6×4)", 8, Palette.AMBER_LAMP)
	var t_col := Palette.PATIENCE_LOW if time_left <= 12.0 else Palette.CREAM
	PixelArt.draw_text(_canvas, 444.0, 23.0, "Czas: %ds · Załadowano: %d/6" % [ceili(time_left), placed_ids.size()], 7, t_col)

	# Kabina i drewniane burty paki Żuka
	var bed := Rect2(GRID_ORIGIN - Vector2(10, 10), Vector2(GRID_W * CELL_PX + 20, GRID_H * CELL_PX + 20))
	_canvas.draw_rect(Rect2(bed.position - Vector2(16, 4), Vector2(18, bed.size.y + 8)), Color("3b4f58")) # kabina Żuka po lewej
	_canvas.draw_rect(Rect2(bed.position - Vector2(16, 4), Vector2(18, bed.size.y + 8)), Color("1a2226"), false, 1.0)
	_canvas.draw_rect(bed, Color("4a3826"))
	_canvas.draw_rect(bed, Palette.AMBER_LAMP, false, 2.0)

	# Deski podłogi paki i siatka 6×4
	for y in range(GRID_H):
		for x in range(GRID_W):
			var r := Rect2(GRID_ORIGIN + Vector2(x * CELL_PX, y * CELL_PX), Vector2(CELL_PX, CELL_PX))
			var val := String(grid[y][x])
			if val == "BLOCKED":
				_canvas.draw_rect(r, Color("3c2424"))
				_canvas.draw_circle(r.position + Vector2(CELL_PX * 0.5, CELL_PX * 0.5), 12.0, Color("1c1b1a"))
				_canvas.draw_circle(r.position + Vector2(CELL_PX * 0.5, CELL_PX * 0.5), 5.0, Color("76797a"))
				PixelArt.draw_text_centered(_canvas, r.position.x + 17.0, r.position.y + 20.0, "KOŁO", 5, Color("f0a8a0"))
			else:
				_canvas.draw_rect(r, Color("302a23") if ((x + y) % 2 == 0) else Color("2a251f"))
			_canvas.draw_rect(r, Color("1c1916"), false, 1.0)

	# Prawdziwe sprite'y ułożonych skrzynek
	for cid in placed_ids:
		if not placed_crates.has(cid):
			continue
		var info: Dictionary = placed_crates[cid]
		var idx: int = int(info["idx"])
		var orig: Vector2i = info["origin"]
		var rot: int = int(info["rot"])
		var px := GRID_ORIGIN + Vector2(orig.x * CELL_PX, orig.y * CELL_PX)
		_draw_crate_sprite(_canvas, idx, px, rot, 1.0, true)

	# Podgląd ustawianej skrzynki dopasowany do siatki (z cieniem i zieloną/czerwoną obwódką!)
	if selected_crate_idx >= 0 and hover_cell.x >= 0 and not placed_ids.has(CRATE_CATALOG[selected_crate_idx]["id"]):
		var ok := can_place_at(selected_crate_idx, hover_cell)
		var px := GRID_ORIGIN + Vector2(hover_cell.x * CELL_PX, hover_cell.y * CELL_PX)
		_draw_crate_sprite(_canvas, selected_crate_idx, px, rotation_steps, 0.86 if ok else 0.55, true)
		var fill_c := Color(0.35, 0.90, 0.42, 0.28) if ok else Color(0.95, 0.25, 0.25, 0.40)
		var border_c := Color("79e87e") if ok else Color("ff6b6b")
		for off in get_rotated_cells(selected_crate_idx):
			var gx := hover_cell.x + off.x
			var gy := hover_cell.y + off.y
			var cr := Rect2(GRID_ORIGIN + Vector2(gx * CELL_PX, gy * CELL_PX), Vector2(CELL_PX, CELL_PX))
			_canvas.draw_rect(cr, fill_c)
			_canvas.draw_rect(cr, border_c, false, 2.0)

	# Podpis statusu i legenda klawiszy pod paką
	_canvas.draw_rect(Rect2(36, 238, 224, 68), Color("191b1c"))
	_canvas.draw_rect(Rect2(36, 238, 224, 68), Palette.UI_BORDER_LIGHT, false, 1.0)
	var sel_txt := "Wybrana: " + (String(CRATE_CATALOG[selected_crate_idx]["short"]) if selected_crate_idx >= 0 else "Brak (kliknij paczkę)")
	PixelArt.draw_text(_canvas, 42.0, 252.0, sel_txt, 7, Palette.AMBER_LAMP)
	PixelArt.draw_text(_canvas, 42.0, 266.0, "LPM: połóż / podnieś paczkę · PPM lub [R]: obrót", 6, Color("b8b5a9"))
	PixelArt.draw_text(_canvas, 42.0, 279.0, "[Ctrl+Z]: cofnij ruch · [Esc]: odłóż", 6, Color("b8b5a9"))
	PixelArt.draw_text(_canvas, 42.0, 296.0, _status_msg.left(44), 6, Palette.CREAM)


func _draw_drag_overlay() -> void:
	# Gdy gracz ciągnie skrzynkę znad listy zamówień w stronę paki (jeszcze poza siatką!)
	if is_dragging and hover_cell.x < 0 and selected_crate_idx >= 0 and not placed_ids.has(CRATE_CATALOG[selected_crate_idx]["id"]):
		var c: Dictionary = CRATE_CATALOG[selected_crate_idx]
		var bsize: Vector2i = c["base_size"]
		var bw := bsize.x if (rotation_steps % 2 == 0) else bsize.y
		var bh := bsize.y if (rotation_steps % 2 == 0) else bsize.x
		var top_left := drag_mouse_local - Vector2(bw * CELL_PX * 0.5, bh * CELL_PX * 0.5)
		_draw_crate_sprite(_drag_layer, selected_crate_idx, top_left, rotation_steps, 0.90, true)
