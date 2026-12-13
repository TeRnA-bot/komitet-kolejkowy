class_name DayPhaseController
extends Node2D
## Główny kontroler fazy dziennej („Taktyczna kolejka przed sklepem”).
## Zarządza kolejką, jednostkami komitetu, przeciwnikami, obsługą kasy,
## wydarzeniami losowymi oraz warunkami zwycięstwa i porażki.
## Cały interfejs (HUD) jest oddzielony – czyta stan i wywołuje publiczne komendy.

enum TargetMode { NONE, SWAP, ABILITY }

signal log_message(text: String, category: StringName)
signal hint_requested(text: String)
signal targeting_changed(prompt: String)
signal selection_changed(unit: Unit)
signal level_ended(result: Dictionary)

const THERMOS_HEAL := 35.0
const KID_DELIVERY_HEAL := 30.0
const STOOL_DURATION := 30.0
const LIST_SUSPICION_COST := 6.0
const LIST_HEAT_GAIN := 22.0
const SHORTCUT_HEAT_GAIN := 12.0
const SWAP_HEAT_GAIN := 8.0
const CHANGE_IN_HEAT_GAIN := 10.0
const CELLAR_DOOR_POS := Vector2(52, 166)
const RESERVE_POSITIONS: Array[Vector2] = [
	Vector2(174, 210),
	Vector2(196, 210),
	Vector2(218, 210),
	Vector2(240, 210),
]

@onready var background: DayBackground = $World/Background
@onready var queue_path: QueuePath = $World/QueuePath
@onready var zone_overlay: ZoneOverlay = $World/ZoneOverlay
@onready var actors_node: Node2D = $World/Actors
@onready var effects_node: Node2D = $World/Effects
@onready var queue: QueueManager = $QueueManager
@onready var day_events: DayEvents = $DayEvents
@onready var serve_timer: Timer = $ServeTimer
@onready var arrival_timer: Timer = $ArrivalTimer
@onready var hud: DayHUD = $HUD

var rng := RandomNumberGenerator.new()
var level: LevelData
var units: Array[Unit] = []
var enemies: Array[Enemy] = []
var stools_in_queue: Array[Stool] = []

var time_left := 150.0
var stock := 30
var max_stock := 30
var units_served := 0
var goods_acquired := 0
var finished := false
var finish_delay := 0.0
var finish_banner := ""

var selected_unit: Unit = null
var target_mode: TargetMode = TargetMode.NONE
var target_source: Unit = null

var _shown_hints: Dictionary = {}
var _pending_result: Dictionary = {}
var _results_sent := false


func _ready() -> void:
	rng.randomize()
	if GameState.level == null:
		GameState.start_new_run()
	GameState.begin_phase(&"day")
	level = GameState.level

	time_left = level.time_limit
	stock = level.starting_stock
	max_stock = level.starting_stock
	queue.capacity = level.queue_capacity
	queue_path.visible_slots = level.queue_capacity
	zone_overlay.queue_path = queue_path
	background.shop_goods_label = level.goods_short_name

	queue.queue_changed.connect(_on_queue_changed)
	day_events.event_started.connect(_on_event_started)
	day_events.event_ended.connect(_on_event_ended)
	serve_timer.timeout.connect(_on_serve_timer_timeout)
	arrival_timer.timeout.connect(_on_arrival_timer_timeout)
	GameState.alarm_triggered.connect(_on_alarm_triggered)

	_spawn_roster()
	_populate_initial_queue()
	_spawn_enemies()
	_sync_positions(false)

	day_events.setup(level, rng)
	day_events.start()

	serve_timer.wait_time = level.serve_interval
	serve_timer.start()
	_schedule_next_arrival()

	if hud != null:
		hud.bind(self)

	if not units.is_empty():
		select_unit(units[0])

	log_event("Poziom: %s. Towar: %s (%d szt.)." % [level.title, level.goods_name, stock], &"event")
	hint_once(&"start", "Cel: doprowadź choć jedną osobę z komitetu do drzwi sklepu. Kliknij kartę poniżej lub użyj klawiszy 1–3.")


func _exit_tree() -> void:
	if GameState.alarm_triggered.is_connected(_on_alarm_triggered):
		GameState.alarm_triggered.disconnect(_on_alarm_triggered)


func _process(delta: float) -> void:
	if finished:
		if not _results_sent:
			finish_delay -= delta
			if finish_delay <= 0.0:
				_results_sent = true
				GameManager.show_results(_pending_result)
		return

	time_left = maxf(0.0, time_left - delta)

	# Obsługa pauzy kasy podczas przerwy technicznej + wpływ pogody z kampanii
	var on_break := day_events.is_serving_paused()
	serve_timer.paused = on_break
	background.set_shop_on_break(on_break)
	background.set_raining(day_events.is_raining() or (GameState.campaign_mode and GameState.weather.is_rainy()))
	zone_overlay.serve_paused = on_break
	if serve_timer.wait_time > 0.0:
		zone_overlay.serve_progress = 1.0 - (serve_timer.time_left / serve_timer.wait_time)

	# Upływ czasu i Cierpliwość jednostek (z modyfikatorem pogody!)
	var weather_mult := GameState.weather.get_queue_drain_multiplier() if GameState.campaign_mode else 1.0
	var drain := level.patience_drain_per_sec * day_events.get_drain_multiplier() * weather_mult
	var regen := level.reserve_regen_per_sec
	for unit in units:
		unit.advance_time(delta, drain, regen)

	_check_end_conditions()


func _unhandled_input(event: InputEvent) -> void:
	if finished:
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and target_mode != TargetMode.NONE:
			cancel_targeting()
			get_viewport().set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var world_pos := actors_node.get_local_mouse_position()
			var clicked := _find_unit_at(world_pos)
			if clicked != null:
				if target_mode != TargetMode.NONE:
					confirm_target(clicked)
				else:
					select_unit(clicked)
				get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if key == KEY_ESCAPE and target_mode != TargetMode.NONE:
			cancel_targeting()
			get_viewport().set_input_as_handled()
		elif key >= KEY_1 and key <= KEY_9:
			var idx := key - KEY_1
			if idx < units.size():
				var unit := units[idx]
				if target_mode != TargetMode.NONE:
					confirm_target(unit)
				else:
					select_unit(unit)
				get_viewport().set_input_as_handled()


# --- Inicjalizacja planszy ----------------------------------------------------

func _spawn_roster() -> void:
	units.clear()
	for i in range(level.roster.size()):
		var scene := level.roster[i]
		if scene == null:
			continue
		var instance := scene.instantiate() as Unit
		if instance == null:
			push_error("Scena w roster nie dziedziczy po Unit: %s" % scene.resource_path)
			continue
		instance.reserve_index = i
		instance.resigned.connect(_on_unit_resigned)
		actors_node.add_child(instance)
		# Bonus z rozwoju postaci (Babcia Poz. 2+: +20 Cierpliwości!)
		if GameState.campaign_mode and instance.data != null and instance.data.id == &"grandma":
			if GameState.progression.get_level(&"grandma") >= 2:
				instance.data = instance.data.duplicate()
				instance.data.max_patience += 20.0
				instance.patience = instance.data.max_patience
		units.append(instance)


func _populate_initial_queue() -> void:
	for _i in range(level.initial_citizens_ahead):
		queue.append_member(_create_citizen(false))
	for id_str in level.starting_queue_ids:
		var unit := _find_unit_by_id(StringName(id_str))
		if unit != null and not queue.has(unit):
			unit.set_state(Unit.State.QUEUED)
			queue.append_member(unit)
	for _i in range(level.initial_citizens_behind):
		if queue.is_full():
			break
		queue.append_member(_create_citizen(false))
	for unit in units:
		if not queue.has(unit):
			unit.set_state(Unit.State.RESERVE)


func _spawn_enemies() -> void:
	enemies.clear()
	for scene in level.enemy_scenes:
		if scene == null:
			continue
		var enemy := scene.instantiate() as Enemy
		if enemy == null:
			push_error("Scena w enemy_scenes nie dziedziczy po Enemy: %s" % scene.resource_path)
			continue
		actors_node.add_child(enemy)
		enemy.setup(self)
		if GameState.suspicion >= GameState.MAX_SUSPICION:
			enemy.on_alarm()
		enemy.activate()
		enemies.append(enemy)


func _create_citizen(cut_in_mate: bool) -> Citizen:
	var citizen := Citizen.new()
	if cut_in_mate:
		citizen.make_cut_in_mate()
	actors_node.add_child(citizen)
	return citizen


func _find_unit_by_id(unit_id: StringName) -> Unit:
	for unit in units:
		if unit.data != null and unit.data.id == unit_id:
			return unit
	return null


func _find_unit_at(world_pos: Vector2) -> Unit:
	var best: Unit = null
	var best_dist := 18.0
	for unit in units:
		if not unit.is_active():
			continue
		var center := unit.position + Vector2(0, -10)
		var d := center.distance_to(world_pos)
		if d < best_dist:
			best_dist = d
			best = unit
	return best


# --- Zaznaczenie i tryb wyboru celu -------------------------------------------

func select_unit(unit: Unit) -> void:
	if selected_unit != null:
		selected_unit.selected = false
	selected_unit = unit
	if selected_unit != null:
		selected_unit.selected = true
	selection_changed.emit(selected_unit)


func begin_swap_targeting(unit: Unit) -> void:
	if finished or unit == null:
		return
	var reason := get_swap_block_reason(unit)
	if reason != "":
		log_event(reason, &"warn")
		return
	select_unit(unit)
	target_mode = TargetMode.SWAP
	target_source = unit
	_update_target_highlights()
	var prompt := "Zamień (%s): kliknij drugą jednostkę w kolejce lub zmiennika." % unit.display_name
	targeting_changed.emit(prompt)


func begin_ability(unit: Unit) -> void:
	if finished or unit == null:
		return
	var reason := unit.get_ability_block_reason(self)
	if reason != "":
		log_event(reason, &"warn")
		return
	select_unit(unit)
	if unit.ability_needs_target(self):
		target_mode = TargetMode.ABILITY
		target_source = unit
		_update_target_highlights()
		targeting_changed.emit(unit.get_target_prompt(self))
	else:
		cancel_targeting()
		unit.use_ability(self, null)


func confirm_target(target: Unit) -> bool:
	if finished or target_mode == TargetMode.NONE or target_source == null:
		return false
	if not is_valid_target(target):
		log_event("Nie można wybrać tej osoby jako celu.", &"warn")
		return false
	var mode := target_mode
	var source := target_source
	cancel_targeting()
	if mode == TargetMode.SWAP:
		return perform_swap(source, target)
	if mode == TargetMode.ABILITY:
		return source.use_ability(self, target)
	return false


func cancel_targeting() -> void:
	target_mode = TargetMode.NONE
	target_source = null
	for unit in units:
		unit.highlight_target = false
	targeting_changed.emit("")


func is_valid_target(target: Unit) -> bool:
	if target == null or target_source == null or not target.is_active():
		return false
	if target_mode == TargetMode.SWAP:
		return can_swap(target_source, target)
	if target_mode == TargetMode.ABILITY:
		return target_source.is_valid_ability_target(self, target)
	return false


func _update_target_highlights() -> void:
	for unit in units:
		unit.highlight_target = is_valid_target(unit)


# --- Publiczne polecenia gracza -----------------------------------------------

func get_queued_units() -> Array[Unit]:
	return queue.get_units()


func get_frontmost_stool() -> Stool:
	var best: Stool = null
	var best_idx := 9999
	for stool in stools_in_queue:
		if not is_instance_valid(stool):
			continue
		var idx := queue.index_of(stool)
		if idx >= 0 and idx < best_idx:
			best_idx = idx
			best = stool
	return best


func get_swap_block_reason(unit: Unit) -> String:
	if unit == null or not unit.is_active():
		return "Jednostka nie bierze już udziału."
	if unit.on_errand:
		return "%s jest w drodze przez piwnicę." % unit.display_name
	if unit.fatigue_left > 0.0:
		return "%s łapie oddech (%ds)." % [unit.display_name, ceili(unit.fatigue_left)]
	for other in units:
		if can_swap(unit, other):
			return ""
	return "Brak dostępnej osoby do zamiany."


func can_swap(a: Unit, b: Unit) -> bool:
	if a == null or b == null or a == b:
		return false
	if not a.can_be_moved() or not b.can_be_moved():
		return false
	return a.state == Unit.State.QUEUED or b.state == Unit.State.QUEUED


## Wchodzi jednostką z rezerwy na wolny stołek (jeśli istnieje) lub na koniec kolejki.
func enter_queue(unit: Unit) -> bool:
	if finished or unit == null or unit.state != Unit.State.RESERVE:
		return false
	if not unit.can_be_moved():
		log_event("%s jeszcze odpoczywa (%ds)." % [unit.display_name, ceili(unit.fatigue_left)], &"warn")
		return false
	cancel_targeting()
	var stool := get_frontmost_stool()
	if stool != null:
		var slot_num := queue.index_of(stool) + 1
		if queue.replace_member(stool, unit):
			_dispose_stool(stool)
			unit.set_state(Unit.State.QUEUED)
			unit.add_fatigue()
			unit.heat += SWAP_HEAT_GAIN
			unit.flash(Palette.UI_ACCENT)
			FloatingText.spawn(effects_node, unit.position + Vector2(0, -20), "NA STOŁEK!", Palette.UI_ACCENT)
			log_event("%s %s na miejsce trzymane stołkiem (#%d)."
					% [unit.display_name, unit.g("wszedł", "weszła"), slot_num], &"good")
			return true
	if queue.is_full():
		log_event("Kolejka jest pełna – najpierw kogoś wycofaj albo użyj Zmiennika.", &"warn")
		return false
	if queue.append_member(unit):
		unit.set_state(Unit.State.QUEUED)
		unit.add_fatigue()
		var pos_num := queue.index_of(unit) + 1
		log_event("%s %s na koniec kolejki (#%d)."
				% [unit.display_name, unit.g("stanął", "stanęła"), pos_num], &"info")
		return true
	return false


## Wycofuje jednostkę do rezerwy; jeśli `leave_stool == true`, stawia w jej miejscu stołek.
func withdraw_unit(unit: Unit, leave_stool: bool = false) -> bool:
	if finished or unit == null or unit.state != Unit.State.QUEUED:
		return false
	if not unit.can_be_moved():
		log_event("%s nie może się jeszcze ruszyć (%ds)." % [unit.display_name, ceili(unit.fatigue_left)], &"warn")
		return false
	cancel_targeting()
	var slot_num := queue.index_of(unit) + 1
	if leave_stool:
		if not GameState.use_stool():
			log_event("Brak wolnych stołków!", &"warn")
			return false
		var stool := Stool.new()
		var stool_dur := 45.0 if (GameState.campaign_mode and GameState.progression.get_level(&"neighbor") >= 2) else STOOL_DURATION
		stool.setup(stool_dur)
		stool.position = unit.position
		stool.expired.connect(_on_stool_expired)
		actors_node.add_child(stool)
		stools_in_queue.append(stool)
		queue.replace_member(unit, stool)
		unit.set_state(Unit.State.RESERVE)
		unit.add_fatigue()
		FloatingText.spawn(effects_node, stool.position + Vector2(0, -18), "STOŁEK!", Palette.UI_ACCENT)
		log_event("%s %s na przystanek, a miejsce #%d trzyma stołek (%ds)."
				% [unit.display_name, unit.g("poszedł", "poszła"), slot_num, int(STOOL_DURATION)], &"info")
		_sync_positions(true)
		return true

	if queue.remove_member(unit):
		unit.set_state(Unit.State.RESERVE)
		unit.add_fatigue()
		log_event("%s wycofuje się na przystanek odpocząć." % unit.display_name, &"info")
		_sync_positions(true)
		return true
	return false


## Zamiana szyku (dwie osoby w kolejce) lub wejście zmiennika (kolejka <-> rezerwa).
func perform_swap(a: Unit, b: Unit) -> bool:
	if finished or not can_swap(a, b):
		return false
	if a.state == Unit.State.QUEUED and b.state == Unit.State.QUEUED:
		if not queue.swap_members(a, b):
			return false
		a.add_fatigue()
		b.add_fatigue()
		a.heat += SWAP_HEAT_GAIN
		b.heat += SWAP_HEAT_GAIN
		a.flash(Palette.CREAM)
		b.flash(Palette.CREAM)
		log_event("Zmiana szyku: %s (#%d) ↔ %s (#%d)."
				% [a.display_name, queue.index_of(a) + 1, b.display_name, queue.index_of(b) + 1], &"info")
		return true

	# Jedna osoba w kolejce, druga w rezerwie -> zmiennik w tym samym slocie!
	var in_q: Unit = a if a.state == Unit.State.QUEUED else b
	var from_res: Unit = b if in_q == a else a
	var slot_num := queue.index_of(in_q) + 1
	if not queue.replace_member(in_q, from_res):
		return false
	in_q.set_state(Unit.State.RESERVE)
	from_res.set_state(Unit.State.QUEUED)
	in_q.add_fatigue()
	from_res.add_fatigue()
	from_res.heat += CHANGE_IN_HEAT_GAIN
	from_res.flash(Palette.NEON_TURQUOISE)
	FloatingText.spawn(effects_node, in_q.position + Vector2(0, -20), "ZMIENNIK!", Palette.NEON_TURQUOISE)
	log_event("%s wchodzi jako zmiennik za: %s (miejsce #%d)."
			% [from_res.display_name, in_q.display_name, slot_num], &"good")
	_sync_positions(true)
	return true


## Używa termosu z fazy nocnej na wskazanej jednostce.
func use_thermos_on(unit: Unit) -> bool:
	if finished or unit == null or not unit.is_active():
		return false
	if unit.patience >= unit.data.max_patience - 0.5:
		log_event("%s ma pełną Cierpliwość – szkoda herbaty." % unit.display_name, &"warn")
		return false
	if not GameState.use_thermos():
		log_event("Skończyły się termosy z herbatą!", &"warn")
		return false
	var before := unit.patience
	unit.change_patience(THERMOS_HEAL)
	var gained := roundi(unit.patience - before)
	unit.flash(Palette.PATIENCE_HIGH)
	FloatingText.spawn(effects_node, unit.position + Vector2(0, -22), "+%d HERBATA!" % gained, Palette.PATIENCE_HIGH)
	log_event("Gorąca herbata z termosu dla: %s (+%d Cierpliwości)." % [unit.display_name, gained], &"good")
	return true


# --- Efekty umiejętności (wywoływane przez klasy Unit) ------------------------

func perform_list_jump(cousin: Unit, target: Unit) -> bool:
	var idx := queue.index_of(target)
	if idx < 1:
		return false
	if not GameState.use_queue_list():
		return false
	var ahead := queue.get_at(idx - 1)
	if ahead == null or not queue.swap_members(target, ahead):
		return false
	var list_susp := 4.0 if (GameState.campaign_mode and GameState.progression.get_level(&"cousin") >= 2) else LIST_SUSPICION_COST
	GameState.add_suspicion(list_susp, "Lista społeczna")
	target.heat += LIST_HEAT_GAIN
	cousin.heat += 10.0
	target.flash(Palette.NEON_YELLOW)
	FloatingText.spawn(effects_node, target.position + Vector2(0, -22), "LISTA! #%d" % idx, Palette.NEON_YELLOW)
	log_event("%s macha listą społeczną! %s wskakuje na miejsce #%d (+%d Podejrzeń)."
			% [cousin.display_name, target.display_name, idx, int(list_susp)], &"good")
	hint_once(&"list_risk", "Lista społeczna podnosi Podejrzenia i ryzyko przesuniętej osoby (czerwone kropki nad paskiem).")
	return true


func perform_cellar_delivery(kid: Unit, target: Unit) -> bool:
	if kid == null or target == null or target.state != Unit.State.QUEUED:
		return false
	kid.on_errand = true
	kid.stop_walking()
	log_event("%s biegnie przez piwnicę z herbatą do: %s!" % [kid.display_name, target.display_name], &"good")
	FloatingText.spawn(effects_node, kid.position + Vector2(0, -18), "PRZEZ PIWNICĘ!", Palette.NEON_TURQUOISE)

	var home_pos := _get_reserve_position(kid)
	var tween := create_tween()
	tween.tween_property(kid, "position", CELLAR_DOOR_POS, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		if is_instance_valid(kid):
			kid.visible = false
	)
	tween.tween_interval(0.25)
	tween.tween_callback(func() -> void:
		if not is_instance_valid(kid):
			return
		kid.visible = true
		if is_instance_valid(target) and target.state == Unit.State.QUEUED and not finished:
			kid.position = target.position + Vector2(0, -14)
			var before := target.patience
			var heal_amt := 40.0 if (GameState.campaign_mode and GameState.progression.get_level(&"kid") >= 2) else KID_DELIVERY_HEAL
			target.change_patience(heal_amt)
			var gained := roundi(target.patience - before)
			target.flash(Palette.PATIENCE_HIGH)
			FloatingText.spawn(effects_node, target.position + Vector2(0, -22), "+%d PIWNICĄ!" % gained, Palette.PATIENCE_HIGH)
			log_event("%s podał herbatę przez piwnicę dla: %s (+%d Cierpliwości)."
					% [kid.display_name, target.display_name, gained], &"good")
		else:
			kid.position = CELLAR_DOOR_POS
	)
	tween.tween_interval(0.25)
	tween.tween_property(kid, "position", CELLAR_DOOR_POS, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_property(kid, "position", home_pos, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		if is_instance_valid(kid):
			kid.visible = true
			kid.on_errand = false
			kid.idle_facing = 1
			kid.facing = 1
	)
	return true


func perform_cellar_shortcut(kid: Unit) -> bool:
	var idx := queue.index_of(kid)
	if idx < 1:
		return false
	var ahead := queue.get_at(idx - 1)
	if ahead == null or not queue.swap_members(kid, ahead):
		return false
	kid.heat += SHORTCUT_HEAT_GAIN
	kid.flash(Palette.NEON_TURQUOISE)
	FloatingText.spawn(effects_node, kid.position + Vector2(0, -20), "SKRÓT! #%d" % idx, Palette.NEON_TURQUOISE)
	log_event("%s śmiga przez piwnicę i wyskakuje na miejsce #%d!" % [kid.display_name, idx], &"good")
	return true


# --- Działania przeciwników ---------------------------------------------------

func trickster_cut_in(target: Unit, enemy: Enemy, patience_damage: float) -> void:
	if finished or target == null or target.state != Unit.State.QUEUED:
		return
	var idx := queue.index_of(target)
	if idx < 1:
		return
	var mate := _create_citizen(true)
	mate.position = enemy.position
	var overflow := queue.insert_member(idx, mate)
	_handle_overflow(overflow)
	target.change_patience(-patience_damage)
	target.flash(Palette.NEON_PINK)
	FloatingText.spawn(effects_node, target.position + Vector2(0, -22), "WEPCHNIĘTY! -%d" % int(patience_damage), Palette.NEON_PINK)
	log_event("Cwaniak wepchnął kumpla przed: %s (-%d Cierpliwości)!"
			% [target.display_name, int(patience_damage)], &"enemy")


func patrol_remove_unit(unit: Unit) -> void:
	if finished or unit == null or unit.state != Unit.State.QUEUED:
		return
	queue.remove_member(unit)
	unit.set_state(Unit.State.RESERVE)
	unit.heat = 0.0
	unit.add_fatigue()
	unit.flash(Palette.MO_BLUE)
	FloatingText.spawn(effects_node, unit.position + Vector2(0, -22),
			unit.g("SPISANY!", "SPISANA!"), Palette.MO_BLUE.lightened(0.45))
	log_event("Patrol MO spisał: %s! Wraca na przystanek ochłonąć." % unit.display_name, &"patrol")
	_sync_positions(true)


func show_zone(owner: Node, from_slot: int, to_slot: int, color: Color, duration: float) -> void:
	zone_overlay.show_zone(owner, from_slot, to_slot, color, duration)


func hide_zone(owner: Node) -> void:
	zone_overlay.hide_zone(owner)


func _handle_overflow(member: QueueMember) -> void:
	if member == null:
		return
	var unit := member as Unit
	if unit != null:
		unit.set_state(Unit.State.RESERVE)
		log_event("%s nie %s się już na końcu kolejki – wraca na przystanek."
				% [unit.display_name, unit.g("zmieścił", "zmieściła")], &"warn")
		_sync_positions(true)
		return
	var stool := member as Stool
	if stool != null:
		_dispose_stool(stool)
		log_event("Stołek wypadł z końca kolejki!", &"warn")
		return
	member.queue_free()


# --- Obsługa kasy, przyjścia obywateli, wydarzenia ----------------------------

func _on_serve_timer_timeout() -> void:
	if finished or queue.size() == 0:
		return
	var front := queue.get_at(0)
	if front == null:
		return

	if front is Stool:
		var stool := front as Stool
		queue.remove_member(stool)
		_dispose_stool(stool)
		log_event("Pusty stołek dotarł do drzwi – kierowniczka wystawiła go na bok.", &"warn")
		return

	queue.remove_member(front)

	if front is Unit:
		var unit := front as Unit
		var bought := mini(stock, level.unit_purchase)
		stock -= bought
		goods_acquired += bought
		units_served += 1
		unit.set_state(Unit.State.SERVED)
		if target_source == unit:
			cancel_targeting()
		FloatingText.spawn(effects_node, queue_path.door_position + Vector2(0, -18),
				"+%d %s!" % [bought, level.goods_short_name.to_upper()], Palette.NEON_GREEN)
		log_event("SUKCES! %s %s do sklepu i %s %d szt.!"
				% [unit.display_name, unit.g("wszedł", "weszła"), unit.g("kupił", "kupiła"), bought], &"good")
		var tw := unit.walk_to(queue_path.door_position, 1.2)
		if tw != null:
			tw.finished.connect(func() -> void:
				if is_instance_valid(unit):
					unit.visible = false
			)
		else:
			unit.visible = false
	else:
		var bought := mini(stock, front.roll_purchase(rng, level))
		stock -= bought
		FloatingText.spawn(effects_node, queue_path.door_position + Vector2(0, -16),
				"-%d" % bought, Palette.CREAM)
		var tw := front.walk_to(queue_path.door_position, 1.3)
		if tw != null:
			tw.finished.connect(front.queue_free)
		else:
			front.queue_free()

	_check_end_conditions()


func _on_arrival_timer_timeout() -> void:
	if finished:
		return
	if not queue.is_full():
		var citizen := _create_citizen(false)
		citizen.position = queue_path.get_entry_position()
		queue.append_member(citizen)
	_schedule_next_arrival()


func _schedule_next_arrival() -> void:
	arrival_timer.start(rng.randf_range(level.citizen_arrival_min, level.citizen_arrival_max))


func _on_event_started(title: String, description: String) -> void:
	log_event("%s: %s" % [title, description], &"event")


func _on_event_ended(title: String) -> void:
	log_event("%s – koniec." % title, &"info")


func _on_stool_expired(stool: Stool) -> void:
	if queue.has(stool):
		queue.remove_member(stool)
		log_event("Nikt nie wrócił na stołek – ludzie go odsunęli!", &"warn")
	_dispose_stool(stool)


func _dispose_stool(stool: Stool) -> void:
	stools_in_queue.erase(stool)
	if is_instance_valid(stool):
		stool.queue_free()


func _on_unit_resigned(unit: Unit) -> void:
	if queue.has(unit):
		queue.remove_member(unit)
	if target_source == unit:
		cancel_targeting()
	FloatingText.spawn(effects_node, unit.position + Vector2(0, -22), "DOŚĆ TEGO!", Palette.PATIENCE_LOW)
	log_event("%s %s Cierpliwość i %s do domu!"
			% [unit.display_name, unit.g("stracił", "straciła"), unit.g("poszedł", "poszła")], &"enemy")
	var tw := unit.walk_to(Vector2(-24, unit.position.y), 1.0)
	if tw != null:
		tw.finished.connect(func() -> void:
			if is_instance_valid(unit):
				unit.visible = false
		)
	_check_end_conditions()


func _on_alarm_triggered() -> void:
	for enemy in enemies:
		enemy.on_alarm()
	log_event("ALARM (100% Podejrzeń)! Patrol MO przyspiesza, a kolejna noc w piwnicy będzie trudniejsza!", &"patrol")


# --- Pozycje i logowanie ------------------------------------------------------

func _on_queue_changed() -> void:
	_sync_positions(true)
	if target_mode != TargetMode.NONE:
		_update_target_highlights()


func _sync_positions(animate: bool) -> void:
	for i in range(queue.size()):
		var member := queue.get_at(i)
		if member == null:
			continue
		var target_pos := queue_path.get_slot_position(i)
		member.idle_facing = queue_path.get_facing(i)
		if animate:
			member.walk_to(target_pos)
		else:
			member.stop_walking()
			member.position = target_pos
			member.facing = member.idle_facing

	for unit in units:
		if unit.state == Unit.State.RESERVE and not unit.on_errand:
			var res_pos := _get_reserve_position(unit)
			unit.idle_facing = 1
			if animate:
				unit.walk_to(res_pos)
			else:
				unit.stop_walking()
				unit.position = res_pos
				unit.facing = 1


func _get_reserve_position(unit: Unit) -> Vector2:
	var idx := clampi(unit.reserve_index, 0, RESERVE_POSITIONS.size() - 1)
	return RESERVE_POSITIONS[idx]


func log_event(message: String, category: StringName = &"info") -> void:
	log_message.emit(message, category)


func hint_once(hint_id: StringName, text: String) -> void:
	if _shown_hints.has(hint_id):
		return
	_shown_hints[hint_id] = true
	hint_requested.emit(text)


# --- Zakończenie poziomu ------------------------------------------------------

func _check_end_conditions() -> void:
	if finished:
		return
	var active_count := 0
	for unit in units:
		if unit.is_active():
			active_count += 1

	var reason := ""
	if units_served >= units.size() and units.size() > 0:
		reason = "Cały komitet zrobił zakupy!"
	elif stock <= 0:
		reason = "Towar w sklepie wyczerpany!"
	elif time_left <= 0.0:
		reason = "Sklep został zamknięty!"
	elif active_count == 0:
		reason = "Wszystkie pozostałe osoby zrezygnowały z kolejki."
	else:
		return

	_finish_level(reason)


func _finish_level(reason: String) -> void:
	finished = true
	cancel_targeting()
	serve_timer.stop()
	arrival_timer.stop()
	day_events.stop()
	for enemy in enemies:
		enemy.deactivate()

	var victory := units_served >= 1
	var patience_breakdown: Array[Dictionary] = []
	var total_patience := 0
	for unit in units:
		var p := roundi(unit.patience) if unit.state != Unit.State.RESIGNED else 0
		total_patience += p
		patience_breakdown.append({
			"name": unit.data.display_name,
			"short_name": unit.display_name,
			"patience": p,
			"max_patience": roundi(unit.data.max_patience),
			"state": unit.state,
		})

	var tier := GameState.get_suspicion_tier()
	_pending_result = {
		"victory": victory,
		"reason": reason,
		"level_title": level.title,
		"goods_name": level.goods_name,
		"units_served": units_served,
		"units_total": units.size(),
		"goods_acquired": goods_acquired,
		"remaining_patience": patience_breakdown,
		"total_patience_left": total_patience,
		"final_suspicion": roundi(GameState.suspicion),
		"final_suspicion_tier": SuspicionSystem.tier_name(tier),
		"alarm_triggered": GameState.alarm_penalty_pending,
		"time_left": time_left,
	}
	finish_banner = ("SUKCES! " if victory else "PORAŻKA! ") + reason
	finish_delay = 1.6
	log_event(finish_banner, &"good" if victory else &"enemy")
	level_ended.emit(_pending_result)
