# Komitet Kolejkowy — v0.9 „Życie, Nagrody, Radio Unitra i Kronika Komitetu” (Polska 1984)

Humorystyczna, nostalgiczna strategia osiedlowa 2D pixel-art z elementami przygodówki i 13 dopracowanych minigier w **Godot Engine 4.8** (GDScript, rozdzielczość bazowa `640 × 360` z `canvas_items`, pixel-snappingiem i warstwową grafiką), osadzona na polskim osiedlu z wielkiej płyty w **1984 roku**.

## Co nowego w wersji v0.9 – Życie, Nagrody, Radio Unitra i Kronika Komitetu

1. **Zebranie mieszkańców — jedno źródło relacji, portrety i 720 permutacji (`MeetingSeatingMinigame.gd`):**
   - Wspólna funkcja `get_pair_relationship()` obsługuje jednocześnie kolorowanie linii (`zielona` = zgodność, `czerwona` = konflikt, `szara` = neutralna — wyraźnie opisana w legendzie, NIE jest błędem!), ocenę 5 reguł, emocje, komentarze lokatorów i wynik końcowy.
   - Portrety wszystkich 6 uczestników, animacje zamiany miejsc, zielony baner **`WSZYSTKIE WARUNKI SPEŁNIONE – ZEBRANIE MOŻE SIĘ ROZPOCZĄĆ`**, 2 warianty zagadki zweryfikowane na `6! = 720` permutacjach (`4` i `8` poprawnych rozwiązań) oraz jednorazowa premia `+2 Zaufania`.

2. **System tematycznych nagród za minigry (`MinigameRewardSystem.gd`, `MinigameBase.gd`, `EveningSummaryController.gd`):**
   - 11 tematycznych bonusów zależnych od wyniku (`PERFECT` / `SUCCESS` / `PARTIAL` / `FAIL` — przy `FAIL` brak głównej nagrody), bez dublowania i z animowaną sekcją **`★ DODATKOWA NAGRODA`** na ekranie wyników.
   - Udana naprawa rury odblokowuje jednorazowe wydarzenie wieczorne — **Zaproszenie na domowy obiad u Pani Halinki** (z kompotem, +10 relacji, +3 Zaufania i regeneracją zmęczonego członka Komitetu!).

3. **Globalny limit 1 próby tej samej minigry dziennie + 7-dniowa rotacja (`GameState.gd`, `GameManager.gd`, `CampaignManager.gd`):**
   - Rejestr `minigame_attempts_by_day` blokuje ponowne uruchomienie tej samej minigry tego samego dnia (również po przerwaniu, zmianie sceny i wczytaniu zapisu!), pozwalając grać w inne minigry i resetując się dopiero następnego dnia. Błędy ładowania nie zużywają próby.
   - 7 tematów dni kampanii „Zima idzie” z zapisywaną rotacją `daily_minigame_rotation` bez sąsiadujących powtórek.

4. **Losowy, zawsze rozwiązywalny Załadunek Żuka A07 (`CargoLogisticsMinigame.gd`):**
   - 9 typów paczek z prawdziwymi teksturami pixel-art (dodano długie rury `1×4`, małą paczkę `1×1` i dużą skrzynię `3×2`), 3 tryby (`Lekki / Mieszany / Trudny`), deterministyczny generator z walidacją **backtracking** (`solve_order_backtracking()`) gwarantującą 100% istnienie rozwiązania oraz zapis zestawu dnia w `GameState.daily_cargo_orders`.

5. **Transport węgla — prawdziwa piwnica PRL lat 80., długa trasa 1360 px i kamera (`CoalTransportMinigame.gd`):**
   - 13 tekstur i sprite'ów piwnicy (`assets/sprites/cellar/`: beton, tynk z cegłą, drzwi boksów, rury, filary, regał ze słoikami, rower, skrzynki, wiadra, kałuże, stos węgla, worki i metalowy wózek).
   - Mapa `1360 × 480 px` z płynną kamerą podążającą za wózkiem (HUD nieruchomy), przechodzącym dozorcą i losowymi przeszkodami walidowanymi algorytmem **BFS** z pełnym rozmiarem wózka `CART_HALF`.

6. **Śledztwo 2D „Wigry 3” — kolizje stóp, debug `[F3]` i wieloznaczne wskazówki (`WigryInvestigationMinigame.gd`):**
   - Wielopunktowa kolizja stóp (`KID_FOOT_HALF`) + zweryfikowane korytarze chodników, odrzucanie dalekich dachów i korekcja kliknięć przy ścianach (zero niewidzialnych blokad i przenikania!) oraz tryb debugowania **`[F3]`**.
   - 8 niejednoznacznych wskazówek ze źródłem, czasem i ukrytą wiarygodnością (`high / medium / low`) + Tablica Dedukcji z łączeniem par z lewej na prawą, odrzucaniem sprzecznych relacji i wyborem 1 z 3 hipotez.

7. **Strefy przechodniów (`AmbientNPCSystem.gd`):**
   - 6 spójnych podgrafów `AStar2D` (`ZONE_NODES`: podwórko, centrum handlowe, targowisko, garaże i warsztat, szkoła, zaplecze północne) — 12 zwykłych mieszkańców nie opuszcza przypisanej strefy, a jedyne jawne wyjątki służbowe (`inter_zone = true`) to Listonosz Marek, Inspektor Krawczyk i Milicjant.

8. **Radio Unitra — 5-warstwowe analogowe audio i polskie audycje z 1984 r. (`RadioTuningMinigame.gd`, `assets/audio/radio/`):**
   - 5 niezależnych warstw (`RadioStatic`, `RadioCrackle`, `RadioVoice`, `RadioSignal`, `RadioHum`) mieszanych płynnie w czasie rzeczywistym bez skoków (4 długie, 14-sekundowe bezszwowe pętle + 8 oryginalnych polskich audycji z 1984 r. przez filtr starego głośnika Unitra; subtelny analogowy szum i przydźwięk 50 Hz pozostają nawet przy 100% strojenia!).
   - Dwufazowy przebieg: strojenie na słuch i magiczne oko `EM84` → zatwierdzenie i odsłuch pełnego komunikatu → automatyczny wpis ze wskazówką i odnośnikiem lokacji w **Kronice Komitetu**.

9. **Kronika Komitetu Osiedlowego i `SaveSystem` v6 (`CommitteeChronicle.gd`, `ChroniclePanel.gd`, `SaveSystem.gd`):**
   - Stały zeszyt w kratkę dostępny z mapy osiedla (datownik 1984, portrety wyłącznie realnych uczestników z poprawną polską odmianą, filtry, stronnicowanie i klikalne **`Pokaż na mapie →`**).
   - Twarda kontrola unikalności po `id` (zero duplikatów po wczytaniu zapisu) oraz `SaveSystem` **v6** (kompatybilność wsteczna z zapisami v2–v5).

## Uruchamianie i testy (Godot 4.8)

- Otwórz `project.godot` w **Godot Engine 4.8** i naciśnij **F5** (`res://scenes/MainMenu.tscn`).
- Testy automatyczne headless:
  ```powershell
  Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
  ```
  Wynik: **104 PASS, 0 FAIL**, `EXIT=0`, całkowicie pusty `stderr`.

## Dokumentacja

- [CHANGELOG.md](CHANGELOG.md) — pełna historia zmian v0.1 → v0.9
- [docs/ARCHITEKTURA.md](docs/ARCHITEKTURA.md) — architektura systemów, 13 minigier, 5-warstwowego Radia Unitra i Kroniki
- [docs/RAPORT_TESTOW.md](docs/RAPORT_TESTOW.md) — raport 104 testów automatycznych i inspekcji 11 zrzutów ekranu v0.9
- [docs/AUDIO_LICENCJE.md](docs/AUDIO_LICENCJE.md) oraz [docs/RADIO_PLAYLISTA.md](docs/RADIO_PLAYLISTA.md)
