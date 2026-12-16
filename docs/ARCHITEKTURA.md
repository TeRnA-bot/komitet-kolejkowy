# Architektura projektu — Komitet Kolejkowy v1.0 (Godot 4.8)

## Autoloady (`scripts/autoload/`)
- **`GameState.gd`** — jedyne źródło prawdy o stanie kampanii: `building_condition`, `ResourceSystem`, `RelationshipSystem`, `MemberProgressionSystem` (z `is_resting()` / `wake_from_rest()`), `CampaignManager` (rotacja 7 dni `daily_minigame_rotation`, `campaign_seed`), `MissionManager`, `RandomEventSystem`, `WeatherSystem`, `TimeOfDaySystem`, `HumorSystem`, **`MinigameRewardSystem`** (`rewards`), **`CommitteeChronicle`** (`chronicle`), rejestr limitów dziennych **`minigame_attempts_by_day`**, `daily_cargo_orders` (z `seed`), `daily_coal_layouts`, `minigame_history`, `investigation_progress`, `last_cargo_result`, `seen_minigame_tutorials` oraz `can_advance_day()`.
- **`GameManager.gd`** — przejścia między 11 scenami głównymi + 11 dedykowanymi scenami minigier z globalną bramką limitu 1 próby dziennie (po `minigame_id`, bez zużycia próby przy błędzie ładowania sceny).
- **`SaveSystem.gd`** — wersjonowany zapis JSON **v6** w `user://saves/` (3 teczki ręczne + `autosave`, pełna kompatybilność wsteczna v2–v5) obejmujący Kronikę, nagrody, limity dzienne, rotację, zamówienia Żuka i układy piwnicy Węgla.
- **`AudioManager.gd`** — 7 magistral audio, przestrzenne tłumienie SFX, melancholijna muzyka PRL oraz przestrzenne Radio Unitra.

## Kluczowe systemy rozgrywki (`scripts/systems/` i `scripts/ui/`)
- **`MinigameRewardSystem.gd`** — katalog 11 tematycznych nagród dla minigier zależnych od `OutcomeTier`, z twardą jednorazowością (`claimed_rewards`) i obsługą jednorazowego wydarzenia wieczornego „Domowy obiad u Pani Halinki” (`EveningSummaryController.gd`).
- **`CommitteeChronicle.gd` & `ChroniclePanel.gd`** — chronologiczny zeszyt w kratkę z 1984 r., twarda deduplikacja po `id`, poprawna polska odmiana, portrety realnych uczestników, integracja z Radiem Unitra i klikalne **`Pokaż na mapie →`**.
- **`HumorSystem.gd` (v1.0)** — 50+ kwestii i ustrukturyzowanych wydarzeń kontekstowych `CONTEXTUAL_EVENTS` dobieranych metodą `pick_structured_joke(location_id, role, story_flags, now_sec)` z obsługą cooldownów.

## Katalog 13 minigier (`scripts/minigames/` & `scenes/minigames/`)
Wszystkie dedykowane minigry dziedziczą po **`MinigameBase.gd`** (rejestracja próby przy starcie i oznaczenie `abandoned` przy przedwczesnym wyjściu, wspólne rozliczenie `process_minigame_reward_and_chronicle()`, animowana sekcja `★ DODATKOWA NAGRODA`):

| Minigra | Scena `.tscn` | Mechanika v1.0 |
|---|---|---|
| **Kartki żywnościowe (v1.0)** | `scenes/minigames/RationCardsMinigame.tscn` | Dynamiczna pula `30/31` (`get_total_card_pool/allocated/remaining`), 3 graficzne kartki PRL (`M-I/C-II/T-I`), lot kuponów i stempel |
| **Zebranie mieszkańców (v1.0)** | `scenes/minigames/MeetingSeatingMinigame.tscn` | `get_pair_relationship()` + `get_edge_visual_status()`, 6/6 zielonych przy `5/5`, przełącznik widoku neutralnych, 720 permutacji |
| **Kolejka 2.0 (v1.0)** | `scenes/DayPhase.tscn` | 6 scenariuszy dostaw, panel zapasów + `PROGNOZA (szac.)`, `Wujek: Przerwa` (`-35 s` przerw), `Sąsiad: Podmiana` (`replace_member_at`), Babcia |
| **Załadunek Żuka A07 (v1.0)** | `scenes/minigames/CargoLogisticsMinigame.tscn` | 9 paczek z teksturami (`1×4`, `3×2`, `1×1`…), 3 tryby, generator + backtracking (`15/15`), zapis `seed` dnia |
| **Transport węgla (v1.0)** | `scenes/minigames/CoalTransportMinigame.tscn` | 13 tekstur piwnicy `1360×480 px`, ciepłe lampy piwniczne, kamera za wózkiem, pojedynczy dozorca, walidacja BFS (`CART_HALF`) |
| **Śledztwo 2D „Wigry 3” (v1.0)** | `scenes/minigames/WigryInvestigationMinigame.tscn` | 5-punktowa kolizja stóp, 4 warstwy debugu `[F3]`, 8 niejednoznacznych tropów, odrzucanie sprzeczności i 3 hipotezy |
| **Radio Unitra (v1.0)** | `scenes/minigames/RadioTuningMinigame.tscn` | 5 warstw WAV (`Static/Crackle/Voice/Signal/Hum`), 9 audycji 1984 (w tym konserwacja windy), magiczne oko `EM84` → Kronika |
| Poczta – Sortowanie | `scenes/minigames/PostOfficeMinigame.tscn` | Drag & drop kopert do 6 przegródek, polecone na czas, lupa `[L]` + kontakt na Poczcie |
| Naprawa rury | `scenes/minigames/PipeRepairMinigame.tscn` | Oscylujący wskaźnik w zalewanej piwnicy + odblokowanie obiadu u Pani Halinki |
| Regulacja ogrzewania | `scenes/minigames/HeatingMinigame.tscn` | 3 sprzężone manometry kotłowni + bonus oszczędności opału na kolejny dzień |
| Naprawa windy | `scenes/RepairMission.tscn` | Logiczna sekwencja modułów i części z 4-stopniowym wynikiem |
| Zakupy w Pewexie | `scenes/minigames/PewexBudgetMinigame.tscn` | Planowanie budżetu w Bonach Pekao i Dolarach + rabat Cinkciarza |
| Kontrola administracji & Konflikt | `scenes/minigames/InspectionAuditMinigame.tscn` / `scenes/ResidentConflict.tscn` | Przeszukiwanie 3 pomieszczeń bloku + pochwała protokołu / dialogi sąsiedzkie |

## Warstwa świata `2048 × 1138` (`scripts/world/`)
- **`AmbientNPCSystem.gd` (v1.0)** — 14 poligonów kolizji `BLOCKED_ZONES`, 51 węzłów `AStar2D`, **9 spójnych podgrafów strefowych `ZONE_NODES`**, 5-punktowa kolizja stóp `NPC_FOOT_HALF` (`1204/1204`, `0` kolizji), 14 mieszkańców strefowych + 3 służby międzystrefowe, wejścia do budynków `BUILDING_ENTRANCES`, 4-porowy harmonogram, 6 gestów bez tekstu i pełny debug `[F3]`.
- **`TrafficSystem.gd` + `VehicleScaleTest.tscn` (v1.0)** — jednolita skala 16 modeli względem Fiata 126p (`36 px = 1.0×` → Jelcz PR110 `144 px 4.0×` → Ikarus 280 `194 px 5.4×`) liczona z `get_used_rect()`, 10 ścieżek `Path2D`, 5-punktowy audyt podwozia `verify_asphalt_paths()` (`5950/5950`, `off = 0`).
- **`EstateDetailLayer.gd` + `EstatePropsYSort.gd` (v1.0)** — 3 poziomy LOD (`0.3125× ↔ 0.5× ↔ 1.0×`), w LOD 2 ostre balkony z pelargoniami i praniem, okna z firankami, drzwi `KL. I–III`, rozkład linii `127` i gabloty bez dublowania szyldów.
