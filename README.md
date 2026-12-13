# Komitet Kolejkowy (v0.3 – Realistyczne Osiedle, Rok 1984)

Humorystyczna, nostalgiczna **strategia osiedlowa 2D pixel-art** stworzona w **Godot Engine 4.8** (GDScript, rozdzielczość bazowa `640 × 360`), osadzona na polskim osiedlu z wielkiej płyty w **kanonicznym roku 1984**.

## Co nowego w v0.3 – Realistyczne Osiedle (1984)

- **Historyczny kanon roku 1984 i prawdziwe izometryczne pojazdy 3/4 z góry (2:1):**
  - Całkowicie przebudowane sprite'y pojazdów w kierunkowych wariantach `NE`, `SW`, `NW`, `SE` — **zero obracania płaskich sprite'ów bocznych** (`rotation == 0.0` dla 100% pojazdów).
  - Pełny przekrój epoki 1984: **Fiat 126p (Maluch)**, **Fiat 125p**, **FSO Polonez 1500**, **Syrena 105**, **Żuk**, **Nysa 522**, **Star 200**, autobusy **Jelcz PR110** i przegubowy **Ikarus 280** (animacja przystanku), pojazdy służb pojawiające się wyłącznie przy wydarzeniach (**Nysa MO**, **Fiat 125p karetka**, **Star straży pożarnej**, **śmieciarka MPO**) oraz 4-klatkowa animowana **furmanka konna** na obrzeżu osiedla.
  - Przebudowany `TrafficSystem.gd` oparty na 5 rzeczywistych trasach **`Path2D`/`Curve2D`**, rzadkim ruchu (0 aut na starcie, zwykle 0–1 osobówka, konfigurowalna gęstość w Opcjach) i wspólnym Y-sorcie.
- **Nowy system ruchu pieszych (`AmbientNPCSystem.gd` z `AStar2D`):**
  - 26-węzłowy graf chodników, alejek podwórka i przejścia dla pieszych dopasowany co do piksela do mapy.
  - 9 zindywidualizowanych mieszkańców z 6-klatkowymi (przód + tył) animacjami i harmonogramami (emeryt, kobieta z siatką, robotnik wsiadający do autobusu, dozorca, dzieci, sprzedawczyni, starsza pani przy kiosku, sąsiad w garażach).
  - Separacja mijających się osób, przepuszczanie pojazdów na przejściu, parasole w deszczu, odśnieżanie zimą.
- **15 rzadkich scenek środowiskowych w tle (`AmbientVignetteSystem.gd`) i smaczki 1984:**
  - M.in. bezprzemocowy pościg milicjanta MO za kieszonkowcem, babcia z gazetą przy kiosku, plotki na ławce, trzepanie dywanu, dzieci grające w piłkę, odlatujące gołębie, sąsiad przy Maluchu, wóz konny, przepełniony śmietnik, poranne butelki mleka pod klatkami, pranie na sznurku, bezpański pies, kłótnia o miejsce parkingowe i wizyta służb.
  - Smaczki architektoniczne: anteny TV Yagi, emaliowane tabliczki `14` i `16`, wieczorne niebieskie ekrany telewizorów z sylwetkami, gołębie na dachu pawilonu.
- **Obowiązkowy postęp dnia (`GameState.can_advance_day()`) bez softlocków:**
  - Koniec z bezkarnym przeskakiwaniem dni — zamknięcie dnia wymaga: min. **2 wykorzystanych punktów akcji**, rozliczenia **Zadania Głównego**, rozstrzygnięcia **Wydarzenia Dnia** i braku aktywnej misji.
  - Przycisk `ZAKOŃCZ DZIEŃ` wyjaśnia przyczyny blokady; każde zadanie i wydarzenie można też jawnie zamknąć jako `NIEZAŁATWIONE` (0 AP, z konsekwencjami fabularnymi/Zaufania), co wyklucza softlock.
  - Po 7. dniu Rozdziału I wyświetla się pełny **Protokół Podsumowania** z osiągnięciami i konsekwencjami porażek.
- **Lżejszy i bardziej angażujący interfejs PRL + Tryb Debugowania Ścieżek (`F3`):**
  - Dyskretne znaczniki lokacji (`22 × 14 px`) zamiast wielkich tabliczek, podświetlenie budynku i papierowy dymek po najechaniu kursorem, kompaktowy Panel Postępu Dnia, animacje rozwijania teczek i pieczątek `ZAŁATWIONE` / `NIEZAŁATWIONE`, interaktywne wyposażenie piwnicy (Telefon, Radio Unitra, Zegar, Mapa, Teczki).
  - Klawisz **`F3`** (lub przełącznik w Opcjach) włącza wizualizację tras `Path2D` i grafu `AStar2D`.
- **Wielokanałowy system Audio (7 magistral + 60 s bezszwowe ambienty):**
  - `default_bus_layout.tres`: `Master`, `Ambience`, `Vehicles`, `NPC`, `SFX`, `UI`, `Music` — każda z oddzielnym suwakiem w Opcjach.
  - Pula 10 równoczesnych odtwarzaczy SFX z tłumieniem odległościowym, wariacją tonu/głośności, krzyżowym wygaszaniem 45–60 s warstw otoczenia/pogody oraz oryginalną 61 s muzyką tła. Szczegóły pochodzenia próbek w [docs/AUDIO_LICENCJE.md](docs/AUDIO_LICENCJE.md).

## Jak uruchomić

1. Otwórz **Godot Engine 4.8** (lub nowszy 4.x).
2. Kliknij **Import** i wskaż `project.godot`.
3. Naciśnij **F5** (scena startowa: `res://scenes/MainMenu.tscn`).
4. Na mapie osiedla klawisz **`F3`** przełącza podgląd tras pojazdów (`Path2D`) i grafu pieszych (`AStar2D`).

## Uruchomienie testów automatycznych (Godot 4.8)

```powershell
Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
```

Wynik weryfikacji v0.3: **109 PASS, 0 FAIL** (czysty `stderr`).

## Dokumentacja projektu

- [CHANGELOG.md](CHANGELOG.md) — pełna historia wersji v0.1 → v0.2 → v0.3.
- [docs/ARCHITEKTURA.md](docs/ARCHITEKTURA.md) — architektura systemów, warstw mapy i sygnałów.
- [docs/RAPORT_TESTOW.md](docs/RAPORT_TESTOW.md) — pełny raport testów automatycznych i wizualnych v0.3.
- [docs/AUDIO_LICENCJE.md](docs/AUDIO_LICENCJE.md) — wykaz 36 zasobów audio, magistral i licencji CC0.
- `docs/screenshots/` — zrzuty ekranu `640 × 360` z Godot 4.8.
