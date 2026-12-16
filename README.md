# Komitet Kolejkowy — v1.0 „Dopracowanie Mechanik i Życia Osiedla” (Polska 1984)

Humorystyczna, nostalgiczna strategia osiedlowa 2D pixel-art z elementami przygodówki i 13 dopracowanych minigier w **Godot Engine 4.8** (GDScript, rozdzielczość bazowa `640 × 360` z `canvas_items`, pixel-snappingiem i warstwową grafiką), osadzona na polskim osiedlu z wielkiej płyty w **1984 roku**.

## Co nowego w wersji v1.0 – Dopracowanie Mechanik i Życia Osiedla

1. **Kartki żywnościowe — dynamiczna pula 30/31, graficzne dokumenty PRL i animacja pieczątki (`RationCardsMinigame.gd`):**
   - Nagłówek **`KOMISJA PRZYDZIAŁÓW – 1984`** z dynamicznym, nigdy nie wpisanym na stałe licznikiem: `ŁĄCZNA LICZBA KARTEK` (`30` bez Babci lub `31` z jednorazowym bonusem Babci `+1 Masło T-I`), `ROZDYSPONOWANO` oraz `POZOSTAŁO` obliczane przez `get_total_card_pool()`, `get_total_allocated_cards()` i `get_total_remaining_cards()`.
   - Trzy autentyczne kartki reglamentacyjne (`M-I` wyblakła czerwień `Nr 0481/84`, `C-II` brudna biel `Nr 0612/84`, `T-I` przygaszony żółty `Nr 0295/84`) z perforacją, mini-pieczątką `PRL 84`, śladami zużycia, animacją lotu odrywanych kuponów do rodzin i animacją przybijania urzędowej pieczątki (`ZATWIERDZONO WZOROWO · 1984`).

2. **Zebranie mieszkańców — jedno źródło relacji, pełna zieleń przy 5/5 i przełącznik widoku (`MeetingSeatingMinigame.gd`):**
   - Wspólna logika `get_pair_relationship()` + `get_edge_visual_status()` dla rysowania linii, reguł, emocji, komentarzy i punktacji.
   - Po spełnieniu wszystkich 5 reguł wszystkie 6 bezkonfliktowych krawędzi stołu świeci na **ZIELONO** (konflikty nigdy nie są ukrywane!), a osobny przycisk **`Widok relacji: Zgoda przy stole / Szczegóły (szare)`** (`toggle_neutral_view()`) pozwala podglądać relacje neutralne. Weryfikacja wszystkich `6! = 720` permutacji (`4` i `8` rozwiązań).

3. **Całkowita przebudowa ruchu pieszych — 9 stref, 5-punktowe kolizje stóp i wejścia do bloków (`AmbientNPCSystem.gd`):**
   - **9 spójnych stref pieszych** (`courtyard_b14`, `courtyard_b16`, `commercial`, `market`, `garages_workshop`, `park_playground`, `school_playground`, `clinic_admin`, `main_sidewalks_stops`), 51 węzłów `AStar2D` i **5-punktowa kolizja stóp** `NPC_FOOT_HALF` (`1204/1204` próbek czystych, `blocked_hits = 0`, `jaywalk_hits = 0`).
   - 14 mieszkańców poruszających się wyłącznie w swoich strefach + 3 jawne służby międzystrefowe (`Listonosz Marek`, `Inspektor Krawczyk`, `Milicjant`), wejścia do budynków (`BUILDING_ENTRANCES`, płynne wchodzenie/wychodzenie wg pory dnia), 4-porowy harmonogram oraz 6 humorystycznych gestów bez tekstu.

4. **Ujednolicona skala pojazdów 1984 i 5-punktowy audyt jezdni (`TrafficSystem.gd`, `VehicleScaleTest.gd`):**
   - Proporcje względem Fiata 126p (`36 px = 1.0×`): Syrena/Fiat 125p `50 px (1.4×)`, Polonez/Żuk `54 px (1.5×)`, Nysa 522 `58 px (1.6×)`, Star 200 `86 px (2.4×)`, Jelcz PR110 `144 px (4.0×)`, przegubowy Ikarus 280 `194 px (5.4×)` obok 27-pikselowego Człowieka.
   - Skalowanie liczone z rzeczywistego `get_used_rect()` bez pustych marginesów PNG; 5-punktowy obrys podwozia w `verify_asphalt_paths()` osiąga `5950/5950` (`off = 0`).

5. **Mapa wysokiej jakości LOD 2 (`EstateDetailLayer.gd`):**
   - W zbliżeniu `1:1` ostre pikselowe balkony z pelargoniami i suszącym się praniem (`BALCONY_DETAILS`), okna z firankami, drzwi klatek `KL. I–III`, skrzynki pocztowe, skrzynki z mlekiem, tablice ogłoszeń i unikatowe gabloty przy lokalach bez dublowania szyldów.

6. **Kolejka 2.0 — 6 scenariuszy dostaw, panel zapasów z prognozą i wsparcie Wujka/Sąsiada (`DayPhaseController.gd`, `DayHUD.gd`, `QueueManager.gd`):**
   - 6 scenariuszy dostaw (`SMALL`, `NORMAL`, `HOLIDAY`, `DELAYED`, `INCOMPLETE`, `CRISIS`), górny panel z wyraźnym rozróżnieniem pewnych danych (`PORCJI / Sprzedano / Przed ladą / Do zamk.`) od szacunku (`PROGNOZA (szac.)`).
   - **Wujek z wąsem (`Wujek: Przerwa`)** kończy i opóźnia kolejne przerwy techniczne o `35 s` (+20% tempo kasy); **Sąsiad ze stołkiem (`Sąsiad: Podmiana`)** podmienia zmęczoną jednostkę ze świeżą z rezerwy **dokładnie na tym samym slocie bez utraty miejsca** (`QueueManager.replace_member_at()`) i dokłada `+1 Stołek`.

7. **Dopracowanie pozostałych minigier, nagród, Radia Unitra, Kroniki i humoru 1984:**
   - **Załadunek Żuka (`CargoLogisticsMinigame.gd`):** 9 paczek, 3 tryby, walidacja backtracking (`15/15` rozwiązywalnych układów) z zapisem `seed` i zamówienia dnia.
   - **Transport węgla (`CoalTransportMinigame.gd`):** 13 tekstur piwnicy `1360 × 480 px`, ciepłe **lampy piwniczne**, kamera za wózkiem, pojedynczy Dozorca Kazimierz, przeszkody walidowane BFS z `CART_HALF`.
   - **Śledztwo 2D „Wigry 3” (`WigryInvestigationMinigame.gd`):** 5-punktowe kolizje stóp, 4 warstwy debugowania `[F3]` (`WALKABLE / CROSSWALK / INTERIOR_ACCESS / BLOCKED`), 8 niejednoznacznych wskazówek i Tablica Dedukcji z 3 hipotezami.
   - **System nagród (`MinigameRewardSystem.gd`), globalny limit 1 próby/dzień, 7-dniowa rotacja, 5-warstwowe Radio Unitra (9 audycji z komunikatem o pracach konserwacyjnych windy), Kronika Komitetu (`SaveSystem` v6) oraz kontekstowy `HumorSystem.pick_structured_joke()`.**

## Uruchamianie i testy (Godot 4.8)

- Otwórz `project.godot` w **Godot Engine 4.8** i naciśnij **F5** (`res://scenes/MainMenu.tscn`).
- Testy automatyczne headless:
  ```powershell
  Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
  ```
  Wynik: **108 PASS, 0 FAIL**, `EXIT=0`, całkowicie pusty `stderr`.

## Dokumentacja

- [CHANGELOG.md](CHANGELOG.md) — pełna historia zmian v0.1 → v1.0
- [docs/ARCHITEKTURA.md](docs/ARCHITEKTURA.md) — architektura systemów, 13 minigier, 9 stref pieszych, pojazdów 1984, Radia Unitra i Kroniki
- [docs/RAPORT_TESTOW.md](docs/RAPORT_TESTOW.md) — raport 108 testów automatycznych i ręcznej inspekcji 10 zrzutów ekranu v1.0
- [docs/AUDIO_LICENCJE.md](docs/AUDIO_LICENCJE.md) oraz [docs/RADIO_PLAYLISTA.md](docs/RADIO_PLAYLISTA.md)
