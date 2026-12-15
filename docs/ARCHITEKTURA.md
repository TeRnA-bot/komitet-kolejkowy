# Architektura projektu — Komitet Kolejkowy v0.9 (Godot 4.8)

## Autoloady (`scripts/autoload/`)
- **`GameState.gd`** — jedyne źródło prawdy o stanie kampanii: `building_condition`, `ResourceSystem`, `RelationshipSystem`, `MemberProgressionSystem` (z `is_resting()` / `wake_from_rest()`), `CampaignManager` (rotacja 7 dni `daily_minigame_rotation`, `campaign_seed`), `MissionManager`, `RandomEventSystem`, `WeatherSystem`, `TimeOfDaySystem`, `HumorSystem`, **`MinigameRewardSystem`** (`rewards`), **`CommitteeChronicle`** (`chronicle`), rejestr limitów dziennych **`minigame_attempts_by_day`**, `daily_cargo_orders`, `daily_coal_layouts`, `minigame_history`, `investigation_progress`, `last_cargo_result`, `seen_minigame_tutorials` oraz `can_advance_day()`.
- **`GameManager.gd`** — przejścia między 11 scenami głównymi + 11 dedykowanymi scenami minigier z globalną bramką limitu 1 próby dziennie (po `minigame_id`, bez zużycia próby przy błędzie ładowania sceny).
- **`SaveSystem.gd`** — wersjonowany zapis JSON **v6** w `user://saves/` (3 teczki ręczne + `autosave`, pełna kompatybilność wsteczna v2–v5) obejmujący Kronikę, nagrody, limity dzienne, rotację, zamówienia Żuka i układy piwnicy Węgla.
- **`AudioManager.gd`** — 7 magistral audio, przestrzenne tłumienie SFX, melancholijna muzyka PRL oraz przestrzenne Radio Unitra.

## Nowe systemy v0.9 (`scripts/systems/` i `scripts/ui/`)
- **`MinigameRewardSystem.gd`** — katalog 11 tematycznych nagród dla wszystkich minigier zależnych od `OutcomeTier`, z twardą jednorazowością (`claimed_rewards`) i obsługą jednorazowego wydarzenia wieczornego „Domowy obiad u Pani Halinki” (`EveningSummaryController.gd`).
- **`CommitteeChronicle.gd`** — chronologiczny rejestr wpisów z 1984 r. (`format_date_1984`), kontrolą unikalności po `id`, odmianą polską dla realnych składów (`_verb()`), powiązaniem z lokacjami mapy, integracją z Radiem Unitra (`record_radio_broadcast()`) i kontekstowymi smaczkami PRL.
- **`ChroniclePanel.gd`** — pełnoekranowy zeszyt w kratkę otwierany z `NeighborhoodController` (przycisk `Kronika`), z portretami, filtrami, stronnicowaniem i sygnałem `focus_location_requested` centrującym kamerę na powiązanej lokacji.

## Katalog 13 minigier (`scripts/minigames/` & `scenes/minigames/`)
Wszystkie dedykowane minigry dziedziczą po **`MinigameBase.gd`** (rejestracja próby przy starcie i oznaczenie `abandoned` przy przedwczesnym wyjściu, wspólne rozliczenie `process_minigame_reward_and_chronicle()`, animowana sekcja `★ DODATKOWA NAGRODA`):

| Minigra | Scena `.tscn` | Mechanika v0.9 |
|---|---|---|
| **Zebranie mieszkańców (v0.9)** | `scenes/minigames/MeetingSeatingMinigame.tscn` | Jedno źródło `get_pair_relationship()`, 3 kolory + legenda, 6 portretów, 2 warianty (720 permutacji), premia `+2 Zaufania` |
| **Załadunek Żuka A07 (v0.9)** | `scenes/minigames/CargoLogisticsMinigame.tscn` | 9 typów paczek z teksturami (`1×4`, `3×2`, `1×1`…), 3 tryby, losowy generator + solver **backtracking**, zapis zestawu dnia |
| **Transport węgla (v0.9)** | `scenes/minigames/CoalTransportMinigame.tscn` | 13 tekstur piwnicy PRL `1360×480 px`, kamera za metalowym wózkiem, dozorca, losowe przeszkody walidowane **BFS** (`CART_HALF`) |
| **Śledztwo 2D „Wigry 3” (v0.9)** | `scenes/minigames/WigryInvestigationMinigame.tscn` | Kolizje stóp `KID_FOOT_HALF`, korytarze chodników, debug `[F3]`, 8 wieloznacznych tropów, odrzucanie sprzeczności i 3 hipotezy |
| **Radio Unitra (v0.9)** | `scenes/minigames/RadioTuningMinigame.tscn` | 5 warstw WAV (`Static/Crackle/Voice/Signal/Hum`), 8 polskich audycji 1984, magiczne oko `EM84`, faza `PLAYBACK` → wpis w Kronice |
| Kolejka 2.0 | `scenes/DayPhase.tscn` | 3 etapy, szacunek zapasów, 17 wydarzeń z reakcją, tarcza Babci i 5 ról Komitetu |
| Poczta – Sortowanie | `scenes/minigames/PostOfficeMinigame.tscn` | Drag & drop kopert do 6 przegródek, polecone na czas, lupa `[L]` + kontakt na Poczcie |
| Kartki żywnościowe | `scenes/minigames/RationCardsMinigame.tscn` | Logiczny podział puli kartek (`M-I/C-II/T-I`) między 5 rodzin + premia `+2 Zaufania` |
| Naprawa rury | `scenes/minigames/PipeRepairMinigame.tscn` | Oscylujący wskaźnik w zalewanej piwnicy + odblokowanie obiadu u Pani Halinki |
| Regulacja ogrzewania | `scenes/minigames/HeatingMinigame.tscn` | 3 sprzężone manometry kotłowni + bonus oszczędności opału na kolejny dzień |
| Naprawa windy | `scenes/RepairMission.tscn` | Logiczna sekwencja modułów i części z 4-stopniowym wynikiem |
| Zakupy w Pewexie | `scenes/minigames/PewexBudgetMinigame.tscn` | Planowanie budżetu w Bonach Pekao i Dolarach + rabat Cinkciarza |
| Kontrola administracji & Konflikt | `scenes/minigames/InspectionAuditMinigame.tscn` / `scenes/ResidentConflict.tscn` | Przeszukiwanie 3 pomieszczeń bloku + pochwała protokołu / dialogi sąsiedzkie |

## Warstwa świata `2048 × 1138` (`scripts/world/`)
- **`AmbientNPCSystem.gd` (v0.9)** — 14 poligonów kolizji `BLOCKED_ZONES`, 46 węzłów `AStar2D`, 3 zebry, **6 spójnych podgrafów strefowych `ZONE_NODES`** (`12` mieszkańców przypisanych do stref + `3` jawne służby międzystrefowe), audyty `verify_pedestrian_network()` oraz `verify_zone_confinement()`.
- **`TrafficSystem.gd` + `VehicleScaleTest.tscn`** — jednolita skala 16 modeli pojazdów względem 27-px człowieka (Maluch `42 px` → Jelcz PR110 `136 px` → Ikarus 280 `168 px`), 10 ścieżek `Path2D`, audyty `verify_asphalt_paths()` i `verify_scale_hierarchy()`.
- **`EstateDetailLayer.gd` + `EstatePropsYSort.gd`** — 3 poziomy LOD (`0.3125× ↔ 0.5× ↔ 1.0×`), filtr `LINEAR` dla ilustracyjnego tła i `NEAREST` + Y-sort dla obiektów i postaci.
