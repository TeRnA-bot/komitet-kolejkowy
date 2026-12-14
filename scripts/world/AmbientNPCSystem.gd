class_name AmbientNPCSystem
extends Node2D
## System ruchu pieszych v0.6 (mapa 2048 × 1138, układ A+C, 36-węzłowy graf chodników AStar2D).
## - 15 unikalnych mieszkańców z historycznymi strojami 1984 (w tym NOWY Cinkciarz przy Pewexie
##   i Targowisku, Emeryt, Kobieta z zakupami, Robotnik, Dozorca Kazimierz, Sprzedawczyni,
##   Mechanik, Zdzisław, Listonosz Marek, Kierowca autobusu, Inspektor, Milicjant oraz dzieci).
## - Przechodzenie przez jezdnie WYŁĄCZNIE przez oznaczone przejścia zebra, przepuszczanie
##   pojazdów, parasole w deszczu, wsiadanie/wysiadanie przy wiacie przystankowej i Y-sort.

const NAV_NODES := {
	# Chodnik Centrum Handlowego (Pewex -> PSS Społem -> Kiosk Ruchu -> Przystanek -> Zebra 1)
	0: Vector2(180, 585),   # przed Pewexem
	1: Vector2(335, 642),   # między Pewexem a PSS Społem
	2: Vector2(495, 700),   # przed PSS Społem
	3: Vector2(650, 754),   # przed Kioskiem Ruchu
	4: Vector2(796, 804),   # wiata Przystanku autobusowego (wsiadanie do autobusu!)
	5: Vector2(905, 842),   # słup ogłoszeniowy przy skrzyżowaniu
	# Zebra 1 (główna aleja na stronę Targowiska)
	6: Vector2(828, 868),   # środek Zebry 1
	7: Vector2(770, 916),   # chodnik po stronie Targowiska
	# Targowisko osiedlowe (lewy dolny sektor)
	8: Vector2(520, 880),   # stoiska Targowiska (wschód)
	9: Vector2(290, 808),   # główna alejka Targowiska
	10: Vector2(165, 920),  # stoiska dolne Targowiska
	11: Vector2(430, 1020), # południowe wyjście z Targowiska
	# Centralne Podwórko (serce czworoboku wielkiej płyty — wejście przez otwartą bramę wschodnią!)
	12: Vector2(975, 560),  # piaskownica i ławki
	13: Vector2(1055, 515), # trzepak i alejka północna
	14: Vector2(1148, 565), # wschodnia brama podwórka (otwarty prześwit między skrzydłami!)
	15: Vector2(738, 742),  # chodnik między Kioskiem Ruchu a wiatą Przystanku
	16: Vector2(1245, 650), # chodnik zewnętrzny po wschodniej stronie Bloku nr 14
	# Zebra 2 (przejście przez ulicę poprzeczną na stronę Garaży i Bloku nr 16)
	17: Vector2(1090, 915), # chodnik przed Garażami osiedlowymi
	18: Vector2(1012, 882), # środek Zebry 2
	19: Vector2(1275, 965), # alejka między Garażami a Blokiem nr 16
	20: Vector2(1468, 972), # przed Blokiem mieszkalnym nr 16
	21: Vector2(1640, 875), # przy Warsztacie naprawczym
	22: Vector2(1760, 725), # Park osiedlowy i plac zabaw (wschód)
	23: Vector2(1895, 675), # Boisko rekreacyjne (wschód)
	24: Vector2(1545, 660), # chodnik wzdłuż parku
	25: Vector2(1445, 622), # przejście przez ulicę poprzeczną (Zebra 3)
	# Strefa Przychodni, Administracji i Kotłowni (północny wschód)
	26: Vector2(1385, 462), # przed Przychodnią rejonową
	27: Vector2(1570, 442), # przed Administracją / Pocztą osiedlową
	28: Vector2(1765, 315), # przy Węźle cieplnym – kotłowni
	29: Vector2(1225, 315), # chodnik za północnym skrzydłem czworoboku
	# Strefa Szkoły podstawowej, Boiska, Piekarni i Bloku nr 18 (północny zachód)
	30: Vector2(675, 395),  # przejście między Blokiem nr 14 a Boiskiem szkolnym
	31: Vector2(530, 345),  # Boisko szkolne
	32: Vector2(415, 275),  # wejście do Szkoły podstawowej
	33: Vector2(335, 422),  # Piekarnia / sklep lokalny nad Pewexem
	34: Vector2(185, 315),  # Plac zabaw przy Bloku nr 18
	35: Vector2(580, 515),  # alejka za PSS Społem w stronę podwórka
}

const CROSSWALK_NODES := [6, 18, 25]

const NAV_EDGES := [
	[0, 1], [1, 2], [2, 3], [3, 15], [15, 4], [4, 5],
	[4, 6], [5, 6], [6, 7], [7, 8], [8, 9], [9, 10], [10, 11], [11, 7],
	[12, 13], [13, 14], [14, 12], [14, 16], [16, 5],
	[5, 18], [18, 17], [17, 19], [19, 20], [20, 21], [21, 22], [22, 23], [22, 24],
	[16, 25], [25, 24], [25, 26], [26, 27], [27, 28], [26, 29], [29, 13],
	[29, 30], [30, 31], [31, 32], [31, 33], [32, 34], [33, 34],
	[33, 0], [33, 35], [35, 2], [35, 30],
]

const ROLE_CHATTER := {
	"retiree": ["Idzie zima...", "Kaloryfery chłodne", "Pół dnia w kolejce", "Dzień dobry!"],
	"halinka": ["Widział ktoś Wigry?", "U nas w czternastce spokój", "Dziękuję Komitetowi!"],
	"worker": ["Czekam na Jelcza 127", "Po drugiej zmianie...", "Oby nie padało"],
	"janitor": ["Porządek na podwórku!", "Zamiatam liście", "Kontrola się zbliża"],
	"janitor_snow": ["Ale nasypało!", "Odśnieżam przejście", "Ślisko przed szkołą!"],
	"kid": ["Gramy na boisku!", "Kto ma kapsle?", "Po lekcjach na trzepak!"],
	"shopkeeper": ["Dostawa do Społem!", "Proszę stać w kolejce", "Chleb świeży!"],
	"elder_kiosk": ["Jest Express?", "Słyszała pani?", "W Pewexie rzucili kawę!"],
	"mechanic": ["Maluch znowu nie pali", "Klucz płaski 13...", "Zajrzyj do warsztatu"],
	"zdzislaw": ["Mam uszczelkę w boksie", "Nie zastawiać garażu!", "Porządek musi być"],
	"postman": ["Polecony do Bloku 14!", "Pismo ze spółdzielni", "Poczta przyszła!"],
	"bus_driver": ["Linia 127 — odjazd!", "Proszę się odsunąć", "Następny przystanek!"],
	"inspector": ["Sprawdzę kotłownię", "Gdzie protokół windy?", "Zima idzie..."],
	"cinkciarz": ["Bony Pekao, dolary?", "Tylko cicho, proszę...", "Kawa z Pewexu czeka"],
	"milicjant": ["Spokój na osiedlu", "Proszę nie tarasować", "Obchód dzielnicy"],
}

const RESIDENT_ROSTER := [
	{"id": "stefan",      "role": "retiree",     "sprite": "npc_stefan",       "speed": 20.0, "home": 12, "active_periods": [0, 1, 2]},
	{"id": "halinka",     "role": "halinka",     "sprite": "npc_halinka",      "speed": 24.0, "home": 15, "active_periods": [0, 1, 2, 3]},
	{"id": "worker_1",    "role": "worker",      "sprite": "npc_worker",       "speed": 29.0, "home": 20, "active_periods": [0, 1, 2, 3]},
	{"id": "kazimierz",   "role": "janitor",     "sprite": "npc_kazimierz",    "speed": 22.0, "home": 15, "active_periods": [0, 1, 2]},
	{"id": "kid_1",       "role": "kid",         "sprite": "npc_kid_a",        "speed": 34.0, "home": 12, "active_periods": [1, 2]},
	{"id": "kid_2",       "role": "kid",         "sprite": "npc_kid_b",        "speed": 32.0, "home": 31, "active_periods": [1, 2]},
	{"id": "shop_1",      "role": "shopkeeper",  "sprite": "npc_shopkeeper",   "speed": 23.0, "home": 2,  "active_periods": [0, 1, 2]},
	{"id": "kiosk_elder", "role": "elder_kiosk", "sprite": "npc_babcia_kiosk", "speed": 19.0, "home": 12, "active_periods": [0, 1, 2]},
	{"id": "mietek",      "role": "mechanic",    "sprite": "npc_mechanic",     "speed": 24.0, "home": 21, "active_periods": [0, 1, 2, 3]},
	{"id": "zdzislaw",    "role": "zdzislaw",    "sprite": "npc_zdzislaw",     "speed": 23.0, "home": 17, "active_periods": [1, 2, 3]},
	{"id": "marek_post",  "role": "postman",     "sprite": "npc_postman",      "speed": 31.0, "home": 27, "active_periods": [0, 1, 2]},
	{"id": "driver_1",    "role": "bus_driver",  "sprite": "npc_bus_driver",   "speed": 25.0, "home": 4,  "active_periods": [0, 1, 2]},
	{"id": "krawczyk",    "role": "inspector",   "sprite": "npc_inspector",    "speed": 22.0, "home": 27, "active_periods": [1, 2]},
	{"id": "cinkciarz_1", "role": "cinkciarz",   "sprite": "npc_cinkciarz",    "speed": 24.0, "home": 0,  "active_periods": [0, 1, 2, 3]},
	{"id": "milicjant_1", "role": "milicjant",   "sprite": "npc_milicjant",    "speed": 25.0, "home": 5,  "active_periods": [0, 1, 2, 3]},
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
		"npc_cinkciarz", "npc_milicjant",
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
		spr.scale = Vector2(0.95, 0.95)
		spr.offset = Vector2(0, -14)
		holder.add_child(spr)

		var umb := Sprite2D.new()
		umb.name = "Umbrella"
		umb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		umb.texture = _umbrella_tex
		umb.position = Vector2(0, -24)
		umb.scale = Vector2(1.0, 1.0)
		umb.visible = false
		holder.add_child(umb)

		var bubble_lbl := Label.new()
		bubble_lbl.name = "Bubble"
		bubble_lbl.visible = false
		bubble_lbl.position = Vector2(-46, -42)
		bubble_lbl.custom_minimum_size = Vector2(92, 12)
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
			"pause": 0.0 if i < 10 else _rng.randf_range(0.5, 2.2),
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
		umb.visible = rainy and role not in ["kid", "janitor", "mechanic", "milicjant"]
		spr.modulate = Color(0.92, 0.95, 1.0, 1.0) if snowy else Color.WHITE


func _pick_initial_node_for_role(role: String, home: int) -> int:
	match role:
		"retiree": return 3
		"halinka": return 12
		"worker": return 4
		"janitor": return 15
		"kid": return 12 if _rng.randf() < 0.5 else 31
		"shopkeeper": return 2
		"elder_kiosk": return 3
		"mechanic": return 21
		"zdzislaw": return 17
		"postman": return 27
		"bus_driver": return 4
		"inspector": return 26
		"cinkciarz": return 0
		"milicjant": return 5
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
		return 4 if role == "worker" else (0 if role == "cinkciarz" else 12)

	match role:
		"retiree":
			candidates = [3, 2, 12, 13, 26, home] if not is_heavy_rain else [3, 2, home]
		"halinka":
			candidates = [2, 1, 0, 12, 13, 33, home] if delivery_active else [12, 13, 2, 26, home]
		"worker":
			candidates = [4, 5, 2, 20, 21, home]
		"janitor":
			candidates = [12, 13, 14, 15, 16, 28, 29]
		"kid":
			candidates = [home, 12, 15] if is_heavy_rain else [12, 13, 31, 32, 22, 23]
		"shopkeeper":
			candidates = [2, 1, 0, 3, 33]
		"elder_kiosk":
			candidates = [3, 2, 12, 26, home]
		"mechanic":
			candidates = [21, 17, 19, 20]
		"zdzislaw":
			candidates = [17, 19, 21, 3]
		"postman":
			candidates = [27, 26, 29, 15, 20, 32, 33, 2]
		"bus_driver":
			candidates = [4, 3, 5]
		"inspector":
			candidates = [27, 26, 28, 15, 20]
		"cinkciarz":
			# Cinkciarz krąży między Pewexem, PSS Społem a Targowiskiem osiedlowym!
			candidates = [0, 1, 2, 7, 8, 9]
		"milicjant":
			candidates = [5, 3, 1, 17, 16, 26]
		_:
			candidates = [2, 3, 4, 12, 15, 20]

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
			if pos.distance_to(NAV_NODES[4]) <= 72.0:
				npc["boarded_bus"] = true
				npc["board_timer"] = 18.0
				(npc["node"] as Node2D).visible = false


func _on_bus_departed(_bus_kind: String) -> void:
	for npc in _npcs:
		if bool(npc["boarded_bus"]) and float(npc["board_timer"]) <= 12.0:
			npc["boarded_bus"] = false
			npc["pos"] = NAV_NODES[4]
			npc["current_node"] = 4
			(npc["node"] as Node2D).position = NAV_NODES[4]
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
				npc["pos"] = NAV_NODES[4]
				npc["current_node"] = 4
				holder.position = NAV_NODES[4]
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
			if traffic_ref.is_vehicle_near(NAV_NODES[next_node_id], 78.0):
				npc["walking"] = false
				_update_sprite_frame(npc, spr)
				continue

		var diff := target_pos - pos
		if diff.length() <= 3.0:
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
		if dist > 0.1 and dist < 18.0:
			push += d_vec.normalized() * ((18.0 - dist) / 18.0)
	return push


func _on_reached_goal(npc: Dictionary, node_id: int) -> void:
	var role: String = npc["role"]
	npc["walking"] = false
	if role == "worker" and node_id == 4:
		npc["pause"] = _rng.randf_range(4.5, 8.0)
	elif role == "cinkciarz" and node_id in [0, 8, 9]:
		npc["pause"] = _rng.randf_range(4.0, 7.5)
	elif role in ["retiree", "elder_kiosk"] and node_id == 3:
		npc["pause"] = _rng.randf_range(4.0, 7.0)
	elif role in ["janitor", "mechanic", "zdzislaw"]:
		npc["pause"] = _rng.randf_range(2.8, 5.5)
	else:
		npc["pause"] = _rng.randf_range(1.2, 3.0)

	if _rng.randf() < 0.32:
		var chatter_key := "janitor_snow" if (role == "janitor" and current_weather == WeatherSystem.Weather.SNOW) else role
		var lines: Array = ROLE_CHATTER.get(chatter_key, ROLE_CHATTER["retiree"])
		var lbl: Label = npc["bubble_lbl"]
		lbl.text = String(lines[_rng.randi() % lines.size()])
		lbl.visible = true
		npc["bubble_left"] = 2.8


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
		canvas.draw_line(a, b, col, 1.8)
	for id in NAV_NODES:
		var p: Vector2 = NAV_NODES[id]
		var col := Color(1.0, 0.35, 0.85) if CROSSWALK_NODES.has(int(id)) else Color(0.45, 1.0, 0.9)
		canvas.draw_circle(p, 3.5, col)
		PixelArt.draw_text_centered(canvas, p.x, p.y - 6, str(id), 6, col)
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
				canvas.draw_polyline(pts, Color(1.0, 0.95, 0.3, 0.85), 1.4)
			PixelArt.draw_text_centered(canvas, (npc["pos"] as Vector2).x, (npc["pos"] as Vector2).y - 34, "%s->%d" % [npc["role"], int(npc["goal_node"])], 6, Color(1.0, 0.95, 0.45))
