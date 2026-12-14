# Komitet Kolejkowy — v0.7 „Głębia Rozgrywki” (Polska 1984)

Humorystyczna, nostalgiczna strategia osiedlowa 2D pixel-art w **Godot Engine 4.8** (GDScript, rozdzielczość bazowa `640 × 360` z `TEXTURE_FILTER_NEAREST` i pełnym pixel-snappingiem `snap_2d_transforms_to_pixel` + `snap_2d_vertices_to_pixel`), osadzona na polskim osiedlu z wielkiej płyty w **1984 roku**.

## Co nowego w wersji v0.7 – Głębia Rozgrywki

1. **Ostrość obrazu i 3 poziomy szczegółowości LOD (`EstateDetailLayer.gd`):**
   - Wyostrzono pixel-artowo bazę mapy układu A+C (`2048 × 1138`), włączono pełny pixel-snapping kamery oraz przestawiono 3 poziomy kamery na czyste wartości: **Widok ogólny (`0.3125×`, LOD 0)** ↔ **Widok normalny (`0.5×`, LOD 1)** ↔ **Zbliżenie (`1.0×`, LOD 2)**.
   - Niezależna warstwa ostrych detali `EstateDetailLayer` + `InteractiveBuilding` ujawnia przy przybliżeniu ostre szyldy, tabliczki adresowe, ławki, kosze, słupek linii `127`, klatki `KL. I / II / III`, czerwone skrzynki pocztowe, skrzynki z mlekiem oraz osiedlowe tablice ogłoszeń z humorem PRL.

2. **Przebudowana nawigacja pieszych i twardy zakaz przechodzenia przez budynki (`AmbientNPCSystem.gd`):**
   - Zdefiniowano **14 rzeczywistych poligonów stref niedostępnych (`BLOCKED_ZONES`)** pokrywających bloki, pawilony i garaże oraz przebudowano sieć chodników do **46 węzłów `AStar2D` z 3 oznaczonymi przejściami zebra**.
   - Twardy audyt `verify_pedestrian_network()` na masce `road_mask_2048x1138.png`: **`1126 / 1126` próbek czystych (`blocked_hits = 0`, `jaywalk_hits = 0`, `UNREACHABLE = []`)**.
   - Bezpieczne omijanie innych mieszkańców (z kontrolą `is_point_walkable()`), indywidualne stany aktywności (`walking`, `bench_sit`, `shopping`, `waiting_bus`, `chatting`, `resting`) oraz rozszerzony tryb debugowania `[F3]` z czerwonymi poligonami kolizji.

3. **Wspólna skala świata pojazdów 1984 + scena kontrolna `VehicleScaleTest.tscn`:**
   - Ujednolicono wymiary wszystkich 16 modeli pojazdów względem człowieka (`1,72 m` = `27 px`): Fiat 126p (`42 px`), Syrena 105 (`56 px`), Fiat 125p (`58 px`), Polonez (`59 px`), Żuk A07 (`64 px`), Nysa 522 (`68 px`), Star 200 (`92 px`), Jelcz 043 „Ogórek” (`126 px` = `3,00×` Malucha), Jelcz PR110 (`136 px` = `3,24×` Malucha) oraz nowy przegubowy **Ikarus 280 (`168 px` = `4,00×` Malucha)** w spójnym pixel-arcie z planszy.
   - Audyt asfaltu `verify_asphalt_paths()`: **`3648 / 3648` próbek (100,0%, `off = 0`) na asfalcie**.

4. **Kolejka do sklepu 2.0 (`DayPhase.tscn`, `DayEvents.gd`, `DayHUD.gd`):**
   - **3 etapy rozgrywki:** Etap A (*Przed dostawą* — ustawienie szyku i zasobów) → Etap B (*Dostawa* — animowany przyjazd Żuka/Nysy/Stara, zwrot akcji i 3 decyzje otwarcia) → Etap C (*Sprzedaż*).
   - **3 poziomy trudności dostawy** (`Spokojna / Trudna / Kryzysowa`), **12 niepowtarzających się wydarzeń kolejkowych** oraz **3 nowe aktywne interakcje z kosztem i cooldownem** (*Rozmowa z sąsiadami*, *Negocjuj z kierowniczką*, *Kontra na przepychankę*).

5. **Uniwersalny system `MinigameBase` i 10 różnych, pełnoprawnych minigier:**
   - Wspólna klasa [MinigameBase.gd](scripts/minigames/MinigameBase.gd) obsługująca 4 poziomy wyniku (`PERFECT`, `SUCCESS`, `PARTIAL`, `FAIL`), punktację, czas, trudność (regulowaną w Opcjach Menu Głównego) i pomijanie powtórzeń tutorialowych.
   - 10 zróżnicowanych mechanik z osobnymi scenami i tematyczną oprawą PRL 1984:
     1. **Kolejka 2.0** (`DayPhase.tscn`) — 3-etapowa taktyczna walka o szyk.
     2. **Naprawa rury** (`scenes/minigames/PipeRepairMinigame.tscn`) — refleks i oscylujący wskaźnik w zalewanej piwnicy.
     3. **Naprawa windy** (`scenes/RepairMission.tscn`) — logiczna sekwencja modułów z 4-stopniowym wynikiem (`elevator_limited`).
     4. **Regulacja ogrzewania** (`scenes/minigames/HeatingMinigame.tscn`) — 3 sprzężone manometry kotłowni w czasie rzeczywistym.
     5. **Zaginiony Wigry 3** (`scenes/minigames/WigryInvestigationMinigame.tscn`) — eksploracja 4 miejsc + tablica dowodowa z czerwonymi nitkami.
     6. **Dostawa towaru – Logistyka** (`scenes/minigames/CargoLogisticsMinigame.tscn`) — układanka skrzynek z obrotem `[R]` na pace Żuka `6×4`.
     7. **Radio Unitra** (`scenes/minigames/RadioTuningMinigame.tscn`) — precyzyjne strojenie analogowej skali UKF z magicznym okiem odbioru.
     8. **Zebranie mieszkańców** (`scenes/minigames/MeetingSeatingMinigame.tscn`) — łamigłówka rozsadzenia 6 osób wokół stołu Komitetu.
     9. **Zakupy w Pewexie** (`scenes/minigames/PewexBudgetMinigame.tscn`) — planowanie budżetu w Bonach Pekao i Dolarach przez 3 tury zmiennych cen + Cinkciarz Waldek.
     10. **Kontrola administracji** (`scenes/minigames/InspectionAuditMinigame.tscn`) — przeszukiwanie 3 pomieszczeń bloku, klasyfikacja usterek `PILNE/DROBNE` i selektywne naprawy; plus rozbudowany **Konflikt sąsiedzki** (`ResidentConflict.tscn`) z obserwacją rozmówców i kontekstem ze `story_flags`.

6. **Humor i satyra z epoki 1984 (`HumorSystem.gd`) + animacje gestów bez dymków:**
   - 44 epokowe żarty i absurdy codzienności PRL w 10 kategoriach (bez współczesnych memów!), z pamięcią historii (brak powtórzeń pod rząd), żartami reaktywnymi na flagi kampanii oraz animacjami gestów mieszkańców (wzruszanie ramionami, spoglądanie na zegarek, kręcenie głową, rozkładanie rąk dozorcy).

## Uruchamianie i testy (Godot 4.8)

- Otwórz `project.godot` w **Godot Engine 4.8** i naciśnij **F5** (`res://scenes/MainMenu.tscn`).
- Testy automatyczne headless:
  ```powershell
  Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
  ```
  Wynik: **90 PASS, 0 FAIL**, `EXIT=0`, całkowicie pusty `stderr`.

## Dokumentacja

- [CHANGELOG.md](CHANGELOG.md) — historia zmian v0.1 → v0.7
- [docs/ARCHITEKTURA.md](docs/ARCHITEKTURA.md) — pełna architektura scen, minigier i warstw świata
- [docs/RAPORT_TESTOW.md](docs/RAPORT_TESTOW.md) — raport 90 testów i inspekcji 15 zrzutów ekranu v0.7
- [docs/AUDIO_LICENCJE.md](docs/AUDIO_LICENCJE.md) oraz [docs/RADIO_PLAYLISTA.md](docs/RADIO_PLAYLISTA.md)
