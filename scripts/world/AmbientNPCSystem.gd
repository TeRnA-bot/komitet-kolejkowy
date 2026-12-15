class_name AmbientNPCSystem
extends Node2D
## System ruchu pieszych v0.9 (mapa 2048 × 1138, układ A+C).
## • Twarde strefy zakazu ruchu (BLOCKED_ZONES — 14 poligonów budynków, garaży i pawilonów).
## • 46-węzłowa sieć rzeczywistych chodników AStar2D z 3 oznaczonymi przejściami zebra.
## • Etap 9 (v0.9): Podział na 6 spójnych stref pieszych (ZONE_NODES + dedykowane podgrafy AStar2D).
##   Każdy zwykły mieszkaniec porusza się WYŁĄCZNIE po chodnikach przypisanej strefy;
##   wyjątki międzystrefowe (`inter_zone = true`) to wyłącznie Listonosz, Inspektor i Milicjant.
## • Audyty: verify_pedestrian_network() + verify_zone_confinement().

## 14 rzeczywistych obszarów niedostępnych (bryły budynków, pawilonów i garaży na mapie 2048×1138).
const BLOCKED_ZONES := [
	{"name": "Pewex i PSS Społem", "poly": [Vector2(166, 460), Vector2(636, 616), Vector2(620, 678), Vector2(148, 524)]},
	{"name": "Kiosk Ruchu",        "poly": [Vector2(592, 668), Vector2(678, 696), Vector2(662, 734), Vector2(578, 704)]},
	{"name": "Wiata przystanku",   "poly": [Vector2(748, 694), Vector2(886, 742), Vector2(874, 780), Vector2(738, 730)]},
	{"name": "Blok 14 (Zachód)",   "poly": [Vector2(632, 398), Vector2(860, 492), Vector2(836, 604), Vector2(612, 500)]},
	{"name": "Blok 14 (Południe)", "poly": [Vector2(866, 582), Vector2(1118, 668), Vector2(1090, 736), Vector2(842, 648)]},
	{"name": "Blok 14 (Północ)",   "poly": [Vector2(782, 322), Vector2(1050, 238), Vector2(1242, 328), Vector2(1210, 418), Vector2(1010, 344), Vector2(816, 410)]},
	{"name": "Blok 14 (Wschód)",   "poly": [Vector2(1204, 392), Vector2(1382, 456), Vector2(1352, 532), Vector2(1188, 474)]},
	{"name": "Blok nr 16",         "poly": [Vector2(1372, 704), Vector2(1586, 774), Vector2(1564, 916), Vector2(1362, 858)]},
	{"name": "Garaże osiedlowe",   "poly": [Vector2(1074, 778), Vector2(1296, 846), Vector2(1284, 898), Vector2(1062, 834)]},
	{"name": "Warsztat naprawczy", "poly": [Vector2(1532, 902), Vector2(1706, 954), Vector2(1682, 1018), Vector2(1508, 962)]},
	{"name": "Szkoła podstawowa",  "poly": [Vector2(278, 122), Vector2(614, 72), Vector2(652, 178), Vector2(312, 248)]},
	{"name": "Przychodnia",        "poly": [Vector2(1330, 256), Vector2(1528, 296), Vector2(1508, 388), Vector2(1312, 344)]},
	{"name": "Administracja",      "poly": [Vector2(1560, 308), Vector2(1760, 350), Vector2(1740, 430), Vector2(1540, 390)]},
	{"name": "Kotłownia",          "poly": [Vector2(1662, 132), Vector2(1944, 176), Vector2(1930, 274), Vector2(1648, 232)]},
]

const NAV_NODES := {
	# Chodnik Centrum Handlowego (Pewex -> PSS Społem -> Kiosk Ruchu -> Przystanek -> Zebra 1)
	0: Vector2(180, 585),   # przed Pewexem
	1: Vector2(335, 642),   # między Pewexem a PSS Społem
	2: Vector2(495, 700),   # przed PSS Społem
	3: Vector2(648, 754),   # przed Kioskiem Ruchu
	4: Vector2(796, 804),   # przed wiatą Przystanku autobusowego (wsiadanie do autobusu!)
	5: Vector2(905, 842),   # słup ogłoszeniowy przy skrzyżowaniu
	# Zebra 1 (główna aleja na stronę Targowiska)
	6: Vector2(828, 868),   # środek Zebry 1
	7: Vector2(770, 916),   # chodnik po stronie Targowiska
	# Targowisko osiedlowe (lewy dolny sektor)
	8: Vector2(520, 880),   # stoiska Targowiska (wschód)
	9: Vector2(290, 808),   # główna alejka Targowiska
	10: Vector2(165, 920),  # stoiska dolne Targowiska
	11: Vector2(430, 1020), # południowe wyjście z Targowiska
	# Centralne Podwórko (serce czworoboku wielkiej płyty — wyłącznie przez otwartą bramę wschodnią!)
	12: Vector2(968, 558),  # ławka i piaskownica (zachód podwórka)
	13: Vector2(1055, 518), # trzepak i ławka północna
	14: Vector2(1152, 566), # otwarta brama wschodnia podwórka
	15: Vector2(728, 758),  # chodnik między Kioskiem Ruchu a wiatą Przystanku
	16: Vector2(1248, 636), # chodnik zewnętrzny po wschodniej stronie Bloku nr 14
	# Zebra 2 (przejście przez ulicę poprzeczną na stronę Garaży i Bloku nr 16)
	17: Vector2(1090, 915), # chodnik przed Garażami osiedlowymi
	18: Vector2(1012, 882), # środek Zebry 2
	19: Vector2(1275, 965), # alejka między Garażami a Blokiem nr 16
	20: Vector2(1468, 972), # przed Blokiem mieszkalnym nr 16
	21: Vector2(1656, 868), # alejka przy Warsztacie naprawczym (od północy)
	22: Vector2(1760, 725), # Park osiedlowy i ławki (wschód)
	23: Vector2(1895, 675), # Boisko rekreacyjne (wschód)
	24: Vector2(1545, 660), # chodnik wzdłuż parku
	25: Vector2(1445, 622), # środek Zebry 3 (przejście przez ulicę poprzeczną)
	# Strefa Przychodni, Administracji i Kotłowni (północny wschód)
	26: Vector2(1386, 394), # przed Przychodnią rejonową (na chodniku!)
	27: Vector2(1532, 394), # alejka między Przychodnią a Administracją
	28: Vector2(1770, 294), # przed Węzłem cieplnym – kotłownią
	29: Vector2(1284, 354), # chodnik północny za Blokiem nr 14
	# Strefa Szkoły podstawowej, Boiska, Piekarni i Bloku nr 18 (północny zachód)
	30: Vector2(616, 344),  # alejka między Blokiem nr 14 a Boiskiem szkolnym
	31: Vector2(530, 345),  # Boisko szkolne
	32: Vector2(442, 268),  # wejście do Szkoły podstawowej
	33: Vector2(335, 422),  # Piekarnia / sklep lokalny nad Pewexem
	34: Vector2(185, 315),  # Plac zabaw przy Bloku nr 18
	35: Vector2(560, 492),  # alejka za PSS Społem (poza bryłą pawilonu i Bloku 14!)
	# Dodatkowe punkty narożne gwarantujące 100% omijania brył budynków
	36: Vector2(1148, 742), # narożnik chodnika południowo-wschodniego Bloku nr 14
	37: Vector2(1382, 578), # chodnik północno-zachodni przed Zebrą 3
	38: Vector2(1018, 214), # alejka za północnym skrzydłem Bloku nr 14
	39: Vector2(128, 558),  # zachodni skraj chodnika obok Pewexu
	40: Vector2(134, 466),  # północno-zachodni chodnik przy Pewexie
	41: Vector2(1552, 290), # chodnik północny za Administracją (dojście do Kotłowni)
	42: Vector2(1692, 1038),# południowy chodnik za Warsztatem naprawczym
	43: Vector2(1742, 922), # wschodni chodnik przy Warsztacie
	44: Vector2(1268, 286), # północno-wschodni narożnik chodnika za Blokiem nr 14
	45: Vector2(1312, 240), # północny chodnik przy Przychodni rejonowej
}

const CROSSWALK_NODES := [6, 18, 25]
const BENCH_NODES := [12, 13, 22, 4]
const SHOP_NODES := [0, 1, 2, 3, 33, 8]

## Etap 9 (v0.9): 6 spójnych stref osiedla — każdy mieszkaniec bez flagi inter_zone
## korzysta wyłącznie z podgrafu AStar2D swojej strefy (zero włóczenia się przez całą mapę!).
const ZONE_NODES := {
	"courtyard":      [12, 13, 14, 16, 36, 37],
	"commercial":     [39, 0, 1, 2, 3, 15, 4, 5],
	"market":         [7, 8, 9, 10, 11],
	"garages_east":   [17, 19, 20, 42, 43, 21, 22, 23, 24],
	"school_west":    [30, 31, 32, 33, 34, 35, 40],
	"north_services": [26, 27, 28, 29, 41, 44, 45],
}

const ZONE_COLORS := {
	"courtyard":      Color(0.38, 0.92, 0.52, 0.85),
	"commercial":     Color(0.96, 0.78, 0.28, 0.85),
	"market":         Color(0.95, 0.52, 0.30, 0.85),
	"garages_east":   Color(0.45, 0.75, 0.98, 0.85),
	"school_west":    Color(0.84, 0.55, 0.98, 0.85),
	"north_services": Color(0.55, 0.95, 0.90, 0.85),
}

## Każda krawędź omija wszystkie 14 poligonów BLOCKED_ZONES i nie wchodzi na jezdnię poza zebrami!
const NAV_EDGES := [
	# Centrum Handlowe i przystanek
	[39, 0], [0, 1], [1, 2], [2, 3], [3, 15], [15, 4], [4, 5],
	# Zebra 1 <-> Targowisko
	[4, 6], [5, 6], [6, 7], [7, 8], [8, 9], [9, 10], [10, 11], [11, 7],
	# Centralne Podwórko <-> otwarta brama wschodnia (14 -> 16 -> 36 -> 5)
	[12, 13], [13, 14], [14, 12], [14, 16], [16, 36], [36, 5],
	# Zebra 2 <-> Garaże, Blok nr 16, Warsztat i Park
	[5, 18], [18, 17], [17, 19], [19, 20], [20, 42], [42, 43], [43, 21], [21, 22], [22, 23], [22, 24],
	# Zebra 3 <-> Przychodnia, Administracja, Kotłownia i północny chodnik
	[16, 37], [37, 25], [25, 24], [37, 26], [26, 29], [44, 45], [45, 41], [41, 27], [41, 28],
	# Północne obejście Bloku nr 14 <-> Szkoła, Boisko, Piekarnia i Pewex
	[29, 44], [44, 38], [38, 30], [30, 31], [31, 32], [31, 33], [32, 34], [33, 34],
	[33, 40], [40, 39], [33, 35], [35, 30],
]

const ROLE_CHATTER := {
	"retiree": ["Idzie zima...", "Kaloryfery chłodne", "Pół dnia w kolejce", "Dzień dobry!"],
	"halinka": ["Widział ktoś Wigry?", "U nas w czternastce spokój", "Dziękuję Komitetowi!"],
	"worker": ["Czekam na Jelcza 127", "Po drugiej zmianie...", "Oby nie padało"],
	"janitor": ["Porządek na podwórku!", "Zamiatam liście", "Kontrola się zbliża"],
	"janitor_snow": ["Ale nasypało!", "Odśnieżam przejście", "Ślisko przed szkołą!"],
	"kid": ["Gramy na boisku!", "Kto ma kapsle?", "Po lekcjach na trzepak!"],
	"shopkeeper": ["Dostawa do Społem!", "Towar jest, ale kiedy sprzedaż...", "Chleb świeży!"],
	"elder_kiosk": ["Jest dzisiejsza? — Jest, wczorajsza.", "Słyszała pani?", "W Pewexie rzucili kawę!"],
	"mechanic": ["Maluch znowu nie pali", "Klucz płaski 13...", "Zajrzyj do warsztatu"],
	"zdzislaw": ["Mam uszczelkę w boksie", "Nie zastawiać garażu!", "Porządek musi być"],
	"postman": ["Polecony do Bloku 14!", "Pismo ze spółdzielni", "Poczta przyszła!"],
	"bus_driver": ["Linia 127 — odjazd!", "Proszę się odsunąć", "Następny przystanek!"],
	"inspector": ["Sprawdzę kotłownię", "Gdzie protokół windy?", "Zima idzie..."],
	"cinkciarz": ["Bony Pekao, dolary?", "Tylko cicho, proszę...", "Kawa z Pewexu czeka"],
	"milicjant": ["Spokój na osiedlu", "Proszę nie tarasować", "Obchód dzielnicy"],
}

const RESIDENT_ROSTER := [
	{"id": "stefan",      "role": "retiree",     "sprite": "npc_stefan",       "speed": 20.0, "home": 12, "zone": "courtyard",      "inter_zone": false, "active_periods": [0, 1, 2]},
	{"id": "halinka",     "role": "halinka",     "sprite": "npc_halinka",      "speed": 24.0, "home": 12, "zone": "courtyard",      "inter_zone": false, "active_periods": [0, 1, 2, 3]},
	{"id": "worker_1",    "role": "worker",      "sprite": "npc_worker",       "speed": 29.0, "home": 4,  "zone": "commercial",     "inter_zone": false, "active_periods": [0, 1, 2, 3]},
	{"id": "kazimierz",   "role": "janitor",     "sprite": "npc_kazimierz",    "speed": 22.0, "home": 14, "zone": "courtyard",      "inter_zone": false, "active_periods": [0, 1, 2]},
	{"id": "kid_1",       "role": "kid",         "sprite": "npc_kid_a",        "speed": 34.0, "home": 12, "zone": "courtyard",      "inter_zone": false, "active_periods": [1, 2]},
	{"id": "kid_2",       "role": "kid",         "sprite": "npc_kid_b",        "speed": 32.0, "home": 31, "zone": "school_west",    "inter_zone": false, "active_periods": [1, 2]},
	{"id": "shop_1",      "role": "shopkeeper",  "sprite": "npc_shopkeeper",   "speed": 23.0, "home": 2,  "zone": "commercial",     "inter_zone": false, "active_periods": [0, 1, 2]},
	{"id": "kiosk_elder", "role": "elder_kiosk", "sprite": "npc_babcia_kiosk", "speed": 19.0, "home": 3,  "zone": "commercial",     "inter_zone": false, "active_periods": [0, 1, 2]},
	{"id": "mietek",      "role": "mechanic",    "sprite": "npc_mechanic",     "speed": 24.0, "home": 21, "zone": "garages_east",   "inter_zone": false, "active_periods": [0, 1, 2, 3]},
	{"id": "zdzislaw",    "role": "zdzislaw",    "sprite": "npc_zdzislaw",     "speed": 23.0, "home": 17, "zone": "garages_east",   "inter_zone": false, "active_periods": [1, 2, 3]},
	{"id": "driver_1",    "role": "bus_driver",  "sprite": "npc_bus_driver",   "speed": 25.0, "home": 4,  "zone": "commercial",     "inter_zone": false, "active_periods": [0, 1, 2]},
	{"id": "cinkciarz_1", "role": "cinkciarz",   "sprite": "npc_cinkciarz",    "speed": 24.0, "home": 8,  "zone": "market",         "inter_zone": false, "active_periods": [0, 1, 2, 3]},
	# Jawne wyjątki międzystrefowe (służby / obchód całego osiedla):
	{"id": "marek_post",  "role": "postman",     "sprite": "npc_postman",      "speed": 31.0, "home": 27, "zone": "north_services", "inter_zone": true,  "active_periods": [0, 1, 2]},
	{"id": "krawczyk",    "role": "inspector",   "sprite": "npc_inspector",    "speed": 22.0, "home": 27, "zone": "north_services", "inter_zone": true,  "active_periods": [1, 2]},
	{"id": "milicjant_1", "role": "milicjant",   "sprite": "npc_milicjant",    "speed": 25.0, "home": 5,  "zone": "commercial",     "inter_zone": true,  "active_periods": [0, 1, 2, 3]},
]

var astar := AStar2D.new()
var _zone_astars: Dictionary = {} # zone_id: String -> AStar2D (wyłącznie węzły i krawędzie danej strefy!)
var _textures: Dictionary = {}
var _umbrella_tex: Texture2D = null
var _npcs: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _anim_t := 0.0

var traffic_ref: TrafficSystem = null
var current_period: int = 1
var current_weather: int = 0
var activity_scale := 1.0
var delivery_active := false
var debug_paths := false


func _ready() -> void:
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.randomize()
	_build_nav_graph()
	_load_textures()
	_spawn_residents()


func _build_nav_graph() -> void:
	astar.clear()
	for id in NAV_NODES:
		astar.add_point(int(id), NAV_NODES[id])
	for edge in NAV_EDGES:
		astar.connect_points(int(edge[0]), int(edge[1]), true)

	_zone_astars.clear()
	for z_id in ZONE_NODES:
		var za := AStar2D.new()
		var z_nodes: Array = ZONE_NODES[z_id]
		for nid in z_nodes:
			var n_int := int(nid)
			if NAV_NODES.has(n_int):
				za.add_point(n_int, NAV_NODES[n_int])
		for edge in NAV_EDGES:
			var a := int(edge[0])
			var b := int(edge[1])
			if z_nodes.has(a) and z_nodes.has(b):
				za.connect_points(a, b, true)
		_zone_astars[z_id] = za


static func is_node_in_zone(node_id: int, zone_id: String) -> bool:
	var z_nodes: Array = ZONE_NODES.get(zone_id, [])
	return z_nodes.has(node_id)


func is_node_allowed_for_npc(npc: Dictionary, node_id: int) -> bool:
	if bool(npc.get("inter_zone", false)):
		return NAV_NODES.has(node_id)
	return is_node_in_zone(node_id, String(npc.get("allowed_zone_id", "")))


## Audyt Etapu 9 (v0.9): weryfikuje spójność podgrafów stref oraz 100% przestrzegania stref przez NPC!
func verify_zone_confinement() -> Dictionary:
	var violations := 0
	var disconnected_zones := 0
	var inter_zone_count := 0
	var confined_count := 0
	var issues: Array[String] = []

	# 1. Spójność każdego podgrafu strefowego
	for z_id in ZONE_NODES:
		var z_nodes: Array = ZONE_NODES[z_id]
		var za: AStar2D = _zone_astars.get(z_id)
		if za == null or z_nodes.is_empty():
			disconnected_zones += 1
			issues.append("Strefa %s pusta lub brak AStar2D" % z_id)
			continue
		var first_id := int(z_nodes[0])
		for other in z_nodes:
			var oid := int(other)
			if oid != first_id and za.get_id_path(first_id, oid).size() < 2:
				disconnected_zones += 1
				issues.append("Strefa %s niespójna: %d -> %d" % [z_id, first_id, oid])

	# 2. Sprawdzenie każdego NPC (węzeł domowy, bieżący, aktywna ścieżka + 10 prób losowania celów)
	for npc in _npcs:
		var is_iz := bool(npc.get("inter_zone", false))
		var zone_id := String(npc.get("allowed_zone_id", ""))
		if is_iz:
			inter_zone_count += 1
			continue
		confined_count += 1
		var nid_str := String(npc["id"])
		if not is_node_in_zone(int(npc["home"]), zone_id):
			violations += 1
			issues.append("NPC %s: home=%d poza strefą %s" % [nid_str, int(npc["home"]), zone_id])
		if not is_node_in_zone(int(npc["current_node"]), zone_id):
			violations += 1
			issues.append("NPC %s: current=%d poza strefą %s" % [nid_str, int(npc["current_node"]), zone_id])
		for pid in (npc["path_ids"] as PackedInt64Array):
			if not is_node_in_zone(int(pid), zone_id):
				violations += 1
				issues.append("NPC %s: krok trasy %d poza strefą %s" % [nid_str, int(pid), zone_id])
		var za: AStar2D = _zone_astars.get(zone_id)
		for _t in range(10):
			var g := _pick_scheduled_goal(npc)
			if not is_node_in_zone(g, zone_id):
				violations += 1
				issues.append("NPC %s: wylosowany cel %d poza strefą %s" % [nid_str, g, zone_id])
			elif za != null and g != int(npc["current_node"]):
				var test_path := za.get_id_path(int(npc["current_node"]), g)
				for tp in test_path:
					if not is_node_in_zone(int(tp), zone_id):
						violations += 1
						issues.append("NPC %s: ścieżka testowa %d poza strefą %s" % [nid_str, int(tp), zone_id])

	return {
		"ok": violations == 0 and disconnected_zones == 0,
		"zones": ZONE_NODES.size(),
		"checked_npcs": _npcs.size(),
		"confined_count": confined_count,
		"inter_zone_count": inter_zone_count,
		"violations": violations,
		"disconnected_zones": disconnected_zones,
		"issues": issues,
	}


static func is_point_in_blocked_zone(pt: Vector2) -> bool:
	for z in BLOCKED_ZONES:
		var poly := PackedVector2Array(z["poly"])
		if Geometry2D.is_point_in_polygon(pt, poly):
			return true
	return false


static func is_point_walkable(pt: Vector2) -> bool:
	if pt.x < 12.0 or pt.x > 2036.0 or pt.y < 12.0 or pt.y > 1126.0:
		return false
	return not is_point_in_blocked_zone(pt)


## Twardy audyt sieci pieszych: weryfikuje KAŻDY węzeł i KAŻDĄ krawędź przeciwko
## 14 poligonom budynków (BLOCKED_ZONES) ORAZ masce jezdni (poza 3 zebrami)!
func verify_pedestrian_network(road_mask: Image = null) -> Dictionary:
	var checked_samples := 0
	var blocked_hits := 0
	var jaywalk_hits := 0
	var issues: Array[String] = []

	for id in NAV_NODES:
		var p: Vector2 = NAV_NODES[id]
		checked_samples += 1
		if is_point_in_blocked_zone(p):
			blocked_hits += 1
			issues.append("NODE %d @(%.0f,%.0f) w budynku" % [int(id), p.x, p.y])

	var mw := road_mask.get_width() if road_mask != null else 0
	var mh := road_mask.get_height() if road_mask != null else 0
	for edge in NAV_EDGES:
		var id_a := int(edge[0])
		var id_b := int(edge[1])
		var a: Vector2 = NAV_NODES[id_a]
		var b: Vector2 = NAV_NODES[id_b]
		var is_cw := CROSSWALK_NODES.has(id_a) or CROSSWALK_NODES.has(id_b)
		var steps := maxi(6, int(a.distance_to(b) / 8.0))
		for s in range(steps + 1):
			var pt := a.lerp(b, float(s) / float(steps))
			checked_samples += 1
			if is_point_in_blocked_zone(pt):
				blocked_hits += 1
				if issues.size() < 16:
					issues.append("EDGE %d-%d @(%.0f,%.0f) przez budynek" % [id_a, id_b, pt.x, pt.y])
			if road_mask != null and not is_cw:
				var px := clampi(int(round(pt.x)), 0, mw - 1)
				var py := clampi(int(round(pt.y)), 0, mh - 1)
				if road_mask.get_pixel(px, py).r > 0.5:
					jaywalk_hits += 1
					if issues.size() < 16:
						issues.append("EDGE %d-%d @(%.0f,%.0f) na asfalcie poza zebra" % [id_a, id_b, pt.x, pt.y])

	return {
		"ok": blocked_hits == 0 and jaywalk_hits == 0,
		"checked": checked_samples,
		"blocked_hits": blocked_hits,
		"jaywalk_hits": jaywalk_hits,
		"issues": issues,
	}


func _load_textures() -> void:
	var names := [
		"npc_retiree", "npc_woman_bag", "npc_worker", "npc_janitor",
		"npc_kid_a", "npc_kid_b", "npc_babcia_kiosk", "npc_shopkeeper",
		"npc_postman", "npc_bus_driver", "npc_mechanic", "npc_halinka",
		"npc_zdzislaw", "npc_inspector", "npc_kazimierz", "npc_stefan",
		"npc_cinkciarz", "npc_milicjant",
	]
	for n in names:
		var path := "res://assets/sprites/characters/%s.png" % n
		if ResourceLoader.exists(path):
			_textures[n] = load(path) as Texture2D
	var umb_path := "res://assets/sprites/props/prop_umbrella.png"
	if ResourceLoader.exists(umb_path):
		_umbrella_tex = load(umb_path) as Texture2D


func _spawn_residents() -> void:
	for npc in _npcs:
		var nd: Node2D = npc.get("node")
		if is_instance_valid(nd):
			nd.queue_free()
	_npcs.clear()

	for i in range(RESIDENT_ROSTER.size()):
		var spec: Dictionary = RESIDENT_ROSTER[i]
		var zone_id := String(spec.get("zone", "courtyard"))
		var is_inter_zone := bool(spec.get("inter_zone", false))
		var start_node := _pick_initial_node_for_role(String(spec["role"]), int(spec["home"]), zone_id, is_inter_zone)
		var start_pos: Vector2 = NAV_NODES[start_node]

		var holder := Node2D.new()
		holder.name = "NPC_%s" % spec["id"]
		holder.position = start_pos.round()

		var spr := Sprite2D.new()
		spr.name = "Sprite"
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.texture = _textures.get(spec["sprite"], _textures.get("npc_worker"))
		spr.hframes = 6
		spr.frame = 0
		# Wspólna skala świata v0.7: pieszy ~27 px wysokości (spójny z Maluchem 42 px i Jelczem 132 px!)
		spr.scale = Vector2(0.86, 0.86)
		spr.offset = Vector2(0, -14)
		holder.add_child(spr)

		var umb := Sprite2D.new()
		umb.name = "Umbrella"
		umb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		umb.texture = _umbrella_tex
		umb.position = Vector2(0, -22)
		umb.scale = Vector2(0.92, 0.92)
		umb.visible = false
		holder.add_child(umb)

		var bubble_lbl := Label.new()
		bubble_lbl.name = "Bubble"
		bubble_lbl.visible = false
		bubble_lbl.position = Vector2(-50, -40)
		bubble_lbl.custom_minimum_size = Vector2(100, 12)
		bubble_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bubble_lbl.add_theme_font_size_override("font_size", 6)
		bubble_lbl.add_theme_color_override("font_color", Palette.INK_TEXT)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Palette.PAPER_FORM
		sb.border_color = Palette.INK
		sb.set_border_width_all(1)
		sb.set_content_margin_all(1)
		bubble_lbl.add_theme_stylebox_override("normal", sb)
		holder.add_child(bubble_lbl)

		add_child(holder)

		var npc := {
			"id": spec["id"],
			"role": spec["role"],
			"home": int(spec["home"]),
			"spawn_zone_id": zone_id,
			"allowed_zone_id": zone_id,
			"inter_zone": is_inter_zone,
			"active_periods": spec["active_periods"],
			"speed": float(spec["speed"]),
			"pos": start_pos,
			"current_node": start_node,
			"goal_node": start_node,
			"path_ids": PackedInt64Array(),
			"path_idx": 0,
			"pause": 0.0 if i < 10 else _rng.randf_range(0.5, 2.2),
			"activity": "walking", # walking, bench_sit, chatting, shopping, waiting_bus, resting, gesture
			"gesture_kind": "",    # shrug, check_watch, wave_hands, helpless_arms, shake_head
			"gesture_left": 0.0,
			"facing_x": 1,
			"facing_back": false,
			"walking": false,
			"phase": _rng.randf() * 10.0,
			"bubble_left": 0.0,
			"boarded_bus": false,
			"board_timer": 0.0,
			"node": holder,
			"sprite": spr,
			"umbrella": umb,
			"bubble_lbl": bubble_lbl,
		}
		_assign_next_goal(npc)
		_npcs.append(npc)


func bind_traffic(traffic: TrafficSystem) -> void:
	traffic_ref = traffic
	if traffic_ref != null:
		if not traffic_ref.bus_arrived_at_stop.is_connected(_on_bus_arrived):
			traffic_ref.bus_arrived_at_stop.connect(_on_bus_arrived)
		if not traffic_ref.bus_departed_stop.is_connected(_on_bus_departed):
			traffic_ref.bus_departed_stop.connect(_on_bus_departed)


func set_environment_state(activity: float, has_delivery: bool, period: int = 1, weather: int = 0) -> void:
	activity_scale = clampf(activity, 0.35, 1.0)
	delivery_active = has_delivery
	current_period = period
	current_weather = weather
	_refresh_weather_visuals()


func _refresh_weather_visuals() -> void:
	var rainy := current_weather in [WeatherSystem.Weather.LIGHT_RAIN, WeatherSystem.Weather.HEAVY_RAIN]
	var snowy := current_weather == WeatherSystem.Weather.SNOW
	for npc in _npcs:
		var umb: Sprite2D = npc["umbrella"]
		var spr: Sprite2D = npc["sprite"]
		var role: String = npc["role"]
		umb.visible = rainy and role not in ["kid", "janitor", "mechanic", "milicjant"]
		spr.modulate = Color(0.92, 0.95, 1.0, 1.0) if snowy else Color.WHITE


func _pick_initial_node_for_role(role: String, home: int, zone_id: String, inter_zone: bool) -> int:
	var preferred := home
	match role:
		"retiree": preferred = 12
		"halinka": preferred = 13
		"worker": preferred = 4
		"janitor": preferred = 14
		"kid": preferred = home
		"shopkeeper": preferred = 2
		"elder_kiosk": preferred = 3
		"mechanic": preferred = 21
		"zdzislaw": preferred = 17
		"postman": preferred = 27
		"bus_driver": preferred = 4
		"inspector": preferred = 26
		"cinkciarz": preferred = 8
		"milicjant": preferred = 5
	if not inter_zone and not is_node_in_zone(preferred, zone_id):
		return home if is_node_in_zone(home, zone_id) else int((ZONE_NODES.get(zone_id, [home]) as Array)[0])
	return preferred


func _pick_scheduled_goal(npc: Dictionary) -> int:
	var role: String = npc["role"]
	var cur: int = int(npc["current_node"])
	var home: int = int(npc["home"])
	var zone_id: String = String(npc.get("allowed_zone_id", "courtyard"))
	var is_inter_zone: bool = bool(npc.get("inter_zone", false))
	var is_heavy_rain := current_weather == WeatherSystem.Weather.HEAVY_RAIN
	var candidates: Array = []

	if current_period == TimeOfDaySystem.Period.EVENING:
		if cur != home and is_node_allowed_for_npc(npc, home):
			return home
		if is_inter_zone:
			return 5 if role == "milicjant" else home
		var z_list: Array = ZONE_NODES.get(zone_id, [home])
		var alt := z_list.filter(func(n: int) -> bool: return n != cur)
		return int(alt[0]) if not alt.is_empty() else cur

	match role:
		"retiree":
			candidates = [12, 13, 14, 16, 36] if not is_heavy_rain else [12, 13, 14]
		"halinka":
			candidates = [12, 13, 14, 16, 36, 37]
		"worker":
			candidates = [4, 5, 15, 3, 2, 1]
		"janitor":
			candidates = [12, 13, 14, 16, 36, 37]
		"kid":
			if zone_id == "school_west":
				candidates = [31, 32, 34, 33, 30] if not is_heavy_rain else [31, 32]
			else:
				candidates = [12, 13, 14, 16] if not is_heavy_rain else [12, 13]
		"shopkeeper":
			candidates = [39, 0, 1, 2, 3, 15]
		"elder_kiosk":
			candidates = [3, 2, 1, 15, 4]
		"mechanic":
			candidates = [21, 43, 42, 20, 19, 17]
		"zdzislaw":
			candidates = [17, 19, 20, 21, 22, 24]
		"bus_driver":
			candidates = [4, 15, 3, 5]
		"cinkciarz":
			candidates = [7, 8, 9, 10, 11]
		# Trzy jawne wyjątki międzystrefowe (obchód służbowy / poczta):
		"postman":
			candidates = [27, 26, 29, 38, 15, 20, 32, 33, 2]
		"inspector":
			candidates = [27, 26, 28, 15, 20, 16]
		"milicjant":
			candidates = [5, 3, 1, 17, 16, 26]
		_:
			candidates = (ZONE_NODES.get(zone_id, [home]) as Array).duplicate()

	# Twardy filtr strefy: zwykły mieszkaniec NIGDY nie wylosuje węzła spoza swojej strefy!
	var filtered := candidates.filter(func(n: int) -> bool:
		return n != cur and NAV_NODES.has(n) and (is_inter_zone or is_node_in_zone(n, zone_id))
	)
	if filtered.is_empty():
		var fallback: Array = ZONE_NODES.get(zone_id, [])
		filtered = fallback.filter(func(n: int) -> bool: return n != cur and NAV_NODES.has(n))
	if filtered.is_empty():
		return cur
	return int(filtered[_rng.randi() % filtered.size()])


func _assign_next_goal(npc: Dictionary) -> void:
	var start_id := int(npc["current_node"])
	var goal_id := _pick_scheduled_goal(npc)
	if goal_id == start_id:
		# Cel niedostępny albo już na miejscu — pozostań w miejscu i odpocznij (nigdy nie wymyślaj trasy!)
		npc["path_ids"] = PackedInt64Array()
		npc["path_idx"] = 0
		npc["activity"] = "resting"
		npc["pause"] = _rng.randf_range(2.5, 4.5)
		return
	var is_inter_zone := bool(npc.get("inter_zone", false))
	var nav_graph: AStar2D = astar if is_inter_zone else (_zone_astars.get(String(npc.get("allowed_zone_id", "")), astar) as AStar2D)
	var path := nav_graph.get_id_path(start_id, goal_id)
	if path.size() < 2:
		npc["path_ids"] = PackedInt64Array()
		npc["path_idx"] = 0
		npc["activity"] = "resting"
		npc["pause"] = _rng.randf_range(2.5, 4.5)
		return
	npc["goal_node"] = goal_id
	npc["path_ids"] = path
	npc["path_idx"] = 1
	npc["activity"] = "walking"


func _on_bus_arrived(_stop_pos: Vector2, _bus_kind: String) -> void:
	for npc in _npcs:
		if String(npc["role"]) == "worker" and not bool(npc["boarded_bus"]):
			var pos: Vector2 = npc["pos"]
			if pos.distance_to(NAV_NODES[4]) <= 72.0:
				npc["boarded_bus"] = true
				npc["board_timer"] = 18.0
				(npc["node"] as Node2D).visible = false


func _on_bus_departed(_bus_kind: String) -> void:
	for npc in _npcs:
		if bool(npc["boarded_bus"]) and float(npc["board_timer"]) <= 12.0:
			npc["boarded_bus"] = false
			npc["pos"] = NAV_NODES[4]
			npc["current_node"] = 4
			(npc["node"] as Node2D).position = NAV_NODES[4].round()
			(npc["node"] as Node2D).visible = true
			_assign_next_goal(npc)


func get_npcs() -> Array[Dictionary]:
	return _npcs


func _process(delta: float) -> void:
	_anim_t += delta
	var weather_mult := 0.80 if current_weather in [WeatherSystem.Weather.LIGHT_RAIN, WeatherSystem.Weather.HEAVY_RAIN, WeatherSystem.Weather.SNOW] else 1.0

	for npc in _npcs:
		var holder: Node2D = npc["node"]
		var spr: Sprite2D = npc["sprite"]
		var bubble_lbl: Label = npc["bubble_lbl"]

		if bool(npc["boarded_bus"]):
			npc["board_timer"] = float(npc["board_timer"]) - delta
			if float(npc["board_timer"]) <= 0.0:
				npc["boarded_bus"] = false
				npc["pos"] = NAV_NODES[4]
				npc["current_node"] = 4
				holder.position = NAV_NODES[4].round()
				_assign_next_goal(npc)
			else:
				holder.visible = false
				continue

		var periods: Array = npc["active_periods"]
		var should_be_out := periods.has(current_period)
		if current_weather == WeatherSystem.Weather.HEAVY_RAIN and String(npc["role"]) == "kid":
			should_be_out = false
		holder.visible = should_be_out
		if not should_be_out:
			continue

		if float(npc["bubble_left"]) > 0.0:
			npc["bubble_left"] = maxf(0.0, float(npc["bubble_left"]) - delta)
			bubble_lbl.visible = float(npc["bubble_left"]) > 0.0
		else:
			bubble_lbl.visible = false

		if float(npc["gesture_left"]) > 0.0:
			npc["gesture_left"] = maxf(0.0, float(npc["gesture_left"]) - delta)
			if float(npc["gesture_left"]) <= 0.0:
				npc["gesture_kind"] = ""

		if float(npc["pause"]) > 0.0:
			npc["pause"] = float(npc["pause"]) - delta
			npc["walking"] = false
			_update_sprite_frame(npc, spr)
			continue

		var path: PackedInt64Array = npc["path_ids"]
		var idx: int = int(npc["path_idx"])
		if path.is_empty() or idx >= path.size():
			_assign_next_goal(npc)
			continue

		var next_node_id := int(path[idx])
		var target_pos: Vector2 = NAV_NODES[next_node_id]
		var pos: Vector2 = npc["pos"]

		# Czekaj przy przejściu zebra, gdy zbliża się pojazd!
		if CROSSWALK_NODES.has(next_node_id) and traffic_ref != null:
			if traffic_ref.is_vehicle_near(NAV_NODES[next_node_id], 86.0):
				npc["walking"] = false
				npc["activity"] = "waiting_bus"
				npc["gesture_kind"] = "check_watch"
				npc["gesture_left"] = 0.6
				_update_sprite_frame(npc, spr)
				continue

		var diff := target_pos - pos
		if diff.length() <= 3.0:
			npc["pos"] = target_pos
			holder.position = target_pos.round()
			npc["current_node"] = next_node_id
			npc["path_idx"] = idx + 1
			if int(npc["path_idx"]) >= path.size():
				_on_reached_goal(npc, next_node_id)
				_assign_next_goal(npc)
		else:
			var dir := diff.normalized()
			var sep := _compute_separation(npc)
			var step := float(npc["speed"]) * weather_mult * delta
			var candidate := pos + (dir + sep * 0.35).normalized() * step
			# TWARDY ZAKAZ WCHODZENIA W BUDYNKI: jeśli omijanie wpycha w strefę kolizji, idź ściśle w osi chodnika!
			if not is_point_walkable(candidate):
				candidate = pos + dir * step
			if is_point_walkable(candidate):
				npc["pos"] = candidate
				holder.position = candidate.round()
			if absf(dir.x) > 0.12:
				npc["facing_x"] = 1 if dir.x > 0.0 else -1
			npc["facing_back"] = dir.y < -0.22
			npc["walking"] = true
			npc["activity"] = "walking"
			_update_sprite_frame(npc, spr)


func _compute_separation(me: Dictionary) -> Vector2:
	var push := Vector2.ZERO
	var my_pos: Vector2 = me["pos"]
	for other in _npcs:
		if other == me or bool(other["boarded_bus"]):
			continue
		if not (other["node"] as Node2D).visible:
			continue
		var d_vec: Vector2 = my_pos - (other["pos"] as Vector2)
		var dist := d_vec.length()
		if dist > 0.1 and dist < 16.0:
			push += d_vec.normalized() * ((16.0 - dist) / 16.0)
	return push


func _on_reached_goal(npc: Dictionary, node_id: int) -> void:
	var role: String = npc["role"]
	npc["walking"] = false
	if role == "worker" and node_id == 4:
		npc["pause"] = _rng.randf_range(4.5, 8.0)
		npc["activity"] = "waiting_bus"
		npc["gesture_kind"] = "check_watch"
		npc["gesture_left"] = 2.6
	elif BENCH_NODES.has(node_id) and role in ["retiree", "halinka", "elder_kiosk"]:
		npc["pause"] = _rng.randf_range(4.2, 7.5)
		npc["activity"] = "bench_sit"
		if _rng.randf() < 0.45:
			npc["gesture_kind"] = "shake_head"
			npc["gesture_left"] = 2.2
	elif SHOP_NODES.has(node_id):
		npc["pause"] = _rng.randf_range(3.5, 6.5)
		npc["activity"] = "shopping"
		if _rng.randf() < 0.42:
			npc["gesture_kind"] = "shrug"
			npc["gesture_left"] = 2.0
	elif role in ["janitor", "mechanic", "zdzislaw"]:
		npc["pause"] = _rng.randf_range(2.8, 5.5)
		npc["activity"] = "resting"
		if role == "janitor" and _rng.randf() < 0.45:
			npc["gesture_kind"] = "helpless_arms"
			npc["gesture_left"] = 2.4
	else:
		npc["pause"] = _rng.randf_range(1.4, 3.2)
		npc["activity"] = "chatting"
		if _rng.randf() < 0.35:
			npc["gesture_kind"] = "wave_hands"
			npc["gesture_left"] = 1.8

	# Połowa sytuacji to sam gest bez dymka (humor sytuacyjny!), a część korzysta z HumorSystem / chatteru!
	if _rng.randf() < 0.30:
		var lbl: Label = npc["bubble_lbl"]
		var text := ""
		if GameState != null and GameState.has_method("pick_contextual_joke") and _rng.randf() < 0.55:
			var cat := &"kiosk" if node_id == 3 else (&"pewex" if node_id == 0 else (&"komunikacja" if node_id == 4 else &"zakupy"))
			text = GameState.pick_contextual_joke(cat, StringName(role))
		if text == "":
			var chatter_key := "janitor_snow" if (role == "janitor" and current_weather == WeatherSystem.Weather.SNOW) else role
			var lines: Array = ROLE_CHATTER.get(chatter_key, ROLE_CHATTER["retiree"])
			text = String(lines[_rng.randi() % lines.size()])
		lbl.text = text
		lbl.visible = true
		npc["bubble_left"] = 3.2


func _update_sprite_frame(npc: Dictionary, spr: Sprite2D) -> void:
	var base := 3 if bool(npc["facing_back"]) else 0
	var gkind: String = String(npc.get("gesture_kind", ""))
	if bool(npc["walking"]):
		var step := 1 + (int((_anim_t + float(npc["phase"])) * 7.0) % 2)
		spr.frame = base + step
		spr.offset = Vector2(0, -14)
	else:
		if gkind == "shrug" or gkind == "helpless_arms":
			# Bezradne wzruszenie ramion / rozłożenie rąk dozorcy (subtelny ruch góra-dół barków)
			var dy := -15.5 if int(_anim_t * 4.5) % 2 == 0 else -14.0
			spr.offset = Vector2(0, dy)
			spr.frame = base
		elif gkind == "check_watch":
			# Spoglądanie na zegarek na przystanku (lekkie wychylenie i zmiana spojrzenia)
			spr.offset = Vector2(0, -14)
			spr.frame = base + (1 if int(_anim_t * 2.5) % 2 == 0 else 0)
		elif gkind == "wave_hands":
			# Gestykulacja przy kłótni/rozmowie
			var dx := 1.0 if int(_anim_t * 7.0) % 2 == 0 else -1.0
			spr.offset = Vector2(dx, -14.5)
			spr.frame = base + 1
		elif gkind == "shake_head":
			# Kręcenie głową na ławce (zmiana kierunku spojrzenia)
			spr.offset = Vector2(0, -14)
			spr.flip_h = int(_anim_t * 3.0) % 2 == 0
			spr.frame = base
			return
		elif String(npc["role"]) == "janitor" and float(npc["pause"]) > 0.3:
			spr.offset = Vector2(0, -14)
			spr.frame = base + (1 if int(_anim_t * 3.0) % 2 == 0 else 0)
		else:
			spr.offset = Vector2(0, -14)
			spr.frame = base
	spr.flip_h = int(npc["facing_x"]) < 0


func draw_debug_on(canvas: CanvasItem) -> void:
	# 1. Obszary niedostępne (czerwone półprzezroczyste poligony kolizji budynków!)
	for z in BLOCKED_ZONES:
		var poly := PackedVector2Array(z["poly"])
		canvas.draw_colored_polygon(poly, Color(0.92, 0.20, 0.18, 0.22))
		var closed := PackedVector2Array(poly)
		closed.append(poly[0])
		canvas.draw_polyline(closed, Color(1.0, 0.35, 0.30, 0.85), 1.4)

	# 2. Graf ścieżek pieszych i przejść zebra
	for edge in NAV_EDGES:
		var a: Vector2 = NAV_NODES[int(edge[0])]
		var b: Vector2 = NAV_NODES[int(edge[1])]
		var is_cw := CROSSWALK_NODES.has(int(edge[0])) or CROSSWALK_NODES.has(int(edge[1]))
		var col := Color(1.0, 0.45, 0.9, 0.92) if is_cw else Color(0.35, 0.95, 0.85, 0.70)
		canvas.draw_line(a, b, col, 1.8)

	for id in NAV_NODES:
		var p: Vector2 = NAV_NODES[id]
		var col := Color(1.0, 0.35, 0.85) if CROSSWALK_NODES.has(int(id)) else Color(0.45, 1.0, 0.9)
		for zid in ZONE_NODES:
			if (ZONE_NODES[zid] as Array).has(int(id)):
				col = ZONE_COLORS.get(zid, col)
				break
		canvas.draw_circle(p, 3.5, col)
		PixelArt.draw_text_centered(canvas, p.x, p.y - 6, str(id), 6, col)

	# 3. Aktywne trasy, przypisane strefy i cele mieszkańców
	for npc in _npcs:
		if not (npc["node"] as Node2D).visible:
			continue
		var z_tag := "OBCHÓD" if bool(npc.get("inter_zone", false)) else String(npc.get("allowed_zone_id", ""))
		var z_col: Color = Color(1.0, 0.95, 0.3, 0.92) if bool(npc.get("inter_zone", false)) else ZONE_COLORS.get(z_tag, Color(1.0, 0.95, 0.3, 0.88))
		var path: PackedInt64Array = npc["path_ids"]
		var idx: int = int(npc["path_idx"])
		if idx < path.size():
			var pts := PackedVector2Array([npc["pos"]])
			for j in range(idx, path.size()):
				pts.append(NAV_NODES[int(path[j])])
			if pts.size() >= 2:
				canvas.draw_polyline(pts, z_col, 1.5)
		PixelArt.draw_text_centered(canvas, (npc["pos"] as Vector2).x, (npc["pos"] as Vector2).y - 32,
				"%s[%s]->%d" % [npc["role"], z_tag, int(npc["goal_node"])], 6, z_col)
