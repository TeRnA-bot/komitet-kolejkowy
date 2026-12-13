# Raport testów i weryfikacji wizualnej — Komitet Kolejkowy v0.4

- **Silnik:** Godot Engine `v4.8.stable.official.6b1d9928d` (Windows 64-bit)
- **Import zasobów (`--headless --import`):** `EXIT=0`, czysty `stderr`
- **Testy automatyczne (`res://tests/SmokeTest.tscn`):** **`74 PASS, 0 FAIL`**, `EXIT=0`, pusty `stderr`

## Podsumowanie bloków testowych (`tests/smoke_test.gd`)

1. **Sceny i assety v0.4 (25 PASS):** wszystkie 20 scen `.tscn`, mapa `bg_estate_1280x720.png` (`1280×720`), 5 odświeżonych bohaterów 1984 (`192×32` + portrety), 8 nowych mieszkańców (`144×32`), 5 nowych rekwizytów (kot, wózek, Wigry 3, roboty, Unitra) oraz 26 kierunkowych sprite'ów 3/4 pojazdów 1984.
2. **Audio, melancholijna muzyka i Radio Unitra (11 PASS):** 7 magistral audio, 38 załadowanych strumieni, długość nowych melancholijnych kompozycji `63,5 s` i `66,0 s` (`≥ 60 s`), przestrzenne Radio Unitra (słyszalne przy mieszkaniu Babci `(560, 198)`, niesłyszalne na końcu mapy `(1240, 700)`), przełączanie utworów i obecność `user://radio_playlist/playlist_example.json`.
3. **Pełne nazwy lokacji, brak skrótów i kamera 1280×720 (4 PASS):** 24 lokacje na mapie, **ZERO** zakazanych skrótów (`KR`, `HQ`, `TRZ`, `GAR`, `BUS`, `B14`, `B16`, `SP`, `WAR`, `PL`, `M`) w UI i kodzie lokacji, płynne przełączanie `Camera2D` `0.5× ↔ 1.0×`.
4. **Twardy test kalibracji asfaltu (3 PASS):**
   - Weryfikacja `TrafficSystem.verify_asphalt_paths()` na masce asfaltu `res://data/road_mask_1280x720.png`:
   - **`checked = 3006, off = 0` (100,0% punktów tras i obu krawędzi kół autobusu na asfalcie!)**
   - `rotation == 0.0` dla 100% pojazdów; 36-węzłowy graf `AStar2D` przeprowadza 13 pieszych między Blokiem nr 14 a Blokiem nr 16 przez pasy zebra.
5. **22 scenki środowiskowe 1984 (2 PASS):** wszystkie 22 scenki rejestrują się i uruchamiają bez błędów.
6. **Nowe minigry, Stan Techniczny i decyzje fabularne (12 PASS):**
   - `WaterLeakMission.tscn` (*Woda w piwnicy*) — ocalenie kartonów, zawór, opaska, wzrost Stanu Technicznego i flaga `leak_fixed`.
   - `InvestigationMission.tscn` (*Wigry 3* i *Kontrola administracji*) — tropy, dedukcja (`wigry_found`), 4 punkty kontroli (`inspection_passed`).
   - Pamięć konsekwencji między dniami (`elevator_ignored` obniża Stan Techniczny w Dniu 2).
   - 3-wyborowe wydarzenie *„Uszkodzone drzwi do piwnicy”* i decyzje lokacyjne z wymianą zasobów.
7. **Kartoteka 8 Mieszkańców, SaveSystem v4 i 7-dniowa kampania „Zima idzie” (15 PASS):** zapis i odtworzenie Stanu Technicznego, relacji 8 mieszkańców i `story_flags`; wszystkie 7 dni przechodzą przez `can_advance_day()` aż do Protokołu Końcowego „ZIMA IDZIE”.
8. **Regresja balansu kolejki (2 PASS):** aktywny gracz wygrywa `4/4`, AFK przegrywa `0/4`.

## Zweryfikowane zrzuty ekranu (`docs/screenshots/`)

Wszystkie 7 zrzutów (`640 × 360`) przechwycono w rzeczywistym oknie OpenGL Godot 4.8 i poddano ręcznej inspekcji wizualnej:
- `v04_01_full_estate_overview.png` — całe rozbudowane osiedle `1280×720` (tryb `0.5×`), 24 piny bez skrótów, `TopStatusBar` ze Stanem Technicznym i widget Radia Unitra.
- `v04_02_bus_asphalt_debug.png` — zbliżenie `1:1` z nakładką `[F3]`: **autobus Jelcz PR110 stoi wszystkimi kołami na asfalcie w zatoce przystankowej**, Fiat 126p na pasie przeciwnym również 100% na asfalcie.
- `v04_03_location_and_decisions.png` — okno *„Siedziba Komitetu Osiedlowego – piwnica”* z pełną nazwą, Dozorcą Kazimierzem i 3-wyborowym wydarzeniem *„Uszkodzone drzwi do piwnicy”*.
- `v04_04_residents_roster_1984.png` — Kartoteka 8 Mieszkańców z portretami 1984, harmonogramami i skutkami w rozgrywce.
- `v04_05_water_leak_minigame.png` — nowa minigra *„Woda w piwnicy”* (pęknięta rura, krople, kałuża, kartony na regale, sąsiedzi, 3 zawory).
- `v04_06_wigry_investigation.png` — nowa minigra *„Zaginiony rower Wigry 3”* (Dzieciak 1984, Pan Stefan, zeznania i notatnik tropów).
- `v04_07_radio_unitra_vignettes.png` — Blok nr 14 z aktywnym Radio Unitra, kompaktowym papierowym dymkiem hover z pełną nazwą lokacji (poprawionym po pierwszej inspekcji!), rowerem Wigry 3 i autobusem na asfalcie.
