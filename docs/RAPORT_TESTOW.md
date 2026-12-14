# Raport testów i weryfikacji wizualnej — Komitet Kolejkowy v0.6

- **Silnik:** Godot Engine `v4.8.stable.official.6b1d9928d` (Windows 64-bit)
- **Import zasobów (`--headless --import`):** `EXIT=0`, czysty `stderr`
- **Testy automatyczne (`res://tests/SmokeTest.tscn`):** **`85 PASS, 0 FAIL`**, `EXIT=0`, całkowicie pusty `stderr`

## Podsumowanie bloków testowych (`tests/smoke_test.gd`)

1. **Sceny i assety v0.6 (35 PASS):** wszystkie 29 scen `.tscn` (w tym 9 osobnych scen budynków/sklepów w `scenes/buildings/`), mapa A+C `estate_clean_base.png` + `neighborhood_reference.png` (`2048×1138`), wycięte z planszy 1984 sylwetki i portrety 5 głównych bohaterów, 10 arkuszy 6-klatkowych (`144×32`) mieszkańców 1984 w tym **Cinkciarza** i **Milicjanta**, wycięte pawilony i szyldy (Pewex, PSS Społem, Kiosk Ruchu), ikony dewizowe oraz 32 kierunkowe sprite'y 3/4 16 modeli pojazdów 1984 (w tym rzadki **Jelcz 043 „Ogórek”**, **Syrena 105**, **Fiat 125p MO**, **Nysa MO**, **Karetka Nysa**, **Straż Star 200**, **Żuk techniczny**).
2. **Audio, melancholijna muzyka i Radio Unitra (11 PASS):** 7 magistral audio, 38 strumieni audio, długość melancholijnych kompozycji `63,5 s` i `66,0 s`, przestrzenne **Radio Unitra** na mapie `2048×1138` (słyszalne przy mieszkaniu Babci `(930, 615)` i przy Pewexie `(265, 545)`, niesłyszalne na obrzeżu `(2020, 1110)`), przełączanie utworów i obecność `user://radio_playlist/playlist_example.json`.
3. **Warstwowy świat `2048×1138`, 9 budynków, zero skrótów i 3-poziomowa kamera (3 PASS):**
   - `25` pełnych lokacji i `9` osobnych scen `InteractiveBuilding`.
   - **ZERO** zakazanych skrótów (`KR`, `PSS`, `PWX`, `HQ`, `TRZ`, `GAR`, `BUS`, `B14`, `B16`, `SP`, `WAR`, `PL`, `M`) w pinach, kartach i scenach budynków.
   - 3-poziomowy zoom `Camera2D`: `0.3125×` ↔ `0.62×` ↔ `1.0×`.
4. **Twardy test kalibracji asfaltu i grafu `AStar2D` (4 PASS):**
   - Weryfikacja `TrafficSystem.verify_asphalt_paths()` na masce asfaltu `res://data/road_mask_2048x1138.png`:
   - **`checked = 3648, off = 0` (100,0% próbek wszystkich tras pojazdów i szerokości kół autobusu na asfalcie!)**
   - `rotation == 0.0` dla Jelcza PR110, Jelcza 043 „Ogórek”, Nysy MO i furmanki konnej.
   - 36-węzłowy graf `AStar2D` (15 mieszkańców w tym Cinkciarz) prowadzi pieszych z Pewexu na Targowisko przez Zebrę 1 oraz między Blokiem nr 14 a Blokiem nr 16 przez pasy zebra.
5. **23 rzadkie scenki środowiskowe 1984 (2 PASS):** wszystkie 23 scenki (w tym nowa `cinkciarz_pewex`) rejestrują się i uruchamiają bez błędów.
6. **Gospodarka dewizowa Pewexu, Cinkciarz Waldek, 9 mieszkańców i SaveSystem v4 (5 PASS):**
   - Kartoteka zawiera 9 indywidualnych mieszkańców (z Waldkiem spod Pewexu).
   - Zakup w Pewexie pobiera Bony Pekao i dodaje towary importowane; umowna wymiana u Cinkciarza zamienia Szynkę na Bony Pekao i podnosi relację Waldka.
   - `SaveSystem` v4 bezbłędnie zapisuje i odtwarza Stan Techniczny, `dollars`, `pekao_bons`, `pewex_goods`, `story_flags` i 9 relacji.
7. **5 silników misji, 7-dniowa kampania „Zima idzie” i regresja balansu kolejki (25 PASS):**
   - `WaterLeakMission`, `InvestigationMission` (*Wigry 3* i *Kontrola administracji*), pamięć konsekwencji zaniedbań, 3-wyborowe decyzje, wszystkie 7 unikalnych dni kampanii i Protokół Końcowy „ZIMA IDZIE”.
   - Balans kolejki `DayPhase`: aktywny gracz wygrywa `4/4`, AFK przegrywa `0/4`.

## Ręcznie zweryfikowane zrzuty ekranu (`docs/screenshots/`)

Wszystkie 8 zrzutów wyrenderowano w oknie OpenGL Godot 4.8 i obejrzano wizualnie (korygując po pierwszej inspekcji geometrię osi `NW`/`NE` dla 13 pojazdów, przejście grafu `AStar2D` przez otwartą bramę wschodnią Centralnego Podwórka oraz położenie banera debugowania `[F3]`):

- `v06_01_full_estate_map.png` — cała mapa osiedla `2048×1138` (układ A+C, zoom `0.3125×`), 25 pełnych lokacji bez skrótów, wyraźne wszystkie strefy i ruch 1984 bez zdublowanych pojazdów.
- `v06_02_commercial_pewex_spolem.png` — Centrum Handlowe: rozpoznawalne pawilony **PEWEX**, **PSS Społem** i **Kiosk Ruchu**, dostawczy **Star 200**, **Fiat 126p**, **Jelcz PR110** na asfalcie oraz mieszkańcy i Cinkciarz przy sklepach.
- `v06_03_central_courtyard.png` — zbliżenie `1:1` na **Centralne Podwórko**: czworobok wielkiej płyty, piaskownica, suszące się pranie i sąsiadki plotkujące na ścieżce („Słyszała pani?”).
- `v06_04_vehicles_asphalt_debug.png` — zbliżenie z nakładką `[F3]`: **Jelcz PR110** na przystanku, **Star 200** w zatoce dostawczej, **Fiat 126p**, **Fiat 125p** i **Nysa MO** — 100% kół i nadwozi równoległych do pasów asfaltu, a ścieżki `AStar2D` biegną wyłącznie chodnikami i bramą wschodnią podwórka.
- `v06_05_pewex_shop_cinkciarz.png` — otwarte okno **PEWEX – SKLEP DEWIZOWY** z wyciętą grafiką pawilonu, portfelem dewizowym, ofertą towarów importowanych i dyskretną wymianą u Cinkciarza Waldka.
- `v06_06_committee_heroes_1984.png` — **Kartoteka Komitetu** prezentująca nowe, wycięte z planszy 1984 portrety 5 głównych bohaterów.
- `v06_07_main_menu.png` — **Menu Główne v0.6** w estetyce tablicy administracji na tle nowej mapy osiedla A+C.
- `v06_08_day_phase_heroes_1984.png` — minigra kolejki `DayPhase` z nowymi wyciętymi sylwetkami 1984 Babci z siatką, Kuzyna-kombinatora i Dzieciaka z trzepaka.
