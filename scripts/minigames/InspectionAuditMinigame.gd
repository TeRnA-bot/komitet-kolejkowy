class_name InspectionAuditMinigame
extends MinigameBase
## 6.9. MINIGRA – KONTROLA ADMINISTRACJI (przeszukiwanie 3 pomieszczeń, wykrywanie usterek,
## klasyfikacja PILNE / DROBNE oraz selektywna naprawa za ograniczony budżet części przed raportem!).

const ROOMS := ["Klatka schodowa", "Piwnica Komitetu", "Węzeł cieplny (Kotłownia)"]

const DEFECTS := [
	{"id": &"rail",   "room": 0, "pos": Vector2(180, 152), "name": "Luźna poręcz schodowa",        "urgent": true,  "desc": "Grozi wypadkiem podczas kontroli!"},
	{"id": &"bulb",   "room": 0, "pos": Vector2(442, 102), "name": "Spalona żarówka na półpiętrze", "urgent": false, "desc": "Drobiazg — wystarczy wpisać w raport."},
	{"id": &"pipe",   "room": 1, "pos": Vector2(210, 118), "name": "Kapiący zawór główny",          "urgent": true,  "desc": "Pilna usterka techniczna w piwnicy!"},
	{"id": &"board",  "room": 1, "pos": Vector2(456, 174), "name": "Krzywa tablica ogłoszeń",       "urgent": false, "desc": "Drobne zaniedbanie estetyczne."},
	{"id": &"valve",  "room": 2, "pos": Vector2(226, 168), "name": "Zablokowany odpowietrznik",     "urgent": true,  "desc": "Krytyczna usterka przed zimą!"},
	{"id": &"glass",  "room": 2, "pos": Vector2(468, 134), "name": "Zakurzona szybka manometru",    "urgent": false, "desc": "Wystarczy przetrzeć lub odnotować."},
]

var current_room: int = 0
var found_ids: Array[StringName] = []
var classified: Dictionary = {} # id -> bool (true=PILNE, false=DROBNE)
var repaired_ids: Array[StringName] = []
var repair_kits_left: int = 3
var active_defect_id: StringName = &""
var _status_msg: String = "Klikaj widoczne usterki na schemacie pomieszczenia, sklasyfikuj je i napraw PILNE!"
var _canvas: Control
var _room_btns: Array[Button] = []
var _defect_panel: PanelContainer
var _defect_lbl: Label
var _hotspots_layer: Control


func _ready() -> void:
	init_minigame(&"inspection_audit", "Kontrola administracji spółdzielni")
	repair_kits_left = 3 + (1 if has_member(&"uncle") else 0)
	_build_ui()
	build_tutorial_banner(self, "Przeszukaj wszystkie 3 pomieszczenia (zakładki u góry). Kliknij usterkę, oznacz jako PILNE lub DROBNE i napraw 3 pilne usterki!", 196.0)


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_room)
	add_child(_canvas)

	var tabs := HBoxContainer.new()
	tabs.position = Vector2(24, 38)
	tabs.size = Vector2(592, 26)
	tabs.add_theme_constant_override("separation", 6)
	add_child(tabs)
	for i in range(ROOMS.size()):
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 7)
		b.text = "%d. %s" % [i + 1, ROOMS[i]]
		var ri := i
		b.pressed.connect(func() -> void: switch_room(ri))
		tabs.add_child(b)
		_room_btns.append(b)

	_hotspots_layer = Control.new()
	_hotspots_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hotspots_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_hotspots_layer)

	_defect_panel = PanelContainer.new()
	_defect_panel.position = Vector2(24, 240)
	_defect_panel.size = Vector2(592, 62)
	_defect_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_metal_panel(Palette.UI_PANEL_LIGHT))
	add_child(_defect_panel)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 4)
	_defect_panel.add_child(dv)

	_defect_lbl = Label.new()
	_defect_lbl.add_theme_font_size_override("font_size", 7)
	_defect_lbl.text = _status_msg
	dv.add_child(_defect_lbl)

	var dbtns := HBoxContainer.new()
	dbtns.add_theme_constant_override("separation", 6)
	dv.add_child(dbtns)

	var b_urg := Button.new()
	b_urg.add_theme_font_size_override("font_size", 7)
	b_urg.text = "Sklasyfikuj: PILNE [!]"
	b_urg.pressed.connect(func() -> void: classify_active(true))
	dbtns.add_child(b_urg)

	var b_min := Button.new()
	b_min.add_theme_font_size_override("font_size", 7)
	b_min.text = "Sklasyfikuj: DROBNE [•]"
	b_min.pressed.connect(func() -> void: classify_active(false))
	dbtns.add_child(b_min)

	var b_rep := Button.new()
	b_rep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_rep.add_theme_font_size_override("font_size", 7)
	b_rep.text = "Napraw na miejscu (-1 Zestaw)"
	b_rep.pressed.connect(repair_active)
	dbtns.add_child(b_rep)

	var submit_btn := Button.new()
	submit_btn.position = Vector2(160, 312)
	submit_btn.size = Vector2(320, 34)
	submit_btn.add_theme_font_size_override("font_size", 8)
	submit_btn.text = "ZŁÓŻ PROTOKÓŁ INSPEKTOROWI KRAWCZYKOWI →"
	submit_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	submit_btn.pressed.connect(submit_audit)
	add_child(submit_btn)

	switch_room(0)


func switch_room(idx: int) -> void:
	current_room = clampi(idx, 0, ROOMS.size() - 1)
	active_defect_id = &""
	_rebuild_hotspots()
	_canvas.queue_redraw()


func _rebuild_hotspots() -> void:
	for ch in _hotspots_layer.get_children():
		_hotspots_layer.remove_child(ch)
		ch.queue_free()
	for d in DEFECTS:
		if int(d["room"]) != current_room:
			continue
		var did: StringName = d["id"]
		var p: Vector2 = d["pos"]
		var btn := Button.new()
		btn.position = p - Vector2(48, 16)
		btn.size = Vector2(96, 32)
		btn.add_theme_font_size_override("font_size", 7)
		if repaired_ids.has(did):
			btn.text = "[NAPRAWIONE ✓]"
		elif found_ids.has(did):
			var cls := "" if not classified.has(did) else (" [PILNE]" if bool(classified[did]) else " [DROBNE]")
			btn.text = "Wykryto!" + cls
		else:
			btn.text = "? Sprawdź usterkę"
		btn.pressed.connect(func() -> void: inspect_defect(did))
		_hotspots_layer.add_child(btn)


func inspect_defect(did: StringName) -> bool:
	if finished: return false
	for d in DEFECTS:
		if d["id"] == did:
			if not found_ids.has(did):
				found_ids.append(did)
			active_defect_id = did
			_defect_lbl.text = "WYKRYTO: %s — %s (Zestawy naprawcze: %d)" % [d["name"], d["desc"], repair_kits_left]
			if AudioManager != null: AudioManager.play_click()
			_rebuild_hotspots()
			_canvas.queue_redraw()
			return true
	return false


func classify_active(is_urgent: bool) -> bool:
	if finished or active_defect_id == &"":
		return false
	classified[active_defect_id] = is_urgent
	_defect_lbl.text = "Oznaczono usterkę jako %s. (Zestawy naprawcze: %d)" % ["PILNĄ" if is_urgent else "DROBNĄ", repair_kits_left]
	if AudioManager != null: AudioManager.play_click()
	_rebuild_hotspots()
	return true


func repair_active() -> bool:
	if finished or active_defect_id == &"" or repair_kits_left <= 0 or repaired_ids.has(active_defect_id):
		return false
	repair_kits_left -= 1
	repaired_ids.append(active_defect_id)
	_defect_lbl.text = "Naprawiono na miejscu! Pozostałe zestawy: %d." % repair_kits_left
	if AudioManager != null: AudioManager.play_stamp()
	_rebuild_hotspots()
	_canvas.queue_redraw()
	return true


func submit_audit() -> void:
	if finished: return
	var correct_cls := 0
	var urgent_fixed := 0
	for d in DEFECTS:
		var did: StringName = d["id"]
		if classified.has(did) and bool(classified[did]) == bool(d["urgent"]):
			correct_cls += 1
		if bool(d["urgent"]) and repaired_ids.has(did):
			urgent_fixed += 1

	var score := found_ids.size() * 8 + correct_cls * 8 + urgent_fixed * 15
	var tier := OutcomeTier.FAIL
	if urgent_fixed == 3 and correct_cls >= 5:
		tier = OutcomeTier.PERFECT
	elif urgent_fixed >= 2 and found_ids.size() >= 4:
		tier = OutcomeTier.SUCCESS
	elif urgent_fixed >= 1 or found_ids.size() >= 3:
		tier = OutcomeTier.PARTIAL
	var skills: Array[String] = []
	if has_member(&"uncle"): skills.append("Wujek (+1 Zestaw naprawczy)")
	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"building_delta": 12, "trust_delta": 14, "set_flag": &"inspection_passed", "npc_affinity": {&"krawczyk": 16}}
			msg = "Wzorowy protokół kontroli! Wykryto %d/6 usterek, naprawiono wszystkie 3 PILNE. Inspektor Krawczyk wpisuje ocenę celującą!" % found_ids.size()
		OutcomeTier.SUCCESS:
			eff = {"building_delta": 7, "trust_delta": 8, "set_flag": &"inspection_passed", "npc_affinity": {&"krawczyk": 8}}
			msg = "Kontrola zdana! Wykryto %d/6 usterek i zabezpieczono kluczowe instalacje (%d/3 pilnych)." % [found_ids.size(), urgent_fixed]
		OutcomeTier.PARTIAL:
			eff = {"building_delta": 2, "trust_delta": 1, "set_flag": &"inspection_conditional"}
			msg = "Protokół warunkowy (%d/3 pilnych naprawiono) — administracja daje tydzień na poprawki." % urgent_fixed
		_:
			eff = {"building_delta": -8, "trust_delta": -8, "suspicion_delta": 10.0, "npc_affinity": {&"krawczyk": -10}}
			msg = "Kontrola negatywna! Zbyt wiele przeoczonych pilnych usterek (%d/3) — grozi kara spółdzielni!" % urgent_fixed
	complete_minigame(tier, score, msg, eff, {}, skills)


func _process(delta: float) -> void:
	if not finished:
		elapsed_time += delta


func _draw_room() -> void:
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("202224"))
	_canvas.draw_rect(Rect2(16, 10, 608, 22), Color("161819"))
	_canvas.draw_rect(Rect2(16, 10, 608, 22), Palette.UI_BORDER_LIGHT, false, 1.0)
	PixelArt.draw_text(_canvas, 24.0, 24.0, "KONTROLA ADMINISTRACJI · %s · Wykryto: %d/6 · Zestawy: %d" % [
		ROOMS[current_room].to_upper(), found_ids.size(), repair_kits_left
	], 8, Palette.AMBER_LAMP)

	# Wizualne wnętrze aktualnego pomieszczenia (Klatka / Piwnica / Kotłownia)
	var box := Rect2(24, 70, 592, 162)
	var bg_col := Color("3b3d3a") if current_room == 0 else (Color("2d2926") if current_room == 1 else Color("2b2f34"))
	_canvas.draw_rect(box, bg_col)
	_canvas.draw_rect(box, Palette.UI_BORDER_LIGHT, false, 1.5)

	if current_room == 0:
		# Klatka schodowa: schody, poręcz, lampa na suficie
		for s in range(6):
			_canvas.draw_rect(Rect2(60 + s * 36, 198 - s * 14, 40, 14), Color("585a57"))
		_canvas.draw_line(Vector2(64, 174), Vector2(280, 104), Color("8c7d5c"), 3.0)
		_canvas.draw_circle(Vector2(442, 82), 8.0, Color("66645a"))
	elif current_room == 1:
		# Piwnica: rury i tablica ogłoszeń
		_canvas.draw_rect(Rect2(26, 98, 588, 12), Color("5a6468"))
		_canvas.draw_rect(Rect2(400, 146, 112, 56), Color("5b432e"))
	else:
		# Kotłownia: kocioł, rury, manometry
		_canvas.draw_rect(Rect2(130, 104, 190, 116), Color("464c50"))
		_canvas.draw_circle(Vector2(468, 134), 22.0, Color("202426"))
		_canvas.draw_arc(Vector2(468, 134), 22.0, 0.0, TAU, 20, Palette.AMBER_LAMP, 1.5)
