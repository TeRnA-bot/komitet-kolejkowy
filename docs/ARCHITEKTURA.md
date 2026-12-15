# Architektura projektu — Komitet Kolejkowy v0.8 (Godot 4.8)

## Autoloady (`scripts/autoload/`)
- **`GameState.gd`** — jedyne źródło prawdy o stanie kampanii: `building_condition`, zasoby i gospodarka dewizowa (`ResourceSystem`), 9 mieszkańców + zaufanie + rywal (`RelationshipSystem`), rozwój i statusy 5 bohaterów (`MemberProgressionSystem`), kampania 7 dni z pamięcią konsekwencji (`CampaignManager`), misje (`MissionManager`), 3-wyborowe wydarzenia (`RandomEventSystem`), pogoda (`WeatherSystem`), pora dnia (`TimeOfDaySystem`), satyra 1984 (`HumorSystem`), historia wyników wszystkich minigier (`minigame_history`), postęp śledztwa (`investigation_progress`), wynik załadunku Żuka (`last_cargo_result`), `seen_minigame_tutorials` oraz bramka `can_advance_day()`.
- **`GameManager.gd`** — przejścia między 11 scenami głównymi + `MINIGAME_SCENES` (**11 dedykowanych scen minigier** w `scenes/minigames/`), routing misji kampanii na nowe minigry oraz globalny motyw brutalistyczny PRL.
- **`SaveSystem.gd`** — wersjonowany zapis JSON **v5** w `user://saves/` (3 teczki ręczne + `autosave`, pełna kompatybilność wsteczna v2–v4) obejmujący historię minigier, postęp śledztwa i wynik załadunku.
- **`AudioManager.gd`** — 7 magistral audio, przestrzenne tłumienie SFX względem kamery, melancholijna muzyka PRL, `play_error()` oraz przestrzenne **Radio Unitra**.

## Katalog 13 zróżnicowanych minigier (`scripts/minigames/` & `scenes/minigames/`)
Wszystkie dedykowane minigry dziedziczą po **`MinigameBase.gd`** (`OutcomeTier`: `PERFECT`, `SUCCESS`, `PARTIAL`, `FAIL`, punktacja, czas, użyte postacie, trudność, pomijanie powtórzeń tutorialowych, raport końcowy i wspólny zapis konsekwencji w `GameState.minigame_history`):

| Minigra | Scena `.tscn` | Mechanika i sterowanie |
|---|---|---|
| Kolejka 2.0 | `scenes/DayPhase.tscn` | 3 etapy, szacunek zapasów/klientów/czasu, 17 wydarzeń z reakcją, tarcza Babci i 5 ról Komitetu |
| Śledztwo 2D „Wigry 3” | `scenes/minigames/WigryInvestigationMinigame.tscn` | Przygodówka 2D: chodzenie Dzieciakiem (`WASD`/klik `AStar2D`), lupa `[E]`, fałszywe tropy, Notatnik `[TAB]`, Tablica z nitkami |
| Załadunek Żuka A07 | `scenes/minigames/CargoLogisticsMinigame.tscn` | Układanka `6×4` z 6 sprite'ami paczek, lokalna mysz `BoardSurface`, obrót `[R]`/PPM, przestawianie, `Ctrl+Z`, zatwierdzanie |
| **Poczta – Sortowanie (NOWA v0.8)** | `scenes/minigames/PostOfficeMinigame.tscn` | Drag & drop kopert do 6 przegródek, pilne polecone na czas, lupa/spis lokatorów `[L]`, wpływ na relacje |
| **Transport węgla (NOWA v0.8)** | `scenes/minigames/CoalTransportMinigame.tscn` | Widok z góry korytarza piwnicy, fizyczny wózek (`WASD/Strzałki + Shift`), 2 trasy, przeszkody, kałuże i stabilność worków |
| **Kartki żywnościowe (NOWA v0.8)** | `scenes/minigames/RationCardsMinigame.tscn` | Logiczny podział ograniczonej puli kartek (`M-I/C-II/T-I`) między 5 rodzin o sprzecznych priorytetach |
| Naprawa rury | `scenes/minigames/PipeRepairMinigame.tscn` | Refleks i wyczucie czasu: oscylujący wskaźnik + zielone pole w zalewanej piwnicy (zachowana v0.7) |
| Regulacja ogrzewania | `scenes/minigames/HeatingMinigame.tscn` | 3 sprzężone manometry kotłowni + 4 zawory w czasie rzeczywistym (zachowana v0.7) |
| Radio Unitra | `scenes/minigames/RadioTuningMinigame.tscn` | Precyzyjne strojenie skali UKF (`87.5–108 MHz`), dryf fali nośnej i magiczne oko (zachowana v0.7) |
| Naprawa windy | `scenes/RepairMission.tscn` | Logiczna sekwencja modułów i części z 4-stopniowym wynikiem (`elevator_limited`) |
| Zebranie mieszkańców | `scenes/minigames/MeetingSeatingMinigame.tscn` | Łamigłówka społeczna: rozsadzenie 6 gości wokół stołu wg 5 reguł sympatii |
| Zakupy w Pewexie | `scenes/minigames/PewexBudgetMinigame.tscn` | Planowanie budżetu w Bonach Pekao i Dolarach przez 3 tury zmiennych cen + Cinkciarz |
| Kontrola administracji & Konflikt | `scenes/minigames/InspectionAuditMinigame.tscn` / `scenes/ResidentConflict.tscn` | Przeszukiwanie 3 pomieszczeń bloku + klasyfikacja usterek / rozmowy sąsiedzkie z kontekstem kampanii |

## Warstwa świata `2048 × 1138` (`scripts/world/`)
- **Hierarchia warstw:** `GroundLayer (estate_clean_base.png, LINEAR)` → `BuildingsLayer (9 scen InteractiveBuilding)` → `DetailLayer (EstateDetailLayer.gd — 3 poziomy LOD, NEAREST)` → `YSortWorld (NEAREST + Y-Sort: PropsAndTrees [EstatePropsYSort.gd], AmbientNPCs, Traffic, AmbientVignettes)` → `LocationAnims` → `WorldPins` → `DebugPathsOverlay` → `EffectsLayer` → `UILayer`.
- **`AmbientNPCSystem.gd`** — 14 poligonów kolizji `BLOCKED_ZONES`, 46 węzłów `AStar2D`, 3 zebry, twardy audyt `verify_pedestrian_network()`.
- **`TrafficSystem.gd` + `VehicleScaleTest.tscn`** — jednolita skala 16 modeli pojazdów względem 27-px człowieka (Maluch `42 px` → Jelcz PR110 `136 px` → Ikarus 280 `168 px`), 10 ścieżek `Path2D`, audyt `verify_asphalt_paths()` i `verify_scale_hierarchy()`.
- **`HumorSystem.gd` (`scripts/systems/`)** — 44 żarty z epoki 1984 w 10 kategoriach, historia bez powtórzeń i hasła plakatowe.
