class_name CoalTransportMinigame
extends MinigameBase
## ETAP 6.2 (v0.8) – TRANSPORT WĘGLA DO PIWNICY (widok z góry, fizyczne sterowanie wózkiem!).
## Mechanika:
## • Gracz steruje wózkiem z workami opału za pomocą WASD / Strzałek (+ [Shift] ostrożna jazda).
## • Dwie trasy korytarza piwnicznego:
##     - GÓRNA (krótka, ale wąski slalom i śliska kałuża!),
##     - DOLNA (dłuższa, szersza, omija kałużę, ale wymaga czasu!).
## • Kolizje z przeszkodami (skrzynki, filary) i poślizg w kałuży obniżają STABILNOŚĆ ładunku;
##   przy utracie stabilności z wózka spada worek węgla!
## • Wynik wpływa bezpośrednio na Stan Techniczny Budynku (building_condition) i zapas opału.

const ARENA_RECT := Rect2(20, 68, 600, 240)
const START_POS := Vector2(56, 188)
const GOAL_RECT := Rect2(544, 146, 68, 84)
const CART_HALF := Vector2(12, 10)
const MAX_BAGS := 6

## Ściany rozdzielające korytarz piwniczny na TRASĘ GÓRNĄ (krótką) i DOLNĄ (bezpieczniejszą)
const OBSTACLES := [
	# Centralny blok boksów piwnicznych rozdzielający dwie trasy
	{"rect": Rect2(146, 152, 266, 72), "label": "BOKSY LOKATORÓW", "col": Color("473b30")},
	# Górna trasa (krótsza, wymaga precyzyjnego slalomu!)
	{"rect": Rect2(216, 68, 30, 42),   "label": "SKRZYNIE",        "col": Color("5d4a35")},
	{"rect": Rect2(334, 114, 34, 38),  "label": "RURY",            "col": Color("4a575e")},
	# Dolna trasa (szersza, ale z dwoma filarami do objechania!)
	{"rect": Rect2(176, 266, 36, 42),  "label": "FILAR",           "col": Color("545658")},
	{"rect": Rect2(356, 224, 34, 42),  "label": "WÓZEK",           "col": Color("5c4838")},
	{"rect": Rect2(464, 198, 32, 64),  "label": "REGAŁ",           "col": Color("524234")},
]

## Kałuże z cieknącej rury (poślizg przy dużej prędkości — [Shift] pozwala przejechać bezpiecznie!)
const PUDDLES := [
	Rect2(264, 78, 56, 64),
	Rect2(452, 92, 48, 56),
]

var cart_pos: Vector2 = START_POS
var cart_vel: Vector2 = Vector2.ZERO
var cart_angle: float = 0.0
var bags_left: int = MAX_BAGS
var stability: float = 100.0
var time_left: float = 55.0
var bump_cooldown: float = 0.0
var spilled_spots: Array[Vector2] = []
var route_chosen: String = "wybierz trasę"
var _status_msg: String = "Steruj wózkiem [WASD / Strzałki]. [Shift] = wolna, ostrożna jazda przez kałuże!"

var _cart_tex: Texture2D
var _canvas: Control


func _ready() -> void:
	init_minigame(&"coal_transport", "Transport węgla do piwnicy")
	time_left = 60.0 - float(difficulty) * 6.0 + (10.0 if has_member(&"neighbor") else 0.0)
	if ResourceLoader.exists("res://assets/sprites/cargo/coal_cart.png"):
		_cart_tex = load("res://assets/sprites/cargo/coal_cart.png") as Texture2D
	_build_ui()
	build_tutorial_banner(self, "Dowieź worki węgla wózkiem [WASD / Strzałki] do składu opału po prawej! Górna trasa jest krótsza (śliska kałuża — przytrzymaj [Shift]), dolna jest dłuższa i bezpieczniejsza.")


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.name = "CoalArena"
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_arena)
	add_child(_canvas)

	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 318)
	bar.size = Vector2(600, 32)
	bar.z_index = 6
	bar.add_theme_constant_override("separation", 6)
	add_child(bar)

	var reset_btn := Button.new()
	reset_btn.add_theme_font_size_override("font_size", 7)
	reset_btn.text = "Wróć na start (od nowa)"
	reset_btn.pressed.connect(func() -> void:
		if not finished:
			cart_pos = START_POS
			cart_vel = Vector2.ZERO
			stability = minf(100.0, stability + 20.0)
			_status_msg = "Wózek cofnięty na start — wybierz górną (krótką) lub dolną (bezpieczną) trasę!"
	)
	bar.add_child(reset_btn)

	var abort_btn := Button.new()
	abort_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	abort_btn.add_theme_font_size_override("font_size", 7)
	abort_btn.text = "Przerwij kurs i zdaj to, co dowieziono"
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

	var inp := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		inp.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		inp.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		inp.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		inp.x += 1.0
	var cautious := Input.is_key_pressed(KEY_SHIFT)
	step_cart_physics(delta, inp, cautious)
	_canvas.queue_redraw()


## Fizyczny krok ruchu wózka (wykorzystywany w grze oraz testach automatycznych Etapu 9!).
func step_cart_physics(delta: float, input_vec: Vector2, cautious: bool = false) -> void:
	if finished:
		return
	if bump_cooldown > 0.0:
		bump_cooldown = maxf(0.0, bump_cooldown - delta)

	var in_puddle := _is_in_puddle(cart_pos)
	var accel := 180.0 if cautious else 300.0
	var max_spd := 66.0 if cautious else (118.0 if has_member(&"neighbor") else 108.0)
	var friction := 1.4 if in_puddle else 4.2

	if input_vec.length_squared() > 0.01:
		cart_vel += input_vec.normalized() * accel * delta
	else:
		cart_vel = cart_vel.move_toward(Vector2.ZERO, max_spd * friction * delta)

	if cart_vel.length() > max_spd:
		cart_vel = cart_vel.normalized() * max_spd
	if cart_vel.length() > 6.0:
		cart_angle = lerp_angle(cart_angle, cart_vel.angle(), clampf(delta * 8.0, 0.0, 1.0))

	# Poślizg w kałuży przy zbyt szybkiej jeździe!
	if in_puddle and cart_vel.length() > 74.0:
		stability -= (32.0 + float(difficulty) * 6.0) * delta
		_status_msg = "ŚLISKA KAŁUŻA! Zwolnij [Shift], bo wózek wpada w poślizg!"
	else:
		stability = minf(100.0, stability + (14.0 if cautious else 6.0) * delta)

	# Ruch osobno po X i Y z wykrywaniem kolizji ze ścianami i przeszkodami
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

	# Rozpoznanie wybranej trasy dla raportu
	if cart_pos.x > 160.0 and cart_pos.x < 410.0:
		route_chosen = "górny skrót (śliski)" if cart_pos.y < 160.0 else "dolny korytarz (bezpieczny)"

	# Utrata worka węgla przy spadku stabilności do zera!
	if stability <= 0.0:
		_drop_coal_bag()

	# Czy wózek dojechał do strefy składu opału?
	if GOAL_RECT.has_point(cart_pos):
		finish_delivery(true)


func _is_in_puddle(pos: Vector2) -> bool:
	for p: Rect2 in PUDDLES:
		if p.has_point(pos):
			return true
	return false


func _collides_at(pos: Vector2) -> bool:
	var cr := Rect2(pos - CART_HALF, CART_HALF * 2.0)
	if cr.position.x < ARENA_RECT.position.x or cr.end.x > ARENA_RECT.end.x:
		return true
	if cr.position.y < ARENA_RECT.position.y or cr.end.y > ARENA_RECT.end.y:
		return true
	for ob in OBSTACLES:
		var r: Rect2 = ob["rect"]
		if cr.intersects(r):
			return true
	return false


func _on_cart_bump(impact_speed: float) -> void:
	if bump_cooldown > 0.0:
		return
	bump_cooldown = 0.45
	var dmg := clampf(impact_speed * 0.42, 14.0, 44.0)
	if has_member(&"uncle"):
		dmg *= 0.75
	stability = maxf(0.0, stability - dmg)
	if AudioManager != null:
		AudioManager.play_error()
	_status_msg = "ŁUP! Uderzenie w przeszkodę (-%d%% stabilności)! Uważaj na zakrętach!" % roundi(dmg)


func _drop_coal_bag() -> void:
	if bags_left <= 0:
		return
	bags_left -= 1
	stability = 72.0
	spilled_spots.append(cart_pos)
	_status_msg = "ROZSYPANO WOREK WĘGLA! Pozostało worków na wózku: %d/%d." % [bags_left, MAX_BAGS]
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

	var score := delivered * 14 + (int(time_left * 0.5) if reached_goal else 0)
	var skills: Array[String] = []
	if has_member(&"neighbor"):
		skills.append("Sąsiad (pewne prowadzenie wózka +10s)")
	if has_member(&"uncle"):
		skills.append("Wujek (wzmocnione burty wózka)")

	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"building_delta": 14, "trust_delta": 8, "set_flag": &"coal_stocked"}
			msg = "Wzorowy transport opału (%d/6 worków, trasa: %s)! Kotłownia ma zapas na mrozy (+14 Stan Techniczny, +8 Zaufania)." % [delivered, route_chosen]
		OutcomeTier.SUCCESS:
			eff = {"building_delta": 9, "trust_delta": 5, "set_flag": &"coal_stocked"}
			msg = "Węgiel dowieziony do piwnicy (%d/6 worków, trasa: %s). Mieszkańcy czują ulgę (+9 Stan Techniczny, +5 Zaufania)." % [delivered, route_chosen]
		OutcomeTier.PARTIAL:
			eff = {"building_delta": 4, "trust_delta": 1}
			msg = "Częściowy transport (%d/6 worków) — reszta węgla rozsypała się po korytarzu (+4 Stan Techniczny)." % delivered
		_:
			eff = {"building_delta": -7, "trust_delta": -6, "rival_delta": 4}
			msg = "Nie dowieziono opału do składu! Piwnica zawalona rozsypanym węglem (-7 Stan Techniczny, -6 Zaufania)."
	complete_minigame(tier, score, msg, eff, {}, skills)


func _draw_arena() -> void:
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("1b1a18"))
	# Nagłówek
	_canvas.draw_rect(Rect2(14, 8, 612, 24), Color("151718"))
	_canvas.draw_rect(Rect2(14, 8, 612, 24), Palette.UI_BORDER_LIGHT, false, 1.0)
	PixelArt.draw_text(_canvas, 22.0, 23.0, "PIWNICA BLOKU NR 14 · TRANSPORT WĘGLA WÓZKIEM (WIDOK Z GÓRY)", 8, Palette.AMBER_LAMP)
	var t_col := Palette.PATIENCE_LOW if time_left <= 12.0 else Palette.CREAM
	PixelArt.draw_text(_canvas, 420.0, 23.0, "Czas: %ds · Worki: %d/%d · Stab.: %d%%" % [
		ceili(time_left), bags_left, MAX_BAGS, roundi(stability)
	], 7, t_col)

	# Podłoga betonowego korytarza piwnicznego
	_canvas.draw_rect(ARENA_RECT, Color("2e2d2b"))
	# Delikatne płytki betonu
	for x in range(int(ARENA_RECT.position.x), int(ARENA_RECT.end.x), 24):
		_canvas.draw_line(Vector2(x, ARENA_RECT.position.y), Vector2(x, ARENA_RECT.end.y), Color(0, 0, 0, 0.14), 1.0)
	for y in range(int(ARENA_RECT.position.y), int(ARENA_RECT.end.y), 24):
		_canvas.draw_line(Vector2(ARENA_RECT.position.x, y), Vector2(ARENA_RECT.end.x, y), Color(0, 0, 0, 0.14), 1.0)

	# Podpowiedzi obu tras na podłodze (w czystych, niezasłoniętych miejscach!)
	PixelArt.draw_text(_canvas, 30.0, 84.0, "↑ TRASA GÓRNA: KRÓTKA (KAŁUŻA!)", 6, Color("a9c2cc"))
	PixelArt.draw_text(_canvas, 226.0, 298.0, "↓ TRASA DOLNA: SZERSZA I BEZPIECZNIEJSZA →", 6, Color("9fc29b"))

	# Kałuże z cieknącej rury
	for p: Rect2 in PUDDLES:
		_canvas.draw_rect(p, Color(0.20, 0.36, 0.48, 0.65))
		_canvas.draw_rect(p, Color("5a8ca8"), false, 1.0)
		PixelArt.draw_text_centered(_canvas, p.position.x + p.size.x * 0.5, p.position.y + p.size.y * 0.5 + 3.0, "KAŁUŻA", 6, Color("b9dfef"))

	# Strefa startowa (Zsyp) i strefa docelowa (Skład opału)
	_canvas.draw_rect(Rect2(24, 154, 62, 68), Color("282622"))
	_canvas.draw_rect(Rect2(24, 154, 62, 68), Palette.UI_BORDER_LIGHT, false, 1.0)
	PixelArt.draw_text_centered(_canvas, 55.0, 192.0, "ZSYP", 7, Color("b8b5a9"))

	_canvas.draw_rect(GOAL_RECT, Color("264028"))
	_canvas.draw_rect(GOAL_RECT, Color("8fe885"), false, 2.0)
	PixelArt.draw_text_centered(_canvas, GOAL_RECT.position.x + GOAL_RECT.size.x * 0.5, GOAL_RECT.position.y + 38.0, "SKŁAD", 7, Color("8fe885"))
	PixelArt.draw_text_centered(_canvas, GOAL_RECT.position.x + GOAL_RECT.size.x * 0.5, GOAL_RECT.position.y + 52.0, "OPAŁU", 7, Color("8fe885"))

	# Przeszkody i boksy piwniczne
	for ob in OBSTACLES:
		var r: Rect2 = ob["rect"]
		_canvas.draw_rect(Rect2(r.position + Vector2(3, 3), r.size), Color(0, 0, 0, 0.35))
		_canvas.draw_rect(r, ob["col"])
		_canvas.draw_rect(r, Color("1a1816"), false, 1.5)
		PixelArt.draw_text_centered(_canvas, r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5 + 3.0, String(ob["label"]), 6, Color("d4cfc1"))

	# Rozsypane bryłki węgla z upuszczonych worków
	for sp: Vector2 in spilled_spots:
		for k in range(5):
			var off := Vector2(cos(k * 1.3) * 7.0, sin(k * 1.7) * 5.0)
			_canvas.draw_rect(Rect2(sp + off, Vector2(4, 3)), Color("141416"))
			_canvas.draw_rect(Rect2(sp + off + Vector2(1, 0), Vector2(2, 1)), Color("383a40"))

	# Obramowanie korytarza
	_canvas.draw_rect(ARENA_RECT, Palette.AMBER_LAMP, false, 2.0)

	# Wózek z węglem (sprite obracany zgodnie z kierunkiem jazdy + pasek stabilności nad nim!)
	_canvas.draw_circle(cart_pos + Vector2(2, 3), 12.0, Color(0, 0, 0, 0.38))
	if _cart_tex != null:
		_canvas.draw_set_transform(cart_pos, cart_angle, Vector2.ONE)
		_canvas.draw_texture_rect(_cart_tex, Rect2(-14, -11, 28, 22), false)
		_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		_canvas.draw_rect(Rect2(cart_pos - CART_HALF, CART_HALF * 2.0), Color("7d6342"))
	# Pasek stabilności ładunku tuż nad wózkiem
	var stab_ratio := stability / 100.0
	var stab_col := Color("79e87e") if stability >= 60.0 else (Palette.AMBER_LAMP if stability >= 30.0 else Palette.PATIENCE_LOW)
	_canvas.draw_rect(Rect2(cart_pos.x - 14, cart_pos.y - 19, 28, 4), Color("141516"))
	_canvas.draw_rect(Rect2(cart_pos.x - 13, cart_pos.y - 18, 26.0 * stab_ratio, 2), stab_col)

	# Status na dole areny
	PixelArt.draw_text(_canvas, 22.0, 62.0, _status_msg, 7, Palette.CREAM)
