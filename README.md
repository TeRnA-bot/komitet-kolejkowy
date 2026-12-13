# Komitet Kolejkowy – Strategia Osiedlowa

Humorystyczna, nostalgiczna **strategia osiedlowa 2D** w silniku **Godot 4.8** osadzona w realiach polskiego osiedla z wielkiej płyty (lata 70. i 80. XX wieku).

## Pętla rozgrywki (Cykl dnia)

1. **RANO – Planowanie w piwnicy (`MorningPlanning.tscn`)**:
   - Przegląd problemów, misji dnia i aktywnego wydarzenia losowego.
   - Przydzielanie składu z **5 członków Komitetu Osiedlowego** do konkretnych misji.
   - Ograniczona pula porannych punktów akcji (drukowanie list, parzenie termosów, przygotowywanie stołków, zwiad Dzieciaka).
2. **DZIEŃ – Interaktywna Mapa Osiedla (`NeighborhoodHub.tscn`)**:
   - **11 interaktywnych lokacji**: Blok 14, Piwnica (Baza Komitetu), Podwórko z trzepakiem, Plac zabaw, Sklep spożywczy, Sklep mięsny, Kiosk Ruchu, Garaże, Punkt napraw, Przystanek autobusowy, Blok 16 (Konkurencyjny Komitet).
   - Ograniczone Punkty Dnia wymuszają priorytetyzację misji, reakcji na wydarzenia losowe oraz akcji lokalnych.
   - Panel **Komitetu (5 postaci)** oraz panel **Rozwoju osiedla (ulepszenia)**.
3. **Trzy różnorodne, w pełni grywalne typy misji / minigier**:
   - **Dostawa mięsa / mąki (`DayPhase.tscn`)** – taktyczna kolejka ze wszystkimi zachowanymi mechanikami (sloty `QueueManager`, Cierpliwość, Cwaniak, Patrol MO, stołki, zmiennicy, termosy, listy, umiejętności Babci, Kuzyna i Dzieciaka, Alarm 100%).
   - **Winda nie działa / Awaria węzła (`RepairMission.tscn`)** – logiczna minigra naprawcza w maszynowni wymagająca prawidłowej kolejności czynności, zasobów i doboru fachowca (Wujek z wąsem daje schemat, 0 kosztu części i +1 margines błędu!).
   - **Sąsiad zza ściany / Spór z Blokiem 16 (`ResidentConflict.tscn`)** – rozbudowany system dialogowy z portretami rozmówców, paskami Napięcia i Zgody oraz unikalnymi opcjami dialogowymi zależnymi od wybranego mediatora.
4. **WIECZÓR – Rozliczenie (`EveningSummary.tscn`)**:
   - Raport dnia: wykonane misje, konsekwencje zignorowanych wydarzeń, bilans Zaufania, Podejrzeń i wpływów Konkurencyjnego Komitetu z Bloku 16.
   - **Wymiana barterowa** bez abstrakcyjnej waluty (z bonusem Kuzyna-kombinatora) oraz **ulepszenia osiedla**.
   - Przejście do kolejnego dnia kampanii (Dzień 2 wprowadza nowe misje i wydarzenia).

## System postaci (Komitet Osiedlowy – 5 członków)

- **Babcia z siatką** – kontakty społeczne, tarcza *„A ja tu stałam!”* w kolejce, pokojowe rozwiązania konfliktów.
- **Kuzyn-kombinator** – logistyka i handel, *„Lista społeczna”*, lepszy barter wieczorny, części spod lady w naprawach.
- **Dzieciak z trzepaka** – zwiad i skróty, *„Przez piwnicę!”* w kolejce, wykrywanie ukrytych przyczyn problemów.
- **Wujek z wąsem** – naprawy i administracja, schemat techniczny w maszynowni, mniejsze koszty części i +1 próba.
- **Sąsiad ze stołkiem** – wsparcie i zaplecze, darmowy dodatkowy stołek na start kolejki i 0 kosztu materiałów w naprawach.

## Uruchomienie w Godot 4.8

1. Otwórz **Godot 4.8** → **Import** → wybierz plik `project.godot`.
2. Uruchom projekt klawiszem **F5** (rozdzielczość bazowa `640 × 360`, skalowanie pixel-art bez rozmycia).

## Testy automatyczne (Godot 4.8 headless)

```powershell
Godot_v4.8-stable_win64.exe --headless --path . --import
Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
```

Szczegóły techniczne: [docs/ARCHITEKTURA.md](docs/ARCHITEKTURA.md) oraz [docs/RAPORT_TESTOW.md](docs/RAPORT_TESTOW.md).
