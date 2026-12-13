# Komitet Kolejkowy v0.2 – Żyjące Osiedle

Humorystyczna, brutalistyczna **strategia osiedlowa 2D** w silniku **Godot 4.8**, osadzona na polskim blokowisku z wielkiej płyty w latach 70. i 80. XX wieku.

## Najważniejsze cechy wersji 0.2

- **Brutalistyczny interfejs administracji PRL:** metalowe ramki, przełączniki 3D, tablice korkowe, papierowe formularze z czerwoną pieczątką `ZATWIERDZONO` oraz czcionka maszynowa z pełnymi polskimi znakami (czytelne w `640 × 360`).
- **Żyjąca mapa osiedla (`NeighborhoodHub.tscn`):**
  - **11 interaktywnych lokacji** z subtelnymi animacjami aktywności wyłącznie tam, gdzie trwa misja lub wydarzenie.
  - **Animowani mieszkańcy** spacerujący po chodnikach osiedla.
  - **Ruch uliczny epoki PRL:** Fiat 126p, Żuk, Nysa 522, autobus Jelcz zatrzymujący się na przystanku z otwieranymi drzwiami oraz ciężarówka dostawcza Star 200 przy sklepie.
  - **6 wariantów pogody** (Pochmurno, Lekki deszcz, Ulewa, Śnieg, Mgła, Przejaśnienia) wpływających na wygląd mapy i mechaniki misji.
  - **4 pory dnia** (Poranek, Dzień, Popołudnie, Wieczór) z `CanvasModulate` oraz zapalającymi się wieczorem światłami w oknach, witrynach i latarniach.
- **Pełna 7-dniowa kampania Rozdziału I** (*Pierwsze zebranie* → *Wielkie zebranie*) zakończona oficjalnym protokołem w [ChapterSummary.tscn](scenes/ChapterSummary.tscn) i możliwością przejścia do Rozdziału II.
- **5 członków Komitetu z rozwojem (XP, Poziomy 1–3, umiejętności) i bezkonfliktowym przydzielaniem:** jedna postać nie może być przydzielona do dwóch misji naraz, a po zadaniu główny wykonawca odpoczywa.
- **3 działające typy misji:** taktyczna Kolejka (`DayPhase.tscn`), logiczna Naprawa windy/węzła (`RepairMission.tscn`) oraz system dialogowy Konfliktu sąsiedzkiego (`ResidentConflict.tscn`).
- **Kompletny system zapisu (`SaveSystem.gd`):** 3 teczki ręczne + automatyczny zapis po każdym dniu (`user://saves/*.json`, wersja formatu v2, ochrona przed uszkodzonymi plikami).
- **Architektura dźwięku (`AudioManager.gd`):** osobna regulacja głośności otoczenia/muzyki i efektów SFX w Opcjach. *Uwaga:* załączone pliki w `assets/audio/*.wav` to lekkie, syntetyzowane sample tymczasowe przygotowane do łatwej podmiany na docelowe nagrania terenowe.

## Uruchomienie w Godot 4.8

1. Otwórz **Godot 4.8** → **Import** → wskaż plik `project.godot`.
2. Uruchom projekt klawiszem **F5**.

## Testy automatyczne (Godot 4.8 headless)

```powershell
Godot_v4.8-stable_win64.exe --headless --path . --import
Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
```

Dodatkowa dokumentacja:
- [docs/ARCHITEKTURA.md](docs/ARCHITEKTURA.md)
- [docs/RAPORT_TESTOW.md](docs/RAPORT_TESTOW.md)
- [CHANGELOG.md](CHANGELOG.md)
- Zrzuty ekranu z `640 × 360`: `docs/screenshots/`
