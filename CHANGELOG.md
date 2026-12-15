# Changelog — Komitet Kolejkowy

## [v0.9 – Życie, Nagrody, Różnorodność Misji + Radio Unitra i Kronika Komitetu (1984)]
### Najważniejsze zmiany
- **Etap 1 – Zebranie mieszkańców (`MeetingSeatingMinigame.gd`):** wprowadzono jedno źródło prawdy relacji `get_pair_relationship()` (`positive` / `violated` / `forbidden` / `neutral`), 3 kolory linii + legendę (szara = neutralna, NIE błąd), portrety 6 gości, animacje zamiany i emocji, komentarze lokatorów, baner `WSZYSTKIE WARUNKI SPEŁNIONE – ZEBRANIE MOŻE SIĘ ROZPOCZĄĆ`, 2 warianty zweryfikowane na wszystkich `6! = 720` permutacjach (`4` i `8` rozwiązań) oraz jednorazową premię `+2 Zaufania`.
- **Etap 2 – System nagród za minigry (`MinigameRewardSystem.gd`, `MinigameBase.gd`, `EveningSummaryController.gd`):** 11 tematycznych nagród zależnych od `PERFECT / SUCCESS / PARTIAL / FAIL` (zero nagrody przy `FAIL`, brak dublowania), animowana karta `★ DODATKOWA NAGRODA` na ekranie wyników oraz jednorazowe wydarzenie wieczorne **Domowy obiad u Pani Halinki** odblokowywane po naprawie rury (w tym dodano `MemberProgressionSystem.is_resting()` i `wake_from_rest()`).
- **Etap 3 – Limit 1 próby tej samej minigry dziennie (`GameState.gd`, `GameManager.gd`, `MinigameBase.gd`):** rejestr `minigame_attempts_by_day` z kluczem `ch{N}_d{M}::{minigame_id}`, blokada po starcie/porażce/przerwaniu (bez zużycia przy błędzie ładowania), przetrwanie po zapisie/wczytaniu, reset dopiero następnego dnia.
- **Etap 4 – Zróżnicowanie i rotacja minigier (`CampaignManager.gd`, `NeighborhoodController.gd`):** 7 tematów dni kampanii „Zima idzie” i zapisywana rotacja `daily_minigame_rotation` bez powtórek w sąsiednich dniach.
- **Etap 5 – Losowy, zawsze rozwiązywalny Załadunek Żuka (`CargoLogisticsMinigame.gd`):** 9 typów paczek (nowe tekstury `crate_long_pipe.png` 1×4, `crate_small.png` 1×1, `crate_big.png` 3×2), 3 tryby (`Lekki / Mieszany / Trudny`), generator z walidacją **backtracking** (`solve_order_backtracking()`) i zapisem zestawu dnia w `GameState.daily_cargo_orders`.
- **Etap 6 – Nowa grafika i długa trasa Transportu Węgla (`CoalTransportMinigame.gd`):** 13 tekstur i sprite'ów piwnicy PRL lat 80. (`assets/sprites/cellar/`), trasa `1360 × 480 px` z zakrętami, 2 korytarzami, halą środkową i przechodzącym dozorcą, wygładzona kamera podążająca za wózkiem (HUD nieruchomy) oraz walidacja losowych przeszkód algorytmem **BFS** z uwzględnieniem `CART_HALF`.
- **Etapy 7–8 – Śledztwo 2D „Wigry 3” (`WigryInvestigationMinigame.gd`):** wielopunktowa kolizja stóp (`KID_FOOT_HALF`) na korytarzach chodników, korekcja kliku przy ścianie i odrzucanie dalekich dachów, audyt `verify_investigation_graph()`, tryb debugowania `[F3]`, 8 niejednoznacznych wskazówek ze źródłem/godziną/wiarygodnością (`high/medium/low`) oraz Tablica Dedukcji z parami lewa↔prawa, odrzucaniem sprzeczności i wyborem 1 z 3 hipotez.
- **Etap 9 – Strefy przechodniów (`AmbientNPCSystem.gd`):** 6 spójnych podgrafów `AStar2D` (`ZONE_NODES`), 12 mieszkańców zamkniętych w swoich strefach + 3 jawne wyjątki służbowe (`inter_zone = true`: Listonosz Marek, Inspektor Krawczyk, Milicjant) oraz audyt `verify_zone_confinement()`.
- **Uzupełnienie 1 – Radio Unitra (`RadioTuningMinigame.gd`, `assets/audio/radio/`):** 5-warstwowy analogowy mikser w czasie rzeczywistym (`RadioStatic`, `RadioCrackle`, `RadioVoice`, `RadioSignal`, `RadioHum`) z funkcją `compute_audio_mix()`, 4 długie 14-sekundowe bezszwowe warstwy WAV i 8 oryginalnych polskich audycji z 1984 r. (przez filtr pasmowy starego głośnika Unitra), magiczne oko `EM84`, 5 słupków VU, dwufazowy odsłuch `TUNING → PLAYBACK` i automatyczny wpis w Kronice Komitetu.
- **Uzupełnienie 2 – Kronika Komitetu Osiedlowego & SaveSystem v6 (`CommitteeChronicle.gd`, `ChroniclePanel.gd`, `SaveSystem.gd`):** ekran zeszytu w kratkę (datownik 1984, portrety realnych uczestników, poprawna polska odmiana, filtry, strony i `Pokaż na mapie →`), twarda deduplikacja po `id` oraz zapis/wczytanie w `SaveSystem` **v6** (kompatybilność wsteczna v2–v5).
- **Etap 10 – Testy i zrzuty:** `SmokeTest.tscn` osiągnął **`104 PASS, 0 FAIL`** (`EXIT=0`, czysty `stderr`), a wszystkie 11 zrzutów `docs/screenshots/v09_*.png` obejrzano ręcznie i dopracowano.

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
