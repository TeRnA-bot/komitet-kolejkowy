# Raport testów i weryfikacji wizualnej — Komitet Kolejkowy v0.9

- **Silnik:** Godot Engine `v4.8.stable.official.6b1d9928d` (Windows 64-bit)
- **Import zasobów (`--headless --import`):** `EXIT=0`, całkowicie pusty `stderr` (zaimportowano wszystkie 16 nowych PNG, 12 nowych WAV i nowe klasy globalne `MinigameRewardSystem`, `CommitteeChronicle`, `ChroniclePanel`)
- **Testy automatyczne (`res://tests/SmokeTest.tscn`):** **`104 PASS, 0 FAIL`**, `EXIT=0`, całkowicie pusty `stderr`

## Wyniki weryfikacji wymagań v0.9 (`tests/smoke_test.gd`)

1. **Sceny i nowe zasoby v0.9 (43 PASS):** wszystkie 41 scen `.tscn`, 22 tekstury ładunków Żuka i piwnicy PRL (`9` cargo + `13` cellar) oraz wszystkie 12 plików WAV Radia Unitra (`4` warstwy 14-sekundowe bezszwowe + `8` oryginalnych polskich audycji z 1984 r.).
2. **Etap 1 – Zebranie mieszkańców (3 PASS):**
   - Weryfikacja wszystkich `6! = 720` permutacji: Wariant 1 ma **4 poprawne rozwiązania**, Wariant 2 ma **8 poprawnych rozwiązań**.
   - Jedno źródło `get_pair_relationship()` poprawnie rozróżnia `positive`, `violated` i `neutral`; załadowano 6 portretów lokatorów.
   - Baner gotowości działa po spełnieniu 5/5 reguł, a premia `+2 Zaufania` doliczana jest dokładnie raz (`+12 baza + 2 premia = +14`, próba powtórnego odbioru odrzucona).
3. **Etap 2 – System nagród za minigry i Obiad u Pani Halinki (2 PASS):**
   - Naprawa rury (`PERFECT`) odblokowuje zaproszenie na domowy obiad u Pani Halinki; `accept_halinka_dinner()` budzi odpoczywającego Wujka (`wake_from_rest`), podnosi relację z Halinką, dodaje wpis Kroniki i blokuje drugie użycie.
   - Wynik `FAIL` nie przyznaje nagrody ani zaproszenia.
4. **Etap 3 – Limit 1 próby tej samej minigry dziennie (1 PASS wielowarstwowy):**
   - Przerwanie/rozpoczęcie `pipe_repair` blokuje ponowne uruchomienie z komunikatem, blokuje `GameManager.launch_minigame()`, pozwala uruchomić inną minigrę (`heating_control`), nie zużywa próby przy błędzie ładowania nieistniejącej sceny, przetrwa zapis/wczytanie `SaveSystem` v6 i odblokowuje się po przejściu do Dnia 2.
5. **Etap 4 – Rotacja minigier w kampanii 7 dni (1 PASS):**
   - 7 tematów dni i unikalne zestawy między sąsiednimi dniami (`duplikatów = 0`).
6. **Etap 5 – Losowy, zawsze rozwiązywalny Załadunek Żuka (2 PASS):**
   - 15/15 losowych generacji (`Lekki / Mieszany / Trudny` × 5 seedów) w **100% rozwiązywalne** przez solver `solve_order_backtracking()` (**15 unikalnych układów**).
   - 9 sprite'ów, pełne ułożenie z solvera, blokada nakładania, `Undo`, brak auto-końca oraz zapis zestawu dnia w `GameState.daily_cargo_orders`.
7. **Etap 6 – Transport węgla: grafika piwnicy, długa trasa 1360×480, kamera i BFS (2 PASS):**
   - 13 tekstur piwnicy, ścieżka BFS (`73 pkt`) dla pełnego `CART_HALF`, płynna kamera podążająca za wózkiem (`cam_offset.x: 0 → 748 px`), dowóz podnosi Stan Techniczny (`52 → 69`); porażka daje `FAIL` i obniża Stan Techniczny.
8. **Etapy 7–8 – Śledztwo 2D „Wigry 3” (4 PASS):**
   - Audyt `verify_investigation_graph()` 100% czysty (`8/8` hotspotów), stopy `KID_FOOT_HALF` nie wchodzą w budynki, dalekie dachy odrzucane, klik przy ścianie korygowany na chodnik, zero teleportu, tryb debug `[F3]`.
   - Fizyczne obejście 4 lokacji i zebranie 8 niejednoznacznych wskazówek; odrzucenie 2 sprzecznych relacji + 3 poprawne pary + Hipoteza A → `PERFECT` i nagroda mechanika; sprzeczna para + Hipoteza C → `FAIL` bez końca kampanii.
9. **Etap 9 – Strefy przechodniów i audyt świata (8 PASS):**
   - `verify_pedestrian_network()`: **`1126/1126` próbek czystych (`blocked_hits = 0`, `jaywalk_hits = 0`)**.
   - `verify_zone_confinement()`: **12 mieszkańców zamkniętych w 6 spójnych strefach**, **3 jawne służby z flagą `inter_zone`**, **`0` naruszeń**, **`0` niespójnych stref**.
   - Pojazdy: Jelcz PR110 = `3,24×` Malucha, Ikarus 280 = `4,00×` Malucha; asfalt **`3648/3648` (`off = 0`)**.
10. **Uzupełnienie 1 – Radio Unitra (2 PASS):**
    - Weryfikacja 5 poziomów jakości odbioru (`0% / 25% / 50% / 78% / 100%`) na `compute_audio_mix()`: płynny spadek szumu (z zachowanym minimalnym analogowym szumem i `hum 50 Hz` przy `100%`), płynny wzrost głosu (`0% → 94%`) i szczyt nośnej w strefie pośredniej.
    - 5 węzłów `AudioStreamPlayer`, pełny cykl strojenie → faza `PLAYBACK` → pojedynczy wpis Kroniki powiązany z lokacją (`cellar_hq`) + limit 1/dzień.
11. **Uzupełnienie 2 – Kronika Komitetu i `SaveSystem` v6 (3 PASS):**
    - Datownik 1984 (`14.10.1984` / `02.11.1984`), twarda blokada duplikatów po `id`, otwieranie zeszytu `ChroniclePanel` z klikalnym przejściem na mapę.
    - Pełny cykl `SaveSystem` v6 (save → reset → load) odtwarza Kronikę bez duplikatów, limity dzienne, nagrody, rotację i zamówienia Żuka.
12. **Regresja istniejących systemów (33 PASS):** Babcia „A ja tu stałam!” (6 scenariuszy), Kolejka 2.0 (zapasy, 17 wydarzeń, role 5 postaci, balans **4/4 aktywny gracz vs 0/4 AFK**), Poczta, Kartki, Ogrzewanie, 23 scenki środowiskowe, 7 magistral audio, 44 żarty 1984 oraz pełna 7-dniowa kampania „Zima idzie”.

## Ręcznie zweryfikowane zrzuty ekranu (`docs/screenshots/v09_*.png`)

Wszystkie 11 zrzutów wyrenderowano w Godot 4.8 (`1920×1080`) i obejrzano ręcznie. Po pierwszej inspekcji dopracowano 6 detali (wycięcie 1 z 6 klatek spritesheetu `npc_kazimierz.png` zamiast 2 w `CoalTransportMinigame`, wyrównanie par na Tablicy Dedukcji w `WigryInvestigationMinigame` aby czerwone nitki biegły lewa↔prawa przez środek, poprawna polska odmiana czasowników w `CommitteeChronicle`, kontrast plakietki `UNITRA`, paska stacji i zawijanie opisu w `RadioTuningMinigame`, szybszy fade-in karty `★ DODATKOWA NAGRODA` i ukrywanie banera instrukcji po zmianie fazy) i zweryfikowano ponownie:

- `v09_01_meeting_relations_portraits.png` — Zebranie mieszkańców: portrety 6 gości, zielone + szare linie, legenda i baner gotowości.
- `v09_02_reward_overlay_dinner.png` — Ekran wyników po naprawie rury z sekcją `★ DODATKOWA NAGRODA: Zaproszenie na domowy obiad u Pani Halinki`.
- `v09_03_cargo_random_solvable.png` — Losowy Załadunek Żuka A07 (tryb `HARD`, nowe paczki `3×2`, `L`, mleko, 2 koła zapasowe).
- `v09_04_coal_cellar_textures_camera.png` — Nowa grafika piwnicy PRL lat 80. z 13 teksturami, pojedynczym dozorcą, wózkiem i przesuniętą kamerą.
- `v09_05_wigry_debug_collisions.png` — Śledztwo 2D Wigry 3 w trybie debugowania `[F3]` (korytarze, kolizje budynków, graf i prostokąt stóp).
- `v09_06_wigry_deduction_hypotheses.png` — Tablica Dedukcji z czerwonymi nitkami lewa↔prawa i panelem 3 hipotez.
- `v09_07a_radio_heavy_static.png` — Radio Unitra przy silnych zakłóceniach (`OKO 0%`, wysoki `SZUM` i `TRZASK`).
- `v09_07b_radio_tuned_clean.png` — Radio Unitra przy idealnym nastrojeniu (`OKO 98%`, `STACJA ZABLOKOWANA`, żywy podgląd i słupki 5 warstw).
- `v09_07c_radio_broadcast_playback.png` — Radio Unitra — faza odsłuchu pełnego komunikatu z 1984 r. i wskazówki dla Kroniki.
- `v09_08a_chronicle_entries.png` — Kronika Komitetu Osiedlowego (zeszyt w kratkę z portretami, datownikiem 1984 i `Pokaż na mapie →`).
- `v09_08b_chronicle_after_reload.png` — Kronika Komitetu po zapisie i ponownym wczytaniu w `SaveSystem` v6 (identyczna zawartość, 0 duplikatów).
