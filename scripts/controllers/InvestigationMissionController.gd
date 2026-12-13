class_name InvestigationMissionController
extends Control
## NOWA MINIGRA v0.4 obsługująca dwa kluczowe scenariusze kampanii „Zima idzie”:
## 1) &"wigry_3" (Dzień 4) — Eksploracja osiedla przez Dzieciaka, przesłuchanie 4 świadków,
##    zbieranie tropów i dedukcja kryjówki zaginionego roweru Wigry 3.
## 2) &"admin_inspection" (Dzień 6) — Kontrola Administracji Spółdzielni Mieszkaniowej:
##    Inspektor Krawczyk sprawdza 4 obszary Bloku nr 14 z uwzględnieniem rzeczywistego
##    Stanu Technicznego Budynku, flag kampanii i przydziału członków Komitetu!

@onready var title_lbl: Label = $TopBar/HBox/TitleLbl
@onready var progress_lbl: Label = $TopBar/HBox/ProgressLbl
@onready var progress_bar: SegmentedBar = $TopBar/HBox/ProgressBar
@onready var back_btn: Button = $TopBar/HBox/BackBtn

@onready var lead_portrait: TextureRect = $MainArea/LeftCol/LeadPanel/HBox/Portrait
@onready var role_lbl: Label = $MainArea/LeftCol/LeadPanel/HBox/Info/RoleLbl
@onready var desc_lbl: Label = $MainArea/LeftCol/LeadPanel/HBox/Info/DescLbl
@onready var nodes_hdr: Label = $MainArea/LeftCol/NodesPanel/VBox/Hdr
@onready var places_box: VBoxContainer = $MainArea/LeftCol/NodesPanel/VBox/PlacesBox

@onready var witness_portrait: TextureRect = $MainArea/RightCol/WitnessPanel/VBox/TopRow/WitnessPortrait
@onready var speaker_lbl: Label = $MainArea/RightCol/WitnessPanel/VBox/TopRow/HeadCol/SpeakerLbl
@onready var sub_lbl: Label = $MainArea/RightCol/WitnessPanel/VBox/TopRow/HeadCol/SubLbl
@onready var text_lbl: RichTextLabel = $MainArea/RightCol/WitnessPanel/VBox/TextLbl
@onready var action_box: VBoxContainer = $MainArea/RightCol/WitnessPanel/VBox/ActionBox
@onready var clues_hdr: Label = $MainArea/RightCol/CluesPanel/VBox/CluesHdr
@onready var clues_lbl: RichTextLabel = $MainArea/RightCol/CluesPanel/VBox/CluesLbl

@onready var result_overlay: ColorRect = $ResultOverlay
@onready var result_title: Label = $ResultOverlay/Center/Panel/VBox/Title
@onready var result_body: Label = $ResultOverlay/Center/Panel/VBox/Body
@onready var result_btn: Button = $ResultOverlay/Center/Panel/VBox/ReturnBtn

var scenario_id: StringName = &"wigry_3"
var finished: bool = false
var started_work: bool = false

# --- Stan scenariusza 1: Zaginiony Wigry 3 ---
var visited_places: Array[StringName] = []
var collected_clues: Array[String] = []
var selected_place: StringName = &""

# --- Stan scenariusza 2: Kontrola administracji ---
var inspection_scores: Dictionary = {}   # checkpoint_id -> int (0..3)
var inspection_notes: Array[String] = []
var used_members: Array[StringName] = []
var selected_checkpoint: StringName = &""

const WIGRY_PLACES := [
	{
		"id": &"block_flats",
		"name": "Blok mieszkalny nr 14",
		"witness": "Pani Halinka (m. 12)",
		"resident_id": &"halinka",
		"portrait": "res://assets/portraits/resident_halinka.png",
		"intro": "„Synek postawił składak Wigry 3 przy trzepaku tuż po szkole. O piętnastej już go nie było! Rower ma niebieską ramę i świeżo nasmarowany łańcuch.”",
		"clue": "Niebieski Wigry 3 zniknął po 15:00 i zostawia ślady świeżego smaru.",
		"bonus_rel_clue": "Pani Halinka dodaje: „Chłopaki z Bloku nr 16 kręcili się dziś pod naszą klatką!”",
	},
	{
		"id": &"kiosk",
		"name": "Kiosk Ruchu",
		"witness": "Pan Stefan (emerytowany kolejarz)",
		"resident_id": &"stefan",
		"portrait": "res://assets/portraits/resident_stefan.png",
		"intro": "„Stałem po gazetę o wpół do czwartej. Dwóch wyrostków w czapkach z sąsiedniego bloku prowadziło niebieski składak w stronę Garaży osiedlowych!”",
		"clue": "O 15:30 widziano rower prowadzony w stronę Garaży osiedlowych.",
		"bonus_rel_clue": "Pan Stefan mruga: „Jeden z nich to siostrzeniec szefa z Bloku nr 16!”",
	},
	{
		"id": &"garages",
		"name": "Garaże osiedlowe",
		"witness": "Pan Zdzisław (boks nr 3)",
		"resident_id": &"zdzislaw",
		"portrait": "res://assets/portraits/resident_zdzislaw.png",
		"intro": "„Kręciłem przy Maluchu i widzę ślady smaru na betonie! Prowadzą prosto za boks nr 7, przy dziurze w płocie od strony Bloku nr 16!”",
		"clue": "Ślady smaru prowadzą za boks nr 7 przy Garażach osiedlowych.",
		"bonus_rel_clue": "Zdzisław pożycza klucz: „Za boksem nr 7 stoi stara kłódka — otworzymy ją bez hałasu!”",
	},
	{
		"id": &"post_office",
		"name": "Poczta osiedlowa",
		"witness": "Listonosz Marek",
		"resident_id": &"marek",
		"portrait": "res://assets/portraits/resident_marek.png",
		"intro": "„Podczas obchodu słyszałem pod Blokiem nr 16, jak ktoś pytał o niebieską farbę do roweru — chcieli go szybko przemalować przed wieczorem!”",
		"clue": "Ktoś z Bloku nr 16 szykował farbę, by ukryć kradzież przed zmrokiem.",
		"bonus_rel_clue": "Marek podpowiada: „Pan Mietek z Warsztatu cały dzień nie wychodził — on jest niewinny.”",
	},
]

const INSPECTION_CHECKS := [
	{
		"id": &"elevator_stairwell",
		"name": "1. Winda i klatka schodowa",
		"inspector_q": "„Sprawdźmy maszynownię windy i klatkę Bloku nr 14. Lokatorzy skarżyli się na usterki przed zimą.”",
		"best_member": &"uncle",
		"flag_good": &"elevator_fixed",
		"flag_bad": &"elevator_ignored",
	},
	{
		"id": &"cellar_pipes",
		"name": "2. Piwnica, drzwi i piony wodne",
		"inspector_q": "„Schodzimy do piwnicy. Sprawdzę szczelność rur, stan drzwi wejściowych i czy nie składujecie tu zakazanych druków...”",
		"best_member": &"neighbor",
		"flag_good": &"leak_fixed",
		"flag_bad": &"leak_worsened",
	},
	{
		"id": &"boiler_heating",
		"name": "3. Węzeł cieplny i ogrzewanie",
		"inspector_q": "„Idą przymrozki! Jeśli w kotłowni ciśnienie leży, wpiszę Blokowi nr 14 naganę techniczną.”",
		"best_member": &"uncle",
		"flag_good": &"heating_fixed",
		"flag_bad": &"heating_failed",
	},
	{
		"id": &"residents_order",
		"name": "4. Opinia mieszkańców i porządek",
		"inspector_q": "„Na koniec zapytam lokatorów i Dozorcę Kazimierza, czy wasz Komitet faktycznie służy osiedlu.”",
		"best_member": &"grandma",
		"flag_good": &"wigry_found",
		"flag_bad": &"",
	},
]


func _ready() -> void:
	if not GameState.campaign_mode:
		GameState.start_new_campaign()
	var m := GameState.missions.active_mission
	if m != null and m.conflict_scenario_id != &"":
		scenario_id = m.conflict_scenario_id

	ThemeBuilder.style_primary_action_button(result_btn)
	back_btn.pressed.connect(_on_back_pressed)
	result_btn.pressed.connect(func() -> void: GameManager.go_to_neighborhood_hub())
	result_overlay.visible = false

	if scenario_id == &"admin_inspection":
		_init_inspection()
	else:
		_init_wigry()


# ==============================================================================
# SCENARIUSZ 1: ZAGINIONY ROWER WIGRY 3 (EKSPLORACJA + DEDUKCJA)
# ==============================================================================

func _init_wigry() -> void:
	title_lbl.text = "ŚLEDZTWO OSIEDLOWE: ZAGINIONY ROWER WIGRY 3"
	lead_portrait.texture = load("res://assets/portraits/kid.png") as Texture2D
	role_lbl.text = "Zwiadowca: Dzieciak z trzepaka"
	desc_lbl.text = "Odwiedź przynajmniej 3 lokacje, zbierz zeznania mieszkańców i wskaż prawdziwą kryjówkę roweru!"
	nodes_hdr.text = "LOKACJE DO SPRAWDZENIA"
	clues_hdr.text = "ZEBRANE TROPY I WSKAZÓWKI"
	progress_bar.segments = WIGRY_PLACES.size()
	_refresh_wigry_ui()


func _refresh_wigry_ui() -> void:
	progress_lbl.text = "Tropy: %d / %d" % [visited_places.size(), WIGRY_PLACES.size()]
	progress_bar.ratio = float(visited_places.size()) / float(WIGRY_PLACES.size())
	back_btn.text = "Przerwij" if started_work else "Wróć"

	for ch in places_box.get_children():
		places_box.remove_child(ch)
		ch.queue_free()

	for p in WIGRY_PLACES:
		var pid: StringName = p["id"]
		var visited := visited_places.has(pid)
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 26)
		btn.add_theme_font_size_override("font_size", 8)
		btn.text = ("%s %s" % ["[✓]" if visited else "[●]", p["name"]])
		btn.add_theme_color_override("font_color", Palette.PATIENCE_HIGH if visited else (Palette.NEON_YELLOW if selected_place == pid else Palette.CREAM))
		btn.pressed.connect(_visit_wigry_place.bind(p))
		places_box.add_child(btn)

	# Przycisk końcowej dedukcji po zebraniu min. 3 tropów!
	var deduce_btn := Button.new()
	deduce_btn.custom_minimum_size = Vector2(0, 30)
	deduce_btn.add_theme_font_size_override("font_size", 8)
	deduce_btn.disabled = finished or visited_places.size() < 3
	deduce_btn.text = "★ WSKAŻ KRYJÓWKĘ ROWERU!" if visited_places.size() >= 3 else "Zbierz min. 3 tropy (%d/3)" % visited_places.size()
	if not deduce_btn.disabled:
		ThemeBuilder.style_primary_action_button(deduce_btn)
	deduce_btn.pressed.connect(_show_wigry_deduction)
	places_box.add_child(deduce_btn)

	if collected_clues.is_empty():
		clues_lbl.text = "[color=#b8b09c]Wybierz pierwszą lokację po lewej, aby Dzieciak rozpoczął wywiad po osiedlu.[/color]"
	else:
		var lines: Array[String] = []
		for cl in collected_clues:
			lines.append("[color=#88d97c]• %s[/color]" % cl)
		clues_lbl.text = "\n".join(lines)


func _visit_wigry_place(place: Dictionary) -> void:
	if finished:
		return
	started_work = true
	AudioManager.play_click()
	var pid: StringName = place["id"]
	selected_place = pid
	witness_portrait.texture = load(place["portrait"]) as Texture2D
	speaker_lbl.text = "%s — %s" % [place["witness"], place["name"]]
	var rid: StringName = place["resident_id"]
	var aff := GameState.relationships.get_npc_affinity(rid)
	sub_lbl.text = "Relacja z Komitetem: %d/100 (%s)" % [aff, GameState.relationships.get_npc_relation_label(rid)]

	var txt := String(place["intro"])
	var has_bonus := aff >= 55 or GameState.progression.get_level(&"kid") >= 2
	if has_bonus:
		txt += "\n\n[color=#e8ca4a][Dodatkowy trop dzięki relacji / zwiadowi Dzieciaka][/color]\n" + String(place["bonus_rel_clue"])
	text_lbl.text = txt

	if not visited_places.has(pid):
		visited_places.append(pid)
		collected_clues.append("%s: %s" % [place["name"], place["clue"]])
		GameState.relationships.change_npc_affinity(rid, 3)

	for ch in action_box.get_children():
		action_box.remove_child(ch)
		ch.queue_free()
	var info := Label.new()
	info.add_theme_font_size_override("font_size", 7)
	info.add_theme_color_override("font_color", Palette.PATIENCE_HIGH)
	info.text = "✓ Trop zapisany w notatniku. Sprawdź kolejne lokacje lub wskaż kryjówkę!"
	action_box.add_child(info)
	_refresh_wigry_ui()


func _show_wigry_deduction() -> void:
	if finished:
		return
	witness_portrait.texture = load("res://assets/icons/bike.png") as Texture2D
	speaker_lbl.text = "DEDUKCJA DZIECIAKA — GDZIE JEST WIGRY 3?"
	sub_lbl.text = "Na podstawie zebranych zeznań wskaż prawdziwe miejsce ukrycia roweru:"
	text_lbl.text = "Masz już wystarczająco dużo poszlak. Zastanów się, kto naprawdę zabrał składak Pani Halinki i dokąd prowadzą ślady smaru!"

	for ch in action_box.get_children():
		action_box.remove_child(ch)
		ch.queue_free()

	var hypotheses := [
		{
			"label": "A) Sprawdź za boksem nr 7 w Garażach osiedlowych (intryga Bloku nr 16)",
			"correct": true,
		},
		{
			"label": "B) Oskarż Pana Mietka i przeszukaj Warsztat naprawczy",
			"correct": false,
		},
		{
			"label": "C) Wstrzymaj wóz konny na Targowisku na obrzeżach",
			"correct": false,
		},
	]
	for hyp in hypotheses:
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 24)
		btn.add_theme_font_size_override("font_size", 8)
		btn.text = "► " + String(hyp["label"])
		btn.pressed.connect(_resolve_wigry_deduction.bind(bool(hyp["correct"])))
		action_box.add_child(btn)


func _resolve_wigry_deduction(correct: bool) -> void:
	if finished:
		return
	finished = true
	var summary := ""
	var details := {}
	if correct:
		summary = "Dzieciak z trzepaka odnalazł niebieski składak Wigry 3 za boksem nr 7! Pani Halinka nie posiada się ze szczęścia, a Blok nr 16 pali się ze wstydu."
		details = {"trust_delta": 18, "rival_delta": -12, "building_delta": 4}
		GameState.relationships.change_npc_affinity(&"halinka", 18, "Odzyskano rower Wigry 3")
	else:
		summary = "Fałszywy trop! Niesłuszne oskarżenie oburzyło sąsiadów, a złodzieje zdążyli ukryć Wigry 3 jeszcze głębiej."
		details = {"trust_delta": -10, "rival_delta": 8, "suspicion_delta": 7.0}
		GameState.relationships.change_npc_affinity(&"mietek", -12, "Fałszywe oskarżenie")
		GameState.relationships.change_npc_affinity(&"halinka", -8, "Rower nieodnaleziony")

	var res := GameState.complete_active_mission(correct, summary, details)
	AudioManager.play_stamp()
	result_overlay.visible = true
	result_title.text = "ROWER WIGRY 3 ODZYSKANY!" if correct else "FAŁSZYWY TROP — PORAŻKA!"
	result_title.add_theme_color_override("font_color", Palette.PATIENCE_HIGH if correct else Palette.PATIENCE_LOW)
	result_body.text = "%s\n\nZaufanie mieszkańców: %+d (obecnie %d/100)\nWpływy Bloku nr 16: %+d\nRelacja z Panią Halinką: %d/100" % [
		summary,
		int(res.get("trust_delta", 0)),
		GameState.relationships.resident_trust,
		int(res.get("rival_delta", 0)),
		GameState.relationships.get_npc_affinity(&"halinka"),
	]


# ==============================================================================
# SCENARIUSZ 2: KONTROLA ADMINISTRACJI SPÓŁDZIELNI (DZIEŃ 6)
# ==============================================================================

func _init_inspection() -> void:
	title_lbl.text = "KONTROLA ADMINISTRACJI SPÓŁDZIELNI MIESZKANIOWEJ"
	lead_portrait.texture = load("res://assets/portraits/resident_krawczyk.png") as Texture2D
	role_lbl.text = "Inspektor Krawczyk (Spółdzielnia)"
	desc_lbl.text = "Przejdź przez 4 punkty kontrolne Bloku nr 14 i przydziel po jednym członku Komitetu do obrony protokołu!"
	nodes_hdr.text = "PUNKTY KONTROLNE BLOKU NR 14"
	clues_hdr.text = "PROTOKÓŁ KONTROLI (STAN TECH.: %d/100)" % GameState.building_condition
	progress_bar.segments = INSPECTION_CHECKS.size()
	_refresh_inspection_ui()


func _refresh_inspection_ui() -> void:
	progress_lbl.text = "Sprawdzono: %d / %d" % [inspection_scores.size(), INSPECTION_CHECKS.size()]
	progress_bar.ratio = float(inspection_scores.size()) / float(INSPECTION_CHECKS.size())
	back_btn.text = "Przerwij" if started_work else "Wróć"

	for ch in places_box.get_children():
		places_box.remove_child(ch)
		ch.queue_free()

	for chk in INSPECTION_CHECKS:
		var cid: StringName = chk["id"]
		var done := inspection_scores.has(cid)
		var sc: int = int(inspection_scores.get(cid, 0))
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 26)
		btn.add_theme_font_size_override("font_size", 8)
		btn.text = ("%s %s" % ["[%d/3]" % sc if done else "[●]", chk["name"]])
		btn.add_theme_color_override("font_color", (Palette.PATIENCE_HIGH if sc >= 2 else Palette.PATIENCE_LOW) if done else (Palette.NEON_YELLOW if selected_checkpoint == cid else Palette.CREAM))
		btn.pressed.connect(_open_checkpoint.bind(chk))
		places_box.add_child(btn)

	var sign_btn := Button.new()
	sign_btn.custom_minimum_size = Vector2(0, 30)
	sign_btn.add_theme_font_size_override("font_size", 8)
	sign_btn.disabled = finished or inspection_scores.size() < INSPECTION_CHECKS.size()
	sign_btn.text = "★ PODPISZ PROTOKÓŁ KONTROLI!" if inspection_scores.size() >= INSPECTION_CHECKS.size() else "Sprawdź wszystkie 4 punkty (%d/4)" % inspection_scores.size()
	if not sign_btn.disabled:
		ThemeBuilder.style_primary_action_button(sign_btn)
	sign_btn.pressed.connect(_finish_inspection)
	places_box.add_child(sign_btn)

	if inspection_notes.is_empty():
		clues_lbl.text = "[color=#b8b09c]Kliknij punkt kontrolny po lewej. Rzeczywisty Stan Techniczny (%d/100) i wcześniejsze naprawy bezpośrednio wpływają na ocenę![/color]" % GameState.building_condition
	else:
		clues_lbl.text = "\n".join(inspection_notes)


func _open_checkpoint(chk: Dictionary) -> void:
	if finished:
		return
	started_work = true
	AudioManager.play_click()
	var cid: StringName = chk["id"]
	selected_checkpoint = cid
	witness_portrait.texture = load("res://assets/portraits/resident_krawczyk.png") as Texture2D
	speaker_lbl.text = chk["name"]

	var base_score := _calc_checkpoint_base_score(chk)
	sub_lbl.text = "Ocena wyjściowa ze stanu kampanii: %d / 2 pkt" % base_score
	text_lbl.text = "%s\n\n[color=#e8ca4a]Stan techniczny Bloku nr 14: %d/100 · Zaufanie: %d/100 · Podejrzenia: %d/100[/color]" % [
		chk["inspector_q"], GameState.building_condition, GameState.relationships.resident_trust, roundi(GameState.suspicion)
	]

	for ch in action_box.get_children():
		action_box.remove_child(ch)
		ch.queue_free()

	if inspection_scores.has(cid):
		var done_lbl := Label.new()
		done_lbl.add_theme_font_size_override("font_size", 8)
		done_lbl.add_theme_color_override("font_color", Palette.PATIENCE_HIGH)
		done_lbl.text = "Ten punkt został już wpisany do protokołu (%d/3 pkt)." % int(inspection_scores[cid])
		action_box.add_child(done_lbl)
		_refresh_inspection_ui()
		return

	var info := Label.new()
	info.add_theme_font_size_override("font_size", 7)
	info.text = "Przydziel członka Komitetu do tego punktu (każdy może wystąpić raz):"
	action_box.add_child(info)

	for mem in GameState.members:
		if used_members.has(mem.id):
			continue
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 22)
		btn.add_theme_font_size_override("font_size", 7)
		var is_best: bool = (mem.id == chk["best_member"])
		btn.text = "► Wyślij: %s %s" % [mem.display_name, "(★ Najlepszy specjalista!)" if is_best else ""]
		if is_best:
			btn.add_theme_color_override("font_color", Palette.NEON_YELLOW)
		btn.pressed.connect(_resolve_checkpoint.bind(chk, mem.id))
		action_box.add_child(btn)
	_refresh_inspection_ui()


func _calc_checkpoint_base_score(chk: Dictionary) -> int:
	var score := 1
	var fg: StringName = chk["flag_good"]
	var fb: StringName = chk["flag_bad"]
	if fg != &"" and GameState.campaign.has_flag(fg):
		score += 1
	if fb != &"" and GameState.campaign.has_flag(fb) and not (fg != &"" and GameState.campaign.has_flag(fg)):
		score -= 1
	if chk["id"] == &"cellar_pipes" and GameState.suspicion >= 65.0:
		score -= 1
	if chk["id"] == &"residents_order" and GameState.relationships.resident_trust >= 60:
		score += 1
	if GameState.building_condition >= 65:
		score += 1
	return clampi(score, 0, 2)


func _resolve_checkpoint(chk: Dictionary, member_id: StringName) -> void:
	if finished:
		return
	var cid: StringName = chk["id"]
	used_members.append(member_id)
	var base := _calc_checkpoint_base_score(chk)
	var mem_bonus := 2 if member_id == chk["best_member"] else 1
	if member_id == &"cousin":
		GameState.add_suspicion(5.0, "Gładka gadka Kuzyna podczas kontroli")
	var total := clampi(base + mem_bonus, 0, 3)
	inspection_scores[cid] = total
	var mem := GameState.get_member(member_id)
	var mname := mem.short_name if mem != null else String(member_id)
	var col := "#88d97c" if total >= 2 else "#e06258"
	inspection_notes.append("[color=%s]• %s: %d/3 pkt (reprezentował: %s)[/color]" % [col, chk["name"], total, mname])
	AudioManager.play_stamp()
	_open_checkpoint(chk)


func _finish_inspection() -> void:
	if finished:
		return
	finished = true
	var sum_pts := 0
	for cid in inspection_scores:
		sum_pts += int(inspection_scores[cid])
	var rel_bonus := 1 if GameState.relationships.get_npc_affinity(&"kazimierz") >= 60 else 0
	var final_pts := sum_pts + rel_bonus
	var passed := final_pts >= 8

	var summary := ""
	var details := {"inspection_score": final_pts}
	if passed:
		summary = "Kontrola Administracji ZALICZONA (%d/12 pkt)! Inspektor Krawczyk wpisał Blok nr 14 na listę budynków gotowych do zimy." % final_pts
		details["trust_delta"] = 18
		details["building_delta"] = 12
		details["rival_delta"] = -10
		details["suspicion_delta"] = -10.0
		GameState.relationships.change_npc_affinity(&"krawczyk", 16, "Wzorowa kontrola Bloku nr 14")
	else:
		summary = "Kontrola zakończona z zastrzeżeniami (%d/12 pkt)! Inspektor zapowiedział dodatkowe kary i uwagi dla Bloku nr 14." % final_pts
		details["trust_delta"] = -12
		details["building_delta"] = -10
		details["rival_delta"] = 10
		details["suspicion_delta"] = 10.0
		GameState.relationships.change_npc_affinity(&"krawczyk", -12, "Zastrzeżenia w protokole")

	var res := GameState.complete_active_mission(passed, summary, details)
	AudioManager.play_stamp()
	result_overlay.visible = true
	result_title.text = "PROTOKÓŁ POZYTYWNY!" if passed else "PROTOKÓŁ Z ZASTRZEŻENIAMI!"
	result_title.add_theme_color_override("font_color", Palette.PATIENCE_HIGH if passed else Palette.PATIENCE_LOW)
	result_body.text = "%s\n\nStan Techniczny Budynku: %+d (obecnie %d/100)\nZaufanie mieszkańców: %+d (obecnie %d/100)\nRelacja z Inspektorem Krawczykiem: %d/100" % [
		summary,
		int(res.get("building_delta", 0)),
		GameState.building_condition,
		int(res.get("trust_delta", 0)),
		GameState.relationships.resident_trust,
		GameState.relationships.get_npc_affinity(&"krawczyk"),
	]


func _on_back_pressed() -> void:
	if started_work and not finished:
		if scenario_id == &"admin_inspection":
			_finish_inspection()
		else:
			_resolve_wigry_deduction(false)
		return
	GameState.missions.active_mission = null
	GameManager.go_to_neighborhood_hub()
