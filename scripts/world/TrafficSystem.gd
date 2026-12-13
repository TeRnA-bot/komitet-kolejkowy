class_name TrafficSystem
extends Node2D
## Ruch uliczny PRL na mapie osiedla: Fiat 126p, Żuk, Nysa, autobus Jelcz
## zatrzymujący się na przystanku (z animacją otwierania drzwi!) oraz ciężarówka
## dostawcza Star 200 przy sklepie podczas dostaw.

signal delivery_truck_arrived

const LANE_UP_START := Vector2(276, 304)
const BUS_STOP_POS := Vector2(364, 256)
const LANE_UP_END := Vector2(672, 102)

const LANE_DOWN_START := Vector2(672, 122)
const LANE_DOWN_END := Vector2(322, 308)

const DELIVERY_PARK_POS := Vector2(548, 166)

var _textures: Dictionary = {}
var _vehicles: Array[Dictionary] = []
var _spawn_timer := 1.2
var _bus_cooldown := 4.0
var _rng := RandomNumberGenerator.new()

var delivery_active := false
var _truck_present := false
var _truck_pos := Vector2(672, 118)
var _truck_notified := false


func _ready() -> void:
	_rng.randomize()
	var names := ["fiat126p", "zuk", "nysa", "autobus_jelcz", "star_delivery"]
	for n in names:
		var path := "res://assets/sprites/vehicles/%s.png" % n
		if ResourceLoader.exists(path):
			_textures[n] = load(path) as Texture2D
	# Na start jeden Maluch i jeden Żuk, żeby ulica od razu żyła!
	_spawn_vehicle("fiat126p", 0, 0.35)
	_spawn_vehicle("zuk", 1, 0.25)


func set_delivery_active(active: bool) -> void:
	delivery_active = active
	if active and not _truck_present:
		_truck_present = true
		_truck_pos = Vector2(665, 116)
		_truck_notified = false
	elif not active:
		_truck_present = false


func _spawn_vehicle(kind: String, lane: int, progress: float = 0.0) -> void:
	var start_p := LANE_UP_START if lane == 0 else LANE_DOWN_START
	var end_p := LANE_UP_END if lane == 0 else LANE_DOWN_END
	var speed := 34.0
	if kind == "fiat126p":
		speed = 46.0
	elif kind == "autobus_jelcz":
		speed = 28.0
	elif kind == "nysa":
		speed = 38.0
	_vehicles.append({
		"kind": kind,
		"lane": lane,
		"pos": start_p.lerp(end_p, progress),
		"start": start_p,
		"end": end_p,
		"speed": speed,
		"stop_state": 0, # autobus: 0 jedzie, 1 stoi z otwartymi drzwiami, 2 odjechał
		"stop_timer": 0.0,
	})


func _process(delta: float) -> void:
	_spawn_timer -= delta
	_bus_cooldown -= delta

	if _spawn_timer <= 0.0 and _vehicles.size() < 4:
		var lane := _rng.randi() % 2
		var kind := "fiat126p"
		if lane == 0 and _bus_cooldown <= 0.0:
			kind = "autobus_jelcz"
			_bus_cooldown = _rng.randf_range(16.0, 24.0)
		else:
			var pool := ["fiat126p", "zuk", "nysa"]
			kind = pool[_rng.randi() % pool.size()]
		_spawn_vehicle(kind, lane, 0.0)
		_spawn_timer = _rng.randf_range(4.0, 7.5)

	# Ruch pojazdów
	var keep: Array[Dictionary] = []
	for v in _vehicles:
		var pos: Vector2 = v["pos"]
		var end_p: Vector2 = v["end"]
		var is_bus: bool = v["kind"] == "autobus_jelcz"

		if is_bus and int(v["lane"]) == 0 and int(v["stop_state"]) == 0:
			if pos.distance_to(BUS_STOP_POS) <= 4.0:
				v["pos"] = BUS_STOP_POS
				v["stop_state"] = 1
				v["stop_timer"] = 3.6
				if AudioManager != null:
					AudioManager.play_bus_stop()
				keep.append(v)
				continue

		if is_bus and int(v["stop_state"]) == 1:
			v["stop_timer"] = float(v["stop_timer"]) - delta
			if float(v["stop_timer"]) <= 0.0:
				v["stop_state"] = 2
			keep.append(v)
			continue

		var next_pos := pos.move_toward(end_p, float(v["speed"]) * delta)
		v["pos"] = next_pos
		if next_pos.distance_to(end_p) > 2.0:
			keep.append(v)
	_vehicles = keep

	# Ciężarówka dostawcza Star 200 podjeżdżająca pod sklep!
	if _truck_present:
		if _truck_pos.distance_to(DELIVERY_PARK_POS) > 1.5:
			_truck_pos = _truck_pos.move_toward(DELIVERY_PARK_POS, 34.0 * delta)
		elif not _truck_notified:
			_truck_notified = true
			delivery_truck_arrived.emit()

	queue_redraw()


func _draw() -> void:
	# Rysuj zaparkowaną / podjeżdżającą ciężarówkę dostawczą Star 200
	if _truck_present and _textures.has("star_delivery"):
		var t_tex: Texture2D = _textures["star_delivery"]
		draw_set_transform(_truck_pos, -0.42, Vector2(-0.82, 0.82))
		draw_texture(t_tex, -t_tex.get_size() * 0.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Rysuj ruch uliczny posortowany wg Y
	var ordered := _vehicles.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["pos"].y < b["pos"].y)
	for v in ordered:
		var kind: String = v["kind"]
		if not _textures.has(kind):
			continue
		var tex: Texture2D = _textures[kind]
		var pos: Vector2 = v["pos"]
		var dir: Vector2 = (v["end"] - v["start"]).normalized()
		var angle := dir.angle()
		var flip_x := 1.0
		if dir.x < 0.0:
			flip_x = -1.0
			angle = (-dir).angle()

		if kind == "autobus_jelcz":
			var doors_open := int(v["stop_state"]) == 1
			var src := Rect2(64 if doors_open else 0, 0, 64, 28)
			draw_set_transform(pos, angle, Vector2(0.85 * flip_x, 0.85))
			draw_texture_rect_region(tex, Rect2(-32, -18, 64, 28), src)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if doors_open:
				PixelArt.draw_text_centered(self, pos.x, pos.y - 18, "PRZYSTANEK", 6, Palette.AMBER_LAMP)
		else:
			draw_set_transform(pos, angle, Vector2(0.82 * flip_x, 0.82))
			draw_texture(tex, Vector2(-tex.get_width() * 0.5, -tex.get_height() * 0.65))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
