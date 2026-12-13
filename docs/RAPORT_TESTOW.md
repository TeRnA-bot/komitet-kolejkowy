# Raport testów – Komitet Kolejkowy: Strategia Osiedlowa

- **Silnik testowy:** Godot Engine `v4.8.stable.official.6b1d9928d`
- **Środowisko:** Windows 64-bit, OpenGL 3.3 Compatibility (NVIDIA GeForce RTX 2070) + tryb headless (`--fixed-fps 60`)
- **Rozdzielczość bazowa UI:** `640 × 360` (canvas_items, nearest texture filter, pixel snap)

## 1. Import i weryfikacja składni

Polecenie:
```powershell
Godot_v4.8-stable_win64.exe --headless --path . --import
```
- **Wynik:** `EXIT=0`, 0 błędów składni GDScript, 0 brakujących odwołań zasobów, 0 wpisów na `stderr`.

## 2. Automatyczne testy integracyjne i mechanik (`res://tests/SmokeTest.tscn`)

Polecenie:
```powershell
Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
```
- **Wynik:** **69 PASS, 0 FAIL** (`EXIT=0`, czysty `stderr`).

Zweryfikowane kryteria gotowości:
1. Ładowanie wszystkich 17 scen `.tscn` oraz 5 teł PNG `640 × 360` — **PASS**.
2. Ekran główny (`MainMenu.tscn`): wszystkie przyciski i stan `Kontynuuj` — **PASS**.
3. Start kampanii: 5 członków Komitetu, 4 ulepszenia osiedla, 3 misje Dnia 1, Rozdział I — **PASS**.
4. Poranne planowanie (`MorningPlanning.tscn`): akcje w piwnicy (lista, zwiad), zużycie porannych AP, zmiana składu misji — **PASS**.
5. Mapa osiedla (`NeighborhoodHub.tscn`): 11 interaktywnych lokacji, okno lokacji, panel Komitetu (5 postaci), panel rozwoju (4 ulepszenia) — **PASS**.
6. Minigra 2 – Naprawa windy (`RepairMission.tscn`): kara za złą kolejność (zwarcie `-1` próba), bonus Wujka z wąsem, ukończenie sekwencji `0→1→2→3`, wzrost Zaufania mieszkańców — **PASS**.
7. Minigra 3 – Konflikt sąsiedzki (`ResidentConflict.tscn`): wybór mediatora (Babcia), 3 tury dialogu, rozwiązanie konfliktu i wzrost Zaufania — **PASS**.
8. Minigra 1 – Kolejka (`DayPhase.tscn`): pełna zgodność wszystkich mechanik (zamiana szyku, tarcza Babci i ochrona osoby za nią, Lista społeczna Kuzyna, stołek i powrót Dzieciaka, skrót przez piwnicę, termos, Cwaniak, Patrol MO, Alarm 100%, warunki zwycięstwa i porażki) oraz dopisywanie zdobytej szynki do zasobów kampanii — **PASS**.
9. Symulacja balansu kolejki: gra pasywna (AFK) `0/4` wygranych, aktywny gracz `4/4` wygranych — **PASS**.
10. Wieczorne rozliczenie (`EveningSummary.tscn`): raport Dnia 1, zakup ulepszenia „Remont piwnicy”, wymiana barterowa towarów, przejście do Dnia 2 (aktywny bonus `+1 AP` rano i nowy zestaw 3 misji Dnia 2) — **PASS**.

## 3. Weryfikacja wizualna w 640 × 360

Wygenerowano i sprawdzono wizualnie zrzuty ekranu z rzeczywistego okna Godota 4.8 (`--resolution 640x360`) dla wszystkich 7 ekranów:
- `MainMenu`, `MorningPlanning`, `NeighborhoodHub`, `DayPhase`, `RepairMission`, `ResidentConflict`, `EveningSummary`.
- **Znalezione i naprawione podczas audytu wizualnego:**
  1. Dziedziczenie motywu `ThemeBuilder` w Godot 4 nie przechodziło z `Window` na korzenie `Control` → naprawiono w `GameManager._on_node_added`, dzięki czemu wszystkie panele i przyciski mają spójny ciemnogranatowy styl pixel-art z ostrymi ramkami.
  2. Podwójne zliczanie dzieci przed końcem klatki w przełączanym modalu na mapie → dodano `remove_child` przed `queue_free`.
  3. Podniesiono dolne ramię kolejki o 8 px (`y=210`), aby stało centralnie na płytach chodnika nad paskiem podpowiedzi.
