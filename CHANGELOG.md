# Changelog — Komitet Kolejkowy

## [v0.8 – Interakcje i Prawdziwe Wyzwania (Śledztwo 2D, Żuk Sprite'y, Babcia, Kolejka 2.0, 3 Nowe Minigry)]
### Najważniejsze zmiany
- **Etap 1 – Warstwowa grafika mapy i LOD (`EstatePropsYSort.gd`, `NeighborhoodHub.tscn`):** rozdzielono filtrację (`GroundLayer = LINEAR` dla tła ilustracyjnego, `YSortWorld` i `PropsAndTrees = NEAREST` dla pixel-artu), dodano 13 Y-sortowanych obiektów otoczenia (jesienne drzewa, latarnie PRL, trzepak z dywanem, słup ogłoszeniowy, ogrodzenia) skalowanych z 3 poziomami LOD (`0.3125× ↔ 0.5× ↔ 1.0×`).
- **Etap 2 – Przygodówka 2D „Zaginiony Wigry 3” (`WigryInvestigationMinigame.gd`):** pełna przebudowa z przycisków na eksplorację Dzieciakiem (WASD/Strzałki + klik po grafie chodników `AStar2D`, zero teleportacji!), 4 strefy, 10 obiektów/świadków w trybie lupy `[E]`, 4 fałszywe wskazówki, Notatnik `[TAB]`, zapisywanie postępu oraz Tablica dowodowa oparta wyłącznie o zebrane tropy (usunięto `EXTRA_CLUES`).
- **Etap 3 – Naprawa Załadunku Żuka (`CargoLogisticsMinigame.gd`):** dedykowany `BoardSurface._gui_input` + `get_local_mouse_position()` (naprawia współrzędne myszy we wszystkich skalach `canvas_items` również w chwili kliknięcia), 6 szczegółowych sprite'ów pixel-art ładunku (`assets/sprites/cargo/crate_*.png`), przeciąganie z cieniem, obrót `[R]`/PPM, podnoszenie/przestawianie ułożonych paczek, stos cofania (`Ctrl+Z`) i świadome zatwierdzanie wysyłki bez auto-zakończenia.
- **Etap 4 – Babcia „A ja tu stałam!” (`Grandma.gd`, `Trickster.gd`, `UnitCard.gd`, `DayHUD.gd`):** animowany gest siatką, czytelny dymek `„A JA TU STAŁAM!”`, wyraźna dwuwarstwowa tarcza obejmująca Babcię i osobę bezpośrednio za nią (`slot + 1`, bez wpływu na `slot + 2`!), baner z odliczaniem w HUD, podświetlenie chronionych kart, animacja odbicia Cwaniaka i pełne 6 scenariuszy testowych.
- **Etap 5 – Kolejka 2.0 (`DayPhaseController.gd`, `DayEvents.gd`, `DayHUD.gd`):** dynamiczny panel zapasów (pozostało / max / wydano / szac. klientów `~N` / szac. wyczerpanie `~MM:SS` / zamknięcie), 17 niepowtarzających się wydarzeń (z pamięcią poprzedniej dostawy i przyciskiem aktywnej reakcji gracza) oraz aktywne role wsparcia **Wujka z wąsem** i **Sąsiada ze stołkiem**.
- **Etap 6 – 3 zupełnie nowe minigry na `MinigameBase`:**
  - `PostOfficeMinigame` (6.1 Poczta – drag & drop listów do 6 przegródek, pilne polecone, lupa/spis lokatorów `[L]`, wpływ na relacje mieszkańców),
  - `CoalTransportMinigame` (6.2 Transport węgla – widok z góry, fizyczne sterowanie wózkiem `WASD/Strzałki + Shift`, 2 trasy, przeszkody, kałuże i stabilność worków),
  - `RationCardsMinigame` (6.3 Kartki żywnościowe – logiczne rozdzielanie ograniczonej puli `M-I/C-II/T-I` między 5 rodzin ze sprzecznymi potrzebami).
- **Etap 7 – Zachowanie dobrych minigier:** zachowano mechaniki `RadioTuningMinigame`, `WaterLeakMission`, `HeatingMinigame` i `PipeRepairMinigame`.
- **Etap 8 – SaveSystem v5 i historia (`GameState.gd`, `SaveSystem.gd`, `MinigameBase.gd`):** zapis wyników wszystkich minigier (`minigame_history`), postępu śledztwa (`investigation_progress`), ostatniego wyniku załadunku (`last_cargo_result`) i tutoriali z kompatybilnością wsteczną v2–v4.
- **Etap 9–10 – Testy i inspekcja wizualna:** `SmokeTest.tscn` osiągnął **104 PASS, 0 FAIL** (`EXIT=0`, czysty `stderr`), a wszystkie 11 zrzutów `docs/screenshots/v08_*.png` przeszły ręczną weryfikację i poprawki wizualne.

## [v0.7 – Głębia Rozgrywki (Ostrość LOD, Piesi, Skala Pojazdów, Kolejka 2.0, 10 Minigier, Humor 1984)]
- Ostrość obrazu i 3 poziomy LOD (`EstateDetailLayer.gd`), 14 poligonów kolizji pieszych `BLOCKED_ZONES` (`1126/1126`), wspólna skala 16 pojazdów + przegubowy Ikarus 280 (`VehicleScaleTest.tscn`), Kolejka 2.0, 10 minigier na `MinigameBase`, 44 żarty `HumorSystem.gd`, `90 PASS, 0 FAIL`.

## [v0.6 – Nasze Osiedle 1984]
- Warstwowa mapa A+C `2048 × 1138` bez statycznych pojazdów, 9 osobnych scen budynków/sklepów (`Pewex`, `PSS Społem`, `Kiosk Ruchu`), 16 pojazdów 1984, gospodarka dewizowa (Dolary, Bony Pekao, Cinkciarz Waldek), 25 pełnych lokacji (zero skrótów).

## [v0.4 – Prawdziwe Życie Osiedla („Zima idzie”)]
- Kampania „Zima idzie”, Stan Techniczny Budynku, 24 pełne lokacje, 8 mieszkańców, melancholijna muzyka PRL i przestrzenne Radio Unitra.

## [v0.3 – Realistyczne Osiedle (1984)]
- Kanon 1984, kierunkowe pojazdy 3/4, furmanka konna, graf `AStar2D`, obowiązkowy postęp dnia i 7-magistralowy dźwięk.

## [v0.2 – Żyjące Osiedle]
- Brutalistyczny interfejs PRL, animowane osiedle, pogoda, pory dnia, rozwój 5 postaci (XP), zapisy w 3 slotach + autosave.

## [v0.1 – Strategia Osiedlowa / MVP]
- Pierwsza grywalna wersja MVP kolejki, piwnicy, naprawy windy i konfliktu sąsiedzkiego.
