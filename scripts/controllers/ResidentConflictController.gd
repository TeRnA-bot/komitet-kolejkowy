class_name ResidentConflictController
extends Control
## MINIGRA 3 – „Sąsiad zza ściany” (oraz wariant Dnia 2: „Spór z Komitetem z Bloku 16”).
## System dialogowy z portretami rozmówców, wskaźnikami Napięcia i Zadowolenia,
## wieloma wyborami oraz unikalnymi odpowiedziami zależnymi od wybranego członka Komitetu.

@onready var title_lbl: Label = $TopBar/HBox/TitleLbl
@onready var tension_bar: SegmentedBar = $TopBar/HBox/TensionBar
@onready var mood_bar: SegmentedBar = $TopBar/HBox/MoodBar
@onready var back_btn: Button = $TopBar/HBox/BackBtn

@onready var left_portrait: TextureRect = $Stage/LeftSpeaker/Portrait
@onready var left_name: Label = $Stage/LeftSpeaker/NameLbl
@onready var right_portrait: TextureRect = $Stage/RightSpeaker/Portrait
@onready var right_name: Label = $Stage/RightSpeaker/NameLbl

@onready var mediator_portrait: TextureRect = $DialoguePanel/VBox/TopRow/MediatorPortrait
@onready var speaker_lbl: Label = $DialoguePanel/VBox/TopRow/TextCol/SpeakerLbl
@onready var dialogue_lbl: RichTextLabel = $DialoguePanel/VBox/TopRow/TextCol/DialogueLbl
@onready var mediator_row: HBoxContainer = $DialoguePanel/VBox/MediatorRow
@onready var choices_box: VBoxContainer = $DialoguePanel/VBox/ChoicesBox

var scenario_id: StringName = &"noisy_radio"
var mediator_id: StringName = &"grandma"
var stage_index: int = 0
var tension: int = 60
var mood: int = 40
var extra_suspicion: float = 0.0
var extra_rival_delta: int = 0
var started_dialogue := false
var finished := false
var _mediator_buttons: Dictionary = {}


func _ready() -> void:
	if not GameState.campaign_mode:
		GameState.start_new_campaign()
	var m := GameState.missions.active_mission
	if m != null:
		scenario_id = m.conflict_scenario_id
		var assigned := GameState.missions.get_assigned(m.id)
		if not assigned.is_empty():
			mediator_id = assigned[0]

	back_btn.pressed.connect(_on_back_pressed)
	_setup_speakers()
	_build_mediator_bar()
	_render_stage()


func _setup_speakers() -> void:
	if scenario_id == &"rival_committee":
		title_lbl.text = "SPÓR Z KOMITETEM Z BLOKU NR 16"
		left_portrait.texture = load("res://assets/portraits/rival.png") as Texture2D
		left_name.text = "Rywal z Bloku nr 16"
		right_portrait.texture = load("res://assets/portraits/manager.png") as Texture2D
		right_name.text = "Kierowniczka Jadwiga"
		tension = 65 - (8 if GameState.relationships.get_npc_affinity(&"jadwiga") >= 65 else 0)
		mood = 35 + (8 if GameState.relationships.get_npc_affinity(&"jadwiga") >= 65 else 0)
	else:
		title_lbl.text = "KONFLIKT SĄSIEDZKI: SĄSIAD ZZA ŚCIANY"
		left_portrait.texture = load("res://assets/portraits/resident_zdzislaw.png") as Texture2D
		left_name.text = "Pan Zdzisław (m. 12)"
		right_portrait.texture = load("res://assets/portraits/resident_mietek.png") as Texture2D
		right_name.text = "Pan Mietek (m. 14)"
		var rel_bonus := 8 if (GameState.relationships.get_npc_affinity(&"mietek") >= 60 or GameState.relationships.get_npc_affinity(&"zdzislaw") >= 60) else 0
		tension = 60 - rel_bonus
		mood = 40 + rel_bonus


func _build_mediator_bar() -> void:
	for ch in mediator_row.get_children():
		ch.queue_free()
	_mediator_buttons.clear()
	var lbl := Label.new()
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", Palette.PAPER)
	lbl.text = "Mediator:"
	mediator_row.add_child(lbl)
	for mem in GameState.members:
		var btn := Button.new()
		btn.add_theme_font_size_override("font_size", 7)
		btn.text = mem.short_name
		btn.tooltip_text = mem.mission_bonus_summary
		btn.pressed.connect(_select_mediator.bind(mem.id))
		mediator_row.add_child(btn)
		_mediator_buttons[mem.id] = btn


func _select_mediator(mid: StringName) -> void:
	if started_dialogue or finished:
		return
	mediator_id = mid
	_render_stage()


func _get_stages() -> Array[Dictionary]:
	if scenario_id == &"rival_committee":
		return _get_rival_stages()
	return _get_radio_stages()


func _get_radio_stages() -> Array[Dictionary]:
	var special_opt_1: Dictionary
	match mediator_id:
		&"grandma":
			var extra_calm := -6 if GameState.progression.get_level(&"grandma") >= 2 else 0
			special_opt_1 = {
				"text": "[Babcia P.%d] „Panowie, zaparzę herbaty z cytryną! Usiądźmy jak ludzie, nie krzyczmy na klatce.”" % GameState.progression.get_level(&"grandma"),
				"tension": -28 + extra_calm, "mood": 22, "susp": 0.0,
				"reply": "Obaj sąsiedzi miękną na widok Babci. Pan Zdzisław ociera czoło, a Pan Mietek ścisza głos.",
			}
		&"uncle":
			special_opt_1 = {
				"text": "[Wujek] „Według §14 regulaminu spółdzielni cisza obowiązuje od 22:00, ale ściana jest z cienkiej płyty.”",
				"tension": -20, "mood": 18, "susp": 0.0,
				"reply": "Konkretny paragraf studzi emocje – obaj przyznają, że wielka płyta niesie każdy dźwięk.",
			}
		&"kid":
			special_opt_1 = {
				"text": "[Dzieciak] „To nie tylko radio! W piwnicy pod mieszkaniem 12 dudni luźna rura centralnego!”",
				"tension": -25, "mood": 24, "susp": 0.0,
				"reply": "Zaskoczeni sąsiedzi nasłuchują – faktycznie, basy z radia wzmacnia drgający pion rur!",
			}
		&"cousin":
			special_opt_1 = {
				"text": "[Kuzyn] „Spokój, panowie! Załatwię z komisu porządne słuchawki Tonsil i będzie po krzyku.”",
				"tension": -24, "mood": 20, "susp": 4.0,
				"reply": "Oczy Pana Mietka się świecą: „Słuchawki Tonsil?! To zmienia postać rzeczy!”",
			}
		_:
			special_opt_1 = {
				"text": "[Sąsiad] „Mam narzędzia! Przestawmy regał pod wspólną ścianę, od razu wytłumi dźwięk.”",
				"tension": -22, "mood": 20, "susp": 0.0,
				"reply": "Pan Mietek kiwa głową z uznaniem: „Rozsądny pomysł, sam bym nie dał rady go przesunąć.”",
			}

	var clue_opt: Dictionary = {}
	if GameState.campaign.has_flag(&"elevator_failed") or GameState.campaign.has_flag(&"elevator_ignored"):
		clue_opt = {
			"text": "[Kontekst z bloku] „Sąsiadka: Ja tu mieszkam od '72, wiem jak blok działa! — Sąsiad: Właśnie widać, od '72 nie działa winda!” (rozładuj śmiechem!)",
			"tension": -22, "mood": 24, "susp": 0.0,
			"reply": "Obaj panowie wybuchają śmiechem nad absurdem bloku i od razu spuszczają z tonu!",
		}
	elif GameState.campaign.has_flag(&"leak_fixed") or GameState.campaign.has_flag(&"heating_stable"):
		clue_opt = {
			"text": "[Kontekst z bloku] „Dopiero co wspólnie uratowaliśmy piwnicę i ogrzewanie — nie psujmy tego kłótnią o radio!”",
			"tension": -24, "mood": 22, "susp": 0.0,
			"reply": "Wspomnienie wspólnego sukcesu Komitetu działa natychmiast — obaj sąsiedzi przyznają rację.",
		}

	var first_choices: Array = [
		special_opt_1,
		{
			"text": "Wysłuchaj spokojnie obu stron i poproś, żeby nie wzywać patrolu.",
			"tension": -14, "mood": 10, "susp": 0.0,
			"reply": "Pan Zdzisław trochę się uspokaja, choć nadal patrzy wilkiem na drzwi naprzeciwko.",
		},
		{
			"text": "Stań twardo po stronie Zdzisława i nakaż Mietkowi natychmiast wyłączyć radio.",
			"tension": 15, "mood": -12, "susp": 4.0,
			"reply": "Pan Mietek trzaska drzwiami: „Nikt mi w moim mieszkaniu rozkazywać nie będzie!”",
		},
	]
	if not clue_opt.is_empty():
		first_choices.insert(1, clue_opt)

	var obs := "Obserwacja: Zdzisław nerwowo stuka palcami, Mietek ściska pokrętło Kasprzaka." if tension >= 50 else "Obserwacja: Obaj rozmówcy spuszczają z tonu i słuchają argumentów."
	return [
		{
			"speaker": "Pan Zdzisław (m. 12) · " + obs,
			"text": "„Panie kochany, już trzeci dzień u Mietka gra ten Kasprzak na cały regulator! Nie idzie Dziennika obejrzeć ani oka zmrużyć! Zaraz zadzwonię po milicję!”",
			"choices": first_choices,
		},
		{
			"speaker": "Pan Mietek (m. 14)",
			"text": "„Ale ja po nocy pracowałem i dopiero w południe puszczam audycję! Zdzisław też stuka tłuczkiem do kotletów w niedzielę o siódmej rano i nie lecę na skargę!”",
			"choices": [
				{
					"text": "Zaproponuj sąsiedzki układ: głośniejsze radio do 19:00, a kotlety po 9:00.",
					"tension": -22, "mood": 22, "susp": 0.0,
					"reply": "Obaj sąsiedzi parskają śmiechem. „No dobra, jak Zdzisław nie będzie tłukł o świcie, to ja ściszam o siódmej!”",
				},
				{
					"text": "Odburknij, że Komitet ma ważniejsze sprawy niż prywatne radio.",
					"tension": 18, "mood": -18, "susp": 5.0,
					"reply": "Obaj sąsiedzi obracają gniew przeciwko Komitetowi – krzyki słychać już na parterze!",
				},
				{
					"text": "Poproś o ciszę w zamian za miejsce na liście przy najbliższej dostawie.",
					"tension": -12, "mood": 14, "susp": 6.0,
					"reply": "Argument kolejki zawsze działa, choć sąsiedzi z góry podsłuchali obietnicę (+Podejrzenia).",
				},
			],
		},
		{
			"speaker": "Obaj sąsiedzi na klatce",
			"text": "Atmosfera zbliża się do finału. Pan Zdzisław czeka na ostatnie słowo Komitetu, a Pan Mietek trzyma dłoń na pokrętle głośności.",
			"choices": [
				{
					"text": "Uściśnijcie sobie ręce – Komitet wpisze waszą zgodę na klatce jako wzór!",
					"tension": -18, "mood": 18, "susp": 0.0,
					"reply": "Panowie podają sobie ręce, a Pan Mietek dorzuca Komitetowi zapasowy bezpiecznik z szuflady!",
				},
				{
					"text": "Zostaw ich samych – najważniejsze, że przestali krzyczeć.",
					"tension": -4, "mood": 4, "susp": 0.0,
					"reply": "Rozchodzą się do mieszkań bez uścisku dłoni, ale spokój chwilowo wrócił.",
				},
			],
		},
	]


func _get_rival_stages() -> Array[Dictionary]:
	var special_opt: Dictionary
	match mediator_id:
		&"cousin":
			special_opt = {
				"text": "[Kuzyn] „Kolego z szesnastki, nie podkładaj świni – podzielmy dostawę uczciwie, inaczej na dzielnicy usłyszą o twoich przekrętach.”",
				"tension": -22, "mood": 24, "susp": 4.0, "rival": -10,
				"reply": "Rywal z Bloku 16 blednie i natychmiast spuszcza z tonu.",
			}
		&"grandma":
			special_opt = {
				"text": "[Babcia] „Pani Kierowniczko, my tu z Bloku 14 od lat porządku pilnujemy, a ten pan w dresie dopiero wczoraj się pojawił!”",
				"tension": -25, "mood": 26, "susp": 0.0, "rival": -12,
				"reply": "Kierowniczka kiwa głową z szacunkiem: „Prawda, Pani Babciu! Blok 14 ma pierwszeństwo!”",
			}
		_:
			special_opt = {
				"text": "[Komitet] „Mamy pełną dokumentację społeczną i poparcie mieszkańców – przestańcie bruździć!”",
				"tension": -18, "mood": 18, "susp": 0.0, "rival": -8,
				"reply": "Kierowniczka docenia zorganizowanie naszego Komitetu.",
			}
	return [
		{
			"speaker": "Rywal z Bloku 16",
			"text": "„Hej, Blok 14! Od dziś to nasz Komitet układa listę pod Spożywczym. Wasza piwnica to przeżytek!”",
			"choices": [
				special_opt,
				{
					"text": "Zaproponuj wspólny dyżur dwóch bloków bez awantury pod sklepem.",
					"tension": -16, "mood": 14, "susp": 0.0, "rival": -4,
					"reply": "Kierowniczka oddycha z ulgą, że pod sklepem nie wybuchnie bójka.",
				},
				{
					"text": "Rzuć ostrą groźbę i zepchnij Rywala ze schodków sklepu.",
					"tension": 22, "mood": -15, "susp": 10.0, "rival": 4,
					"reply": "Wybucha krzyki na cały chodnik – ludzie patrzą z niesmakiem!",
				},
			],
		},
		{
			"speaker": "Kierowniczka sklepu",
			"text": "„Panowie, jak mi zrobicie zamieszanie pod drzwiami, to zamknę sklep na remanent! Kto gwarantuje spokój?”",
			"choices": [
				{
					"text": "Gwarantujemy wzorowy porządek i pomoc przy rozładunku skrzynek.",
					"tension": -24, "mood": 26, "susp": 0.0, "rival": -10,
					"reply": "Kierowniczka uśmiecha się szeroko: „I to jest rozmowa! Blok 14 ma u mnie kredyt zaufania!”",
				},
				{
					"text": "Zrzuć całą winę na Blok 16 i odejdź z uniesioną głową.",
					"tension": 12, "mood": -10, "susp": 4.0, "rival": 6,
					"reply": "Rywal korzysta z okazji i szepcze coś kierowniczce do ucha...",
				},
			],
		},
	]


func _render_stage(last_reply: String = "") -> void:
	tension_bar.ratio = float(tension) / 100.0
	tension_bar.fill_color = Palette.PATIENCE_LOW if tension >= 60 else (Palette.PATIENCE_MID if tension >= 35 else Palette.PATIENCE_HIGH)
	mood_bar.ratio = float(mood) / 100.0
	mood_bar.fill_color = Palette.PATIENCE_HIGH if mood >= 60 else (Palette.PATIENCE_MID if mood >= 35 else Palette.PATIENCE_LOW)

	var mem := GameState.get_member(mediator_id)
	if mem != null:
		mediator_portrait.texture = load(mem.portrait_path) as Texture2D

	for mid in _mediator_buttons:
		var b: Button = _mediator_buttons[mid]
		b.disabled = started_dialogue or finished
		b.add_theme_color_override("font_color", Palette.NEON_YELLOW if mid == mediator_id else Palette.CREAM)

	for ch in choices_box.get_children():
		choices_box.remove_child(ch)
		ch.queue_free()

	if finished:
		return

	var stages := _get_stages()
	if stage_index >= stages.size():
		_conclude_conflict(last_reply)
		return

	var st := stages[stage_index]
	speaker_lbl.text = "%s  (Tura %d / %d)" % [st["speaker"], stage_index + 1, stages.size()]
	var body := ""
	if last_reply != "":
		body += "[color=#88d97c]%s[/color]\n\n" % last_reply
	body += st["text"]
	dialogue_lbl.text = body

	for choice in st["choices"]:
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 8)
		btn.text = "► " + choice["text"]
		btn.pressed.connect(_on_choice_picked.bind(choice))
		choices_box.add_child(btn)


func _on_choice_picked(choice: Dictionary) -> void:
	if finished:
		return
	started_dialogue = true
	tension = clampi(tension + int(choice.get("tension", 0)), 0, 100)
	mood = clampi(mood + int(choice.get("mood", 0)), 0, 100)
	extra_suspicion += float(choice.get("susp", 0.0))
	extra_rival_delta += int(choice.get("rival", 0))
	stage_index += 1
	_render_stage(choice.get("reply", ""))


func _conclude_conflict(last_reply: String) -> void:
	finished = true
	var victory := mood >= 55 and tension <= 55
	var headline := ""
	var trust_delta := 0
	var rival_delta := extra_rival_delta

	if mood >= 70 and tension <= 30:
		headline = "PEŁNA ZGODA NA KLATCE!"
		trust_delta = 16
		rival_delta -= 6
		GameState.relationships.change_member_trust(mediator_id, 8)
	elif victory:
		headline = "CHŁODNY KOMPROMIS OSIĄGNIĘTY."
		trust_delta = 10
		rival_delta -= 3
		GameState.relationships.change_member_trust(mediator_id, 4)
	else:
		headline = "AWANTURA! KTOŚ WEZWAŁ PATROL MO..."
		trust_delta = -10
		rival_delta += 6
		extra_suspicion += 10.0

	var details := {
		"trust_delta": trust_delta,
		"rival_delta": rival_delta,
		"suspicion_delta": extra_suspicion,
		"mediator": mediator_id,
	}
	var res := GameState.complete_active_mission(victory, headline, details)
	if scenario_id == &"rival_committee":
		GameState.relationships.change_npc_affinity(&"jadwiga", 10 if victory else -8, "Spór pod sklepem")
	else:
		GameState.relationships.change_npc_affinity(&"mietek", 8 if victory else -6, "Mediacja sąsiedzka")
		GameState.relationships.change_npc_affinity(&"zdzislaw", 8 if victory else -6, "Mediacja sąsiedzka")
	AudioManager.play_stamp()

	speaker_lbl.text = headline
	speaker_lbl.add_theme_color_override("font_color", Palette.PATIENCE_HIGH if victory else Palette.PATIENCE_LOW)
	var extra_goods := ("\nZdobyto: %s" % res["goods_note"]) if res.get("goods_note", "") != "" else ""
	var xp_list: Array = res.get("xp_notes", [])
	if not xp_list.is_empty():
		extra_goods += "\nDoświadczenie: %s" % ", ".join(xp_list)
	dialogue_lbl.text = "%s\n\n[b]Wynik rozmów:[/b] Zaufanie %+d (obecnie %d/100) · Podejrzenia %+d · Rywal %+d%s" % [
		last_reply,
		trust_delta,
		GameState.relationships.resident_trust,
		roundi(extra_suspicion),
		rival_delta,
		extra_goods,
	]

	var ret_btn := Button.new()
	ret_btn.custom_minimum_size = Vector2(0, 26)
	ret_btn.text = "WRÓĆ NA MAPĘ OSIEDLA >>"
	ThemeBuilder.style_primary_action_button(ret_btn)
	ret_btn.pressed.connect(func() -> void: GameManager.go_to_neighborhood_hub())
	choices_box.add_child(ret_btn)


func _on_back_pressed() -> void:
	if not started_dialogue or finished:
		if not finished:
			GameState.missions.active_mission = null
		GameManager.go_to_neighborhood_hub()
		return
	# Wyjście w środku sporu kończy porażką
	tension = 90
	mood = 20
	_conclude_conflict("Opuściłeś kłócących się sąsiadów bez rozwiązania sporu.")
