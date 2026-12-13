class_name AmbientVignetteSystem
extends Node2D
## System 22 rzadkich, humorystycznych scenek środowiskowych z osiedla roku 1984 (v0.4 – 1280 x 720).
## Czysto atmosferyczne: bez sztucznych przycisków nagród, bez blokowania dnia i bez powtarzalnej pętli.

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
]

const GOSSIP_LINES := [
	"Słyszała pani?",
	"Zima idzie, a w pionie chłodno!",
	"A podobno rzucili...",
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
		"npc_postman", "npc_mechanic", "npc_halinka", "npc_zdzislaw", "npc_kazimierz", "npc_stefan",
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

	var mal_p := "res://assets/sprites/vehicles/fiat126p_nw.png"
	if ResourceLoader.exists(mal_p):
		_textures["parked_maluch"] = load(mal_p) as Texture2D


func _setup_static_1984_props() -> void:
	_ambient_props_node = Node2D.new()
	_ambient_props_node.name = "Static1984Props"
	_ambient_props_node.y_sort_enabled = true
	add_child(_ambient_props_node)

	# Stary rower przy zejściu do piwnicy Bloku 14
	_make_prop(_ambient_props_node, "prop_wigry", Vector2(522, 268), 1, 0.85)
	# Zaparkowany Maluch przed otwartym boksem garażowym + śpiący kot na masce!
	_make_prop(_ambient_props_node, "parked_maluch", Vector2(465, 486), 1, 0.92)
	# Suszące się pranie przy Suszarni osiedlowej
	_make_prop(_ambient_props_node, "prop_laundry", Vector2(640, 214), 2, 0.85)
	# Kontener na śmieci przy Bloku 14 i Bloku 16
	_make_prop(_ambient_props_node, "prop_dumpster", Vector2(506, 282), 2, 0.85)
	_make_prop(_ambient_props_node, "prop_dumpster", Vector2(736, 616), 2, 0.85)

	# Poranne skrzynki z mlekiem pod klatkami (widoczne tylko rano!)
	_morning_milk_node = Node2D.new()
	_morning_milk_node.name = "MorningMilkCrates"
	_morning_milk_node.y_sort_enabled = true
	_morning_milk_node.visible = false
	for pos in [Vector2(572, 246), Vector2(238, 272), Vector2(798, 602)]:
		_make_prop(_morning_milk_node, "prop_milk_crates", pos, 1, 0.78)
	add_child(_morning_milk_node)


func bind_traffic(traffic: TrafficSystem) -> void:
	traffic_ref = traffic


func set_environment_state(period: int, weather: int, day_num: int, suspicion: float) -> void:
	current_period = period
	current_weather = weather
	current_day = day_num
	current_suspicion = suspicion
	if _morning_milk_node != null:
		_morning_milk_node.visible = (current_period == TimeOfDaySystem.Period.MORNING)


func get_active_vignette_id() -> StringName:
	return _active.get("id", &"")


func get_registered_vignette_count() -> int:
	return VIGNETTE_IDS.size()


func _process(delta: float) -> void:
	for k in _cooldowns.keys():
		_cooldowns[k] = maxf(0.0, float(_cooldowns[k]) - delta)

	if not _active.is_empty():
		_update_active(delta)
		return

	_next_roll_timer -= delta
	if _next_roll_timer <= 0.0:
		_roll_random_vignette()
		_next_roll_timer = _rng.randf_range(16.0, 30.0)


func _is_eligible(vid: StringName) -> bool:
	if float(_cooldowns.get(vid, 0.0)) > 0.0:
		return false
	var rainy := current_weather in [WeatherSystem.Weather.LIGHT_RAIN, WeatherSystem.Weather.HEAVY_RAIN]
	var heavy := current_weather == WeatherSystem.Weather.HEAVY_RAIN
	var evening := current_period == TimeOfDaySystem.Period.EVENING
	var morning := current_period == TimeOfDaySystem.Period.MORNING

	match vid:
		&"kids_football", &"pram_stroll":
			return not rainy and not evening and current_period in [TimeOfDaySystem.Period.DAY, TimeOfDaySystem.Period.AFTERNOON]
		&"kids_shelter_rain":
			return rainy and not evening
		&"carpet_beating", &"laundry_yard", &"roadwork_crew":
			return not rainy and not evening
		&"bench_gossip", &"babcia_kiosk", &"cat_on_maluch":
			return not heavy and not evening
		&"milk_delivery", &"kiosk_morning_line":
			return morning
		&"janitor_sweeping", &"postman_rounds":
			return current_period in [TimeOfDaySystem.Period.MORNING, TimeOfDaySystem.Period.DAY]
		&"horse_cart_edge":
			return not heavy and not evening and traffic_ref != null
		&"service_visit":
			return traffic_ref != null and (current_suspicion >= 45.0 or current_day in [2, 5, 6])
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
			var thief := _make_actor(root, "npc_pickpocket", Vector2(538, 272))
			var cop := _make_actor(root, "npc_milicjant", Vector2(506, 286))
			var b1 := _make_bubble(thief, "W nogi!")
			var b2 := _make_bubble(cop, "Stój, obywatelu!")
			_active["actors"] = [thief, cop]
			_active["bubbles"] = [b1, b2]
			_active["extra"] = {"pts": [Vector2(538, 272), Vector2(615, 232), Vector2(675, 224), Vector2(785, 336), Vector2(930, 275)]}
			_play_sfx(&"npc_whistle", Vector2(620, 260))

		&"babcia_kiosk":
			_active["duration"] = 12.0
			var babcia := _make_actor(root, "npc_babcia_kiosk", Vector2(604, 412))
			_active["actors"] = [babcia]
			_active["bubbles"] = [_make_bubble(babcia, "Co dziś w Expressie?")]
			_play_sfx(&"npc_newspaper", Vector2(604, 412))

		&"bench_gossip":
			_active["duration"] = 12.0
			var p1 := _make_actor(root, "npc_halinka", Vector2(612, 410))
			var p2 := _make_actor(root, "npc_stefan", Vector2(628, 414))
			(p2.get_node("Sprite") as Sprite2D).flip_h = true
			var b1 := _make_bubble(p1, GOSSIP_LINES[0])
			var b2 := _make_bubble(p2, "")
			b2.visible = false
			_active["actors"] = [p1, p2]
			_active["bubbles"] = [b1, b2]
			_play_sfx(&"npc_chatter", Vector2(620, 412))

		&"carpet_beating":
			_active["duration"] = 11.0
			var rug := _make_prop(root, "prop_carpet", Vector2(674, 212), 2, 0.86)
			var person := _make_actor(root, "npc_halinka", Vector2(684, 226))
			_active["actors"] = [person, rug]
			_active["bubbles"] = [_make_bubble(person, "Trzepu, trzepu!")]
			_active["extra"] = {"beat_t": 0.4}

		&"kids_football":
			_active["duration"] = 12.0
			var k1 := _make_actor(root, "npc_kid_a", Vector2(936, 146))
			var k2 := _make_actor(root, "npc_kid_b", Vector2(986, 128))
			(k2.get_node("Sprite") as Sprite2D).flip_h = true
			var ball := _make_prop(root, "prop_ball", Vector2(955, 138), 1, 0.82)
			_active["actors"] = [k1, k2, ball]
			_active["bubbles"] = [_make_bubble(k1, "Podaj, Boniek!")]
			_active["extra"] = {"kick_t": 0.5}

		&"pigeons_flock":
			_active["duration"] = 9.5
			var flock: Array[Node2D] = []
			for pt in [Vector2(668, 232), Vector2(682, 238), Vector2(674, 244), Vector2(690, 234)]:
				flock.append(_make_prop(root, "prop_pigeon", pt, 4, 0.92))
			_active["actors"] = flock
			_active["extra"] = {"flew": false}

		&"janitor_sweeping":
			_active["duration"] = 11.0
			var jan := _make_actor(root, "npc_kazimierz", Vector2(560, 266))
			_active["actors"] = [jan]
			_active["bubbles"] = [_make_bubble(jan, "Liści nasypało...")]

		&"neighbor_maluch":
			_active["duration"] = 12.0
			var mech := _make_actor(root, "npc_mechanic", Vector2(452, 488))
			_active["actors"] = [mech]
			_active["bubbles"] = [_make_bubble(mech, "Gaźnik wyregulowany!")]
			_play_sfx(&"env_tools", Vector2(452, 488))

		&"horse_cart_edge":
			_active["duration"] = 16.0
			if traffic_ref != null:
				traffic_ref.spawn_horse_cart()
			_play_sfx(&"veh_horse_cart", Vector2(1156, 612))

		&"overflowing_dumpster":
			_active["duration"] = 11.5
			var bin := _make_prop(root, "prop_dumpster", Vector2(506, 282), 2, 0.90)
			(bin.get_node("Sprite") as Sprite2D).frame = 1
			var jan := _make_actor(root, "npc_kazimierz", Vector2(520, 288))
			(jan.get_node("Sprite") as Sprite2D).flip_h = true
			_active["actors"] = [jan, bin]
			_active["bubbles"] = [_make_bubble(jan, "Kto tu wrzucił tapczan?!")]

		&"milk_delivery":
			_active["duration"] = 10.0
			var crate := _make_prop(root, "prop_milk_crates", Vector2(560, 256), 1, 0.82)
			var w := _make_actor(root, "npc_worker", Vector2(574, 254))
			_active["actors"] = [w, crate]
			_active["bubbles"] = [_make_bubble(w, "Świeże mleko pod klatką!")]

		&"laundry_yard":
			_active["duration"] = 12.5
			var line := _make_prop(root, "prop_laundry", Vector2(640, 214), 2, 0.88)
			var lady := _make_actor(root, "npc_halinka", Vector2(628, 226))
			_active["actors"] = [lady, line]
			_active["bubbles"] = [_make_bubble(lady, "Byle nie padało...")]

		&"stray_dog":
			_active["duration"] = 11.0
			var dog := _make_prop(root, "prop_dog", Vector2(506, 282), 3, 0.82)
			_active["actors"] = [dog]
			_active["extra"] = {"pts": [Vector2(506, 282), Vector2(565, 315), Vector2(655, 345), Vector2(614, 412)], "barked": false}

		&"parking_argument":
			_active["duration"] = 11.0
			var a1 := _make_actor(root, "npc_zdzislaw", Vector2(436, 488))
			var a2 := _make_actor(root, "npc_worker", Vector2(454, 492))
			(a2.get_node("Sprite") as Sprite2D).flip_h = true
			var b1 := _make_bubble(a1, PARKING_LINES[0])
			var b2 := _make_bubble(a2, "")
			b2.visible = false
			_active["actors"] = [a1, a2]
			_active["bubbles"] = [b1, b2]
			_play_sfx(&"npc_chatter", Vector2(445, 490))

		&"service_visit":
			_active["duration"] = 18.0
			if traffic_ref != null:
				var kind := "smieciarka_mpo"
				var to_garage := true
				if current_suspicion >= 55.0 or current_day == 6:
					kind = "nysa_mo"
					to_garage = false
				elif current_day == 5:
					kind = "star_straz"
					to_garage = false
				elif _rng.randf() < 0.25:
					kind = "fiat125p_karetka"
					to_garage = false
				traffic_ref.spawn_service_vehicle(kind, to_garage, 10.0)

		&"cat_on_maluch":
			_active["duration"] = 12.0
			var cat := _make_prop(root, "prop_cat", Vector2(465, 474), 2, 0.85)
			var mech := _make_actor(root, "npc_zdzislaw", Vector2(484, 488))
			(mech.get_node("Sprite") as Sprite2D).flip_h = true
			_active["actors"] = [cat, mech]
			_active["bubbles"] = [_make_bubble(mech, "Kiciuś, złaź z maski!")]

		&"postman_rounds":
			_active["duration"] = 12.0
			var post := _make_actor(root, "npc_postman", Vector2(145, 405))
			_active["actors"] = [post]
			_active["bubbles"] = [_make_bubble(post, "List polecony!")]
			_active["extra"] = {"pts": [Vector2(145, 405), Vector2(315, 360), Vector2(420, 395), Vector2(538, 272)]}

		&"kids_shelter_rain":
			_active["duration"] = 12.0
			var k1 := _make_actor(root, "npc_kid_a", Vector2(574, 444))
			var k2 := _make_actor(root, "npc_kid_b", Vector2(588, 446))
			_active["actors"] = [k1, k2]
			_active["bubbles"] = [_make_bubble(k1, "Przeczekamy ulewę!")]

		&"roadwork_crew":
			_active["duration"] = 13.0
			var bar := _make_prop(root, "prop_roadwork", Vector2(732, 342), 1, 0.88)
			var w1 := _make_actor(root, "npc_worker", Vector2(718, 346))
			var w2 := _make_actor(root, "npc_mechanic", Vector2(746, 348))
			(w2.get_node("Sprite") as Sprite2D).flip_h = true
			_active["actors"] = [w1, w2, bar]
			_active["bubbles"] = [_make_bubble(w1, "Łatamy płytę przed zimą!")]
			_play_sfx(&"env_tools", Vector2(732, 344))

		&"neighbor_calls_janitor":
			_active["duration"] = 11.0
			var n1 := _make_actor(root, "npc_halinka", Vector2(552, 274))
			var jan := _make_actor(root, "npc_kazimierz", Vector2(572, 266))
			(jan.get_node("Sprite") as Sprite2D).flip_h = true
			_active["actors"] = [n1, jan]
			_active["bubbles"] = [_make_bubble(n1, "Panie Kazimierzu, żarówka!")]

		&"kiosk_morning_line":
			_active["duration"] = 12.0
			var p1 := _make_actor(root, "npc_stefan", Vector2(604, 414))
			var p2 := _make_actor(root, "npc_worker", Vector2(616, 418))
			var p3 := _make_actor(root, "npc_babcia_kiosk", Vector2(628, 422))
			_active["actors"] = [p1, p2, p3]
			_active["bubbles"] = [_make_bubble(p1, "Został jeszcze Przegląd?")]
			_play_sfx(&"npc_newspaper", Vector2(610, 416))

		&"pram_stroll":
			_active["duration"] = 12.0
			var mom := _make_actor(root, "npc_woman_bag", Vector2(565, 315))
			var pram := _make_prop(root, "prop_pram", Vector2(576, 319), 1, 0.82)
			_active["actors"] = [mom, pram]
			_active["bubbles"] = [_make_bubble(mom, "Spokojny spacer...")]
			_active["extra"] = {"pts": [Vector2(565, 315), Vector2(655, 345), Vector2(755, 326), Vector2(675, 224)]}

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
			_move_actor_sprite(actors[0], _sample_polyline(pts, clampf(t / (dur * 0.85), 0.0, 1.0)), t, 12.0)
			_move_actor_sprite(actors[1], _sample_polyline(pts, clampf((t - 0.85) / (dur * 0.85), 0.0, 1.0)), t + 0.5, 12.0)
			if bubbles.size() >= 2:
				(bubbles[0] as Label).visible = t < 3.5
				(bubbles[1] as Label).visible = t > 1.8 and t < 6.0
		&"postman_rounds":
			var pts: Array = extra["pts"]
			_move_actor_sprite(actors[0], _sample_polyline(pts, clampf(t / dur, 0.0, 1.0)), t, 8.0)
		&"pram_stroll":
			var pts: Array = extra["pts"]
			var p := _sample_polyline(pts, clampf(t / dur, 0.0, 1.0))
			_move_actor_sprite(actors[0], p, t, 6.0)
			(actors[1] as Node2D).position = p + Vector2(10, 3)
		&"bench_gossip":
			var step := int(t / 2.8) % GOSSIP_LINES.size()
			(bubbles[0] as Label).visible = (step % 2 == 0)
			(bubbles[1] as Label).visible = (step % 2 == 1)
			(bubbles[0] as Label).text = GOSSIP_LINES[step]
			(bubbles[1] as Label).text = GOSSIP_LINES[step]
		&"carpet_beating":
			var beat := int(t * 3.2) % 2
			((actors[1] as Node2D).get_node("Sprite") as Sprite2D).frame = beat
			((actors[0] as Node2D).get_node("Sprite") as Sprite2D).frame = 3 + beat
			extra["beat_t"] = float(extra["beat_t"]) - delta
			if float(extra["beat_t"]) <= 0.0:
				extra["beat_t"] = 1.6
				_play_sfx(&"env_carpet", Vector2(674, 212))
		&"kids_football":
			var phase := fmod(t * 0.9, 2.0)
			var u := phase if phase <= 1.0 else (2.0 - phase)
			var base_p := Vector2(944, 146).lerp(Vector2(980, 130), u)
			(actors[2] as Node2D).position = Vector2(base_p.x, base_p.y - sin(u * PI) * 10.0)
			((actors[0] as Node2D).get_node("Sprite") as Sprite2D).frame = 1 if int(t * 5.0) % 2 == 0 else 2
			((actors[1] as Node2D).get_node("Sprite") as Sprite2D).frame = 2 if int(t * 5.0) % 2 == 0 else 1
			extra["kick_t"] = float(extra["kick_t"]) - delta
			if float(extra["kick_t"]) <= 0.0:
				extra["kick_t"] = 1.8
				_play_sfx(&"env_ball", base_p)
		&"pigeons_flock":
			var fly_phase := t > 5.0
			if fly_phase and not bool(extra["flew"]):
				extra["flew"] = true
				_play_sfx(&"env_pigeons", Vector2(676, 238))
			for i in range(actors.size()):
				var p_nd: Node2D = actors[i]
				var sp: Sprite2D = p_nd.get_node("Sprite")
				if fly_phase:
					sp.frame = 2 + (int(t * 11.0 + i) % 2)
					p_nd.position += Vector2(20.0 + i * 3.0, -26.0 - i * 2.0) * delta
				else:
					sp.frame = int(t * 2.4 + i * 0.7) % 2
		&"cat_on_maluch":
			((actors[0] as Node2D).get_node("Sprite") as Sprite2D).frame = int(t * 2.0) % 2
		&"janitor_sweeping":
			var jan: Node2D = actors[0]
			(jan.get_node("Sprite") as Sprite2D).frame = 1 if int(t * 3.5) % 2 == 0 else 0
			jan.position = Vector2(560.0 + sin(t * 0.7) * 16.0, 266.0 - sin(t * 0.7) * 8.0)
		&"laundry_yard":
			((actors[1] as Node2D).get_node("Sprite") as Sprite2D).frame = int(t * 2.2) % 2
		&"stray_dog":
			var dog: Node2D = actors[0]
			var sp: Sprite2D = dog.get_node("Sprite")
			var pts: Array = extra["pts"]
			var u := clampf(t / dur, 0.0, 1.0)
			if u > 0.45 and u < 0.65:
				sp.frame = 0
				if not bool(extra["barked"]):
					extra["barked"] = true
					_play_sfx(&"env_dog_bark", dog.position)
			else:
				var walk_u := u if u <= 0.45 else (0.45 + (u - 0.65) * (0.55 / 0.35))
				var new_p := _sample_polyline(pts, clampf(walk_u, 0.0, 1.0))
				sp.flip_h = (new_p.x < dog.position.x)
				dog.position = new_p
				sp.frame = 1 + (int(t * 8.0) % 2)
		&"parking_argument":
			var step := int(t / 2.5) % PARKING_LINES.size()
			(bubbles[0] as Label).visible = (step % 2 == 0)
			(bubbles[1] as Label).visible = (step % 2 == 1)
			(bubbles[0] as Label).text = PARKING_LINES[step]
			(bubbles[1] as Label).text = PARKING_LINES[step]


func _sample_polyline(pts: Array, u: float) -> Vector2:
	if pts.size() <= 1:
		return pts[0] if not pts.is_empty() else Vector2.ZERO
	var scaled := clampf(u, 0.0, 1.0) * float(pts.size() - 1)
	var idx := clampi(int(floor(scaled)), 0, pts.size() - 2)
	return (pts[idx] as Vector2).lerp(pts[idx + 1] as Vector2, scaled - float(idx))


func _move_actor_sprite(nd: Node2D, target: Vector2, t: float, fps: float) -> void:
	var diff := target - nd.position
	nd.position = target
	var sp: Sprite2D = nd.get_node("Sprite")
	var back := diff.y < -0.15
	sp.flip_h = diff.x < -0.05
	sp.frame = (3 if back else 0) + 1 + (int(t * fps) % 2)


func _make_actor(parent: Node2D, tex_key: String, pos: Vector2) -> Node2D:
	var h := Node2D.new()
	h.position = pos
	var sp := Sprite2D.new()
	sp.name = "Sprite"
	sp.texture = _textures.get(tex_key, _textures.get("npc_worker"))
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.hframes = 6
	sp.frame = 0
	sp.scale = Vector2(0.68, 0.68)
	sp.offset = Vector2(0, -14)
	h.add_child(sp)
	parent.add_child(h)
	return h


func _make_prop(parent: Node2D, tex_key: String, pos: Vector2, hframes: int, sc: float) -> Node2D:
	var h := Node2D.new()
	h.position = pos
	var sp := Sprite2D.new()
	sp.name = "Sprite"
	sp.texture = _textures.get(tex_key)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.hframes = hframes
	sp.frame = 0
	sp.scale = Vector2(sc, sc)
	h.add_child(sp)
	parent.add_child(h)
	return h


func _make_bubble(parent: Node2D, text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = Vector2(-38, -32)
	lbl.custom_minimum_size = Vector2(76, 11)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 6)
	lbl.add_theme_color_override("font_color", Palette.INK_TEXT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.PAPER_FORM
	sb.border_color = Palette.INK
	sb.set_border_width_all(1)
	sb.set_content_margin_all(1)
	lbl.add_theme_stylebox_override("normal", sb)
	parent.add_child(lbl)
	return lbl


func _play_sfx(sfx_id: StringName, world_pos: Vector2) -> void:
	if AudioManager != null and AudioManager.has_method("play_world_sfx"):
		AudioManager.play_world_sfx(sfx_id, world_pos, &"NPC")


func _clear_active() -> void:
	if _active.has("root") and is_instance_valid(_active["root"]):
		(_active["root"] as Node).queue_free()
	_active.clear()
