# Architektura projektu — Komitet Kolejkowy v0.6 (Godot 4.8)

## Autoloady (`scripts/autoload/`)
- **`GameState.gd`** — jedyne źródło prawdy o stanie kampanii: `building_condition` (`0–100`), zasoby i gospodarka dewizowa Pewexu (`ResourceSystem`), relacje 9 mieszkańców w tym Cinkciarza Waldka + zaufanie + rywal (`RelationshipSystem`), rozwój i dostępność 5 bohaterów (`MemberProgressionSystem`), kampania 7 dni z flagami `story_flags` (`CampaignManager`), katalog misji (`MissionManager`), 3-wyborowe wydarzenia i decyzje lokacyjne (`RandomEventSystem`), pogoda (`WeatherSystem`), pora dnia (`TimeOfDaySystem`), handel `execute_pewex_or_cinkciarz_trade()` oraz nadrzędna bramka `can_advance_day()`.
- **`GameManager.gd`** — przejścia między 11 głównymi scenami i globalny motyw brutalistyczny PRL.
- **`SaveSystem.gd`** — wersjonowany zapis JSON v4 w `user://saves/` (3 teczki ręczne + `autosave`), zapisujący również dolary, bony Pekao, towary z Pewexu i relacje 9 mieszkańców, z walidacją uszkodzonych plików i kompatybilnością wsteczną v2/v3.
- **`AudioManager.gd`** — 7 magistral audio (`Master`, `Ambience`, `Vehicles`, `NPC`, `SFX`, `UI`, `Music`), pula 10 równoczesnych odtwarzaczy SFX z tłumieniem przestrzennym względem kamery `Camera2D`, melancholijne kompozycje PRL oraz zintegrowany `RadioUnitraSystem` (5 odbiorników na mapie `2048×1138`).

## Główne sceny (`scenes/`)
| Scena | Kontroler | Rola |
|---|---|---|
| `MainMenu.tscn` | `MainMenu.gd` | Tablica informacyjna v0.6 na tle nowej mapy A+C, archiwum zapisów, opcje (7 suwaków audio, ruch 1984, debug `[F3]`) |
| `MorningPlanning.tscn` | `MorningPlanningController.gd` | Poranne zebranie w piwnicy, bezkonfliktowy przydział 5 bohaterów, zapasy kolejkowe |
| `NeighborhoodHub.tscn` | `NeighborhoodController.gd` | Warstwowa mapa osiedla `2048 × 1138` (układ A+C, 9 scen budynków, 25 pełnych lokacji, 3-poziomowa `Camera2D`, ruch, piesi, 23 scenki, Pewex + Cinkciarz, Kartoteka 9 Mieszkańców, Radio Unitra) |
| `scenes/buildings/*.tscn` (9 scen) | `InteractiveBuilding.gd` | Osobne interaktywne sceny budynków: `PewexBuilding`, `PssSpolemBuilding`, `KioskRuchuBuilding`, `CentralCourtyardBuilding`, `BoilerHouseBuilding`, `ClinicBuilding`, `SchoolBuilding`, `GaragesBuilding`, `MarketStallsBuilding` |
| `DayPhase.tscn` | `DayPhaseController.gd` | Minigra taktycznej kolejki z nowymi wyciętymi sylwetkami 1984 Babci, Kuzyna i Dzieciaka |
| `RepairMission.tscn` | `RepairMissionController.gd` | Minigra logiczna napraw (Winda, Kotłownia, Instalacje) |
| `WaterLeakMission.tscn` | `WaterLeakMissionController.gd` | Minigra w piwnicy: ratowanie kartonów, wiadro, 3 zawory, opaska uszczelniająca |
| `InvestigationMission.tscn` | `InvestigationMissionController.gd` | Śledztwo Dzieciaka (*Wigry 3*) oraz 4-punktowa *Kontrola administracji spółdzielni* |
| `ResidentConflict.tscn` | `ResidentConflictController.gd` | System dialogowy konfliktów sąsiedzkich i sporów z Blokiem nr 16 |
| `EveningSummary.tscn` | `EveningSummaryController.gd` | Papierowy raport wieczorny ze Stanem Technicznym, relacjami, barterem i ulepszeniami |
| `ChapterSummary.tscn` | `ChapterSummaryController.gd` | Protokół końcowy 7-dniowej kampanii „Zima idzie” |
| `ResultsScreen.tscn` | `ResultsScreen.gd` | Podsumowanie samodzielnej minigry kolejki |

## Warstwa świata `2048 × 1138` (`scripts/world/`)
- **Hierarchia warstw w `NeighborhoodHub.tscn`:** `GroundLayer (estate_clean_base.png 2048×1138)` → `BuildingsLayer (9 scen InteractiveBuilding)` → `YSortWorld (AmbientNPCs, Traffic, AmbientVignettes)` → `LocationAnims (unshaded)` → `WorldPins (unshaded)` → `DebugPathsOverlay` → `EffectsLayer (WeatherOverlay)` → `UILayer`.
- `TrafficSystem.gd` — 10 skalibrowanych tras `Path2D`/`Curve2D` (pas SE/NW głównej alei, autobusy z 2 przystankami, ulica poprzeczna NE/SW, zatoka dostawcza przy PSS Społem/Pewexie, dojazdy służb pod Garaże i Przychodnię, obrzeżna trasa furmanki konnej), 16 modeli pojazdów 1984 + furmanka w 4 kierunkach osi (`rotation == 0.0`), metoda obiektywnego audytu `verify_asphalt_paths(mask_img)`.
- `AmbientNPCSystem.gd` — 36-węzłowy graf chodników `AStar2D` z 3 przejściami zebra (`[6, 18, 25]`), wejściem na Centralne Podwórko przez otwartą bramę wschodnią i 15 unikalnymi mieszkańcami (w tym Cinkciarzem i Milicjantem).
- `AmbientVignetteSystem.gd` — 23 rzadkie scenki środowiskowe 1984 (w tym `cinkciarz_pewex`) z warunkami pory dnia, pogody i cooldownem.
- `LocationAnimationController.gd` — dym z wysokiego biało-czerwonego komina kotłowni `(1836, 56)`, nutki Radia Unitra przy mieszkaniu Babci `(930, 615)`, wieczorne okna bloków, witryny Pewexu i PSS Społem oraz latarnie.

## Struktura katalogu assetów (`assets/`)
```text
assets/
  backgrounds/   neighborhood_reference.png, ground/estate_clean_base.png, roads/road_mask_2048x1138.png, sidewalks/
  buildings/     residential/, commercial/, industrial/, services/
  vehicles/      cars/, buses/, vans/, services/, horse_cart/
  characters/    main/, residents/, workers/, services/
  shops/         pewex/, spolem/, ruch/, bakery/, butcher/
  props/         playground/, streets/, garages/, courtyard/, market/
  signage/       shop_signs/, street_signs/, posters/
  sprites/       (aktywne ścieżki kompatybilnościowe wykorzystywane przez sceny i testy)
  portraits/, icons/, audio/, fonts/
```
