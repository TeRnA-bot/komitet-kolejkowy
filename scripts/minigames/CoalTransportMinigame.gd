class_name CoalTransportMinigame
extends MinigameBase
## ETAP 6 (v0.9) – TRANSPORT WĘGLA DO PIWNICY (prawdziwa piwnica PRL lat 80., długa trasa, kamera, BFS!).
## • Cała piwnica (1360 × 480 px) pokryta teksturami i sprite'ami pixel-art (beton, mur z cegłą,
##   drzwi boksów, rury, filary, skrzynki, regał ze słoikami, stary rower, wiadra, kałuże, stos węgla).
## • Wygładzona kamera podążająca za metalowym wózkiem (HUD nieruchomy na ekranie!).
## • 2 alternatywne korytarze + pomieszczenie środkowe + przechodzący mieszkaniec piwnicy.
## • Losowe przeszkody zmienne między dniami, zawsze walidowane algorytmem BFS z pełnym rozmiarem wózka!

const WORLD_SIZE := Vector2(1360.0, 480.0)
const VIEW_RECT := Rect2(14, 38, 612, 274)
const START_POS := Vector2(78.0, 240.0)
const GOAL_RECT := Rect2(1218.0, 186.0, 108.0, 108.0)
const CART_HALF := Vector2(14.0, 11.0)
const MAX_BAGS := 6

## Stałe mury i boksy piwniczne tworzące długą trasę z zakrętami, 2 korytarzami i halą środkową!
const STATIC_WALLS := [
	# Lewy centralny blok boksów (dzieli start na Korytarz Północny i Korytarz Południowy)
	{"rect": Rect2(204, 174, 336, 132), "kind": &"boxes", "label": "BOKSY KL. I"},
	# Prawy blok pomieszczeń gospodarczych (druga sekcja z przełączką w połowie!)
	{"rect": Rect2(692, 168, 344, 140), "kind": &"boxes", "label": "SUSZARNIA / BOKSY KL. II"},
	# Wąskie przewężenia murów na północy i południu
	{"rect": Rect2(540, 24, 52, 86),    "kind": &"wall",  "label": "MUR"},
	{"rect": Rect2(560, 368, 56, 88),   "kind": &"wall",  "label": "MUR"},
	{"rect": Rect2(1078, 24, 52, 92),   "kind": &"wall",  "label": "MUR"},
	{"rect": Rect2(1078, 368, 52, 88),  "kind": &"wall",  "label": "MUR"},
]

## Pula kandydatów na losowe przeszkody piwniczne (zmienne między dniami, walidowane BFS!)
const RANDOM_OBSTACLE_SLOTS := [
	{"rect": Rect2(276, 46, 44, 34),   "kind": &"crates", "solid": true},
	{"rect": Rect2(436, 126, 48, 28),  "kind": &"pipes",  "solid": true},
	{"rect": Rect2(318, 386, 36, 36),  "kind": &"pillar", "solid": true},
	{"rect": Rect2(476, 326, 44, 24),  "kind": &"bike",   "solid": true},
	{"rect": Rect2(624, 212, 36, 56),  "kind": &"shelf",  "solid": true},
	{"rect": Rect2(764, 48, 24, 24),   "kind": &"bucket", "solid": true},
	{"rect": Rect2(920, 120, 44, 34),  "kind": &"crates", "solid": true},
	{"rect": Rect2(812, 396, 48, 28),  "kind": &"pipes",  "solid": true},
	{"rect": Rect2(968, 336, 24, 24),  "kind": &"bucket", "solid": true},
	{"rect": Rect2(1148, 178, 36, 36), "kind": &"pillar", "solid": true},
]

const PUDDLE_SLOTS := [
	Rect2(354, 72, 56, 44),
	Rect2(602, 118, 56, 44),
	Rect2(832, 66, 56, 44),
	Rect2(734, 332, 56, 44),
	Rect2(1126, 266, 56, 44),
]

var active_obstacles: Array[Dictionary] = [] # STATIC_WALLS + wybrane losowe solidne przeszkody
var active_puddles: Array[Rect2] = []
var verified_bfs_path: Array[Vector2] = []

var cart_pos: Vector2 = START_POS
var cart_vel: Vector2 = Vector2.ZERO
var cart_angle: float = 0.0
var prev_angle: float = 0.0
var bag_shift: Vector2 = Vector2.ZERO
var bags_left: int = MAX_BAGS
var stability: float = 100.0
var time_left: float = 78.0
var bump_cooldown: float = 0.0
var shake_time: float = 0.0
var wheel_sfx_dist: float = 0.0
var spilled_spots: Array[Vector2] = []
var route_chosen: String = "korytarz piwniczny"

# Przechodzący mieszkaniec w hali środkowej (omijalny!)
var walker_pos := Vector2(616.0, 290.0)
var walker_dir := 1.0

# Płynna kamera podążająca za wózkiem w świecie 1360×480!
var cam_offset: Vector2 = Vector2.ZERO

var _status_msg: String = "Steruj wózkiem [WASD / Strzałki]. [Shift] = ostrożnie przez kałuże i zakręty."
var _textures: Dictionary = {}
var _npc_tex: Texture2D
var _canvas: Control


func _ready() -> void:
	init_minigame(&"coal_transport", "Transport węgla do piwnicy")
	time_left = 84.0 - float(difficulty) * 6.0 + (12.0 if has_member(&"neighbor") else 0.0)
	_load_textures()
	_generate_validated_layout()
	_update_camera(1.0)
	_build_ui()
	build_tutorial_banner(self, "Przewieź 6 worków węgla długą trasą piwniczną (1360 px) do składu opału! [WASD/Strzałki] kierują wózkiem, [Shift] stabilizuje worki na kałużach i zakrętach.", 38.0)


func _load_textures() -> void:
	_textures.clear()
	for k in [
		"floor_concrete", "wall_plaster", "box_door", "cellar_pillar",
		"cellar_crates", "cellar_pipes", "cellar_shelf", "cellar_bike",
		"cellar_bucket", "cellar_puddle", "coal_pile", "coal_bag", "metal_cart",
	]:
		var p := "res://assets/sprites/cellar/%s.png" % k
		if ResourceLoader.exists(p):
			_textures[k] = load(p) as Texture2D
	if ResourceLoader.exists("res://assets/sprites/characters/npc_kazimierz.png"):
		_npc_tex = load("res://assets/sprites/characters/npc_kazimierz.png") as Texture2D


func _generate_validated_layout() -> void:
	var day_n := GameState.campaign.day_number if GameState.campaign_mode else 1
	var day_key := GameState.campaign.get_day_key() if GameState.campaign_mode else "quick"
	var chosen_ob_indices: Array[int] = []
	var chosen_pud_indices: Array[int] = []

	if GameState.campaign_mode and GameState.daily_coal_layouts.has(day_key):
		var saved: Dictionary = GameState.daily_coal_layouts[day_key]
		for oi in saved.get("obstacles", []):
			chosen_ob_indices.append(int(oi))
		for pi in saved.get("puddles", []):
			chosen_pud_indices.append(int(pi))
	else:
		var seed_v := (GameState.campaign.campaign_seed if GameState.campaign_mode else 198409) + day_n * 97
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_v
		var want_obs := clampi(5 + difficulty, 5, 7)
		var want_puds := clampi(3 + (day_n % 2), 3, 4)

		for _attempt in range(30):
			var idx_pool: Array[int] = []
			for i in range(RANDOM_OBSTACLE_SLOTS.size()):
				idx_pool.append(i)
			chosen_ob_indices.clear()
			for _k in range(want_obs):
				var pick := rng.randi() % idx_pool.size()
				chosen_ob_indices.append(idx_pool[pick])
				idx_pool.remove_at(pick)
			var test_obs := _combine_obstacles(chosen_ob_indices)
			var path := validate_navigable_path(test_obs, CART_HALF)
			if not path.is_empty():
				verified_bfs_path = path
				break

		var p_pool: Array[int] = []
		for i in range(PUDDLE_SLOTS.size()):
			p_pool.append(i)
		for _k in range(want_puds):
			var pick := rng.randi() % p_pool.size()
			chosen_pud_indices.append(p_pool[pick])
			p_pool.remove_at(pick)

		if GameState.campaign_mode:
			GameState.daily_coal_layouts[day_key] = {
				"obstacles": chosen_ob_indices.duplicate(),
				"puddles": chosen_pud_indices.duplicate(),
			}

	active_obstacles = _combine_obstacles(chosen_ob_indices)
	active_puddles.clear()
	for pi in chosen_pud_indices:
		if pi >= 0 and pi < PUDDLE_SLOTS.size():
			active_puddles.append(PUDDLE_SLOTS[pi])

	if verified_bfs_path.is_empty():
		verified_bfs_path = validate_navigable_path(active_obstacles, CART_HALF)
		if verified_bfs_path.is_empty():
			# Bezpieczny fallback bez przeszkód losowych
			active_obstacles = _combine_obstacles([])
			verified_bfs_path = validate_navigable_path(active_obstacles, CART_HALF)


static func _combine_obstacles(rand_indices: Array[int]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for w in STATIC_WALLS:
		out.append((w as Dictionary).duplicate(true))
	for idx in rand_indices:
		if idx >= 0 and idx < RANDOM_OBSTACLE_SLOTS.size():
			out.append((RANDOM_OBSTACLE_SLOTS[idx] as Dictionary).duplicate(true))
	return out


## Walidacja przejezdności BFS z pełnym uwzględnieniem rozmiaru wózka CART_HALF (7.4)!
static func validate_navigable_path(obstacles: Array[Dictionary], half_ext: Vector2) -> Array[Vector2]:
	const STEP := 20.0
	var cols := int(WORLD_SIZE.x / STEP)
	var rows := int(WORLD_SIZE.y / STEP)
	var margin := half_ext + Vector2(3.0, 3.0)

	var start_c := Vector2i(int(START_POS.x / STEP), int(START_POS.y / STEP))
	var goal_center := GOAL_RECT.get_center()
	var goal_c := Vector2i(int(goal_center.x / STEP), int(goal_center.y / STEP))

	var visited := {}
	var parent := {}
	var queue: Array[Vector2i] = [start_c]
	visited[start_c] = true
	var found := false

	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if cur.distance_to(goal_c) <= 2.0:
			goal_c = cur
			found = true
			break
		for d in dirs:
			var nxt: Vector2i = cur + d
			if nxt.x < 1 or nxt.x >= cols - 1 or nxt.y < 1 or nxt.y >= rows - 1:
				continue
			if visited.has(nxt):
				continue
			var world_p := Vector2(nxt.x * STEP + STEP * 0.5, nxt.y * STEP + STEP * 0.5)
			if _rect_collides_static(world_p, margin, obstacles):
				continue
			visited[nxt] = true
			parent[nxt] = cur
			queue.append(nxt)

	if not found:
		return []
	var path: Array[Vector2] = []
	var node := goal_c
	while node != start_c:
		path.push_front(Vector2(node.x * STEP + STEP * 0.5, node.y * STEP + STEP * 0.5))
		node = parent[node]
	path.append(goal_center)
	return path


static func _rect_collides_static(pos: Vector2, half_ext: Vector2, obstacles: Array[Dictionary]) -> bool:
	var cr := Rect2(pos - half_ext, half_ext * 2.0)
	if cr.position.x < 24.0 or cr.end.x > WORLD_SIZE.x - 24.0 or cr.position.y < 24.0 or cr.end.y > WORLD_SIZE.y - 24.0:
		return true
	for ob in obstacles:
		var r: Rect2 = ob["rect"]
		if cr.intersects(r):
			return true
	return false


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.name = "CoalCellarView"
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_scene)
	add_child(_canvas)

	var bar := HBoxContainer.new()
	bar.position = Vector2(14, 318)
	bar.size = Vector2(612, 32)
	bar.z_index = 8
	bar.add_theme_constant_override("separation", 6)
	add_child(bar)

	var reset_btn := Button.new()
	reset_btn.add_theme_font_size_override("font_size", 7)
	reset_btn.text = "Wróć do zsypu (start)"
	reset_btn.pressed.connect(func() -> void:
		if not finished:
			cart_pos = START_POS
			cart_vel = Vector2.ZERO
			stability = minf(100.0, stability + 20.0)
			_status_msg = "Cofnięto wózek do zsypu — wybierz korytarz północny lub południowy!"
	)
	bar.add_child(reset_btn)

	var abort_btn := Button.new()
	abort_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	abort_btn.add_theme_font_size_override("font_size", 7)
	abort_btn.text = "Przerwij kurs i zdaj to, co udało się przewieźć"
	abort_btn.pressed.connect(func() -> void: finish_delivery(false))
	bar.add_child(abort_btn)


func _process(delta: float) -> void:
	if finished:
		return
	elapsed_time += delta
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		finish_delivery(false)
		return

	# Animowany mieszkaniec piwnicy w korytarzu środkowym
	walker_pos.y += walker_dir * 26.0 * delta
	if walker_pos.y > 350.0:
		walker_dir = -1.0
	elif walker_pos.y < 140.0:
		walker_dir = 1.0

	var inp := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): inp.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): inp.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): inp.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): inp.x += 1.0
	step_cart_physics(delta, inp, Input.is_key_pressed(KEY_SHIFT))
	_update_camera(delta)
	_canvas.queue_redraw()


func _update_camera(delta: float) -> void:
	# Kamera podąża za wózkiem z lekkim wyprzedzeniem w stronę jazdy i ograniczeniem do WORLD_SIZE!
	var look_ahead := cart_vel.normalized() * 48.0 if cart_vel.length() > 15.0 else Vector2(40.0, 0.0)
	var desired := (cart_pos + look_ahead) - VIEW_RECT.size * 0.5
	desired.x = clampf(desired.x, 0.0, WORLD_SIZE.x - VIEW_RECT.size.x)
	desired.y = clampf(desired.y, 0.0, WORLD_SIZE.y - VIEW_RECT.size.y)
	cam_offset = cam_offset.lerp(desired, clampf(delta * 6.5, 0.0, 1.0))


func step_cart_physics(delta: float, input_vec: Vector2, cautious: bool = false) -> void:
	if finished:
		return
	if bump_cooldown > 0.0:
		bump_cooldown = maxf(0.0, bump_cooldown - delta)
	if shake_time > 0.0:
		shake_time = maxf(0.0, shake_time - delta)

	var in_puddle := _is_in_puddle(cart_pos)
	var accel := 210.0 if cautious else 340.0
	var max_spd := 76.0 if cautious else (136.0 if has_member(&"neighbor") else 124.0)
	var friction := 1.4 if in_puddle else 4.4

	if input_vec.length_squared() > 0.01:
		cart_vel += input_vec.normalized() * accel * delta
	else:
		cart_vel = cart_vel.move_toward(Vector2.ZERO, max_spd * friction * delta)

	if cart_vel.length() > max_spd:
		cart_vel = cart_vel.normalized() * max_spd

	prev_angle = cart_angle
	if cart_vel.length() > 6.0:
		cart_angle = lerp_angle(cart_angle, cart_vel.angle(), clampf(delta * 8.5, 0.0, 1.0))

	# Przesuwanie się worków węgla przy gwałtownych skrętach (7.5)!
	var ang_diff := wrapf(cart_angle - prev_angle, -PI, PI)
	var turn_force := absf(ang_diff) * cart_vel.length() * 0.14
	bag_shift = bag_shift.lerp(Vector2(0.0, clampf(ang_diff * 18.0, -4.0, 4.0)), clampf(delta * 10.0, 0.0, 1.0))
	if not cautious and turn_force > 2.2:
		stability = maxf(0.0, stability - turn_force * 2.5 * delta)
		_status_msg = "Worki przesuwają się na ostrym zakręcie! Zwolnij [Shift]!"

	if in_puddle and cart_vel.length() > 82.0:
		stability -= (30.0 + float(difficulty) * 6.0) * delta
		_status_msg = "ŚLISKA KAŁUŻA! Przytrzymaj [Shift], inaczej wózek wpadnie w poślizg!"
	else:
		stability = minf(100.0, stability + (15.0 if cautious else 6.0) * delta)

	# Ruch X/Y + wykrywanie kolizji ze ścianami, przeszkodami i przechodzącym mieszkańcem!
	var step_dist := cart_vel.length() * delta
	wheel_sfx_dist += step_dist
	if wheel_sfx_dist >= 72.0:
		wheel_sfx_dist = 0.0
		if AudioManager != null:
			AudioManager.play_click()

	var next_x := Vector2(cart_pos.x + cart_vel.x * delta, cart_pos.y)
	if _collides_at(next_x):
		_on_cart_bump(absf(cart_vel.x))
		cart_vel.x = -cart_vel.x * 0.35
	else:
		cart_pos.x = next_x.x

	var next_y := Vector2(cart_pos.x, cart_pos.y + cart_vel.y * delta)
	if _collides_at(next_y):
		_on_cart_bump(absf(cart_vel.y))
		cart_vel.y = -cart_vel.y * 0.35
	else:
		cart_pos.y = next_y.y

	if cart_pos.x > 220.0 and cart_pos.x < 540.0:
		route_chosen = "korytarz północny" if cart_pos.y < 170.0 else "korytarz południowy"

	if stability <= 0.0:
		_drop_coal_bag()

	_update_camera(delta)

	if GOAL_RECT.has_point(cart_pos):
		finish_delivery(true)


func _is_in_puddle(pos: Vector2) -> bool:
	for p: Rect2 in active_puddles:
		if p.has_point(pos):
			return true
	return false


func _collides_at(pos: Vector2) -> bool:
	if _rect_collides_static(pos, CART_HALF, active_obstacles):
		return true
	# Kolizja z przechodzącym mieszkańcem w hali środkowej
	if pos.distance_to(walker_pos) < 18.0:
		return true
	return false


func _on_cart_bump(impact_speed: float) -> void:
	if bump_cooldown > 0.0:
		return
	bump_cooldown = 0.48
	shake_time = 0.25
	var dmg := clampf(impact_speed * 0.38, 12.0, 40.0)
	if has_member(&"uncle"):
		dmg *= 0.75
	stability = maxf(0.0, stability - dmg)
	if AudioManager != null:
		AudioManager.play_error()
	_status_msg = "ŁUP! Wózek uderzył w przeszkodę (-%d%% stabilności)! Utrzymaj worki!" % roundi(dmg)


func _drop_coal_bag() -> void:
	if bags_left <= 0:
		return
	bags_left -= 1
	stability = 74.0
	spilled_spots.append(cart_pos)
	_status_msg = "SPADŁ WOREK WĘGLA! Zostało %d/%d worków na wózku!" % [bags_left, MAX_BAGS]
	if bags_left <= 0:
		finish_delivery(false)


func finish_delivery(reached_goal: bool) -> void:
	if finished:
		return
	var delivered := bags_left if reached_goal else 0
	var tier := OutcomeTier.FAIL
	if reached_goal and delivered >= 6:
		tier = OutcomeTier.PERFECT
	elif reached_goal and delivered >= 4:
		tier = OutcomeTier.SUCCESS
	elif reached_goal and delivered >= 2:
		tier = OutcomeTier.PARTIAL

	var score := delivered * 14 + (int(time_left * 0.4) if reached_goal else 0) + (int(stability * 0.1) if reached_goal else 0)
	var skills: Array[String] = []
	if has_member(&"neighbor"):
		skills.append("Sąsiad (pewne prowadzenie wózka +12s)")
	if has_member(&"uncle"):
		skills.append("Wujek (wzmocnione burty wózka)")

	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"building_delta": 12, "trust_delta": 7, "set_flag": &"coal_stocked"}
			msg = "Wzorowy kurs przez piwnice (%d/6 worków, %s)! Skład opału zapełniony przed mrozami (+12 Stan Techniczny, +7 Zaufania)." % [delivered, route_chosen]
		OutcomeTier.SUCCESS:
			eff = {"building_delta": 8, "trust_delta": 4, "set_flag": &"coal_stocked"}
			msg = "Węgiel dowieziony do składu (%d/6 worków, %s). Kaloryfery mają zapas (+8 Stan Techniczny, +4 Zaufania)." % [delivered, route_chosen]
		OutcomeTier.PARTIAL:
			eff = {"building_delta": 4, "trust_delta": 1}
			msg = "Częściowa dostawa (%d/6 worków) — kilka worków rozsypało się na zakrętach (+4 Stan Techniczny)." % delivered
		_:
			eff = {"building_delta": -7, "trust_delta": -6, "rival_delta": 4}
			msg = "Nie dowieziono węgla do składu! Korytarz zasypany bryłkami (-7 Stan Techniczny, -6 Zaufania)."
	complete_minigame(tier, score, msg, eff, {}, skills)


func _draw_scene() -> void:
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("161513"))

	# Nieruchomy górny pasek HUD
	_canvas.draw_rect(Rect2(14, 8, 612, 24), Color("141617"))
	_canvas.draw_rect(Rect2(14, 8, 612, 24), Palette.UI_BORDER_LIGHT, false, 1.0)
	var pct := clampi(roundi((cart_pos.x / GOAL_RECT.position.x) * 100.0), 0, 100)
	PixelArt.draw_text(_canvas, 22.0, 23.0, "PIWNICA BLOKU NR 14 · TRANSPORT WĘGLA (TRASA: %d%%)" % pct, 8, Palette.AMBER_LAMP)
	var t_col := Palette.PATIENCE_LOW if time_left <= 15.0 else Palette.CREAM
	PixelArt.draw_text(_canvas, 404.0, 23.0, "Czas: %ds · Worki: %d/%d · Stab.: %d%%" % [
		ceili(time_left), bags_left, MAX_BAGS, roundi(stability)
	], 7, t_col)

	# Widok piwnicy przesunięty o kamerę (z lekkim wstrząsem przy uderzeniu!)
	var shake := Vector2(sin(elapsed_time * 65.0) * 3.0, cos(elapsed_time * 52.0) * 2.5) if shake_time > 0.0 else Vector2.ZERO
	var cam := (cam_offset + shake).round()
	var origin := VIEW_RECT.position - cam

	# Przycinamy rysowanie świata dokładnie do okna VIEW_RECT (clip via manual bounds check / draw_set_transform)
	_canvas.draw_rect(VIEW_RECT, Color("292825"))

	# 1. Kafelki betonowej podłogi piwnicy (64×64)
	var fl_tex: Texture2D = _textures.get("floor_concrete", null)
	if fl_tex != null:
		var start_tx := maxi(0, int(floor(cam.x / 64.0)))
		var end_tx := mini(int(ceil(WORLD_SIZE.x / 64.0)), int(ceil((cam.x + VIEW_RECT.size.x) / 64.0)))
		var start_ty := maxi(0, int(floor(cam.y / 64.0)))
		var end_ty := mini(int(ceil(WORLD_SIZE.y / 64.0)), int(ceil((cam.y + VIEW_RECT.size.y) / 64.0)))
		for ty in range(start_ty, end_ty):
			for tx in range(start_tx, end_tx):
				var dr := Rect2(origin + Vector2(tx * 64, ty * 64), Vector2(64, 64))
				if dr.intersects(VIEW_RECT):
					_canvas.draw_texture_rect(fl_tex, dr, false)

	# 2. Mury zewnętrzne piwnicy z tynkiem i cegłą
	var wl_tex: Texture2D = _textures.get("wall_plaster", null)
	for br in [
		Rect2(0, 0, WORLD_SIZE.x, 24),
		Rect2(0, WORLD_SIZE.y - 24, WORLD_SIZE.x, 24),
		Rect2(0, 0, 24, WORLD_SIZE.y),
		Rect2(WORLD_SIZE.x - 24, 0, 24, WORLD_SIZE.y),
	]:
		var sr := Rect2(origin + br.position, br.size)
		if sr.intersects(VIEW_RECT):
			if wl_tex != null:
				_canvas.draw_texture_rect(wl_tex, sr, true)
			else:
				_canvas.draw_rect(sr, Color("4b4740"))

	# 3. Kałuże wody z cieknącej rury (sprite nieregularnej kałuży!)
	var pud_tex: Texture2D = _textures.get("cellar_puddle", null)
	for p: Rect2 in active_puddles:
		var sr := Rect2(origin + p.position, p.size)
		if sr.intersects(VIEW_RECT):
			if pud_tex != null:
				_canvas.draw_texture_rect(pud_tex, sr, false)
			else:
				_canvas.draw_rect(sr, Color(0.2, 0.38, 0.5, 0.7))

	# 4. Zsyp (start) i Skład opału ze stosem węgla (meta)!
	var start_sr := Rect2(origin + Vector2(36, 196), Vector2(82, 88))
	if start_sr.intersects(VIEW_RECT):
		_canvas.draw_rect(start_sr, Color(0.14, 0.13, 0.11, 0.65))
		_canvas.draw_rect(start_sr, Palette.AMBER_LAMP, false, 1.5)
		PixelArt.draw_text_centered(_canvas, start_sr.get_center().x, start_sr.get_center().y + 3.0, "ZSYP WĘGLA", 7, Palette.AMBER_LAMP)

	var goal_sr := Rect2(origin + GOAL_RECT.position, GOAL_RECT.size)
	if goal_sr.intersects(VIEW_RECT):
		_canvas.draw_rect(goal_sr, Color(0.16, 0.34, 0.18, 0.60))
		_canvas.draw_rect(goal_sr, Color("8fe885"), false, 2.0)
		var pile_tex: Texture2D = _textures.get("coal_pile", null)
		if pile_tex != null:
			_canvas.draw_texture_rect(pile_tex, Rect2(goal_sr.position + Vector2(20, 26), Vector2(68, 56)), false)
		PixelArt.draw_text_centered(_canvas, goal_sr.get_center().x, goal_sr.position.y + 15.0, "SKŁAD OPAŁU", 7, Color("a6f59e"))

	# 5. Boksy piwniczne z drzwiami oraz wszystkie teksturowane przeszkody!
	var door_tex: Texture2D = _textures.get("box_door", null)
	for ob in active_obstacles:
		var r: Rect2 = ob["rect"]
		var sr := Rect2(origin + r.position, r.size)
		if not sr.intersects(VIEW_RECT):
			continue
		var kind: StringName = ob["kind"]
		_canvas.draw_rect(Rect2(sr.position + Vector2(3, 4), sr.size), Color(0, 0, 0, 0.38))
		if kind == &"boxes":
			if wl_tex != null:
				_canvas.draw_texture_rect(wl_tex, sr, true)
			else:
				_canvas.draw_rect(sr, Color("4b4740"))
			# Rząd drzwi do boksów lokatorskich wzdłuż górnej i dolnej krawędzi bloku!
			if door_tex != null:
				var dx := sr.position.x + 12.0
				while dx + 48.0 <= sr.end.x - 8.0:
					_canvas.draw_texture_rect(door_tex, Rect2(dx, sr.position.y + 4.0, 44, 34), false)
					_canvas.draw_texture_rect(door_tex, Rect2(dx, sr.end.y - 38.0, 44, 34), false)
					dx += 56.0
			_canvas.draw_rect(sr, Color("1d1a16"), false, 2.0)
			PixelArt.draw_text_centered(_canvas, sr.get_center().x, sr.get_center().y + 3.0, String(ob.get("label", "BOKSY")), 7, Palette.CREAM)
		elif kind == &"wall":
			if wl_tex != null:
				_canvas.draw_texture_rect(wl_tex, sr, true)
			_canvas.draw_rect(sr, Color("1d1a16"), false, 1.5)
		else:
			var tkey := "cellar_" + String(kind)
			var otex: Texture2D = _textures.get(tkey, null)
			if otex != null:
				_canvas.draw_texture_rect(otex, sr, false)
			else:
				_canvas.draw_rect(sr, Color("61513e"))

	# 6. Rozsypane bryłki węgla z upuszczonych worków
	for sp: Vector2 in spilled_spots:
		var sc := origin + sp
		if VIEW_RECT.has_point(sc):
			for k in range(6):
				var off := Vector2(cos(k * 1.1) * 8.0, sin(k * 1.6) * 6.0)
				_canvas.draw_rect(Rect2(sc + off, Vector2(4, 3)), Color("141518"))
				_canvas.draw_rect(Rect2(sc + off + Vector2(1, 0), Vector2(2, 1)), Color("42464f"))

	# 6.5. Lampy piwniczne z ciepłym światłem korytarza (Sekcja 8.1!)
	for lp in [Vector2(140, 120), Vector2(460, 72), Vector2(620, 240), Vector2(880, 90), Vector2(1140, 240), Vector2(1260, 240)]:
		var l_sc := origin + (lp as Vector2)
		if VIEW_RECT.grow(70.0).has_point(l_sc):
			_canvas.draw_circle(l_sc, 56.0, Color(0.95, 0.78, 0.36, 0.08))
			_canvas.draw_circle(l_sc, 24.0, Color(1.0, 0.86, 0.48, 0.10))
			_canvas.draw_circle(l_sc, 4.0, Color("f2d57c", 0.75))
			_canvas.draw_arc(l_sc, 5.0, 0.0, TAU, 10, Color("3c3428"), 1.0)

	# 7. Przechodzący mieszkaniec w hali środkowej
	var w_sc := origin + walker_pos
	if VIEW_RECT.has_point(w_sc):
		_canvas.draw_circle(w_sc + Vector2(0, 4), 8.0, Color(0, 0, 0, 0.35))
		if _npc_tex != null:
			var fw := float(_npc_tex.get_width()) / 6.0
			var fh := float(_npc_tex.get_height())
			var f_i := 1 + int(elapsed_time * 6.0) % 2
			_canvas.draw_texture_rect_region(_npc_tex, Rect2(w_sc.x - 10, w_sc.y - 24, 20, 28), Rect2(f_i * fw, 0, fw, fh))

	# 8. Stary metalowy wózek + osobne worki węgla przesuwające się na zakrętach!
	var c_sc := (origin + cart_pos).round()
	_canvas.draw_circle(c_sc + Vector2(2, 4), 14.0, Color(0, 0, 0, 0.42))
	var cart_tex: Texture2D = _textures.get("metal_cart", null)
	var bag_tex: Texture2D = _textures.get("coal_bag", null)
	_canvas.draw_set_transform(c_sc, cart_angle, Vector2.ONE)
	if cart_tex != null:
		_canvas.draw_texture_rect(cart_tex, Rect2(-16, -12, 32, 24), false)
	else:
		_canvas.draw_rect(Rect2(-14, -10, 28, 20), Color("5a6368"))
	# Rysuj pozostałe worki węgla na platformie wózka (z przesunięciem bag_shift!)
	if bag_tex != null:
		for bi in range(bags_left):
			var bx := -10.0 + float(bi % 3) * 6.0 + bag_shift.x
			var by := -6.0 + float(bi / 3) * 6.0 + bag_shift.y
			_canvas.draw_texture_rect(bag_tex, Rect2(bx, by, 11, 9), false)
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Pasek stabilności nad wózkiem
	var stab_r := stability / 100.0
	var stab_c := Color("79e87e") if stability >= 60.0 else (Palette.AMBER_LAMP if stability >= 30.0 else Palette.PATIENCE_LOW)
	_canvas.draw_rect(Rect2(c_sc.x - 16, c_sc.y - 22, 32, 4), Color("141516"))
	_canvas.draw_rect(Rect2(c_sc.x - 15, c_sc.y - 21, 30.0 * stab_r, 2), stab_c)

	# Ramka okna piwnicy + maski marginesów, żeby nic nie wylewało się poza VIEW_RECT!
	_canvas.draw_rect(Rect2(0, 0, 640, VIEW_RECT.position.y), Color("161513"))
	_canvas.draw_rect(Rect2(0, VIEW_RECT.end.y, 640, 360 - VIEW_RECT.end.y), Color("161513"))
	_canvas.draw_rect(Rect2(0, 0, VIEW_RECT.position.x, 360), Color("161513"))
	_canvas.draw_rect(Rect2(VIEW_RECT.end.x, 0, 640 - VIEW_RECT.end.x, 360), Color("161513"))

	# Ponowne narysowanie górnego paska nad maską
	_canvas.draw_rect(Rect2(14, 8, 612, 24), Color("141617"))
	_canvas.draw_rect(Rect2(14, 8, 612, 24), Palette.UI_BORDER_LIGHT, false, 1.0)
	PixelArt.draw_text(_canvas, 22.0, 23.0, "PIWNICA BLOKU NR 14 · TRANSPORT WĘGLA (TRASA: %d%%)" % pct, 8, Palette.AMBER_LAMP)
	PixelArt.draw_text(_canvas, 404.0, 23.0, "Czas: %ds · Worki: %d/%d · Stab.: %d%%" % [
		ceili(time_left), bags_left, MAX_BAGS, roundi(stability)
	], 7, t_col)
	_canvas.draw_rect(VIEW_RECT, Palette.AMBER_LAMP, false, 2.0)

	# Mini-pasek postępu trasy i komunikat na dole ekranu piwnicy
	_canvas.draw_rect(Rect2(20, 290, 600, 18), Color(0.08, 0.09, 0.09, 0.88))
	PixelArt.draw_text(_canvas, 26.0, 302.0, _status_msg.left(78), 7, Palette.CREAM)
	# Wskaźnik kierunku mety przy prawej krawędzi
	if goal_sr.position.x > VIEW_RECT.end.x - 10:
		_canvas.draw_rect(Rect2(534, 46, 86, 16), Color("1e3820e6"))
		_canvas.draw_rect(Rect2(534, 46, 86, 16), Color("8fe885"), false, 1.0)
		PixelArt.draw_text_centered(_canvas, 577.0, 57.0, "SKŁAD OPAŁU →", 6, Color("a6f59e"))
