# Komitet Kolejkowy v0.2 – Architektura Projektu (Godot 4.8)

## Przepływ scen i 7-dniowa kampania

```
MainMenu.tscn (Tablica administracji + Wczytaj grę: 3 teczki & Autosave + Opcje: Muzyka/SFX)
   ├── Nowa gra / Wczytaj ──▶ MorningPlanning.tscn (RANO – piwnica, przydział bez konfliktów, zapis)
   │                                │
   │                                ▼
   │                          NeighborhoodHub.tscn (ŻYJĄCA MAPA OSIEDLA: 11 lokacji, NPC, ruch PRL,
   │                           │                    pogoda, 4 pory dnia z CanvasModulate, światła, eventy)
   │                           ├──▶ DayPhase.tscn         (Minigra 1: Taktyczna kolejka + pogoda + XP)
   │                           ├──▶ RepairMission.tscn    (Minigra 2: Oliwkowo-metalowy panel napraw)
   │                           ├──▶ ResidentConflict.tscn (Minigra 3: Dialog sąsiedzki na klatce)
   │                           │
   │                           ▼ ZAKOŃCZ DZIEŃ (Autosave)
   │                          EveningSummary.tscn (WIECZÓR – papierowy raport z pieczątką, barter, rozwój)
   │                           ├── Dni 1–6 ──▶ MorningPlanning.tscn (Dzień + 1)
   │                           └── Dzień 7 ──▶ ChapterSummary.tscn (Protokół Rozdziału I) ──▶ Rozdział II
   └── Szybka kolejka ──────▶ DayPhase.tscn ──▶ ResultsScreen.tscn
```

## Autoloady (Singletons w `project.godot`)

1. `AudioManager` (`scripts/autoload/AudioManager.gd`) – odtwarzanie ambientu osiedla/deszczu oraz SFX UI/autobusu/pieczątki; osobne głośności `music_volume` i `sfx_volume`; bezpieczna obsługa trybu headless.
2. `GameState` (`scripts/autoload/GameState.gd`) – jedno źródło prawdy o stanie kampanii; serializacja `serialize_campaign()` / `deserialize_campaign()` wyłącznie przez czyste słowniki (zero `Node`).
3. `SaveSystem` (`scripts/autoload/SaveSystem.gd`) – 3 sloty ręczne (`slot_1..3`) + `autosave` w `user://saves/*.json`, wersja formatu `SAVE_VERSION = 2`, walidacja schematu, bezpieczne odrzucanie uszkodzonych/brakujących plików.
4. `GameManager` (`scripts/autoload/GameManager.gd`) – przejścia między scenami, automatyczne nakładanie brutalistycznego motywu UI (`ThemeBuilder.gd`) i uruchamianie autosave przy zmianie dnia.

## Moduły logiki (`scripts/systems/`)

- `CampaignManager.gd` – 7-dniowy scenariusz Rozdziału I (`DAY_SCRIPTS`) + struktura Rozdziałów I–IV.
- `MissionManager.gd` – 6 zasobów `.tres` + katalog unikalnych misji Dni 2–7 oraz twarda walidacja braku konfliktów przy przydzielaniu postaci.
- `MemberProgressionSystem.gd` – doświadczenie (`XP`), 3 poziomy rozwoju, odblokowywane umiejętności 5 bohaterów oraz statusy (`AVAILABLE`, `ASSIGNED`, `RESTING`, `UNAVAILABLE`).
- `WeatherSystem.gd` – 6 wariantów pogody przypisanych do kampanii z modyfikatorami kolejki, patrolu i napraw.
- `TimeOfDaySystem.gd` – 4 pory dnia synchronizowane z postępem akcji dnia (oświetlenie `CanvasModulate`, intensywność świateł wieczornych i gęstość NPC).
- `RandomEventSystem.gd` – katalog wydarzeń z typem, wagą, lokacją i konsekwencjami.
- `ResourceSystem.gd`, `RelationshipSystem.gd`, `SuspicionSystem.gd` – zasoby bez waluty, barter, Zaufanie, wpływy Bloku 16 i Podejrzenia.

## Moduły żyjącej mapy (`scripts/world/`)

- `AmbientNPCSystem.gd` – graf chodników i animowani mieszkańcy (y-sort, dymki rozmów, reakcja na dostawy).
- `TrafficSystem.gd` – dwupasmowy ruch pojazdów PRL (Maluch, Żuk, Nysa, Jelcz zatrzymujący się na przystanku z animacją drzwi, Star 200 przy sklepie).
- `LocationAnimationController.gd` – dyskretne animacje tylko dla aktywnych lokacji + wieczorne okna i latarnie (warstwa `CanvasLayer 1`, nad `CanvasModulate`).
- `WeatherOverlay.gd` – ostre pikselowe efekty wszystkich 6 wariantów pogody (krople, kałuże, śnieg, zaspy, mgła, przejaśnienia).
