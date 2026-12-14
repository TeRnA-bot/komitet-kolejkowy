# Changelog — Komitet Kolejkowy

## [v0.6 – Nasze Osiedle 1984 (Integracja mapy A+C, pojazdów, sklepów i postaci)]
### Najważniejsze zmiany
- **Nowa warstwowa mapa osiedla `2048 × 1138` (układ A+C):** zintegrowano zatwierdzoną mapę osiedla (`assets/backgrounds/neighborhood_reference.png`) wraz z oczyszczoną bazą bez 9 statycznych pojazdów na asfalcie (`assets/backgrounds/ground/estate_clean_base.png`), maską asfaltu (`data/road_mask_2048x1138.png`) oraz 3-poziomową kamerą `Camera2D` (`0.3125×` ↔ `0.62×` ↔ `1.0×`).
- **9 osobnych scen budynków/sklepów i 25 pełnych lokacji (ZERO skrótów):** dodano `InteractiveBuilding.gd` oraz sceny `PewexBuilding`, `PssSpolemBuilding`, `KioskRuchuBuilding`, `CentralCourtyardBuilding`, `BoilerHouseBuilding`, `ClinicBuilding`, `SchoolBuilding`, `GaragesBuilding` i `MarketStallsBuilding`. Wyeliminowano również skróty `PSS` i `PWX` z interfejsu i mapy.
- **Wyodrębnione pojazdy 1984 w 4 kierunkach osi jezdni (16 modeli + furmanka):** wycięto z planszy koncepcyjnej (czyste PNG bez artefaktów) Fiat 126p, Fiat 125p, rzadką Syrenę 105, Żuka A07, Nysę 522, Stara 200, Jelcza PR110 i rzadkiego regionalnego **Jelcza 043 „Ogórek”**; przygotowano spójne warianty służb (**Fiat 125p MO**, **Nysa MO**, **Karetka Nysa**, **Straż Star 200**, **Żuk techniczny**) oraz pełne 4 kierunki `SE/SW/NW/NE` dla Poloneza i Ikarusa 280. Skalibrowano 10 tras `Path2D` — audyt `verify_asphalt_paths()` potwierdza **3648/3648 próbek (100%, `off = 0`) na asfalcie**.
- **Pewex, gospodarka dewizowa i Cinkciarz Waldek:** wprowadzono **Dolary (`$`)**, **Bony towarowe Pekao** i **Towary z Pewexu** (`ResourceSystem.gd`, `TopStatusBar`, `GameState.execute_pewex_or_cinkciarz_trade()`), 9. mieszkańca osiedla (**Waldek spod Pewexu – Cinkciarz**) z własnym sprite'em `npc_cinkciarz.png` i portretem, handel towarami importowanymi w oknie Pewexu oraz 23. scenkę środowiskową (`cinkciarz_pewex`).
- **Wycięte z planszy 1984 sylwetki i portrety 5 głównych bohaterów:** zaktualizowano portrety `48×48`, arkusze `96×44` (poprawione skalowanie w `Unit.gd` dla kolejki `DayPhase`) i arkusze izometryczne dla Babci, Kuzyna, Dzieciaka, Wujka i Sąsiada.
- **Nowy graf chodników `AStar2D` (36 węzłów, 3 zebry, 15 mieszkańców):** ścieżki piesze na mapie A+C z wejściem na Centralne Podwórko przez otwartą wschodnią bramę (bez przecinania elewacji budynków) oraz zaktualizowane współrzędne 5 odbiorników **Radia Unitra** i 23 scenek środowiskowych.
- **Nowa logiczna struktura assetów:** wypełniono katalogi `assets/{backgrounds,buildings,vehicles,characters,shops,props,signage}/...`.
- **SaveSystem v4 + 85 testów automatycznych:** rozszerzono zapis/odczyt o dolary, bony Pekao, towary z Pewexu i 9 relacji; testy `SmokeTest.tscn` przechodzą w 100% (**85 PASS, 0 FAIL**, czysty `stderr`), a wszystkie 8 zrzutów `docs/screenshots/v06_*.png` przeszły ręczną kontrolę wizualną.

## [v0.4 – Prawdziwe Życie Osiedla („Zima idzie”, Jesień 1984)]
### Najważniejsze zmiany
- **Pełne nazwy wszystkich 24 lokacji — zero skrótów w UI:** usunięto skróty (`KR`, `HQ`, `TRZ`, `GAR`, `BUS`, `B14`, `B16`, `SP`, `WAR`, `PL`, `M`) ze wszystkich znaczników mapy i interfejsu.
- **Główna kampania „Zima idzie” + Stan Techniczny Budynku (`0–100`):** 7-dniowy ciąg fabularny z pamięcią konsekwencji (`story_flags`).
- **Dwie nowe minigry i koniec pustych klik-zadań:** `WaterLeakMission.tscn` (*„Woda w piwnicy”*), `InvestigationMission.tscn` (*„Zaginiony rower Wigry 3”* i *„Kontrola administracji spółdzielni”*), 3-wyborowe wydarzenia fabularne i realne decyzje lokacyjne.
- **Kartoteka 8 Mieszkańców, 22 scenki, melancholijna muzyka PRL 1984 i przestrzenne Radio Unitra** z obsługą legalnej playlisty użytkownika (`user://radio_playlist/playlist.json`).

## [v0.3 – Realistyczne Osiedle (1984)]
- Kanon wizualny 1984, kierunkowe modele pojazdów 3/4 (zero obracania płaskich sprite'ów), furmanka konna, graf `AStar2D` dla pieszych, 15 scenek środowiskowych, obowiązkowy postęp dnia (`can_advance_day()`), 7-magistralowy system audio i tryb debug `[F3]`.

## [v0.2 – Żyjące Osiedle]
- Brutalistyczny interfejs PRL (`ThemeBuilder`), animowani mieszkańcy, ruch uliczny, pogoda, pory dnia, rozwój 5 postaci (XP/poziomy), system zapisu w 3 slotach + autosave i 7-dniowa kampania.

## [v0.1 – Strategia Osiedlowa / MVP]
- Pierwsza grywalna wersja: faza poranna w piwnicy, mapa osiedla, kolejka przed mięsnym, naprawa windy, konflikt sąsiedzki i podsumowanie wieczorne.
