class_name RandomEventSystem
extends RefCounted
## System wydarzeń fabularnych (3 decyzje z realnymi konsekwencjami)
## oraz decyzji lokacyjnych v0.4 (zastępujących puste klik-zadania).
## Wydarzenia są widoczne na mapie 1280×720, wpływają na Stan Techniczny Budynku,
## Zaufanie, Podejrzenia, wpływy Bloku nr 16 oraz relacje 8 mieszkańców.

const EVENTS_CATALOG := {
	&"day1_cellar_door": {
		"id": &"day1_cellar_door",
		"type": &"breakdown",
		"severity": &"high",
		"title": "Uszkodzone drzwi do piwnicy",
		"description": "Nad ranem lokatorzy zauważyli wyłamany zamek w drzwiach wejściowych do piwnicy Bloku nr 14. W środku stoi nasz powielacz i zapasy!",
		"location_id": &"cellar_hq",
		"resident_id": &"kazimierz",
		"needs_reaction": true,
		"choices": [
			{
				"label": "Zorganizuj natychmiastową naprawę zamka (-1 Część, -1 AP)",
				"ap_cost": 1,
				"cost_key": "parts",
				"cost_amount": 1,
				"building_delta": 8,
				"trust_delta": 7,
				"rival_delta": -4,
				"suspicion_delta": -3.0,
				"resident_id": &"kazimierz",
				"resident_delta": 10,
				"flag": &"cellar_door_repaired",
				"result_text": "Wujek z Dozorcą Kazimierzem wstawili solidny rygiel (+8 Stan Techniczny, +7 Zaufania, Dozorca +10).",
			},
			{
				"label": "Porozmawiaj z Dozorcą Kazimierzem i załóż dyżur sąsiedzki (-1 AP)",
				"ap_cost": 1,
				"cost_key": "",
				"cost_amount": 0,
				"building_delta": 3,
				"trust_delta": 5,
				"rival_delta": -2,
				"suspicion_delta": 2.0,
				"resident_id": &"kazimierz",
				"resident_delta": 6,
				"flag": &"cellar_watch_set",
				"result_text": "Dozorca Kazimierz docenił współpracę i wystawił kłódkę zapasową (+3 Stan Techniczny, +5 Zaufania).",
			},
			{
				"label": "Zostaw sprawę bez reakcji (0 AP — ryzyko szkód!)",
				"ap_cost": 0,
				"is_dismiss": true,
				"cost_key": "",
				"cost_amount": 0,
				"building_delta": -8,
				"trust_delta": -7,
				"rival_delta": 6,
				"suspicion_delta": 6.0,
				"resident_id": &"kazimierz",
				"resident_delta": -10,
				"flag": &"cellar_door_ignored",
				"result_text": "Przeciąg i nieproszeni goście w piwnicy wywołały złość lokatorów (-8 Stan Techniczny, -7 Zaufania, +6 Podejrzeń).",
			},
		],
		"ignore_trust": -7,
		"ignore_rival": 6,
		"ignore_building": -8,
		"ignore_suspicion": 6.0,
		"ignore_text": "Nie naprawiono drzwi piwnicy Bloku nr 14 (-8 Stan Techniczny, -7 Zaufania).",
	},
	&"day2_pipes_leak": {
		"id": &"day2_pipes_leak",
		"type": &"breakdown",
		"severity": &"high",
		"title": "Przeciek na korytarzu przy Suszarni",
		"description": "Po nocnym deszczu wilgoć przebiła przez nieszczelny wywietrznik przy Bloku nr 14. Lokatorzy obawiają się grzyba przed zimą.",
		"location_id": &"block_flats",
		"resident_id": &"halinka",
		"needs_reaction": true,
		"choices": [
			{
				"label": "Uszczelnij wywietrznik papą i zaprawą (-1 Materiał, -1 AP)",
				"ap_cost": 1,
				"cost_key": "materials",
				"cost_amount": 1,
				"building_delta": 9,
				"trust_delta": 8,
				"rival_delta": -3,
				"suspicion_delta": 0.0,
				"resident_id": &"halinka",
				"resident_delta": 8,
				"flag": &"vent_sealed",
				"result_text": "Pani Halinka chwali szybkie działanie Komitetu (+9 Stan Techniczny, +8 Zaufania).",
			},
			{
				"label": "Złóż oficjalne pismo w Administracji spółdzielni (-1 AP)",
				"ap_cost": 1,
				"cost_key": "",
				"cost_amount": 0,
				"building_delta": 3,
				"trust_delta": 3,
				"rival_delta": 0,
				"suspicion_delta": -5.0,
				"resident_id": &"krawczyk",
				"resident_delta": 7,
				"flag": &"vent_reported",
				"result_text": "Inspektor Krawczyk wpisał naszą dbałość do akt (-5 Podejrzeń, Inspektor +7, +3 Stan Techniczny).",
			},
			{
				"label": "Zostaw wilgoć — zajmiemy się tym po zimie (0 AP)",
				"ap_cost": 0,
				"is_dismiss": true,
				"cost_key": "",
				"cost_amount": 0,
				"building_delta": -9,
				"trust_delta": -7,
				"rival_delta": 5,
				"suspicion_delta": 0.0,
				"resident_id": &"halinka",
				"resident_delta": -8,
				"flag": &"vent_ignored",
				"result_text": "Tynk na klatce zaczyna odpadać, a Pani Halinka jest zawiedziona (-9 Stan Techniczny, -7 Zaufania).",
			},
		],
		"ignore_trust": -7,
		"ignore_rival": 5,
		"ignore_building": -9,
		"ignore_text": "Wilgoć zniszczyła tynk w korytarzu Bloku nr 14 (-9 Stan Techniczny, -7 Zaufania).",
	},
	&"day3_rival_poach": {
		"id": &"day3_rival_poach",
		"type": &"rival",
		"severity": &"high",
		"title": "Blok nr 16 podkupuje fachowca z Warsztatu",
		"description": "Komitet z Bloku nr 16 zaproponował Panu Mietkowi paczkę kawy za wyłączność na naprawę ich grzejników.",
		"location_id": &"rival_block",
		"resident_id": &"mietek",
		"needs_reaction": true,
		"choices": [
			{
				"label": "Przebij ofertę sąsiedzką kolacją i zapasem (-1 Szynka, -1 AP)",
				"ap_cost": 1,
				"cost_key": "meat",
				"cost_amount": 1,
				"building_delta": 4,
				"trust_delta": 7,
				"rival_delta": -10,
				"suspicion_delta": 0.0,
				"resident_id": &"mietek",
				"resident_delta": 14,
				"flag": &"mietek_loyal",
				"result_text": "Pan Mietek odmówił Blokowi nr 16 i zostaje po naszej stronie (Mietek +14, Rywal -10, +4 Stan Tech.).",
			},
			{
				"label": "Zaproponuj obu blokom wspólny grafik dyżurów (-1 AP)",
				"ap_cost": 1,
				"cost_key": "",
				"cost_amount": 0,
				"building_delta": 2,
				"trust_delta": 5,
				"rival_delta": -4,
				"suspicion_delta": -4.0,
				"resident_id": &"mietek",
				"resident_delta": 6,
				"flag": &"shared_mechanic",
				"result_text": "Spokojny układ zyskał szacunek na osiedlu (-4 Podejrzeń, +5 Zaufania, Rywal -4).",
			},
			{
				"label": "Zignoruj intrygi Bloku nr 16 (0 AP)",
				"ap_cost": 0,
				"is_dismiss": true,
				"cost_key": "",
				"cost_amount": 0,
				"building_delta": -4,
				"trust_delta": -6,
				"rival_delta": 12,
				"suspicion_delta": 0.0,
				"resident_id": &"mietek",
				"resident_delta": -8,
				"result_text": "Blok nr 16 zyskał wpływy u fachowców (Rywal +12, Zaufanie -6, Stan Techniczny -4).",
			},
		],
		"ignore_trust": -6,
		"ignore_rival": 12,
		"ignore_building": -4,
		"ignore_text": "Blok nr 16 przejął inicjatywę w Warsztacie (Rywal +12, Zaufanie -6).",
	},
	&"day4_missing_bike": {
		"id": &"day4_missing_bike",
		"type": &"lost_item",
		"severity": &"medium",
		"title": "Plotki przy Kiosku Ruchu o rowerze",
		"description": "Pod Kioskiem Ruchu rozniosła się plotka, że to chłopaki z naszego bloku rozkręcają rowery na części. Pan Stefan radzi szybko zareagować.",
		"location_id": &"kiosk",
		"resident_id": &"stefan",
		"needs_reaction": true,
		"choices": [
			{
				"label": "Wyjaśnij sprawę u Pana Stefana i poproś o wsparcie (-1 AP)",
				"ap_cost": 1,
				"cost_key": "",
				"cost_amount": 0,
				"building_delta": 0,
				"trust_delta": 8,
				"rival_delta": -6,
				"suspicion_delta": -6.0,
				"resident_id": &"stefan",
				"resident_delta": 10,
				"flag": &"kiosk_rumor_cleared",
				"result_text": "Pan Stefan uciął plotki jednym zdaniem (+8 Zaufania, -6 Podejrzeń, Pan Stefan +10).",
			},
			{
				"label": "Daj Listonoszowi Markowi ogłoszenie na cztery klatki (-1 Materiał, -1 AP)",
				"ap_cost": 1,
				"cost_key": "materials",
				"cost_amount": 1,
				"building_delta": 2,
				"trust_delta": 10,
				"rival_delta": -8,
				"suspicion_delta": 0.0,
				"resident_id": &"marek",
				"resident_delta": 10,
				"flag": &"poster_distributed",
				"result_text": "Odręczne ogłoszenia uspokoiły całe osiedle (+10 Zaufania, Rywal -8, Listonosz Marek +10).",
			},
			{
				"label": "Nie reaguj na plotki spod kiosku (0 AP)",
				"ap_cost": 0,
				"is_dismiss": true,
				"cost_key": "",
				"cost_amount": 0,
				"building_delta": 0,
				"trust_delta": -7,
				"rival_delta": 7,
				"suspicion_delta": 5.0,
				"resident_id": &"stefan",
				"resident_delta": -6,
				"result_text": "Plotki zepsuły opinię o Komitecie Bloku nr 14 (-7 Zaufania, +5 Podejrzeń, Rywal +7).",
			},
		],
		"ignore_trust": -7,
		"ignore_rival": 7,
		"ignore_building": 0,
		"ignore_suspicion": 5.0,
		"ignore_text": "Plotki przy Kiosku Ruchu nadszarpnęły reputację Komitetu (-7 Zaufania).",
	},
	&"day5_star_delivery": {
		"id": &"day5_star_delivery",
		"type": &"delivery",
		"severity": &"high",
		"title": "Rozładunek ciężarówki Star 200 w ulewie",
		"description": "Pod Sklep mięsny podjechał Star 200 z dodatkową partią towaru, ale kierowca szuka rąk do rozładunku skrzyń zanim zmokną.",
		"location_id": &"butcher_shop",
		"resident_id": &"jadwiga",
		"needs_reaction": true,
		"choices": [
			{
				"label": "Pomóż rozładować skrzynie z Kierowniczką Jadwigą (-1 AP)",
				"ap_cost": 1,
				"cost_key": "",
				"cost_amount": 0,
				"reward_key": "meat",
				"reward_amount": 2,
				"building_delta": 0,
				"trust_delta": 7,
				"rival_delta": -6,
				"suspicion_delta": 2.0,
				"resident_id": &"jadwiga",
				"resident_delta": 12,
				"flag": &"star_unloaded",
				"result_text": "Kierowniczka Jadwiga odwdzięczyła się dodatkową porcją (+2 Szynki, +7 Zaufania, Jadwiga +12).",
			},
			{
				"label": "Zabezpiecz plandeką magazyn i weź części ze skrzyni (-1 AP)",
				"ap_cost": 1,
				"cost_key": "",
				"cost_amount": 0,
				"reward_key": "parts",
				"reward_amount": 2,
				"building_delta": 4,
				"trust_delta": 4,
				"rival_delta": -3,
				"suspicion_delta": 4.0,
				"resident_id": &"jadwiga",
				"resident_delta": 5,
				"result_text": "Kierowca Stara podarował nam zapasowe części z paki (+2 Części, +4 Stan Techniczny, +4 Podejrzeń).",
			},
			{
				"label": "Zostaw rozładunek Blokowi nr 16 (0 AP)",
				"ap_cost": 0,
				"is_dismiss": true,
				"cost_key": "",
				"cost_amount": 0,
				"building_delta": 0,
				"trust_delta": -5,
				"rival_delta": 9,
				"suspicion_delta": 0.0,
				"resident_id": &"jadwiga",
				"resident_delta": -8,
				"result_text": "Sąsiedzi z Bloku nr 16 rozładowali Stara i zgarnęli sympatię sklepu (Rywal +9, Jadwiga -8).",
			},
		],
		"ignore_trust": -5,
		"ignore_rival": 9,
		"ignore_building": 0,
		"ignore_text": "Blok nr 16 przejął pomoc przy dostawie ze Stara 200 (Rywal +9).",
	},
	&"day6_admin_check": {
		"id": &"day6_admin_check",
		"type": &"inspection",
		"severity": &"high",
		"title": "Zapowiedź obchodu Inspektora Krawczyka",
		"description": "Inspektor z Administracji spółdzielni mieszkaniowej sprawdza dokumentację techniczną i porządek klatek przed oceną końcową Bloku nr 14.",
		"location_id": &"housing_admin",
		"resident_id": &"krawczyk",
		"needs_reaction": true,
		"choices": [
			{
				"label": "Przedstaw wykaz napraw i posprzątaj piwnicę (-1 Materiał, -1 AP)",
				"ap_cost": 1,
				"cost_key": "materials",
				"cost_amount": 1,
				"building_delta": 8,
				"trust_delta": 6,
				"rival_delta": -4,
				"suspicion_delta": -12.0,
				"resident_id": &"krawczyk",
				"resident_delta": 14,
				"flag": &"pre_inspection_clean",
				"result_text": "Inspektor Krawczyk pochwalił porządek (+8 Stan Techniczny, -12 Podejrzeń, Inspektor +14).",
			},
			{
				"label": "Poproś Dozorcę Kazimierza o oprowadzenie i kawę (-1 Mąka/kawa, -1 AP)",
				"ap_cost": 1,
				"cost_key": "flour",
				"cost_amount": 1,
				"building_delta": 3,
				"trust_delta": 4,
				"rival_delta": -2,
				"suspicion_delta": -10.0,
				"resident_id": &"krawczyk",
				"resident_delta": 9,
				"result_text": "Rozmowa przy ciepłej kawie złagodziła ton kontroli (-10 Podejrzeń, Inspektor +9).",
			},
			{
				"label": "Zignoruj wezwanie przed kontrolą (0 AP)",
				"ap_cost": 0,
				"is_dismiss": true,
				"cost_key": "",
				"cost_amount": 0,
				"building_delta": -8,
				"trust_delta": -6,
				"rival_delta": 7,
				"suspicion_delta": 12.0,
				"resident_id": &"krawczyk",
				"resident_delta": -12,
				"result_text": "Inspektor wpisał uwagę o braku współpracy (+12 Podejrzeń, -8 Stan Tech., Inspektor -12).",
			},
		],
		"ignore_trust": -6,
		"ignore_rival": 7,
		"ignore_building": -8,
		"ignore_suspicion": 12.0,
		"ignore_text": "Brak przygotowania na obchód Inspektora (+12 Podejrzeń, -8 Stan Techniczny).",
	},
	&"day7_final_vote": {
		"id": &"day7_final_vote",
		"type": &"conflict",
		"severity": &"high",
		"title": "Przedzimowe zebranie mieszkańców czterech bloków",
		"description": "Na Podwórku i trzepaku zbierają się lokatorzy z Bloków 14, 16, 18 i 20 przed oceną gotowości osiedla do zimy 1984.",
		"location_id": &"courtyard",
		"resident_id": &"halinka",
		"needs_reaction": true,
		"choices": [
			{
				"label": "Rozdaj ciepłą herbatę i kanapki z zapasów (-1 Szynka, -1 AP)",
				"ap_cost": 1,
				"cost_key": "meat",
				"cost_amount": 1,
				"building_delta": 4,
				"trust_delta": 12,
				"rival_delta": -10,
				"suspicion_delta": -4.0,
				"resident_id": &"halinka",
				"resident_delta": 10,
				"result_text": "Mieszkańcy nagrodzili nasz Komitet oklaskami (+12 Zaufania, Rywal -10, +4 Stan Tech.).",
			},
			{
				"label": "Wygłoś raport techniczny o naprawach Bloku nr 14 (-1 AP)",
				"ap_cost": 1,
				"cost_key": "",
				"cost_amount": 0,
				"building_delta": 6,
				"trust_delta": 8,
				"rival_delta": -6,
				"suspicion_delta": -6.0,
				"resident_id": &"kazimierz",
				"resident_delta": 8,
				"result_text": "Rzeczowy raport przekonał lokatorów z sąsiednich bloków (+8 Zaufania, +6 Stan Tech., -6 Podejrzeń).",
			},
			{
				"label": "Oddaj głos Blokowi nr 16 (0 AP)",
				"ap_cost": 0,
				"is_dismiss": true,
				"cost_key": "",
				"cost_amount": 0,
				"building_delta": -4,
				"trust_delta": -6,
				"rival_delta": 9,
				"suspicion_delta": 0.0,
				"resident_id": &"halinka",
				"resident_delta": -6,
				"result_text": "Blok nr 16 przejął megafon na podwórku (Rywal +9, Zaufanie -6).",
			},
		],
		"ignore_trust": -6,
		"ignore_rival": 9,
		"ignore_building": -4,
		"ignore_text": "Blok nr 16 przejął głos na przedzimowym zebraniu (Rywal +9).",
	},
}

## Decyzje lokacyjne (zastępują puste klik-zadania! Każda ma koszt, wymianę, ryzyko lub wpływ na relację).
const LOCATION_DECISIONS := {
	&"repair_point": {
		"prompt": "Pan Mietek w Warsztacie naprawczym może pomóc z częściami lub sprzętem — na jakich warunkach?",
		"resident_id": &"mietek",
		"choices": [
			{
				"label": "Wymień 1× Mąkę/kawę na 2× Części zamienne (-1 AP)",
				"cost_key": "flour", "cost_amount": 1,
				"reward_key": "parts", "reward_amount": 2,
				"discount_resident": &"mietek", "discount_threshold": 65,
				"building_delta": 2, "trust_delta": 2, "suspicion_delta": 0.0,
				"resident_id": &"mietek", "resident_delta": 6,
				"result": "Pan Mietek dobrał solidne bezpieczniki i uszczelki (+2 Części, +2 Stan Tech., Mietek +6).",
			},
			{
				"label": "Pomóż mu w remoncie warsztatu w zamian za 2× Materiały (-1 AP)",
				"cost_key": "", "cost_amount": 0,
				"reward_key": "materials", "reward_amount": 2,
				"building_delta": 4, "trust_delta": 3, "suspicion_delta": 2.0,
				"resident_id": &"mietek", "resident_delta": 8,
				"result": "Wspólna praca przy imadle dała zapas listew i zaprawy (+2 Materiały, +4 Stan Tech., Mietek +8).",
			},
		],
	},
	&"garages": {
		"prompt": "Pan Zdzisław grzebie przy Maluchu w boksie nr 3. Co proponujesz?",
		"resident_id": &"zdzislaw",
		"choices": [
			{
				"label": "Kup spod ręki komplet uszczelek za 1× Szynkę (+2 Części, -1 AP)",
				"cost_key": "meat", "cost_amount": 1,
				"reward_key": "parts", "reward_amount": 2,
				"discount_resident": &"zdzislaw", "discount_threshold": 65,
				"building_delta": 2, "trust_delta": 0, "suspicion_delta": 4.0,
				"resident_id": &"zdzislaw", "resident_delta": 8,
				"result": "Zdzisław sięgnął głęboko na półkę boksu (+2 Części, Zdzisław +8).",
			},
			{
				"label": "Pomóż mu wyregulować gaźnik Malucha (-1 AP)",
				"cost_key": "", "cost_amount": 0,
				"reward_key": "parts", "reward_amount": 1,
				"building_delta": 0, "trust_delta": 4, "suspicion_delta": 0.0,
				"resident_id": &"zdzislaw", "resident_delta": 10,
				"result": "Maluch odpalił od pierwszego! Zdzisław dorzucił klucz i bezpiecznik (+1 Część, Zdzisław +10).",
			},
		],
	},
	&"boiler_house": {
		"prompt": "W Węźle cieplnym – kotłowni słychać stukot rur. Jak reaguje Komitet?",
		"resident_id": &"kazimierz",
		"choices": [
			{
				"label": "Przeprowadź przegląd zaworów i odpowietrzenie (-1 Część, -1 AP)",
				"cost_key": "parts", "cost_amount": 1,
				"reward_key": "", "reward_amount": 0,
				"building_delta": 10, "trust_delta": 6, "suspicion_delta": -2.0,
				"resident_id": &"kazimierz", "resident_delta": 8,
				"result": "Ciśnienie w kotłowni wzrosło — grzejniki w Bloku nr 14 są wyraźnie cieplejsze (+10 Stan Tech., +6 Zaufania).",
			},
			{
				"label": "Zabezpiecz drzwi i rury otuliną (-1 Materiał, -1 AP)",
				"cost_key": "materials", "cost_amount": 1,
				"reward_key": "", "reward_amount": 0,
				"building_delta": 8, "trust_delta": 5, "suspicion_delta": 0.0,
				"resident_id": &"kazimierz", "resident_delta": 6,
				"result": "Mniej ciepła ucieka na korytarz (+8 Stan Techniczny, +5 Zaufania).",
			},
		],
	},
	&"kiosk": {
		"prompt": "Pan Stefan kupuje gazetę pod Kioskiem Ruchu i zna wszystkie plotki osiedla.",
		"resident_id": &"stefan",
		"choices": [
			{
				"label": "Porozmawiaj z Panem Stefanem i wycisz plotki (-1 AP)",
				"cost_key": "", "cost_amount": 0,
				"reward_key": "", "reward_amount": 0,
				"building_delta": 0, "trust_delta": 5, "suspicion_delta": -8.0,
				"resident_id": &"stefan", "resident_delta": 7,
				"result": "Spokojna rozmowa przy kiosku ostudziła podejrzenia (-8 Podejrzeń, +5 Zaufania, Stefan +7).",
			},
			{
				"label": "Zdobądź przydziałową gazetę i rozpytaj o ruchy Bloku nr 16 (-1 AP)",
				"cost_key": "", "cost_amount": 0,
				"reward_key": "", "reward_amount": 0,
				"building_delta": 0, "trust_delta": 3, "rival_delta": -6, "suspicion_delta": 3.0,
				"resident_id": &"stefan", "resident_delta": 4,
				"result": "Znasz jutrzejsze plany Bloku nr 16 (Rywal -6, +3 Zaufania, +3 Podejrzeń).",
			},
		],
	},
	&"bakery": {
		"prompt": "W Piekarni pachnie świeżym chlebem, ale kolejka gęstnieje.",
		"resident_id": &"jadwiga",
		"choices": [
			{
				"label": "Wymień 1× Materiał remontowy na 2× Mąkę i pieczywo (-1 AP)",
				"cost_key": "materials", "cost_amount": 1,
				"reward_key": "flour", "reward_amount": 2,
				"building_delta": 0, "trust_delta": 3, "suspicion_delta": 2.0,
				"resident_id": &"jadwiga", "resident_delta": 5,
				"result": "Piekarz podziękował za klej do kafelków i oddał dwa worki mąki (+2 Mąka i kawa).",
			},
			{
				"label": "Zanieś ciepły chleb starszym lokatorom z Bloku nr 14 (-1 Mąka, -1 AP)",
				"cost_key": "flour", "cost_amount": 1,
				"reward_key": "", "reward_amount": 0,
				"building_delta": 0, "trust_delta": 10, "rival_delta": -4, "suspicion_delta": -4.0,
				"resident_id": &"halinka", "resident_delta": 9,
				"result": "Sąsiedzi są wzruszeni pomocą przed zimą (+10 Zaufania, -4 Podejrzeń, Pani Halinka +9).",
			},
		],
	},
	&"milk_bar": {
		"prompt": "W Barze mlecznym „Społem” gra cicho radio Unitra, a przy stoliku siedzą lokatorzy.",
		"resident_id": &"stefan",
		"choices": [
			{
				"label": "Postaw gorącą zupę i herbatę członkom Komitetu (-1 Mąka, -1 AP)",
				"cost_key": "flour", "cost_amount": 1,
				"reward_key": "", "reward_amount": 0,
				"thermos_delta": 2,
				"building_delta": 0, "trust_delta": 6, "suspicion_delta": -3.0,
				"resident_id": &"stefan", "resident_delta": 6,
				"result": "W Barze mlecznym napełniono 2 termosy i poprawiono nastroje (+2 Termosy, +6 Zaufania).",
			},
			{
				"label": "Porozmawiaj z gośćmi z Bloków nr 18 i 20 (-1 AP)",
				"cost_key": "", "cost_amount": 0,
				"reward_key": "", "reward_amount": 0,
				"building_delta": 0, "trust_delta": 5, "rival_delta": -5, "suspicion_delta": 0.0,
				"resident_id": &"stefan", "resident_delta": 5,
				"result": "Dobra opinia o Komitecie Bloku nr 14 niesie się po osiedlu (+5 Zaufania, Rywal -5).",
			},
		],
	},
	&"bottle_return": {
		"prompt": "W Punkcie skupu butelek stoją skrzynki po mleku i piwie — można wymienić szkło na materiały.",
		"resident_id": &"zdzislaw",
		"choices": [
			{
				"label": "Zorganizuj zbiórkę szkła z piwnicy (+2 Materiały, +2 Podejrzeń, -1 AP)",
				"cost_key": "", "cost_amount": 0,
				"reward_key": "materials", "reward_amount": 2,
				"building_delta": 3, "trust_delta": 3, "suspicion_delta": 2.0,
				"resident_id": &"kazimierz", "resident_delta": 5,
				"result": "Korytarz piwnicy jest czystszy, a ze skupu przywieziono materiały (+2 Materiały, +3 Stan Tech.).",
			},
			{
				"label": "Wymień 1× Materiał na 1× Mąkę/kawę i 1× Część (-1 AP)",
				"cost_key": "materials", "cost_amount": 1,
				"reward_key": "parts", "reward_amount": 1,
				"extra_reward_key": "flour", "extra_reward_amount": 1,
				"building_delta": 0, "trust_delta": 2, "suspicion_delta": 3.0,
				"resident_id": &"zdzislaw", "resident_delta": 4,
				"result": "Barter w skupie dał mąkę i potrzebne części (+1 Część, +1 Mąka i kawa, +3 Podejrzeń).",
			},
		],
	},
	&"post_office": {
		"prompt": "Listonosz Marek sortuje listy na Poczcie osiedlowej i zna bieżące pisma spółdzielni.",
		"resident_id": &"marek",
		"choices": [
			{
				"label": "Pomóż mu roznosić awiza w Bloku nr 14 (-1 AP)",
				"cost_key": "", "cost_amount": 0,
				"reward_key": "", "reward_amount": 0,
				"building_delta": 2, "trust_delta": 6, "suspicion_delta": -6.0,
				"resident_id": &"marek", "resident_delta": 12,
				"result": "Marek w podzięce zdradził uwagi spółdzielni (-6 Podejrzeń, +6 Zaufania, Marek +12).",
			},
			{
				"label": "Wyślij oficjalny wniosek o przydział materiałów (-1 AP)",
				"cost_key": "", "cost_amount": 0,
				"reward_key": "materials", "reward_amount": 1,
				"building_delta": 3, "trust_delta": 2, "suspicion_delta": -4.0,
				"resident_id": &"krawczyk", "resident_delta": 6,
				"result": "Urzędowa droga działa powoli, ale budzi zaufanie (+1 Materiał, +3 Stan Tech., Inspektor +6).",
			},
		],
	},
	&"housing_admin": {
		"prompt": "W Administracji spółdzielni mieszkaniowej urzęduje Inspektor Krawczyk.",
		"resident_id": &"krawczyk",
		"choices": [
			{
				"label": "Złóż raport z wykonanych prac w Bloku nr 14 (-1 AP)",
				"cost_key": "", "cost_amount": 0,
				"reward_key": "", "reward_amount": 0,
				"building_delta": 4, "trust_delta": 4, "suspicion_delta": -10.0,
				"resident_id": &"krawczyk", "resident_delta": 10,
				"result": "Inspektor Krawczyk odnotował postępy przed zimą (-10 Podejrzeń, +4 Stan Tech., Inspektor +10).",
			},
			{
				"label": "Upomnij się stanowczo o zaległy przydział części (-1 AP)",
				"cost_key": "", "cost_amount": 0,
				"reward_key": "parts", "reward_amount": 2,
				"building_delta": 0, "trust_delta": 3, "suspicion_delta": 6.0,
				"resident_id": &"krawczyk", "resident_delta": -4,
				"result": "Magazynier wydał 2 części z niechęcią (+2 Części, +6 Podejrzeń, Inspektor -4).",
			},
		],
	},
	&"pharmacy": {
		"prompt": "W Aptece osiedlowej przed zimą rośnie kolejka po witaminy i krople.",
		"resident_id": &"halinka",
		"choices": [
			{
				"label": "Odbierz leki dla starszych sąsiadów Bloku nr 14 (-1 AP)",
				"cost_key": "", "cost_amount": 0,
				"reward_key": "", "reward_amount": 0,
				"building_delta": 0, "trust_delta": 8, "suspicion_delta": -3.0,
				"resident_id": &"halinka", "resident_delta": 9,
				"result": "Pani Halinka i emeryci dziękują za sąsiedzką opiekę (+8 Zaufania, -3 Podejrzeń, Halinka +9).",
			},
		],
	},
	&"clinic": {
		"prompt": "W Przychodni rejonowej panuje jesienny sezon przeziębień.",
		"resident_id": &"halinka",
		"choices": [
			{
				"label": "Pomóż zorganizować dyżur opieki nad seniorami (-1 AP)",
				"cost_key": "", "cost_amount": 0,
				"reward_key": "", "reward_amount": 0,
				"building_delta": 0, "trust_delta": 9, "rival_delta": -4, "suspicion_delta": -4.0,
				"resident_id": &"halinka", "resident_delta": 8,
				"result": "Przychodnia pochwaliła wzorową postawę Bloku nr 14 (+9 Zaufania, Rywal -4, -4 Podejrzeń).",
			},
		],
	},
	&"market_edge": {
		"prompt": "Na Targowisku osiedlowym stoiska aż uginają się od towarów ze wsi, a między budkami kręci się Waldek.",
		"resident_id": &"waldek_cinkciarz",
		"choices": [
			{
				"label": "Wymień 1× Część na 2× Szynkę od gospodarza (-1 AP, +4 Podejrzeń)",
				"cost_key": "parts", "cost_amount": 1,
				"reward_key": "meat", "reward_amount": 2,
				"building_delta": 0, "trust_delta": 2, "suspicion_delta": 4.0,
				"resident_id": &"zdzislaw", "resident_delta": 4,
				"result": "Z furmanki trafiła do nas solidna wiejska szynka (+2 Szynki, +4 Podejrzeń).",
			},
			{
				"label": "Wymień 1× Szynkę na 3 Bony towarowe Pekao u cinkciarza (-1 AP, +4 Podejrzeń)",
				"cost_key": "meat", "cost_amount": 1,
				"reward_key": "pekao_bons", "reward_amount": 3,
				"building_delta": 0, "trust_delta": 0, "suspicion_delta": 4.0,
				"resident_id": &"waldek_cinkciarz", "resident_delta": 8,
				"result": "Waldek dyskretnie odliczył 3 Bony towarowe Pekao — można iść do Pewexu! (+3 Bony Pekao, Waldek +8).",
			},
		],
	},
	&"pewex": {
		"prompt": "Przed niebieskim szyldem Pewexu stoi Waldek w ciemnym płaszczu, a za witryną błyszczy kawa, czekolada i kasety!",
		"resident_id": &"waldek_cinkciarz",
		"choices": [
			{
				"label": "Kup kawę i słodycze w Pewexie za 2 Bony Pekao (-1 AP, +1 Towar Pewexu, +2 Mąka/kawa, +6 Zaufania)",
				"cost_key": "pekao_bons", "cost_amount": 2,
				"reward_key": "pewex_goods", "reward_amount": 1,
				"extra_reward_key": "flour", "extra_reward_amount": 2,
				"building_delta": 0, "trust_delta": 6, "rival_delta": -3, "suspicion_delta": 1.0,
				"resident_id": &"waldek_cinkciarz", "resident_delta": 5,
				"result": "Zakupy w Pewexie udane! Pachnąca kawa wzbudziła zachwyt na klatce (+1 Towar Pewexu, +2 Mąka/kawa, +6 Zaufania).",
			},
			{
				"label": "Kup dżinsy i elementy RTV za 4 Dolary ($) (-1 AP, +2 Towary Pewexu, +2 Części, +10 Zaufania)",
				"cost_key": "dollars", "cost_amount": 4,
				"reward_key": "pewex_goods", "reward_amount": 2,
				"extra_reward_key": "parts", "extra_reward_amount": 2,
				"building_delta": 4, "trust_delta": 10, "rival_delta": -5, "suspicion_delta": 3.0,
				"resident_id": &"waldek_cinkciarz", "resident_delta": 7,
				"result": "Zdobycz z Pewexu robi furorę! Wujek zyskał importowane części (+2 Towary Pewexu, +2 Części, +10 Zaufania).",
			},
		],
	},
	&"school": {
		"prompt": "W Szkole podstawowej i na boisku zbliża się kiermasz jesienny i rozgrywki między blokami.",
		"resident_id": &"halinka",
		"choices": [
			{
				"label": "Zorganizuj pomoc w zabezpieczeniu okien sali gimnastycznej (-1 Materiał, -1 AP)",
				"cost_key": "materials", "cost_amount": 1,
				"reward_key": "", "reward_amount": 0,
				"building_delta": 6, "trust_delta": 10, "rival_delta": -5, "suspicion_delta": -4.0,
				"resident_id": &"halinka", "resident_delta": 9,
				"result": "Dyrekcja i rodzice chwalą Komitet Bloku nr 14 (+10 Zaufania, +6 Stan Tech., Rywal -5).",
			},
			{
				"label": "Wyślij Dzieciaka po wieści z boiska szkolnego (-1 AP)",
				"cost_key": "", "cost_amount": 0,
				"reward_key": "parts", "reward_amount": 1,
				"building_delta": 0, "trust_delta": 4, "rival_delta": -4, "suspicion_delta": 0.0,
				"resident_id": &"stefan", "resident_delta": 4,
				"result": "Dzieciak przyniósł informacje o planach Bloku nr 16 i zapasową dętkę (+1 Część, +4 Zaufania).",
			},
		],
	},
}

var active_event: Dictionary = {}
var resolved_today := false
var dismissed_today := false
var _history: Array[StringName] = []


func reset() -> void:
	active_event = {}
	resolved_today = false
	dismissed_today = false
	_history.clear()


func set_event_by_id(event_id: StringName, day_number: int) -> Dictionary:
	resolved_today = false
	dismissed_today = false
	if EVENTS_CATALOG.has(event_id):
		active_event = (EVENTS_CATALOG[event_id] as Dictionary).duplicate(true)
		active_event["day"] = day_number
		if not _history.has(event_id):
			_history.append(event_id)
		return active_event
	return roll_for_day(day_number, 20.0, 25)


func roll_for_day(day_number: int, suspicion: float, rival_influence: int) -> Dictionary:
	resolved_today = false
	dismissed_today = false
	var keys := EVENTS_CATALOG.keys()
	var chosen_id: StringName = keys[(day_number - 1) % keys.size()]
	if suspicion >= 60.0 and not _history.has(&"day6_admin_check"):
		chosen_id = &"day6_admin_check"
	elif rival_influence >= 55 and not _history.has(&"day3_rival_poach"):
		chosen_id = &"day3_rival_poach"
	return set_event_by_id(chosen_id, day_number)


func get_choices() -> Array:
	if active_event.is_empty():
		return []
	return active_event.get("choices", [])


func get_location_decision(loc_id: StringName) -> Dictionary:
	return LOCATION_DECISIONS.get(loc_id, {})


func has_unresolved_event() -> bool:
	return not active_event.is_empty() and bool(active_event.get("needs_reaction", false)) and not resolved_today and not dismissed_today


func get_status_text() -> String:
	if active_event.is_empty():
		return "BRAK"
	if resolved_today:
		return "ZAŁATWIONE"
	if dismissed_today:
		return "NIEZAŁATWIONE"
	return "WYMAGA REAKCJI"


func get_event_badge_text() -> String:
	if not has_unresolved_event():
		return ""
	match StringName(active_event.get("type", &"")):
		&"delivery":
			return "DOSTAWA!"
		&"breakdown":
			return "AWARIA!"
		&"inspection":
			return "KONTROLA!"
		&"lost_item":
			return "ZAGINIONE!"
		&"rival":
			return "BLOK 16!"
	return "WYDARZENIE!"


func to_dict() -> Dictionary:
	var hist: Array[String] = []
	for h in _history:
		hist.append(String(h))
	return {
		"event_id": String(active_event.get("id", "")),
		"day": int(active_event.get("day", 1)),
		"resolved_today": resolved_today,
		"dismissed_today": dismissed_today,
		"history": hist,
	}


func from_dict(d: Dictionary) -> void:
	_history.clear()
	for h in d.get("history", []):
		_history.append(StringName(String(h)))
	var eid := StringName(String(d.get("event_id", "")))
	var day_n := int(d.get("day", 1))
	if eid != &"" and EVENTS_CATALOG.has(eid):
		active_event = (EVENTS_CATALOG[eid] as Dictionary).duplicate(true)
		active_event["day"] = day_n
	else:
		active_event = {}
	resolved_today = bool(d.get("resolved_today", false))
	dismissed_today = bool(d.get("dismissed_today", false))
