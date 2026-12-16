class_name AmbientNPCSystem
extends Node2D
## ETAP 2 / 10 (v1.0) – SYSTEM RUCHU PIESZYCH (9 spójnych stref, 5-punktowa kolizja stóp, wejścia do budynków!).
## • 14 twardych poligonów kolizji BLOCKED_ZONES (bryły budynków, pawilonów i garaży).
## • 51-węzłowa sieć rzeczywistych chodników AStar2D z 3 oznaczonymi przejściami zebra.
## • 9 spójnych podgrafów strefowych (courtyard_b14, courtyard_b16, commercial, market, garages_workshop,
##   park_playground, school_playground, clinic_admin, main_sidewalks_stops).
## • Każdy NPC posiada: spawn_zone_id, allowed_zone_ids, home_node, home_location, current_node,
##   target_node, role, daily_schedule, allowed_paths — nigdy samowolnie nie opuszcza swoich stref!
## • Obszar kolizji całej postaci (NPC_FOOT_HALF = 5×4 px, 5 punktów) zamiast 1 punktu centralnego.
## • Animacja wchodzenia i wychodzenia przez wyznaczone drzwi budynków (BUILDING_ENTRANCES).
## • 4-porowy harmonogram (Rano / Południe / Popołudnie / Wieczór) + humorystyczne gesty bez tekstu.

const NPC_FOOT_HALF := Vector2(4.0, 3.0)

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
	# Centrum Handlowe (Pewex -> PSS Społem -> Kiosk Ruchu)
	0: Vector2(180, 585),   # przed Pewexem
	1: Vector2(335, 642),   # między Pewexem a PSS Społem
	2: Vector2(495, 700),   # wejście PSS Społem
	3: Vector2(648, 754),   # przed Kioskiem Ruchu
	# Główne chodniki i przystanek
	4: Vector2(796, 804),   # przed wiatą Przystanku autobusowego
	5: Vector2(905, 842),   # słup ogłoszeniowy przy skrzyżowaniu
	# Zebra 1 (główna aleja na stronę Targowiska)
	6: Vector2(828, 868),   # środek Zebry 1
	7: Vector2(770, 916),   # chodnik po stronie Targowiska
	# Targowisko osiedlowe (lewy dolny sektor)
	8: Vector2(520, 880),   # stoiska Targowiska (wschód)
	9: Vector2(290, 808),   # główna alejka Targowiska
	10: Vector2(165, 920),  # stoiska dolne Targowiska
	11: Vector2(430, 1020), # południowe wyjście z Targowiska
	# Centralne Podwórko Bloku nr 14 (wejście wyłącznie otwartą bramą wschodnią!)
	12: Vector2(968, 558),  # ławka i klatka Bloku nr 14
	13: Vector2(1055, 518), # trzepak i ławka północna
	14: Vector2(1152, 566), # otwarta brama wschodnia podwórka
	15: Vector2(728, 758),  # chodnik między Kioskiem Ruchu a wiatą Przystanku
	16: Vector2(1248, 636), # chodnik zewnętrzny po wschodniej stronie Bloku nr 14
	# Zebra 2 + Garaże osiedlowe + Blok 16 + Warsztat
	17: Vector2(1090, 915), # chodnik przed Garażami osiedlowymi
	18: Vector2(1012, 882), # środek Zebry 2
	19: Vector2(1275, 965), # alejka między Garażami a Blokiem nr 16
	20: Vector2(1468, 972), # plac przed Blokiem mieszkalnym nr 16
	21: Vector2(1656, 868), # wejście do Warsztatu naprawczego
	# Park i boisko wschodnie
	22: Vector2(1760, 725), # Park osiedlowy i ławki (wschód)
	23: Vector2(1895, 675), # Boisko rekreacyjne (wschód)
	24: Vector2(1545, 660), # chodnik wzdłuż parku
	25: Vector2(1445, 622), # środek Zebry 3
	# Strefa Przychodni, Administracji i Kotłowni
	26: Vector2(1386, 394), # wejście do Przychodni rejonowej
	27: Vector2(1532, 394), # wejście Administracji osiedla
	28: Vector2(1770, 294), # przed Kotłownią
	29: Vector2(1284, 354), # chodnik północny za Blokiem nr 14
	# Strefa Szkoły podstawowej, Boiska i Placu zabaw
	30: Vector2(616, 344),  # alejka między Blokiem nr 14 a Boiskiem szkolnym
	31: Vector2(530, 345),  # Boisko szkolne
	32: Vector2(442, 268),  # wejście do Szkoły podstawowej
	33: Vector2(335, 422),  # Piekarnia / sklep lokalny nad Pewexem
	34: Vector2(185, 315),  # Plac zabaw przy Bloku nr 18
	35: Vector2(560, 492),  # alejka za PSS Społem
	# Punkty narożne zapewniające 100% omijanie brył budynków
	36: Vector2(1148, 742), # narożnik chodnika południowo-wschodniego Bloku nr 14
	37: Vector2(1382, 578), # chodnik przed Zebrą 3
	38: Vector2(1018, 214), # alejka za północnym skrzydłem Bloku nr 14
	39: Vector2(128, 558),  # zachodni skraj chodnika obok Pewexu
	40: Vector2(126, 452),  # północno-zachodni chodnik przy Pewexie (pełny margines stóp!)
	41: Vector2(1552, 290), # chodnik północny za Administracją
	42: Vector2(1692, 1038),# południowy chodnik za Warsztatem
	43: Vector2(1742, 922), # wschodni chodnik przy Warsztacie
	44: Vector2(1268, 286), # północno-wschodni narożnik chodnika za Blokiem nr 14
	45: Vector2(1312, 240), # północny chodnik przy Przychodni
	# Nowe węzły v1.0 dla rozdzielenia strefy Bloku nr 16 i Garaży/Warsztatu (100% poza asfaltem!)
	46: Vector2(1380, 955), # zachodni plac Bloku nr 16
	47: Vector2(1445, 934), # wejście do klatki Bloku nr 16
	48: Vector2(1182, 940), # środek boksów Garaży osiedlowych
	49: Vector2(1420, 1012),# alejka gospodarcza Garaże -> Warsztat
	50: Vector2(1560, 1042),# alejka południowa pod Warsztatem
}

const CROSSWALK_NODES := [6, 18, 25]
const BENCH_NODES := [12, 13, 22, 4, 46]
const SHOP_NODES := [0, 1, 2, 3, 33, 8]

## Wyznaczone drzwi wejściowe budynków (Sekcja 3.3: animacja wejścia i wyjścia bez przechodzenia przez mur!).
const BUILDING_ENTRANCES := {
	12: "Klatka Bloku nr 14",
	47: "Klatka Bloku nr 16",
	2:  "Sklep PSS Społem",
	21: "Warsztat naprawczy",
	26: "Przychodnia rejonowa",
	27: "Administracja osiedla",
	32: "Szkoła podstawowa",
}

## 9 wyraźnych, w 100% spójnych podgrafów strefowych (Sekcje 3.1 i 11.1 v1.0!).
const ZONE_NODES := {
	"courtyard_b14":        [12, 13, 14],
	"courtyard_b16":        [46, 47, 20],
	"commercial":           [39, 0, 1, 2, 3],
	"market":               [7, 8, 9, 10, 11],
	"garages_workshop":     [17, 48, 19, 49, 50, 42, 43, 21],
	"park_playground":      [22, 23, 24],
	"school_playground":    [30, 31, 32, 33, 34, 35, 40],
	"clinic_admin":         [26, 27, 28, 29, 41, 44, 45],
	"main_sidewalks_stops": [15, 4, 5, 36, 16, 37],
}

const ZONE_LABELS := {
	"courtyard_b14":        "Podwórko Bloku 14",
	"courtyard_b16":        "Podwórko Bloku 16",
	"commercial":           "Centrum Handlowe",
	"market":               "Targowisko",
	"garages_workshop":     "Garaże i Warsztat",
	"park_playground":      "Park i Boisko",
	"school_playground":    "Szkoła i Plac Zabaw",
	"clinic_admin":         "Przychodnia i Admin.",
	"main_sidewalks_stops": "Chodniki i Przystanek",
}

const ZONE_COLORS := {
	"courtyard_b14":        Color(0.38, 0.94, 0.52, 0.88),
	"courtyard_b16":        Color(0.55, 0.86, 0.38, 0.88),
	"commercial":           Color(0.96, 0.78, 0.28, 0.88),
	"market":               Color(0.96, 0.50, 0.30, 0.88),
	"garages_workshop":     Color(0.42, 0.74, 0.98, 0.88),
	"park_playground":      Color(0.28, 0.85, 0.68, 0.88),
	"school_playground":    Color(0.84, 0.55, 0.98, 0.88),
	"clinic_admin":         Color(0.55, 0.95, 0.92, 0.88),
	"main_sidewalks_stops": Color(0.95, 0.88, 0.52, 0.88),
}

## Każda krawędź omija 14 poligonów BLOCKED_ZONES z 5-punktową obwiednią stóp i nie wchodzi na jezdnię poza zebrami!
const NAV_EDGES := [
	# Centrum Handlowe i Główne chodniki / Przystanek
	[39, 0], [0, 1], [1, 2], [2, 3], [3, 15], [15, 4], [4, 5],
	# Zebra 1 <-> Targowisko
	[4, 6], [5, 6], [6, 7], [7, 8], [8, 9], [9, 10], [10, 11], [11, 7],
	# Centralne Podwórko Bloku 14 <-> brama wschodnia <-> główne chodniki
	[12, 13], [13, 14], [14, 12], [14, 16], [16, 36], [36, 5],
	# Zebra 2 <-> Garaże i Warsztat (17-48-19-49-50-42-43-21) + osobne Podwórko Bloku 16 (46-47-20)
	[5, 18], [18, 17], [17, 48], [48, 19],
	[19, 46], [46, 47], [47, 20], [46, 20], [20, 42],
	[19, 49], [49, 50], [50, 42], [42, 43], [43, 21],
	# Park i boisko wschodnie + Zebra 3
	[21, 22], [22, 23], [22, 24],
	[16, 37], [37, 25], [25, 24],
	# Przychodnia, Administracja i Kotłownia
	[37, 26], [26, 29], [29, 44], [44, 45], [45, 41], [41, 27], [41, 28],
	# Północne obejście Bloku 14 <-> Szkoła, Boisko, Piekarnia i Pewex
	[44, 38], [38, 30], [30, 31], [31, 32], [31, 33], [32, 34], [33, 34],
	[33, 40], [40, 39], [33, 35], [35, 30],
]

const ROLE_CHATTER := {
	"retiree": ["Idzie zima...", "Kaloryfery chłodne", "Pół dnia w kolejce", "Dzień dobry!"],
	"halinka": ["Widział ktoś Wigry?", "U nas w czternastce spokój", "Dziękuję Komitetowi!"],
	"b16_resident": ["U nas w szesnastce też kolejki", "Znowu zebranie?", "Kiedy włączą ogrzewanie?"],
	"worker": ["Czekam na Jelcza 127", "Po drugiej zmianie...", "Oby nie padało"],
	"janitor": ["Porządek na podwórku!", "Zamiatam liście", "Kontrola się zbliża"],
	"janitor_snow": ["Ale nasypało!", "Odśnieżam przejście", "Ślisko przed szkołą!"],
	"kid": ["Gramy na boisku!", "Kto ma kapsle?", "Po lekcjach na trzepak!"],
	"shopkeeper": ["Towar jest, ale nie do sprzedaży...", "Dostawa do Społem!", "Chleb świeży!"],
	"elder_kiosk": ["Jest dzisiejsza? — Jest, wczorajsza.", "Słyszała pani?", "W Pewexie rzucili kawę!"],
	"mechanic": ["Maluch znowu nie pali", "Klucz płaski 13...", "Zajrzyj do warsztatu"],
	"zdzislaw": ["Mam uszczelkę w boksie", "Nie zastawiać garażu!", "Porządek musi być"],
	"park_walker": ["Piękna złota jesień 84", "Spokój w parku", "Na ławce najlepiej"],
	"postman": ["Polecony do Bloku 14!", "Pismo ze spółdzielni", "Poczta przyszła!"],
	"bus_driver": ["Linia 127 — odjazd!", "Proszę się odsunąć", "Następny przystanek!"],
	"inspector": ["Sprawdzę kotłownię", "Gdzie protokół windy?", "Zima idzie..."],
	"cinkciarz": ["Bony Pekao, dolary?", "Tylko cicho, proszę...", "Kawa z Pewexu czeka"],
	"milicjant": ["Spokój na osiedlu", "Proszę nie tarasować", "Obchód dzielnicy"],
}

## Harmonogramy 4 pór dnia: 0=RANO, 1=POŁUDNIE, 2=POPOŁUDNIE, 3=WIECZÓR (w nawiasach docelowe węzły lub "HOME_INDOOR"!).
const RESIDENT_ROSTER := [
	# Strefa 1: Centralne podwórko Bloku 14
	{"id": "stefan",       "role": "retiree",      "sprite": "npc_stefan",       "speed": 20.0, "home": 12, "home_loc": "Blok mieszkalny nr 14",
	 "spawn_zone": "courtyard_b14", "allowed_zones": ["courtyard_b14"], "inter_zone": false,
	 "schedule": {0: [12, 13], 1: [13, 14], 2: [12, 13], 3: ["INDOOR"]}},
	{"id": "halinka",      "role": "halinka",      "sprite": "npc_halinka",      "speed": 24.0, "home": 12, "home_loc": "Blok mieszkalny nr 14",
	 "spawn_zone": "courtyard_b14", "allowed_zones": ["courtyard_b14"], "inter_zone": false,
	 "schedule": {0: [13, 14], 1: [12, 13], 2: [12, 14], 3: [12, "INDOOR"]}},
	{"id": "kazimierz",    "role": "janitor",      "sprite": "npc_kazimierz",    "speed": 22.0, "home": 12, "home_loc": "Blok mieszkalny nr 14",
	 "spawn_zone": "courtyard_b14", "allowed_zones": ["courtyard_b14", "main_sidewalks_stops"], "inter_zone": false,
	 "schedule": {0: [13, 14, 16], 1: [14, 16, 36, 5], 2: [12, 13, 14], 3: ["INDOOR"]}},
	{"id": "kid_1",        "role": "kid",          "sprite": "npc_kid_a",        "speed": 34.0, "home": 12, "home_loc": "Blok mieszkalny nr 14",
	 "spawn_zone": "courtyard_b14", "allowed_zones": ["courtyard_b14"], "inter_zone": false,
	 "schedule": {0: ["INDOOR"], 1: [12, 13], 2: [13, 14, 12], 3: ["INDOOR"]}},

	# Strefa 2: Podwórko i klatki Bloku 16
	{"id": "b16_neighbor", "role": "b16_resident", "sprite": "npc_woman_bag",    "speed": 23.0, "home": 47, "home_loc": "Blok mieszkalny nr 16",
	 "spawn_zone": "courtyard_b16", "allowed_zones": ["courtyard_b16"], "inter_zone": false,
	 "schedule": {0: [46, 20], 1: [47, 20], 2: [46, 47], 3: ["INDOOR"]}},

	# Strefa 3: Centrum handlowe
	{"id": "shop_1",       "role": "shopkeeper",   "sprite": "npc_shopkeeper",   "speed": 23.0, "home": 2,  "home_loc": "Sklep PSS Społem",
	 "spawn_zone": "commercial", "allowed_zones": ["commercial"], "inter_zone": false,
	 "schedule": {0: [2, 1], 1: [0, 1, 2, 3], 2: [2, 3], 3: ["INDOOR"]}},
	{"id": "kiosk_elder",  "role": "elder_kiosk",  "sprite": "npc_babcia_kiosk", "speed": 19.0, "home": 2,  "home_loc": "Centrum Handlowe",
	 "spawn_zone": "commercial", "allowed_zones": ["commercial"], "inter_zone": false,
	 "schedule": {0: [1, 2, 3], 1: [3, 2, 0], 2: [3, 1], 3: ["INDOOR"]}},

	# Strefa 4: Targowisko
	{"id": "cinkciarz_1",  "role": "cinkciarz",    "sprite": "npc_cinkciarz",    "speed": 24.0, "home": 8,  "home_loc": "Targowisko osiedlowe",
	 "spawn_zone": "market", "allowed_zones": ["market"], "inter_zone": false,
	 "schedule": {0: [8, 9], 1: [7, 8, 9, 10], 2: [9, 10, 11], 3: [8, 11]}},

	# Strefa 5: Garaże i warsztaty
	{"id": "mietek",       "role": "mechanic",     "sprite": "npc_mechanic",     "speed": 24.0, "home": 21, "home_loc": "Warsztat naprawczy",
	 "spawn_zone": "garages_workshop", "allowed_zones": ["garages_workshop"], "inter_zone": false,
	 "schedule": {0: [21, 43], 1: [21, 42, 50], 2: [49, 19, 48, 17], 3: [21, "INDOOR"]}},
	{"id": "zdzislaw",     "role": "zdzislaw",     "sprite": "npc_zdzislaw",     "speed": 23.0, "home": 17, "home_loc": "Garaże osiedlowe",
	 "spawn_zone": "garages_workshop", "allowed_zones": ["garages_workshop"], "inter_zone": false,
	 "schedule": {0: [17, 48], 1: [48, 19], 2: [17, 48, 19, 49], 3: [17]}},

	# Strefa 6: Park i boisko (wschód)
	{"id": "park_elder",   "role": "park_walker",  "sprite": "npc_retiree",      "speed": 20.0, "home": 22, "home_loc": "Park osiedlowy",
	 "spawn_zone": "park_playground", "allowed_zones": ["park_playground"], "inter_zone": false,
	 "schedule": {0: [22, 24], 1: [22, 23], 2: [24, 22], 3: [22]}},

	# Strefa 7: Szkoła, boisko i plac zabaw (zachód)
	{"id": "kid_2",        "role": "kid",          "sprite": "npc_kid_b",        "speed": 32.0, "home": 32, "home_loc": "Szkoła podstawowa",
	 "spawn_zone": "school_playground", "allowed_zones": ["school_playground"], "inter_zone": false,
	 "schedule": {0: [32, 31], 1: [31, 34, 33], 2: [34, 31, 30], 3: ["INDOOR"]}},

	# Strefa 8: Główne chodniki i przystanek
	{"id": "worker_1",     "role": "worker",       "sprite": "npc_worker",       "speed": 29.0, "home": 4,  "home_loc": "Przystanek autobusowy",
	 "spawn_zone": "main_sidewalks_stops", "allowed_zones": ["main_sidewalks_stops"], "inter_zone": false,
	 "schedule": {0: [4, 15], 1: [4, 5], 2: [4, 5, 36, 16], 3: [4, 5]}},
	{"id": "driver_1",     "role": "bus_driver",   "sprite": "npc_bus_driver",   "speed": 25.0, "home": 4,  "home_loc": "Przystanek autobusowy",
	 "spawn_zone": "main_sidewalks_stops", "allowed_zones": ["main_sidewalks_stops"], "inter_zone": false,
	 "schedule": {0: [4, 15], 1: [4, 5], 2: [4, 15], 3: [4]}},

	# Jawne wyjątki międzystrefowe (Sekcja 11.5: trasy służbowe między strefami!)
	{"id": "marek_post",   "role": "postman",      "sprite": "npc_postman",      "speed": 31.0, "home": 27, "home_loc": "Administracja osiedla",
	 "spawn_zone": "clinic_admin", "allowed_zones": ["clinic_admin", "courtyard_b14", "courtyard_b16", "commercial", "main_sidewalks_stops", "school_playground"], "inter_zone": true,
	 "schedule": {0: [27, 26, 29, 15], 1: [2, 3, 12, 47, 32], 2: [27, 26, 33], 3: ["INDOOR"]}},
	{"id": "krawczyk",     "role": "inspector",    "sprite": "npc_inspector",    "speed": 22.0, "home": 27, "home_loc": "Administracja osiedla",
	 "spawn_zone": "clinic_admin", "allowed_zones": ["clinic_admin", "main_sidewalks_stops", "courtyard_b14", "courtyard_b16"], "inter_zone": true,
	 "schedule": {0: [27, 28], 1: [26, 28, 16, 47], 2: [27, 12, 26], 3: ["INDOOR"]}},
	{"id": "milicjant_1",  "role": "milicjant",    "sprite": "npc_milicjant",    "speed": 25.0, "home": 5,  "home_loc": "Posterunek / Obchód",
	 "spawn_zone": "main_sidewalks_stops", "allowed_zones": ["main_sidewalks_stops", "commercial", "garages_workshop", "clinic_admin"], "inter_zone": true,
	 "schedule": {0: [5, 3, 1], 1: [5, 17, 16, 26], 2: [5, 4, 2, 17], 3: [5, 4, 3]}},
]

var astar := AStar2D.new()
var _zone_astars: Dictionary = {} # zone_id: String -> AStar2D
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
		_zone_astars[z_id] = _build_subgraph_for_zones([z_id])


func _build_subgraph_for_zones(zone_ids: Array) -> AStar2D:
	var allowed_set: Dictionary = {}
	for z in zone_ids:
		for nid in (ZONE_NODES.get(String(z), []) as Array):
			allowed_set[int(nid)] = true
	var sub := AStar2D.new()
	for nid in allowed_set:
		if NAV_NODES.has(int(nid)):
			sub.add_point(int(nid), NAV_NODES[int(nid)])
	for edge in NAV_EDGES:
		var a := int(edge[0])
		var b := int(edge[1])
		if allowed_set.has(a) and allowed_set.has(b):
			sub.connect_points(a, b, true)
	return sub


static func is_point_in_blocked_zone(pt: Vector2) -> bool:
	for z in BLOCKED_ZONES:
		var poly := PackedVector2Array(z["poly"])
		if Geometry2D.is_point_in_polygon(pt, poly):
			return true
	return false


## 3.2 – Kontrola pełnego obszaru kolizji postaci (5 punktów obwiedni stóp NPC_FOOT_HALF zamiast 1 punktu!).
static func is_footprint_walkable(pt: Vector2) -> bool:
	if pt.x < 16.0 or pt.x > 2032.0 or pt.y < 16.0 or pt.y > 1122.0:
		return false
	for off in [
		Vector2.ZERO,
		Vector2(-NPC_FOOT_HALF.x, -NPC_FOOT_HALF.y),
		Vector2(NPC_FOOT_HALF.x, -NPC_FOOT_HALF.y),
		Vector2(-NPC_FOOT_HALF.x, NPC_FOOT_HALF.y),
		Vector2(NPC_FOOT_HALF.x, NPC_FOOT_HALF.y),
	]:
		if is_point_in_blocked_zone(pt + (off as Vector2)):
			return false
	return true


static func is_point_walkable(pt: Vector2) -> bool:
	return is_footprint_walkable(pt)


static func is_node_in_zone(node_id: int, zone_id: String) -> bool:
	var z_nodes: Array = ZONE_NODES.get(zone_id, [])
	return z_nodes.has(node_id)


func is_node_allowed_for_npc(npc: Dictionary, node_id: int) -> bool:
	if bool(npc.get("inter_zone", false)):
		return NAV_NODES.has(node_id)
	for zid in (npc.get("allowed_zone_ids", []) as Array):
		if is_node_in_zone(node_id, String(zid)):
			return true
	return false


## Twardy audyt sieci pieszych: sprawdza KAŻDY węzeł i KAŻDĄ krawędź z 5-punktową obwiednią stóp
## przeciwko 14 poligonom budynków BLOCKED_ZONES ORAZ masce jezdni (poza 3 zebrami)!
func verify_pedestrian_network(road_mask: Image = null) -> Dictionary:
	var checked_samples := 0
	var blocked_hits := 0
	var jaywalk_hits := 0
	var issues: Array[String] = []

	for id in NAV_NODES:
		var p: Vector2 = NAV_NODES[id]
		checked_samples += 1
		if not is_footprint_walkable(p):
			blocked_hits += 1
			issues.append("NODE %d @(%.0f,%.0f) kolizja stóp" % [int(id), p.x, p.y])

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
			if not is_footprint_walkable(pt):
				blocked_hits += 1
				if issues.size() < 16:
					issues.append("EDGE %d-%d @(%.0f,%.0f) kolizja z budynkiem" % [id_a, id_b, pt.x, pt.y])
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


## Audyt Etapu 2 / 11 (v1.0): weryfikuje spójność wszystkich 9 podgrafów strefowych oraz 100% przestrzeganie allowed_zone_ids!
func verify_zone_confinement() -> Dictionary:
	var violations := 0
	var disconnected_zones := 0
	var inter_zone_count := 0
	var confined_count := 0
	var issues: Array[String] = []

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

	for npc in _npcs:
		var is_iz := bool(npc.get("inter_zone", false))
		if is_iz:
			inter_zone_count += 1
			continue
		confined_count += 1
		var nid_str := String(npc["id"])
		if not is_node_allowed_for_npc(npc, int(npc["home_node"])):
			violations += 1
			issues.append("NPC %s: home=%d poza strefą" % [nid_str, int(npc["home_node"])])
		if not is_node_allowed_for_npc(npc, int(npc["current_node"])):
			violations += 1
			issues.append("NPC %s: current=%d poza strefą" % [nid_str, int(npc["current_node"])])
		for pid in (npc["path_ids"] as PackedInt64Array):
			if not is_node_allowed_for_npc(npc, int(pid)):
				violations += 1
				issues.append("NPC %s: krok trasy %d poza strefą" % [nid_str, int(pid)])
		var nav_graph: AStar2D = npc["allowed_astar"]
		for _t in range(10):
			var g := _pick_scheduled_goal(npc)
			if not is_node_allowed_for_npc(npc, g):
				violations += 1
				issues.append("NPC %s: wylosowany cel %d poza strefą" % [nid_str, g])
			elif nav_graph != null and g != int(npc["current_node"]):
				var test_path := nav_graph.get_id_path(int(npc["current_node"]), g)
				for tp in test_path:
					if not is_node_allowed_for_npc(npc, int(tp)):
						violations += 1
						issues.append("NPC %s: ścieżka testowa %d poza strefą" % [nid_str, int(tp)])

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
		var spawn_z := String(spec["spawn_zone"])
		var allowed_zs: Array = (spec["allowed_zones"] as Array).duplicate()
		var is_iz := bool(spec["inter_zone"])
		var home_n := int(spec["home"])
		var start_node := home_n
		if not is_iz and not is_node_in_zone(start_node, spawn_z):
			start_node = int((ZONE_NODES[spawn_z] as Array)[0])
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

		# Mały papierowy dokument do humorystycznego gestu machania dokumentem (Sekcja 11.2 / 15!)
		var doc_prop := ColorRect.new()
		doc_prop.name = "DocProp"
		doc_prop.size = Vector2(6, 8)
		doc_prop.position = Vector2(6, -19)
		doc_prop.color = Color("ece6d3")
		doc_prop.visible = false
		holder.add_child(doc_prop)

		var bubble_lbl := Label.new()
		bubble_lbl.name = "Bubble"
		bubble_lbl.visible = false
		bubble_lbl.position = Vector2(-56, -42)
		bubble_lbl.custom_minimum_size = Vector2(112, 12)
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

		var npc_astar := astar if is_iz else _build_subgraph_for_zones(allowed_zs)
		var allowed_path_nodes: Array[int] = []
		for zid in allowed_zs:
			for nid in (ZONE_NODES.get(String(zid), []) as Array):
				if not allowed_path_nodes.has(int(nid)):
					allowed_path_nodes.append(int(nid))

		var npc := {
			"id": spec["id"],
			"role": spec["role"],
			"home": home_n,
			"home_node": home_n,
			"home_location": String(spec["home_loc"]),
			"spawn_zone_id": spawn_z,
			"allowed_zone_id": spawn_z,
			"allowed_zone_ids": allowed_zs,
			"allowed_paths": allowed_path_nodes,
			"allowed_astar": npc_astar,
			"inter_zone": is_iz,
			"daily_schedule": (spec["schedule"] as Dictionary).duplicate(true),
			"speed": float(spec["speed"]),
			"pos": start_pos,
			"current_node": start_node,
			"goal_node": start_node,
			"target_node": start_node,
			"path_ids": PackedInt64Array(),
			"path_idx": 0,
			"pause": 0.0 if i < 12 else _rng.randf_range(0.5, 2.0),
			"activity": "walking",
			"indoor_state": "outside", # outside, entering, inside, exiting
			"door_anim_t": 0.0,
			"wants_indoor": false,
			"gesture_kind": "", # shrug, check_watch, wave_hands, helpless_arms, shake_head, eye_roll, wave_document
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
			"doc_prop": doc_prop,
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
	var period_changed := (current_period != period)
	current_period = period
	current_weather = weather
	_refresh_weather_visuals()
	if period_changed:
		_apply_period_schedule_transitions()


## Wyzwala naturalne przejście harmonogramu przy zmianie pory dnia (wejście/wyjście drzwiami budynków!).
func _apply_period_schedule_transitions() -> void:
	for npc in _npcs:
		var sched: Dictionary = npc["daily_schedule"]
		var slots: Array = sched.get(current_period, [])
		var wants_in := (slots.size() == 1 and str(slots[0]) == "INDOOR") or (
			current_weather == WeatherSystem.Weather.HEAVY_RAIN and String(npc["role"]) == "kid"
		)
		npc["wants_indoor"] = wants_in
		if not wants_in and String(npc["indoor_state"]) == "inside":
			# Wyjście z drzwi budynku rano/po deszczu!
			npc["indoor_state"] = "exiting"
			npc["door_anim_t"] = 0.0
			var home_n := int(npc["home_node"])
			npc["current_node"] = home_n
			npc["pos"] = NAV_NODES[home_n]
			(npc["node"] as Node2D).position = (NAV_NODES[home_n] as Vector2).round()
			(npc["node"] as Node2D).visible = true
		elif wants_in and String(npc["indoor_state"]) == "outside":
			# Wyślij mieszkańca do drzwi wejściowych swojego budynku (zero nagłego znikania na ulicy!)
			_send_npc_to_building_entrance(npc)


func _send_npc_to_building_entrance(npc: Dictionary) -> void:
	var home_n := int(npc["home_node"])
	var cur := int(npc["current_node"])
	if cur == home_n:
		_begin_entering_building(npc)
		return
	var nav_graph: AStar2D = npc["allowed_astar"]
	var path := nav_graph.get_id_path(cur, home_n)
	if path.size() >= 2:
		npc["goal_node"] = home_n
		npc["target_node"] = home_n
		npc["path_ids"] = path
		npc["path_idx"] = 1
		npc["pause"] = 0.0
		npc["activity"] = "returning_home"
	else:
		_begin_entering_building(npc)


func _begin_entering_building(npc: Dictionary) -> void:
	npc["indoor_state"] = "entering"
	npc["door_anim_t"] = 0.0
	npc["walking"] = false
	npc["facing_back"] = true
	npc["path_ids"] = PackedInt64Array()
	npc["activity"] = "entering_building"


func _refresh_weather_visuals() -> void:
	var rainy := current_weather in [WeatherSystem.Weather.LIGHT_RAIN, WeatherSystem.Weather.HEAVY_RAIN]
	var snowy := current_weather == WeatherSystem.Weather.SNOW
	for npc in _npcs:
		var umb: Sprite2D = npc["umbrella"]
		var spr: Sprite2D = npc["sprite"]
		var role: String = npc["role"]
		umb.visible = rainy and role not in ["kid", "janitor", "mechanic", "milicjant"]
		spr.modulate = Color(0.92, 0.95, 1.0, 1.0) if snowy else Color.WHITE


func _pick_scheduled_goal(npc: Dictionary) -> int:
	var cur: int = int(npc["current_node"])
	var home_n: int = int(npc["home_node"])
	var sched: Dictionary = npc["daily_schedule"]
	var raw_slots: Array = sched.get(current_period, [])
	var candidates: Array[int] = []
	for s in raw_slots:
		if s is int:
			candidates.append(int(s))
	if candidates.is_empty():
		for nid in (npc["allowed_paths"] as Array):
			candidates.append(int(nid))

	var is_iz := bool(npc.get("inter_zone", false))
	var filtered: Array[int] = []
	for n in candidates:
		if n != cur and NAV_NODES.has(n) and (is_iz or is_node_allowed_for_npc(npc, n)):
			filtered.append(n)
	if filtered.is_empty():
		for nid in (npc["allowed_paths"] as Array):
			var n := int(nid)
			if n != cur and NAV_NODES.has(n) and (is_iz or is_node_allowed_for_npc(npc, n)):
				filtered.append(n)
	if filtered.is_empty():
		return home_n if is_node_allowed_for_npc(npc, home_n) else cur
	return filtered[_rng.randi() % filtered.size()]


func _assign_next_goal(npc: Dictionary) -> void:
	if bool(npc.get("wants_indoor", false)):
		_send_npc_to_building_entrance(npc)
		return
	var start_id := int(npc["current_node"])
	var goal_id := _pick_scheduled_goal(npc)
	if goal_id == start_id:
		npc["path_ids"] = PackedInt64Array()
		npc["path_idx"] = 0
		npc["target_node"] = start_id
		npc["activity"] = "resting"
		npc["pause"] = _rng.randf_range(2.5, 4.5)
		return
	var nav_graph: AStar2D = npc["allowed_astar"]
	var path := nav_graph.get_id_path(start_id, goal_id)
	if path.size() < 2:
		# Brak legalnej ścieżki w strefie -> pozostań w miejscu i wybierz inne zajęcie!
		npc["path_ids"] = PackedInt64Array()
		npc["path_idx"] = 0
		npc["target_node"] = start_id
		npc["activity"] = "resting"
		npc["pause"] = _rng.randf_range(2.5, 4.5)
		return
	npc["goal_node"] = goal_id
	npc["target_node"] = goal_id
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
		var doc_prop: ColorRect = npc["doc_prop"]

		# 3.3 – Obsługa animacji wejścia i wyjścia przez drzwi budynku!
		var istate := String(npc["indoor_state"])
		if istate == "inside":
			holder.visible = false
			continue
		elif istate == "entering":
			npc["door_anim_t"] = float(npc["door_anim_t"]) + delta
			var p := clampf(float(npc["door_anim_t"]) / 0.65, 0.0, 1.0)
			holder.visible = true
			spr.modulate.a = 1.0 - p
			spr.scale = Vector2.ONE * lerpf(0.86, 0.56, p)
			spr.frame = 3 # plecami do kamery (wchodzi w drzwi!)
			if p >= 1.0:
				npc["indoor_state"] = "inside"
				holder.visible = false
				spr.modulate.a = 1.0
				spr.scale = Vector2(0.86, 0.86)
			continue
		elif istate == "exiting":
			npc["door_anim_t"] = float(npc["door_anim_t"]) + delta
			var p := clampf(float(npc["door_anim_t"]) / 0.55, 0.0, 1.0)
			holder.visible = true
			spr.modulate.a = p
			spr.scale = Vector2.ONE * lerpf(0.56, 0.86, p)
			spr.frame = 0
			if p >= 1.0:
				npc["indoor_state"] = "outside"
				spr.modulate.a = 1.0
				spr.scale = Vector2(0.86, 0.86)
				_assign_next_goal(npc)
			continue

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

		holder.visible = true

		if float(npc["bubble_left"]) > 0.0:
			npc["bubble_left"] = maxf(0.0, float(npc["bubble_left"]) - delta)
			bubble_lbl.visible = float(npc["bubble_left"]) > 0.0
		else:
			bubble_lbl.visible = false

		if float(npc["gesture_left"]) > 0.0:
			npc["gesture_left"] = maxf(0.0, float(npc["gesture_left"]) - delta)
			if float(npc["gesture_left"]) <= 0.0:
				npc["gesture_kind"] = ""
		doc_prop.visible = (String(npc["gesture_kind"]) == "wave_document")

		if float(npc["pause"]) > 0.0:
			npc["pause"] = float(npc["pause"]) - delta
			npc["walking"] = false
			_update_sprite_frame(npc, spr, doc_prop)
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
				_update_sprite_frame(npc, spr, doc_prop)
				continue

		var diff := target_pos - pos
		if diff.length() <= 3.0:
			npc["pos"] = target_pos
			holder.position = target_pos.round()
			npc["current_node"] = next_node_id
			npc["path_idx"] = idx + 1
			if int(npc["path_idx"]) >= path.size():
				if bool(npc.get("wants_indoor", false)) and next_node_id == int(npc["home_node"]):
					_begin_entering_building(npc)
				else:
					_on_reached_goal(npc, next_node_id)
					_assign_next_goal(npc)
		else:
			var dir := diff.normalized()
			var sep := _compute_separation(npc)
			var step := float(npc["speed"]) * weather_mult * delta
			var candidate := pos + (dir + sep * 0.32).normalized() * step
			if not is_footprint_walkable(candidate):
				candidate = pos + dir * step
			if is_footprint_walkable(candidate):
				npc["pos"] = candidate
				holder.position = candidate.round()
			if absf(dir.x) > 0.12:
				npc["facing_x"] = 1 if dir.x > 0.0 else -1
			npc["facing_back"] = dir.y < -0.22
			npc["walking"] = true
			npc["activity"] = "walking"
			_update_sprite_frame(npc, spr, doc_prop)


func _compute_separation(me: Dictionary) -> Vector2:
	var push := Vector2.ZERO
	var my_pos: Vector2 = me["pos"]
	for other in _npcs:
		if other == me or bool(other["boarded_bus"]) or String(other["indoor_state"]) != "outside":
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
	elif role in ["inspector", "postman"]:
		npc["pause"] = _rng.randf_range(2.8, 5.0)
		npc["activity"] = "inspecting"
		npc["gesture_kind"] = "wave_document"
		npc["gesture_left"] = 2.5
	elif BENCH_NODES.has(node_id) and role in ["retiree", "halinka", "elder_kiosk", "park_walker"]:
		npc["pause"] = _rng.randf_range(4.2, 7.5)
		npc["activity"] = "bench_sit"
		if _rng.randf() < 0.50:
			npc["gesture_kind"] = "shake_head" if _rng.randf() < 0.5 else "eye_roll"
			npc["gesture_left"] = 2.2
	elif SHOP_NODES.has(node_id):
		npc["pause"] = _rng.randf_range(3.5, 6.5)
		npc["activity"] = "shopping"
		if _rng.randf() < 0.50:
			npc["gesture_kind"] = "shrug"
			npc["gesture_left"] = 2.0
	elif role in ["janitor", "mechanic", "zdzislaw"]:
		npc["pause"] = _rng.randf_range(2.8, 5.5)
		npc["activity"] = "resting"
		if _rng.randf() < 0.50:
			npc["gesture_kind"] = "helpless_arms"
			npc["gesture_left"] = 2.4
	else:
		npc["pause"] = _rng.randf_range(1.4, 3.2)
		npc["activity"] = "chatting"
		if _rng.randf() < 0.45:
			npc["gesture_kind"] = "wave_hands"
			npc["gesture_left"] = 1.8

	# Połowa sytuacji to czysty humor wizualny bez tekstu (gesty PRL!), a ~30% korzysta z HumorSystem!
	if _rng.randf() < 0.30:
		var lbl: Label = npc["bubble_lbl"]
		var text := ""
		if GameState != null and GameState.has_method("pick_contextual_joke") and _rng.randf() < 0.60:
			var cat := &"kiosk" if node_id == 3 else (&"pewex" if node_id == 0 else (&"komunikacja" if node_id == 4 else &"zakupy"))
			text = GameState.pick_contextual_joke(cat, StringName(role))
		if text == "":
			var chatter_key := "janitor_snow" if (role == "janitor" and current_weather == WeatherSystem.Weather.SNOW) else role
			var lines: Array = ROLE_CHATTER.get(chatter_key, ROLE_CHATTER["retiree"])
			text = String(lines[_rng.randi() % lines.size()])
		lbl.text = text
		lbl.visible = true
		npc["bubble_left"] = 3.2


func _update_sprite_frame(npc: Dictionary, spr: Sprite2D, doc_prop: ColorRect) -> void:
	var base := 3 if bool(npc["facing_back"]) else 0
	var gkind: String = String(npc.get("gesture_kind", ""))
	if bool(npc["walking"]):
		var step := 1 + (int((_anim_t + float(npc["phase"])) * 7.0) % 2)
		spr.frame = base + step
		spr.offset = Vector2(0, -14)
	else:
		if gkind == "shrug" or gkind == "helpless_arms":
			var dy := -15.8 if int(_anim_t * 4.5) % 2 == 0 else -14.0
			spr.offset = Vector2(0, dy)
			spr.frame = base
		elif gkind == "wave_document":
			var wy := -21.0 if int(_anim_t * 6.5) % 2 == 0 else -17.5
			var wx := 6.0 if int(npc["facing_x"]) > 0 else -12.0
			doc_prop.position = Vector2(wx, wy)
			spr.offset = Vector2(0, -14.5)
			spr.frame = base + 1
		elif gkind == "eye_roll":
			spr.offset = Vector2(0, -14.5 if int(_anim_t * 3.5) % 2 == 0 else -14.0)
			spr.frame = base
		elif gkind == "check_watch":
			spr.offset = Vector2(0, -14)
			spr.frame = base + (1 if int(_anim_t * 2.5) % 2 == 0 else 0)
		elif gkind == "wave_hands":
			var dx := 1.0 if int(_anim_t * 7.0) % 2 == 0 else -1.0
			spr.offset = Vector2(dx, -14.5)
			spr.frame = base + 1
		elif gkind == "shake_head":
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


## 3.5 / 11.6 – Tryb debugowania: granice 9 stref, obszary zablokowane, drzwi budynków, graf i cele NPC!
func draw_debug_on(canvas: CanvasItem) -> void:
	# 1. Granice 9 stref pieszych (kolorowe prostokąty otaczające i etykiety stref!)
	for zid in ZONE_NODES:
		var z_nodes: Array = ZONE_NODES[zid]
		if z_nodes.is_empty():
			continue
		var min_p := Vector2(99999, 99999)
		var max_p := Vector2(-99999, -99999)
		for nid in z_nodes:
			var p: Vector2 = NAV_NODES[int(nid)]
			min_p.x = minf(min_p.x, p.x)
			min_p.y = minf(min_p.y, p.y)
			max_p.x = maxf(max_p.x, p.x)
			max_p.y = maxf(max_p.y, p.y)
		var zr := Rect2(min_p - Vector2(26, 22), (max_p - min_p) + Vector2(52, 44))
		var zc: Color = ZONE_COLORS.get(zid, Color.WHITE)
		canvas.draw_rect(zr, Color(zc, 0.08))
		canvas.draw_rect(zr, Color(zc, 0.72), false, 1.5)
		PixelArt.draw_text(canvas, zr.position.x + 4.0, zr.position.y + 11.0, "STREFA: " + String(ZONE_LABELS.get(zid, zid)), 7, zc)

	# 2. Obszary niedostępne (14 czerwonych poligonów budynków!)
	for z in BLOCKED_ZONES:
		var poly := PackedVector2Array(z["poly"])
		canvas.draw_colored_polygon(poly, Color(0.92, 0.20, 0.18, 0.22))
		var closed := PackedVector2Array(poly)
		closed.append(poly[0])
		canvas.draw_polyline(closed, Color(1.0, 0.35, 0.30, 0.85), 1.4)

	# 3. Graf ścieżek pieszych i przejść zebra
	for edge in NAV_EDGES:
		var a: Vector2 = NAV_NODES[int(edge[0])]
		var b: Vector2 = NAV_NODES[int(edge[1])]
		var is_cw := CROSSWALK_NODES.has(int(edge[0])) or CROSSWALK_NODES.has(int(edge[1]))
		var col := Color(1.0, 0.45, 0.9, 0.92) if is_cw else Color(0.35, 0.95, 0.85, 0.72)
		canvas.draw_line(a, b, col, 1.8)

	for id in NAV_NODES:
		var p: Vector2 = NAV_NODES[id]
		var col := Color(1.0, 0.35, 0.85) if CROSSWALK_NODES.has(int(id)) else Color(0.45, 1.0, 0.9)
		for zid in ZONE_NODES:
			if (ZONE_NODES[zid] as Array).has(int(id)):
				col = ZONE_COLORS.get(zid, col)
				break
		if BUILDING_ENTRANCES.has(int(id)):
			canvas.draw_rect(Rect2(p - Vector2(6, 6), Vector2(12, 12)), Color(1.0, 0.82, 0.25, 0.90), false, 1.5)
		canvas.draw_circle(p, 3.5, col)
		PixelArt.draw_text_centered(canvas, p.x, p.y - 6, str(id), 6, col)

	# 4. Aktywne trasy, przypisane strefy i cele mieszkańców
	for npc in _npcs:
		if not (npc["node"] as Node2D).visible:
			continue
		var z_tag := "OBCHÓD" if bool(npc.get("inter_zone", false)) else String(npc.get("spawn_zone_id", ""))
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
				"%s[%s]->%d" % [npc["role"], z_tag, int(npc["target_node"])], 6, z_col)
