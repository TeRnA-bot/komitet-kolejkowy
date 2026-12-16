# Raport testów i weryfikacji wizualnej — Komitet Kolejkowy v1.0

- **Silnik:** Godot Engine `v4.8.stable.official.6b1d9928d` (Windows 64-bit)
- **Import zasobów (`--headless --import`):** `EXIT=0`, całkowicie pusty `stderr`
- **Testy automatyczne (`res://tests/SmokeTest.tscn`):** **`108 PASS, 0 FAIL`**, `EXIT=0`, całkowicie pusty `stderr`

## Wyniki weryfikacji wymagań v1.0 (`tests/smoke_test.gd`)

1. **Sceny i zasoby (43 PASS):** wszystkie 41 scen `.tscn`, 22 tekstury ładunków Żuka i piwnicy PRL oraz 12 plików WAV Radia Unitra.
2. **Etap 1 – Kartki żywnościowe (2 PASS):**
   - Bez Babci: `get_total_card_pool() == 30`, `allocated == 0`, `remaining == 30`.
   - Z Babcią: `get_total_card_pool() == 31` (`+1 Masło T-I` dokładnie raz, `grandma_bonus_applied == true`), brak przekroczenia limitu dowolnego towaru, dynamiczna aktualizacja `allocated + remaining == pool` po każdej zmianie, pełny protokół kończy się z `PERFECT` i pieczątką `ZATWIERDZONO WZOROWO · 1984`.
3. **Etap 2 – Zebranie mieszkańców (3 PASS):**
   - Weryfikacja wszystkich `6! = 720` permutacji: Wariant 1 ma **4 rozwiązania**, Wariant 2 ma **8 rozwiązań**.
   - Jedno źródło `get_pair_relationship()` + `get_edge_visual_status()`: przy 5/5 reguł w trybie domyślnym wszystkie 6 krawędzi świecą na ZIELONO (`green`/`green_ok`), po przełączeniu `toggle_neutral_view()` 4 neutralne wracają na `gray`, konflikty ZAWSZE świecą na `red`, premia `+2 Zaufania` przyznawana dokładnie raz.
4. **Etap 3 – Skala pojazdów 1984 i audyt jezdni (3 PASS):**
   - `verify_scale_hierarchy()`: Fiat 126p `36 px (1.00×)` < 125p/Syrena `50 px (1.39×)` < Polonez/Żuk `54 px (1.50×)` < Nysa `58 px (1.61×)` < Star 200 `86 px (2.39×)` < Jelcz PR110 `144 px (4.00×)` < Ikarus 280 `194 px (5.39×)`.
   - `verify_asphalt_paths()` z 5-punktowym obrysem podwozia: **`5950/5950` próbek czystych (`off = 0`)**.
   - Scena kontrolna `VehicleScaleTest.tscn` uruchamia się czysto z 12 pozycjami.
5. **Etap 4 – Mapa LOD 2 (`EstateDetailLayer.gd`, 1 PASS):**
   - Obecne `BALCONY_DETAILS` (6), `DETAIL_WINDOWS` (17), `STAIRWELL_DOORS` (5), `SHOP_SIGNS_LOD2` (4) i przełączanie `set_lod_tier(0/1/2)` bez błędów.
6. **Etap 5 – Kolejka 2.0 (7 PASS):**
   - 6 scenariuszy dostaw (`SMALL / NORMAL / HOLIDAY / DELAYED / INCOMPLETE / CRISIS`), rozróżnienie pewnych danych od `PROGNOZA (szac.)`, `Wujek: Przerwa` (kończy i opóźnia przerwy o 35 s), `Sąsiad: Podmiana` (podmiana zmęczonej jednostki z rezerwą dokładnie na tym samym slocie przez `QueueManager.replace_member_at()` + `+1 Stołek`), Babcia „A ja tu stałam!” (6 scenariuszy) oraz balans **4/4 aktywny gracz vs 1/4 AFK** (próg: aktywny ≥ 3/4, AFK ≤ 1/4).
7. **Etapy 6–9 – Załadunek Żuka, Transport węgla, Śledztwo 2D, Radio, Kronika, Limity i Nagrody (17 PASS):**
   - Załadunek Żuka: `15/15` losowych zestawów rozwiązywalnych backtrackingiem + zapis `seed` dnia.
   - Transport węgla: 13 tekstur piwnicy, ciepłe lampy, ścieżka BFS (`73 pkt`) dla pełnego `CART_HALF`, płynna kamera `1360×480`.
   - Śledztwo 2D Wigry 3: `8/8` hotspotów, 5-punktowa kolizja stóp, 4 warstwy debugu `[F3]`, 8 niejednoznacznych tropów i 3 hipotezy.
   - Radio Unitra (5 warstw, 9 audycji z konserwacją windy), Kronika (0 duplikatów po `SaveSystem` v6), limit 1 próby/dzień, 7-dniowa rotacja i 11 tematycznych nagród (w tym obiad u Pani Halinki).
8. **Etap 10 – Całkowita przebudowa ruchu pieszych (4 PASS):**
   - `verify_pedestrian_network()` z 5-punktową kolizją stóp `NPC_FOOT_HALF`: **`1204/1204` próbek czystych (`blocked_hits = 0`, `jaywalk_hits = 0`)**.
   - `verify_zone_confinement()`: **9 spójnych stref**, **14 mieszkańców zamkniętych w strefach**, **3 jawne służby międzystrefowe**, **`0` naruszeń**, wejścia do budynków `BUILDING_ENTRANCES`, 4-porowy harmonogram i 6 gestów bez tekstu.
9. **Humor 1984 i pełna regresja kampanii (28 PASS):** `HumorSystem.pick_structured_joke()`, Poczta, Ogrzewanie, 23 scenki środowiskowe, 7 magistral audio oraz pełna 7-dniowa kampania „Zima idzie”.

## Ręcznie zweryfikowane zrzuty ekranu (`docs/screenshots/v10_*.png`)

Wszystkie 10 zrzutów wyrenderowano w Godot 4.8 (`1280×720`) i obejrzano ręcznie. Po pierwszej inspekcji dopracowano 4 detale (wyrównanie najniższego piksela autobusów `Jelcz PR110` i `Ikarus 280` do linii bazowej w `VehicleScaleTest.gd` aby nie nachodziły na podpisy, zamianę zdublowanych szyldów w `EstateDetailLayer.gd` na unikatowe gabloty przy lokalach, aktualizację etykiet przycisków w `DayHUD.gd` na `Wujek: Przerwa` i `Sąsiad: Podmiana`, oraz eleganckie przycinanie z wielokropkiem `…` na przycisku `[E] Zbadaj` w `WigryInvestigationMinigame.gd`) i zweryfikowano ponownie:

- `v10_01a_rations_pool_31.png` — Kartki żywnościowe: dynamiczna pula `31 (+1 BABCI)`, `12/31` rozdysponowane, 3 kartki `M-I/C-II/T-I` i lecące kupony.
- `v10_01b_rations_stamp.png` — Kartki żywnościowe: pełny przydział `31/31`, `Minima: 5/5 · Prio: 5/5` i urzędowa pieczęć `ZATWIERDZONO WZOROWO · 1984`.
- `v10_02_meeting_all_green.png` — Zebranie mieszkańców: `5/5` reguł spełnionych, wszystkie 6 połączeń na zielono, przycisk `Widok relacji: Zgoda przy stole` i baner gotowości.
- `v10_03_npc_9_zones_debug.png` — Mapa osiedla `[F3]`: granice 9 stref pieszych, 14 czerwonych budynków, złote wejścia do bloków i trasy NPC.
- `v10_04_vehicle_scale_test_v10.png` — Scena kontrolna `VehicleScaleTest.tscn`: spójna skala `Człowiek 27 px` + `Maluch 1.0×` → `Jelcz PR110 4.0×` → `Ikarus 280 5.4×`.
- `v10_05_map_lod2_details.png` — Mapa osiedla `LOD 2 (1:1)`: ostre balkony z pelargoniami i praniem, drzwi `KL. I/III`, skrzynki, tablice ogłoszeń i gabloty.
- `v10_06_queue_v2_panel_and_swap.png` — Kolejka 2.0: panel zapasów z `PROGNOZA (szac.)` oraz przyciski `Wujek: Przerwa` i `Sąsiad: Podmiana`.
- `v10_07_coal_lamps_camera.png` — Transport węgla: długa piwnica `1360×480` z ciepłymi lampami piwnicznymi, wózkiem, regałem, boksami i pojedynczym Dozorcą Kazimierzem.
- `v10_08_wigry_debug_4layers.png` — Śledztwo 2D Wigry 3 `[F3]`: 4 warstwy nawigacji (`WALKABLE / CROSSWALK / INTERIOR_ACCESS / BLOCKED`) i podpowiedź badania.
- `v10_09_main_menu_v10.png` — Ekran główny z oznaczeniem `WERSJA 1.0`.
