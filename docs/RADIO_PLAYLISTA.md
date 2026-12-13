# Radio Unitra — Własna playlista użytkownika (v0.4)

W grze **Komitet Kolejkowy v0.4** na osiedlu działa 5 odbiorników **Radia Unitra**:
1. **Mieszkanie Babci (Blok mieszkalny nr 14)**
2. **Siedziba Komitetu Osiedlowego – piwnica**
3. **Warsztat naprawczy Pana Mietka**
4. **Bar mleczny „Społem”**
5. **Sklep spożywczy**

Kiedy przesuwasz kamerę w pobliże któregoś z tych miejsc, głośność Radia Unitra płynnie rośnie, a główna muzyka tła lekko się przycisza. W prawym górnym rogu ekranu widżet pokazuje nazwę odbiornika, wykonawcę i tytuł aktualnie odtwarzanego utworu (z przyciskami `>>` następny utwór i `♪` wyciszenie).

## Jak dodać legalnie posiadane nagrania z lat 70. i 80.?

Gra **nie dołącza** chronionych prawem autorskim nagrań komercyjnych, ale pozwala Ci odtwarzać w Radiu Unitra Twoje własne, legalnie posiadane pliki `.ogg`, `.mp3` lub `.wav` (np. ulubionych polskich wokalistów z epoki):

1. Uruchom grę przynajmniej raz — automatycznie utworzy ona katalog danych użytkownika:
   - **Windows:** `%APPDATA%\Godot\app_userdata\Komitet Kolejkowy\radio_playlist\`
   - **Linux:** `~/.local/share/godot/app_userdata/Komitet Kolejkowy/radio_playlist/`
   - **macOS:** `~/Library/Application Support/Godot/app_userdata/Komitet Kolejkowy/radio_playlist/`
2. Skopiuj swoje legalnie posiadane pliki `.ogg`, `.mp3` lub `.wav` do folderu `radio_playlist/`.
3. Skopiuj wygenerowany automatycznie plik `playlist_example.json` jako **`playlist.json`** i uzupełnij metadane:

```json
[
  {
    "title": "Tytuł utworu",
    "artist": "Imię i nazwisko wykonawcy",
    "file": "moj_utwor_01.ogg"
  },
  {
    "title": "Drugi utwór",
    "artist": "Wykonawca",
    "file": "moj_utwor_02.mp3"
  }
]
```

4. Po ponownym uruchomieniu gry Twoje utwory pojawią się na początku playlisty Radia Unitra, a w widżecie na mapie wyświetlą się wpisane przez Ciebie pola **`artist` — `title`**!
5. Jeśli plik `playlist.json` nie istnieje lub jest pusty, Radio Unitra bezproblemowo odtwarza domyślne oryginalne kompozycje CC0 dołączone do gry.
