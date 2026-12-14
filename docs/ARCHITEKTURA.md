# Architektura projektu — Komitet Kolejkowy v0.7 (Godot 4.8)

## Autoloady (`scripts/autoload/`)
- **`GameState.gd`** — jedyne źródło prawdy o stanie kampanii: `building_condition`, zasoby i gospodarka dewizowa (`ResourceSystem`), 9 mieszkańców + zaufanie + rywal (`RelationshipSystem`), rozwój i statusy 5 bohaterów (`MemberProgressionSystem`), kampania 7 dni z pamięcią konsekwencji (`CampaignManager`), misje (`MissionManager`), 3-wyborowe wydarzenia (`RandomEventSystem`), pogoda (`WeatherSystem`), pora dnia (`TimeOfDaySystem`), satyra 1984 (`HumorSystem`), ustawienia trudności minigier i `seen_minigame_tutorials`, `apply_standalone_minigame_result()` oraz bramka `can_advance_day()`.
- **`GameManager.gd`** — przejścia między 11 scenami głównymi + `MINIGAME_SCENES` (8 dedykowanych scen minigier w `scenes/minigames/`), routing misji kampanii na nowe minigry oraz globalny motyw brutalistyczny PRL.
- **`SaveSystem.gd`** — wersjonowany zapis JSON v4 w `user://saves/` (3 teczki ręczne + `autosave`).
- **`AudioManager.gd`** — 7 magistral audio, przestrzenne tłumienie SFX względem kamery, melancholijna muzyka PRL oraz przestrzenne **Radio Unitra**.

## Uniwersalny system minigier (`scripts/minigames/` & `scenes/minigames/`)
Wszystkie nowe minigry dziedziczą po **`MinigameBase.gd`** (`OutcomeTier`: `PERFECT`, `SUCCESS`, `PARTIAL`, `FAIL`, punktacja, czas, trudność, pomijanie powtórzeń tutorialowych, raport końcowy i zapis konsekwencji w `GameState`), posiadając odrębne sceny, oprawy i mechaniki:

| Minigra | Scena `.tscn` | Mechanika i oprawa |
|---|---|---|
| 6.1 Naprawa rury | `scenes/minigames/PipeRepairMinigame.tscn` | Refleks i precyzja: chwiejący wskaźnik + zielone pole w zalewanej piwnicy (4 etapy) |
| 6.2 Naprawa windy | `scenes/RepairMission.tscn` | Logiczna sekwencja modułów i części z 4-stopniowym wynikiem (`elevator_limited`) |
| 6.3 Regulacja ogrzewania | `scenes/minigames/HeatingMinigame.tscn` | 3 sprzężone manometry kotłowni (Temperatura/Ciśnienie/Przepływ) + 4 zawory w czasie rzeczywistym |
| 6.4 Zaginiony Wigry 3 | `scenes/minigames/WigryInvestigationMinigame.tscn` | Eksploracja 4 lokacji + tablica korkowa z czerwonymi nitkami łączącymi 3 pary dowodów |
| 6.5 Dostawa towaru | `scenes/minigames/CargoLogisticsMinigame.tscn` | Przestrzenna układanka skrzynek różnych kształtów z obrotem `[R]` na pace Żuka `6×4` |
| 6.6 Radio Unitra | `scenes/minigames/RadioTuningMinigame.tscn` | Precyzyjne strojenie analogowej skali UKF (`87.5–108 MHz`), dryf fali nośnej i magiczne oko |
| 6.7 Zebranie mieszkańców | `scenes/minigames/MeetingSeatingMinigame.tscn` | Łamigłówka społeczna: rozsadzenie 6 mieszkańców wokół stołu Komitetu wg 5 reguł sympatii |
| 6.8 Zakupy w Pewexie | `scenes/minigames/PewexBudgetMinigame.tscn` | Planowanie budżetu w Bonach Pekao i Dolarach przez 3 tury zmiennych cen + Cinkciarz Waldek |
| 6.9 Kontrola administracji | `scenes/minigames/InspectionAuditMinigame.tscn` | Przeszukiwanie 3 pomieszczeń bloku, wykrywanie 6 usterek, klasyfikacja `PILNE/DROBNE` i naprawy |
| 6.10 Konflikt sąsiedzki | `scenes/ResidentConflict.tscn` | Rozbudowany dialog z obserwacją rozmówców, kontekstem `story_flags` i 4 drogami rozwiązania |
| Kolejka 2.0 | `scenes/DayPhase.tscn` | 3 etapy (`Przed dostawą` → `Dostawa` → `Sprzedaż`), 3 trudności, 12 wydarzeń, 3 interakcje |

## Warstwa świata `2048 × 1138` (`scripts/world/`)
- **Hierarchia warstw:** `GroundLayer (estate_clean_base.png, NEAREST)` → `BuildingsLayer (9 scen InteractiveBuilding)` → `DetailLayer (EstateDetailLayer.gd — 3 poziomy LOD)` → `YSortWorld (AmbientNPCs, Traffic, AmbientVignettes)` → `LocationAnims` → `WorldPins` → `DebugPathsOverlay` → `EffectsLayer` → `UILayer`.
- **`AmbientNPCSystem.gd`** — 14 poligonów kolizji `BLOCKED_ZONES`, 46 węzłów `AStar2D`, 3 zebry, twardy audyt `verify_pedestrian_network()`, bezpieczne omijanie i bezdymkowe gesty sytuacyjne.
- **`TrafficSystem.gd` + `VehicleScaleTest.tscn`** — jednolita skala świata pojazdów względem 27-px człowieka (Maluch `42 px` → Jelcz PR110 `136 px` → przegubowy Ikarus 280 `168 px`), 10 ścieżek `Path2D`, audyt `verify_asphalt_paths()` i `verify_scale_hierarchy()`.
- **`HumorSystem.gd` (`scripts/systems/`)** — 44 żarty z epoki 1984 w 10 kategoriach, historia bez powtórzeń, żarty reaktywne na `story_flags` i hasła plakatowe.
