# Raport testów i weryfikacji wizualnej — Komitet Kolejkowy v0.7

- **Silnik:** Godot Engine `v4.8.stable.official.6b1d9928d` (Windows 64-bit)
- **Import zasobów (`--headless --import`):** `EXIT=0`, czysty `stderr`
- **Testy automatyczne (`res://tests/SmokeTest.tscn`):** **`90 PASS, 0 FAIL`**, `EXIT=0`, całkowicie pusty `stderr`

## Podsumowanie bloków testowych (`tests/smoke_test.gd`)

1. **Sceny i assety v0.7 (40 PASS):** wszystkie 38 scen `.tscn` (w tym `VehicleScaleTest.tscn`, 8 nowych scen w `scenes/minigames/` i 9 scen budynków), 8 ostrych assetów detali LOD v0.7 oraz 32 kierunkowe sprite'y 3/4 16 modeli pojazdów 1984 (z nowym przegubowym Ikarusem 280).
2. **Audio, Radio Unitra i HumorSystem 1984 (11 PASS):** 7 magistral audio, przestrzenne Radio Unitra, 44 żarty epoki w 10 kategoriach bez powtarzania pod rząd oraz plakaty PRL.
3. **3 poziomy LOD i ostrość (3 PASS):** `25` lokacji, `9` budynków, zero zakazanych skrótów, 3 czyste poziomy zoomu `0.3125× ↔ 0.5× ↔ 1.0×` synchronicznie przełączające `EstateDetailLayer.lod_tier` (0/1/2).
4. **Twardy audyt nawigacji pieszych (2 PASS):**
   - `AmbientNPCSystem.verify_pedestrian_network(road_mask_2048x1138.png)`:
   - **`checked = 1126, blocked_hits = 0, jaywalk_hits = 0, UNREACHABLE = []`** (100,0% sieci chodników omija wszystkie 14 poligonów budynków i jezdnie poza 3 zebrami!).
5. **Twardy audyt skali pojazdów i asfaltu (3 PASS):**
   - `TrafficSystem.verify_scale_hierarchy()`: **Jelcz PR110 = `3,24×` Malucha (`136 px` vs `42 px`)**, **przegubowy Ikarus 280 = `4,00×` Malucha (`168 px`)**, spójna rosnąca hierarchia wszystkich 10 klas pojazdów; `VehicleScaleTest.tscn` renderuje wszystkie 12 porównań z 27-px człowiekiem.
   - `TrafficSystem.verify_asphalt_paths()`: **`checked = 3648, off = 0`** (100,0% punktów na asfalcie!).
6. **Rzeczywiste wykonanie wszystkich 8 nowych minigier (8 PASS):**
   - `PipeRepairMinigame` (wahadło → `PERFECT` + wzrost Stanu Technicznego),
   - `HeatingMinigame` (3 sprzężone manometry + zawory → `heating_stable`),
   - `WigryInvestigationMinigame` (4 miejsca + 3 czerwone nitki → `wigry_found` + relacja Halinki),
   - `CargoLogisticsMinigame` (obrót `[R]` + dopasowanie 6/6 skrzynek na pace `6×4`),
   - `RadioTuningMinigame` (śledzenie dryfującej fali na 3 pasmach UKF → `radio_tuned`),
   - `MeetingSeatingMinigame` (rozsadzenie 6 gości spełniające 5/5 reguł → `meeting_success`),
   - `PewexBudgetMinigame` (3 tury zmiennych cen + Cinkciarz → zakup 3 priorytetów),
   - `InspectionAuditMinigame` (3 pomieszczenia, 6 usterek, klasyfikacja i naprawa 3 PILNYCH → `inspection_passed`).
7. **Kolejka 2.0 i balans (3 PASS):** 3 etapy (`PRE_DELIVERY → DELIVERY → SELLING`), 3 nowe interakcje (`talk_to_neighbors`, `negotiate_manager`, `counter_shove`), 12 niepowtarzających się wydarzeń oraz balans: **aktywny gracz wygrywa `3/4`, AFK przegrywa `0/4`**.
8. **Kampania 7 dni, Pewex, 9 mieszkańców, 23 scenki i SaveSystem v4 (20 PASS):** pełna regresja bez błędów.

## Ręcznie zweryfikowane zrzuty ekranu (`docs/screenshots/`)

Wszystkie 15 zrzutów wyrenderowano w Godot 4.8 i obejrzano wizualnie (korygując po pierwszej inspekcji przegubowego Ikarusa 280 do spójnego pixel-artu z planszy, czyszcząc warstwę LOD 2 oraz dopasowując pozycję banerów instrukcji w minigrach tak, by niczego nie przysłaniały):

- `v07_01_lod_overview.png` — Widok ogólny (`0.3125×`, LOD 0): cała mapa układu A+C.
- `v07_02_lod_normal.png` — Widok normalny (`0.5×`, LOD 1): ostre tabliczki budynków, Jelcz PR110 wyraźnie większy od Malucha.
- `v07_03_lod_closeup.png` — Zbliżenie (`1.0×`, LOD 2): ostre klatki `KL. I / III`, czerwone skrzynki pocztowe, skrzynki z mlekiem, tablice z humorem PRL i szyld `KIOSK RUCHU`.
- `v07_04_vehicle_scale_lineup.png` — Scena kontrolna `VehicleScaleTest.tscn`: Człowiek (`27 px`) + 9 pojazdów od Malucha (`42 px`) po Jelcza PR110 (`136 px`) i przegubowego Ikarusa 280 (`168 px`).
- `v07_05_pedestrian_debug_zones.png` — Tryb debugowania `[F3]`: czerwone poligony `BLOCKED_ZONES`, 46 węzłów chodników i trasy mieszkańców poza budynkami.
- `v07_06_queue_v2_delivery.png` i `v07_06b_queue_v2_selling.png` — Kolejka 2.0: Etap B (animowany przyjazd Nysy 522 i 3 decyzje otwarcia) oraz Etap C (pasek 3 nowych akcji taktycznych).
- `v07_07_minigame_pipe_repair.png` — 6.1 Naprawa rury (oscylujący wskaźnik i zalewana piwnica).
- `v07_08_minigame_heating.png` — 6.3 Regulacja ogrzewania (3 manometry kotłowni i 4 zawory).
- `v07_09_minigame_wigry_board.png` — 6.4 Zaginiony Wigry 3 (tablica dowodowa z czerwonymi nitkami).
- `v07_10_minigame_cargo_logistics.png` — 6.5 Dostawa towaru (układanka skrzynek na pace Żuka `6×4`).
- `v07_11_minigame_radio_unitra.png` — 6.6 Radio Unitra (skala UKF, fala nośna i zielone magiczne oko).
- `v07_12_minigame_meeting.png` — 6.7 Zebranie mieszkańców przy stole Komitetu (6 miejsc, 5 reguł).
- `v07_13_minigame_pewex.png` — 6.8 Zakupy budżetowe w Pewexie (3 tury cen + Cinkciarz Waldek).
- `v07_14_minigame_inspection.png` — 6.9 Kontrola administracji (3 pomieszczenia, wykrywanie i klasyfikacja usterek).
