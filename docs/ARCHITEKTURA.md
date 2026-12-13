# Architektura projektu – Komitet Kolejkowy v0.3 (Godot 4.8)

## 1. Autoloady (Singletony `project.godot`)

1. **`AudioManager`** (`res://scripts/autoload/AudioManager.gd`)
   - 7 magistral z `res://default_bus_layout.tres`: `Master`, `Ambience`, `Vehicles`, `NPC`, `SFX`, `UI`, `Music`.
   - Krzyżowe wygaszanie (`Tween` crossfade 1.4 s) dla 2-odtwarzaczowej warstwy bazy (osiedle dzień/wieczór/piwnica) oraz 2-odtwarzaczowej warstwy pogody (deszcz/ulewa/śnieg).
   - Osobny kanał delikatnej muzyki tła (`MusicPlayer`, 61 s pętla) oraz **pula 10 równoczesnych odtwarzaczy SFX** z tłumieniem odległościowym dla mapy `640 × 360`, wariacją `pitch_scale`/`volume_db` i anti-spamem.
2. **`GameState`** (`res://scripts/autoload/GameState.gd`)
   - Jedyne źródło prawdy o stanie kampanii (`CANON_YEAR = 1984`), integrujące: `ResourceSystem`, `RelationshipSystem`, `MemberProgressionSystem`, `CampaignManager`, `MissionManager`, `RandomEventSystem`, `WeatherSystem`, `TimeOfDaySystem`.
   - Udostępnia jedną nadrzędną bramkę **`can_advance_day()`** oraz bezpieczne zamykanie zadań/wydarzeń (`forfeit_mission`, `dismiss_random_event`) eliminujące softlocki.
3. **`SaveSystem`** (`res://scripts/autoload/SaveSystem.gd`)
   - Zapisy w `user://saves/` (`autosave`, `slot_1`..`slot_3`), format `SAVE_VERSION = 3` (kompatybilny wstecznie z v2), atomowa podmiana `.tmp`, walidacja JSON i ochrona przed uszkodzonymi plikami.
4. **`GameManager`** (`res://scripts/autoload/GameManager.gd`)
   - Centralne przejścia scen, egzekwowanie `GameState.can_advance_day()` w `go_to_evening_summary()`, autosave na koniec dnia oraz automatyczne nakładanie motywu `ThemeBuilder` na korzenie `Control`.

## 2. Architektura Żyjącej Mapy Osiedla (`NeighborhoodHub.tscn`)

```text
NeighborhoodHub (NeighborhoodController)
├── WorldModulate (CanvasModulate — oświetlenie pory dnia i pogody)
├── MapWorld (Node2D, y = 26)
│   ├── MapTexture (640x290, czysta jezdnia pod animowany ruch 1984)
│   ├── YSortWorld (Node2D, y_sort_enabled = true)
│   │   ├── AmbientNPCs (AmbientNPCSystem — 26-węzłowy AStar2D, 9 ról, parasole, autobus)
│   │   ├── Traffic (TrafficSystem — 5 tras Path2D/Curve2D, 13 pojazdów 1984 + furmanka, rotation=0)
│   │   └── AmbientVignettes (AmbientVignetteSystem — 15 rzadkich scenek w tle)
│   └── DebugPathsOverlay (z_index = 25, przełączane klawiszem F3)
├── EffectsLayer (CanvasLayer 1 — nie przyciemniane przez CanvasModulate)
│   └── EffectsRoot
│       ├── LocationAnims (światła okien, TV z sylwetkami, latarnie, anteny, tabliczki 14/16, hover)
│       └── WeatherOverlay (deszcz, ulewa, kałuże, śnieg, mgła)
└── UILayer (CanvasLayer 2)
    └── UIRoot
        ├── PinsLayer (11 lekkich znaczników 22x14 px)
        ├── HoverTooltip (papierowy dymek informacyjny)
        ├── TopStatusBar (Zaufanie, Podejrzenia, zasoby z pulsem zmian, pogoda, zegar)
        ├── DayProgressCard (Dzień X/7, wykorzystane AP, zadanie główne, wydarzenie, opcjonalne)
        ├── ToastPanel (papierowe powiadomienia)
        ├── BottomBar (podsumowanie AP, Kartoteka, Rozwój, Zapisz, ZAKOŃCZ DZIEŃ)
        ├── LocationOverlay (animacja dokumentu, pieczątki ZAŁATWIONE/NIEZAŁATWIONE, awaryjne zamknięcie)
        └── ModalOverlay (Kartoteka Komitetu, Rozwój osiedla, Archiwum zapisów)
```

## 3. Przepływ Cyklu Dnia i Trzy Silniki Minigier

`MainMenu` → `MorningPlanning` (Siedziba w piwnicy + interaktywne rekwizyty + bezkonfliktowy skład) → `NeighborhoodHub` (Mapa 1984 + `can_advance_day()`) → [Minigry: `DayPhase` (Kolejka), `RepairMission` (Panel techniczny), `ResidentConflict` (Dialog klatkowy)] → `EveningSummary` (Papierowy raport + barter + autosave) → Dzień `N+1` lub po Dniu 7: `ChapterSummary` (Protokół Rozdziału I z osiągnięciami).
