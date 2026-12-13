# CHANGELOG – Komitet Kolejkowy

## [0.2.0] – Żyjące Osiedle (Brutalistyczny interfejs, animacje, zapis i 7-dniowa kampania)

### Nowy kierunek artystyczny – Polski brutalizm lat 70. i 80.
- Gruntownie przebudowano `Palette.gd` i `ThemeBuilder.gd`: betonowe szarości, grafit, oliwkowe panele techniczne, tablice korkowe, bakelitowe przełączniki 3D, papierowe formularze administracyjne z przybrudzonymi krawędziami i czerwone pieczątki urzędowe (`ZATWIERDZONO`, `WERSJA 0.2`).
- Wprowadzono jednolitą typografię maszynową (`SystemFont`: Consolas / Liberation Mono / DejaVu Sans Mono / Courier New) z pełną obsługą polskich znaków diakrytycznych w rozdzielczości `640 × 360`.
- Zachowano wyraziste sylwetki i kolorystykę wszystkich 5 bohaterów Komitetu (Babcia, Kuzyn, Dzieciak, Wujek, Sąsiad).

### Żyjąca mapa osiedla
- **Animowani mieszkańcy (`AmbientNPCSystem.gd`):** 7 mieszkańców spacerujących wyłącznie po grafie chodników (bez przenikania przez budynki), z 3-klatkową animacją chodu, postojami przy ławkach/sklepach i krótkimi dymkami rozmów.
- **Ruch uliczny PRL (`TrafficSystem.gd`):** nowe sprite'y PNG Fiata 126p, dostawczego Żuka, Nysy 522, autobusu Jelcz (zatrzymuje się na przystanku i animuje otwieranie/zamykanie drzwi) oraz ciężarówki dostawczej Star 200 przy sklepie podczas dostaw.
- **Pogoda (`WeatherSystem.gd` + `WeatherOverlay.gd`):** 6 wariantów (Pochmurno, Lekki deszcz, Ulewa, Śnieg, Mgła, Przejaśnienia) powiązanych z dniami kampanii, z ostrymi efektami pikselowymi (krople, kałuże, płatki śniegu, mgła) i realnym wpływem na rozgrywkę (np. spadek Cierpliwości, skuteczność Patrolu MO, trudność napraw).
- **Pora dnia i oświetlenie (`TimeOfDaySystem.gd` + `CanvasModulate`):** 4 pory (Poranek, Dzień, Popołudnie, Wieczór) powiązane z postępem akcji dnia; wieczorem mapa ciemnieje i zapalają się ciepłe światła w oknach bloków, witrynach sklepów i latarniach.
- **Aktywne lokacje (`LocationAnimationController.gd`) i widoczne wydarzenia (`RandomEventSystem.gd`):** dyskretne animacje pojawiające się wyłącznie w lokacjach z aktywną misją lub wydarzeniem oraz klikalna karta wydarzenia na mapie.

### Rozwój postaci, przydziały, zapis i 7-dniowa kampania
- **Doświadczenie i poziomy (`MemberProgressionSystem.gd`):** każdy z 5 członków Komitetu zdobywa XP, awansuje (Poziomy 1–3) i odblokowuje umiejętności realnie wpływające na misje (np. +20 Cierpliwości Babci, 0 kosztu materiałów Wujka, -2 Podejrzeń Kuzyna, dłuższy stołek Sąsiada, +10 Cierpliwości z herbaty Dzieciaka).
- **Bezkonfliktowe przydzielanie postaci:** wyeliminowano przydzielanie jednej osoby do wielu misji naraz; dodano statusy `Dostępny`, `Przydzielony`, `Odpoczywa` i `Niedostępny`.
- **System zapisu (`SaveSystem.gd`):** 3 ręczne sloty (`Teczka 1–3`) + automatyczny zapis po zakończeniu dnia (`Autosave`), format JSON v2 w `user://saves/`, walidacja i ochrona przed uszkodzonymi plikami, pełne menu „Wczytaj grę”.
- **Siedmiodniowy Rozdział I (`CampaignManager.gd` + `ChapterSummary.tscn`):** 7 unikalnych dni fabularnych (od *Pierwszego zebrania* po *Wielkie zebranie*) z osobnymi misjami, wydarzeniami i pogodą oraz papierowym protokołem podsumowania Rozdziału I po 7. dniu.
- **Architektura dźwięku (`AudioManager.gd`):** osobne suwaki głośności otoczenia/muzyki oraz efektów SFX w Opcjach + zestaw lekkich syntetyzowanych sampli tymczasowych `.wav` gotowych do podmiany na nagrania terenowe.

## [0.1.0] – Strategia Osiedlowa
- Wprowadzenie trzyczęściowego cyklu dnia (Rano – Piwnica, Dzień – Mapa osiedla, Wieczór – Rozliczenie).
- Dodanie 11 interaktywnych lokacji na mapie, 5 członków Komitetu, barteru, 4 ulepszeń osiedla oraz 3 rodzajów misji (Kolejka, Naprawa windy, Konflikt sąsiedzki).

## [0.0.1] – MVP Etap 1 (Kolejka)
- Podstawowa taktyczna minigra kolejki (QueueManager, 3 jednostki, Cwaniak, Patrol MO, Podejrzenia, Cierpliwość).
