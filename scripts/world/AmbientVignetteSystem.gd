class_name AmbientVignetteSystem
extends Node2D
## System 15 rzadkich, humorystycznych scenek środowiskowych z osiedla roku 1984 (v0.3).
## - Każda scenka ma lokalizację, warunki pory dnia/pogody, własną animację, dźwięk i cooldown.
## - Działają dyskretnie w tle (maks. 1 główna scenka naraz + lekkie tło), nigdy nie blokują UI.
## - Wspólny Y-sort z pieszymi i ruchem ulicznym.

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
]

const GOSSIP_LINES := [
	"Słyszała pani?",
	"A podobno rzucili...",
	"Ja tam swoje wiem!",
	"W kolejce od piątej!",
]

const PARKING_LINES := [
	"To mój boks!",
	"Na 5 minut stanąłem!",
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
var _cooldowns: Dictionary = {}   # StringName -> float remaining
var _next_roll_timer := 10.0
var _active: Dictionary = {}      # aktualna główna scenka
var _morning_milk_node: Node2D = null
var _static_props_ready := false


func _ready() -> void:
	y_sort_enabled = true
	_rng.randomize()
	_load_textures()
	_setup_morning_milk_layer()


func _load_textures() -> void:
	var char_paths := [
		"npc_milicjant", "npc_pickpocket", "npc_babcia_kiosk", "npc_retiree",
		"npc_woman_bag", "npc_janitor", "npc_worker", "npc_kid_a", "npc_kid_b",
	]
	for n in char_paths:
		var p := "res://assets/sprites/characters/%s.png" % n
		if ResourceLoader.exists(p):
			_textures[n] = load(p) as Texture2D

	var prop_paths := [
		"prop_pigeon", "prop_dog", "prop_ball", "prop_milk_crates",
		"prop_carpet", "prop_laundry", "prop_dumpster",
	]
	for n in prop_paths:
		var p := "res://assets/sprites/props/%s.png" % n
		if ResourceLoader.exists(p):
			_textures[n] = load(p) as Texture2D


func _setup_morning_milk_layer() -> void:
	if _static_props_ready:
		return
	_static_props_ready = true
	_morning_milk_node = Node2D.new()
	_morning_milk_node.name = "MorningMilkCrates"
	_morning_milk_node.y_sort_enabled = true
	_morning_milk_node.visible = false
	for pos in [Vector2(124, 152), Vector2(218, 108)]:
		var sp := Sprite2D.new()
		sp.texture = _textures.get("prop_milk_crates")
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.position = pos
		sp.scale = Vector2(0.72, 0.72)
		_morning_milk_node.add_child(sp)
	add_child(_morning_milk_node)


func bind_traffic(traffic: TrafficSystem) -> void:
	traffic_ref = traffic


func set_environment_state(period: int, weather: int, day_num: int, suspicion: float) -> void:
	current_period = period
	current_weather = weather
	current_day = day_num
	current_suspicion = suspicion
	# Rano pod klatkami naturalnie stoją skrzynki z mlekiem!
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
		_next_roll_timer = _rng.randf_range(20.0, 36.0)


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
		&"carpet_beating", &"laundry_yard":
			return not rainy and not evening
		&"bench_gossip", &"babcia_kiosk":
			return not heavy and not evening
		&"milk_delivery":
			return morning
		&"janitor_sweeping":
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
	var chosen: StringName = pool[_rng.randi() % pool.size()]
	trigger_vignette(chosen)


## Uruchamia wybraną scenkę środowiskową (używane przez losowanie i testy).
func trigger_vignette(vid: StringName) -> bool:
	if not VIGNETTE_IDS.has(vid):
		return false
	_clear_active()

	var root := Node2D.new()
	root.name = "Vignette_%s" % String(vid)
	root.y_sort_enabled = true
	add_child(root)

	_active = {
		"id": vid,
		"root": root,
		"t": 0.0,
		"duration": 10.0,
		"actors": [],
		"bubbles": [],
		"extra": {},
	}
	_cooldowns[vid] = 110.0

	match vid:
		&"milicjant_chase":
			_active["duration"] = 10.5
			var thief := _make_actor(root, "npc_pickpocket", Vector2(118, 158))
			var cop := _make_actor(root, "npc_milicjant", Vector2(86, 174))
			var b1 := _make_bubble(thief, "W nogi!")
			var b2 := _make_bubble(cop, "Stój, obywatelu!")
			_active["actors"] = [thief, cop]
			_active["bubbles"] = [b1, b2]
			_active["extra"] = {
				"pts": [Vector2(118, 158), Vector2(246, 128), Vector2(318, 148), Vector2(374, 168), Vector2(492, 126), Vector2(560, 140)],
			}
			_play_sfx(&"npc_whistle", Vector2(200, 150))

		&"babcia_kiosk":
			_active["duration"] = 12.0
			var babcia := _make_actor(root, "npc_babcia_kiosk", Vector2(368, 168))
			var b := _make_bubble(babcia, "Co dziś w Expressie?")
			_active["actors"] = [babcia]
			_active["bubbles"] = [b]
			_play_sfx(&"npc_newspaper", Vector2(368, 168))

		&"bench_gossip":
			_active["duration"] = 12.0
			var p1 := _make_actor(root, "npc_woman_bag", Vector2(420, 182))
			var p2 := _make_actor(root, "npc_retiree", Vector2(436, 186))
			(p2.get_node("Sprite") as Sprite2D).flip_h = true
			var b1 := _make_bubble(p1, GOSSIP_LINES[0])
			var b2 := _make_bubble(p2, "")
			b2.visible = false
			_active["actors"] = [p1, p2]
			_active["bubbles"] = [b1, b2]
			_play_sfx(&"npc_chatter", Vector2(428, 184))

		&"carpet_beating":
			_active["duration"] = 11.0
			var rug := _make_prop(root, "prop_carpet", Vector2(328, 56), 2, 0.82)
			var person := _make_actor(root, "npc_woman_bag", Vector2(336, 70))
			var b := _make_bubble(person, "Trzepu, trzepu!")
			_active["actors"] = [person, rug]
			_active["bubbles"] = [b]
			_active["extra"] = {"beat_t": 0.4}

		&"kids_football":
			_active["duration"] = 11.5
			var k1 := _make_actor(root, "npc_kid_a", Vector2(342, 86))
			var k2 := _make_actor(root, "npc_kid_b", Vector2(378, 96))
			(k2.get_node("Sprite") as Sprite2D).flip_h = true
			var ball := _make_prop(root, "prop_ball", Vector2(352, 88), 1, 0.78)
			var b1 := _make_bubble(k1, "Podaj, Boniek!")
			_active["actors"] = [k1, k2, ball]
			_active["bubbles"] = [b1]
			_active["extra"] = {"kick_t": 0.5}

		&"pigeons_flock":
			_active["duration"] = 9.5
			var flock: Array[Node2D] = []
			for pt in [Vector2(308, 148), Vector2(322, 152), Vector2(314, 158), Vector2(328, 144)]:
				flock.append(_make_prop(root, "prop_pigeon", pt, 4, 0.9))
			_active["actors"] = flock
			_active["extra"] = {"flew": false}

		&"janitor_sweeping":
			_active["duration"] = 11.0
			var jan := _make_actor(root, "npc_janitor", Vector2(184, 126))
			var b := _make_bubble(jan, "Porządek w bloku!")
			_active["actors"] = [jan]
			_active["bubbles"] = [b]

		&"neighbor_maluch":
			_active["duration"] = 12.0
			var mech := _make_actor(root, "npc_worker", Vector2(72, 244))
			var b := _make_bubble(mech, "Świeca zalana...")
			_active["actors"] = [mech]
			_active["bubbles"] = [b]
			_play_sfx(&"env_tools", Vector2(72, 244))

		&"horse_cart_edge":
			_active["duration"] = 14.0
			if traffic_ref != null:
				traffic_ref.spawn_horse_cart()
			_play_sfx(&"veh_horse_cart", Vector2(200, 260))

		&"overflowing_dumpster":
			_active["duration"] = 11.5
			var bin := _make_prop(root, "prop_dumpster", Vector2(246, 118), 2, 0.88)
			(bin.get_node("Sprite") as Sprite2D).frame = 1
			var jan := _make_actor(root, "npc_janitor", Vector2(260, 124))
			(jan.get_node("Sprite") as Sprite2D).flip_h = true
			var b := _make_bubble(jan, "Znowu nie domknęli!")
			_active["actors"] = [jan, bin]
			_active["bubbles"] = [b]

		&"milk_delivery":
			_active["duration"] = 10.0
			var crate := _make_prop(root, "prop_milk_crates", Vector2(128, 154), 1, 0.8)
			var worker := _make_actor(root, "npc_worker", Vector2(142, 150))
			var b := _make_bubble(worker, "Świeże mleko!")
			_active["actors"] = [worker, crate]
			_active["bubbles"] = [b]

		&"laundry_yard":
			_active["duration"] = 12.5
			var line := _make_prop(root, "prop_laundry", Vector2(276, 86), 2, 0.85)
			var lady := _make_actor(root, "npc_woman_bag", Vector2(266, 98))
			var b := _make_bubble(lady, "Byle nie padało...")
			_active["actors"] = [lady, line]
			_active["bubbles"] = [b]

		&"stray_dog":
			_active["duration"] = 10.5
			var dog := _make_prop(root, "prop_dog", Vector2(248, 126), 3, 0.78)
			_active["actors"] = [dog]
			_active["extra"] = {
				"pts": [Vector2(248, 126), Vector2(318, 148), Vector2(290, 206), Vector2(256, 202)],
				"barked": false,
			}

		&"parking_argument":
			_active["duration"] = 11.0
			var a1 := _make_actor(root, "npc_worker", Vector2(204, 226))
			var a2 := _make_actor(root, "npc_retiree", Vector2(222, 230))
			(a2.get_node("Sprite") as Sprite2D).flip_h = true
			var b1 := _make_bubble(a1, PARKING_LINES[0])
			var b2 := _make_bubble(a2, "")
			b2.visible = false
			_active["actors"] = [a1, a2]
			_active["bubbles"] = [b1, b2]
			_play_sfx(&"npc_chatter", Vector2(212, 228))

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
			_move_actor_sprite(actors[0], p_thief, t, 12.0)
			_move_actor_sprite(actors[1], p_cop, t + 0.5, 12.0)
			if bubbles.size() >= 2:
				(bubbles[0] as Label).visible = t < 3.5
				(bubbles[1] as Label).visible = t > 1.8 and t < 6.0

		&"bench_gossip":
			var step := int(t / 2.8) % GOSSIP_LINES.size()
			var b1: Label = bubbles[0]
			var b2: Label = bubbles[1]
			b1.visible = (step % 2 == 0)
			b2.visible = (step % 2 == 1)
			b1.text = GOSSIP_LINES[step]
			b2.text = GOSSIP_LINES[step]

		&"carpet_beating":
			var rug_sp: Sprite2D = (actors[1] as Node2D).get_node("Sprite")
			var person_sp: Sprite2D = (actors[0] as Node2D).get_node("Sprite")
			var beat := int(t * 3.2) % 2
			rug_sp.frame = beat
			person_sp.frame = 3 + beat
			extra["beat_t"] = float(extra["beat_t"]) - delta
			if float(extra["beat_t"]) <= 0.0:
				extra["beat_t"] = 1.6
				_play_sfx(&"env_carpet", Vector2(328, 62))

		&"kids_football":
			var k1_sp: Sprite2D = (actors[0] as Node2D).get_node("Sprite")
			var k2_sp: Sprite2D = (actors[1] as Node2D).get_node("Sprite")
			var ball: Node2D = actors[2]
			var phase := fmod(t * 0.9, 2.0)
			var u := phase if phase <= 1.0 else (2.0 - phase)
			var base_p := Vector2(346, 88).lerp(Vector2(374, 95), u)
			var arc := sin(u * PI) * 9.0
			ball.position = Vector2(base_p.x, base_p.y - arc)
			k1_sp.frame = 1 if int(t * 5.0) % 2 == 0 else 2
			k2_sp.frame = 2 if int(t * 5.0) % 2 == 0 else 1
			extra["kick_t"] = float(extra["kick_t"]) - delta
			if float(extra["kick_t"]) <= 0.0:
				extra["kick_t"] = 1.8
				_play_sfx(&"env_ball", base_p)

		&"pigeons_flock":
			var fly_phase := t > 5.0
			if fly_phase and not bool(extra["flew"]):
				extra["flew"] = true
				_play_sfx(&"env_pigeons", Vector2(318, 148))
			for i in range(actors.size()):
				var p_nd: Node2D = actors[i]
				var sp: Sprite2D = p_nd.get_node("Sprite")
				if fly_phase:
					sp.frame = 2 + (int(t * 11.0 + i) % 2)
					p_nd.position += Vector2(18.0 + i * 3.0, -24.0 - i * 2.0) * delta
				else:
					sp.frame = int(t * 2.4 + i * 0.7) % 2
					p_nd.position.x += sin(t * 1.5 + i) * 3.0 * delta

		&"janitor_sweeping":
			var jan: Node2D = actors[0]
			var sp: Sprite2D = jan.get_node("Sprite")
			sp.frame = 1 if int(t * 3.5) % 2 == 0 else 0
			jan.position = Vector2(184.0 + sin(t * 0.7) * 14.0, 126.0 - sin(t * 0.7) * 6.0)

		&"laundry_yard":
			var line_sp: Sprite2D = (actors[1] as Node2D).get_node("Sprite")
			line_sp.frame = int(t * 2.2) % 2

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
			var b1: Label = bubbles[0]
			var b2: Label = bubbles[1]
			b1.visible = (step % 2 == 0)
			b2.visible = (step % 2 == 1)
			b1.text = PARKING_LINES[step]
			b2.text = PARKING_LINES[step]
			var s1: Sprite2D = (actors[0] as Node2D).get_node("Sprite")
			var s2: Sprite2D = (actors[1] as Node2D).get_node("Sprite")
			s1.frame = 1 if b1.visible and int(t * 4.0) % 2 == 0 else 0
			s2.frame = 1 if b2.visible and int(t * 4.0) % 2 == 0 else 0


func _sample_polyline(pts: Array, u: float) -> Vector2:
	if pts.size() <= 1:
		return pts[0] if not pts.is_empty() else Vector2.ZERO
	var scaled := clampf(u, 0.0, 1.0) * float(pts.size() - 1)
	var idx := clampi(int(floor(scaled)), 0, pts.size() - 2)
	var frac := scaled - float(idx)
	return (pts[idx] as Vector2).lerp(pts[idx + 1] as Vector2, frac)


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
	sp.texture = _textures.get(tex_key)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.hframes = 6
	sp.frame = 0
	sp.scale = Vector2(0.62, 0.62)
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
	lbl.position = Vector2(-36, -31)
	lbl.custom_minimum_size = Vector2(72, 11)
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
	if AudioManager == null:
		return
	if AudioManager.has_method("play_world_sfx"):
		AudioManager.play_world_sfx(sfx_id, world_pos, &"NPC")


func _clear_active() -> void:
	if _active.has("root") and is_instance_valid(_active["root"]):
		(_active["root"] as Node).queue_free()
	_active.clear()
