class_name WigryInvestigationMinigame
extends MinigameBase
## ETAPY 7–8 (v0.9) – ŚLEDZTWO 2D „ZAGINIONY WIGRY 3” (poprawione kolizje stóp, debug [F3], wieloznaczne tropy!).
## • Kolizje wielopunktowe (środek + 4 narożniki KID_FOOT_HALF) na zweryfikowanych korytarzach chodników
##   i placach podwórkowych z twardym wykluczeniem 14 poligonów budynków BLOCKED_ZONES — ZERO niewidzialnych
##   blokad i ZERO przenikania przez ściany!
## • Tryb debugowania [F3]: rysuje dostępne korytarze, czerwone poligony kolizji, graf AStar2D, wybraną trasę
##   oraz rzeczywisty prostokąt kolizji stóp Dzieciaka.
## • System jakości dowodów (źródło, godzina, wiarygodność high/medium/low, sprzeczności) zamiast banalnych
##   fałszywych tropów + rozbudowana Tablica z łączeniem par, odrzucaniem sprzeczności i wyborem hipotezy!

const INTERACT_RADIUS := 64.0
const WALK_SPEED := 118.0
const KID_FOOT_HALF := Vector2(7.0, 5.0)
const WALK_CORRIDOR_RADIUS := 34.0

## Węzły grafu chodników dostępne w strefie śledztwa (Podwórko -> Brama -> Piwnica 14 -> Kiosk -> Zebra 2 -> Garaże!)
const INVESTIGATION_NODES := [2, 3, 15, 4, 5, 12, 13, 14, 16, 36, 18, 17, 19, 20]

## 8 niejednoznacznych, logicznych wskazówek z źródłem, czasem, miejscem i ukrytą wiarygodnością (9.1–9.2):
const WORLD_HOTSPOTS := [
	# 1. PODWÓRKO I TRZEPAK
	{
		"id": &"bell", "zone": "Podwórko i trzepak", "pos": Vector2(1042, 524),
		"label": "Ślady i dzwonek pod trzepakiem",
		"clue_title": "Urwany dzwonek Wigry 3 i krople świeżego smaru (~18:00)",
		"source": "Oględziny pod trzepakiem", "time_hint": "ok. 18:00",
		"credibility": &"high", "contradicts": &"", "col": 0,
		"inspect": "Pod trzepakiem leży niklowany dzwonek od składaka i krople świeżego smaru. Rower musiał zostać szarpnięty stąd po południu.",
		"question": "",
	},
	{
		"id": &"kids_witness", "zone": "Podwórko i trzepak", "pos": Vector2(972, 558),
		"label": "Dzieci przy piaskownicy",
		"clue_title": "Dzieci (~18:00): dwóch chłopców pchało rower na południe",
		"source": "Chłopcy z podwórka", "time_hint": "ok. 18:00",
		"credibility": &"medium", "contradicts": &"", "col": 1,
		"inspect": "Chłopcy grający w kapsle pamiętają zamieszanie przy trzepaku tuż przed wieczorynką.",
		"question": "Zapytaj dzieci: „Kto go zabrał?” → „Dwóch starszych chłopaków pchało składak bramą w stronę ulicy. Ale nie jesteśmy pewni, czy to z Bloku 16, czy spod szkoły — mieli kaptury.”",
	},
	{
		"id": &"neighbor_alibi", "zone": "Podwórko i trzepak", "pos": Vector2(1134, 560),
		"label": "Sąsiad przy ławce w bramie",
		"clue_title": "Sąsiad z 2. piętra: „Widziałem rower jeszcze o 19:30!”",
		"source": "Zeznanie sąsiada (okno kuchni)", "time_hint": "rzekomo 19:30",
		"credibility": &"low", "contradicts": &"bell", "col": 0,
		"inspect": "Starszy lokator opiera się o ławkę przy bramie i chętnie dzieli się swoją wersją.",
		"question": "Dopytaj o szczegóły → „Na pewno stał jeszcze o 19:30! Chociaż... patrzyłem z kuchni bez okularów, a ciemno już było — może to był wózek dziecięcy?”",
	},
	# 2. KIOSK RUCHU
	{
		"id": &"stefan_witness", "zone": "Kiosk Ruchu", "pos": Vector2(656, 754),
		"label": "Pan Stefan przy Kiosku Ruchu",
		"clue_title": "Pan Stefan: błękitny rower prowadzony pod Garaże (godz.?)",
		"source": "Pan Stefan – Kiosk Ruchu", "time_hint": "17:45–18:30 (niepewne)",
		"credibility": &"medium", "contradicts": &"", "col": 1,
		"inspect": "Pan Stefan układa paczki gazet w okienku kiosku.",
		"question": "Zapytaj Pana Stefana → „Widziałem błękitny składak prowadzony pasami w stronę Garaży! Ale godziny dokładnie nie podam — wydawałem wtedy popołudniówkę.”",
	},
	{
		"id": &"wrong_bike_rumor", "zone": "Kiosk Ruchu", "pos": Vector2(732, 760),
		"label": "Plotki przy okienku kiosku",
		"clue_title": "Plotka: „Wczoraj wywieźli rowery ciężarówką za miasto”",
		"source": "Zasłyszana rozmowa w kolejce", "time_hint": "wczoraj wieczorem",
		"credibility": &"low", "contradicts": &"stefan_witness", "col": 1,
		"inspect": "Dwóch przechodniów opowiada sensacyjną historię o tajemniczej ciężarówce.",
		"question": "Podpytaj źródło → „Szwagier mówił, że wczoraj wieczorem wywieźli rowery aż pod miasto! Nie, sam nie widziałem — tak ludzie mówią.”",
	},
	# 3. PIWNICA BLOKU NR 14
	{
		"id": &"paint_gate", "zone": "Piwnica Bloku nr 14", "pos": Vector2(898, 838),
		"label": "Futryna i bramka przy Bloku nr 14",
		"clue_title": "Błękitny lakier na futrynie (obok malowano też bramkę)",
		"source": "Oględziny wejścia do piwnicy", "time_hint": "dziś / wczoraj",
		"credibility": &"medium", "contradicts": &"", "col": 1,
		"inspect": "Na krawędzi futryny przy przejściu widać otarcie błękitnej farby. Kolor pasuje do Wigry 3, lecz obok stoi świeżo podmalowana metalowa barierka podobnego koloru — trzeba porównać z innymi tropami!",
		"question": "",
	},
	# 4. GARAŻE OSIEDLOWE
	{
		"id": &"tire_tracks", "zone": "Garaże osiedlowe", "pos": Vector2(1096, 916),
		"label": "Ślady opon przed boksem nr 4",
		"clue_title": "Świeże ślady wąskiej opony prowadzą do boksu nr 4",
		"source": "Oględziny betonu przy garażach", "time_hint": "po 18:00 (wilgotny beton)",
		"credibility": &"high", "contradicts": &"", "col": 0,
		"inspect": "Na wilgotnym betonie przed boksami odcisnęła się cienka opona składaka. Ślad urywa się pod bramą boksu nr 4, choć nie wskazuje sam w sobie nazwiska sprawcy.",
		"question": "",
	},
	{
		"id": &"unsigned_note", "zone": "Garaże osiedlowe", "pos": Vector2(1176, 938),
		"label": "Niepodpisana kartka obok garażu",
		"clue_title": "Kartka bez podpisu: „Składak na przewóz skrzynek, oddać”",
		"source": "Znalezisko przy progu boksu", "time_hint": "dzisiejszy wieczór",
		"credibility": &"high", "contradicts": &"", "col": 0,
		"inspect": "Zmięta karteczka wyrwana z zeszytu bez podpisu i bez pieczątki: „Pożyczyć błękitny składak spod 14-tki na przewóz skrzynek z zaplecza, oddać jak wrócimy!”.",
		"question": "",
	},
]

const CORRECT_PAIRS := [
	[&"bell", &"kids_witness"],
	[&"tire_tracks", &"stefan_witness"],
	[&"unsigned_note", &"paint_gate"],
]

const HYPOTHESES := [
	{
		"id": &"borrowed_for_crates",
		"title": "A. Rower schowano w boksie nr 4 po „pożyczeniu” go na przewóz skrzynek (zamiar zwrotu).",
		"quality": 2, # Prawidłowa, pełna dedukcja!
	},
	{
		"id": &"random_theft_box4",
		"title": "B. Rower znajduje się w boksie nr 4, lecz to zwykła kradzież bez związku ze skrzynkami.",
		"quality": 1, # Częściowo trafna!
	},
	{
		"id": &"taken_out_of_town",
		"title": "C. Rower wywieziono wczoraj ciężarówką za miasto albo wciąż stał pod blokiem o 19:30.",
		"quality": 0, # Błędna (oparta na sprzecznych plotkach!)
	},
]

var phase: int = 0 # 0=Eksploracja 2D, 1=Tablica dedukcji
var debug_mode: bool = false
var kid_pos: Vector2 = Vector2(972, 558)
var kid_facing: int = 1
var kid_walk_path: Array[Vector2] = []
var _nav_astar := AStar2D.new()
var _nav_segments: Array = [] # [[Vector2, Vector2], ...]
var _anim_t: float = 0.0
var _found_flash_t: float = 0.0
var _found_flash_text: String = ""

var examined_ids: Array[StringName] = []
var collected_clues: Array[Dictionary] = []
var rejected_ids: Array[StringName] = []
var active_inspect_hotspot: Dictionary = {}

# Stan Tablicy dedukcji
var selected_clue_id: StringName = &""
var linked_pairs: Array = []
var wrong_links: int = 0
var dismissed_on_board: Array[StringName] = []
var selected_hypothesis: int = 0
var _card_rects: Dictionary = {}
var _status_msg: String = "WASD/Strzałki lub klik na chodniku poruszają Dzieciakiem. [E] bada, [F3] pokazuje debug kolizji!"

var _map_tex: Texture2D
var _kid_tex: Texture2D
var _world_view: Control
var _board_layer: Control
var _inspect_overlay: PanelContainer
var _inspect_title: Label
var _inspect_meta: Label
var _inspect_body: Label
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
	build_tutorial_banner(self, "Eksploruj 4 miejsca (WASD / klik na chodniku, [E] badaj). Uważaj: świadkowie bywają niepewni, a niektóre tropy są sprzeczne — sam oceń wiarygodność i hipotezę!", 34.0)


func _build_nav_astar() -> void:
	_nav_astar.clear()
	_nav_segments.clear()
	for id in AmbientNPCSystem.NAV_NODES:
		_nav_astar.add_point(int(id), AmbientNPCSystem.NAV_NODES[id])
	for edge in AmbientNPCSystem.NAV_EDGES:
		var a := int(edge[0])
		var b := int(edge[1])
		_nav_astar.connect_points(a, b, true)
		_nav_segments.append([AmbientNPCSystem.NAV_NODES[a], AmbientNPCSystem.NAV_NODES[b]])


## 8.1 – Precyzyjna kontrola kolizji stóp Dzieciaka (5 punktów) + powierzchnia chodników (zero niewidzialnych ścian i przenikania!).
func is_kid_footprint_walkable(pt: Vector2) -> bool:
	if pt.x < 24.0 or pt.x > 2024.0 or pt.y < 24.0 or pt.y > 1114.0:
		return false
	# 1. Wszystkie 5 punktów obwiedni stóp MUSZĄ być poza 14 bryłami budynków BLOCKED_ZONES!
	var offsets := [
		Vector2.ZERO,
		Vector2(-KID_FOOT_HALF.x, -KID_FOOT_HALF.y),
		Vector2(KID_FOOT_HALF.x, -KID_FOOT_HALF.y),
		Vector2(-KID_FOOT_HALF.x, KID_FOOT_HALF.y),
		Vector2(KID_FOOT_HALF.x, KID_FOOT_HALF.y),
	]
	for off in offsets:
		if AmbientNPCSystem.is_point_in_blocked_zone(pt + off):
			return false
	# 2. Środek stóp musi znajdować się na dostępnym korytarzu chodnika lub w obrębie Centralnego Podwórka!
	if _is_in_courtyard_plaza(pt):
		return true
	var min_d := 9999.0
	for seg in _nav_segments:
		var closest := Geometry2D.get_closest_point_to_segment(pt, seg[0], seg[1])
		var d := pt.distance_to(closest)
		if d < min_d:
			min_d = d
			if min_d <= WALK_CORRIDOR_RADIUS:
				return true
	return false


static func _is_in_courtyard_plaza(pt: Vector2) -> bool:
	# Otwarty plac Centralnego Podwórka (otoczony blokami, ale bez trawników za murami!)
	return pt.x >= 910.0 and pt.x <= 1180.0 and pt.y >= 460.0 and pt.y <= 592.0


func _segment_footprint_walkable(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(4, int(a.distance_to(b) / 10.0))
	for i in range(1, steps + 1):
		if not is_kid_footprint_walkable(a.lerp(b, float(i) / float(steps))):
			return false
	return true


## 8.2 – Weryfikacja całego podgrafu chodników dla pełnego rozmiaru stóp Dzieciaka (do testów Etapu 9!).
func verify_investigation_graph() -> Dictionary:
	var bad_nodes := 0
	var bad_edges := 0
	for nid in INVESTIGATION_NODES:
		var p: Vector2 = AmbientNPCSystem.NAV_NODES[nid]
		if not is_kid_footprint_walkable(p):
			bad_nodes += 1
	for edge in AmbientNPCSystem.NAV_EDGES:
		var a := int(edge[0])
		var b := int(edge[1])
		if INVESTIGATION_NODES.has(a) and INVESTIGATION_NODES.has(b):
			if not _segment_footprint_walkable(AmbientNPCSystem.NAV_NODES[a], AmbientNPCSystem.NAV_NODES[b]):
				bad_edges += 1
	var bad_hotspots := 0
	for hs in WORLD_HOTSPOTS:
		if not is_kid_footprint_walkable(hs["pos"]):
			bad_hotspots += 1
	return {
		"ok": bad_nodes == 0 and bad_edges == 0 and bad_hotspots == 0,
		"bad_nodes": bad_nodes,
		"bad_edges": bad_edges,
		"bad_hotspots": bad_hotspots,
		"hotspots_checked": WORLD_HOTSPOTS.size(),
	}


## Bezpieczna korekcja klikniętego punktu do najbliższego dostępnego chodnika (NIE przeskakuje przez ściany!).
func find_reachable_walk_target(world_click: Vector2) -> Vector2:
	if is_kid_footprint_walkable(world_click):
		return world_click
	var best_pt := Vector2(-1, -1)
	var best_d := 74.0 # Maksymalna korekcja kliknięcia obok chodnika — daleki dach jest odrzucany!
	for seg in _nav_segments:
		var c := Geometry2D.get_closest_point_to_segment(world_click, seg[0], seg[1])
		var d := world_click.distance_to(c)
		if d < best_d and is_kid_footprint_walkable(c):
			best_d = d
			best_pt = c
	return best_pt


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
	_world_view = Control.new()
	_world_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_world_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_world_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_world_view.draw.connect(_draw_exploration)
	_world_view.gui_input.connect(_on_world_gui_input)
	add_child(_world_view)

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

	var bot := PanelContainer.new()
	bot.position = Vector2(10, 322)
	bot.size = Vector2(620, 32)
	bot.add_theme_stylebox_override("panel", ThemeBuilder.make_metal_panel(Color("191c1df0")))
	add_child(bot)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 5)
	bot.add_child(bh)

	_interact_btn = Button.new()
	_interact_btn.add_theme_font_size_override("font_size", 7)
	_interact_btn.text = "Zbadaj [E]"
	_interact_btn.pressed.connect(interact_nearest)
	bh.add_child(_interact_btn)

	var nb_btn := Button.new()
	nb_btn.add_theme_font_size_override("font_size", 7)
	nb_btn.text = "Notatnik [TAB]"
	nb_btn.pressed.connect(toggle_notebook)
	bh.add_child(nb_btn)

	var dbg_btn := Button.new()
	dbg_btn.add_theme_font_size_override("font_size", 7)
	dbg_btn.text = "Debug [F3]"
	dbg_btn.pressed.connect(func() -> void:
		debug_mode = not debug_mode
		_world_view.queue_redraw()
	)
	bh.add_child(dbg_btn)

	_open_board_btn = Button.new()
	_open_board_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_open_board_btn.add_theme_font_size_override("font_size", 7)
	_open_board_btn.text = "TABLICA DEDUKCJI (zbierz ≥2 tropy) →"
	_open_board_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	_open_board_btn.pressed.connect(open_evidence_board)
	bh.add_child(_open_board_btn)

	# Okno badania tropu z źródłem i godziną (bez zdradzania wiarygodności!)
	_inspect_overlay = PanelContainer.new()
	_inspect_overlay.visible = false
	_inspect_overlay.position = Vector2(76, 86)
	_inspect_overlay.size = Vector2(488, 186)
	_inspect_overlay.z_index = 25
	_inspect_overlay.add_theme_stylebox_override("panel", ThemeBuilder.make_paper_card())
	add_child(_inspect_overlay)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 5)
	_inspect_overlay.add_child(iv)

	_inspect_title = Label.new()
	_inspect_title.add_theme_font_size_override("font_size", 9)
	_inspect_title.add_theme_color_override("font_color", Palette.INK_TEXT)
	iv.add_child(_inspect_title)

	_inspect_meta = Label.new()
	_inspect_meta.add_theme_font_size_override("font_size", 7)
	_inspect_meta.add_theme_color_override("font_color", Color("6b4322"))
	iv.add_child(_inspect_meta)

	_inspect_body = Label.new()
	_inspect_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inspect_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_body.add_theme_font_size_override("font_size", 8)
	_inspect_body.add_theme_color_override("font_color", Palette.INK_TEXT)
	iv.add_child(_inspect_body)

	var ib := HBoxContainer.new()
	ib.add_theme_constant_override("separation", 6)
	iv.add_child(ib)
	var save_b := Button.new()
	save_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_b.add_theme_font_size_override("font_size", 7)
	save_b.text = "ZAPISZ DO NOTATNIKA ✓"
	save_b.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Palette.OLIVE_DARK, Palette.PATIENCE_HIGH))
	save_b.pressed.connect(func() -> void: decide_active_clue(true))
	ib.add_child(save_b)

	var rej_b := Button.new()
	rej_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rej_b.add_theme_font_size_override("font_size", 7)
	rej_b.text = "ODRZUĆ JAKO MAŁO WIARYGODNE ✗"
	rej_b.pressed.connect(func() -> void: decide_active_clue(false))
	ib.add_child(rej_b)

	# Notatnik Dzieciaka
	_notebook_panel = PanelContainer.new()
	_notebook_panel.visible = false
	_notebook_panel.position = Vector2(348, 38)
	_notebook_panel.size = Vector2(278, 276)
	_notebook_panel.z_index = 22
	_notebook_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_paper_card())
	add_child(_notebook_panel)
	var nv := VBoxContainer.new()
	_notebook_panel.add_child(nv)
	var nh := Label.new()
	nh.add_theme_font_size_override("font_size", 8)
	nh.add_theme_color_override("font_color", Palette.INK_TEXT)
	nh.text = "NOTATNIK DZIECIAKA (PORÓWNAJ GODZINY!):"
	nv.add_child(nh)
	_notebook_lbl = Label.new()
	_notebook_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notebook_lbl.add_theme_font_size_override("font_size", 7)
	_notebook_lbl.add_theme_color_override("font_color", Palette.INK_TEXT)
	nv.add_child(_notebook_lbl)

	# Tablica dedukcji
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
		var nearest := _find_hotspot_near(world_click, 38.0)
		if not nearest.is_empty() and kid_pos.distance_to(nearest["pos"]) <= INTERACT_RADIUS:
			open_inspect(nearest["id"])
			return
		var reachable := find_reachable_walk_target(world_click)
		if reachable.x < 0.0:
			_status_msg = "Niedostępne miejsce (budynek lub zamknięty teren) — kliknij chodnik!"
			_world_view.queue_redraw()
			return
		set_walk_target(reachable)


func set_walk_target(world_target: Vector2) -> bool:
	var target := find_reachable_walk_target(world_target)
	if target.x < 0.0:
		return false
	# Jeśli prosty odcinek jest wolny na całej stopie, idź od razu bez zbędnego kluczenia!
	if kid_pos.distance_to(target) <= 135.0 and _segment_footprint_walkable(kid_pos, target):
		kid_walk_path = [target]
		return true
	var start_id := _nav_astar.get_closest_point(kid_pos)
	var goal_id := _nav_astar.get_closest_point(target)
	if start_id < 0 or goal_id < 0:
		return false
	var id_path := _nav_astar.get_id_path(start_id, goal_id)
	kid_walk_path.clear()
	for pid in id_path:
		kid_walk_path.append(AmbientNPCSystem.NAV_NODES[int(pid)])
	var last_node: Vector2 = AmbientNPCSystem.NAV_NODES[goal_id]
	if target.distance_to(last_node) <= 135.0 and _segment_footprint_walkable(last_node, target):
		kid_walk_path.append(target)
	return not kid_walk_path.is_empty()


func _unhandled_input(event: InputEvent) -> void:
	if finished:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if phase == 0:
			if kc == KEY_E:
				interact_nearest()
				get_viewport().set_input_as_handled()
			elif kc == KEY_TAB:
				toggle_notebook()
				get_viewport().set_input_as_handled()
			elif kc == KEY_F3:
				debug_mode = not debug_mode
				_world_view.queue_redraw()
				get_viewport().set_input_as_handled()
			elif kc == KEY_ESCAPE and _inspect_overlay.visible:
				_inspect_overlay.visible = false
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if finished:
		return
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
		if is_kid_footprint_walkable(cand):
			kid_pos = cand
		elif is_kid_footprint_walkable(Vector2(cand.x, kid_pos.y)):
			kid_pos.x = cand.x
		elif is_kid_footprint_walkable(Vector2(kid_pos.x, cand.y)):
			kid_pos.y = cand.y
		if absf(dir.x) > 0.1:
			kid_facing = 1 if dir.x > 0.0 else -1
	elif not kid_walk_path.is_empty():
		var nxt := kid_walk_path[0]
		var diff := nxt - kid_pos
		var step_len := WALK_SPEED * delta
		if diff.length() <= maxf(5.0, step_len):
			if is_kid_footprint_walkable(nxt):
				kid_pos = nxt
			kid_walk_path.pop_front()
		else:
			var dir := diff.normalized()
			var cand := kid_pos + dir * step_len
			if is_kid_footprint_walkable(cand):
				kid_pos = cand
			elif is_kid_footprint_walkable(Vector2(cand.x, kid_pos.y)):
				kid_pos.x = cand.x
			elif is_kid_footprint_walkable(Vector2(kid_pos.x, cand.y)):
				kid_pos.y = cand.y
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
	if finished or phase != 0:
		return false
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
	_inspect_meta.text = "Źródło: %s  ·  Czas zdarzenia: %s" % [String(hs["source"]), String(hs["time_hint"])]
	var body := String(hs["inspect"])
	if String(hs["question"]) != "":
		body += "\n\n" + String(hs["question"])
	body += "\n\nOceń wiarygodność tej informacji — czy wpisać ją do notatnika Dzieciaka?"
	_inspect_body.text = body
	_inspect_overlay.visible = true
	if AudioManager != null:
		AudioManager.play_click()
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
		_found_flash_text = "ZAPISANO W NOTATNIKU: " + String(hs["clue_title"])
		_found_flash_t = 2.6
		_status_msg = _found_flash_text
		if AudioManager != null:
			AudioManager.play_stamp()
	else:
		if not rejected_ids.has(hid):
			rejected_ids.append(hid)
		_status_msg = "Odrzucono jako mało wiarygodne: %s" % hs["label"]
		if AudioManager != null:
			AudioManager.play_click()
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
		"source": hs["source"],
		"time_hint": hs["time_hint"],
		"credibility": hs["credibility"],
		"contradicts": hs["contradicts"],
		"col": hs["col"],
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
	_hud_top_lbl.text = "ŚLEDZTWO 2D: WIGRY 3 · Zbadano: %d/%d · W notatniku: %d" % [examined_ids.size(), WORLD_HOTSPOTS.size(), collected_clues.size()]
	_hud_zone_lbl.text = _current_zone_name().to_upper()
	_interact_btn.disabled = near.is_empty()
	var near_lbl := String(near["label"]) if not near.is_empty() else ""
	if near_lbl.length() > 18:
		near_lbl = near_lbl.left(17).strip_edges() + "…"
	_interact_btn.text = ("[E] Zbadaj: %s" % near_lbl) if not near.is_empty() else "Podejdź [E]"
	_open_board_btn.disabled = collected_clues.size() < 2
	_open_board_btn.text = "TABLICA DEDUKCJI (%d tropów) →" % collected_clues.size() if collected_clues.size() >= 2 else "Zbierz ≥2 tropy na tablicę"

	if _notebook_panel.visible:
		if collected_clues.is_empty():
			_notebook_lbl.text = "Notatnik jest pusty.\nOdwiedź Podwórko, Kiosk Ruchu, Piwnicę 14 i Garaże!"
		else:
			var lines: PackedStringArray = []
			for c in collected_clues:
				lines.append("• [%s] %s (%s)" % [String(c["time_hint"]), String(c["card"]), String(c["source"])])
			_notebook_lbl.text = "\n\n".join(lines)


# --- ETAP 8B: ROZBUDOWANA TABLICA DEDUKCJI (pary + sprzeczności + hipotezy!) ---

func open_evidence_board() -> void:
	if finished or collected_clues.size() < 2:
		return
	phase = 1
	if is_instance_valid(_tutorial_box):
		_tutorial_box.visible = false
	_inspect_overlay.visible = false
	_notebook_panel.visible = false
	_world_view.visible = false
	_board_layer.visible = true
	_status_msg = "Połącz spójne tropy nitką, odrzuć sprzeczne relacje i wybierz końcową hipotezę!"
	_rebuild_board_ui()


func return_to_exploration() -> void:
	if finished:
		return
	phase = 0
	_board_layer.visible = false
	_world_view.visible = true
	_refresh_hud()


func toggle_debug_mode() -> void:
	debug_mode = not debug_mode
	if _world_view != null:
		_world_view.queue_redraw()


func dismiss_contradiction(clue_id: StringName) -> bool:
	selected_clue_id = clue_id
	return dismiss_selected_clue_on_board()


func dismiss_selected_clue_on_board() -> bool:
	if selected_clue_id == &"":
		return false
	if not dismissed_on_board.has(selected_clue_id):
		dismissed_on_board.append(selected_clue_id)
	_status_msg = "Oznaczono trop jako sprzeczny / odrzucony z końcowej hipotezy!"
	selected_clue_id = &""
	_rebuild_board_ui()
	return true


func select_hypothesis(idx: int) -> void:
	selected_hypothesis = clampi(idx, 0, HYPOTHESES.size() - 1)
	_rebuild_board_ui()


func _rebuild_board_ui() -> void:
	for ch in _board_layer.get_children():
		_board_layer.remove_child(ch)
		ch.queue_free()
	_card_rects.clear()

	var left_cards: Array[Dictionary] = []
	var right_cards: Array[Dictionary] = []
	for cl in collected_clues:
		if dismissed_on_board.has(cl["clue_id"]):
			continue
		if int(cl["col"]) == 0:
			left_cards.append(cl)
		else:
			right_cards.append(cl)

	for i in range(left_cards.size()):
		var cl: Dictionary = left_cards[i]
		var r := Rect2(20, 44 + i * 44, 240, 38)
		_card_rects[cl["clue_id"]] = r
		_spawn_clue_btn(cl, r)
	for i in range(right_cards.size()):
		var cl: Dictionary = right_cards[i]
		var r := Rect2(380, 44 + i * 44, 240, 38)
		_card_rects[cl["clue_id"]] = r
		_spawn_clue_btn(cl, r)

	# Panel wyboru 1 z 3 hipotez śledztwa u dołu tablicy!
	var hyp_box := VBoxContainer.new()
	hyp_box.position = Vector2(20, 224)
	hyp_box.size = Vector2(600, 82)
	hyp_box.add_theme_constant_override("separation", 2)
	_board_layer.add_child(hyp_box)

	var hh := Label.new()
	hh.add_theme_font_size_override("font_size", 7)
	hh.add_theme_color_override("font_color", Palette.AMBER_LAMP)
	hh.text = "WYBIERZ KOŃCOWĄ HIPOTEZĘ NA PODSTAWIE POWYŻSZYCH DOWODÓW:"
	hyp_box.add_child(hh)

	for hi in range(HYPOTHESES.size()):
		var hb := Button.new()
		hb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		hb.add_theme_font_size_override("font_size", 6)
		hb.text = ("%s %s" % ["[●]" if selected_hypothesis == hi else "[ ]", String(HYPOTHESES[hi]["title"])])
		if selected_hypothesis == hi:
			hb.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Color("304a2d"), Palette.AMBER_LAMP))
		var h_idx := hi
		hb.pressed.connect(func() -> void: select_hypothesis(h_idx))
		hyp_box.add_child(hb)

	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 314)
	bar.size = Vector2(600, 34)
	bar.add_theme_constant_override("separation", 6)
	_board_layer.add_child(bar)

	var back_b := Button.new()
	back_b.add_theme_font_size_override("font_size", 7)
	back_b.text = "← Wróć szukać"
	back_b.pressed.connect(return_to_exploration)
	bar.add_child(back_b)

	var dism_b := Button.new()
	dism_b.add_theme_font_size_override("font_size", 7)
	dism_b.disabled = (selected_clue_id == &"")
	dism_b.text = "Odrzuć zaznaczony (sprzeczny)"
	dism_b.pressed.connect(dismiss_selected_clue_on_board)
	bar.add_child(dism_b)

	var fin_b := Button.new()
	fin_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fin_b.add_theme_font_size_override("font_size", 8)
	fin_b.text = "WYDAJ WERDYKT (%d/3 par + hipoteza) →" % linked_pairs.size()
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
	btn.add_theme_font_size_override("font_size", 6)
	var is_sel := (selected_clue_id == cid)
	btn.text = ("%s%s" % ["► " if is_sel else "• ", String(cl["card"])])
	if is_sel:
		btn.add_theme_stylebox_override("normal", ThemeBuilder.make_stamp_button(Color("5e4a22"), Palette.AMBER_LAMP))
	btn.pressed.connect(func() -> void: click_clue(cid))
	_board_layer.add_child(btn)


func click_clue(cid: StringName) -> bool:
	if finished or phase != 1:
		return false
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
		if dismissed_on_board.has(cl["clue_id"]):
			continue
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
		_status_msg = "SPÓJNE POWIĄZANIE! Połączono parę dowodów (%d/3)!" % linked_pairs.size()
		if AudioManager != null:
			AudioManager.play_stamp()
		_rebuild_board_ui()
		return true
	wrong_links += 1
	_status_msg = "Sprzeczne albo niepowiązane tropy! Sprawdź źródła i godziny zdarzeń."
	if AudioManager != null:
		AudioManager.play_error()
	return false


func conclude_investigation() -> void:
	if finished:
		return
	var matched := linked_pairs.size()
	var low_cred_kept := 0
	for cl in collected_clues:
		if not dismissed_on_board.has(cl["clue_id"]) and cl.get("credibility", &"medium") == &"low":
			low_cred_kept += 1
	var hyp_q: int = int(HYPOTHESES[selected_hypothesis]["quality"])

	var tier := OutcomeTier.FAIL
	if matched >= 3 and hyp_q == 2 and wrong_links == 0 and low_cred_kept == 0:
		tier = OutcomeTier.PERFECT
	elif matched >= 2 and hyp_q >= 1:
		tier = OutcomeTier.SUCCESS if (matched >= 3 and hyp_q == 2) else OutcomeTier.PARTIAL
	elif matched >= 2:
		tier = OutcomeTier.PARTIAL

	var score := maxi(0, matched * 26 + hyp_q * 12 - wrong_links * 8 - low_cred_kept * 8 + examined_ids.size() * 2)
	var skills: Array[String] = ["Zwiad 2D Dzieciaka", "Analiza wiarygodności"]
	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"trust_delta": 12, "rival_delta": -7, "set_flag": &"wigry_found", "npc_affinity": {&"halinka": 14, &"stefan": 6}}
			msg = "Wzorowa dedukcja (3/3 spójne pary, odrzucone plotki, trafna hipoteza)! Składak Wigry 3 wraca z boksu nr 4 prosto do Pani Halinki!"
		OutcomeTier.SUCCESS:
			eff = {"trust_delta": 9, "rival_delta": -4, "set_flag": &"wigry_found", "npc_affinity": {&"halinka": 10}}
			msg = "Sprawa rozwiązana! Mimo drobnych niejasności odzyskano rower Wigry 3 (+9 Zaufania, relacja Halinki w górę)."
		OutcomeTier.PARTIAL:
			eff = {"parts_delta": 1, "trust_delta": 3, "set_flag": &"wigry_parts_only", "npc_affinity": {&"halinka": 2}}
			msg = "Częściowy sukces (%d/3 par) — ustalono kierunek i boks nr 4, ale część okoliczności pozostała niejasna (+3 Zaufania)." % matched
		_:
			eff = {"trust_delta": -5, "npc_affinity": {&"halinka": -7}}
			msg = "Niespójna hipoteza (%d/3 par, zachowano %d wątpliwe relacje) — rower nie został dziś odzyskany, lecz kampania trwa dalej." % [matched, low_cred_kept]
	complete_minigame(tier, score, msg, eff, {}, skills)


func _draw_exploration() -> void:
	var cam := _camera_origin()
	if _map_tex != null:
		_world_view.draw_texture(_map_tex, -cam)

	# 9.1 / 9.4 – TRYB DEBUGOWANIA [F3]: 4 warstwy modelu nawigacji (WALKABLE, CROSSWALK, INTERIOR_ACCESS, BLOCKED) + graf + stopa!
	if debug_mode:
		for edge in AmbientNPCSystem.NAV_EDGES:
			var a := int(edge[0])
			var b := int(edge[1])
			var pa: Vector2 = AmbientNPCSystem.NAV_NODES[a] - cam
			var pb: Vector2 = AmbientNPCSystem.NAV_NODES[b] - cam
			var is_cw := AmbientNPCSystem.CROSSWALK_NODES.has(a) or AmbientNPCSystem.CROSSWALK_NODES.has(b)
			var cor_col := Color(0.75, 0.35, 0.95, 0.36) if is_cw else Color(0.25, 0.85, 0.40, 0.34)
			_world_view.draw_line(pa, pb, cor_col, WALK_CORRIDOR_RADIUS * 1.4)
			_world_view.draw_line(pa, pb, Color(0.95, 0.50, 1.0, 0.92) if is_cw else Color(0.35, 0.72, 1.0, 0.85), 1.5)
		# Warstwa INTERIOR_ACCESS (wejścia do klatek i piwnicy)
		for door_p in [Vector2(1042, 524), Vector2(898, 838), Vector2(656, 754), Vector2(1096, 916)]:
			var dp: Vector2 = (door_p as Vector2) - cam
			if dp.x >= -20 and dp.x <= 660 and dp.y >= -20 and dp.y <= 380:
				_world_view.draw_rect(Rect2(dp - Vector2(12, 8), Vector2(24, 16)), Color(0.95, 0.75, 0.25, 0.30))
				_world_view.draw_rect(Rect2(dp - Vector2(12, 8), Vector2(24, 16)), Color(1.0, 0.82, 0.32, 0.90), false, 1.2)
		for z in AmbientNPCSystem.BLOCKED_ZONES:
			var pts := PackedVector2Array()
			for p: Vector2 in z["poly"]:
				pts.append(p - cam)
			_world_view.draw_colored_polygon(pts, Color(0.95, 0.22, 0.22, 0.34))
			pts.append(pts[0])
			_world_view.draw_polyline(pts, Color(1.0, 0.35, 0.35, 0.90), 1.5)
		for nid in AmbientNPCSystem.NAV_NODES:
			var sp: Vector2 = AmbientNPCSystem.NAV_NODES[nid] - cam
			if sp.x >= -10 and sp.x <= 650 and sp.y >= -10 and sp.y <= 370:
				_world_view.draw_circle(sp, 3.0, Color("e078ff") if AmbientNPCSystem.CROSSWALK_NODES.has(int(nid)) else Color("57c4ff"))
		PixelArt.draw_text(_world_view, 14.0, 44.0, "DEBUG [F3]: ZIELONY=WALKABLE · FIOLET=CROSSWALK · ZŁOTY=INTERIOR_ACCESS · CZERWONY=BLOCKED", 6, Color("fff3c4"))

	if not kid_walk_path.is_empty():
		var pts := PackedVector2Array([kid_pos - cam])
		for wp in kid_walk_path:
			pts.append(wp - cam)
		_world_view.draw_polyline(pts, Color(0.95, 0.92, 0.35, 0.92) if debug_mode else Color(0.55, 1.0, 0.72, 0.85), 2.5)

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

	var kp := (kid_pos - cam).round()
	_world_view.draw_circle(kp + Vector2(0, 2), 9.0, Color(0, 0, 0, 0.35))
	if debug_mode:
		_world_view.draw_rect(Rect2(kp - KID_FOOT_HALF, KID_FOOT_HALF * 2.0), Color(0.2, 0.95, 0.95, 0.45))
		_world_view.draw_rect(Rect2(kp - KID_FOOT_HALF, KID_FOOT_HALF * 2.0), Color("4ff5f5"), false, 1.5)
	if _kid_tex != null:
		var fw := float(_kid_tex.get_width()) / 3.0
		var fh := float(_kid_tex.get_height())
		var moving := not kid_walk_path.is_empty() or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_D)
		var frame := (1 + int(_anim_t * 7.0) % 2) if moving else 0
		var src := Rect2(frame * fw, 0.0, fw, fh)
		_world_view.draw_set_transform(kp, 0.0, Vector2(float(kid_facing), 1.0))
		_world_view.draw_texture_rect_region(_kid_tex, Rect2(-14.0, -34.0, 28.0, 38.0), src)
		_world_view.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for al in active_labels:
		var sp: Vector2 = al[0]
		var lbl: String = al[1]
		var bw := float(lbl.length()) * 4.5 + 14.0
		_world_view.draw_rect(Rect2(sp.x - bw * 0.5, sp.y - 46.0, bw, 14.0), Color("16181ae8"))
		_world_view.draw_rect(Rect2(sp.x - bw * 0.5, sp.y - 46.0, bw, 14.0), Palette.AMBER_LAMP, false, 1.0)
		PixelArt.draw_text_centered(_world_view, sp.x, sp.y - 36.0, lbl, 6, Palette.CREAM)

	var zone_hints := [
		["Podwórko", Vector2(1042, 524)],
		["Kiosk Ruchu", Vector2(656, 754)],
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
		_world_view.draw_rect(Rect2(100, 286, 440, 24), Color("28472ae8"))
		_world_view.draw_rect(Rect2(100, 286, 440, 24), Palette.PATIENCE_HIGH, false, 1.5)
		PixelArt.draw_text_centered(_world_view, 320.0, 301.0, _found_flash_text, 7, Palette.CREAM)


func _draw_board() -> void:
	_board_layer.draw_rect(Rect2(0, 0, 640, 360), Color("261f19"))
	_board_layer.draw_rect(Rect2(14, 38, 612, 180), Color("5b432e"))
	_board_layer.draw_rect(Rect2(14, 38, 612, 180), Color("362619"), false, 3.0)
	_board_layer.draw_rect(Rect2(14, 8, 612, 24), Color("181a1b"))
	PixelArt.draw_text(_board_layer, 22.0, 23.0, "TABLICA DEDUKCJI · POŁĄCZ SPÓJNE TROPY (%d/3) I ODRZUĆ SPRZECZNE RELACJE" % linked_pairs.size(), 7, Palette.AMBER_LAMP)

	for lp in linked_pairs:
		if _card_rects.has(lp[0]) and _card_rects.has(lp[1]):
			var ra: Rect2 = _card_rects[lp[0]]
			var rb: Rect2 = _card_rects[lp[1]]
			var pa := Vector2(ra.position.x + ra.size.x, ra.position.y + ra.size.y * 0.5)
			var pb := Vector2(rb.position.x, rb.position.y + rb.size.y * 0.5)
			_board_layer.draw_line(pa, pb, Color("d9322c"), 2.5)
			_board_layer.draw_circle(pa, 4.0, Color("f04d43"))
			_board_layer.draw_circle(pb, 4.0, Color("f04d43"))

	PixelArt.draw_text_centered(_board_layer, 320.0, 212.0, _status_msg, 7, Palette.CREAM)
