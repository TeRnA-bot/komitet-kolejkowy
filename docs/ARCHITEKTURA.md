# Komitet Kolejkowy – Architektura Strategii Osiedlowej (Godot 4.8)

## Przepływ scen i cykl dnia

```
MainMenu.tscn
   ├── (Nowa gra) ──▶ MorningPlanning.tscn  (RANO – piwnica, planowanie, przydział 5 postaci)
   │                        │
   │                        ▼  WYJDŹ NA OSIEDLE >>
   │                  NeighborhoodHub.tscn  (DZIEŃ – mapa osiedla z 11 lokacjami)
   │                   ├──▶ DayPhase.tscn         (Minigra 1: Kolejka) ──▶ ResultsScreen.tscn ──┐
   │                   ├──▶ RepairMission.tscn    (Minigra 2: Naprawa windy / węzła) ──────────┤
   │                   ├──▶ ResidentConflict.tscn (Minigra 3: Konflikt sąsiedzki / Rywal) ─────┤
   │                   ▲                                                                       │
   │                   └───────────────────────── powrót po rozliczeniu misji ─────────────────┘
   │                        │
   │                        ▼  ZAKOŃCZ DZIEŃ >>
   │                  EveningSummary.tscn   (WIECZÓR – raport, barter, ulepszenia osiedla)
   │                        │
   │                        └── NASTĘPNY DZIEŃ >> ──▶ MorningPlanning.tscn (Dzień + 1)
   │
   └── (Szybka kolejka) ──▶ DayPhase.tscn ──▶ ResultsScreen.tscn ──▶ MainMenu.tscn
```

## Jedno źródło prawdy (Autoloady + Systemy)

- `scripts/autoload/GameState.gd` – agreguje cały stan gry bez duplikacji:
  - `ResourceSystem` (`scripts/systems/ResourceSystem.gd`): towary i zasoby bez waluty (`meat`, `flour`, `parts`, `materials` + `thermoses`, `queue_lists`, `stools`) oraz oferty barterowe.
  - `RelationshipSystem` (`scripts/systems/RelationshipSystem.gd`): Zaufanie mieszkańców (`0–100`), indywidualne zaufanie 5 członków Komitetu oraz wpływy Konkurencyjnego Komitetu z Bloku 16.
  - `CampaignManager` (`scripts/systems/CampaignManager.gd`): struktura 4 rozdziałów kampanii (Rozdziały I–IV) i licznik dni.
  - `MissionManager` (`scripts/systems/MissionManager.gd`): katalog misji `.tres`, pula misji dnia, przydziały członków, rozliczanie wyników i dziennik wieczorny.
  - `RandomEventSystem` (`scripts/systems/RandomEventSystem.gd`): wydarzenia losowe z terminem reakcji i karami za zignorowanie.
  - `SuspicionSystem` (`scripts/systems/SuspicionSystem.gd`): zachowany wspólny wskaźnik Podejrzeń (`0–100`, 4 poziomy + Alarm 100%).
- `scripts/autoload/GameManager.gd` – przejścia między scenami oraz automatyczne nakładanie spójnego motywu UI (`ThemeBuilder.gd`) na wszystkie korzenie `Control`.

## Dane zewnętrzne (`data/*.tres`)

- `data/members/` – 5 zasobów `MemberData` (`grandma`, `cousin`, `kid`, `uncle`, `neighbor`).
- `data/missions/` – 6 zasobów `MissionData` (Dzień 1: mięso, winda, sąsiad; Dzień 2: mąka, ogrzewanie/światło, spór z Blokiem 16).
- `data/upgrades/` – 4 zasoby `UpgradeData` (`cellar_reno`, `workshop_order`, `block_shortcut`, `bulletin_board`).
- `data/levels/`, `data/units/`, `data/enemies/` – zachowane i rozszerzone zasoby minigry kolejkowej.

## Szata graficzna i assety (`assets/`)

- `assets/backgrounds/` – 5 pixel-artowych teł PNG `640 × 360`: mapa osiedla, ulica ze sklepem, piwnica Komitetu, maszynownia windy, klatka schodowa.
- `assets/sprites/characters/` – 14 ostrych 3-klatkowych arkuszy PNG (`72 × 32`) z 1px konturem + `stool.png`.
- `assets/portraits/` – 11 portretów PNG (`40 × 40`) w granatowych ramkach (5 członków, 4 NPC, 2 sąsiadów z konfliktu).
- `assets/icons/` – 16 ikon PNG (`16 × 16`) używanych w górnym pasku, piwnicy, naprawie i na mapie.
- `scripts/ui/SegmentedBar.gd` + `scripts/ui/ThemeBuilder.gd` – ciemnogranatowo-grafitowe panele z ostrymi ramkami, segmentowane paski Cierpliwości/Podejrzeń/Zaufania i zielone przyciski głównych przejść.

## Rozbudowa w przyszłości

- Nowa misja = nowy plik `.tres` w `data/missions/` + dopisanie do `MissionManager.MISSION_PATHS` (oraz ewentualnie nowy scenariusz w `RepairMissionController` lub `ResidentConflictController`).
- Nowe ulepszenie osiedla = nowy plik `.tres` w `data/upgrades/` + dopisanie do `GameState.UPGRADE_PATHS`.
- Nowa postać w Komitecie = `data/members/<id>.tres` + portret i sprite PNG.
