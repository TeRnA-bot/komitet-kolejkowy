# Komitet Kolejkowy – architektura (Etap 1)

## Struktura scen

```
MainMenu.tscn ──Nowa gra──▶ DayPhase.tscn ──koniec poziomu──▶ ResultsScreen.tscn
     ▲                           │  (Etap 2: NightPhase.tscn przed DayPhase)   │
     └──────────── Menu główne ◀─┴──────────────────────────────────────────────┘

DayPhase (Node2D, DayPhaseController.gd)
├── World
│   ├── Background      (DayBackground.gd – proceduralne osiedle, sklep, przystanek)
│   ├── QueuePath       (QueuePath.gd – pozycje slotów kolejki)
│   ├── ZoneOverlay     (strefy kontroli patrolu, wskaźnik kasy)
│   ├── Actors          (y-sort: jednostki, obywatele, stołki, przeciwnicy)
│   └── Effects         (latające napisy)
├── QueueManager        (czysta logika kolejki – tablica bez dziur)
├── DayEvents           (przerwa techniczna, mżawka)
├── ServeTimer          (co N s osoba przy drzwiach wchodzi do sklepu)
├── ArrivalTimer        (nowi obywatele na końcu kolejki)
└── HUD (DayHUD.tscn)   (górny pasek, karty jednostek, dziennik, pauza, pomoc)
```

## Główna pętla fazy dziennej

1. **ServeTimer** – osoba ze slotu 0 wchodzi do sklepu i kupuje towar
   (obywatel 1–3 szt., kumpel cwaniaka 2–3, jednostka gracza 3). Kolejka się dosuwa.
2. **ArrivalTimer** – na końcu dochodzą nowi obywatele.
3. **Cierpliwość** – jednostki w kolejce tracą ją co sekundę (mnożniki z wydarzeń),
   w rezerwie (przystanek) odzyskują. Przy 0 jednostka rezygnuje.
4. **Przeciwnicy** działają na własnych Timerach: wybór celu → telegrafowanie
   (wind-up, gracz może zareagować) → rozstrzygnięcie.
5. **Gracz** wydaje polecenia: do kolejki / wycofaj (stołek), zamień (szyk lub zmiennik),
   herbata (termos), umiejętności specjalne.
6. **Koniec**: towar = 0, czas = 0 lub brak aktywnych jednostek.
   Zwycięstwo, jeśli choć jedna jednostka weszła do sklepu.

## Zasady projektowe

- `GameState` (autoload) – stan przebiegu: Podejrzenia, termosy, listy, stołki, wynik.
  Przetrwa zmianę sceny, więc faza nocna (Etap 2) po prostu ustawi te wartości.
- `GameManager` (autoload) – przejścia między scenami i motyw UI.
- Dane w zasobach `.tres` (`data/units`, `data/enemies`, `data/levels`) – balans bez kodu.
- Każda jednostka i przeciwnik to osobna scena + skrypt dziedziczący po `Unit` / `Enemy`.
- HUD tylko czyta stan i wysyła polecenia – reguły gry są w kontrolerze i jednostkach.
- Komunikacja przez sygnały (`log_message`, `targeting_changed`, `level_finished`, …).

## Jak dodać nową jednostkę

1. `data/units/nowa.tres` (UnitData), 2. `scripts/units/Nowa.gd extends Unit`
   (nadpisz `_get_specific_block_reason`, `perform_ability`, `_draw_body`),
3. `scenes/units/Nowa.tscn`, 4. dopisz scenę do `roster` w pliku poziomu.

## Testy

```
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
```
