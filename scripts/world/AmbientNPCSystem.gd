class_name AmbientNPCSystem
extends Node2D
## Rozbudowany system ruchu pieszych v0.4 (1280 x 720, graf AStar2D z 36 węzłami chodników).
## - 13 unikalnych mieszkańców z historycznymi sylwetkami 1984 (m.in. Listonosz Marek,
##   Pani Halinka, Pan Mietek, Zdzisław, Dozorca Kazimierz, Pan Stefan, Kierowca autobusu,
##   dzieci, robotnicy, sprzedawczyni).
## - Dwa przejścia dla pieszych typu zebra, przepuszczanie pojazdów, parasole w deszczu,
##   wsiadanie/wysiadanie z autobusu i wspólny Y-sort.

const NAV_NODES := {
	# Strefa północno-zachodnia (Kotłownia, Blok 18, Administracja, Poczta)
	0: Vector2(418, 146),   # Węzeł cieplny – kotłownia
	1: Vector2(465, 178),   # alejka kotłownia -> Blok 14
	2: Vector2(215, 295),   # Blok mieszkalny nr 18
	3: Vector2(315, 360),   # Administracja spółdzielni mieszkaniowej
	4: Vector2(145, 405),   # Poczta osiedlowa
	5: Vector2(180, 588),   # Przychodnia rejonowa
	6: Vector2(275, 540),   # Punkt skupu butelek
	# Strefa centralna (Blok 14, Piwnica, Suszarnia, Podwórko, Plac zabaw)
	7: Vector2(538, 272),   # Blok mieszkalny nr 14 / Piwnica Komitetu
	8: Vector2(615, 232),   # Suszarnia osiedlowa
	9: Vector2(675, 224),   # Podwórko i trzepak
	10: Vector2(755, 212),  # Plac zabaw
	11: Vector2(930, 165),  # Boisko osiedlowe
	# Strefa handlowa (Sklepy, Kiosk, Piekarnia, Bar mleczny, Apteka)
	12: Vector2(785, 336),  # Sklep spożywczy
	13: Vector2(845, 326),  # Sklep mięsny
	14: Vector2(990, 260),  # Piekarnia
	15: Vector2(1090, 218), # Bar mleczny "Społem"
	16: Vector2(1150, 365), # Apteka osiedlowa
	# Skwer centralny, Kiosk, Przystanek, Garaże, Warsztat
	17: Vector2(614, 412),  # Kiosk Ruchu + ławka
	18: Vector2(582, 444),  # Przystanek autobusowy (wiata)
	19: Vector2(612, 434),  # słupek przystankowy (wsiadanie do autobusu!)
	20: Vector2(445, 488),  # Garaże osiedlowe
	21: Vector2(342, 506),  # Warsztat naprawczy Pana Mietka
	# Dwa przejścia dla pieszych przez główną aleję (ZEBRA 1 i ZEBRA 2!)
	22: Vector2(465, 515),  # góra Zebry 1 (przy Garażach/Przystanku)
	23: Vector2(495, 548),  # środek Zebry 1 (przejście przez jezdnię!)
	24: Vector2(525, 578),  # dół Zebry 1
	25: Vector2(662, 422),  # góra Zebry 2 (przy Kiosku/Skrzyżowaniu)
	26: Vector2(688, 452),  # środek Zebry 2 (przejście przez jezdnię!)
	27: Vector2(716, 484),  # dół Zebry 2
	# Strona południowo-wschodnia (Blok 16, Blok 20, Targowisko)
	28: Vector2(768, 622),  # Blok mieszkalny nr 16 – konkurencyjny Komitet
	29: Vector2(870, 560),  # alejka między Blokiem 16 i Blokiem 20
	30: Vector2(1018, 512), # Blok mieszkalny nr 20
	31: Vector2(1152, 602), # Targowisko na obrzeżach
	# Łączniki chodnikowe
	32: Vector2(565, 315),  # łącznik Blok 14 -> Kiosk
	33: Vector2(655, 345),  # łącznik Podwórko -> Sklep spożywczy
	34: Vector2(420, 395),  # łącznik Administracja -> Garaże
	35: Vector2(1080, 415), # chodnik między Apteką a Blokiem 20
}

const CROSSWALK_NODES := [23, 26]

const NAV_EDGES := [
	[0, 1], [1, 7], [7, 8], [8, 9], [9, 10], [10, 11],
	[7, 32], [32, 33], [33, 12], [12, 13], [13, 14], [14, 15],
	[10, 33], [9, 33], [32, 17], [33, 17],
	[17, 19], [19, 18], [18, 22], [17, 25], [19, 25],
	[22, 20], [20, 21], [21, 6], [6, 5],
	[20, 34], [34, 3], [3, 2], [3, 4], [4, 21],
	[22, 23], [23, 24], [24, 28],
	[25, 26], [26, 27], [27, 28], [27, 29],
	[28, 29], [29, 30], [30, 31], [30, 35], [35, 16], [16, 15],
]

const ROLE_CHATTER := {
	"retiree": ["Idzie zima...", "Kaloryfery chłodne", "Pół dnia w kolejce", "Dzień dobry!"],
	"halinka": ["Widział ktoś Wigry?", "U nas w 14-tce spokój", "Dziękuję Komitetowi!"],
	"worker": ["Czekam na Jelcza", "Po drugiej zmianie...", "Oby nie padało"],
	"janitor": ["Porządek na klatce!", "Zamiatam liście", "Kontrola się zbliża"],
	"janitor_snow": ["Ale nasypało!", "Odśnieżam przejście", "Ślisko pod blokiem!"],
	"kid": ["Gramy na boisku!", "Kto ma kapsle?", "Chodź na trzepak!"],
	"shopkeeper": ["Dostawa z rana!", "Proszę stać równo", "Chleb z piekarni!"],
	"elder_kiosk": ["Jest Express?", "Słyszała pani?", "Podobno idzie mróz"],
	"mechanic": ["Maluch znowu nie pali", "Klucz płaski 13...", "Zajrzyj do warsztatu"],
	"zdzislaw": ["Mam uszczelkę w boksie", "Nie zastawiać bramy!", "Porządek w garażu"],
	"postman": ["Polecony do 14-tki!", "Rachunek ze spółdzielni", "Poczta przyszła!"],
	"bus_driver": ["Zaraz odjazd!", "Proszę się odsunąć", "Linia 114 na pętlę"],
	"inspector": ["Sprawdzę stan budynku", "Gdzie protokół windy?", "Zima tuż-tuż..."],
}

const RESIDENT_ROSTER := [
	{"id": "stefan", "role": "retiree", "sprite": "npc_stefan", "speed": 13.5, "home": 7, "active_periods": [0, 1, 2]},
	{"id": "halinka", "role": "halinka", "sprite": "npc_halinka", "speed": 16.5, "home": 7, "active_periods": [0, 1, 2, 3]},
	{"id": "worker_1", "role": "worker", "sprite": "npc_worker", "speed": 19.5, "home": 2, "active_periods": [0, 1, 2, 3]},
	{"id": "kazimierz", "role": "janitor", "sprite": "npc_kazimierz", "speed": 14.5, "home": 7, "active_periods": [0, 1, 2]},
	{"id": "kid_1", "role": "kid", "sprite": "npc_kid_a", "speed": 23.0, "home": 7, "active_periods": [1, 2]},
	{"id": "kid_2", "role": "kid", "sprite": "npc_kid_b", "speed": 22.0, "home": 28, "active_periods": [1, 2]},
	{"id": "shop_1", "role": "shopkeeper", "sprite": "npc_shopkeeper", "speed": 15.5, "home": 30, "active_periods": [0, 1, 2]},
	{"id": "kiosk_elder", "role": "elder_kiosk", "sprite": "npc_babcia_kiosk", "speed": 12.5, "home": 7, "active_periods": [0, 1, 2]},
	{"id": "mietek", "role": "mechanic", "sprite": "npc_mechanic", "speed": 16.0, "home": 21, "active_periods": [0, 1, 2, 3]},
	{"id": "zdzislaw", "role": "zdzislaw", "sprite": "npc_zdzislaw", "speed": 15.5, "home": 20, "active_periods": [1, 2, 3]},
	{"id": "marek_post", "role": "postman", "sprite": "npc_postman", "speed": 21.0, "home": 4, "active_periods": [0, 1, 2]},
	{"id": "driver_1", "role": "bus_driver", "sprite": "npc_bus_driver", "speed": 17.0, "home": 18, "active_periods": [0, 1, 2]},
	{"id": "krawczyk", "role": "inspector", "sprite": "npc_inspector", "speed": 15.0, "home": 3, "active_periods": [1, 2]},
]

var astar := AStar2D.new()
var _textures: Dictionary = {}
var _umbrella_tex: Texture2D = null
var _npcs: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _anim_t := 0.0

var traffic_ref: TrafficSystem = null
var current_period: int = 1
var current_weather: int = 0
var activity_scale := 1.0
var delivery_active := false
var debug_paths := false


func _ready() -> void:
	y_sort_enabled = true
	_rng.randomize()
	_build_nav_graph()
	_load_textures()
	_spawn_residents()


func _build_nav_graph() -> void:
	astar.clear()
	for id in NAV_NODES:
		astar.add_point(int(id), NAV_NODES[id])
	for edge in NAV_EDGES:
		astar.connect_points(int(edge[0]), int(edge[1]), true)


func _load_textures() -> void:
	var names := [
		"npc_retiree", "npc_woman_bag", "npc_worker", "npc_janitor",
		"npc_kid_a", "npc_kid_b", "npc_babcia_kiosk", "npc_shopkeeper",
		"npc_postman", "npc_bus_driver", "npc_mechanic", "npc_halinka",
		"npc_zdzislaw", "npc_inspector", "npc_kazimierz", "npc_stefan",
	]
	for n in names:
		var path := "res://assets/sprites/characters/%s.png" % n
		if ResourceLoader.exists(path):
			_textures[n] = load(path) as Texture2D
	var umb_path := "res://assets/sprites/props/prop_umbrella.png"
	if ResourceLoader.exists(umb_path):
		_umbrella_tex = load(umb_path) as Texture2D


func _spawn_residents() -> void:
	for npc in _npcs:
		var nd: Node2D = npc.get("node")
		if is_instance_valid(nd):
			nd.queue_free()
	_npcs.clear()

	for i in range(RESIDENT_ROSTER.size()):
		var spec: Dictionary = RESIDENT_ROSTER[i]
		var start_node := _pick_initial_node_for_role(String(spec["role"]), int(spec["home"]))
		var start_pos: Vector2 = NAV_NODES[start_node]

		var holder := Node2D.new()
		holder.name = "NPC_%s" % spec["id"]
		holder.position = start_pos

		var spr := Sprite2D.new()
		spr.name = "Sprite"
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.texture = _textures.get(spec["sprite"], _textures.get("npc_worker"))
		spr.hframes = 6
		spr.frame = 0
		spr.scale = Vector2(0.68, 0.68)
		spr.offset = Vector2(0, -14)
		holder.add_child(spr)

		var umb := Sprite2D.new()
		umb.name = "Umbrella"
		umb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		umb.texture = _umbrella_tex
		umb.position = Vector2(0, -18)
		umb.scale = Vector2(0.8, 0.8)
		umb.visible = false
		holder.add_child(umb)

		var bubble_lbl := Label.new()
		bubble_lbl.name = "Bubble"
		bubble_lbl.visible = false
		bubble_lbl.position = Vector2(-38, -32)
		bubble_lbl.custom_minimum_size = Vector2(76, 11)
		bubble_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bubble_lbl.add_theme_font_size_override("font_size", 6)
		bubble_lbl.add_theme_color_override("font_color", Palette.INK_TEXT)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Palette.PAPER_FORM
		sb.border_color = Palette.INK
		sb.set_border_width_all(1)
		sb.set_content_margin_all(1)
		bubble_lbl.add_theme_stylebox_override("normal", sb)
		holder.add_child(bubble_lbl)

		add_child(holder)

		var npc := {
			"id": spec["id"],
			"role": spec["role"],
			"home": int(spec["home"]),
			"active_periods": spec["active_periods"],
			"speed": float(spec["speed"]),
			"pos": start_pos,
			"current_node": start_node,
			"goal_node": start_node,
			"path_ids": PackedInt64Array(),
			"path_idx": 0,
			"pause": 0.0 if i < 8 else _rng.randf_range(0.5, 2.2),
			"facing_x": 1,
			"facing_back": false,
			"walking": false,
			"phase": _rng.randf() * 10.0,
			"bubble_left": 0.0,
			"boarded_bus": false,
			"board_timer": 0.0,
			"node": holder,
			"sprite": spr,
			"umbrella": umb,
			"bubble_lbl": bubble_lbl,
		}
		_assign_next_goal(npc)
		_npcs.append(npc)


func bind_traffic(traffic: TrafficSystem) -> void:
	traffic_ref = traffic
	if traffic_ref != null:
		if not traffic_ref.bus_arrived_at_stop.is_connected(_on_bus_arrived):
			traffic_ref.bus_arrived_at_stop.connect(_on_bus_arrived)
		if not traffic_ref.bus_departed_stop.is_connected(_on_bus_departed):
			traffic_ref.bus_departed_stop.connect(_on_bus_departed)


func set_environment_state(activity: float, has_delivery: bool, period: int = 1, weather: int = 0) -> void:
	activity_scale = clampf(activity, 0.35, 1.0)
	delivery_active = has_delivery
	current_period = period
	current_weather = weather
	_refresh_weather_visuals()


func _refresh_weather_visuals() -> void:
	var rainy := current_weather in [WeatherSystem.Weather.LIGHT_RAIN, WeatherSystem.Weather.HEAVY_RAIN]
	var snowy := current_weather == WeatherSystem.Weather.SNOW
	for npc in _npcs:
		var umb: Sprite2D = npc["umbrella"]
		var spr: Sprite2D = npc["sprite"]
		var role: String = npc["role"]
		umb.visible = rainy and role not in ["kid", "janitor", "mechanic"]
		spr.modulate = Color(0.92, 0.95, 1.0, 1.0) if snowy else Color.WHITE


func _pick_initial_node_for_role(role: String, home: int) -> int:
	match role:
		"retiree": return 17
		"halinka": return 9
		"worker": return 18
		"janitor": return 7
		"kid": return 10 if _rng.randf() < 0.5 else 11
		"shopkeeper": return 12
		"elder_kiosk": return 17
		"mechanic": return 21
		"zdzislaw": return 20
		"postman": return 4
		"bus_driver": return 19
		"inspector": return 3
	return home


func _pick_scheduled_goal(npc: Dictionary) -> int:
	var role: String = npc["role"]
	var cur: int = int(npc["current_node"])
	var home: int = int(npc["home"])
	var is_heavy_rain := current_weather == WeatherSystem.Weather.HEAVY_RAIN
	var candidates: Array = []

	if current_period == TimeOfDaySystem.Period.EVENING:
		if cur != home:
			return home
		return 19 if role == "worker" else (20 if role == "zdzislaw" else 17)

	match role:
		"retiree":
			candidates = [17, 12, 14, 15, home] if not is_heavy_rain else [17, 12, home]
		"halinka":
			candidates = [13, 12, 8, 9, 14, home] if delivery_active else [8, 9, 12, 16, home]
		"worker":
			candidates = [19, 18, 15, 28, home]
		"janitor":
			candidates = [7, 8, 32, 0, 1, 9]
		"kid":
			candidates = [home, 7, 9] if is_heavy_rain else [9, 10, 11, 17]
		"shopkeeper":
			candidates = [12, 13, 14, 15, 30]
		"elder_kiosk":
			candidates = [17, 12, 16, home]
		"mechanic":
			candidates = [21, 20, 6, 34]
		"zdzislaw":
			candidates = [20, 21, 17, 22]
		"postman":
			# Listonosz obchodzi wszystkie 4 bloki i Pocztę!
			candidates = [4, 2, 3, 7, 28, 30, 12]
		"bus_driver":
			candidates = [18, 19, 17]
		"inspector":
			candidates = [3, 0, 7, 28, 12]
		_:
			candidates = [7, 12, 17, 18, 28]

	var filtered := candidates.filter(func(n: int) -> bool: return n != cur)
	if filtered.is_empty():
		return home
	return int(filtered[_rng.randi() % filtered.size()])


func _assign_next_goal(npc: Dictionary) -> void:
	var start_id := int(npc["current_node"])
	var goal_id := _pick_scheduled_goal(npc)
	var path := astar.get_id_path(start_id, goal_id)
	npc["goal_node"] = goal_id
	npc["path_ids"] = path
	npc["path_idx"] = 1 if path.size() > 1 else 0


func _on_bus_arrived(_stop_pos: Vector2, _bus_kind: String) -> void:
	for npc in _npcs:
		if String(npc["role"]) == "worker" and not bool(npc["boarded_bus"]):
			var pos: Vector2 = npc["pos"]
			if pos.distance_to(NAV_NODES[19]) <= 50.0 or pos.distance_to(NAV_NODES[18]) <= 50.0:
				npc["boarded_bus"] = true
				npc["board_timer"] = 18.0
				(npc["node"] as Node2D).visible = false


func _on_bus_departed(_bus_kind: String) -> void:
	for npc in _npcs:
		if bool(npc["boarded_bus"]) and float(npc["board_timer"]) <= 12.0:
			npc["boarded_bus"] = false
			npc["pos"] = NAV_NODES[19]
			npc["current_node"] = 19
			(npc["node"] as Node2D).position = NAV_NODES[19]
			(npc["node"] as Node2D).visible = true
			_assign_next_goal(npc)


func get_npcs() -> Array[Dictionary]:
	return _npcs


func _process(delta: float) -> void:
	_anim_t += delta
	var weather_mult := 0.80 if current_weather in [WeatherSystem.Weather.LIGHT_RAIN, WeatherSystem.Weather.HEAVY_RAIN, WeatherSystem.Weather.SNOW] else 1.0

	for npc in _npcs:
		var holder: Node2D = npc["node"]
		var spr: Sprite2D = npc["sprite"]
		var bubble_lbl: Label = npc["bubble_lbl"]

		if bool(npc["boarded_bus"]):
			npc["board_timer"] = float(npc["board_timer"]) - delta
			if float(npc["board_timer"]) <= 0.0:
				npc["boarded_bus"] = false
				npc["pos"] = NAV_NODES[19]
				npc["current_node"] = 19
				holder.position = NAV_NODES[19]
				_assign_next_goal(npc)
			else:
				holder.visible = false
				continue

		var periods: Array = npc["active_periods"]
		var should_be_out := periods.has(current_period)
		if current_weather == WeatherSystem.Weather.HEAVY_RAIN and String(npc["role"]) == "kid":
			should_be_out = false
		holder.visible = should_be_out
		if not should_be_out:
			continue

		if float(npc["bubble_left"]) > 0.0:
			npc["bubble_left"] = maxf(0.0, float(npc["bubble_left"]) - delta)
			bubble_lbl.visible = float(npc["bubble_left"]) > 0.0
		else:
			bubble_lbl.visible = false

		if float(npc["pause"]) > 0.0:
			npc["pause"] = float(npc["pause"]) - delta
			npc["walking"] = false
			_update_sprite_frame(npc, spr)
			continue

		var path: PackedInt64Array = npc["path_ids"]
		var idx: int = int(npc["path_idx"])
		if path.is_empty() or idx >= path.size():
			_assign_next_goal(npc)
			continue

		var next_node_id := int(path[idx])
		var target_pos: Vector2 = NAV_NODES[next_node_id]
		var pos: Vector2 = npc["pos"]

		if CROSSWALK_NODES.has(next_node_id) and traffic_ref != null:
			if traffic_ref.is_vehicle_near(NAV_NODES[next_node_id], 58.0):
				npc["walking"] = false
				_update_sprite_frame(npc, spr)
				continue

		var diff := target_pos - pos
		if diff.length() <= 2.4:
			npc["current_node"] = next_node_id
			npc["path_idx"] = idx + 1
			if int(npc["path_idx"]) >= path.size():
				_on_reached_goal(npc, next_node_id)
				_assign_next_goal(npc)
		else:
			var dir := diff.normalized()
			var sep := _compute_separation(npc)
			var move_dir := (dir + sep * 0.45).normalized()
			var step := float(npc["speed"]) * weather_mult * delta
			npc["pos"] = pos + move_dir * step
			holder.position = (npc["pos"] as Vector2).round()
			if absf(dir.x) > 0.12:
				npc["facing_x"] = 1 if dir.x > 0.0 else -1
			npc["facing_back"] = dir.y < -0.22
			npc["walking"] = true
			_update_sprite_frame(npc, spr)


func _compute_separation(me: Dictionary) -> Vector2:
	var push := Vector2.ZERO
	var my_pos: Vector2 = me["pos"]
	for other in _npcs:
		if other == me or bool(other["boarded_bus"]):
			continue
		if not (other["node"] as Node2D).visible:
			continue
		var d_vec: Vector2 = my_pos - (other["pos"] as Vector2)
		var dist := d_vec.length()
		if dist > 0.1 and dist < 12.0:
			push += d_vec.normalized() * ((12.0 - dist) / 12.0)
	return push


func _on_reached_goal(npc: Dictionary, node_id: int) -> void:
	var role: String = npc["role"]
	npc["walking"] = false
	if role == "worker" and node_id in [18, 19]:
		npc["pause"] = _rng.randf_range(4.5, 8.0)
	elif role in ["retiree", "elder_kiosk"] and node_id == 17:
		npc["pause"] = _rng.randf_range(4.0, 7.0)
	elif role in ["janitor", "mechanic", "zdzislaw"]:
		npc["pause"] = _rng.randf_range(2.8, 5.5)
	else:
		npc["pause"] = _rng.randf_range(1.2, 3.0)

	if _rng.randf() < 0.30:
		var chatter_key := "janitor_snow" if (role == "janitor" and current_weather == WeatherSystem.Weather.SNOW) else role
		var lines: Array = ROLE_CHATTER.get(chatter_key, ROLE_CHATTER["retiree"])
		var lbl: Label = npc["bubble_lbl"]
		lbl.text = String(lines[_rng.randi() % lines.size()])
		lbl.visible = true
		npc["bubble_left"] = 2.6


func _update_sprite_frame(npc: Dictionary, spr: Sprite2D) -> void:
	var base := 3 if bool(npc["facing_back"]) else 0
	if bool(npc["walking"]):
		var step := 1 + (int((_anim_t + float(npc["phase"])) * 7.0) % 2)
		spr.frame = base + step
	else:
		if String(npc["role"]) == "janitor" and float(npc["pause"]) > 0.3:
			spr.frame = base + (1 if int(_anim_t * 3.0) % 2 == 0 else 0)
		else:
			spr.frame = base
	spr.flip_h = int(npc["facing_x"]) < 0


func draw_debug_on(canvas: CanvasItem) -> void:
	for edge in NAV_EDGES:
		var a: Vector2 = NAV_NODES[int(edge[0])]
		var b: Vector2 = NAV_NODES[int(edge[1])]
		var is_cw := CROSSWALK_NODES.has(int(edge[0])) or CROSSWALK_NODES.has(int(edge[1]))
		var col := Color(1.0, 0.45, 0.9, 0.9) if is_cw else Color(0.35, 0.95, 0.85, 0.65)
		canvas.draw_line(a, b, col, 1.3)
	for id in NAV_NODES:
		var p: Vector2 = NAV_NODES[id]
		var col := Color(1.0, 0.35, 0.85) if CROSSWALK_NODES.has(int(id)) else Color(0.45, 1.0, 0.9)
		canvas.draw_circle(p, 2.5, col)
		PixelArt.draw_text_centered(canvas, p.x, p.y - 4, str(id), 5, col)
	for npc in _npcs:
		if not (npc["node"] as Node2D).visible:
			continue
		var path: PackedInt64Array = npc["path_ids"]
		var idx: int = int(npc["path_idx"])
		if idx < path.size():
			var pts := PackedVector2Array([npc["pos"]])
			for j in range(idx, path.size()):
				pts.append(NAV_NODES[int(path[j])])
			if pts.size() >= 2:
				canvas.draw_polyline(pts, Color(1.0, 0.95, 0.3, 0.85), 1.0)
			PixelArt.draw_text_centered(canvas, (npc["pos"] as Vector2).x, (npc["pos"] as Vector2).y - 24, "%s->%d" % [npc["role"], int(npc["goal_node"])], 5, Color(1.0, 0.95, 0.45))
