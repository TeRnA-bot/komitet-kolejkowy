# Komitet Kolejkowy — v0.6 „Nasze Osiedle 1984”

Humorystyczna, nostalgiczna strategia osiedlowa 2D pixel-art w **Godot Engine 4.8** (GDScript, rozdzielczość bazowa `640 × 360` ze skalowaniem `nearest` bez rozmywania pikseli), osadzona na polskim osiedlu z wielkiej płyty w **1984 roku**.

## Co nowego w wersji v0.6 – Nasze Osiedle 1984

1. **Nowa warstwowa mapa osiedla `2048 × 1138` (układ urbanistyczny A+C):**
   - Pełna integracja zatwierdzonego układu przestrzennego: **Centralne Podwórko** (czworobok bloków z wielkiej płyty, trzepak, piaskownica, ławki), **Centrum Handlowe** (**PEWEX**, **PSS Społem**, **Kiosk Ruchu**, Piekarnia, Sklep mięsny, Bar mleczny), **Zaplecze Techniczne** (kotłownia z kominem, garaże, warsztat), **Centrum Społeczne** (przychodnia, szkoła, boiska, administracja) oraz **Targowisko osiedlowe**.
   - **Zero zdublowanych pojazdów:** oczyszczono nawierzchnię asfaltu (`assets/backgrounds/ground/estate_clean_base.png`) z 9 statycznych pojazdów tła, oddzielając warstwę jezdną od dynamicznych pojazdów i pieszych.
   - **3-poziomowa kamera `Camera2D`:** `0.3125×` (*Całe osiedle*) ↔ `0.62×` (*Osiedle*) ↔ `1.0×` (*Bliskie zbliżenie 1:1*) obsługiwana kółkiem myszy, klawiszem `[M]` lub przyciskiem na dolnym pasku, z przesuwaniem `WASD` / strzałkami / PPM.

2. **9 osobnych scen budynków/sklepów i 25 pełnych lokacji (ZERO skrótów w UI):**
   - Wydzielone interaktywne sceny w `scenes/buildings/`: `PewexBuilding.tscn`, `PssSpolemBuilding.tscn`, `KioskRuchuBuilding.tscn`, `CentralCourtyardBuilding.tscn`, `BoilerHouseBuilding.tscn`, `ClinicBuilding.tscn`, `SchoolBuilding.tscn`, `GaragesBuilding.tscn` oraz `MarketStallsBuilding.tscn`.
   - Pełne polskie nazwy na mapie i w całym UI — wyeliminowano wszystkie skróty (`KR`, `PSS`, `PWX`, `HQ`, `TRZ`, `GAR`, `BUS`, `B14`, `B16`, `SP`, `WAR`, `PL`, `M`).

3. **Gospodarka dewizowa Pewexu i Cinkciarz Waldek:**
   - Nowe zasoby z epoki w `ResourceSystem.gd` i na `TopStatusBar`: **Dolary (`$`)**, **Bony towarowe Pekao** oraz **Towary z Pewexu** (kawa ziarnista i czekolada, kasety i kosmetyki, dżinsy i podzespoły RTV).
   - **9. indywidualny mieszkaniec osiedla: Waldek spod Pewexu (Cinkciarz)** — widoczny na chodnikach przed Pewexem i na Targowisku, z dedykowanym sprite'em 6-klatkowym (`npc_cinkciarz.png`), portretem, scenką środowiskową oraz humorystyczną, umowną wymianą barterowo-dewizową wpływającą na Podejrzenia i Zaufanie.

4. **16 modeli pojazdów 1984 w pełnej perspektywie izometrycznej 3/4 + furmanka konna:**
   - Wyodrębnione z planszy referencyjnej (czyste PNG z alfą, bez artefaktów) oraz spójne warianty służb 1984 w 4 kierunkach osi dróg (`SE`/`SW`/`NW`/`NE`, `rotation == 0.0`):
     - **Osobowe:** Fiat 126p, Fiat 125p, FSO Polonez, rzadka Syrena 105.
     - **Dostawcze:** Żuk A07, Nysa 522, Star 200.
     - **Autobusy:** Jelcz PR110, Ikarus 280, rzadki regionalny **Jelcz 043 „Ogórek”**.
     - **Służby:** Fiat 125p MO, Nysa MO, Karetka Nysa, Straż Pożarna Star 200, Śmieciarka MPO, Żuk techniczny + rzadka **furmanka konna** na obrzeżu osiedla.
   - 10 skalibrowanych tras `Path2D`/`Curve2D` z twardym audytem na masce asfaltu `data/road_mask_2048x1138.png`: **`3648 / 3648` próbek (100,0%, `off = 0`) na asfalcie**.

5. **Nowe historyczne sylwetki i portrety 5 głównych bohaterów 1984 + 15 pieszych AStar2D + 23 scenki:**
   - Wyodrębnione z planszy koncepcyjnej 1984 sylwetki i portrety `48×48` dla **Babci z siatką, Kuzyna-kombinatora, Dzieciaka z trzepaka, Wujka z wąsem i Sąsiada ze stołkiem** (zintegrowane w Kartotece, na mapie, w planowaniu i w minigrze kolejki `DayPhase`).
   - 36-węzłowy graf chodników `AStar2D` z 3 przejściami zebra, wejściem na Centralne Podwórko przez otwartą wschodnią bramę (zero wchodzenia na ściany budynków!) i 15 mieszkańcami.
   - 23 rzadkie scenki środowiskowe (w tym nowa scenka *Cinkciarz pod Pewexem*).

6. **Zachowane w 100% mechaniki kampanii „Zima idzie” (7 dni):**
   - 5 silników misji (`DayPhase`, `RepairMission`, `WaterLeakMission`, `InvestigationMission`, `ResidentConflict`), Stan Techniczny Budynku, `SaveSystem` v4 (zapisujący również dolary, bony Pekao, towary Pewexu i 9 relacji), 6 wariantów pogody, 4 pory dnia, melancholijna muzyka PRL i przestrzenne **Radio Unitra** w 5 punktach nowej mapy.

## Uruchamianie i testy (Godot 4.8)

- Otwórz `project.godot` w **Godot Engine 4.8** i naciśnij **F5** (scena startowa `res://scenes/MainMenu.tscn`).
- Sterowanie na mapie osiedla: `WASD` / strzałki / przeciąganie PPM lub ŚPM przesuwa kamerę, kółko myszy lub `[M]` przełącza 3 poziomy przybliżenia (`0.3125×` ↔ `0.62×` ↔ `1.0×`), `[F3]` włącza nakładkę debugowania tras `Path2D` i grafu `AStar2D`.
- Testy automatyczne headless:
  ```powershell
  Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
  ```
  Wynik: **85 PASS, 0 FAIL**, `EXIT=0`, czysty `stderr`.

## Dokumentacja

- [CHANGELOG.md](CHANGELOG.md) — pełna historia zmian v0.1 → v0.6
- [docs/ARCHITEKTURA.md](docs/ARCHITEKTURA.md) — opis scen, warstwowej mapy `2048 × 1138`, katalogu assetów i systemów
- [docs/RAPORT_TESTOW.md](docs/RAPORT_TESTOW.md) — raport 85 testów i ręcznej weryfikacji 8 zrzutów ekranu v0.6
- [docs/AUDIO_LICENCJE.md](docs/AUDIO_LICENCJE.md) — katalog dźwięków, licencje CC0 i polityka praw autorskich
- [docs/RADIO_PLAYLISTA.md](docs/RADIO_PLAYLISTA.md) — jak dodać własną legalną playlistę do Radia Unitra
