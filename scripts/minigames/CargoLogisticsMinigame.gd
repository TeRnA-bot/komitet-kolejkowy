class_name CargoLogisticsMinigame
extends MinigameBase
## 6.5. MINIGRA – DOSTAWA TOWARU (przestrzenna gra logistyczna: układanie skrzynek na pace Żuka 6×4!).
## Gracz dopasowuje i obraca [R] skrzynki różnych kształtów, kompletując zamówienie przed czasem.
## Pomocnicy: Sąsiad ze stołkiem (+12s i odblokowanie pola), Kuzyn (+bonus do ładunku).

const GRID_W := 6
const GRID_H := 4
const CELL_PX := 34
const GRID_ORIGIN := Vector2(40, 88)

const CRATE_CATALOG := [
	{"id": &"ham",    "name": "Skrzynia Szynki (2×2)",   "cells": [Vector2i(0,0), Vector2i(1,0), Vector2i(0,1), Vector2i(1,1)], "col": Color("b8544b")},
	{"id": &"flour",  "name": "Worki Mąki (1×3)",        "cells": [Vector2i(0,0), Vector2i(1,0), Vector2i(2,0)],                 "col": Color("c7b27c")},
	{"id": &"pipes",  "name": "Rury i Kolanka (L)",      "cells": [Vector2i(0,0), Vector2i(0,1), Vector2i(1,1)],                 "col": Color("5f7e8a")},
	{"id": &"coffee", "name": "Paczki Kawy (2×1)",       "cells": [Vector2i(0,0), Vector2i(1,0)],                                "col": Color("7d5536")},
	{"id": &"milk",   "name": "Transporter Mleka (2×1)", "cells": [Vector2i(0,0), Vector2i(1,0)],                                "col": Color("9cb0b8")},
	{"id": &"parts",  "name": "Części do windy (L)",     "cells": [Vector2i(0,0), Vector2i(1,0), Vector2i(1,1)],                 "col": Color("678a5c")},
]

var grid: Array = [] # GRID_H x GRID_W: "" wolne, "BLOCKED" zablokowane, albo id skrzynki
var placed_ids: Array[StringName] = []
var selected_crate_idx: int = 0
var rotation_steps: int = 0
var time_left: float = 48.0
var hover_cell := Vector2i(-1, -1)
var _status_msg: String = "Wybierz skrzynkę po prawej, obróć [R] i ułóż na pace Żuka!"
var _canvas: Control
var _crate_btns: Array[Button] = []


func _ready() -> void:
	init_minigame(&"cargo_logistics", "Logistyka dostawy (Paka Żuka A07)")
	time_left = 54.0 - float(difficulty) * 6.0 + (12.0 if has_member(&"neighbor") else 0.0)
	_init_grid()
	_build_ui()
	build_tutorial_banner(self, "Dopasuj wszystkie 6 skrzynek na siatce 6×4 paki Żuka. Klawisz [R] lub przycisk Obróć obraca skrzynkę o 90°.")


func _init_grid() -> void:
	grid.clear()
	for _y in range(GRID_H):
		var row: Array = []
		for _x in range(GRID_W):
			row.append("")
		grid.append(row)
	# Zablokowane koło zapasowe w rogu paki (chyba że Sąsiad je przełożył!)
	if not has_member(&"neighbor"):
		grid[3][5] = "BLOCKED"
		if difficulty >= 2:
			grid[0][5] = "BLOCKED"


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_cargo)
	add_child(_canvas)

	var right := VBoxContainer.new()
	right.position = Vector2(276, 80)
	right.size = Vector2(342, 224)
	right.add_theme_constant_override("separation", 4)
	add_child(right)

	var hdr := Label.new()
	hdr.add_theme_font_size_override("font_size", 8)
	hdr.add_theme_color_override("font_color", Palette.AMBER_LAMP)
	hdr.text = "LISTA ZAMÓWIENIA (kliknij skrzynkę):"
	right.add_child(hdr)

	_crate_btns.clear()
	for i in range(CRATE_CATALOG.size()):
		var c: Dictionary = CRATE_CATALOG[i]
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 7)
		b.text = "[ ] %s (%d pola)" % [c["name"], (c["cells"] as Array).size()]
		b.pressed.connect(func() -> void:
			selected_crate_idx = i
			rotation_steps = 0
			_refresh_buttons()
		)
		right.add_child(b)
		_crate_btns.append(b)

	var actions := HBoxContainer.new()
	actions.position = Vector2(40, 312)
	actions.size = Vector2(578, 34)
	actions.add_theme_constant_override("separation", 6)
	add_child(actions)

	var rot_btn := Button.new()
	rot_btn.add_theme_font_size_override("font_size", 8)
	rot_btn.text = "Obróć 90° [R]"
	rot_btn.pressed.connect(rotate_selected)
	actions.add_child(rot_btn)

	var clr_btn := Button.new()
	clr_btn.add_theme_font_size_override("font_size", 8)
	clr_btn.text = "Wyczyść pakę"
	clr_btn.pressed.connect(clear_grid)
	actions.add_child(clr_btn)

	var send_btn := Button.new()
	send_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	send_btn.add_theme_font_size_override("font_size", 8)
	send_btn.text = "ZAMKNIJ BURTĘ I WYŚLIJ TRANSPORT →"
	send_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	send_btn.pressed.connect(finish_transport)
	actions.add_child(send_btn)

	_refresh_buttons()


func _refresh_buttons() -> void:
	for i in range(_crate_btns.size()):
		var c: Dictionary = CRATE_CATALOG[i]
		var done := placed_ids.has(c["id"])
		var sel := (i == selected_crate_idx and not done)
		_crate_btns[i].disabled = done
		_crate_btns[i].text = ("%s %s (%d pola)" % ["[✓]" if done else ("[►]" if sel else "[ ]"), c["name"], (c["cells"] as Array).size()])
	_canvas.queue_redraw()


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
	if finished: return
	rotation_steps = (rotation_steps + 1) % 4
	if AudioManager != null: AudioManager.play_click()
	_canvas.queue_redraw()


func clear_grid() -> void:
	if finished: return
	placed_ids.clear()
	_init_grid()
	selected_crate_idx = 0
	_status_msg = "Paka opróżniona — zacznij układać od największej skrzyni!"
	_refresh_buttons()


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
	if not can_place_at(crate_idx, origin, rot):
		_status_msg = "Nie mieści się! Spróbuj obrócić skrzynkę [R] albo wybrać inne miejsce."
		return false
	var cid: StringName = CRATE_CATALOG[crate_idx]["id"]
	for off in get_rotated_cells(crate_idx, rot):
		grid[origin.y + off.y][origin.x + off.x] = String(cid)
	placed_ids.append(cid)
	if AudioManager != null: AudioManager.play_stamp()
	_status_msg = "Załadowano: %s (%d/%d)!" % [CRATE_CATALOG[crate_idx]["name"], placed_ids.size(), CRATE_CATALOG.size()]
	# Automatycznie wybierz kolejną niezaładowaną skrzynkę
	for i in range(CRATE_CATALOG.size()):
		if not placed_ids.has(CRATE_CATALOG[i]["id"]):
			selected_crate_idx = i
			rotation_steps = 0
			break
	_refresh_buttons()
	if placed_ids.size() == CRATE_CATALOG.size():
		finish_transport()
	return true


func finish_transport() -> void:
	if finished: return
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
	if has_member(&"neighbor"): skills.append("Sąsiad (więcej czasu i miejsca)")
	if has_member(&"cousin"): skills.append("Kuzyn (dodatkowe zapasy)")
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
	complete_minigame(tier, score, msg, eff, {}, skills)


func _unhandled_input(event: InputEvent) -> void:
	if finished: return
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_R:
			rotate_selected()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var mp := (event as InputEventMouseMotion).position - GRID_ORIGIN
		var gx := int(floor(mp.x / float(CELL_PX)))
		var gy := int(floor(mp.y / float(CELL_PX)))
		hover_cell = Vector2i(gx, gy) if (gx >= 0 and gx < GRID_W and gy >= 0 and gy < GRID_H) else Vector2i(-1, -1)
		_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			rotate_selected()
		elif mb.button_index == MOUSE_BUTTON_LEFT and hover_cell.x >= 0:
			place_crate_at(selected_crate_idx, hover_cell)


func _process(delta: float) -> void:
	if finished: return
	elapsed_time += delta
	time_left = maxf(0.0, time_left - delta)
	_canvas.queue_redraw()
	if time_left <= 0.0:
		finish_transport()


func _draw_cargo() -> void:
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("242321"))
	_canvas.draw_rect(Rect2(16, 10, 608, 22), Color("181a1b"))
	_canvas.draw_rect(Rect2(16, 10, 608, 22), Palette.UI_BORDER_LIGHT, false, 1.0)
	PixelArt.draw_text(_canvas, 24.0, 24.0, "MAGAZYN PSS SPOŁEM · ZAŁADUNEK PAKI ŻUKA A07 (6×4)", 8, Palette.AMBER_LAMP)
	PixelArt.draw_text(_canvas, 444.0, 24.0, "Czas: %ds · Załadowano: %d/6" % [ceili(time_left), placed_ids.size()], 7, Palette.CREAM)

	# Rama drewnianej paki Żuka
	var bed := Rect2(GRID_ORIGIN - Vector2(8, 8), Vector2(GRID_W * CELL_PX + 16, GRID_H * CELL_PX + 16))
	_canvas.draw_rect(bed, Color("4a3a2a"))
	_canvas.draw_rect(bed, Palette.AMBER_LAMP, false, 2.0)

	var col_by_id: Dictionary = {}
	for c in CRATE_CATALOG:
		col_by_id[String(c["id"])] = c["col"]

	for y in range(GRID_H):
		for x in range(GRID_W):
			var r := Rect2(GRID_ORIGIN + Vector2(x * CELL_PX, y * CELL_PX), Vector2(CELL_PX - 2, CELL_PX - 2))
			var val := String(grid[y][x])
			if val == "":
				_canvas.draw_rect(r, Color("312d28"))
			elif val == "BLOCKED":
				_canvas.draw_rect(r, Color("402424"))
				PixelArt.draw_text_centered(_canvas, r.position.x + 16, r.position.y + 20, "KOŁO", 6, Color("d47b74"))
			else:
				_canvas.draw_rect(r, col_by_id.get(val, Color("6c7a5c")))
			_canvas.draw_rect(r, Color("1a1816"), false, 1.0)

	# Podgląd ustawianej skrzynki pod kursorem
	if hover_cell.x >= 0 and not placed_ids.has(CRATE_CATALOG[selected_crate_idx]["id"]):
		var ok := can_place_at(selected_crate_idx, hover_cell)
		var pcol := Color(0.45, 0.92, 0.45, 0.48) if ok else Color(0.92, 0.30, 0.28, 0.52)
		for off in get_rotated_cells(selected_crate_idx):
			var gx := hover_cell.x + off.x
			var gy := hover_cell.y + off.y
			if gx >= 0 and gx < GRID_W and gy >= 0 and gy < GRID_H:
				_canvas.draw_rect(Rect2(GRID_ORIGIN + Vector2(gx * CELL_PX, gy * CELL_PX), Vector2(CELL_PX - 2, CELL_PX - 2)), pcol)

	PixelArt.draw_text(_canvas, 40.0, 258.0, _status_msg, 7, Palette.CREAM)
