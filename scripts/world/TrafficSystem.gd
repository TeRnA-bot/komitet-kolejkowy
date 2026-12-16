class_name TrafficSystem
extends Node2D
## Realistyczny system ruchu ulicznego z 1984 roku (v0.6 – mapa 2048 × 1138, układ A+C).
## - 16 modeli pojazdów 1984 (Fiat 126p, Fiat 125p, Polonez, rzadka Syrena 105, Żuk A07,
##   Nysa 522, Star 200, Jelcz PR110, Ikarus 280, rzadki Jelcz 043 „Ogórek”, Fiat 125p MO,
##   Nysa MO, Karetka Nysa, Straż Star 200, Śmieciarka, Żuk techniczny oraz furmanka konna).
## - Wszystkie ścieżki Path2D/Curve2D skalibrowane dokładnie w pasach asfaltu nowej mapy
##   (weryfikowane obiektywnym testem verify_asphalt_paths() na road_mask_2048x1138.png!).
## - ZERO obracania płaskich sprite'ów (rotation == 0.0) i realistycznie rzadki ruch.

signal delivery_truck_arrived(kind: String)
signal bus_arrived_at_stop(stop_pos: Vector2, bus_kind: String)
signal bus_departed_stop(bus_kind: String)
signal service_vehicle_arrived(kind: String, pos: Vector2)
signal service_vehicle_departed(kind: String)

const BUS_STOP_POINT := Vector2(812, 868)        # Dokładnie przy wiacie przystankowej (górny pas głównej alei!)
const BUS_STOP_SHOP_POINT := Vector2(440, 776)   # Przystanek naprzeciwko Pewexu / PSS Społem (dolny pas SE!)
const SHOP_DELIVERY_STOP := Vector2(472, 753)    # Postój dostawczy przed PSS Społem / Pewexem!
const GARAGE_SERVICE_STOP := Vector2(1182, 994)  # Postój służb przy Garażach osiedlowych!
const STREET_SERVICE_STOP := Vector2(960, 918)   # Skrzyżowanie główne / Centralny czworobok!
const CLINIC_SERVICE_STOP := Vector2(1615, 526)  # Podjazd przy Przychodni rejonowej i Kotłowni!
const CART_REST_POINT := Vector2(1862, 1015)     # Postój rzadkiej furmanki przy dolnej drodze wylotowej!

## Główna aleja NW <-> SE: y_axis(x) = 610 + 0.339 * x (bezpieczny asfalt ±39 px)
## Prawy pas w stronę SE (od Pewexu w dół w prawo — idealny kierunek sprite'ów SE z planszy!)
const LANE_SE_PTS: Array[Vector2] = [
	Vector2(18, 633),
	Vector2(360, 749),
	Vector2(720, 871),
	Vector2(1060, 986),
	Vector2(1380, 1095),
	Vector2(1488, 1131),
]

## Prawy pas w stronę NW (w górę w lewo — obok Garaży, Przystanku, Kiosku Ruchu, PSS Społem i Pewexu!)
const LANE_NW_PTS: Array[Vector2] = [
	Vector2(1548, 1118),
	Vector2(1240, 1013),
	Vector2(960, 918),
	Vector2(812, 868),
	Vector2(540, 776),
	Vector2(260, 681),
	Vector2(18, 599),
]

## Dedykowana trasa autobusowa NW (zatrzymanie dokładnie przy wiacie przystankowej!)
const BUS_LANE_NW_PTS: Array[Vector2] = [
	Vector2(1548, 1118),
	Vector2(1240, 1013),
	Vector2(960, 918),
	Vector2(812, 868),
	Vector2(540, 776),
	Vector2(260, 681),
	Vector2(18, 599),
]

## Dedykowana trasa autobusowa SE (autobusy jadące w stronę SE — kierunek SE wprost z planszy!)
const BUS_LANE_SE_PTS: Array[Vector2] = [
	Vector2(18, 633),
	Vector2(440, 776),
	Vector2(780, 891),
	Vector2(1140, 1013),
	Vector2(1488, 1131),
]

## Ulica poprzeczna SW -> NE (od Targowiska przez skrzyżowanie obok Bloku 14 i Bloku 16 pod Kotłownię!)
const CROSS_NE_PTS: Array[Vector2] = [
	Vector2(638, 1132),
	Vector2(968, 938),
	Vector2(1288, 735),
	Vector2(1615, 526),
	Vector2(1670, 496),
	Vector2(2028, 360),
]

## Ulica poprzeczna NE -> SW (od Kotłowni i Przychodni w dół w lewo przez skrzyżowanie!)
const CROSS_SW_PTS: Array[Vector2] = [
	Vector2(2028, 340),
	Vector2(1655, 476),
	Vector2(1278, 716),
	Vector2(952, 920),
	Vector2(614, 1126),
]

## Trasa dostawcza pod PSS Społem / Pewex (zatrzymuje się na prawym skraju jezdni przed pawilonem!)
const DELIVERY_SHOP_PTS: Array[Vector2] = [
	Vector2(1548, 1118),
	Vector2(1200, 1000),
	Vector2(860, 884),
	Vector2(620, 803),
	Vector2(472, 753),
]

## Podjazd służb pod Garaże osiedlowe (Nysa MO / Fiat 125p MO / Śmieciarka / Żuk techniczny)
const SERVICE_GARAGE_PTS: Array[Vector2] = [
	Vector2(1548, 1118),
	Vector2(1340, 1047),
	Vector2(1182, 994),
]

## Podjazd służb pod Przychodnię rejonową i Kotłownię (Karetka Nysa / Straż Star 200)
const SERVICE_CLINIC_PTS: Array[Vector2] = [
	Vector2(638, 1132),
	Vector2(968, 938),
	Vector2(1288, 735),
	Vector2(1615, 526),
]

## Obrzeżna droga w prawym dolnym rogu dla bardzo rzadkiej furmanki konnej
const HORSE_CART_PTS: Array[Vector2] = [
	Vector2(1688, 1128),
	Vector2(1780, 1068),
	Vector2(1862, 1015),
	Vector2(1960, 952),
	Vector2(2032, 906),
]

## Wspólna skala świata v1.0 (Sekcja 4.1 — proporcje względem Fiata 126p = 36 px [1.0×] i Człowieka = 27 px):
## Fiat 126p 1.0× (36 px) · Syrena/125p 1.4× (50 px) · Polonez/Żuk 1.5× (54 px) · Nysa 1.6× (58 px)
## Star 200 2.4× (86 px) · Jelcz 043 3.6× (130 px) · Jelcz PR110 4.0× (144 px) · Ikarus 280 5.4× (194 px)!
const HUMAN_REF_HEIGHT_PX := 27.0
const VEHICLE_SPECS := {
	"fiat126p":         {"sub": "cars",       "file": "fiat126p",       "speed": 62.0, "frames": 1, "weight": 40, "role": "car",      "sound": &"veh_maluch",    "anchor_y": 33.0, "real_m": 3.05,  "target_len_px": 36.0},
	"syrena":           {"sub": "cars",       "file": "syrena105",      "speed": 54.0, "frames": 1, "weight": 6,  "role": "car",      "sound": &"veh_syrena",    "anchor_y": 38.0, "real_m": 4.04,  "target_len_px": 50.0},
	"fiat125p":         {"sub": "cars",       "file": "fiat125p",       "speed": 68.0, "frames": 1, "weight": 28, "role": "car",      "sound": &"veh_fiat125p",  "anchor_y": 38.0, "real_m": 4.23,  "target_len_px": 50.0},
	"polonez":          {"sub": "cars",       "file": "polonez",        "speed": 70.0, "frames": 1, "weight": 15, "role": "car",      "sound": &"veh_polonez",   "anchor_y": 38.0, "real_m": 4.27,  "target_len_px": 54.0},
	"zuk":              {"sub": "vans",       "file": "zuk_a07",        "speed": 52.0, "frames": 1, "weight": 6,  "role": "van",      "sound": &"veh_zuk",       "anchor_y": 44.0, "real_m": 4.31,  "target_len_px": 54.0},
	"nysa":             {"sub": "vans",       "file": "nysa_522",       "speed": 54.0, "frames": 1, "weight": 5,  "role": "van",      "sound": &"veh_nysa",      "anchor_y": 44.0, "real_m": 4.50,  "target_len_px": 58.0},
	"star200":          {"sub": "vans",       "file": "star_200",       "speed": 44.0, "frames": 1, "weight": 0,  "role": "delivery", "sound": &"veh_star",      "anchor_y": 50.0, "real_m": 6.65,  "target_len_px": 86.0},
	"jelcz_ogorek":     {"sub": "buses",      "file": "jelcz_ogorek",   "speed": 38.0, "frames": 1, "weight": 0,  "role": "bus",      "sound": &"veh_jelcz",     "anchor_y": 58.0, "real_m": 10.87, "target_len_px": 130.0},
	"jelcz_pr110":      {"sub": "buses",      "file": "jelcz_pr110",    "speed": 42.0, "frames": 1, "weight": 0,  "role": "bus",      "sound": &"veh_jelcz",     "anchor_y": 58.0, "real_m": 12.00, "target_len_px": 144.0},
	"ikarus_280":       {"sub": "buses",      "file": "ikarus_280",     "speed": 38.0, "frames": 1, "weight": 0,  "role": "bus",      "sound": &"veh_ikarus",    "anchor_y": 64.0, "real_m": 16.50, "target_len_px": 194.0},
	"fiat125p_mo":      {"sub": "services",   "file": "fiat125p_mo",    "speed": 64.0, "frames": 1, "weight": 0,  "role": "service",  "sound": &"veh_fiat125p",  "anchor_y": 38.0, "real_m": 4.23,  "target_len_px": 50.0},
	"nysa_mo":          {"sub": "services",   "file": "nysa_mo",        "speed": 58.0, "frames": 1, "weight": 0,  "role": "service",  "sound": &"veh_nysa",      "anchor_y": 44.0, "real_m": 4.50,  "target_len_px": 58.0},
	"fiat125p_karetka": {"sub": "services",   "file": "nysa_karetka",   "speed": 64.0, "frames": 1, "weight": 0,  "role": "service",  "sound": &"veh_nysa",      "anchor_y": 44.0, "real_m": 4.50,  "target_len_px": 58.0},
	"star_straz":       {"sub": "services",   "file": "star_straz",     "speed": 50.0, "frames": 1, "weight": 0,  "role": "service",  "sound": &"veh_star",      "anchor_y": 50.0, "real_m": 6.80,  "target_len_px": 88.0},
	"smieciarka_mpo":   {"sub": "services",   "file": "smieciarka_mpo", "speed": 38.0, "frames": 1, "weight": 0,  "role": "service",  "sound": &"veh_star",      "anchor_y": 50.0, "real_m": 6.70,  "target_len_px": 86.0},
	"zuk_techniczny":   {"sub": "services",   "file": "zuk_techniczny", "speed": 50.0, "frames": 1, "weight": 0,  "role": "service",  "sound": &"veh_zuk",       "anchor_y": 44.0, "real_m": 4.31,  "target_len_px": 54.0},
	"horse_cart":       {"sub": "horse_cart", "file": "horse_cart",     "speed": 22.0, "frames": 4, "weight": 0,  "role": "cart",     "sound": &"veh_horse_cart","anchor_y": 36.0, "real_m": 4.80,  "target_len_px": 68.0},
}

static var _content_width_cache: Dictionary = {}


## Oblicza skalę na podstawie RZECZYWISTYCH pikseli zawartości sprite'a (get_used_rect), a nie samego rozmiaru PNG!
static func compute_sprite_scale(kind: String, tex: Texture2D, frames: int) -> float:
	if tex == null:
		return 1.0
	var spec: Dictionary = VEHICLE_SPECS.get(kind, VEHICLE_SPECS["fiat126p"])
	var target_len := float(spec.get("target_len_px", 54.0))
	var cache_key := "%s|%d|%d" % [tex.resource_path, tex.get_rid().get_id(), frames]
	var used_w := 0.0
	if _content_width_cache.has(cache_key):
		used_w = float(_content_width_cache[cache_key])
	else:
		var frame_w := maxf(1.0, float(tex.get_width()) / float(maxi(1, frames)))
		used_w = frame_w
		var img := tex.get_image()
		if img != null and not img.is_empty():
			if frames <= 1:
				var ur := img.get_used_rect()
				if ur.size.x > 8:
					used_w = float(ur.size.x)
			else:
				var sub := img.get_region(Rect2i(0, 0, int(frame_w), img.get_height()))
				var ur := sub.get_used_rect()
				if ur.size.x > 8:
					used_w = float(ur.size.x)
		_content_width_cache[cache_key] = used_w
	return target_len / maxf(1.0, used_w)


static func verify_scale_hierarchy() -> Dictionary:
	var order := ["fiat126p", "syrena", "fiat125p", "polonez", "zuk", "nysa", "star200", "jelcz_ogorek", "jelcz_pr110", "ikarus_280"]
	var lengths: Dictionary = {}
	var prev := 0.0
	var ok := true
	for k in order:
		var l := float(VEHICLE_SPECS[k]["target_len_px"])
		lengths[k] = l
		if l < prev:
			ok = false
		prev = l
	var bus_ratio := float(lengths["jelcz_pr110"]) / maxf(1.0, float(lengths["fiat126p"]))
	var ikarus_ratio := float(lengths["ikarus_280"]) / maxf(1.0, float(lengths["fiat126p"]))
	if bus_ratio < 3.9 or ikarus_ratio < 5.2:
		ok = false
	return {
		"ok": ok,
		"bus_vs_maluch": bus_ratio,
		"ikarus_vs_maluch": ikarus_ratio,
		"lengths": lengths,
	}

var _paths: Dictionary = {}
var _textures: Dictionary = {}
var _vehicles: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

var _car_spawn_timer := 6.0
var _bus_schedule_timer := 14.0
var _cart_cooldown := 65.0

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
	_create_path(&"lane_se", LANE_SE_PTS)
	_create_path(&"lane_nw", LANE_NW_PTS)
	_create_path(&"bus_lane_nw", BUS_LANE_NW_PTS)
	_create_path(&"bus_lane_se", BUS_LANE_SE_PTS)
	_create_path(&"cross_ne", CROSS_NE_PTS)
	_create_path(&"cross_sw", CROSS_SW_PTS)
	_create_path(&"delivery_shop", DELIVERY_SHOP_PTS)
	_create_path(&"service_garage", SERVICE_GARAGE_PTS)
	_create_path(&"service_clinic", SERVICE_CLINIC_PTS)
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
	var dirs := ["se", "sw", "nw", "ne"]
	for model in VEHICLE_SPECS:
		var spec: Dictionary = VEHICLE_SPECS[model]
		var sub: String = spec["sub"]
		var fname: String = spec["file"]
		for d in dirs:
			var key := "%s_%s" % [model, d]
			var v06_path := "res://assets/vehicles/%s/%s_%s.png" % [sub, fname, d]
			var legacy_path := "res://assets/sprites/vehicles/%s_%s.png" % [model, d]
			if ResourceLoader.exists(v06_path):
				_textures[key] = load(v06_path) as Texture2D
			elif ResourceLoader.exists(legacy_path):
				_textures[key] = load(legacy_path) as Texture2D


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
	var path_id: StringName = &"service_garage" if stop_at_garage else (&"service_clinic" if kind in ["fiat125p_karetka", "star_straz"] else &"lane_nw")
	var stop_pt := GARAGE_SERVICE_STOP if stop_at_garage else (CLINIC_SERVICE_STOP if path_id == &"service_clinic" else STREET_SERVICE_STOP)
	var veh := _spawn_on_path(kind, path_id, {
		"stop_point": stop_pt,
		"stop_duration": stay_seconds,
		"park_at_end": (path_id == &"service_garage" or path_id == &"service_clinic"),
		"is_service": true,
		"beacon_on": kind in ["fiat125p_mo", "nysa_mo", "fiat125p_karetka", "star_straz", "zuk_techniczny"],
	})
	if not veh.is_empty() and AudioManager != null and AudioManager.has_method("play_service_arrival"):
		AudioManager.play_service_arrival(kind, veh["pos"])
	return veh


func spawn_scheduled_bus(force_kind: String = "", use_se_lane: bool = false) -> Dictionary:
	for v in _vehicles:
		if String(v.get("role", "")) == "bus":
			return v
	var chosen := force_kind
	if chosen == "" or not VEHICLE_SPECS.has(chosen):
		var roll := _rng.randf()
		if roll < 0.18:
			chosen = "jelcz_ogorek"   # Rzadki regionalny Jelcz 043 „Ogórek”!
		elif roll < 0.56:
			chosen = "ikarus_280"
		else:
			chosen = "jelcz_pr110"
	var pid: StringName = &"bus_lane_se" if use_se_lane else &"bus_lane_nw"
	var stop_pt := BUS_STOP_SHOP_POINT if use_se_lane else BUS_STOP_POINT
	_bus_schedule_timer = _rng.randf_range(34.0, 52.0)
	return _spawn_on_path(chosen, pid, {
		"stop_point": stop_pt,
		"stop_duration": 5.5,
		"is_bus": true,
	})


func spawn_horse_cart() -> Dictionary:
	for v in _vehicles:
		if String(v.get("kind", "")) == "horse_cart":
			return v
	_cart_cooldown = _rng.randf_range(75.0, 125.0)
	return _spawn_on_path("horse_cart", &"horse_cart", {
		"stop_point": CART_REST_POINT,
		"stop_duration": 5.0,
		"is_cart": true,
	})


func get_active_vehicles() -> Array[Dictionary]:
	return _vehicles


func get_active_regular_car_count() -> int:
	var c := 0
	for v in _vehicles:
		if bool(v.get("notify_delivery", false)):
			continue
		var r := String(v.get("role", ""))
		if r == "car" or r == "van":
			c += 1
	return c


func is_bus_stopped_at_station() -> bool:
	for v in _vehicles:
		if bool(v.get("is_bus", false)) and int(v.get("stop_state", 0)) == 1:
			return true
	return false


func is_vehicle_near(point: Vector2, radius: float = 52.0) -> bool:
	for v in _vehicles:
		if (v["pos"] as Vector2).distance_to(point) <= radius:
			return true
	return false


func get_path_node(path_id: StringName) -> Path2D:
	return _paths.get(path_id) as Path2D


## Twarda, obiektywna weryfikacja na masce asfaltu 2048×1138:
## sprawdza KAŻDY punkt wszystkich tras asfaltowych + szerokość kół autobusu i aut!
func verify_asphalt_paths(mask_img: Image) -> Dictionary:
	var mw := mask_img.get_width()
	var mh := mask_img.get_height()
	var total_samples := 0
	var off_asphalt := 0
	var details: Array[String] = []
	var asphalt_paths: Array[StringName] = [
		&"lane_se", &"lane_nw", &"bus_lane_nw", &"bus_lane_se",
		&"cross_ne", &"cross_sw", &"delivery_shop", &"service_garage", &"service_clinic",
	]
	for pid in asphalt_paths:
		var p_node: Path2D = _paths.get(pid)
		if p_node == null:
			continue
		var curve := p_node.curve
		var clen := curve.get_baked_length()
		var is_bus_path := pid in [&"bus_lane_nw", &"bus_lane_se"]
		var wheel_half_w := 12.0 if is_bus_path else 8.0
		var axle_half_l := 14.0 if is_bus_path else 9.0
		var steps := int(clen / 10.0)
		for i in range(steps + 1):
			var off := (float(i) / float(maxi(steps, 1))) * clen
			var pt := curve.sample_baked(off)
			if pt.x < 24.0 or pt.x >= mw - 24.0 or pt.y < 24.0 or pt.y >= mh - 24.0:
				continue
			var look := curve.sample_baked(minf(off + 4.0, clen))
			var t := (look - pt).normalized()
			var perp := Vector2(-t.y, t.x)
			# Sprawdzamy pełny obrys podwozia pojazdu (środek + 4 koła: przód/tył × lewo/prawo!)
			var footprint := [
				Vector2.ZERO,
				perp * -wheel_half_w + t * axle_half_l,
				perp * wheel_half_w + t * axle_half_l,
				perp * -wheel_half_w - t * axle_half_l,
				perp * wheel_half_w - t * axle_half_l,
			]
			for fp in footprint:
				var sample_p: Vector2 = pt + (fp as Vector2)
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


func _pick_1984_car() -> String:
	var total_w := 0
	var pool: Array[String] = []
	for k in VEHICLE_SPECS:
		var w := int(VEHICLE_SPECS[k].get("weight", 0))
		if w > 0:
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
	var next_pos := curve.sample_baked(minf(8.0, total_len))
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
	var tex := _get_texture(kind, dir_code)
	if tex != null:
		# Bezpieczne dopasowanie hframes do faktycznej proporcji tekstury!
		if frames == 2 and tex.get_width() < tex.get_height() * 2.2:
			frames = 1
		spr.hframes = frames
		spr.frame = 0
		spr.texture = tex
		var s := compute_sprite_scale(kind, tex, frames)
		spr.scale = Vector2(s, s)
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
		"speed": float(spec.get("speed", 56.0)),
		"frames": frames,
		"node": holder,
		"sprite": spr,
		"stop_offset": stop_offset,
		"stop_state": 0,
		"stop_timer": 0.0,
		"stop_duration": float(opts.get("stop_duration", 4.5)),
		"park_at_end": bool(opts.get("park_at_end", false)),
		"park_timer": float(opts.get("park_timer", 0.0)),
		"leaving": false,
		"reverse_exit": false,
		"is_bus": bool(opts.get("is_bus", false)),
		"is_service": bool(opts.get("is_service", false)),
		"is_cart": bool(opts.get("is_cart", false)),
		"notify_delivery": bool(opts.get("notify_delivery", false)),
		"notified": false,
		"beacon_on": bool(opts.get("beacon_on", false)),
		"sound_id": spec.get("sound", &"veh_maluch"),
		"sound_played": false,
		"anim_t": 0.0,
		"step_sfx_timer": 1.2,
	}
	_vehicles.append(entry)
	return entry


func _get_texture(kind: String, dir_code: String) -> Texture2D:
	var key := "%s_%s" % [kind, dir_code]
	if _textures.has(key):
		return _textures[key]
	var fallback := "%s_se" % kind
	return _textures.get(fallback) as Texture2D


func _dir_from_tangent(t: Vector2, kind: String) -> String:
	var raw := "se"
	if t.x >= 0.0 and t.y >= 0.0:
		raw = "se"
	elif t.x < 0.0 and t.y >= 0.0:
		raw = "sw"
	elif t.x < 0.0 and t.y < 0.0:
		raw = "nw"
	else:
		raw = "ne"
	if _textures.has("%s_%s" % [kind, raw]):
		return raw
	return "se" if t.x >= 0.0 else "sw"


func _process(delta: float) -> void:
	_update_spawners(delta)
	_update_vehicles(delta)
	if debug_paths or headlights_alpha > 0.15 or _has_active_beacon():
		queue_redraw()


func _has_active_beacon() -> bool:
	for v in _vehicles:
		if bool(v.get("beacon_on", false)):
			return true
	return false


func _update_spawners(delta: float) -> void:
	var density_mult := 0.55 if traffic_density == 0 else (1.0 if traffic_density == 1 else 1.65)
	var max_cars := 1 if traffic_density == 0 else (2 if traffic_density == 1 else 3)
	var rate := density_mult * time_traffic_mult

	_car_spawn_timer -= delta * rate
	if _car_spawn_timer <= 0.0:
		if get_active_regular_car_count() < max_cars:
			var roll := _rng.randf()
			var lane_id: StringName = &"lane_se" if roll < 0.36 else (&"lane_nw" if roll < 0.72 else (&"cross_ne" if roll < 0.86 else &"cross_sw"))
			if _lane_entry_clear(lane_id, 140.0):
				_spawn_on_path(_pick_1984_car(), lane_id)
		var base_min := 14.0 if traffic_density <= 1 else 8.0
		var base_max := 26.0 if traffic_density <= 1 else 15.0
		_car_spawn_timer = _rng.randf_range(base_min, base_max)

	_bus_schedule_timer -= delta * maxf(0.45, time_traffic_mult)
	if _bus_schedule_timer <= 0.0:
		var use_se := _rng.randf() < 0.38
		var b_lane := &"bus_lane_se" if use_se else &"bus_lane_nw"
		if _lane_entry_clear(b_lane, 180.0):
			spawn_scheduled_bus("", use_se)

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

		var stop_off: float = float(v["stop_offset"])
		var stop_state: int = int(v["stop_state"])
		if stop_state == 0 and stop_off >= 0.0 and offset >= stop_off:
			offset = stop_off
			v["offset"] = offset
			v["stop_state"] = 1
			v["stop_timer"] = float(v["stop_duration"])
			if bool(v["is_bus"]):
				if int(v["frames"]) >= 2:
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

		# Bezpieczny odstęp za pojazdem jadącym przed nami w tym samym kierunku
		var blocked := false
		if not bool(v["reverse_exit"]):
			var my_pos: Vector2 = v["pos"]
			var my_dir: Vector2 = v["tangent"]
			for other in _vehicles:
				if other == v:
					continue
				var rel: Vector2 = (other["pos"] as Vector2) - my_pos
				var dist := rel.length()
				var min_gap := 125.0 if (bool(v["is_bus"]) or bool(other["is_bus"])) else 88.0
				if dist < min_gap and rel.normalized().dot(my_dir) > 0.65:
					blocked = true
					break
		if blocked:
			keep.append(v)
			continue

		if stop_state == 0 and stop_off >= 0.0:
			var rem := stop_off - offset
			if rem > 0.0 and rem < 56.0:
				speed *= clampf(rem / 56.0, 0.30, 1.0)

		var step := speed * delta
		offset += -step * 0.72 if bool(v["reverse_exit"]) else step
		v["offset"] = offset

		if (not bool(v["reverse_exit"]) and offset >= total_len) or (bool(v["reverse_exit"]) and offset <= 0.0):
			if bool(v["is_service"]):
				service_vehicle_departed.emit(v["kind"])
			holder.queue_free()
			continue

		var new_pos := curve.sample_baked(clampf(offset, 0.0, total_len))
		var look_off := clampf(offset + (-6.0 if bool(v["reverse_exit"]) else 6.0), 0.0, total_len)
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

		if not bool(v["sound_played"]) and not bool(v["is_cart"]) and new_pos.x > 120.0 and new_pos.x < 1920.0 and new_pos.y > 100.0 and new_pos.y < 1050.0:
			v["sound_played"] = true
			if AudioManager != null and AudioManager.has_method("play_vehicle_pass"):
				AudioManager.play_vehicle_pass(v["sound_id"], new_pos)

		keep.append(v)

	_vehicles = keep


func _draw() -> void:
	for v in _vehicles:
		var pos: Vector2 = v["pos"]
		if headlights_alpha > 0.15 and not bool(v["is_cart"]):
			var t: Vector2 = v["tangent"]
			var perp := Vector2(-t.y, t.x)
			var head_start := pos + t * 18.0
			var head_end := pos + t * 52.0
			var poly := PackedVector2Array([
				head_start - perp * 5.0,
				head_start + perp * 5.0,
				head_end + perp * 14.0,
				head_end - perp * 14.0,
			])
			draw_colored_polygon(poly, Color(1.0, 0.92, 0.65, 0.18 * headlights_alpha))
		# Migający kogut służb 1984 (niebieski dla MO/karetki/straży, pomarańczowy dla Żuka technicznego!)
		if bool(v.get("beacon_on", false)) and fmod(float(v["anim_t"]), 0.55) < 0.28:
			var is_tech := String(v["kind"]) == "zuk_techniczny"
			var col := Color(1.0, 0.72, 0.16, 0.65) if is_tech else Color(0.28, 0.68, 1.0, 0.65)
			draw_circle(pos + Vector2(0, -34), 8.0, col)
			draw_circle(pos + Vector2(0, -34), 3.5, Color(0.95, 0.98, 1.0, 0.92))
	if debug_paths:
		draw_debug_on(self)


func draw_debug_on(canvas: CanvasItem) -> void:
	var colors := {
		&"lane_se": Color(0.25, 0.85, 1.0, 0.88),
		&"lane_nw": Color(0.35, 1.0, 0.55, 0.88),
		&"bus_lane_nw": Color(1.0, 0.55, 0.20, 0.95),
		&"bus_lane_se": Color(1.0, 0.72, 0.25, 0.92),
		&"cross_ne": Color(0.55, 0.80, 1.0, 0.82),
		&"cross_sw": Color(0.65, 1.0, 0.75, 0.82),
		&"delivery_shop": Color(1.0, 0.88, 0.28, 0.92),
		&"service_garage": Color(0.95, 0.35, 0.35, 0.90),
		&"service_clinic": Color(0.98, 0.42, 0.65, 0.90),
		&"horse_cart": Color(0.84, 0.64, 0.36, 0.95),
	}
	for pid in _paths:
		var p_node: Path2D = _paths[pid]
		var pts := p_node.curve.get_baked_points()
		var col: Color = colors.get(pid, Color.WHITE)
		if pts.size() >= 2:
			canvas.draw_polyline(pts, col, 2.0)
		for i in range(p_node.curve.point_count):
			canvas.draw_circle(p_node.curve.get_point_position(i), 3.5, col)

	for pt_info in [
		[BUS_STOP_POINT, "PRZYSTANEK AUTOBUSOWY"],
		[SHOP_DELIVERY_STOP, "DOSTAWA PSS SPOŁEM / PEWEX"],
		[GARAGE_SERVICE_STOP, "POSTÓJ SŁUŻB (GARAŻE)"],
		[CLINIC_SERVICE_STOP, "POSTÓJ PRZYCHODNIA"],
		[CART_REST_POINT, "POSTÓJ FURMANKI"],
	]:
		var pt: Vector2 = pt_info[0]
		canvas.draw_rect(Rect2(pt.x - 6, pt.y - 6, 12, 12), Color(1.0, 0.85, 0.2, 0.95), false, 1.5)
		PixelArt.draw_text_centered(canvas, pt.x, pt.y - 10, pt_info[1], 7, Color(1.0, 0.92, 0.35))

	for v in _vehicles:
		var pos: Vector2 = v["pos"]
		var t: Vector2 = v["tangent"]
		canvas.draw_line(pos, pos + t * 32.0, Color.YELLOW, 2.0)
		PixelArt.draw_text_centered(canvas, pos.x, pos.y - 38, "%s[%s]" % [v["kind"], String(v["dir_code"]).to_upper()], 7, Color.WHITE)
