class_name AmbientVignetteSystem
extends Node2D
## System 23 rzadkich, humorystycznych scenek środowiskowych z osiedla roku 1984 (v0.6 – mapa 2048 × 1138).
## Wszystkie pozycje skalibrowane dokładnie do nowej mapy A+C (Centralne Podwórko, Pewex, PSS Społem,
## Kiosk Ruchu, Targowisko, Szkoła, Garaże, Kotłownia).

signal vignette_started(vignette_id: StringName)
signal vignette_finished(vignette_id: StringName)

const VIGNETTE_IDS: Array[StringName] = [
	&"milicjant_chase",
	&"babcia_kiosk",
	&"bench_gossip",
	&"carpet_beating",
	&"kids_football",
	&"pigeons_flock",
	&"janitor_sweeping",
	&"neighbor_maluch",
	&"horse_cart_edge",
	&"overflowing_dumpster",
	&"milk_delivery",
	&"laundry_yard",
	&"stray_dog",
	&"parking_argument",
	&"service_visit",
	&"cat_on_maluch",
	&"postman_rounds",
	&"kids_shelter_rain",
	&"roadwork_crew",
	&"neighbor_calls_janitor",
	&"kiosk_morning_line",
	&"pram_stroll",
	&"cinkciarz_pewex",
]

const GOSSIP_LINES := [
	"Słyszała pani?",
	"Zima idzie, a w pionie chłodno!",
	"W Pewexie rzucili kawę!",
	"Ja tam swoje wiem!",
]

const PARKING_LINES := [
	"To mój boks!",
	"Na pięć minut stanąłem!",
	"Zastawiłeś Malucha!",
	"Zaraz wołam dozorcę!",
]

var traffic_ref: TrafficSystem = null
var current_period: int = 1
var current_weather: int = 0
var current_day: int = 1
var current_suspicion: float = 15.0

var _rng := RandomNumberGenerator.new()
var _textures: Dictionary = {}
var _cooldowns: Dictionary = {}
var _next_roll_timer := 8.0
var _active: Dictionary = {}
var _ambient_props_node: Node2D = null
var _morning_milk_node: Node2D = null


func _ready() -> void:
	y_sort_enabled = true
	_rng.randomize()
	_load_textures()
	_setup_static_1984_props()


func _load_textures() -> void:
	for n in [
		"npc_milicjant", "npc_pickpocket", "npc_babcia_kiosk", "npc_retiree",
		"npc_woman_bag", "npc_janitor", "npc_worker", "npc_kid_a", "npc_kid_b",
		"npc_postman", "npc_mechanic", "npc_halinka", "npc_zdzislaw", "npc_kazimierz",
		"npc_stefan", "npc_cinkciarz",
	]:
		var p := "res://assets/sprites/characters/%s.png" % n
		if ResourceLoader.exists(p):
			_textures[n] = load(p) as Texture2D

	for n in [
		"prop_pigeon", "prop_dog", "prop_ball", "prop_milk_crates",
		"prop_carpet", "prop_laundry", "prop_dumpster", "prop_cat",
		"prop_pram", "prop_wigry", "prop_roadwork", "prop_radio_unitra",
	]:
		var p := "res://assets/sprites/props/%s.png" % n
		if ResourceLoader.exists(p):
			_textures[n] = load(p) as Texture2D

	var mal_p := "res://assets/vehicles/cars/fiat126p_se.png"
	if ResourceLoader.exists(mal_p):
		_textures["parked_maluch"] = load(mal_p) as Texture2D


func _setup_static_1984_props() -> void:
	_ambient_props_node = Node2D.new()
	_ambient_props_node.name = "Static1984Props"
	_ambient_props_node.y_sort_enabled = true
	add_child(_ambient_props_node)

	# Składak Wigry 3 na Centralnym Podwórku przy wejściu do piwnicy Bloku nr 14
	_make_prop(_ambient_props_node, "prop_wigry", Vector2(920, 650), 1, 1.0)
	# Zaparkowany Fiat 126p na placyku przed Garażami osiedlowymi (nie na asfalcie ulicy!)
	_make_prop(_ambient_props_node, "parked_maluch", Vector2(1248, 922), 1, 0.86)
	# Suszące się pranie na Centralnym Podwórku
	_make_prop(_ambient_props_node, "prop_laundry", Vector2(1078, 535), 2, 1.05)

	# Poranne skrzynki z mlekiem pod klatkami (widoczne tylko rano!)
	_morning_milk_node = Node2D.new()
	_morning_milk_node.name = "MorningMilkCrates"
	_morning_milk_node.y_sort_enabled = true
	_morning_milk_node.visible = false
	for pos in [Vector2(898, 676), Vector2(1465, 956), Vector2(405, 290)]:
		_make_prop(_morning_milk_node, "prop_milk_crates", pos, 1, 0.92)
	add_child(_morning_milk_node)


func bind_traffic(traffic: TrafficSystem) -> void:
	traffic_ref = traffic


func set_environment_state(period: int, weather: int, day_num: int, suspicion: float) -> void:
	current_period = period
	current_weather = weather
	current_day = day_num
	current_suspicion = suspicion
	if _morning_milk_node != null:
		_morning_milk_node.visible = (period == TimeOfDaySystem.Period.MORNING)


func get_registered_vignette_count() -> int:
	return VIGNETTE_IDS.size()


func get_active_vignette_id() -> StringName:
	return _active.get("id", &"")


func _process(delta: float) -> void:
	for k in _cooldowns.keys():
		_cooldowns[k] = maxf(0.0, float(_cooldowns[k]) - delta)
	if not _active.is_empty():
		_update_active(delta)
	else:
		_next_roll_timer -= delta
		if _next_roll_timer <= 0.0:
			_roll_random_vignette()
			_next_roll_timer = _rng.randf_range(16.0, 28.0)


func _is_eligible(vid: StringName) -> bool:
	if float(_cooldowns.get(vid, 0.0)) > 0.0:
		return false
	var rainy := current_weather in [WeatherSystem.Weather.LIGHT_RAIN, WeatherSystem.Weather.HEAVY_RAIN]
	var heavy := current_weather == WeatherSystem.Weather.HEAVY_RAIN
	var evening := current_period == TimeOfDaySystem.Period.EVENING
	var morning := current_period == TimeOfDaySystem.Period.MORNING
	match vid:
		&"kids_football":
			return not rainy and not evening and current_period in [TimeOfDaySystem.Period.DAY, TimeOfDaySystem.Period.AFTERNOON]
		&"kids_shelter_rain":
			return rainy and not evening
		&"carpet_beating", &"laundry_yard", &"pram_stroll":
			return not rainy and not evening
		&"milk_delivery", &"kiosk_morning_line":
			return morning
		&"janitor_sweeping", &"neighbor_calls_janitor":
			return not evening
		&"horse_cart_edge":
			return not heavy and not evening
		&"service_visit":
			return current_suspicion >= 45.0 or current_day in [2, 5, 6]
		&"milicjant_chase":
			return not heavy
	return true


func _roll_random_vignette() -> void:
	var pool: Array[StringName] = []
	for vid in VIGNETTE_IDS:
		if _is_eligible(vid):
			pool.append(vid)
	if pool.is_empty():
		return
	trigger_vignette(pool[_rng.randi() % pool.size()])


func trigger_vignette(vid: StringName) -> bool:
	if not VIGNETTE_IDS.has(vid):
		return false
	_clear_active()

	var root := Node2D.new()
	root.name = "Vignette_%s" % String(vid)
	root.y_sort_enabled = true
	add_child(root)

	_active = {
		"id": vid, "root": root, "t": 0.0, "duration": 11.0,
		"actors": [], "bubbles": [], "extra": {},
	}
	_cooldowns[vid] = 120.0

	match vid:
		&"milicjant_chase":
			_active["duration"] = 11.0
			var thief := _make_actor(root, "npc_pickpocket", Vector2(210, 595))
			var cop := _make_actor(root, "npc_milicjant", Vector2(165, 580))
			var b1 := _make_bubble(thief, "W nogi!")
			var b2 := _make_bubble(cop, "Stój, obywatelu!")
			_active["actors"] = [thief, cop]
			_active["bubbles"] = [b1, b2]
			_active["extra"] = {"pts": [Vector2(210, 595), Vector2(495, 700), Vector2(650, 754), Vector2(885, 685)]}
			_play_sfx(&"npc_whistle", Vector2(450, 680))

		&"babcia_kiosk":
			_active["duration"] = 12.0
			var babcia := _make_actor(root, "npc_babcia_kiosk", Vector2(648, 754))
			_active["actors"] = [babcia]
			_active["bubbles"] = [_make_bubble(babcia, "Co dziś w Expressie?")]
			_play_sfx(&"npc_newspaper", Vector2(648, 754))

		&"bench_gossip":
			_active["duration"] = 12.0
			var p1 := _make_actor(root, "npc_halinka", Vector2(972, 560))
			var p2 := _make_actor(root, "npc_stefan", Vector2(996, 566))
			(p2.get_node("Sprite") as Sprite2D).flip_h = true
			var b1 := _make_bubble(p1, GOSSIP_LINES[0])
			var b2 := _make_bubble(p2, "")
			b2.visible = false
			_active["actors"] = [p1, p2]
			_active["bubbles"] = [b1, b2]
			_play_sfx(&"npc_chatter", Vector2(984, 563))

		&"carpet_beating":
			_active["duration"] = 11.0
			var rug := _make_prop(root, "prop_carpet", Vector2(1042, 514), 2, 1.08)
			var person := _make_actor(root, "npc_halinka", Vector2(1060, 526))
			_active["actors"] = [person, rug]
			_active["bubbles"] = [_make_bubble(person, "Trzepu, trzepu!")]
			_active["extra"] = {"beat_t": 0.4}

		&"kids_football":
			_active["duration"] = 12.0
			var k1 := _make_actor(root, "npc_kid_a", Vector2(548, 305))
			var k2 := _make_actor(root, "npc_kid_b", Vector2(616, 280))
			(k2.get_node("Sprite") as Sprite2D).flip_h = true
			var ball := _make_prop(root, "prop_ball", Vector2(582, 292), 1, 1.0)
			_active["actors"] = [k1, k2, ball]
			_active["bubbles"] = [_make_bubble(k1, "Podaj, Boniek!")]
			_active["extra"] = {"kick_t": 0.5}

		&"pigeons_flock":
			_active["duration"] = 9.5
			var flock: Array[Node2D] = []
			for pt in [Vector2(1010, 558), Vector2(1028, 564), Vector2(1018, 574), Vector2(1040, 555)]:
				flock.append(_make_prop(root, "prop_pigeon", pt, 4, 1.05))
			_active["actors"] = flock
			_active["extra"] = {"flew": false}

		&"janitor_sweeping":
			_active["duration"] = 11.0
			var jan := _make_actor(root, "npc_kazimierz", Vector2(905, 682))
			_active["actors"] = [jan]
			_active["bubbles"] = [_make_bubble(jan, "Liści nasypało...")]

		&"neighbor_maluch":
			_active["duration"] = 12.0
			var mech := _make_actor(root, "npc_mechanic", Vector2(1224, 924))
			_active["actors"] = [mech]
			_active["bubbles"] = [_make_bubble(mech, "Gaźnik wyregulowany!")]
			_play_sfx(&"env_tools", Vector2(1224, 924))

		&"horse_cart_edge":
			_active["duration"] = 16.0
			if traffic_ref != null:
				traffic_ref.spawn_horse_cart()
			_play_sfx(&"veh_horse_cart", Vector2(1862, 1015))

		&"overflowing_dumpster":
			_active["duration"] = 11.5
			var bin := _make_prop(root, "prop_dumpster", Vector2(1152, 704), 2, 1.05)
			(bin.get_node("Sprite") as Sprite2D).frame = 1
			var jan := _make_actor(root, "npc_kazimierz", Vector2(1174, 712))
			(jan.get_node("Sprite") as Sprite2D).flip_h = true
			_active["actors"] = [jan, bin]
			_active["bubbles"] = [_make_bubble(jan, "Kto tu wrzucił tapczan?!")]

		&"milk_delivery":
			_active["duration"] = 10.0
			var crate := _make_prop(root, "prop_milk_crates", Vector2(886, 682), 1, 0.96)
			var w := _make_actor(root, "npc_worker", Vector2(904, 680))
			_active["actors"] = [w, crate]
			_active["bubbles"] = [_make_bubble(w, "Świeże mleko pod klatką!")]

		&"laundry_yard":
			_active["duration"] = 12.5
			var line := _make_prop(root, "prop_laundry", Vector2(1078, 535), 2, 1.05)
			var lady := _make_actor(root, "npc_halinka", Vector2(1064, 550))
			_active["actors"] = [lady, line]
			_active["bubbles"] = [_make_bubble(lady, "Byle nie padało...")]

		&"stray_dog":
			_active["duration"] = 11.0
			var dog := _make_prop(root, "prop_dog", Vector2(885, 685), 3, 1.0)
			_active["actors"] = [dog]
			_active["extra"] = {"pts": [Vector2(885, 685), Vector2(975, 560), Vector2(1055, 515), Vector2(1130, 565)], "barked": false}

		&"parking_argument":
			_active["duration"] = 11.0
			var a1 := _make_actor(root, "npc_zdzislaw", Vector2(1165, 922))
			var a2 := _make_actor(root, "npc_worker", Vector2(1192, 928))
			(a2.get_node("Sprite") as Sprite2D).flip_h = true
			var b1 := _make_bubble(a1, PARKING_LINES[0])
			var b2 := _make_bubble(a2, "")
			b2.visible = false
			_active["actors"] = [a1, a2]
			_active["bubbles"] = [b1, b2]
			_play_sfx(&"npc_chatter", Vector2(1180, 925))

		&"service_visit":
			_active["duration"] = 18.0
			if traffic_ref != null:
				var kind := "zuk_techniczny"
				var to_garage := true
				if current_suspicion >= 55.0 or current_day == 6:
					kind = "fiat125p_mo" if _rng.randf() < 0.5 else "nysa_mo"
					to_garage = false
				elif current_day == 5:
					kind = "star_straz"
					to_garage = false
				elif _rng.randf() < 0.35:
					kind = "fiat125p_karetka"
					to_garage = false
				traffic_ref.spawn_service_vehicle(kind, to_garage, 10.0)

		&"cat_on_maluch":
			_active["duration"] = 12.0
			var cat := _make_prop(root, "prop_cat", Vector2(1248, 905), 2, 1.0)
			var mech := _make_actor(root, "npc_zdzislaw", Vector2(1278, 924))
			(mech.get_node("Sprite") as Sprite2D).flip_h = true
			_active["actors"] = [cat, mech]
			_active["bubbles"] = [_make_bubble(mech, "Kiciuś, złaź z maski!")]

		&"postman_rounds":
			_active["duration"] = 12.0
			var post := _make_actor(root, "npc_postman", Vector2(1570, 442))
			_active["actors"] = [post]
			_active["bubbles"] = [_make_bubble(post, "List polecony!")]
			_active["extra"] = {"pts": [Vector2(1570, 442), Vector2(1385, 462), Vector2(1225, 315), Vector2(1055, 515)]}

		&"kids_shelter_rain":
			_active["duration"] = 12.0
			var k1 := _make_actor(root, "npc_kid_a", Vector2(786, 796))
			var k2 := _make_actor(root, "npc_kid_b", Vector2(806, 800))
			_active["actors"] = [k1, k2]
			_active["bubbles"] = [_make_bubble(k1, "Przeczekamy pod wiatą!")]

		&"roadwork_crew":
			_active["duration"] = 13.0
			var bar := _make_prop(root, "prop_roadwork", Vector2(1545, 660), 1, 1.05)
			var w1 := _make_actor(root, "npc_worker", Vector2(1522, 668))
			var w2 := _make_actor(root, "npc_mechanic", Vector2(1568, 668))
			(w2.get_node("Sprite") as Sprite2D).flip_h = true
			_active["actors"] = [w1, w2, bar]
			_active["bubbles"] = [_make_bubble(w1, "Łatamy chodnik przed zimą!")]
			_play_sfx(&"env_tools", Vector2(1545, 664))

		&"neighbor_calls_janitor":
			_active["duration"] = 11.0
			var n1 := _make_actor(root, "npc_halinka", Vector2(960, 568))
			var jan := _make_actor(root, "npc_kazimierz", Vector2(990, 562))
			(jan.get_node("Sprite") as Sprite2D).flip_h = true
			_active["actors"] = [n1, jan]
			_active["bubbles"] = [_make_bubble(n1, "Panie Kazimierzu, żarówka!")]

		&"kiosk_morning_line":
			_active["duration"] = 12.0
			var p1 := _make_actor(root, "npc_stefan", Vector2(640, 756))
			var p2 := _make_actor(root, "npc_worker", Vector2(658, 762))
			var p3 := _make_actor(root, "npc_babcia_kiosk", Vector2(676, 768))
			_active["actors"] = [p1, p2, p3]
			_active["bubbles"] = [_make_bubble(p1, "Został jeszcze Przegląd?")]
			_play_sfx(&"npc_newspaper", Vector2(650, 760))

		&"pram_stroll":
			_active["duration"] = 12.0
			var mom := _make_actor(root, "npc_woman_bag", Vector2(975, 560))
			var pram := _make_prop(root, "prop_pram", Vector2(990, 564), 1, 1.0)
			_active["actors"] = [mom, pram]
			_active["bubbles"] = [_make_bubble(mom, "Spokojny spacer po podwórku...")]
			_active["extra"] = {"pts": [Vector2(975, 560), Vector2(1055, 515), Vector2(1130, 565), Vector2(975, 560)]}

		&"cinkciarz_pewex":
			_active["duration"] = 12.5
			var cink := _make_actor(root, "npc_cinkciarz", Vector2(215, 602))
			var client := _make_actor(root, "npc_worker", Vector2(244, 610))
			(client.get_node("Sprite") as Sprite2D).flip_h = true
			_active["actors"] = [cink, client]
			_active["bubbles"] = [_make_bubble(cink, "Bony Pekao, dolary? Mam kurs...")]
			_play_sfx(&"npc_chatter", Vector2(230, 606))

	vignette_started.emit(vid)
	return true


func _update_active(delta: float) -> void:
	var t := float(_active["t"]) + delta
	_active["t"] = t
	var dur := float(_active["duration"])
	if t >= dur:
		var finished_id: StringName = _active["id"]
		_clear_active()
		vignette_finished.emit(finished_id)
		return

	var vid: StringName = _active["id"]
	var actors: Array = _active["actors"]
	var bubbles: Array = _active["bubbles"]
	var extra: Dictionary = _active["extra"]

	match vid:
		&"milicjant_chase":
			var pts: Array = extra["pts"]
			var p_thief := _sample_polyline(pts, clampf(t / (dur * 0.85), 0.0, 1.0))
			var p_cop := _sample_polyline(pts, clampf((t - 0.85) / (dur * 0.85), 0.0, 1.0))
			_move_actor(actors[0], p_thief, t * 14.0)
			_move_actor(actors[1], p_cop, t * 13.0)
		&"bench_gossip", &"parking_argument":
			var lines := GOSSIP_LINES if vid == &"bench_gossip" else PARKING_LINES
			var turn := int(t / 2.6)
			var b1: Label = bubbles[0]
			var b2: Label = bubbles[1]
			b1.visible = (turn % 2 == 0)
			b2.visible = (turn % 2 == 1)
			if b1.visible:
				b1.text = lines[(turn / 2) % lines.size()]
			else:
				b2.text = lines[(turn / 2 + 1) % lines.size()]
		&"carpet_beating":
			var rug_spr: Sprite2D = (actors[1] as Node2D).get_node("Sprite")
			rug_spr.frame = int(t * 5.0) % 2
			extra["beat_t"] = float(extra["beat_t"]) - delta
			if float(extra["beat_t"]) <= 0.0:
				extra["beat_t"] = 0.85
				_play_sfx(&"env_carpet", (actors[1] as Node2D).position)
		&"kids_football":
			var ball: Node2D = actors[2]
			var k1: Node2D = actors[0]
			var k2: Node2D = actors[1]
			var phase := fmod(t * 0.9, 2.0)
			var u := phase if phase <= 1.0 else (2.0 - phase)
			var arc := sin(u * PI) * 14.0
			ball.position = k1.position.lerp(k2.position, u) + Vector2(0, -arc)
			extra["kick_t"] = float(extra["kick_t"]) - delta
			if float(extra["kick_t"]) <= 0.0:
				extra["kick_t"] = 1.15
				_play_sfx(&"env_ball", ball.position)
		&"pigeons_flock":
			var flew := bool(extra["flew"])
			if not flew and t > 5.0:
				extra["flew"] = true
				_play_sfx(&"env_pigeons", Vector2(1020, 560))
			for idx in range(actors.size()):
				var p: Node2D = actors[idx]
				var sp: Sprite2D = p.get_node("Sprite")
				if t <= 5.0:
					sp.frame = int(t * 3.0 + idx) % 2
				else:
					sp.frame = 2 + (int(t * 10.0 + idx) % 2)
					p.position += Vector2(28.0 + idx * 5.0, -34.0 - idx * 4.0) * delta
		&"stray_dog":
			var dog: Node2D = actors[0]
			var pts: Array = extra["pts"]
			var pos := _sample_polyline(pts, clampf(t / dur, 0.0, 1.0))
			dog.position = pos.round()
			var sp: Sprite2D = dog.get_node("Sprite")
			sp.frame = 1 + (int(t * 7.0) % 2)
			if not bool(extra["barked"]) and t > 3.5:
				extra["barked"] = true
				_play_sfx(&"env_dog_bark", pos)
		&"postman_rounds":
			var pts: Array = extra["pts"]
			_move_actor(actors[0], _sample_polyline(pts, clampf(t / dur, 0.0, 1.0)), t * 9.0)
		&"pram_stroll":
			var pts: Array = extra["pts"]
			var u := clampf(t / dur, 0.0, 1.0)
			var pos := _sample_polyline(pts, u)
			_move_actor(actors[0], pos, t * 7.0)
			(actors[1] as Node2D).position = (pos + Vector2(15, 4)).round()
		&"cat_on_maluch":
			var cat_spr: Sprite2D = (actors[0] as Node2D).get_node("Sprite")
			cat_spr.frame = int(t * 2.5) % 2
		&"laundry_yard":
			var l_spr: Sprite2D = (actors[1] as Node2D).get_node("Sprite")
			l_spr.frame = int(t * 2.2) % 2


func _move_actor(actor: Node2D, target: Vector2, anim_phase: float) -> void:
	var prev := actor.position
	actor.position = target.round()
	var sp: Sprite2D = actor.get_node("Sprite")
	var dx := target.x - prev.x
	if absf(dx) > 0.1:
		sp.flip_h = dx < 0.0
	var base := 3 if (target.y - prev.y) < -0.2 else 0
	sp.frame = base + 1 + (int(anim_phase) % 2)


func _sample_polyline(pts: Array, u: float) -> Vector2:
	if pts.is_empty():
		return Vector2.ZERO
	if pts.size() == 1:
		return pts[0]
	var scaled := u * float(pts.size() - 1)
	var i := clampi(int(floor(scaled)), 0, pts.size() - 2)
	var frac := scaled - float(i)
	return (pts[i] as Vector2).lerp(pts[i + 1] as Vector2, frac)


func _clear_active() -> void:
	if not _active.is_empty():
		var r: Node = _active.get("root")
		if is_instance_valid(r):
			r.queue_free()
	_active = {}


func _make_actor(parent: Node2D, tex_key: String, pos: Vector2) -> Node2D:
	var h := Node2D.new()
	h.position = pos
	var sp := Sprite2D.new()
	sp.name = "Sprite"
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.texture = _textures.get(tex_key)
	sp.hframes = 6
	sp.frame = 0
	sp.scale = Vector2(0.95, 0.95)
	sp.offset = Vector2(0, -14)
	h.add_child(sp)
	parent.add_child(h)
	return h


func _make_prop(parent: Node2D, tex_key: String, pos: Vector2, hframes: int, sc: float) -> Node2D:
	var h := Node2D.new()
	h.position = pos
	var sp := Sprite2D.new()
	sp.name = "Sprite"
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.texture = _textures.get(tex_key)
	sp.hframes = hframes
	sp.frame = 0
	sp.scale = Vector2(sc, sc)
	h.add_child(sp)
	parent.add_child(h)
	return h


func _make_bubble(parent: Node2D, txt: String) -> Label:
	var lbl := Label.new()
	lbl.position = Vector2(-50, -44)
	lbl.custom_minimum_size = Vector2(100, 12)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 6)
	lbl.add_theme_color_override("font_color", Palette.INK_TEXT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.PAPER_FORM
	sb.border_color = Palette.INK
	sb.set_border_width_all(1)
	sb.set_content_margin_all(1)
	lbl.add_theme_stylebox_override("normal", sb)
	lbl.text = txt
	parent.add_child(lbl)
	return lbl


func _play_sfx(id: StringName, pos: Vector2) -> void:
	if AudioManager != null and AudioManager.has_method("play_world_sfx"):
		AudioManager.play_world_sfx(id, pos, &"NPC", -6.0)
