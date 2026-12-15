# Raport testów i weryfikacji wizualnej — Komitet Kolejkowy v0.8

- **Silnik:** Godot Engine `v4.8.stable.official.6b1d9928d` (Windows 64-bit)
- **Import zasobów (`--headless --import`):** `EXIT=0`, czysty `stderr`
- **Testy automatyczne (`res://tests/SmokeTest.tscn`):** **`104 PASS, 0 FAIL`**, `EXIT=0`, całkowicie pusty `stderr`

## Podsumowanie bloków testowych (`tests/smoke_test.gd`)

1. **Sceny i 13 nowych assetów pixel-art v0.8 (42 PASS):** wszystkie 41 scen `.tscn` (w tym 3 nowe minigry `PostOfficeMinigame`, `CoalTransportMinigame`, `RationCardsMinigame`) oraz 13 nowych assetów (`tree_autumn_a/b`, `street_lamp`, `carpet_rack_full`, `fence_segment`, `advertising_pillar`, 6 sprite'ów `crate_*.png` i `coal_cart.png`).
2. **Etap 1 – Warstwowa grafika mapy, LOD, piesi i pojazdy (8 PASS):**
   - `GroundLayer` z `TEXTURE_FILTER_LINEAR`, `YSortWorld` + `EstatePropsYSort` (13 propsów otoczenia) z `TEXTURE_FILTER_NEAREST` i Y-sortem.
   - 3 poziomy zoomu `0.3125× ↔ 0.5× ↔ 1.0×` synchronicznie przełączające `DetailLayer` i `PropsAndTrees`, zero skrótów literowych dla 25 lokacji.
   - Audyt pieszych: **`1126/1126` próbek czystych (`blocked_hits = 0`, `jaywalk_hits = 0`)**.
   - Audyt pojazdów: **Jelcz PR110 = `3,24×` Malucha, Ikarus 280 = `4,00×` Malucha**; asfalt **`3648/3648` (`off = 0`)**.
3. **Etap 2 – Śledztwo 2D „Zaginiony Wigry 3” (4 PASS):**
   - Zablokowanie zdalnego badania dalekiego garażu bez podejścia Dzieciakiem (zero teleportacji!).
   - Fizyczne przejście Dzieciakiem po grafie chodników `AStar2D` do 4 stref, odrzucenie fałszywego tropu (`false_cap`), zebranie 6 prawdziwych dowodów, błędne + 3 poprawne nitki na tablicy (bez `EXTRA_CLUES`), zapis postępu oraz scenariusz porażki niekończący kampanii.
4. **Etap 3 – Załadunek paki Żuka A07 (3 PASS):**
   - Załadowanie 6 tekstur `crate_*.png` i weryfikacja lokalnego mapowania myszy `BoardSurface.local_board_pos_to_cell()`.
   - Kładzenie, blokada nakładania, podnoszenie i przestawianie ułożonej paczki, cofanie `undo_last_action()`, pełny załadunek 6/6 czekający na świadome zatwierdzenie transportu (brak auto-zakończenia) oraz zapis wyniku w `GameState.last_cargo_result`.
5. **Etap 4 – Babcia „A ja tu stałam!” — 6 obowiązkowych testów (6 PASS):**
   - **Test 1/6:** Cwaniak próbujący przepchnąć Babcię → `blocked_by_grandma` (zatrzymany i odbity!).
   - **Test 2/6:** Cwaniak próbujący przepchnąć osobę bezpośrednio za Babcią (`Kuzyn`, `slot + 1`) → `blocked_by_grandma`.
   - **Test 3/6:** Cwaniak próbujący przepchnąć osobę 2 miejsca za Babcią (`Dzieciak`, `slot + 2`) → NIE chroniona przez Babcię (`pushed`!).
   - **Test 4/6:** Wygaśnięcie osłony po 8 sekundach (`blocks_push() == false`, `protects_unit_behind() == false`).
   - **Test 5/6:** Wejście w odnowienie (`ability_cooldown_left = 16.0 s`, komunikat `Odnowienie`).
   - **Test 6/6:** Widoczność w HUD (`_shield_banner.visible == true`) oraz wpis w dzienniku kolejkowym.
6. **Etap 5 – Kolejka 2.0 (3 PASS + 2 PASS balans):**
   - Dynamiczny `get_stock_estimate()` (wydano, szac. klientów `~N`, szac. wyczerpanie `~MM:SS`), **17 wydarzeń** w `DayEvents.EVENT_POOL` z aktywną reakcją `react_to_active_event()`, role wsparcia Wujka (`uncle_support_action()`) i Sąsiada (`neighbor_support_action()`).
   - Regresja balansu Kolejki 2.0: **aktywny gracz wygrywa `4/4`, AFK przegrywa `0/4`**.
7. **Etap 6 – 3 zupełnie nowe minigry (6 PASS — każda SUKCES + PORAŻKA):**
   - `PostOfficeMinigame`: 10/10 z lupą → `PERFECT` (+Zaufanie); błędne sortowanie → `FAIL` (-Zaufanie i relacje).
   - `CoalTransportMinigame`: fizyczny przejazd wózkiem dolną trasą do składu → sukces (+Stan Techniczny `52 → 66`); niedowiezienie → `FAIL` (-Stan Techniczny).
   - `RationCardsMinigame`: optymalny podział (5/5 min, 5/5 priorytetów) → `PERFECT` (+Zaufanie, `rations_fair`); niesprawiedliwy podział → `FAIL` (-Zaufanie).
8. **Etap 7 & 8 – Zachowane minigry + SaveSystem v5 + Kampania 7 dni (30 PASS):**
   - Weryfikacja nienaruszonych `PipeRepairMinigame`, `HeatingMinigame` i `RadioTuningMinigame`.
   - `SaveSystem` v5 bezbłędnie zapisuje i odtwarza `minigame_history`, `investigation_progress`, `last_cargo_result` i `seen_minigame_tutorials`.
   - Pełna 7-dniowa kampania „Zima idzie”, 23 scenki środowiskowe, 7 magistral audio i 44 żarty 1984.

## Ręcznie zweryfikowane zrzuty ekranu (`docs/screenshots/v08_*.png`)

Wszystkie 11 zrzutów wyrenderowano w Godot 4.8 (`1280×720`) i obejrzano ręcznie. Po pierwszej inspekcji dopracowano 5 detali wizualnych (przesunięcie ogrodzeń z krawędzi dachu na podwórko w `EstatePropsYSort`, podniesienie etykiety hotspotu nad czapkę Dzieciaka w `WigryInvestigationMinigame`, skrócenie tytułu na banerze reakcji w `DayHUD` aby przycisk nigdy nie był przycinany, zgrabna koperta z czystym atramentem zawsze na wierzchu w `PostOfficeMinigame` oraz przesunięcie etykiety górnej trasy w `CoalTransportMinigame`) i zweryfikowano ponownie:

- `v08_01a_lod_overview.png` / `v08_01b_lod_normal.png` / `v08_01c_lod_closeup.png` — 3 poziomy LOD z warstwową filtracją i Y-sortowanymi obiektami otoczenia.
- `v08_02_wigry_exploration_2d.png` — Śledztwo 2D podczas fizycznej eksploracji osiedla Dzieciakiem.
- `v08_03_wigry_evidence_board.png` — Tablica dowodowa z czerwonymi nitkami łączącymi zebrane tropy.
- `v08_04_cargo_zuk_sprites.png` — Załadunek paki Żuka A07 z 6 szczegółowymi sprite'ami ładunków i zielonym podglądem.
- `v08_05_grandma_shield_active.png` — Babcia z dymkiem „A JA TU STAŁAM!”, podwójną tarczą (Babcia + Kuzyn) i banerem w HUD.
- `v08_06_queue_v2_stock_panel.png` — Rozbudowana Kolejka 2.0: panel szacunku zapasów, baner zdarzenia z przyciskiem reakcji i 5 ról Komitetu.
- `v08_07_minigame_post_office.png` — 6.1 Poczta – sortowanie przesyłek (przeciągana koperta polecona nad przegródkami).
- `v08_08_minigame_coal_transport.png` — 6.2 Transport węgla do piwnicy (widok z góry, wózek z paskiem stabilności, 2 trasy).
- `v08_09_minigame_ration_cards.png` — 6.3 Kartki żywnościowe – podział przydziałów dla 5 rodzin.
