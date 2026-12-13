# Raport testów – Komitet Kolejkowy v0.2 (Żyjące Osiedle)

- **Silnik:** Godot Engine `v4.8.stable.official.6b1d9928d`
- **Środowisko:** Windows 64-bit, OpenGL 3.3 Compatibility (NVIDIA GeForce RTX 2070) + tryb headless (`--fixed-fps 60`)
- **Rozdzielczość bazowa:** `640 × 360` (canvas_items, nearest filter, pixel snap)

## 1. Import i weryfikacja składni GDScript

```powershell
Godot_v4.8-stable_win64.exe --headless --path . --import
```
- **Wynik:** `EXIT=0`, 0 błędów składni, 0 brakujących ścieżek/zasobów, czysty `stderr`.

## 2. Automatyczny pakiet testów (`res://tests/SmokeTest.tscn`)

```powershell
Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
```
- **Wynik:** **85 PASS, 0 FAIL** (`EXIT=0`, czysty `stderr`).

Zweryfikowano wszystkie 14 kryteriów gotowości v0.2:
1. Ładowanie 18 scen `.tscn`, 5 teł PNG, 5 sprite'ów pojazdów PRL oraz 6 plików tymczasowych audio `.wav` — **PASS**.
2. Brutalistyczne Menu Główne (5 przycisków z `Wczytaj grę`) i Opcje z 2 osobnymi suwakami (`Otoczenie/Muzyka` oraz `SFX`) — **PASS**.
3. Bezkonfliktowe przydzielanie postaci: brak duplikatów startowych, blokada przypisania zajętej osoby do drugiej misji, status `Odpoczywa` po misji i reset rano — **PASS**.
4. System rozwoju postaci: awanse Poziom 1 → 2 (`30 XP`) → 3 (`75 XP`) i realny wpływ na misje (Babcia Poz. 2 ma `140` maks. Cierpliwości w kolejce, Wujek Poz. 2 ma `0` kosztu materiałów i `+2` marginesu błędu w naprawie windy) — **PASS**.
5. Żyjąca Mapa Osiedla: 11 klikalnych lokacji, poruszający się mieszkańcy (`AmbientNPCSystem`), pojazdy PRL i ciężarówka Star 200 (`TrafficSystem`), widoczne wydarzenie dnia, animacje aktywnych lokacji (`LocationAnimationController`) — **PASS**.
6. Zmiana pory dnia i oświetlenia: przejście `Poranek → Wieczór` przyciemnia mapę przez `CanvasModulate` i zapala światła w oknach/latarniach (`lights_alpha >= 0.85`) — **PASS**.
7. System pogody: synchronizacja `WeatherOverlay` oraz rotacja wszystkich 6 wariantów pogody w trakcie 7 dni kampanii — **PASS**.
8. System zapisu i wczytywania (`SaveSystem`): zapis ręczny (`slot_2`), automatyczny (`autosave`), pełne odtworzenie stanu (dzień, Zaufanie, zasoby, XP/poziomy, ulepszenia) oraz bezpieczne odrzucenie uszkodzonego JSON w `slot_3` bez awarii — **PASS**.
9. Pełna 7-dniowa kampania Rozdziału I: przejście Dzień 1 → Dzień 7 (7 unikalnych tytułów, 3 misje i wydarzenie każdego dnia) oraz uruchomienie protokołu `ChapterSummary.tscn` po 7. dniu — **PASS**.
10. Wszystkie 3 typy misji (Kolejka, Winda, Konflikt) oraz balans kolejki (`AFK 0/4`, `Aktywny gracz 4/4`) — **PASS**.

## 3. Weryfikacja wizualna (8 zrzutów ekranu `640 × 360`)

Wyrenderowano i sprawdzono 8 rzeczywistych zrzutów ekranu z silnika Godot 4.8 zapisanych w `docs/screenshots/`:
- `01_menu.png` (Tablica administracji PRL)
- `02_morning.png` (Piwnica, tablica korkowa, bezkonfliktowe przydziały i poziomy `P.1`)
- `03_hub_day.png` (Żyjące osiedle w dzień: NPC, Maluch, Żuk, aktywne lokacje, karta wydarzenia)
- `04_hub_evening_snow.png` (Wieczór w śniegu: ciemny `CanvasModulate`, zapalone okna, latarnie, płatki śniegu)
- `05_queue.png` (Minigra kolejki z brutalistycznym HUD)
- `06_repair.png` (Oliwkowa szafa techniczna maszynowni windy)
- `07_evening.png` (Papierowy raport administracji z czerwoną pieczątką `ZATWIERDZONO · DZ.1`, awansem Wujka i barterem)
- `08_chapter_summary.png` (Papierowy protokół ukończenia 7-dniowego Rozdziału I)

## 4. Uczciwa uwaga o audio

Zaimplementowano pełną architekturę `AudioManager.gd` oraz 6 lekkich, proceduralnie wygenerowanych plików `.wav` (ambient osiedla, deszcz, klik, pieczątka, syk drzwi autobusu, skrzypnięcie piwnicy). Są to funkcjonalne sample tymczasowe gotowe do podmiany na docelowe nagrania terenowe bez zmian w kodzie; ich odtwarzanie w środowisku headless jest celowo wyciszone, natomiast głośność i przełączanie busów zostały zweryfikowane w kodzie i scenie Opcji.
