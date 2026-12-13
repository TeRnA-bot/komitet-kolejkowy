# Raport Testów – Komitet Kolejkowy v0.3 (Realistyczne Osiedle, 1984)

- **Środowisko uruchomieniowe:** Godot Engine `v4.8.stable.official.6b1d9928d` (Windows x64, OpenGL 3.3 Compatibility / Headless).
- **Data weryfikacji:** 2026-12-13.

## 1. Import zasobów i kompilacja projektu

Polecenie:
```powershell
Godot_v4.8-stable_win64.exe --headless --path . --import
```
- **Wynik:** `EXIT = 0`, brak błędów parsowania GDScript, brak brakujących odniesień w scenach `.tscn` i zasobach `.tres`.

## 2. Zestaw testów automatycznych (`res://tests/SmokeTest.tscn`)

Polecenie:
```powershell
Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
```
- **Wynik końcowy:** **`109 PASS, 0 FAIL`**, `EXIT = 0`, **`stderr` w 100% czysty (zero błędów i ostrzeżeń)**.

### Zweryfikowane obszary:
1. **Ładowanie scen i zasobów 1984 (22 testy):** wszystkie 18 scen `.tscn`, 26 kierunkowych sprite'ów 3/4 z góry dla 13 pojazdów roku 1984 (`NE`/`SW`), 4-klatkowa furmanka konna (`NE`/`SW`/`NW`/`SE`), 10 arkuszy 6-klatkowych (przód+tył) pieszych oraz 8 rekwizytów lat 80.
2. **System Audio (12 testów):** obecność wszystkich 7 magistral (`Master`, `Ambience`, `Vehicles`, `NPC`, `SFX`, `UI`, `Music`), pula 10 równoczesnych odtwarzaczy, 34 załadowane strumienie, długość głównego ambientu (`60.0 s >= 55 s`) i muzyki tła (`61.0 s >= 55 s`), równoczesne odtwarzanie efektów z tłumieniem odległościowym.
3. **Menu Główne i Opcje (3 testy):** 5 przycisków menu, 7 oddzielnych suwaków głośności magistral audio, wybór gęstości ruchu 1984 oraz przełącznik debugowania ścieżek.
4. **Postacie, XP i brak konfliktów składu (4 testy):** brak duplikatów przydziału, blokada przydzielenia zajętej postaci, awanse poziomów 2 i 3 oraz ich wpływ w kolejce i naprawie.
5. **Obowiązkowy postęp dnia i brak softlocków (7 testów):** blokada `can_advance_day()` i `GameManager.go_to_evening_summary()` przed spełnieniem warunków, odblokowanie po min. 2 AP + zadaniu głównym + wydarzeniu, jawne zamykanie zadania (`forfeit_mission`) i wydarzenia (`dismiss_random_event`) jako porażki z zapisem konsekwencji.
6. **Ruch uliczny 1984 i piesi `AStar2D` (12 testów):** 0 aut osobowych na starcie (rzadki ruch), 5 ścieżek `Path2D`/`Curve2D`, **`rotation == 0.0` dla 100% pojazdów** (zero obracania płaskich sprite'ów), ruch autobusu Jelcz PR110, Nysy MO i furmanki po krzywych, 26-węzłowy graf `AStar2D` przez przejście dla pieszych (węzeł 18), 9 zindywidualizowanych mieszkańców, parasole w deszczu, wieczorne oświetlenie `CanvasModulate` + okna/TV/latarnie, działanie `DebugPathsOverlay`.
7. **15 rzadkich scenek środowiskowych w tle (2 testy):** rejestracja i bezbłędne uruchomienie wszystkich 15 typów scenek z `AmbientVignetteSystem`.
8. **3 minigry, `SaveSystem` v3, 7-dniowa kampania i balans (47 testów):** ukończenie Kolejki, Naprawy windy i Konfliktu sąsiedzkiego; zapis/wczytanie v3 (3 sloty + autosave + bezpieczne odrzucanie uszkodzonego JSON); pełne przejście 7 unikalnych dni z 6 wariantami pogody i protokołem `ChapterSummary` z osiągnięciami; balans minigry kolejkowej: **AFK `0/4` wygranych | Aktywny gracz `3/4`–`4/4` wygranych**.

## 3. Weryfikacja wizualna (zrzuty ekranu `640 × 360`, OpenGL 3.3 GPU)

Przechwycono i ręcznie sprawdzono 9 zrzutów ekranu w `docs/screenshots/`:
- `01_menu_v03.png` — Menu Główne v0.3 (Rok 1984).
- `02_options_7bus_v03.png` — Ustawienia z 7 magistralami audio, ruchem 1984 i debugowaniem ścieżek.
- `03_morning_cellar_v03.png` — Siedziba Komitetu z paskiem wyposażenia (Telefon, Radio, Zegar, Mapa, Teczki).
- `04_map_1984_traffic.png` — Mapa 1984 z lekkimi pinami (`22 × 14 px`), Panelem Postępu Dnia, Jelczem na przystanku, Maluchem, Fiatem 125p i plotkami na ławce.
- `05_map_vignettes_cart_mo.png` — Furmanka konna przy garażach, Nysa MO, pościg milicjanta i papierowy dymek hover nad Kioskiem Ruchu.
- `06_map_debug_paths.png` — Nakładka debugowania ścieżek `[F3]` (`Path2D` pojazdów + `AStar2D` pieszych).
- `07_map_evening_rain.png` — Wieczór i deszcz: parasole pieszych, oświetlone okna, niebieskie TV i reflektory.
- `08_location_stamp_v03.png` — Karta lokacji z pieczątką `ZAŁATWIONE`.
- `09_chapter_summary_v03.png` — Protokół podsumowania 7 dni Rozdziału I (1984) z osiągnięciami.

## 4. Jawne ograniczenia środowiska testowego

- **Odsłuch akustyczny (subiektywna ocena barwy dźwięku):** w zautomatyzowanym środowisku zweryfikowano obecność magistral, puli odtwarzaczy, długości próbek (45–61 s) i brak błędów odtwarzania, natomiast rzeczywiste odsłuchanie balansu głośności na głośnikach wymaga uruchomienia gry przez użytkownika (suwaki wszystkich 7 grup są dostępne od ręki w Opcjach).
- **Pochodzenie próbek audio:** wszystkie 36 plików `.wav` powstało w procesie wielowarstwowej syntezy DSP w Pythonie (CC0) zamiast nagrań terenowych; architekturę opisano w [AUDIO_LICENCJE.md](AUDIO_LICENCJE.md).
