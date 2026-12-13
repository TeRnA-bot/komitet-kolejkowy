# Architektura projektu — Komitet Kolejkowy v0.4 (Godot 4.8)

## Autoloady (`scripts/autoload/`)
- **`GameState.gd`** — jedyne źródło prawdy o stanie kampanii: `building_condition` (`0–100`), zasoby (`ResourceSystem`), relacje 8 mieszkańców + zaufanie + rywal (`RelationshipSystem`), rozwój i dostępność 5 bohaterów (`MemberProgressionSystem`), kampania 7 dni z flagami `story_flags` (`CampaignManager`), katalog misji (`MissionManager`), 3-wyborowe wydarzenia i decyzje lokacyjne (`RandomEventSystem`), pogoda (`WeatherSystem`), pora dnia (`TimeOfDaySystem`) oraz nadrzędna bramka `can_advance_day()`.
- **`GameManager.gd`** — przejścia między 11 głównymi scenami, w tym nowymi `WaterLeakMission.tscn` i `InvestigationMission.tscn`, oraz globalny motyw brutalistyczny PRL.
- **`SaveSystem.gd`** — wersjonowany zapis JSON v4 w `user://saves/` (3 teczki ręczne + `autosave`), pełna walidacja uszkodzonych plików, kompatybilność wsteczna z v2/v3.
- **`AudioManager.gd`** — 7 magistral audio (`Master`, `Ambience`, `Vehicles`, `NPC`, `SFX`, `UI`, `Music`), pula 10 równoczesnych odtwarzaczy SFX z tłumieniem odległościowym względem pozycji kamery `Camera2D`, rotacja melancholijnych kompozycji PRL oraz zintegrowany `RadioUnitraSystem`.

## Główne sceny (`scenes/`)
| Scena | Kontroler | Rola |
|---|---|---|
| `MainMenu.tscn` | `MainMenu.gd` | Tablica informacyjna v0.4, archiwum zapisów, opcje (7 suwaków audio, ruch 1984, debug `[F3]`) |
| `MorningPlanning.tscn` | `MorningPlanningController.gd` | Poranne zebranie w piwnicy, bezkonfliktowy przydział 5 bohaterów, zapasy kolejkowe |
| `NeighborhoodHub.tscn` | `NeighborhoodController.gd` | Centralna mapa `1280 × 720` (24 lokacje, `Camera2D`, ruch, piesi, 22 scenki, Kartoteka Mieszkańców, widget Radia Unitra) |
| `DayPhase.tscn` | `DayPhaseController.gd` | Minigra taktycznej kolejki (Babcia, Kuzyn, Dzieciak, Cwaniak, Patrol MO) |
| `RepairMission.tscn` | `RepairMissionController.gd` | Minigra logiczna napraw (Winda, Kotłownia, Instalacje) |
| `WaterLeakMission.tscn` | `WaterLeakMissionController.gd` | **NOWA v0.4:** Animowana piwnica — ratowanie kartonów, wiadro, 3 zawory, opaska uszczelniająca |
| `InvestigationMission.tscn` | `InvestigationMissionController.gd` | **NOWA v0.4:** Śledztwo Dzieciaka (*Wigry 3*) oraz 4-punktowa *Kontrola administracji spółdzielni* |
| `ResidentConflict.tscn` | `ResidentConflictController.gd` | System dialogowy konfliktów sąsiedzkich i sporów z Blokiem nr 16 |
| `EveningSummary.tscn` | `EveningSummaryController.gd` | Papierowy raport wieczorny ze Stanem Technicznym, relacjami, barterem i ulepszeniami |
| `ChapterSummary.tscn` | `ChapterSummaryController.gd` | Protokół końcowy 7-dniowej kampanii „Zima idzie” |
| `ResultsScreen.tscn` | `ResultsScreen.gd` | Podsumowanie samodzielnej minigry kolejki |

## Warstwa świata `1280 × 720` (`scripts/world/`)
- `TrafficSystem.gd` — 8 skalibrowanych tras `Path2D`/`Curve2D` (w tym dedykowana zatoka autobusowa `bus_lane_sw`, zatoka dostawcza `delivery_shop`, polna droga furmanki `horse_cart`), `rotation = 0.0`, metoda obiektywnego audytu `verify_asphalt_paths(mask_img)`.
- `AmbientNPCSystem.gd` — 36-węzłowy graf chodników `AStar2D` z 2 przejściami zebra (`[23, 26]`) i 13 unikalnymi mieszkańcami 1984.
- `AmbientVignetteSystem.gd` — 22 rzadkie scenki środowiskowe 1984 z warunkami pory dnia, pogody i cooldownem.
- `LocationAnimationController.gd` — dym kotłowni i piekarni, anteny TV, tabliczki 4 bloków, nutki Radia Unitra, wieczorne okna/latarnie (renderowane `LIGHT_MODE_UNSHADED` w przestrzeni świata).
- `RadioUnitraSystem.gd` (`scripts/systems/`) — przestrzenne odtwarzanie z 5 odbiorników na mapie + ładowanie legalnej playlisty użytkownika z `user://radio_playlist/playlist.json`.
