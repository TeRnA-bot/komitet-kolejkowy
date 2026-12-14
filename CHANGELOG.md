# Changelog — Komitet Kolejkowy

## [v0.7 – Głębia Rozgrywki (Ostrość LOD, Piesi, Skala Pojazdów, Kolejka 2.0, 10 Minigier, Humor 1984)]
### Najważniejsze zmiany
- **Ostrość obrazu, pixel-snapping i 3 poziomy LOD:** wyostrzono pixel-artowo bazę mapy `estate_clean_base.png`, włączono `snap_2d_vertices_to_pixel=true`, przestawiono kamerę na czyste poziomy `0.3125×` (Ogólny) ↔ `0.5×` (Normalny) ↔ `1.0×` (Zbliżenie 1:1) oraz dodano niezależną warstwę `EstateDetailLayer.gd` z 8 ostrymi assetami detali (słupek 127, ławki, kosze, skrzynki pocztowe, skrzynki z mlekiem, tabliczki klatek, tablice ogłoszeń PRL i plakaty).
- **Przebudowa nawigacji pieszych (`AmbientNPCSystem.gd`):** wprowadzono 14 poligonów kolizji budynków (`BLOCKED_ZONES`), 46 węzłów `AStar2D`, 3 przejścia zebra, bezpieczne omijanie mieszkańców z kontrolą `is_point_walkable()`, indywidualne stany aktywności, animacje gestów bez dymków oraz rozszerzony tryb debugowania `[F3]` z czerwonymi poligonami stref niedostępnych. Audyt `verify_pedestrian_network()`: **1126/1126 próbek czystych (`blocked_hits = 0`, `jaywalk_hits = 0`)**.
- **Wspólna skala świata pojazdów + nowy przegubowy Ikarus 280:** ujednolicono proporcje wszystkich 16 pojazdów względem człowieka (`27 px`): Fiat 126p `42 px`, FSO 125p `58 px`, Żuk `64 px`, Nysa `68 px`, Star 200 `92 px`, Jelcz „Ogórek” `126 px` (`3,00×`), Jelcz PR110 `136 px` (`3,24×`), nowy przegubowy Ikarus 280 `168 px` (`4,00×`). Dodano scenę kontrolną `scenes/VehicleScaleTest.tscn`.
- **Kolejka do sklepu 2.0:** 3 etapy (`Przed dostawą` → `Dostawa` z animowanym pojazdem i 3 wyborami otwarcia → `Sprzedaż`), 3 poziomy trudności (`Spokojna / Trudna / Kryzysowa`), 12 niepowtarzających się wydarzeń kolejkowych (`DayEvents.gd`) i 3 nowe aktywne interakcje z kosztem/cooldownem (*Rozmowa*, *Negocjuj z kierowniczką*, *Kontra na przepychankę*).
- **Uniwersalny system `MinigameBase` i 10 unikalnych minigier:** dodano 7 nowych scen w `scenes/minigames/` (`PipeRepairMinigame`, `HeatingMinigame`, `WigryInvestigationMinigame`, `CargoLogisticsMinigame`, `RadioTuningMinigame`, `MeetingSeatingMinigame`, `PewexBudgetMinigame`, `InspectionAuditMinigame`), rozbudowano `RepairMission` o sukces częściowy (`elevator_limited`) i `ResidentConflict` o obserwację rozmówców i kontekst ze `story_flags`. Dodano 4-stopniowe wyniki, konsekwencje między dniami, pomijanie powtórzeń tutoriali i regulację trudności w Opcjach Menu Głównego.
- **Humor i satyra z epoki 1984 (`HumorSystem.gd`):** 44 autentyczne żarty PRL w 10 kategoriach z pamięcią bez powtórzeń, żarty reaktywne na flagi kampanii, plakaty na klatkach oraz gesty sytuacyjne mieszkańców.
- **Testy i weryfikacja wizualna:** `SmokeTest.tscn` osiągnął **90 PASS, 0 FAIL** (`EXIT=0`, czysty `stderr`), a 15 zrzutów ekranu `docs/screenshots/v07_*.png` przeszło pełną ręczną kontrolę wizualną.

## [v0.6 – Nasze Osiedle 1984]
- Warstwowa mapa A+C `2048 × 1138` bez statycznych pojazdów, 9 osobnych scen budynków/sklepów (`Pewex`, `PSS Społem`, `Kiosk Ruchu` i in.), 16 pojazdów 1984 w 4 kierunkach osi, gospodarka dewizowa (Dolary, Bony Pekao, Cinkciarz Waldek), 5 wyciętych z planszy bohaterów 1984, 25 pełnych lokacji (zero skrótów).

## [v0.4 – Prawdziwe Życie Osiedla („Zima idzie”)]
- Kampania „Zima idzie”, Stan Techniczny Budynku, 24 pełne lokacje, 8 mieszkańców, melancholijna muzyka PRL i przestrzenne Radio Unitra.

## [v0.3 – Realistyczne Osiedle (1984)]
- Kanon 1984, kierunkowe pojazdy 3/4, furmanka konna, graf `AStar2D`, obowiązkowy postęp dnia i 7-magistralowy dźwięk.

## [v0.2 – Żyjące Osiedle]
- Brutalistyczny interfejs PRL, animowane osiedle, pogoda, pory dnia, rozwój 5 postaci (XP), zapisy w 3 slotach + autosave.

## [v0.1 – Strategia Osiedlowa / MVP]
- Pierwsza grywalna wersja MVP kolejki, piwnicy, naprawy windy i konfliktu sąsiedzkiego.
