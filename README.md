# Komitet Kolejkowy

Humorystyczna, taktyczna gra strategiczna 2D w silniku **Godot 4.8** osadzona w realiach polskiego osiedla z przełomu PRL-u i lat 90.

## Status: Etap 1 – Rdzeń gry (MVP fazy dziennej)

Poziom demonstracyjny: **„Dostawa mięsa przed 1 Maja”** (towar: szynka konserwowa).

Zaimplementowano:
- **Menu główne** (`Nowa gra`, `Kontynuuj`, działające `Opcje`, `Wyjście`).
- **Scena fazy dziennej** z proceduralnym pixel-artem osiedla (`640 × 360`, ostre skalowanie pikseli): blok z wejściem do piwnicy, sklep mięsny z tabliczką `OTWARTE / PRZERWA`, trzepak, przystanek autobusowy (rezerwa) i zakręcająca kolejka.
- **System kolejki** (sloty bez dziur, płynne animacje chodu, zamiana szyku, zmiennicy, wycofywanie, stołki trzymające miejsce).
- **Trzy grywalne jednostki**:
  - **Babcia z siatką** (tank / obrońca) – *„A ja tu stałam!”* (tarcza chroniąca ją i osobę stojącą za nią przed Cwaniakiem).
  - **Kuzyn-kombinator** (sabotażysta) – *„Lista społeczna”* (przesuwa wybraną osobę o 1 miejsce do przodu kosztem listy i Podejrzeń).
  - **Dzieciak z trzepaka** (kurier / zwiadowca) – *„Przez piwnicę!”* (z rezerwy dostarcza herbatę, w kolejce wyprzedza osobę przed nim).
- **Dwóch przeciwników**:
  - **Cwaniak z innego osiedla** – telegrafuje atak i wpycha kumpla przed słabsze jednostki.
  - **Patrol MO** – patroluje kolejkę, podświetla strefy kontroli i odsyła ryzykowne jednostki na przystanek.
- **System Cierpliwości, Podejrzeń (0–100 z Alarmem), losowe wydarzenia dnia** (przerwa techniczna, mżawka) oraz **Ekran wyników**.
- **Architektura gotowa na Etap 2 (faza nocna)**: `GameState` i `GameManager` jako autoloady, dane w zasobach `.tres`.

## Uruchomienie

1. Otwórz **Godot 4.8** → **Import** → wskaż plik `project.godot`.
2. Uruchom projekt klawiszem **F5**.

## Testy automatyczne (headless)

```powershell
Godot_v4.8-stable_win64.exe --headless --path . --import
Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
```

Szczegóły struktury projektu: [docs/ARCHITEKTURA.md](docs/ARCHITEKTURA.md).
