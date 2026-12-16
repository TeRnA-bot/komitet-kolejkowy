class_name CommitteeChronicle
extends RefCounted
## UZUPEŁNIENIE v0.9 – KRONIKA KOMITETU OSIEDLOWEGO (zeszyt przewodniczącego z 1984 roku).
## • Przechowuje chronologiczne, spersonalizowane wpisy z kampanii: misje, wyniki minigier,
##   zdobyte nagrody, audycje Radia Unitra (powiązane z lokacjami!), zakończenia dni i smaczki PRL.
## • Twarda kontrola unikalności po `id` — nigdy nie dubluje wpisu po wczytaniu zapisu.
## • Wykorzystuje wyłącznie rzeczywiste postacie uczestniczące w wydarzeniu!

const BASE_OCTOBER_DAY := 14 # Dzień 1 kampanii = 14 października 1984 r.

var entries: Array[Dictionary] = []
var _id_index: Dictionary = {} # String -> true (gwarancja braku duplikatów)


func reset() -> void:
	entries.clear()
	_id_index.clear()
	add_entry(
		"campaign_start_ch1_d1",
		1,
		&"milestone",
		"Założenie zeszytu Kroniki Komitetu",
		"Jesień 1984 r. Zwołano nieformalny Komitet Osiedlowy Bloku mieszkalnego nr 14. Winda znowu stoi, a spółdzielnia zapowiedziała kontrolę przed zimą. Zaczynamy notować wszystko czarno na białym.",
		["grandma", "uncle"],
		&"cellar_hq",
		{"chapter": 1},
		false
	)


static func format_date_1984(day_num: int) -> String:
	var day_of_year := BASE_OCTOBER_DAY + maxi(0, day_num - 1)
	if day_of_year <= 31:
		return "%02d.10.1984" % day_of_year
	var nov := day_of_year - 31
	if nov <= 30:
		return "%02d.11.1984" % nov
	return "%02d.12.1984" % clampi(nov - 30, 1, 31)


func has_entry(entry_id: String) -> bool:
	return _id_index.has(entry_id)


func add_entry(
	entry_id: String,
	day_num: int,
	event_type: StringName,
	title: String,
	text: String,
	member_ids: Array = [],
	location_id: StringName = &"",
	result_meta: Dictionary = {},
	is_humorous: bool = false
) -> bool:
	if entry_id == "" or _id_index.has(entry_id):
		return false
	var clean_members: Array[String] = []
	for m in member_ids:
		var ms := String(m)
		if ms != "" and not clean_members.has(ms):
			clean_members.append(ms)
	var item := {
		"id": entry_id,
		"date": format_date_1984(day_num),
		"day": day_num,
		"event_type": String(event_type),
		"title": title,
		"text": text,
		"member_ids": clean_members,
		"location_id": String(location_id),
		"result_meta": result_meta.duplicate(true),
		"is_humorous": is_humorous,
	}
	entries.append(item)
	_id_index[entry_id] = true
	return true


func get_entry_count() -> int:
	return entries.size()


func get_entries_filtered(filter_mode: StringName = &"all") -> Array[Dictionary]:
	if filter_mode == &"all":
		return entries.duplicate(true)
	var out: Array[Dictionary] = []
	for e in entries:
		var et := String(e.get("event_type", ""))
		if filter_mode == &"radio_intel" and et in ["radio", "investigation", "reward"]:
			out.append(e.duplicate(true))
		elif filter_mode == &"milestones" and et in ["milestone", "day_end", "mission", "minigame"]:
			out.append(e.duplicate(true))
	return out


func _format_crew(member_names: Array[String]) -> String:
	if member_names.is_empty():
		return "Ekipa Komitetu"
	if member_names.size() == 1:
		return member_names[0]
	if member_names.size() == 2:
		return "%s wraz z pomocą: %s" % [member_names[0], member_names[1]]
	return "%s, %s i %s" % [member_names[0], member_names[1], member_names[2]]


## Poprawna odmiana polskich czasowników dla realnego składu (zero form nijakich „Babcia zadbało”!).
static func _verb(member_names: Array[String], masc: String, fem: String, plural: String) -> String:
	if member_names.is_empty():
		return fem # "Ekipa Komitetu" -> rodzaj żeński!
	if member_names.size() >= 2:
		return plural
	var n := member_names[0].to_lower()
	if n.contains("babcia") or n.contains("halinka") or n.contains("jadwiga") or n.contains("ekipa"):
		return fem
	return masc


## Spersonalizowany wpis na podstawie RZECZYWISTYCH wyników i WYŁĄCZNIE obecnych członków!
func record_minigame_outcome(
	res: Dictionary,
	reward: Dictionary,
	day_num: int,
	chapter: int,
	member_ids: Array[String],
	member_names: Array[String]
) -> bool:
	var mg_id := String(res.get("minigame_id", "minigame"))
	var tier := int(res.get("tier", 1))
	var ok := bool(res.get("success", tier < 3))
	var score := int(res.get("score", 0))
	var crew_txt := _format_crew(member_names)
	var eid := "mg_%d_%d_%s" % [chapter, day_num, mg_id]
	var loc_id := _location_for_minigame(mg_id)
	var title := String(res.get("title", "Zadanie Komitetu"))
	var body := ""

	if not ok:
		match mg_id:
			"pipe_repair":
				body = "Dzień %d. Naprawa rury nie przebiegła zgodnie z planem. W piwnicy nadal kapie woda, a kartony trzeba było przenieść wyżej. %s %s, że jutro będzie lepiej." % [
					day_num, crew_txt, _verb(member_names, "zapewnia", "zapewnia", "zapewniają")
				]
			"meeting_seating":
				body = "Dzień %d. Zebranie skończyło się sporem przy stole, a Pan Zdzisław wyszedł przed głosowaniem. %s %s wniosek o lepsze przygotowanie kolejnego spotkania." % [
					day_num, crew_txt, _verb(member_names, "zapisał", "zapisała", "zapisali")
				]
			"wigry_investigation":
				body = "Dzień %d. %s %s zbyt mało pewnych tropów w sprawie roweru Wigry 3. Sprawa nie została zamknięta, lecz mieszkańcy nadal liczą na Komitet." % [
					day_num, crew_txt, _verb(member_names, "zebrał", "zebrała", "zebrali")
				]
			"coal_transport":
				body = "Dzień %d. Wózek z węglem ugrzązł w piwnicznym korytarzu — część opału rozsypała się na beton. %s %s korytarz przed kontrolą." % [
					day_num, crew_txt, _verb(member_names, "sprząta", "sprząta", "sprzątają")
				]
			"radio_unitra":
				body = "Dzień %d. W eterze słychać było tylko trzaski i szum. %s nie %s dziś odebrać lokalnego komunikatu z Radia Unitra." % [
					day_num, crew_txt, _verb(member_names, "zdołał", "zdołała", "zdołali")
				]
			_:
				body = "Dzień %d. %s nie %s pomyślnie zadania „%s” (%d pkt). Wyciągamy wnioski przed kolejnym dniem." % [
					day_num, crew_txt, _verb(member_names, "ukończył", "ukończyła", "ukończyli"), title, score
				]
	else:
		match mg_id:
			"pipe_repair":
				body = "Dzień %d. %s %s wyciek w piwnicy Bloku nr 14." % [
					day_num, crew_txt, _verb(member_names, "opanował", "opanowała", "opanowali")
				]
				if bool(reward.get("claimed", false)):
					body += " Pani Halinka, wdzięczna za pomoc, zaprosiła ekipę na domowy obiad. Podobno kompot wyszedł wyjątkowo udany."
			"meeting_seating":
				body = "Dzień %d. Zebranie odbyło się w zgodzie i bez kłótni przy stole — %s %s o spokojny przebieg rozmów. Komitet odnotował świetny wynik (%d pkt)." % [
					day_num, crew_txt, _verb(member_names, "zadbał", "zadbała", "zadbali"), score
				]
			"cargo_logistics":
				body = "Dzień %d. Towar na pace Żuka A07 ułożono sprawnie i bez strat (%d pkt). %s %s wysyłki pod sklep; kierowca mruczał pod nosem, ale dojechał na czas." % [
					day_num, score, crew_txt, _verb(member_names, "dopilnował", "dopilnowała", "dopilnowali")
				]
			"wigry_investigation":
				body = "Dzień %d. %s %s zagadkę zaginionego składaka Wigry 3. Pan Stefan nadal twierdzi, że od początku wiedział gdzie stał rower, choć nikt tego nie pamięta." % [
					day_num, crew_txt, _verb(member_names, "rozwikłał", "rozwikłała", "rozwikłali")
				]
			"coal_transport":
				body = "Dzień %d. %s %s worki z węglem krętymi korytarzami piwnicy wprost do składu opału. Kaloryfery przed zimą są bezpieczniejsze." % [
					day_num, crew_txt, _verb(member_names, "dowiózł", "dowiozła", "dowieźli")
				]
			"heating_control":
				body = "Dzień %d. %s %s ciśnienie i temperaturę w kotłowni. W pionach zaszumiała ciepła woda." % [
					day_num, crew_txt, _verb(member_names, "ustabilizował", "ustabilizowała", "ustabilizowali")
				]
			"ration_cards":
				body = "Dzień %d. %s %s ograniczone kartki żywnościowe między 5 rodzin Bloku nr 14. Tym razem nikt nie wyszedł z klatki z pretensjami." % [
					day_num, crew_txt, _verb(member_names, "rozdzielił", "rozdzieliła", "rozdzielili")
				]
			"post_office":
				body = "Dzień %d. %s %s Listonoszowi Markowi posortować stos przesyłek na Poczcie Osiedlowej — ważne awiza dotarły przed zamknięciem." % [
					day_num, crew_txt, _verb(member_names, "pomógł", "pomogła", "pomogli")
				]
			"inspection_audit":
				body = "Dzień %d. %s %s przegląd pomieszczeń przed inspekcją. Inspektor Krawczyk kiwał głową z zaskoczeniem nad porządkiem w Bloku nr 14." % [
					day_num, crew_txt, _verb(member_names, "przeszedł", "przeszła", "przeszli")
				]
			"radio_unitra":
				var bc_txt := String(res.get("broadcast_chronicle", ""))
				body = bc_txt if bc_txt != "" else ("Dzień %d. %s %s odbiornik Unitra Diora i %s ważne ogłoszenie lokalne." % [
					day_num, crew_txt, _verb(member_names, "nastroił", "nastroiła", "nastroili"), _verb(member_names, "zapisał", "zapisała", "zapisali")
				])
			_:
				body = "Dzień %d. %s %s „%s” wynikiem: %s (%d pkt)." % [
					day_num, crew_txt, _verb(member_names, "zakończył", "zakończyła", "zakończyli"), title, String(res.get("tier_label", "SUKCES")), score
				]
		if bool(reward.get("claimed", false)) and mg_id != "pipe_repair":
			body += " [BONUS: %s]" % String(reward.get("name", ""))

	var added := add_entry(
		eid,
		day_num,
		&"radio" if mg_id == "radio_unitra" else (&"investigation" if mg_id == "wigry_investigation" else &"minigame"),
		title,
		body,
		member_ids,
		loc_id,
		{"minigame_id": mg_id, "tier": tier, "score": score, "success": ok, "reward": String(reward.get("name", ""))},
		false
	)
	return added


## Powiązanie Radia Unitra i Kroniki (Sekcja 3 Uzupełnienia!): audycja daje wpis ze wskazówką i lokacją!
func record_radio_broadcast(broadcast: Dictionary, tier: int, day_num: int, chapter: int, member_ids: Array[String]) -> bool:
	var bid := String(broadcast.get("id", "bc"))
	var eid := "radio_%d_%d_%s" % [chapter, day_num, bid]
	var loc_id := StringName(String(broadcast.get("location_id", "kiosk")))
	var title := "Nasłuch Radia Unitra: %s" % String(broadcast.get("title", "Komunikat"))
	var text := ""
	if tier <= 1:
		text = "Dzień %d. %s" % [day_num, String(broadcast.get("chronicle_full", broadcast.get("text", "")))]
	elif tier == 2:
		text = "Dzień %d. Przez trzaski w odbiorniku Unitra udało się zapisać fragment: „%s”" % [
			day_num, String(broadcast.get("chronicle_partial", "…planowane utrudnienia na osiedlu…"))
		]
	else:
		text = "Dzień %d. Próba odbioru audycji na skali UKF zakończyła się szumem — nie udało się odczytać komunikatu." % day_num
	return add_entry(
		eid,
		day_num,
		&"radio",
		title,
		text,
		member_ids,
		loc_id,
		{"broadcast_id": bid, "tier": tier, "hint_flag": String(broadcast.get("unlock_flag", ""))},
		bool(broadcast.get("humorous", false))
	)


func record_dinner_event(day_num: int, chapter: int, rested_member_name: String, member_id: String) -> bool:
	var verb_rest := _verb([rested_member_name], "odzyskał", "odzyskała", "odzyskali")
	return add_entry(
		"dinner_halinka_%d_%d" % [chapter, day_num],
		day_num,
		&"reward",
		"Domowy obiad u Pani Halinki",
		"Dzień %d. Pani Halinka przekazała, że obiad jest gotowy. Członkowie Komitetu nie zgłosili sprzeciwu! %s %s pełnię sił, a kompot wiśniowy podniósł morale całego Bloku nr 14." % [day_num, rested_member_name, verb_rest],
		[member_id] if member_id != "" else ["grandma"],
		&"block_flats",
		{"kind": "halinka_dinner"},
		true
	)


func record_day_summary(day_num: int, chapter: int, trust: int, building_cond: int, suspicion: int, story_flags: Dictionary) -> void:
	add_entry(
		"day_end_%d_%d" % [chapter, day_num],
		day_num,
		&"day_end",
		"Podsumowanie Dnia %d" % day_num,
		"Dzień %d zamknięty. Stan Techniczny Bloku nr 14: %d/100, Zaufanie mieszkańców: %d/100, Podejrzenia: %d%%." % [
			day_num, building_cond, trust, suspicion
		],
		[],
		&"cellar_hq",
		{"trust": trust, "building": building_cond, "suspicion": suspicion},
		false
	)
	# Kontekstowy smaczek humorystyczny PRL (tylko gdy pasuje do stanu osiedla, zero nieodpowiednich momentów!)
	if day_num == 2 and not bool(story_flags.get(&"elevator_fixed", false)):
		add_entry(
			"humor_elevator_d2",
			day_num,
			&"humor",
			"Dopisek na marginesie (Winda)",
			"Wujek zapewnia, że winda w Bloku nr 14 w zasadzie działa. Mieszkańcy proszą o wyjaśnienie, dlaczego nadal nie jeździ.",
			["uncle"],
			&"block_flats",
			{},
			true
		)
	elif day_num == 3:
		add_entry(
			"humor_mietek_door_d3",
			day_num,
			&"humor",
			"Notatka z klatki schodowej",
			"Komitet odnotował, że Pan Mietek ponownie obiecał wyregulować drzwi do piwnicy. Termin realizacji pozostaje nieznany.",
			[],
			&"repair_point",
			{},
			true
		)
	elif day_num == 5 and trust >= 50:
		add_entry(
			"humor_meeting_key_d5",
			day_num,
			&"humor",
			"Zapisek z sali świetlicowej",
			"Wieczorne narady rozpoczęto z piętnastominutowym opóźnieniem, ponieważ nie było wiadomo, kto posiada klucz do sali.",
			["grandma"],
			&"cellar_hq",
			{},
			true
		)


static func _location_for_minigame(mg_id: String) -> StringName:
	match mg_id:
		"pipe_repair", "meeting_seating", "coal_transport": return &"cellar_hq"
		"heating_control": return &"boiler_house"
		"cargo_logistics": return &"grocery_shop"
		"wigry_investigation": return &"courtyard"
		"radio_unitra": return &"kiosk"
		"post_office": return &"post_office"
		"ration_cards", "inspection_audit": return &"housing_admin"
		"pewex_budget": return &"pewex"
	return &"block_flats"


func to_dict() -> Dictionary:
	return {"entries": entries.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	entries.clear()
	_id_index.clear()
	var saved = d.get("entries", [])
	if saved is Array:
		for item in saved:
			if item is Dictionary:
				var eid := String((item as Dictionary).get("id", ""))
				if eid != "" and not _id_index.has(eid):
					entries.append((item as Dictionary).duplicate(true))
					_id_index[eid] = true
	if entries.is_empty():
		reset()
