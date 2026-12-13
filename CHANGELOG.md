# Changelog – Komitet Kolejkowy

## [0.3.0] – Realistyczne Osiedle (Rok 1984)

### Pojazdy 1984 i Ruch Uliczny (`TrafficSystem.gd`)
- Ustanowiono **rok 1984** jako historyczny kanon wizualny projektu (usunięto wszystkie płaskie sprite'y boczne z v0.2 i wyczyszczono statyczne auto z tekstury jezdni).
- Wygenerowano **13 izometrycznych modeli 3/4 z góry (2:1)** w osobnych wariantach kierunkowych (`NE`, `SW`, plus `NW`/`SE` dla skrętów): Fiat 126p, Fiat 125p, FSO Polonez 1500, Syrena 105, Żuk, Nysa 522, Star 200, Jelcz PR110, Ikarus 280, Nysa MO, Fiat 125p karetka, Star straży pożarnej, śmieciarka MPO oraz **4-klatkową animowaną furmankę konną** (`horse_cart_{ne,sw,nw,se}.png`).
- Przebudowano `TrafficSystem.gd` na 5 rzeczywistych tras **`Path2D`/`Curve2D`** z ruchem prawostronnym, **zerowym obracaniem sprite'ów (`rotation == 0.0`)**, rzadkim ruchem 1984 (0 aut osobowych na starcie, konfigurowalna gęstość w Opcjach), zatrzymywaniem autobusów na przystanku z obsługą pasażerów, pojawianiem się służb wyłącznie przy wydarzeniach oraz wieczornymi reflektorami.

### Piesi (`AmbientNPCSystem.gd`) i Scenki w Tle (`AmbientVignetteSystem.gd`)
- Przebudowano ruch pieszych na **26-węzłowy graf `AStar2D`** dopasowany co do piksela do chodników, ścieżek podwórka i przejścia dla pieszych.
- Dodano 10 arkuszy 6-klatkowych (przód + tył) mieszkańców i 8 rekwizytów lat 80. (`prop_umbrella`, `prop_pigeon`, `prop_dog`, `prop_ball`, `prop_milk_crates`, `prop_carpet`, `prop_laundry`, `prop_dumpster`).
- Wprowadzono 9 mieszkańców z harmonogramami (pory dnia, pogoda, wsiadanie do autobusu, czekanie przed przejściem, separacja, parasole w deszczu, odśnieżanie zimą) oraz wspólny **Y-sort (`YSortWorld`)** z pojazdami i scenkami.
- Dodano **`AmbientVignetteSystem.gd`** z 15 rzadkimi scenkami środowiskowymi z cooldownami i warunkami pory dnia/pogody oraz smaczki 1984 w `LocationAnimationController.gd` (anteny TV, tabliczki bloków 14/16, niebieskie ekrany TV z sylwetkami wieczorem, gołębie na dachu).
- Dodano tryb diagnostyczny **`DebugPathsOverlay.gd`** (klawisz **`F3`** i opcja w menu) wizualizujący ścieżki `Path2D` i graf `AStar2D`.

### Obowiązkowy Postęp Dnia i Kampania
- Wprowadzono nadrzędną funkcję **`GameState.can_advance_day()`** sprawdzaną przez HUD oraz `GameManager.go_to_evening_summary()`: wymaga min. 2 wykorzystanych punktów akcji, rozliczenia Zadania Głównego, rozstrzygnięcia Wydarzenia Dnia oraz braku aktywnej misji.
- Dodano opcję jawnego zamknięcia misji (`forfeit_mission`) i wydarzenia (`dismiss_random_event`) jako `NIEZAŁATWIONE` (0 AP, konsekwencje fabularne), zapobiegającą softlockowi.
- Rozbudowano `ChapterSummaryController.gd` o system osiągnięć Komitetu, listę konsekwencji porażek i animację pieczątki; zaktualizowano `SaveSystem.gd` do **wersji formatu v3** (z kompatybilnością wsteczną v2).

### Interfejs PRL i System Audio
- Zastąpiono wielkie prostokątne etykiety lokacji na mapie lekkimi pinami ikonowymi (`22 × 14 px`) z podświetleniem budynku i papierowym dymkiem hover, dodano Panel Postępu Dnia, pieczątki `ZAŁATWIONE`/`NIEZAŁATWIONE`, animacje rozwijania dokumentów i interaktywne wyposażenie piwnicy (Telefon, Radio Unitra, Zegar, Mapa, Teczki).
- Utworzono `default_bus_layout.tres` z **7 magistralami audio** (`Master`, `Ambience`, `Vehicles`, `NPC`, `SFX`, `UI`, `Music`) i przebudowano `AudioManager.gd` (pula 10 odtwarzaczy, crossfade 60 s ambientów, tłumienie odległościowe, pitch/volume jitter, anti-spam).
- Wygenerowano 36 plików WAV (w tym sześć bezszwowych 45–60 s warstw otoczenia/pogody, 61 s nostalgiczną muzykę tła, 13 dźwięków pojazdów 1984 i 10 dźwięków osiedla) oraz dodano 7 suwaków głośności w Opcjach i dokumentację `docs/AUDIO_LICENCJE.md`.

---

## [0.2.0] – Żyjące Osiedle
- Całkowita przebudowa stylistyki na polski brutalizm lat 70./80. (`Palette.gd`, `ThemeBuilder.gd`).
- Pierwsze wersje systemów `WeatherSystem`, `TimeOfDaySystem`, `AmbientNPCSystem`, `TrafficSystem`, `LocationAnimationController`, `AudioManager`.
- 7-dniowy Rozdział I z ekranem `ChapterSummary.tscn`, bezkonfliktowy przydział i rozwój XP 5 członków Komitetu (`MemberProgressionSystem.gd`) oraz system zapisu `SaveSystem.gd` (3 sloty + autosave).

## [0.1.0] – Strategia Osiedlowa (Przebudowa z MVP kolejki)
- Przejście z pojedynczej minigry kolejkowej na trzyczęściowy cykl dnia (Rano – Mapa Osiedla – Wieczór), 11 lokacji, 5 członków Komitetu, 3 grywalne minigry (Kolejka, Naprawa windy, Konflikt sąsiedzki), system barteru i rozwoju osiedla.
