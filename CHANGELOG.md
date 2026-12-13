# Changelog — Komitet Kolejkowy

## [v0.4 – Prawdziwe Życie Osiedla („Zima idzie”, Jesień 1984)]
### Najważniejsze zmiany
- **Pełne nazwy wszystkich 24 lokacji — zero skrótów w UI:** usunięto skróty (`KR`, `HQ`, `TRZ`, `GAR`, `BUS`, `B14`, `B16`, `SP`, `WAR`, `PL`, `M`) ze wszystkich znaczników mapy i interfejsu; wprowadzono dyskretne piny ikonowe z pełną nazwą na dymku hover oraz w kartach lokacji.
- **Rozbudowane osiedle `1280 × 720` (24 lokacje w 5 strefach) z kamerą `Camera2D`:** dodano Bloki nr 18 i 20, Suszarnię, Boisko, Piekarnię, Bar mleczny „Społem”, Aptekę, Punkt skupu butelek, Węzeł cieplny – kotłownię, Administrację spółdzielni, Pocztę, Przychodnię oraz Targowisko na obrzeżach. Płynne przesuwanie WASD/strzałkami/PPM oraz przełącznik `[M] Całe osiedle (0.5×) ↔ Zbliżenie (1.0×)`.
- **Główna kampania „Zima idzie” + Stan Techniczny Budynku (`0–100`):** 7-dniowy ciąg fabularny z pamięcią konsekwencji (`story_flags`), wskaźnikiem Stanu Technicznego na `TopStatusBar` i w raportach wieczornych/końcowych.
- **Dwie nowe minigry i koniec pustych klik-zadań:**
  - `scenes/WaterLeakMission.tscn` (*„Woda w piwnicy”*): ratowanie kartonów, wylewanie wiadra, zagadka 3 zaworów i zakładanie opaski w czasie rzeczywistym.
  - `scenes/InvestigationMission.tscn`: śledztwo Dzieciaka (*„Zaginiony rower Wigry 3”*) oraz 4-punktowa *„Kontrola administracji spółdzielni”* Inspektora Krawczyka.
  - 3-wyborowe wydarzenia fabularne (w tym *„Uszkodzone drzwi do piwnicy”*) i realne decyzje lokacyjne z wymianą zasobów i zniżkami za relacje.
- **Nowe historyczne modele postaci 1984 i Kartoteka 8 Mieszkańców:** odświeżono 5 bohaterów Komitetu (usunięto neonowe dresy lat 90.) oraz dodano 8 zindywidualizowanych mieszkańców (Pani Halinka, Pan Mietek, Pan Zdzisław, Pani Jadwiga, Dozorca Kazimierz, Pan Stefan, Listonosz Marek, Inspektor Krawczyk) z portretami, sprite'ami `144×32` i realnym wpływem relacji.
- **Naprawa kalibracji autobusów i pojazdów:** ponowna kalibracja 8 ścieżek `Path2D` wraz z dedykowaną zatoką autobusową; twardy test `verify_asphalt_paths()` na masce `data/road_mask_1280x720.png` — **3006/3006 próbek (100%) na asfalcie (`off = 0`)**, zweryfikowany na zrzutach ekranu.
- **22 rzadkie scenki środowiskowe 1984:** dodano m.in. kota na masce Malucha, listonosza, dzieci pod wiatą w deszczu, robotników drogowych, poranną kolejkę przy kiosku, wózek dziecięcy i sąsiadkę wołającą dozorcę.
- **Melancholijna muzyka PRL 1984 + Radio Unitra:** dwie nowe 60+ sek. oryginalne kompozycje fortepianowo-smyczkowe (CC0), przestrzenne Radio Unitra w 5 lokacjach z widgetem HUD oraz obsługa legalnie dostarczanej przez gracza playlisty `user://radio_playlist/playlist.json`.
- **SaveSystem v4:** pełna serializacja Stanu Technicznego Budynku, relacji 8 mieszkańców i `story_flags` z zachowaniem kompatybilności z zapisami v2/v3.

## [v0.3 – Realistyczne Osiedle (1984)]
- Kanon wizualny 1984, 13 kierunkowych modeli pojazdów 3/4 (zero obracania płaskich sprite'ów), furmanka konna, graf `AStar2D` dla pieszych, 15 scenek środowiskowych, obowiązkowy postęp dnia (`can_advance_day()`), 7-magistralowy system audio i tryb debug `[F3]`.

## [v0.2 – Żyjące Osiedle]
- Brutalistyczny interfejs PRL (`ThemeBuilder`), animowani mieszkańcy, ruch uliczny, pogoda, pory dnia, rozwój 5 postaci (XP/poziomy), system zapisu w 3 slotach + autosave i 7-dniowa kampania.

## [v0.1 – Strategia Osiedlowa / MVP]
- Pierwsza grywalna wersja: faza poranna w piwnicy, mapa osiedla, kolejka przed mięsnym, naprawa windy, konflikt sąsiedzki i podsumowanie wieczorne.
