class_name WigryInvestigationMinigame
extends MinigameBase
## ETAP 2 v0.8 – PRZYGODÓWKA 2D „ZAGINIONY ROWER WIGRY 3”.
## • Rzeczywista eksploracja osiedla Dzieciakiem z trzepaka (WASD/Strzałki + kliknięcie celu po chodnikach AStar2D!).
## • ZERO teleportowania po kliknięciu lokacji i ZERO automatycznego dorzucania brakujących kart (brak EXTRA_CLUES!).
## • 4 lokacje (Podwórko i trzepak, Kiosk Ruchu, Piwnica Bloku nr 14, Garaże osiedlowe), 10 obiektów do zbadania
##   w trybie lupy [E] (w tym fałszywe wskazówki!), rozmowy z Panem Stefanem i dziećmi, Notatnik Dzieciaka
##   oraz końcowa Tablica dowodowa z czerwonymi nitkami oparta wyłącznie o realnie zebrane dowody!

const INTERACT_RADIUS := 64.0
const WALK_SPEED := 115.0

## 10 interaktywnych punktów w 4 lokacjach na rzeczywistych chodnikach mapy 2048×1138:
const WORLD_HOTSPOTS := [
	# 1. PODWÓRKO I TRZEPAK
	{
		"id": &"bell", "zone": "Podwórko i trzepak", "pos": Vector2(1042, 524), "label": "Błyszczący przedmiot pod trzepakiem",
		"clue_title": "Urwany dzwonek rowerowy pod trzepakiem", "col": 0, "is_red_herring": false,
		"inspect": "Pod stalowym trzepakiem leży niklowany dzwonek od składaka Wigry 3 — wyrwany przy gwałtownym szarpnięciu, obok świeże krople smaru.",
		"question": "",
	},
	{
		"id": &"kids_witness", "zone": "Podwórko i trzepak", "pos": Vector2(978, 560), "label": "Dzieci przy piaskownicy",
		"clue_title": "Dzieci: „O 18:00 dwóch z Bloku 16 ciągnęło rower!”", "col": 1, "is_red_herring": false,
		"inspect": "Chłopcy grający w kapsle podnoszą głowy.",
		"question": "Zapytaj dzieci: „Widzieliście, kto zabrał rower Pani Halinki?” → „Tak! O 18:00 odpadł dzwonek przy trzepaku, a dwóch z szesnastki pchało go bramą na południe!”",
	},
	{
		"id": &"false_cap", "zone": "Podwórko i trzepak", "pos": Vector2(1098, 558), "label": "Kapsel w trawie",
		"clue_title": "Zardzewiały kapsel od oranżady", "col": 0, "is_red_herring": true,
		"inspect": "Zwykły pogięty kapsel po oranżadzie z zeszłego tygodnia. Nie widać na nim śladów smaru ani związku z rowerem.",
		"question": "",
	},
	# 2. KIOSK RUCHU
	{
		"id": &"stefan_witness", "zone": "Kiosk Ruchu", "pos": Vector2(656, 756), "label": "Pan Stefan przy Kiosku Ruchu",
		"clue_title": "Pan Stefan: „Prowadzili błękitny składak pod Garaże!”", "col": 1, "is_red_herring": false,
		"inspect": "Pan Stefan składa gazetę „Express” i mruży oczy.",
		"question": "Zapytaj Pana Stefana: „Którędy poszli z tym rowerem?” → „Widziałem ich stąd! Przeszli pasami pod Garaże osiedlowe i szeptali coś o przewożeniu skrzynek!”",
	},
	{
		"id": &"false_paper", "zone": "Kiosk Ruchu", "pos": Vector2(616, 742), "label": "Gazeta na półce kiosku",
		"clue_title": "Wczorajszy numer „Expressu”", "col": 1, "is_red_herring": true,
		"inspect": "Wczorajsza gazeta z krzyżówką rozwiązaną do połowy. Nic o zaginionych rowerach na osiedlu.",
		"question": "",
	},
	# 3. PIWNICA BLOKU NR 14
	{
		"id": &"paint", "zone": "Piwnica Bloku nr 14", "pos": Vector2(898, 838), "label": "Futryna drzwi do piwnicy Bloku 14",
		"clue_title": "Ślad błękitnego lakieru na futrynie piwnicy", "col": 0, "is_red_herring": false,
		"inspect": "Drzwi do piwnicy są uchylone, a na stalowej futrynie wyraźnie odcisnął się świeży, błękitny lakier — dokładnie taki jak rama Wigry 3!",
		"question": "",
	},
	{
		"id": &"false_frania", "zone": "Piwnica Bloku nr 14", "pos": Vector2(842, 818), "label": "Karton obok wejścia do piwnicy",
		"clue_title": "Stara śruba od pralki Frania", "col": 0, "is_red_herring": true,
		"inspect": "W otwartym kartonie leży stara śruba od pralki Frania i kawałek sznurka. Wygląda na stare graty sąsiada.",
		"question": "",
	},
	# 4. GARAŻE OSIEDLOWE
	{
		"id": &"box4", "zone": "Garaże osiedlowe", "pos": Vector2(1096, 916), "label": "Zamknięty boks garażowy nr 4",
		"clue_title": "Boks nr 4: ślady opon i błękitna rama przez szparę!", "col": 1, "is_red_herring": false,
		"inspect": "Na wilgotnym betonie przed boksem nr 4 widać świeże ślady wąskiej opony rowerowej. Przez szparę pod bramą błyszczy błękitny błotnik Wigry 3!",
		"question": "",
	},
	{
		"id": &"rival_note", "zone": "Garaże osiedlowe", "pos": Vector2(1176, 938), "label": "Zmięta kartka obok garażu",
		"clue_title": "Kartka Bloku 16: „Wigry na przewóz skrzynek”", "col": 0, "is_red_herring": false,
		"inspect": "Obok progu garażu leży zmięta karteczka z pieczątką Komitetu Bloku nr 16: „Pożyczyć błękitny składak spod 14-tki na transport skrzynek, potem oddać!”.",
		"question": "",
	},
	{
		"id": &"false_can", "zone": "Garaże osiedlowe", "pos": Vector2(1248, 956), "label": "Kanister przy murku garaży",
		"clue_title": "Pusty kanister po benzynie", "col": 1, "is_red_herring": true,
		"inspect": "Stary kanister Pana Zdzisława pachnący etyliną. Z rowerem Wigry 3 nie ma żadnego związku.",
		"question": "",
	},
]

const CORRECT_PAIRS := [
	[&"paint", &"box4"],
	[&"bell", &"kids_witness"],
	[&"rival_note", &"stefan_witness"],
]

var phase: int = 0 # 0=Eksploracja 2D, 1=Tablica dowodowa z czerwonymi nitkami
var kid_pos: Vector2 = Vector2(972, 558) # Start: Podwórko i trzepak!
var kid_facing: int = 1
var kid_walk_path: Array[Vector2] = []
var _nav_astar := AStar2D.new()
var _anim_t: float = 0.0
var _found_flash_t: float = 0.0
var _found_flash_text: String = ""

var examined_ids: Array[StringName] = []
var collected_clues: Array[Dictionary] = [] # Tylko to, co gracz sam zapisał do notatnika!
var rejected_ids: Array[StringName] = []
var active_inspect_hotspot: Dictionary = {}

# Stan Tablicy dowodowej
var selected_clue_id: StringName = &""
var linked_pairs: Array = []
var wrong_links: int = 0
var _card_rects: Dictionary = {}
var _status_msg: String = "WASD/Strzałki lub klik na chodniku poruszają Dzieciakiem. Podejdź do obiektu i wciśnij [E]!"

var _map_tex: Texture2D
var _kid_tex: Texture2D
var _world_view: Control
var _board_layer: Control
var _inspect_overlay: PanelContainer
var _inspect_title: Label
var _inspect_body: Label
var _inspect_save_btn: Button
var _inspect_reject_btn: Button
var _notebook_panel: PanelContainer
var _notebook_lbl: Label
var _hud_top_lbl: Label
var _hud_zone_lbl: Label
var _open_board_btn: Button
var _interact_btn: Button


func _ready() -> void:
	init_minigame(&"wigry_investigation", "Śledztwo 2D: Zaginiony rower Wigry 3")
	_map_tex = load("res://assets/backgrounds/ground/estate_clean_base.png") as Texture2D
	_kid_tex = load("res://assets/sprites/characters/kid.png") as Texture2D
	_build_nav_astar()
	_restore_saved_progress()
	_build_ui()
	build_tutorial_banner(self, "Poruszaj Dzieciakiem (WASD/Strzałki lub klik na chodniku). Podejdź do obiektów, wciśnij [E], odrzuć fałszywe tropy i zbierz dowody na tablicę!", 34.0)


func _build_nav_astar() -> void:
	_nav_astar.clear()
	for id in AmbientNPCSystem.NAV_NODES:
		_nav_astar.add_point(int(id), AmbientNPCSystem.NAV_NODES[id])
	for edge in AmbientNPCSystem.NAV_EDGES:
		_nav_astar.connect_points(int(edge[0]), int(edge[1]), true)


func _restore_saved_progress() -> void:
	if GameState != null and GameState.has_method("get_investigation_progress"):
		var prog: Dictionary = GameState.get_investigation_progress()
		if not prog.is_empty():
			for cid in prog.get("collected_ids", []):
				var hs := _find_hotspot(StringName(cid))
				if not hs.is_empty():
					_add_clue_from_hotspot(hs)
					if not examined_ids.has(hs["id"]):
						examined_ids.append(hs["id"])


func _save_progress() -> void:
	if GameState != null and GameState.has_method("save_investigation_progress"):
		var ids: Array[String] = []
		for c in collected_clues:
			ids.append(String(c["clue_id"]))
		GameState.save_investigation_progress({"collected_ids": ids, "examined_count": examined_ids.size()})


func _find_hotspot(hid: StringName) -> Dictionary:
	for hs in WORLD_HOTSPOTS:
		if hs["id"] == hid:
			return hs
	return {}


func _build_ui() -> void:
	# 1. Warstwa eksploracji 2D z myszą (_gui_input z lokalnymi współrzędnymi!)
	_world_view = Control.new()
	_world_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_world_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_world_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_world_view.draw.connect(_draw_exploration)
	_world_view.gui_input.connect(_on_world_gui_input)
	add_child(_world_view)

	# Górny pasek przygodówki
	var top := PanelContainer.new()
	top.position = Vector2(10, 6)
	top.size = Vector2(620, 24)
	top.add_theme_stylebox_override("panel", ThemeBuilder.make_metal_panel(Color("191c1de8")))
	add_child(top)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 8)
	top.add_child(th)

	_hud_top_lbl = Label.new()
	_hud_top_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_top_lbl.add_theme_font_size_override("font_size", 7)
	_hud_top_lbl.add_theme_color_override("font_color", Palette.AMBER_LAMP)
	th.add_child(_hud_top_lbl)

	_hud_zone_lbl = Label.new()
	_hud_zone_lbl.add_theme_font_size_override("font_size", 7)
	_hud_zone_lbl.add_theme_color_override("font_color", Palette.PATIENCE_HIGH)
	th.add_child(_hud_zone_lbl)

	# Dolny pasek akcji eksploracji
	var bot := PanelContainer.new()
	bot.position = Vector2(10, 322)
	bot.size = Vector2(620, 32)
	bot.add_theme_stylebox_override("panel", ThemeBuilder.make_metal_panel(Color("191c1df0")))
	add_child(bot)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 6)
	bot.add_child(bh)

	_interact_btn = Button.new()
	_interact_btn.add_theme_font_size_override("font_size", 7)
	_interact_btn.text = "Zbadaj najbliższy obiekt [E]"
	_interact_btn.pressed.connect(interact_nearest)
	bh.add_child(_interact_btn)

	var nb_btn := Button.new()
	nb_btn.add_theme_font_size_override("font_size", 7)
	nb_btn.text = "Notatnik [TAB]"
	nb_btn.pressed.connect(toggle_notebook)
	bh.add_child(nb_btn)

	_open_board_btn = Button.new()
	_open_board_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_open_board_btn.add_theme_font_size_override("font_size", 7)
	_open_board_btn.text = "TABLICA DOWODOWA (zbierz ≥2 tropy) →"
	_open_board_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	_open_board_btn.pressed.connect(open_evidence_board)
	bh.add_child(_open_board_btn)

	# Okno lupy / badania przedmiotu lub rozmowy ze świadkiem
	_inspect_overlay = PanelContainer.new()
	_inspect_overlay.visible = false
	_inspect_overlay.position = Vector2(90, 96)
	_inspect_overlay.size = Vector2(460, 168)
	_inspect_overlay.z_index = 25
	_inspect_overlay.add_theme_stylebox_override("panel", ThemeBuilder.make_paper_card())
	add_child(_inspect_overlay)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)
	_inspect_overlay.add_child(iv)

	_inspect_title = Label.new()
	_inspect_title.add_theme_font_size_override("font_size", 9)
	_inspect_title.add_theme_color_override("font_color", Palette.INK_TEXT)
	iv.add_child(_inspect_title)

	_inspect_body = Label.new()
	_inspect_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inspect_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_body.add_theme_font_size_override("font_size", 8)
	_inspect_body.add_theme_color_override("font_color", Palette.INK_TEXT)
	iv.add_child(_inspect_body)

	var ib := HBoxContainer.new()
	ib.add_theme_constant_override("separation", 6)
	iv.add_child(ib)
	_inspect_save_btn = Button.new()
	_inspect_save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspect_save_btn.add_theme_font_size_override("font_size", 7)
	_inspect_save_btn.text = "ZAPISZ DO NOTATNIKA JAKO TROP ✓"
	_inspect_save_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	_inspect_save_btn.pressed.connect(func() -> void: decide_active_clue(true))
	ib.add_child(_inspect_save_btn)

	_inspect_reject_btn = Button.new()
	_inspect_reject_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspect_reject_btn.add_theme_font_size_override("font_size", 7)
	_inspect_reject_btn.text = "ODRZUĆ (FAŁSZYWA WSKAZÓWKA) ✗"
	_inspect_reject_btn.pressed.connect(func() -> void: decide_active_clue(false))
	ib.add_child(_inspect_reject_btn)

	# Notatnik Dzieciaka (wysuwany z prawej)
	_notebook_panel = PanelContainer.new()
	_notebook_panel.visible = false
	_notebook_panel.position = Vector2(360, 40)
	_notebook_panel.size = Vector2(266, 272)
	_notebook_panel.z_index = 22
	_notebook_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_paper_card())
	add_child(_notebook_panel)
	var nv := VBoxContainer.new()
	_notebook_panel.add_child(nv)
	var nh := Label.new()
	nh.add_theme_font_size_override("font_size", 8)
	nh.add_theme_color_override("font_color", Palette.INK_TEXT)
	nh.text = "NOTATNIK DZIECIAKA (ZEBRANE TROPY):"
	nv.add_child(nh)
	_notebook_lbl = Label.new()
	_notebook_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notebook_lbl.add_theme_font_size_override("font_size", 7)
	_notebook_lbl.add_theme_color_override("font_color", Palette.INK_TEXT)
	nv.add_child(_notebook_lbl)

	# 2. Warstwa Tablicy dowodowej z czerwonymi nitkami (ukryta do przełączenia!)
	_board_layer = Control.new()
	_board_layer.visible = false
	_board_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board_layer.z_index = 18
	_board_layer.draw.connect(_draw_board)
	add_child(_board_layer)

	_refresh_hud()


func _camera_origin() -> Vector2:
	return Vector2(
		clampf(kid_pos.x - 320.0, 0.0, 2048.0 - 640.0),
		clampf(kid_pos.y - 180.0, 0.0, 1138.0 - 360.0)
	).round()


func _on_world_gui_input(event: InputEvent) -> void:
	if finished or phase != 0 or _inspect_overlay.visible:
		return
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var local_m := _world_view.get_local_mouse_position()
		var world_click := local_m + _camera_origin()
		# Jeśli kliknięto obiekt tuż obok Dzieciaka -> zbadaj go! Inaczej wyznacz trasę chodnikami AStar2D!
		var nearest := _find_hotspot_near(world_click, 38.0)
		if not nearest.is_empty() and kid_pos.distance_to(nearest["pos"]) <= INTERACT_RADIUS:
			open_inspect(nearest["id"])
			return
		set_walk_target(world_click)


func _segment_walkable(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(4, int(a.distance_to(b) / 14.0))
	for i in range(1, steps + 1):
		if not AmbientNPCSystem.is_point_walkable(a.lerp(b, float(i) / float(steps))):
			return false
	return true


func set_walk_target(world_target: Vector2) -> bool:
	var start_id := _nav_astar.get_closest_point(kid_pos)
	var goal_id := _nav_astar.get_closest_point(world_target)
	if start_id < 0 or goal_id < 0:
		return false
	var id_path := _nav_astar.get_id_path(start_id, goal_id)
	kid_walk_path.clear()
	for pid in id_path:
		kid_walk_path.append(AmbientNPCSystem.NAV_NODES[int(pid)])
	var last_node: Vector2 = AmbientNPCSystem.NAV_NODES[goal_id]
	if AmbientNPCSystem.is_point_walkable(world_target) and world_target.distance_to(last_node) <= 130.0 and _segment_walkable(last_node, world_target):
		kid_walk_path.append(world_target)
	return not kid_walk_path.is_empty()


func _unhandled_input(event: InputEvent) -> void:
	if finished: return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if phase == 0:
			if kc == KEY_E:
				interact_nearest()
				get_viewport().set_input_as_handled()
			elif kc == KEY_TAB:
				toggle_notebook()
				get_viewport().set_input_as_handled()
			elif kc == KEY_ESCAPE and _inspect_overlay.visible:
				_inspect_overlay.visible = false
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if finished: return
	elapsed_time += delta
	_anim_t += delta
	if _found_flash_t > 0.0:
		_found_flash_t = maxf(0.0, _found_flash_t - delta)
	if phase == 0 and not _inspect_overlay.visible:
		_update_kid_movement(delta)
		_refresh_hud()
		_world_view.queue_redraw()


func _update_kid_movement(delta: float) -> void:
	var inp := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): inp.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): inp.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): inp.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): inp.y += 1.0

	if inp != Vector2.ZERO:
		kid_walk_path.clear()
		var dir := inp.normalized()
		var cand := kid_pos + dir * WALK_SPEED * delta
		if AmbientNPCSystem.is_point_walkable(cand):
			kid_pos = cand
		elif AmbientNPCSystem.is_point_walkable(Vector2(cand.x, kid_pos.y)):
			kid_pos.x = cand.x
		elif AmbientNPCSystem.is_point_walkable(Vector2(kid_pos.x, cand.y)):
			kid_pos.y = cand.y
		if absf(dir.x) > 0.1:
			kid_facing = 1 if dir.x > 0.0 else -1
	elif not kid_walk_path.is_empty():
		var nxt := kid_walk_path[0]
		var diff := nxt - kid_pos
		var step_len := WALK_SPEED * delta
		if diff.length() <= maxf(5.0, step_len):
			kid_pos = nxt
			kid_walk_path.pop_front()
		else:
			var dir := diff.normalized()
			var cand := kid_pos + dir * step_len
			if AmbientNPCSystem.is_point_walkable(cand):
				kid_pos = cand
			else:
				kid_walk_path.clear()
			if absf(dir.x) > 0.1:
				kid_facing = 1 if dir.x > 0.0 else -1


func _find_hotspot_near(pt: Vector2, radius: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d := radius
	for hs in WORLD_HOTSPOTS:
		var d := pt.distance_to(hs["pos"])
		if d <= best_d:
			best_d = d
			best = hs
	return best


func interact_nearest() -> bool:
	if finished or phase != 0: return false
	var hs := _find_hotspot_near(kid_pos, INTERACT_RADIUS)
	if hs.is_empty():
		_status_msg = "Podejdź bliżej do podświetlonego obiektu lub świadka, zanim wciśniesz [E]!"
		return false
	return open_inspect(hs["id"])


func open_inspect(hotspot_id: StringName) -> bool:
	var hs := _find_hotspot(hotspot_id)
	if hs.is_empty():
		return false
	if kid_pos.distance_to(hs["pos"]) > INTERACT_RADIUS + 20.0:
		_status_msg = "Za daleko! Podejdź Dzieciakiem bliżej do „%s”." % hs["label"]
		return false
	active_inspect_hotspot = hs
	if not examined_ids.has(hotspot_id):
		examined_ids.append(hotspot_id)
	_inspect_title.text = "%s (%s)" % [hs["label"], hs["zone"]]
	var body := String(hs["inspect"])
	if String(hs["question"]) != "":
		body += "\n\n" + String(hs["question"])
	body += "\n\nCzy zapisać „%s” jako istotny trop w notatniku Dzieciaka?" % hs["clue_title"]
	_inspect_body.text = body
	_inspect_overlay.visible = true
	if AudioManager != null: AudioManager.play_click()
	return true


func decide_active_clue(keep_as_clue: bool) -> bool:
	if active_inspect_hotspot.is_empty():
		return false
	var hs := active_inspect_hotspot
	active_inspect_hotspot = {}
	_inspect_overlay.visible = false
	var hid: StringName = hs["id"]
	if keep_as_clue:
		_add_clue_from_hotspot(hs)
		_found_flash_text = "ZAPISANO TROP: " + String(hs["clue_title"])
		_found_flash_t = 2.6
		_status_msg = _found_flash_text
		if AudioManager != null: AudioManager.play_stamp()
	else:
		if not rejected_ids.has(hid):
			rejected_ids.append(hid)
		_status_msg = "Odrzucono jako nieistotną wskazówkę: %s" % hs["label"]
		if AudioManager != null: AudioManager.play_click()
	_save_progress()
	_refresh_hud()
	return true


func _add_clue_from_hotspot(hs: Dictionary) -> void:
	for c in collected_clues:
		if c["clue_id"] == hs["id"]:
			return
	collected_clues.append({
		"clue_id": hs["id"],
		"card": hs["clue_title"],
		"col": hs["col"],
		"is_red_herring": bool(hs["is_red_herring"]),
	})


func toggle_notebook() -> void:
	_notebook_panel.visible = not _notebook_panel.visible
	_refresh_hud()


func _current_zone_name() -> String:
	if kid_pos.y < 640.0 and kid_pos.x > 840.0: return "Podwórko i trzepak"
	if kid_pos.x < 760.0: return "Kiosk Ruchu"
	if kid_pos.y > 870.0 and kid_pos.x > 1030.0: return "Garaże osiedlowe"
	return "Piwnica / Blok nr 14"


func _refresh_hud() -> void:
	var near := _find_hotspot_near(kid_pos, INTERACT_RADIUS)
	_hud_top_lbl.text = "ŚLEDZTWO 2D: WIGRY 3 · Zbadano: %d/10 · Tropy w notatniku: %d" % [examined_ids.size(), collected_clues.size()]
	_hud_zone_lbl.text = _current_zone_name().to_upper()
	_interact_btn.disabled = near.is_empty()
	_interact_btn.text = ("[E] Zbadaj: %s" % near["label"]) if not near.is_empty() else "Podejdź do obiektu [E]"
	_open_board_btn.disabled = collected_clues.size() < 2
	_open_board_btn.text = "TABLICA DOWODOWA (%d tropów) →" % collected_clues.size() if collected_clues.size() >= 2 else "Zbierz ≥2 tropy, by otworzyć tablicę"

	if _notebook_panel.visible:
		if collected_clues.is_empty():
			_notebook_lbl.text = "Notatnik jest jeszcze pusty.\nOdwiedź Podwórko, Kiosk Ruchu, Piwnicę i Garaże!"
		else:
			var lines: PackedStringArray = []
			for c in collected_clues:
				lines.append("• " + String(c["card"]))
			_notebook_lbl.text = "\n".join(lines)


# --- ETAP 2B: TABLICA DOWODOWA Z CZERWONYMI NITKAMI (WYŁĄCZNIE ZEBRANE TROPY!) ---

func open_evidence_board() -> void:
	if finished or collected_clues.size() < 2:
		return
	phase = 1
	_inspect_overlay.visible = false
	_notebook_panel.visible = false
	_world_view.visible = false
	_board_layer.visible = true
	_status_msg = "TABLICA DOWODOWA: Połącz czerwoną nitką pasujące dowody (WYŁĄCZNIE z Twojego notatnika)!"
	_rebuild_board_ui()


func return_to_exploration() -> void:
	if finished: return
	phase = 0
	_board_layer.visible = false
	_world_view.visible = true
	_refresh_hud()


func _rebuild_board_ui() -> void:
	for ch in _board_layer.get_children():
		_board_layer.remove_child(ch)
		ch.queue_free()
	_card_rects.clear()

	var left_cards: Array[Dictionary] = []
	var right_cards: Array[Dictionary] = []
	for cl in collected_clues:
		if int(cl["col"]) == 0:
			left_cards.append(cl)
		else:
			right_cards.append(cl)

	for i in range(left_cards.size()):
		var cl: Dictionary = left_cards[i]
		var r := Rect2(24, 52 + i * 52, 232, 44)
		_card_rects[cl["clue_id"]] = r
		_spawn_clue_btn(cl, r)
	for i in range(right_cards.size()):
		var cl: Dictionary = right_cards[i]
		var r := Rect2(384, 52 + i * 52, 232, 44)
		_card_rects[cl["clue_id"]] = r
		_spawn_clue_btn(cl, r)

	var bar := HBoxContainer.new()
	bar.position = Vector2(24, 314)
	bar.size = Vector2(592, 34)
	bar.add_theme_constant_override("separation", 8)
	_board_layer.add_child(bar)

	var back_b := Button.new()
	back_b.add_theme_font_size_override("font_size", 7)
	back_b.text = "← Wróć szukać kolejnych tropów"
	back_b.pressed.connect(return_to_exploration)
	bar.add_child(back_b)

	var fin_b := Button.new()
	fin_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fin_b.add_theme_font_size_override("font_size", 8)
	fin_b.text = "WYDAJ WERDYKT ŚLEDZTWA (%d/3 par) →" % linked_pairs.size()
	fin_b.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	fin_b.pressed.connect(conclude_investigation)
	bar.add_child(fin_b)
	_board_layer.queue_redraw()


func _spawn_clue_btn(cl: Dictionary, r: Rect2) -> void:
	var cid: StringName = cl["clue_id"]
	var btn := Button.new()
	btn.position = r.position
	btn.size = r.size
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.add_theme_font_size_override("font_size", 7)
	var is_sel := (selected_clue_id == cid)
	btn.text = ("► " if is_sel else "• ") + String(cl["card"])
	if is_sel:
		btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Color("5e4a22"), Palette.AMBER_LAMP))
	btn.pressed.connect(func() -> void: click_clue(cid))
	_board_layer.add_child(btn)


func click_clue(cid: StringName) -> bool:
	if finished or phase != 1: return false
	if selected_clue_id == &"":
		selected_clue_id = cid
		_rebuild_board_ui()
		return true
	if selected_clue_id == cid:
		selected_clue_id = &""
		_rebuild_board_ui()
		return false
	var ok := link_pair(selected_clue_id, cid)
	selected_clue_id = &""
	_rebuild_board_ui()
	return ok


func link_pair(a: StringName, b: StringName) -> bool:
	var has_a := false
	var has_b := false
	for cl in collected_clues:
		if cl["clue_id"] == a: has_a = true
		if cl["clue_id"] == b: has_b = true
	if not has_a or not has_b:
		return false
	var is_correct := false
	for cp in CORRECT_PAIRS:
		if (cp[0] == a and cp[1] == b) or (cp[0] == b and cp[1] == a):
			is_correct = true
			break
	if is_correct:
		for lp in linked_pairs:
			if (lp[0] == a and lp[1] == b) or (lp[0] == b and lp[1] == a):
				return true
		linked_pairs.append([a, b])
		_status_msg = "BRAWO! Prawidłowe połączenie dowodów (%d/3)!" % linked_pairs.size()
		if AudioManager != null: AudioManager.play_stamp()
		_rebuild_board_ui()
		return true
	wrong_links += 1
	_status_msg = "Fałszywe połączenie! Te dwa tropy nie tworzą spójnej hipotezy."
	if AudioManager != null: AudioManager.play_click()
	return false


func conclude_investigation() -> void:
	if finished: return
	var matched := linked_pairs.size()
	var false_clues_kept := 0
	for cl in collected_clues:
		if bool(cl.get("is_red_herring", false)):
			false_clues_kept += 1
	var tier := OutcomeTier.FAIL
	if matched >= 3 and wrong_links == 0 and false_clues_kept == 0:
		tier = OutcomeTier.PERFECT
	elif matched >= 3:
		tier = OutcomeTier.SUCCESS
	elif matched >= 2:
		tier = OutcomeTier.PARTIAL
	var score := maxi(0, matched * 32 - wrong_links * 10 - false_clues_kept * 6 + examined_ids.size() * 2)
	var skills: Array[String] = ["Zwiad 2D Dzieciaka", "Analiza dowodów"]
	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"trust_delta": 14, "rival_delta": -8, "set_flag": &"wigry_found", "npc_affinity": {&"halinka": 16, &"stefan": 6}}
			msg = "Wzorowe śledztwo (3/3 dowody bez fałszywych tropów)! Składak Wigry 3 wraca z boksu nr 4 prosto do Pani Halinki!"
		OutcomeTier.SUCCESS:
			eff = {"trust_delta": 10, "rival_delta": -5, "set_flag": &"wigry_found", "npc_affinity": {&"halinka": 12}}
			msg = "Wszystkie 3 tropy połączone! Odzyskano rower Wigry 3 (+10 Zaufania, relacja Halinki w górę)."
		OutcomeTier.PARTIAL:
			eff = {"parts_delta": 2, "trust_delta": 3, "set_flag": &"wigry_parts_only", "npc_affinity": {&"halinka": 2}}
			msg = "Częściowy sukces (%d/3 par) — odnaleziono zapasowe części i ślad sprawców (+2 Części)." % matched
		_:
			eff = {"trust_delta": -5, "npc_affinity": {&"halinka": -8}}
			msg = "Niewystarczające dowody (%d/3 par, %d błędnych połączeń) — sprawa pozostaje otwarta, ale kampania toczy się dalej." % [matched, wrong_links]
	complete_minigame(tier, score, msg, eff, {}, skills)


func _draw_exploration() -> void:
	var cam := _camera_origin()
	if _map_tex != null:
		_world_view.draw_texture(_map_tex, -cam)

	# Podświetlenie ścieżki chodnika, jeśli Dzieciak idzie do klikniętego punktu
	if not kid_walk_path.is_empty():
		var pts := PackedVector2Array([kid_pos - cam])
		for wp in kid_walk_path:
			pts.append(wp - cam)
		_world_view.draw_polyline(pts, Color(0.55, 1.0, 0.72, 0.85), 2.0)

	# 10 obiektów śledztwa z podświetleniem i wskaźnikiem zasięgu [E]
	var pulse := 0.65 + 0.35 * sin(_anim_t * 5.0)
	var active_labels: Array = []
	for hs in WORLD_HOTSPOTS:
		var sp: Vector2 = (hs["pos"] as Vector2) - cam
		if sp.x < -40 or sp.x > 680 or sp.y < -40 or sp.y > 400:
			continue
		var hid: StringName = hs["id"]
		var is_saved := false
		for c in collected_clues:
			if c["clue_id"] == hid: is_saved = true
		var is_rej := rejected_ids.has(hid)
		var in_range := kid_pos.distance_to(hs["pos"]) <= INTERACT_RADIUS
		var col := Palette.PATIENCE_HIGH if is_saved else (Color("7d7d7a") if is_rej else (Color("ffe066") if in_range else Palette.AMBER_LAMP))
		_world_view.draw_circle(sp, 11.0 if in_range else 8.0, Color(col, 0.28 * pulse))
		_world_view.draw_arc(sp, 11.0 if in_range else 8.0, 0.0, TAU, 20, col, 2.0 if in_range else 1.4)
		var mark := "✓" if is_saved else ("✗" if is_rej else ("E" if in_range else "?"))
		PixelArt.draw_text_centered(_world_view, sp.x, sp.y + 3.0, mark, 8, Palette.CREAM)
		if in_range:
			active_labels.append([sp, String(hs["label"])])

	# Dzieciak z trzepaka (animowany sprite 1984 + cień!)
	var kp := (kid_pos - cam).round()
	_world_view.draw_circle(kp + Vector2(0, 2), 9.0, Color(0, 0, 0, 0.35))
	if _kid_tex != null:
		var fw := float(_kid_tex.get_width()) / 3.0
		var fh := float(_kid_tex.get_height())
		var moving := not kid_walk_path.is_empty() or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_D)
		var frame := (1 + int(_anim_t * 7.0) % 2) if moving else 0
		var src := Rect2(frame * fw, 0.0, fw, fh)
		_world_view.draw_set_transform(kp, 0.0, Vector2(float(kid_facing), 1.0))
		_world_view.draw_texture_rect_region(_kid_tex, Rect2(-14.0, -34.0, 28.0, 38.0), src)
		_world_view.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Etykiety obiektów w zasięgu rysowane NAD Dzieciakiem (zero przesłaniania czapką!)
	for al in active_labels:
		var sp: Vector2 = al[0]
		var lbl: String = al[1]
		var bw := float(lbl.length()) * 4.5 + 14.0
		_world_view.draw_rect(Rect2(sp.x - bw * 0.5, sp.y - 46.0, bw, 14.0), Color("16181ae8"))
		_world_view.draw_rect(Rect2(sp.x - bw * 0.5, sp.y - 46.0, bw, 14.0), Palette.AMBER_LAMP, false, 1.0)
		PixelArt.draw_text_centered(_world_view, sp.x, sp.y - 36.0, lbl, 6, Palette.CREAM)

	# Kompas wskazujący 4 strefy śledztwa, gdy gracz jest poza nimi
	var zone_hints := [
		["Podwórko", Vector2(1042, 524)],
		["Kiosk Ruchu", Vector2(656, 756)],
		["Piwnica 14", Vector2(898, 838)],
		["Garaże", Vector2(1136, 926)],
	]
	for zh in zone_hints:
		var wp: Vector2 = zh[1]
		var sp := wp - cam
		if sp.x < 16 or sp.x > 624 or sp.y < 36 or sp.y > 316:
			var edge := Vector2(clampf(sp.x, 38.0, 602.0), clampf(sp.y, 48.0, 306.0))
			_world_view.draw_rect(Rect2(edge.x - 32, edge.y - 7, 64, 13), Color("1b1e20d8"))
			_world_view.draw_rect(Rect2(edge.x - 32, edge.y - 7, 64, 13), Palette.AMBER_LAMP, false, 1.0)
			PixelArt.draw_text_centered(_world_view, edge.x, edge.y + 3, "→ " + String(zh[0]), 6, Palette.AMBER_LAMP)

	if _found_flash_t > 0.0:
		_world_view.draw_rect(Rect2(120, 286, 400, 24), Color("28472ae8"))
		_world_view.draw_rect(Rect2(120, 286, 400, 24), Palette.PATIENCE_HIGH, false, 1.5)
		PixelArt.draw_text_centered(_world_view, 320.0, 301.0, _found_flash_text, 7, Palette.CREAM)


func _draw_board() -> void:
	_board_layer.draw_rect(Rect2(0, 0, 640, 360), Color("261f19"))
	_board_layer.draw_rect(Rect2(14, 38, 612, 266), Color("5b432e"))
	_board_layer.draw_rect(Rect2(14, 38, 612, 266), Color("362619"), false, 3.0)
	_board_layer.draw_rect(Rect2(14, 8, 612, 24), Color("181a1b"))
	PixelArt.draw_text(_board_layer, 24.0, 23.0, "TABLICA DOWODOWA DZIECIAKA · POŁĄCZ ZEBRANE TROPY CZERWONĄ NITKĄ (%d/3)" % linked_pairs.size(), 8, Palette.AMBER_LAMP)

	for lp in linked_pairs:
		if _card_rects.has(lp[0]) and _card_rects.has(lp[1]):
			var ra: Rect2 = _card_rects[lp[0]]
			var rb: Rect2 = _card_rects[lp[1]]
			var pa := Vector2(ra.position.x + ra.size.x, ra.position.y + ra.size.y * 0.5)
			var pb := Vector2(rb.position.x, rb.position.y + rb.size.y * 0.5)
			_board_layer.draw_line(pa, pb, Color("d9322c"), 2.5)
			_board_layer.draw_circle(pa, 4.0, Color("f04d43"))
			_board_layer.draw_circle(pb, 4.0, Color("f04d43"))

	PixelArt.draw_text_centered(_board_layer, 320.0, 294.0, _status_msg, 7, Palette.CREAM)
