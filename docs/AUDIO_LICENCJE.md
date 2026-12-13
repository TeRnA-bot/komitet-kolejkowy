# Dokumentacja zasobów audio i licencji (Komitet Kolejkowy v0.3)

## Pochodzenie i licencja próbek

Wszystkie pliki `.wav` zawarte w katalogu `res://assets/audio/` zostały **wygenerowane procedurami wielowarstwowej syntezy DSP** w języku Python (wyłącznie biblioteka standardowa) specjalnie na potrzeby projektu **„Komitet Kolejkowy”** i udostępnione są na licencji **CC0 1.0 Universal (domena publiczna / zasoby własne projektu)**.

> **Jawna nota transparentności:** Środowisko budowania projektu nie ma dostępu do komercyjnych bibliotek nagrań terenowych ani zewnętrznych baz sampli. Zamiast krótkich, 2-sekundowych syntetycznych szumów z wersji v0.2, w wersji v0.3 przygotowano **60-sekundowe bezszwowe warstwy ambientowe** (z płynnym crossfadem końca i początku oraz nieregularnie rozmieszczonymi zdarzeniami tła), oryginalną **61-sekundową nostalgiczną pętlę muzyczną** oraz **23 zróżnicowane efekty pojazdów 1984 i odgłosów osiedla**. Architektura `AudioManager.gd` umożliwia bezproblemową podmianę dowolnego pliku `.wav` na nagranie terenowe (np. z Freesound.org CC0) bez jednej linijki zmian w kodzie!

## Architektura 7 magistral audio (`default_bus_layout.tres`)

| Magistrala | Przeznaczenie | Regulacja w Opcjach |
|---|---|---|
| `Master` | Suma główna wszystkich kanałów | Suwak `Ogólna (Master)` |
| `Ambience` | 60 s tło osiedla, piwnica, warstwy pogody (crossfade 1.4 s) | Suwak `Otoczenie (Ambience)` |
| `Vehicles` | Przejazdy aut 1984, autobusy, furmanka, rzadkie syreny | Suwak `Pojazdy (Vehicles)` |
| `NPC` | Gwizdek, szelest gazety, rozmowy na ławce, scenki w tle | Suwak `Mieszkańcy (NPC)` |
| `SFX` | Drzwi, narzędzia, piłka, dywan, pies, gołębie | Suwak `Efekty (SFX)` |
| `UI` | Kliknięcia przełączników, pieczątka, telefon, radio | Suwak `Interfejs (UI)` |
| `Music` | Delikatna, nostalgiczna pętla tła PRL | Suwak `Muzyka (Music)` |

## Katalog dostarczonych plików audio

### Długie ambienty (45–60 s, bezszwowe, `assets/audio/ambient/`)
- `amb_estate_day.wav` (60 s) — daleki szum miasta, wiatr między blokami, rzadkie ćwierkanie ptaków i gruchanie gołębi.
- `amb_estate_evening.wav` (60 s) — spokojniejszy wiatr wieczorny, niski pogłos osiedla.
- `amb_cellar.wav` (45 s) — niski pomruk rur centralnego ogrzewania w piwnicy i okazjonalne kapanie wody.
- `amb_weather_rain.wav` (60 s) — wielowarstwowy deszcz o parapety i asfalt.
- `amb_weather_storm.wav` (60 s) — intensywna ulewa z dwoma odległymi grzmotami (~16.5 s i ~44 s).
- `amb_weather_snow.wav` (60 s) — mroźny, świszczący wiatr zimowy między blokami.

### Muzyka tła (`assets/audio/music/`)
- `music_prl_nostalgia.wav` (61 s) — oryginalna, delikatna, melancholijna kompozycja inspirowana polskim kinem lat 80.

### Pojazdy 1984 (`assets/audio/vehicles/`)
- `veh_maluch.wav` (Fiat 126p, 2-cyl. chłodzony powietrzem), `veh_fiat125p.wav`, `veh_polonez.wav`, `veh_syrena.wav` (dwusuw), `veh_zuk.wav`, `veh_nysa.wav`, `veh_star.wav` (ciężki diesel), `veh_jelcz.wav`, `veh_ikarus.wav` (z charakterystycznym wyciem mostu), `veh_bus_stop.wav` (hamulce + pneumatyczne drzwi), `veh_horn.wav`, `veh_siren_mo.wav` (historyczny dwuton PRL używany wyłącznie przy wezwaniu służb), `veh_horse_cart.wav` (kopyta + skrzypienie drewnianego wozu).

### Odgłosy osiedla i UI (`assets/audio/sfx/` i `assets/audio/`)
- `env_carpet.wav` (trzepanie dywanu), `env_ball.wav` (piłka), `env_dog_bark.wav` (pies), `env_pigeons.wav` (trzepot skrzydeł), `env_tools.wav` (narzędzia przy Maluchu), `env_radio.wav` (radio Unitra), `env_phone.wav` (dzwonek telefonu RWT), `npc_whistle.wav`, `npc_newspaper.wav`, `npc_chatter.wav`, `sfx_click.wav`, `sfx_stamp.wav`, `sfx_door_creak.wav`.
