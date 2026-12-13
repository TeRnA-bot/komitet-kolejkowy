class_name TrafficSystem
extends Node2D
## Realistyczny system ruchu ulicznego z roku 1984 (v0.4 – mapa 1280 x 720).
## - 8 precyzyjnie skalibrowanych tras Path2D/Curve2D wyznaczonych ze wzorów jezdni.
## - Dedykowana trasa autobusowa (bus_lane_sw) z wjazdem w poszerzoną zatokę przystankową
##   — 100% kół na asfalcie (weryfikowane matematycznie na masce asfaltu!).
## - ZERO obracania płaskich sprite'ów (wyłącznie kierunkowe sprite'y 3/4 NE/SW/NW/SE).
## - Rzadki ruch 1984, autobusy Jelcz PR110 i Ikarus 280, dostawy pod Sklep mięsny,
##   służby wyłącznie przy wydarzeniach oraz furmanka konna na polnej drodze przy Targowisku.

signal delivery_truck_arrived(kind: String)
signal bus_arrived_at_stop(stop_pos: Vector2, bus_kind: String)
signal bus_departed_stop(bus_kind: String)
signal service_vehicle_arrived(kind: String, pos: Vector2)
signal service_vehicle_departed(kind: String)

const BUS_STOP_POINT := Vector2(585, 474)
const SHOP_DELIVERY_STOP := Vector2(872, 326)
const GARAGE_SERVICE_STOP := Vector2(360, 530)
const STREET_SERVICE_STOP := Vector2(705, 422)
const CART_REST_POINT := Vector2(1156, 612)

## Precyzyjne punkty środków pasów ruchu (zgodne ze wzorami generate_v04_estate_map.py!)
## Główna aleja: y_main(x) = 470 - 0.5*(x - 640); asfalt ±30 px; zatoka x=510..650 do -46 px.
const LANE_SW_PTS: Array[Vector2] = [
	Vector2(1310, 120),
	Vector2(1100, 225),
	Vector2(900, 325),
	Vector2(740, 405),
	Vector2(585, 482),
	Vector2(430, 560),
	Vector2(220, 665),
	Vector2(70, 740),
]

## Osobna trasa autobusowa z płynnym zjazdem w poszerzoną zatokę przystankową (x=510..650)
const BUS_LANE_SW_PTS: Array[Vector2] = [
	Vector2(1310, 120),
	Vector2(1100, 225),
	Vector2(900, 325),
	Vector2(740, 405),
	Vector2(660, 445),
	Vector2(620, 458),
	Vector2(585, 474),
	Vector2(545, 496),
	Vector2(500, 525),
	Vector2(430, 560),
	Vector2(220, 665),
	Vector2(70, 740),
]

const LANE_NE_PTS: Array[Vector2] = [
	Vector2(100, 755),
	Vector2(300, 655),
	Vector2(520, 545),
	Vector2(740, 435),
	Vector2(960, 325),
	Vector2(1160, 225),
	Vector2(1310, 150),
]

## Ulica poprzeczna NW <-> SE: y_cross(x) = 420 + 0.5*(x - 740); pasy ±12 px
const CROSS_SE_PTS: Array[Vector2] = [
	Vector2(-30, 47),
	Vector2(200, 162),
	Vector2(460, 292),
	Vector2(740, 432),
	Vector2(960, 542),
	Vector2(1180, 652),
	Vector2(1310, 717),
]

const CROSS_NW_PTS: Array[Vector2] = [
	Vector2(1310, 693),
	Vector2(1180, 628),
	Vector2(960, 518),
	Vector2(740, 408),
	Vector2(460, 268),
	Vector2(200, 138),
	Vector2(-30, 23),
]

## Zjazd dostawczy pod Sklep mięsny (zatoka x=835..915, y_main-44..y_main-16)
const DELIVERY_SHOP_PTS: Array[Vector2] = [
	Vector2(1310, 120),
	Vector2(1060, 245),
	Vector2(915, 317),
	Vector2(892, 322),
	Vector2(872, 326),
]

## Podjazd służb/śmieciarki MPO w drogę garażowo-warsztatową (y_garage = 575 + 0.5*(x-430))
const SERVICE_GARAGE_PTS: Array[Vector2] = [
	Vector2(1310, 120),
	Vector2(900, 325),
	Vector2(740, 405),
	Vector2(585, 482),
	Vector2(430, 560),
	Vector2(396, 548),
	Vector2(360, 530),
]

## Gruntowa droga obrzeżna przy Targowisku na obrzeżach (wyłącznie furmanka!)
const HORSE_CART_PTS: Array[Vector2] = [
	Vector2(930, 725),
	Vector2(1050, 665),
	Vector2(1156, 612),
	Vector2(1235, 572),
	Vector2(1315, 532),
]

const VEHICLE_SPECS := {
	"fiat126p": {"speed": 46.0, "frames": 1, "weight": 40, "role": "car", "sound": &"veh_maluch", "anchor_y": 21.0},
	"fiat125p": {"speed": 50.0, "frames": 1, "weight": 28, "role": "car", "sound": &"veh_fiat125p", "anchor_y": 24.0},
	"polonez": {"speed": 52.0, "frames": 1, "weight": 16, "role": "car", "sound": &"veh_polonez", "anchor_y": 24.0},
	"syrena": {"speed": 40.0, "frames": 1, "weight": 6, "role": "car", "sound": &"veh_syrena", "anchor_y": 24.0},
	"zuk": {"speed": 38.0, "frames": 1, "weight": 6, "role": "van", "sound": &"veh_zuk", "anchor_y": 28.0},
	"nysa": {"speed": 40.0, "frames": 1, "weight": 4, "role": "van", "sound": &"veh_nysa", "anchor_y": 28.0},
	"star200": {"speed": 32.0, "frames": 1, "weight": 0, "role": "delivery", "sound": &"veh_star", "anchor_y": 33.0},
	"jelcz_pr110": {"speed": 30.0, "frames": 2, "weight": 0, "role": "bus", "sound": &"veh_jelcz", "anchor_y": 40.0},
	"ikarus_280": {"speed": 28.0, "frames": 2, "weight": 0, "role": "bus", "sound": &"veh_ikarus", "anchor_y": 48.0},
	"nysa_mo": {"speed": 44.0, "frames": 2, "weight": 0, "role": "service", "sound": &"veh_nysa", "anchor_y": 28.0},
	"fiat125p_karetka": {"speed": 48.0, "frames": 2, "weight": 0, "role": "service", "sound": &"veh_fiat125p", "anchor_y": 24.0},
	"star_straz": {"speed": 36.0, "frames": 2, "weight": 0, "role": "service", "sound": &"veh_star", "anchor_y": 33.0},
	"smieciarka_mpo": {"speed": 26.0, "frames": 1, "weight": 0, "role": "service", "sound": &"veh_star", "anchor_y": 33.0},
	"horse_cart": {"speed": 15.0, "frames": 4, "weight": 0, "role": "cart", "sound": &"veh_horse_cart", "anchor_y": 35.0},
}

var _paths: Dictionary = {}
var _textures: Dictionary = {}
var _vehicles: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

var _car_spawn_timer := 6.0
var _bus_schedule_timer := 15.0
var _cart_cooldown := 55.0

var delivery_active := false
var _delivery_vehicle_ref: Dictionary = {}
var _delivery_kind := "zuk"

var time_traffic_mult := 1.0
var weather_speed_mult := 1.0
var headlights_alpha := 0.0
var traffic_density := 1
var debug_paths := false


func _ready() -> void:
	y_sort_enabled = true
	_rng.randomize()
	_build_paths()
	_load_directional_textures()
	_sync_density_setting()


func _build_paths() -> void:
	_create_path(&"lane_sw", LANE_SW_PTS)
	_create_path(&"bus_lane_sw", BUS_LANE_SW_PTS)
	_create_path(&"lane_ne", LANE_NE_PTS)
	_create_path(&"cross_se", CROSS_SE_PTS)
	_create_path(&"cross_nw", CROSS_NW_PTS)
	_create_path(&"delivery_shop", DELIVERY_SHOP_PTS)
	_create_path(&"service_garage", SERVICE_GARAGE_PTS)
	_create_path(&"horse_cart", HORSE_CART_PTS)


func _create_path(path_id: StringName, pts: Array[Vector2]) -> Path2D:
	var p := Path2D.new()
	p.name = "Path_%s" % String(path_id)
	var curve := Curve2D.new()
	for pt in pts:
		curve.add_point(pt)
	p.curve = curve
	add_child(p)
	_paths[path_id] = p
	return p


func _load_directional_textures() -> void:
	var dirs := ["ne", "sw", "nw", "se"]
	for model in VEHICLE_SPECS:
		for d in dirs:
			var key := "%s_%s" % [model, d]
			var path := "res://assets/sprites/vehicles/%s.png" % key
			if ResourceLoader.exists(path):
				_textures[key] = load(path) as Texture2D


func _sync_density_setting() -> void:
	if GameState != null and GameState.settings.has("traffic_density"):
		traffic_density = clampi(int(GameState.settings.get("traffic_density", 1)), 0, 2)


func set_environment_state(period_mult: float, weather_mult: float, lights_a: float) -> void:
	time_traffic_mult = clampf(period_mult, 0.25, 1.4)
	weather_speed_mult = clampf(weather_mult, 0.65, 1.0)
	headlights_alpha = clampf(lights_a, 0.0, 1.0)
	_sync_density_setting()


func set_delivery_active(active: bool, truck_kind: String = "zuk") -> void:
	delivery_active = active
	_delivery_kind = truck_kind if VEHICLE_SPECS.has(truck_kind) else "zuk"
	if active:
		if _delivery_vehicle_ref.is_empty() or not _vehicles.has(_delivery_vehicle_ref):
			_delivery_vehicle_ref = _spawn_on_path(_delivery_kind, &"delivery_shop", {
				"park_at_end": true,
				"park_timer": 9999.0,
				"notify_delivery": true,
			})
	else:
		if not _delivery_vehicle_ref.is_empty() and _vehicles.has(_delivery_vehicle_ref):
			_delivery_vehicle_ref["leaving"] = true
			_delivery_vehicle_ref["reverse_exit"] = true
			_delivery_vehicle_ref["park_timer"] = 0.0
		_delivery_vehicle_ref = {}


func spawn_service_vehicle(kind: String, stop_at_garage: bool = false, stay_seconds: float = 16.0) -> Dictionary:
	if not VEHICLE_SPECS.has(kind):
		return {}
	for v in _vehicles:
		if String(v.get("kind", "")) == kind:
			return v
	var path_id: StringName = &"service_garage" if stop_at_garage else &"lane_sw"
	var stop_pt := GARAGE_SERVICE_STOP if stop_at_garage else STREET_SERVICE_STOP
	var veh := _spawn_on_path(kind, path_id, {
		"stop_point": stop_pt,
		"stop_duration": stay_seconds,
		"park_at_end": stop_at_garage,
		"is_service": true,
		"beacon_on": kind in ["nysa_mo", "fiat125p_karetka", "star_straz"],
	})
	if AudioManager != null and AudioManager.has_method("play_service_arrival"):
		AudioManager.play_service_arrival(kind, stop_pt)
	return veh


func spawn_horse_cart() -> Dictionary:
	for v in _vehicles:
		if String(v.get("kind", "")) == "horse_cart":
			return v
	_cart_cooldown = _rng.randf_range(75.0, 125.0)
	return _spawn_on_path("horse_cart", &"horse_cart", {
		"stop_point": CART_REST_POINT,
		"stop_duration": _rng.randf_range(5.0, 9.0),
		"is_cart": true,
	})


func spawn_scheduled_bus(kind: String = "") -> Dictionary:
	for v in _vehicles:
		if String(v.get("role", "")) == "bus":
			return v
	var bus_kind := kind
	if bus_kind == "" or not VEHICLE_SPECS.has(bus_kind):
		bus_kind = "jelcz_pr110" if _rng.randf() < 0.65 else "ikarus_280"
	_bus_schedule_timer = _rng.randf_range(34.0, 50.0)
	return _spawn_on_path(bus_kind, &"bus_lane_sw", {
		"stop_point": BUS_STOP_POINT,
		"stop_duration": 4.4,
		"is_bus": true,
	})


func get_active_vehicles() -> Array[Dictionary]:
	return _vehicles


func get_active_regular_car_count() -> int:
	var c := 0
	for v in _vehicles:
		if bool(v.get("notify_delivery", false)):
			continue
		if String(v.get("role", "")) in ["car", "van"]:
			c += 1
	return c


func get_path_node(path_id: StringName) -> Path2D:
	return _paths.get(path_id) as Path2D


func is_vehicle_near(point: Vector2, radius: float = 42.0) -> bool:
	for v in _vehicles:
		var pos: Vector2 = v.get("pos", Vector2(-999, -999))
		if pos.distance_to(point) <= radius:
			return true
	return false


func has_bus_at_stop() -> bool:
	for v in _vehicles:
		if bool(v.get("is_bus", false)) and int(v.get("stop_state", 0)) == 1:
			return true
	return false


## Weryfikuje wszystkie trasy asfaltowe (w tym szerokość kół autobusu!) względem binarnej maski asfaltu.
func verify_asphalt_paths(mask_img: Image) -> Dictionary:
	var asphalt_ids: Array[StringName] = [
		&"lane_sw", &"bus_lane_sw", &"lane_ne", &"cross_se", &"cross_nw", &"delivery_shop", &"service_garage"
	]
	var total_samples := 0
	var off_asphalt := 0
	var details: Array[String] = []
	var mw := mask_img.get_width()
	var mh := mask_img.get_height()

	for pid in asphalt_ids:
		var p_node: Path2D = _paths.get(pid)
		if p_node == null:
			continue
		var curve := p_node.curve
		var clen := curve.get_baked_length()
		var wheel_half_w := 8.0 if pid == &"bus_lane_sw" else 6.0
		var steps := int(clen / 8.0)
		for i in range(steps + 1):
			var off := (float(i) / float(maxi(steps, 1))) * clen
			var pt := curve.sample_baked(off)
			if pt.x < 12.0 or pt.x >= mw - 12.0 or pt.y < 12.0 or pt.y >= mh - 12.0:
				continue
			# Sprawdź środek oraz lewą i prawą krawędź kół pojazdu!
			var look := curve.sample_baked(minf(off + 4.0, clen))
			var t := (look - pt).normalized()
			var perp := Vector2(-t.y, t.x)
			for side: float in [0.0, -wheel_half_w, wheel_half_w]:
				var sample_p: Vector2 = pt + perp * side
				var sx := clampi(int(round(sample_p.x)), 0, mw - 1)
				var sy := clampi(int(round(sample_p.y)), 0, mh - 1)
				total_samples += 1
				if mask_img.get_pixel(sx, sy).r < 0.5:
					off_asphalt += 1
					if details.size() < 12:
						details.append("%s @(%.0f,%.0f)" % [String(pid), sample_p.x, sample_p.y])
	return {
		"ok": off_asphalt == 0,
		"checked": total_samples,
		"total": total_samples,
		"off": off_asphalt,
		"off_samples": details,
		"details": details,
	}


func _pick_1984_car(allow_cross_only: bool = false) -> String:
	var total_w := 0
	var pool: Array[String] = []
	for k in VEHICLE_SPECS:
		var w := int(VEHICLE_SPECS[k].get("weight", 0))
		if w > 0:
			if allow_cross_only and not _textures.has("%s_nw" % k):
				continue
			total_w += w
			pool.append(k)
	if pool.is_empty():
		return "fiat126p"
	var roll := _rng.randi_range(1, maxi(total_w, 1))
	var acc := 0
	for k in pool:
		acc += int(VEHICLE_SPECS[k].get("weight", 0))
		if roll <= acc:
			return k
	return "fiat126p"


func _spawn_on_path(kind: String, path_id: StringName, opts: Dictionary = {}) -> Dictionary:
	var p_node: Path2D = _paths.get(path_id)
	if p_node == null or p_node.curve == null:
		return {}
	var spec: Dictionary = VEHICLE_SPECS.get(kind, VEHICLE_SPECS["fiat126p"])
	var curve := p_node.curve
	var total_len := curve.get_baked_length()
	var start_pos := curve.sample_baked(0.0)
	var next_pos := curve.sample_baked(minf(6.0, total_len))
	var dir_code := _dir_from_tangent(next_pos - start_pos, kind)

	var holder := Node2D.new()
	holder.name = "Veh_%s_%d" % [kind, _rng.randi() % 9999]
	holder.position = start_pos
	holder.rotation = 0.0

	var spr := Sprite2D.new()
	spr.name = "Sprite"
	spr.rotation = 0.0
	spr.centered = true
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frames := int(spec.get("frames", 1))
	spr.hframes = frames
	spr.frame = 0
	var tex := _get_texture(kind, dir_code)
	if tex != null:
		spr.texture = tex
		var anchor_y := float(spec.get("anchor_y", tex.get_height() * 0.78))
		spr.offset = Vector2(0.0, tex.get_height() * 0.5 - anchor_y)
	holder.add_child(spr)
	add_child(holder)

	var stop_offset := -1.0
	if opts.has("stop_point"):
		stop_offset = curve.get_closest_offset(opts["stop_point"])
	elif bool(opts.get("park_at_end", false)):
		stop_offset = maxf(0.0, total_len - 2.0)

	var entry := {
		"kind": kind,
		"role": String(spec.get("role", "car")),
		"path_id": path_id,
		"curve": curve,
		"length": total_len,
		"offset": 0.0,
		"pos": start_pos,
		"tangent": (next_pos - start_pos).normalized(),
		"dir_code": dir_code,
		"speed": float(spec.get("speed", 40.0)),
		"frames": frames,
		"node": holder,
		"sprite": spr,
		"stop_offset": stop_offset,
		"stop_duration": float(opts.get("stop_duration", 0.0)),
		"stop_state": 0,
		"stop_timer": 0.0,
		"park_at_end": bool(opts.get("park_at_end", false)),
		"reverse_exit": false,
		"is_bus": bool(opts.get("is_bus", false)),
		"is_service": bool(opts.get("is_service", false)),
		"is_cart": bool(opts.get("is_cart", false)),
		"beacon_on": bool(opts.get("beacon_on", false)),
		"notify_delivery": bool(opts.get("notify_delivery", false)),
		"notified": false,
		"anim_t": 0.0,
		"sound_id": spec.get("sound", &"veh_maluch"),
		"sound_played": false,
		"step_sfx_timer": 0.4,
	}
	_vehicles.append(entry)
	return entry


func _get_texture(kind: String, dir_code: String) -> Texture2D:
	var key := "%s_%s" % [kind, dir_code]
	if _textures.has(key):
		return _textures[key] as Texture2D
	var alt := "sw" if dir_code in ["sw", "nw"] else "ne"
	return _textures.get("%s_%s" % [kind, alt], null) as Texture2D


func _dir_from_tangent(t: Vector2, kind: String) -> String:
	var raw := "sw"
	if t.x >= 0.0 and t.y < 0.0:
		raw = "ne"
	elif t.x < 0.0 and t.y >= 0.0:
		raw = "sw"
	elif t.x < 0.0 and t.y < 0.0:
		raw = "nw"
	else:
		raw = "se"
	if _textures.has("%s_%s" % [kind, raw]):
		return raw
	return "ne" if t.x >= 0.0 else "sw"


func _process(delta: float) -> void:
	_update_spawners(delta)
	_update_vehicles(delta)
	if debug_paths or headlights_alpha > 0.15:
		queue_redraw()


func _update_spawners(delta: float) -> void:
	var density_mult := 0.55 if traffic_density == 0 else (1.0 if traffic_density == 1 else 1.65)
	var max_cars := 1 if traffic_density == 0 else (2 if traffic_density == 1 else 3)
	var rate := density_mult * time_traffic_mult

	_car_spawn_timer -= delta * rate
	if _car_spawn_timer <= 0.0:
		if get_active_regular_car_count() < max_cars:
			var roll := _rng.randf()
			var lane_id: StringName = &"lane_sw" if roll < 0.4 else (&"lane_ne" if roll < 0.8 else (&"cross_se" if roll < 0.9 else &"cross_nw"))
			var cross_only := lane_id in [&"cross_se", &"cross_nw"]
			if _lane_entry_clear(lane_id, 110.0):
				_spawn_on_path(_pick_1984_car(cross_only), lane_id)
		var base_min := 13.0 if traffic_density <= 1 else 7.5
		var base_max := 24.0 if traffic_density <= 1 else 14.0
		_car_spawn_timer = _rng.randf_range(base_min, base_max)

	_bus_schedule_timer -= delta * maxf(0.45, time_traffic_mult)
	if _bus_schedule_timer <= 0.0 and _lane_entry_clear(&"bus_lane_sw", 140.0):
		spawn_scheduled_bus()

	if headlights_alpha < 0.5 and weather_speed_mult >= 0.8:
		_cart_cooldown -= delta
		if _cart_cooldown <= 0.0:
			spawn_horse_cart()


func _lane_entry_clear(path_id: StringName, min_dist: float) -> bool:
	var p_node: Path2D = _paths.get(path_id)
	if p_node == null:
		return false
	var entry_pt := p_node.curve.sample_baked(0.0)
	for v in _vehicles:
		if (v["pos"] as Vector2).distance_to(entry_pt) < min_dist:
			return false
	return true


func _update_vehicles(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for v in _vehicles:
		var holder: Node2D = v["node"]
		var spr: Sprite2D = v["sprite"]
		var curve: Curve2D = v["curve"]
		var total_len: float = v["length"]
		var offset: float = v["offset"]
		var speed: float = float(v["speed"]) * weather_speed_mult
		v["anim_t"] = float(v["anim_t"]) + delta

		if bool(v["beacon_on"]) and int(v["frames"]) == 2:
			spr.frame = 1 if fmod(float(v["anim_t"]), 0.5) < 0.25 else 0

		var stop_off: float = float(v["stop_offset"])
		var stop_state: int = int(v["stop_state"])
		if stop_state == 0 and stop_off >= 0.0 and offset >= stop_off:
			offset = stop_off
			v["offset"] = offset
			v["stop_state"] = 1
			v["stop_timer"] = float(v["stop_duration"])
			if bool(v["is_bus"]):
				spr.frame = 1
				bus_arrived_at_stop.emit(v["pos"], v["kind"])
				if AudioManager != null:
					AudioManager.play_bus_stop()
			elif bool(v["notify_delivery"]) and not bool(v["notified"]):
				v["notified"] = true
				delivery_truck_arrived.emit(v["kind"])
			elif bool(v["is_service"]):
				service_vehicle_arrived.emit(v["kind"], v["pos"])
			keep.append(v)
			continue

		if stop_state == 1:
			if bool(v["park_at_end"]) and not bool(v.get("leaving", false)) and bool(v["notify_delivery"]):
				keep.append(v)
				continue
			v["stop_timer"] = float(v["stop_timer"]) - delta
			if float(v["stop_timer"]) <= 0.0:
				v["stop_state"] = 2
				if bool(v["is_bus"]):
					spr.frame = 0
					bus_departed_stop.emit(v["kind"])
				elif bool(v["is_service"]) and bool(v["park_at_end"]):
					v["reverse_exit"] = true
			keep.append(v)
			continue

		# Bezpieczny odstęp za innym pojazdem przed sobą
		var blocked := false
		if not bool(v["reverse_exit"]):
			var my_pos: Vector2 = v["pos"]
			var my_dir: Vector2 = v["tangent"]
			for other in _vehicles:
				if other == v:
					continue
				var rel: Vector2 = (other["pos"] as Vector2) - my_pos
				var dist := rel.length()
				var min_gap := 92.0 if (bool(v["is_bus"]) or bool(other["is_bus"])) else 62.0
				if dist < min_gap and rel.normalized().dot(my_dir) > 0.65:
					blocked = true
					break
		if blocked:
			keep.append(v)
			continue

		if stop_state == 0 and stop_off >= 0.0:
			var rem := stop_off - offset
			if rem > 0.0 and rem < 44.0:
				speed *= clampf(rem / 44.0, 0.32, 1.0)

		var step := speed * delta
		offset += -step * 0.72 if bool(v["reverse_exit"]) else step
		v["offset"] = offset

		if (not bool(v["reverse_exit"]) and offset >= total_len) or (bool(v["reverse_exit"]) and offset <= 0.0):
			if bool(v["is_service"]):
				service_vehicle_departed.emit(v["kind"])
			holder.queue_free()
			continue

		var new_pos := curve.sample_baked(clampf(offset, 0.0, total_len))
		var look_off := clampf(offset + (-4.0 if bool(v["reverse_exit"]) else 4.0), 0.0, total_len)
		var tangent := curve.sample_baked(look_off) - new_pos
		if tangent.length_squared() > 0.001:
			v["tangent"] = tangent.normalized()
			if not bool(v["reverse_exit"]):
				var new_dir := _dir_from_tangent(tangent, v["kind"])
				if new_dir != String(v["dir_code"]):
					v["dir_code"] = new_dir
					var new_tex := _get_texture(v["kind"], new_dir)
					if new_tex != null:
						spr.texture = new_tex
		v["pos"] = new_pos
		holder.position = new_pos.round()
		holder.rotation = 0.0
		spr.rotation = 0.0

		if bool(v["is_cart"]) and int(v["frames"]) == 4:
			spr.frame = int(float(v["anim_t"]) * 5.2) % 4
			v["step_sfx_timer"] = float(v["step_sfx_timer"]) - delta
			if float(v["step_sfx_timer"]) <= 0.0:
				v["step_sfx_timer"] = 2.8
				if AudioManager != null and AudioManager.has_method("play_vehicle_pass"):
					AudioManager.play_vehicle_pass(&"veh_horse_cart", new_pos)

		if not bool(v["sound_played"]) and not bool(v["is_cart"]) and new_pos.x > 80.0 and new_pos.x < 1200.0 and new_pos.y > 60.0 and new_pos.y < 680.0:
			v["sound_played"] = true
			if AudioManager != null and AudioManager.has_method("play_vehicle_pass"):
				AudioManager.play_vehicle_pass(v["sound_id"], new_pos)

		keep.append(v)

	_vehicles = keep


func _draw() -> void:
	if headlights_alpha > 0.15:
		for v in _vehicles:
			if bool(v["is_cart"]):
				continue
			var pos: Vector2 = v["pos"]
			var t: Vector2 = v["tangent"]
			var perp := Vector2(-t.y, t.x)
			var head_start := pos + t * 14.0
			var head_end := pos + t * 40.0
			var poly := PackedVector2Array([
				head_start - perp * 4.0,
				head_start + perp * 4.0,
				head_end + perp * 11.0,
				head_end - perp * 11.0,
			])
			draw_colored_polygon(poly, Color(1.0, 0.92, 0.65, 0.18 * headlights_alpha))
	if debug_paths:
		draw_debug_on(self)


func draw_debug_on(canvas: CanvasItem) -> void:
	var colors := {
		&"lane_sw": Color(0.25, 0.85, 1.0, 0.85),
		&"bus_lane_sw": Color(1.0, 0.55, 0.20, 0.95),
		&"lane_ne": Color(0.35, 1.0, 0.55, 0.85),
		&"cross_se": Color(0.55, 0.80, 1.0, 0.75),
		&"cross_nw": Color(0.65, 1.0, 0.75, 0.75),
		&"delivery_shop": Color(1.0, 0.82, 0.25, 0.90),
		&"service_garage": Color(0.95, 0.35, 0.35, 0.85),
		&"horse_cart": Color(0.82, 0.62, 0.35, 0.95),
	}
	for pid in _paths:
		var p_node: Path2D = _paths[pid]
		var pts := p_node.curve.get_baked_points()
		var col: Color = colors.get(pid, Color.WHITE)
		if pts.size() >= 2:
			canvas.draw_polyline(pts, col, 1.5)
		for i in range(p_node.curve.point_count):
			canvas.draw_circle(p_node.curve.get_point_position(i), 2.5, col)

	for pt_info in [
		[BUS_STOP_POINT, "PRZYSTANEK AUTOBUSOWY"],
		[SHOP_DELIVERY_STOP, "ZATOKA DOSTAWCZA"],
		[GARAGE_SERVICE_STOP, "POSTÓJ SŁUŻB"],
		[CART_REST_POINT, "POSTÓJ FURMANKI"],
	]:
		var pt: Vector2 = pt_info[0]
		canvas.draw_rect(Rect2(pt.x - 5, pt.y - 5, 10, 10), Color(1.0, 0.85, 0.2, 0.95), false, 1.0)
		PixelArt.draw_text_centered(canvas, pt.x, pt.y - 8, pt_info[1], 6, Color(1.0, 0.9, 0.3))

	for v in _vehicles:
		var pos: Vector2 = v["pos"]
		var t: Vector2 = v["tangent"]
		canvas.draw_line(pos, pos + t * 24.0, Color.YELLOW, 1.5)
		PixelArt.draw_text_centered(canvas, pos.x, pos.y - 26, "%s[%s]" % [v["kind"], String(v["dir_code"]).to_upper()], 6, Color.WHITE)
