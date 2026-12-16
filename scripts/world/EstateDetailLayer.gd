class_name EstateDetailLayer
extends Node2D
## Niezależna warstwa ostrych detali architektonicznych LOD (v0.7, TEXTURE_FILTER_NEAREST).
## Zapewnia czytelność i brak rozmywania przy każdym z 3 poziomów przybliżenia kamery:
## - LOD 0 (Widok ogólny 0.3125×): główne strefy i czysty układ A+C.
## - LOD 1 (Widok normalny 0.5×): tabliczki budynków, słupek linii 127, ławki, kosze.
## - LOD 2 (Zbliżenie 1.0×): skrzynki pocztowe, tablice ogłoszeń, plakaty PRL z humorem,
##   numery klatek, skrzynki z mlekiem, ostre szyldy, okna z firankami i rozkład jazdy.

var lod_tier: int = 1
var evening_alpha: float = 0.0

var _tex_mailbox: Texture2D
var _tex_notice: Texture2D
var _tex_bus_sign: Texture2D
var _tex_bench: Texture2D
var _tex_trash: Texture2D
var _tex_milk: Texture2D
var _tex_poster_z: Texture2D
var _tex_poster_w: Texture2D

const ADDRESS_PLATES := [
	{"pos": Vector2(898, 636),  "text": "BLOK NR 14",  "bg": Color("1f3c66"), "fg": Color("f0ece0")},
	{"pos": Vector2(1476, 860), "text": "BLOK NR 16",  "bg": Color("1f3c66"), "fg": Color("f0ece0")},
	{"pos": Vector2(138, 178),  "text": "BLOK NR 18",  "bg": Color("1f3c66"), "fg": Color("f0ece0")},
	{"pos": Vector2(1298, 132), "text": "BLOK NR 20",  "bg": Color("1f3c66"), "fg": Color("f0ece0")},
	{"pos": Vector2(1432, 346), "text": "PRZYCHODNIA", "bg": Color("dad4c4"), "fg": Color("a62420")},
	{"pos": Vector2(465, 198),  "text": "SZKOŁA NR 4", "bg": Color("324234"), "fg": Color("efe6cf")},
	{"pos": Vector2(1775, 250), "text": "KOTŁOWNIA",   "bg": Color("3b2b25"), "fg": Color("e2b144")},
]

const STAIRWELL_DOORS := [
	{"pos": Vector2(932, 676),  "kl": "KL. I"},
	{"pos": Vector2(1070, 692), "kl": "KL. II"},
	{"pos": Vector2(822, 540),  "kl": "KL. III"},
	{"pos": Vector2(1445, 922), "kl": "KL. I"},
	{"pos": Vector2(1512, 944), "kl": "KL. II"},
]

const BALCONY_DETAILS := [
	# Ostre pikselowe balkony wielkiej płyty w Zbliżeniu 1:1 (pelargonie, balustrady, suszące się pranie!)
	{"pos": Vector2(898, 614),  "flowers": true,  "laundry": false},
	{"pos": Vector2(954, 632),  "flowers": false, "laundry": true},
	{"pos": Vector2(1038, 646), "flowers": true,  "laundry": true},
	{"pos": Vector2(1082, 660), "flowers": false, "laundry": false},
	{"pos": Vector2(1418, 846), "flowers": true,  "laundry": false},
	{"pos": Vector2(1486, 868), "flowers": false, "laundry": true},
]

const SHOP_SIGNS_LOD2 := [
	{"pos": Vector2(246, 566), "text": "DEWIZY I BONY PEKAO", "bg": Color("193a6b"), "fg": Color("f0cb48")},
	{"pos": Vector2(496, 636), "text": "GODZ. OTWARCIA 6–18", "bg": Color("ece4d0"), "fg": Color("b32620")},
	{"pos": Vector2(624, 728), "text": "PRASA · BILETY MPK",  "bg": Color("1f466e"), "fg": Color("f2eee4")},
	{"pos": Vector2(1612, 924),"text": "WARSZTAT NAPRAWCZY",  "bg": Color("3d342a"), "fg": Color("e6c260")},
]

const BENCHES := [
	Vector2(952, 558),
	Vector2(1062, 526),
	Vector2(782, 816),
	Vector2(1748, 720),
]

const MAILBOXES := [
	Vector2(922, 668),   # przy wejściu do Bloku 14
	Vector2(1594, 418),  # przy Poczcie / Administracji
	Vector2(656, 730),   # koło Kiosku Ruchu
]

const NOTICE_BOARDS := [
	{"pos": Vector2(1012, 696), "title": "ZEBRANIE W SPRAWIE TERMINU ZEBRANIA"},
	{"pos": Vector2(910, 816),  "title": "NIE ZGŁASZAĆ AWARII WINDY W WINDZIE"},
	{"pos": Vector2(1442, 932), "title": "KOMITET BLOKU 16 — LISTA"},
]

const TRASH_BINS := [
	Vector2(302, 618),
	Vector2(525, 686),
	Vector2(664, 742),
	Vector2(868, 822),
	Vector2(990, 566),
]

const MILK_CRATES := [
	Vector2(944, 680),
	Vector2(1082, 694),
	Vector2(506, 676),
]

const DETAIL_WINDOWS := [
	# Blok nr 14 — ostre ramy okien, parapety i firanki widoczne w Zbliżeniu 1:1
	Vector2(878, 608), Vector2(904, 616), Vector2(930, 624), Vector2(956, 632),
	Vector2(878, 632), Vector2(904, 640), Vector2(930, 648), Vector2(956, 656),
	Vector2(1018, 642), Vector2(1046, 650), Vector2(1074, 658),
	# Pawilony handlowe (Pewex / PSS Społem)
	Vector2(214, 540), Vector2(252, 552), Vector2(290, 564),
	Vector2(404, 602), Vector2(446, 616), Vector2(488, 630),
]


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tex_mailbox = _load_tex("res://assets/props/streets/mailbox_prl.png")
	_tex_notice = _load_tex("res://assets/props/streets/notice_board_prl.png")
	_tex_bus_sign = _load_tex("res://assets/props/streets/bus_sign_127.png")
	_tex_bench = _load_tex("res://assets/props/courtyard/bench_prl.png")
	_tex_trash = _load_tex("res://assets/props/courtyard/trash_bin_prl.png")
	_tex_milk = _load_tex("res://assets/props/courtyard/milk_crates.png")
	_tex_poster_z = _load_tex("res://assets/signage/posters/poster_zebranie.png")
	_tex_poster_w = _load_tex("res://assets/signage/posters/poster_winda.png")


func _load_tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func set_lod_tier(tier: int) -> void:
	var next := clampi(tier, 0, 2)
	if next != lod_tier:
		lod_tier = next
		queue_redraw()


func set_evening_alpha(a: float) -> void:
	evening_alpha = clampf(a, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	# LOD 0 (Widok ogólny): czyste, nienachalne oznaczenie przystanku i głównych krawężników
	if _tex_bus_sign != null:
		draw_texture(_tex_bus_sign, Vector2(842, 796).round())

	if lod_tier < 1:
		return

	# === LOD 1 (WIDOK NORMALNY 0.5×): ławki, kosze, tabliczki adresowe, ostre szyldy ===
	if _tex_bench != null:
		for bp: Vector2 in BENCHES:
			draw_texture(_tex_bench, (bp - Vector2(13, 8)).round())
	if _tex_trash != null:
		for tp: Vector2 in TRASH_BINS:
			draw_texture(_tex_trash, (tp - Vector2(4, 10)).round())

	for ap in ADDRESS_PLATES:
		var p: Vector2 = (ap["pos"] as Vector2).round()
		var txt: String = ap["text"]
		var bw := float(txt.length()) * 4.4 + 8.0
		var r := Rect2(p.x - bw * 0.5, p.y - 5.0, bw, 10.0)
		draw_rect(r, ap["bg"])
		draw_rect(r, Color("141414"), false, 1.0)
		PixelArt.draw_text_centered(self, p.x, p.y + 3.0, txt, 6, ap["fg"])

	if lod_tier < 2:
		return

	# === LOD 2 (ZBLIŻENIE 1:1): pełna ostrość pikseli — balkony, okna, drzwi, skrzynki, szyldy, plakaty ===
	# Ostre pikselowe okna z firankami i wieczornym światłem
	for wp: Vector2 in DETAIL_WINDOWS:
		var p := wp.round()
		var lit := evening_alpha > 0.25 and (int(p.x + p.y) % 3 != 0)
		var glass_col := Color(0.95, 0.78, 0.36, 0.78 * evening_alpha) if lit else Color(0.16, 0.20, 0.24, 0.62)
		draw_rect(Rect2(p.x - 5, p.y - 5, 10, 10), Color("282a2c", 0.85))
		draw_rect(Rect2(p.x - 4, p.y - 4, 8, 8), glass_col)
		draw_line(Vector2(p.x, p.y - 4), Vector2(p.x, p.y + 4), Color("c8c2b4", 0.7), 1.0)
		draw_line(Vector2(p.x - 4, p.y), Vector2(p.x + 4, p.y), Color("c8c2b4", 0.6), 1.0)
		draw_line(Vector2(p.x - 5, p.y + 5), Vector2(p.x + 5, p.y + 5), Color("88857d"), 1.0)

	# Ostre balkony z balustradą, doniczkami pelargonii i suszącym się praniem
	for bd in BALCONY_DETAILS:
		var p: Vector2 = (bd["pos"] as Vector2).round()
		draw_rect(Rect2(p.x - 10, p.y - 3, 20, 8), Color("4e4c47", 0.90))
		draw_rect(Rect2(p.x - 10, p.y - 3, 20, 8), Color("242321"), false, 1.0)
		for bx in range(-8, 10, 4):
			draw_line(Vector2(p.x + bx, p.y - 3), Vector2(p.x + bx, p.y + 4), Color("2d2d2c"), 1.0)
		if bool(bd["flowers"]):
			draw_rect(Rect2(p.x - 7, p.y - 5, 6, 3), Color("3c6e38"))
			draw_rect(Rect2(p.x - 6, p.y - 6, 2, 2), Color("cf3e36"))
			draw_rect(Rect2(p.x - 3, p.y - 6, 2, 2), Color("d94c44"))
		if bool(bd["laundry"]):
			draw_line(Vector2(p.x - 6, p.y - 7), Vector2(p.x + 7, p.y - 7), Color("b8b4aa", 0.7), 1.0)
			draw_rect(Rect2(p.x - 4, p.y - 7, 4, 4), Color("e6e2d5"))
			draw_rect(Rect2(p.x + 2, p.y - 7, 4, 5), Color("7da2bf"))

	# Ostre szyldy lokali usługowych w zbliżeniu 1:1
	for sg in SHOP_SIGNS_LOD2:
		var p: Vector2 = (sg["pos"] as Vector2).round()
		var txt: String = sg["text"]
		var bw := float(txt.length()) * 4.1 + 10.0
		var r := Rect2(roundf(p.x - bw * 0.5), roundf(p.y - 6.0), bw, 11.0)
		draw_rect(r, sg["bg"])
		draw_rect(r, Color("141414"), false, 1.0)
		PixelArt.draw_text_centered(self, p.x, r.position.y + 8.5, txt, 6, sg["fg"], Color(0, 0, 0, 0))

	# Rozkład jazdy na słupku przystanku linii 127
	var tt := Rect2(842, 804, 18, 12)
	draw_rect(tt, Color("ece5cf"))
	draw_rect(tt, Color("2d2b26"), false, 1.0)
	PixelArt.draw_text_centered(self, tt.get_center().x, tt.position.y + 8.5, "127", 6, Color("9e241d"), Color(0, 0, 0, 0))

	# Drzwi klatek schodowych z numeracją i zadaszeniem
	for sw in STAIRWELL_DOORS:
		var p: Vector2 = (sw["pos"] as Vector2).round()
		draw_rect(Rect2(p.x - 7, p.y - 12, 14, 13), Color("282a2c"))
		draw_rect(Rect2(p.x - 5, p.y - 10, 10, 10), Color("4c4237"))
		draw_rect(Rect2(p.x + 1, p.y - 6, 2, 2), Color("d6b24c")) # klamka!
		draw_rect(Rect2(p.x - 10, p.y - 20, 20, 8), Color("1f3c66"))
		PixelArt.draw_text_centered(self, p.x, p.y - 13.5, String(sw["kl"]), 6, Color("f0ece0"), Color(0, 0, 0, 0))

	# Czerwone skrzynki pocztowe
	if _tex_mailbox != null:
		for mp: Vector2 in MAILBOXES:
			draw_texture(_tex_mailbox, (mp - Vector2(5, 12)).round())

	# Skrzynki z butelkami mleka pod klatkami
	if _tex_milk != null:
		for mkp: Vector2 in MILK_CRATES:
			draw_texture(_tex_milk, (mkp - Vector2(7, 8)).round())

	# Tablice ogłoszeń z ostrymi, czytelnymi hasłami PRL 1984 (bez cienia zlewającego drobny druk)
	for nb in NOTICE_BOARDS:
		var p: Vector2 = (nb["pos"] as Vector2).round()
		if _tex_notice != null:
			draw_texture(_tex_notice, (p - Vector2(11, 14)).round())
		var txt: String = nb["title"]
		var bw := float(txt.length()) * 4.2 + 10.0
		var r := Rect2(roundf(p.x - bw * 0.5), roundf(p.y - 26.0), bw, 11.0)
		draw_rect(r, Color("ebe3cc", 0.96))
		draw_rect(r, Color("483828"), false, 1.0)
		PixelArt.draw_text_centered(self, p.x, r.position.y + 8.5, txt, 6, Color("1a1511"), Color(0, 0, 0, 0))

	# Plakaty na słupie ogłoszeniowym i ścianie pawilonu
	if _tex_poster_z != null:
		draw_texture(_tex_poster_z, Vector2(896, 792).round())
	if _tex_poster_w != null:
		draw_texture(_tex_poster_w, Vector2(546, 650).round())
