# Komitet Kolejkowy — v0.4 „Prawdziwe Życie Osiedla” (Kampania „Zima idzie”, Jesień 1984)

Humorystyczna, nostalgiczna strategia osiedlowa 2D pixel-art w **Godot Engine 4.8** (GDScript, rozdzielczość bazowa `640 × 360` ze skalowaniem `nearest` bez rozmywania pikseli), osadzona na polskim osiedlu z wielkiej płyty **jesienią 1984 roku**.

## Co nowego w wersji v0.4 – Prawdziwe Życie Osiedla

1. **Kampania fabularna „Zima idzie” (7 dni) + Stan Techniczny Budynku (`0–100`):**
   - Wyraźny cel nadrzędny: doprowadzić Blok mieszkalny nr 14 do gotowości przed zimą, zdać Kontrolę Administracji i obronić pozycję przed konkurencyjnym Komitetem z Bloku nr 16.
   - Pamięć konsekwencji między dniami (`story_flags`): zignorowane usterki (np. winda, wyciek, ogrzewanie) pogarszają Stan Techniczny w kolejnych dniach i wracają podczas Kontroli Administracji!
   - Wskaźnik **Stanu Technicznego Budynku** widoczny na górnym pasku (`TopStatusBar`), w raportach wieczornych i w Protokole Końcowym.

2. **PEŁNE NAZWY wszystkich 24 lokacji — ZERO skrótów w UI:**
   - Usunięto wszystkie skróty literowe (`KR`, `HQ`, `TRZ`, `GAR`, `BUS`, `B14`, `B16`, `SP`, `WAR`, `PL`, `M`) z mapy i całego interfejsu.
   - Rozbudowane osiedle **`1280 × 720`** (24 lokacje w 5 strefach: mieszkalnej, handlowej, usługowej, rekreacyjnej i transportowej) z kamerą `Camera2D` (WASD / strzałki / przeciąganie PPM + przycisk `[M] Całe osiedle ↔ Zbliżenie 1:1`).
   - Dyskretne ikonowe piny bez skrótów + pełna nazwa, strefa, mieszkańcy i aktywne sprawy na dymku hover oraz w oknie lokacji.

3. **Koniec pustych klik-zadań — 5 prawdziwych silników misji + 3-wyborowe decyzje fabularne:**
   - **NOWA MINIGRA: „Woda w piwnicy” (`WaterLeakMission.tscn`)** — animowana piwnica z pękniętą rurą, rosnącą kałużą, moknącymi kartonami i sąsiadami przenoszącymi zapasy (ratowanie kartonów, podstawianie wiadra, odnajdywanie właściwego zaworu i zakładanie opaski uszczelniającej).
   - **NOWA MINIGRA: „Zaginiony rower Wigry 3” & „Kontrola administracji spółdzielni” (`InvestigationMission.tscn`)** — eksploracja lokacji przez Dzieciaka, zbieranie tropów i dedukcja kryjówki roweru oraz 4-punktowy audyt Inspektora Krawczyka oparty na rzeczywistym Stanie Technicznym, flagach kampanii i przydziale członków Komitetu.
   - Zachowane i rozszerzone o wpływ relacji: **Kolejka (`DayPhase.tscn`)**, **Naprawa techniczna (`RepairMission.tscn`)** i **Konflikt sąsiedzki (`ResidentConflict.tscn`)**.
   - 7 wydarzeń fabularnych (w tym *„Uszkodzone drzwi do piwnicy”*) ma po **3 realne wybory** z konsekwencjami, a decyzje lokacyjne wymagają wymiany zasobów, pracy lub budowania relacji.

4. **Historyczne modele postaci 1984 (zero neonów lat 90.) + Kartoteka 8 Mieszkańców:**
   - Odświeżone stroje 1984 wszystkich 5 bohaterów Komitetu (wełniany płaszcz i chusta Babci, brązowa kurtka i wąs Kuzyna, anorak/pikowana kurtka Dzieciaka bez neonowego dresu, sztruksowa kurtka i kaszkiet Wujka, oliwkowy płaszcz Sąsiada).
   - 8 unikalnych, zindywidualizowanych mieszkańców osiedla (`RelationshipSystem.RESIDENTS_CATALOG`) z własnymi portretami, sprite'ami `144×32`, harmonogramami, powiązaniami i wpływem na zniżki, śledztwa oraz kontrolę: **Pani Halinka, Pan Mietek, Pan Zdzisław, Kierowniczka Pani Jadwiga, Dozorca Pan Kazimierz, Pan Stefan, Listonosz Marek i Inspektor Krawczyk**.

5. **100% skalibrowany ruch pojazdów i autobusów na asfalcie + 22 scenki środowiskowe:**
   - Ponowna kalibracja wszystkich 8 ścieżek `Path2D`/`Curve2D` (w tym dedykowanej zatoki autobusowej dla **Jelcza PR110** i **Ikarusa 280**).
   - Twardy test automatyczny na masce asfaltu `data/road_mask_1280x720.png`: **3006 / 3006 próbek (w tym szerokość kół autobusu) w 100% na asfalcie (`off = 0`)**, potwierdzony wizualnie na zrzucie ekranu `docs/screenshots/v04_02_bus_asphalt_debug.png`!
   - 22 rzadkie scenki środowiskowe (m.in. kot siedzący na masce Malucha, listonosz, dzieci chroniące się przed deszczem pod wiatą, robotnicy naprawiający chodnik, kolejka przy kiosku, wózek dziecięcy, trzepanie dywanów, furmanka konna na obrzeżach).

6. **Melancholijna muzyka PRL 1984 + przestrzenny system Radia Unitra:**
   - Dwie nowe, oryginalne kompozycje fortepianowo-smyczkowe (63,5 s i 66,0 s, CC0): *„Melancholia Jesieni”* i *„Szare Bloki 1984”*.
   - **Radio Unitra (`RadioUnitraSystem.gd`)** grające przestrzennie przy 5 lokacjach (m.in. w mieszkaniu Babci w Bloku nr 14, Piwnicy, Warsztacie, Barze mlecznym i Sklepie) + widżet w HUD + **wsparcie dla legalnie dodanej przez gracza własnej playlisty** w `user://radio_playlist/playlist.json` (szczegóły w [docs/RADIO_PLAYLISTA.md](docs/RADIO_PLAYLISTA.md)).

## Uruchamianie i testy (Godot 4.8)

- Otwórz `project.godot` w **Godot Engine 4.8** i naciśnij **F5** (scena startowa `res://scenes/MainMenu.tscn`).
- Sterowanie na mapie osiedla: `WASD` / strzałki / przeciąganie PPM lub ŚPM przesuwa kamerę, `[M]` lub przycisk `Całe osiedle` przełącza widok całej mapy `1280 × 720`, `[F3]` włącza nakładkę debugowania tras `Path2D` i grafu `AStar2D`.
- Testy automatyczne headless:
  ```powershell
  Godot_v4.8-stable_win64.exe --headless --path . --fixed-fps 60 res://tests/SmokeTest.tscn
  ```
  Wynik: **74 PASS, 0 FAIL**, czysty `stderr`.

## Dokumentacja

- [CHANGELOG.md](CHANGELOG.md) — pełna historia zmian v0.1 → v0.4
- [docs/ARCHITEKTURA.md](docs/ARCHITEKTURA.md) — opis scen, systemów i mapy `1280 × 720`
- [docs/RAPORT_TESTOW.md](docs/RAPORT_TESTOW.md) — raport 74 testów i inspekcji 7 zrzutów ekranu
- [docs/AUDIO_LICENCJE.md](docs/AUDIO_LICENCJE.md) — katalog dźwięków, licencje CC0 i polityka praw autorskich
- [docs/RADIO_PLAYLISTA.md](docs/RADIO_PLAYLISTA.md) — jak dodać własną legalną playlistę do Radia Unitra
