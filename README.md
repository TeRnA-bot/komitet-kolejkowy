# Komitet Kolejkowy — v0.8 „Interakcje i Prawdziwe Wyzwania” (Polska 1984)

Humorystyczna, nostalgiczna strategia osiedlowa 2D pixel-art z elementami przygodówki i zróżnicowanych minigier w **Godot Engine 4.8** (GDScript, rozdzielczość bazowa `640 × 360` z `canvas_items`, pixel-snappingiem i warstwową grafiką), osadzona na polskim osiedlu z wielkiej płyty w **1984 roku**.

## Co nowego w wersji v0.8 – Interakcje i Prawdziwe Wyzwania

1. **Warstwowa grafika mapy i 3 poziomy szczegółowości LOD (`EstatePropsYSort.gd`, `NeighborhoodHub.tscn`):**
   - Rozdzielono filtrację: ilustracyjne tło mapy `GroundLayer` korzysta z `TEXTURE_FILTER_LINEAR`, a wszystkie sprite'y pixel-art, detale i 13 Y-sortowanych obiektów otoczenia (`EstatePropsYSort`: jesienne drzewa, latarnie PRL, trzepak z dywanem, słup ogłoszeniowy, ogrodzenia) korzystają z `TEXTURE_FILTER_NEAREST` w 3 poziomach LOD (`0.3125×` Ogólny ↔ `0.5×` Normalny ↔ `1.0×` Zbliżenie 1:1).

2. **Śledztwo „Zaginiony Wigry 3” jako przygodówka 2D (`WigryInvestigationMinigame.gd`):**
   - Zamiast przycisków lokacji wprowadzono rzeczywiste sterowanie Dzieciakiem z trzepaka (**WASD / Strzałki** lub **kliknięcie po sieci chodników `AStar2D`** — zero teleportacji!).
   - 4 lokacje (Podwórko i trzepak, Kiosk Ruchu, Piwnica Bloku nr 14, Garaże osiedlowe), 10 interaktywnych obiektów i świadków do zbadania klawiszem `[E]` (w tym 4 fałszywe tropy do odrzucenia), Notatnik Dzieciaka `[TAB]` oraz końcowa Tablica dowodowa z czerwonymi nitkami oparta wyłącznie o ręcznie zebrane dowody (usunięto `EXTRA_CLUES`, porażka nie przerywa kampanii).

3. **Naprawa Załadunku Żuka A07 (`CargoLogisticsMinigame.gd`):**
   - Naprawiono obsługę myszy w dowolnej skali okna (`canvas_items`): dedykowana powierzchnia `BoardSurface` z `_gui_input` i `get_local_mouse_position()`, aktualizująca komórkę również w momencie kliknięcia i puszczenia.
   - 6 szczegółowych sprite'ów pixel-art ładunku (`assets/sprites/cargo/crate_{ham,flour,pipes,coffee,milk,parts}.png`), przeciąganie z cieniem pod kursorem, zielony/czerwony podgląd siatki, obrót `[R]`/PPM, podnoszenie i przestawianie ułożonych paczek, pełny stos cofania (`Ctrl+Z`), brak nakładania oraz świadome zatwierdzanie wysyłki (brak auto-zakończenia).

4. **Przebudowa umiejętności Babci „A ja tu stałam!” (`Grandma.gd`, `Trickster.gd`, `UnitCard.gd`, `DayHUD.gd`):**
   - Wyraźny gest siatką po aktywacji, dymek **`„A JA TU STAŁAM!”`**, dwuwarstwowa tarcza obejmująca Babcię oraz **wyłącznie osobę stojącą bezpośrednio za nią (`slot + 1`)** na 8 s (z żywym odliczaniem w HUD, podświetleniem obu kart i 16 s odnowienia).
   - Cwaniak próbujący przepchnąć chronioną osobę zostaje zatrzymany i odbity z animacją gwiazdek oraz komunikatem — bez bezpodstawnego wpływu na osoby oddalone o 2+ miejsca!

5. **Kolejka do sklepu 2.0 – zapasy, 17 wydarzeń z reakcją i role 5 członków Komitetu (`DayPhaseController.gd`, `DayEvents.gd`, `DayHUD.gd`):**
   - Dynamiczny pasek zapasów wyliczany z rzeczywistego tempa obsługi: pozostało / max / wydano / szac. klientów `~N` / szac. wyczerpanie `~MM:SS` / zamknięcie `MM:SS`.
   - 17 niepowtarzających się wydarzeń (z pamięcią poprzedniej dostawy), każde z wizualną zapowiedzią, opisem, przyciskiem **aktywnej reakcji gracza** i konsekwencjami (m.in. klient bez kartki, konkurencyjna kolejka, zmiana towaru, nagły brak części towaru, nieoczekiwane opóźnienie).
   - Aktywne role wszystkich 5 członków Komitetu — dodano wsparcie **Wujka z wąsem** (`Wujek: Waga` — kończy przerwę, przyspiesza kasę +20% i +12 s czasu) oraz **Sąsiada ze stołkiem** (`Sąsiad: +Stołek` — dokłada stołek i +18 Cierpliwości).

6. **3 zupełnie nowe minigry na `MinigameBase` (łącznie 13 zróżnicowanych minigier!):**
   - **Poczta – Sortowanie przesyłek** (`scenes/minigames/PostOfficeMinigame.tscn`) — fizyczny drag & drop kopert do 6 przegródek, pilne polecone na czas, rozmazane adresy odczytywane lupą/spisem lokatorów `[L]` i wpływ pomyłek na relacje mieszkańców.
   - **Transport węgla do piwnicy** (`scenes/minigames/CoalTransportMinigame.tscn`) — widok z góry korytarza piwnicznego, fizyczne sterowanie wózkiem (`WASD / Strzałki` + `[Shift]`), wybór 2 tras (krótka śliska vs dłuższa bezpieczna), przeszkody, kałuże i wskaźnik stabilności worków węgla.
   - **Kartki żywnościowe – Podział przydziałów** (`scenes/minigames/RationCardsMinigame.tscn`) — logiczne rozdzielanie ograniczonej puli kartek (`M-I`, `C-II`, `T-I`) między 5 rodzin ze sprzecznymi potrzebami i priorytetami.
   - Zachowano w pełni nienaruszone mechaniki: **Radio Unitra**, **Naprawa rury / Zalana piwnica**, **Regulacja ogrzewania** oraz pozostałe minigry v0.7.

7. **Zapis historii i postępów w `SaveSystem` v5 (`GameState.gd`, `SaveSystem.gd`):**
   - Pełny zapis wyników wszystkich minigier (`minigame_history`), postępu śledztwa (`investigation_progress`), ostatniego wyniku załadunku Żuka (`last_cargo_result`) i tutoriali z zachowaniem kompatybilności wstecznej zapisów v2–v4.

## Uruchamianie i testy (Godot 4.8)

- Otwórz `project.godot` w **Godot Engine 4.8** i naciśnij **F5** (`res://scenes/MainMenu.tscn`).
- Testy automatyczne headless:
  ```powershell
  Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
  ```
  Wynik: **104 PASS, 0 FAIL**, `EXIT=0`, całkowicie pusty `stderr`.

## Dokumentacja

- [CHANGELOG.md](CHANGELOG.md) — pełna historia zmian v0.1 → v0.8
- [docs/ARCHITEKTURA.md](docs/ARCHITEKTURA.md) — architektura wszystkich 13 minigier, scen i warstw świata
- [docs/RAPORT_TESTOW.md](docs/RAPORT_TESTOW.md) — raport 104 testów automatycznych i inspekcji 11 zrzutów ekranu v0.8
- [docs/AUDIO_LICENCJE.md](docs/AUDIO_LICENCJE.md) oraz [docs/RADIO_PLAYLISTA.md](docs/RADIO_PLAYLISTA.md)
