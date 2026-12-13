class_name AmbientNPCSystem
extends Node2D
## Animowani mieszkańcy osiedla poruszający się wyłącznie po wyznaczonym grafie
## chodników i ścieżek na mapie (bez przechodzenia przez budynki i bez blokowania kliknięć).

const WAYPOINTS: Array[Vector2] = [
	Vector2(224, 126), # 0: klatka Bloku 14
	Vector2(312, 150), # 1: skrzyżowanie główne
	Vector2(370, 174), # 2: przy Kiosku Ruchu
	Vector2(426, 198), # 3: ławka pod Kioskiem
	Vector2(436, 128), # 4: przed Sklepem spożywczym
	Vector2(502, 152), # 5: przed Sklepem mięsnym
	Vector2(304, 224), # 6: chodnik przy Przystanku
	Vector2(246, 212), # 7: przy wjeździe do garaży
	Vector2(142, 162), # 8: lewy chodnik pod Blokiem 14 / Piwnica
	Vector2(320, 102), # 9: ścieżka przez podwórko / trzepak
]

const EDGES := {
	0: [1, 8, 9],
	1: [0, 2, 4, 6, 7, 9],
	2: [1, 3, 4],
	3: [2, 5, 6],
	4: [1, 2, 5],
	5: [3, 4],
	6: [1, 3, 7],
	7: [1, 6, 8],
	8: [0, 7],
	9: [0, 1, 4],
}

const CHATTER := ["...", "Zimno dziś", "Rzucili?", "Kolejka!", "Dzień dobry"]
const MAX_WALKERS := 7

var _sprites: Array[Texture2D] = []
var _npcs: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _anim_t := 0.0
var activity_scale := 1.0
var delivery_active := false


func _ready() -> void:
	_rng.randomize()
	for i in range(4):
		var path := "res://assets/sprites/characters/citizen_%d.png" % i
		if ResourceLoader.exists(path):
			_sprites.append(load(path) as Texture2D)
	_spawn_walkers()


func _spawn_walkers() -> void:
	_npcs.clear()
	for i in range(MAX_WALKERS):
		var start_wp := i % WAYPOINTS.size()
		var next_wp := _pick_neighbor(start_wp, -1)
		_npcs.append({
			"pos": WAYPOINTS[start_wp] + Vector2(_rng.randf_range(-4, 4), _rng.randf_range(-2, 2)),
			"from_wp": start_wp,
			"to_wp": next_wp,
			"speed": _rng.randf_range(14.0, 21.0),
			"pause": 0.0 if i < 4 else _rng.randf_range(0.4, 2.0),
			"facing": 1,
			"tex_idx": i % maxi(_sprites.size(), 1),
			"phase": _rng.randf() * 10.0,
			"bubble": "",
			"bubble_left": 0.0,
		})


func set_environment_state(activity: float, has_delivery: bool) -> void:
	activity_scale = clampf(activity, 0.35, 1.0)
	delivery_active = has_delivery


func _pick_neighbor(wp: int, avoid: int) -> int:
	var nbs: Array = EDGES.get(wp, [1])
	if nbs.size() > 1 and avoid >= 0:
		var filtered := nbs.filter(func(x: int) -> bool: return x != avoid)
		if not filtered.is_empty():
			# Gdy jest dostawa w sklepie, mieszkańcy chętniej idą w stronę węzłów 4 i 5!
			if delivery_active and (filtered.has(4) or filtered.has(5)) and _rng.randf() < 0.6:
				return 5 if filtered.has(5) else 4
			return int(filtered[_rng.randi() % filtered.size()])
	return int(nbs[_rng.randi() % nbs.size()])


func _process(delta: float) -> void:
	_anim_t += delta
	var visible_count := maxi(3, int(roundf(MAX_WALKERS * activity_scale)))
	for i in range(_npcs.size()):
		var npc: Dictionary = _npcs[i]
		npc["visible"] = i < visible_count
		if not npc["visible"]:
			continue
		npc["bubble_left"] = maxf(0.0, float(npc["bubble_left"]) - delta)
		if float(npc["pause"]) > 0.0:
			npc["pause"] = float(npc["pause"]) - delta
			npc["walking"] = false
			continue

		var target: Vector2 = WAYPOINTS[int(npc["to_wp"])]
		var pos: Vector2 = npc["pos"]
		var diff := target - pos
		if diff.length() <= 2.0:
			var cur := int(npc["to_wp"])
			var prev := int(npc["from_wp"])
			npc["from_wp"] = cur
			npc["to_wp"] = _pick_neighbor(cur, prev)
			# Krótki postój przy ławce, przystanku lub sklepie
			if cur in [3, 4, 5, 6, 9] and _rng.randf() < 0.65:
				npc["pause"] = _rng.randf_range(1.6, 3.8)
				npc["walking"] = false
				if _rng.randf() < 0.35:
					npc["bubble"] = CHATTER[_rng.randi() % CHATTER.size()]
					npc["bubble_left"] = 2.0
			else:
				npc["pause"] = _rng.randf_range(0.2, 0.7)
		else:
			var dir := diff.normalized()
			npc["pos"] = pos + dir * float(npc["speed"]) * delta
			if absf(dir.x) > 0.1:
				npc["facing"] = 1 if dir.x > 0.0 else -1
			npc["walking"] = true
	queue_redraw()


func _draw() -> void:
	if _sprites.is_empty():
		return
	# Rysuj posortowane w osi Y (prosty y-sort)
	var draw_list: Array[Dictionary] = []
	for npc in _npcs:
		if npc.get("visible", true):
			draw_list.append(npc)
	# Dodatkowe 2 osoby czekające przed sklepem, gdy trwa dostawa!
	if delivery_active:
		draw_list.append({"pos": Vector2(492, 146), "facing": 1, "walking": false, "tex_idx": 0, "phase": 1.0, "bubble": "", "bubble_left": 0.0})
		draw_list.append({"pos": Vector2(482, 142), "facing": 1, "walking": false, "tex_idx": 2, "phase": 2.4, "bubble": "", "bubble_left": 0.0})

	draw_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["pos"].y < b["pos"].y)

	for npc in draw_list:
		var pos: Vector2 = npc["pos"]
		var tex: Texture2D = _sprites[int(npc["tex_idx"]) % _sprites.size()]
		var walking: bool = bool(npc.get("walking", false))
		var frame := (1 + (int((_anim_t + float(npc["phase"])) * 7.0) % 2)) if walking else 0
		var src := Rect2(frame * 24, 0, 24, 32)
		var f: float = float(npc["facing"])
		# Skalowanie 0.62 pasuje idealnie do skali budynków na mapie izometrycznej
		draw_set_transform(pos, 0.0, Vector2(0.62 * f, 0.62))
		draw_texture_rect_region(tex, Rect2(-12, -29, 24, 32), src)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		if float(npc["bubble_left"]) > 0.0 and String(npc["bubble"]) != "":
			var txt: String = npc["bubble"]
			draw_rect(Rect2(pos.x - 16, pos.y - 26, 32, 9), Palette.PAPER_FORM)
			draw_rect(Rect2(pos.x - 16, pos.y - 26, 32, 9), Palette.INK, false, 1.0)
			PixelArt.draw_text_centered(self, pos.x, pos.y - 19, txt, 6, Palette.INK_TEXT, Color(0, 0, 0, 0))
