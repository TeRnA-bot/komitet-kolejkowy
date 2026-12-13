class_name AmbientNPCSystem
extends Node2D
## Nowy system ruchu pieszych v0.3 oparty o graf AStar2D dopasowany co do piksela
## do chodników, alejek podwórka i przejścia dla pieszych z mapy osiedla 1984.
## - 8 typów mieszkańców z harmonogramami zależnymi od pory dnia, pogody i dostaw.
## - 4-kierunkowa animacja (przód/tył + odbicie poziome), parasole w deszczu, odśnieżanie zimą.
## - Naturalne zatrzymywanie przed przejściem gdy nadjeżdża pojazd, mijanie (separacja),
##   wsiadanie/wysiadanie z autobusu na przystanku oraz wspólny Y-sort z ruchem ulicznym.

## 26 precyzyjnych węzłów grafu chodników (współrzędne MapWorld 640x290)
const NAV_NODES := {
	0: Vector2(36, 198),   # lewy kraniec chodnika pod Blokiem 14
	1: Vector2(118, 158),  # klatka A Bloku 14
	2: Vector2(156, 140),  # wejście do Piwnicy Komitetu
	3: Vector2(216, 112),  # klatka B Bloku 14
	4: Vector2(246, 128),  # zakręt chodnika pod Blokiem 14
	5: Vector2(318, 148),  # główne skrzyżowanie chodników
	6: Vector2(368, 130),  # alejka w stronę sklepu spożywczego
	7: Vector2(436, 108),  # przed Sklepem spożywczym
	8: Vector2(492, 126),  # przed Sklepem mięsnym
	9: Vector2(544, 142),  # prawy narożnik pawilonu
	10: Vector2(374, 168), # przed Kioskiem Ruchu
	11: Vector2(422, 186), # ławka przy Kiosku Ruchu
	12: Vector2(516, 166), # chodnik przy ulicy poniżej sklepu mięsnego (omija drzewo!)
	13: Vector2(290, 206), # zejście ze skrzyżowania do przystanku i garaży
	14: Vector2(256, 202), # wjazd do garaży
	15: Vector2(314, 240), # przed wiatą Przystanku
	16: Vector2(354, 224), # słupek Przystanku (wsiadanie do autobusu!)
	17: Vector2(434, 206), # górna strona przejścia dla pieszych
	18: Vector2(476, 232), # środek przejścia dla pieszych na jezdni!
	19: Vector2(508, 250), # dolny chodnik po drugiej stronie ulicy
	20: Vector2(560, 222), # chodnik pod Blokiem 16
	21: Vector2(326, 86),  # ścieżka podwórka przy Trzepaku
	22: Vector2(364, 98),  # ścieżka przy Placu zabaw / piaskownicy
	23: Vector2(180, 232), # plac przed garażami
	24: Vector2(92, 234),  # dojście do Punktu napraw / szopy
	25: Vector2(466, 188), # chodnik między przystankiem/ławką a sklepem
}

const CROSSWALK_NODE := 18

const NAV_EDGES := [
	[0, 1], [1, 2], [2, 3], [3, 4], [4, 5],
	[5, 6], [6, 7], [7, 8], [8, 9],
	[5, 10], [10, 11], [11, 17],
	[9, 12], [12, 25], [25, 17], [25, 11],
	[5, 13], [13, 14], [14, 23], [23, 24],
	[13, 15], [15, 16], [16, 17],
	[17, 18], [18, 19], [19, 20],
	[4, 21], [5, 21], [21, 22], [22, 6],
]

const ROLE_CHATTER := {
	"retiree": ["Za moich czasów...", "Nogi bolą", "Ładnie dziś", "Kolejka długa?"],
	"woman_bag": ["Rzucili mięso!", "Gdzie ten cukier?", "Ciężka siatka", "Dzień dobry!"],
	"worker": ["Spóźni się Jelcz", "Po zmianie...", "Pół godziny czekam", "Cześć sąsiad!"],
	"janitor": ["Znowu naśmiecone", "Zamiatam od rana", "Porządek musi być", "Kto to wyrzucił?"],
	"janitor_snow": ["Ale nasypało!", "Odśnieżam chodnik", "Ślisko dziś!"],
	"kid": ["Gramy w kapsle!", "Podaj!", "Chodź na trzepak!", "Ej, patrz!"],
	"shopkeeper": ["Otwieramy o 8!", "Towar w magazynie", "Bez przepychania!"],
	"elder_kiosk": ["Jest Trybuna?", "Słyszała pani?", "Podobno rzucili..."],
	"garage": ["Gaźnik nie pali", "Klucz trzynastka...", "Maluch gotowy"],
}

## Definicje mieszkańców osiedla (9 unikalnych osób o różnych harmonogramach)
const RESIDENT_ROSTER := [
	{"id": "retiree_1", "role": "retiree", "sprite": "npc_retiree", "speed": 12.5, "home": 1, "active_periods": [0, 1, 2]},
	{"id": "woman_1", "role": "woman_bag", "sprite": "npc_woman_bag", "speed": 15.5, "home": 3, "active_periods": [0, 1, 2, 3]},
	{"id": "worker_1", "role": "worker", "sprite": "npc_worker", "speed": 18.5, "home": 1, "active_periods": [0, 1, 2, 3]},
	{"id": "janitor_1", "role": "janitor", "sprite": "npc_janitor", "speed": 13.5, "home": 2, "active_periods": [0, 1, 2]},
	{"id": "kid_1", "role": "kid", "sprite": "npc_kid_a", "speed": 22.0, "home": 3, "active_periods": [1, 2]},
	{"id": "kid_2", "role": "kid", "sprite": "npc_kid_b", "speed": 21.0, "home": 20, "active_periods": [1, 2]},
	{"id": "shop_1", "role": "shopkeeper", "sprite": "npc_shopkeeper", "speed": 15.0, "home": 20, "active_periods": [0, 1, 2]},
	{"id": "kiosk_elder", "role": "elder_kiosk", "sprite": "npc_babcia_kiosk", "speed": 12.0, "home": 2, "active_periods": [0, 1, 2]},
	{"id": "garage_guy", "role": "garage", "sprite": "npc_worker", "speed": 16.5, "home": 1, "active_periods": [1, 2, 3]},
]

var astar := AStar2D.new()
var _textures: Dictionary = {}
var _umbrella_tex: Texture2D = null
var _npcs: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _anim_t := 0.0

var traffic_ref: TrafficSystem = null
var current_period: int = 1 # 0=MORNING, 1=DAY, 2=AFTERNOON, 3=EVENING
var current_weather: int = 0 # WeatherSystem.Weather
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
		spr.texture = _textures.get(spec["sprite"])
		spr.hframes = 6
		spr.frame = 0
		spr.scale = Vector2(0.62, 0.62)
		spr.offset = Vector2(0, -14)
		holder.add_child(spr)

		var umb := Sprite2D.new()
		umb.name = "Umbrella"
		umb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		umb.texture = _umbrella_tex
		umb.position = Vector2(0, -17)
		umb.scale = Vector2(0.75, 0.75)
		umb.visible = false
		holder.add_child(umb)

		var bubble_lbl := Label.new()
		bubble_lbl.name = "Bubble"
		bubble_lbl.visible = false
		bubble_lbl.position = Vector2(-34, -30)
		bubble_lbl.custom_minimum_size = Vector2(68, 11)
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
			"pause": 0.0 if i < 6 else _rng.randf_range(0.5, 2.2),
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
		umb.visible = rainy and role not in ["kid", "janitor"]
		# Zimą chłodniejszy / cieplej ubrany odcień płaszcza
		spr.modulate = Color(0.92, 0.95, 1.0, 1.0) if snowy else Color.WHITE


func _pick_initial_node_for_role(role: String, home: int) -> int:
	match role:
		"retiree": return 11
		"woman_bag": return 6
		"worker": return 15
		"janitor": return 2
		"kid": return 21 if _rng.randf() < 0.5 else 22
		"shopkeeper": return 7
		"elder_kiosk": return 10
		"garage": return 14
	return home


func _pick_scheduled_goal(npc: Dictionary) -> int:
	var role: String = npc["role"]
	var cur: int = int(npc["current_node"])
	var home: int = int(npc["home"])
	var is_heavy_rain := current_weather == WeatherSystem.Weather.HEAVY_RAIN
	var candidates: Array = []

	# Wieczorem wszyscy poza robotnikiem powoli wracają do domów!
	if current_period == TimeOfDaySystem.Period.EVENING:
		if cur != home:
			return home
		return 16 if role == "worker" else (14 if role == "garage" else 5)

	match role:
		"retiree":
			if current_period == TimeOfDaySystem.Period.MORNING:
				candidates = [7, 10, 11, home]
			else:
				candidates = [11, 10, 5, home] if not is_heavy_rain else [10, 7, home]
		"woman_bag":
			if delivery_active:
				candidates = [8, 7, 12, home]
			else:
				candidates = [7, 8, 10, home]
		"worker":
			if current_period == TimeOfDaySystem.Period.MORNING:
				candidates = [16, 15, home]
			elif current_period == TimeOfDaySystem.Period.AFTERNOON:
				candidates = [home, 10, 16, 20]
			else:
				candidates = [16, 7, 5, home]
		"janitor":
			candidates = [0, 1, 2, 3, 4, 5, 13]
		"kid":
			if is_heavy_rain:
				candidates = [home, 4, 5]
			else:
				candidates = [21, 22, 5, 6]
		"shopkeeper":
			if current_period == TimeOfDaySystem.Period.MORNING:
				candidates = [7, 8, 9]
			else:
				candidates = [8, 7, 10, 12]
		"elder_kiosk":
			candidates = [10, 11, 7, home]
		"garage":
			candidates = [14, 23, 24, home]
		_:
			candidates = [1, 5, 7, 10, 15]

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
	# Pasażerowie czekający przy przystanku wsiadają do autobusu!
	for npc in _npcs:
		if String(npc["role"]) == "worker" and not bool(npc["boarded_bus"]):
			var pos: Vector2 = npc["pos"]
			if pos.distance_to(NAV_NODES[16]) <= 42.0 or pos.distance_to(NAV_NODES[15]) <= 42.0:
				npc["boarded_bus"] = true
				npc["board_timer"] = 18.0
				(npc["node"] as Node2D).visible = false


func _on_bus_departed(_bus_kind: String) -> void:
	# Przy kolejnym kursie pasażer może wysiąść na przystanku
	for npc in _npcs:
		if bool(npc["boarded_bus"]) and float(npc["board_timer"]) <= 12.0:
			npc["boarded_bus"] = false
			npc["pos"] = NAV_NODES[16]
			npc["current_node"] = 16
			(npc["node"] as Node2D).position = NAV_NODES[16]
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

		# Obsługa pasażera, który odjechał autobusem
		if bool(npc["boarded_bus"]):
			npc["board_timer"] = float(npc["board_timer"]) - delta
			if float(npc["board_timer"]) <= 0.0:
				npc["boarded_bus"] = false
				npc["pos"] = NAV_NODES[16]
				npc["current_node"] = 16
				holder.position = NAV_NODES[16]
				_assign_next_goal(npc)
			else:
				holder.visible = false
				continue

		# Widoczność wg pory dnia (np. dzieci tylko w dzień i po południu, nie późnym wieczorem!)
		var periods: Array = npc["active_periods"]
		var should_be_out := periods.has(current_period)
		if current_weather == WeatherSystem.Weather.HEAVY_RAIN and String(npc["role"]) == "kid":
			should_be_out = false
		holder.visible = should_be_out
		if not should_be_out:
			continue

		# Dymki dialogowe
		if float(npc["bubble_left"]) > 0.0:
			npc["bubble_left"] = maxf(0.0, float(npc["bubble_left"]) - delta)
			bubble_lbl.visible = float(npc["bubble_left"]) > 0.0
		else:
			bubble_lbl.visible = false

		# Postój / rozmowa / zamiatanie / czekanie na autobus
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

		# Czekaj kulturalnie przed przejściem dla pieszych, jeśli zbliża się pojazd!
		if next_node_id == CROSSWALK_NODE and traffic_ref != null:
			if traffic_ref.is_vehicle_near(NAV_NODES[CROSSWALK_NODE], 52.0):
				npc["walking"] = false
				_update_sprite_frame(npc, spr)
				continue

		var diff := target_pos - pos
		if diff.length() <= 2.2:
			npc["current_node"] = next_node_id
			npc["path_idx"] = idx + 1
			if int(npc["path_idx"]) >= path.size():
				_on_reached_goal(npc, next_node_id)
				_assign_next_goal(npc)
		else:
			var dir := diff.normalized()
			# Delikatna separacja, aby piesi mijali się i nie nakładali na siebie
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
		if dist > 0.1 and dist < 11.0:
			push += d_vec.normalized() * ((11.0 - dist) / 11.0)
	return push


func _on_reached_goal(npc: Dictionary, node_id: int) -> void:
	var role: String = npc["role"]
	npc["walking"] = false
	if role == "worker" and node_id in [15, 16]:
		npc["pause"] = _rng.randf_range(4.5, 8.0)
	elif role == "retiree" and node_id == 11:
		npc["pause"] = _rng.randf_range(4.0, 7.5)
	elif role == "janitor":
		npc["pause"] = _rng.randf_range(2.5, 5.0)
	elif node_id in [7, 8, 10, 11, 21, 22, 23]:
		npc["pause"] = _rng.randf_range(2.2, 5.2)
	else:
		npc["pause"] = _rng.randf_range(0.8, 2.0)

	# Okazjonalny krótki dymek z klimatem 1984
	if _rng.randf() < 0.34:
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
		# Dozorca delikatnie porusza miotłą w miejscu!
		if String(npc["role"]) == "janitor" and float(npc["pause"]) > 0.3:
			spr.frame = base + (1 if int(_anim_t * 3.0) % 2 == 0 else 0)
		else:
			spr.frame = base
	spr.flip_h = int(npc["facing_x"]) < 0


## Rysuje graf AStar2D i aktywne trasy pieszych na podanym płótnie debug (klawisz F3).
func draw_debug_on(canvas: CanvasItem) -> void:
	# Krawędzie chodników
	for edge in NAV_EDGES:
		var a: Vector2 = NAV_NODES[int(edge[0])]
		var b: Vector2 = NAV_NODES[int(edge[1])]
		var col := Color(1.0, 0.45, 0.9, 0.85) if (int(edge[0]) == CROSSWALK_NODE or int(edge[1]) == CROSSWALK_NODE) else Color(0.35, 0.95, 0.85, 0.65)
		canvas.draw_line(a, b, col, 1.2)
	# Węzły nawigacji
	for id in NAV_NODES:
		var p: Vector2 = NAV_NODES[id]
		var col := Color(1.0, 0.35, 0.85) if int(id) == CROSSWALK_NODE else Color(0.45, 1.0, 0.9)
		canvas.draw_circle(p, 2.2, col)
		PixelArt.draw_text_centered(canvas, p.x, p.y - 4, str(id), 5, col)
	# Aktywne cele NPC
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
			var goal_pt: Vector2 = NAV_NODES[int(npc["goal_node"])]
			PixelArt.draw_text_centered(canvas, (npc["pos"] as Vector2).x, (npc["pos"] as Vector2).y - 22, "%s->%d" % [npc["role"], int(npc["goal_node"])], 5, Color(1.0, 0.95, 0.45))
			canvas.draw_circle(goal_pt, 3.2, Color(1.0, 0.9, 0.2, 0.7))
