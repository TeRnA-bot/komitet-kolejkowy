class_name RadioUnitraSystem
extends Node
## System przestrzennego Radia Unitra (1984) z obsługą lokalnych źródeł na mapie
## (mieszkanie Babci, piwnica, warsztat, bar mleczny, sklep) ORAZ legalnie dodanej
## przez gracza własnej playlisty z metadanymi (tytuł + wykonawca) w user://radio_playlist/.
## Projekt nie dołącza ani nie imituje żadnych utworów objętych prawem autorskim —
## domyślnie odtwarza oryginalne kompozycje CC0 stworzone specjalnie dla gry.

const USER_PLAYLIST_DIR := "user://radio_playlist"
const USER_PLAYLIST_JSON := "user://radio_playlist/playlist.json"
const USER_PLAYLIST_EXAMPLE := "user://radio_playlist/playlist_example.json"

const RADIO_SOURCES := [
	{"id": &"grandma_flat", "name": "Mieszkanie Babci (Blok nr 14)", "pos": Vector2(930, 615), "radius": 380.0},
	{"id": &"cellar_hq", "name": "Siedziba Komitetu – piwnica", "pos": Vector2(895, 680), "radius": 320.0},
	{"id": &"repair_point", "name": "Warsztat naprawczy", "pos": Vector2(1620, 880), "radius": 340.0},
	{"id": &"pss_spolem", "name": "PSS Społem", "pos": Vector2(465, 600), "radius": 340.0},
	{"id": &"pewex", "name": "Pewex – sklep dewizowy", "pos": Vector2(265, 545), "radius": 320.0},
]

const BUILTIN_TRACKS := [
	{
		"title": "Ballada zza Ściany (1984)",
		"artist": "Orkiestra Osiedlowa (CC0)",
		"path": "res://assets/audio/radio/radio_ballada_1984.wav",
		"is_user": false,
		"is_announcement": false,
	},
	{
		"title": "Nokturn Wieczorny",
		"artist": "Zespół Kameralny (CC0)",
		"path": "res://assets/audio/radio/radio_nokturn_wieczorny.wav",
		"is_user": false,
		"is_announcement": false,
	},
	{
		"title": "Komunikat Jesienny (Program I, 1984)",
		"artist": "Studio Radiowe Unitra",
		"path": "res://assets/audio/radio/radio_announcement.wav",
		"is_user": false,
		"is_announcement": true,
	},
	{
		"title": "Melancholia Jesieni",
		"artist": "Kompozycja Oryginalna (CC0)",
		"path": "res://assets/audio/music/music_melancholia_jesieni.wav",
		"is_user": false,
		"is_announcement": false,
	},
]

var enabled: bool = true
var playlist: Array[Dictionary] = []
var current_index: int = 0
var nearest_source_name: String = "Mieszkanie Babci (Blok nr 14)"
var nearest_distance: float = 9999.0
var audibility: float = 0.0  # 0.0 .. 1.0 (przestrzenna słyszalność zależna od kamery!)

var _radio_player: AudioStreamPlayer
var _tuning_player: AudioStreamPlayer
var _tuning_stream: AudioStream
var _is_headless := false


func _ready() -> void:
	_is_headless = DisplayServer.get_name() == "headless"
	_radio_player = AudioStreamPlayer.new()
	_radio_player.name = "UnitraStreamPlayer"
	_radio_player.bus = &"Music"
	_radio_player.finished.connect(_on_track_finished)
	add_child(_radio_player)

	_tuning_player = AudioStreamPlayer.new()
	_tuning_player.name = "UnitraTuningPlayer"
	_tuning_player.bus = &"SFX"
	add_child(_tuning_player)

	if ResourceLoader.exists("res://assets/audio/radio/radio_tuning.wav"):
		_tuning_stream = load("res://assets/audio/radio/radio_tuning.wav") as AudioStream

	_ensure_user_playlist_template()
	reload_playlist()


func _ensure_user_playlist_template() -> void:
	DirAccess.make_dir_recursive_absolute(USER_PLAYLIST_DIR)
	if not FileAccess.file_exists(USER_PLAYLIST_EXAMPLE):
		var sample := [
			{
				"title": "Przykładowy utwór z własnej legalnej kolekcji",
				"artist": "Wykonawca (uzupełnij własny plik .ogg / .mp3 / .wav)",
				"file": "moj_utwor.ogg",
			}
		]
		var f := FileAccess.open(USER_PLAYLIST_EXAMPLE, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(sample, "  "))
			f.close()


func reload_playlist() -> void:
	playlist.clear()
	# 1. Legalna playlista użytkownika (jeśli istnieje user://radio_playlist/playlist.json)
	var user_loaded := _load_user_playlist_entries()
	for entry in user_loaded:
		playlist.append(entry)
	# 2. Oryginalne utwory CC0 stworzone dla gry
	for b in BUILTIN_TRACKS:
		var item: Dictionary = b.duplicate(true)
		if ResourceLoader.exists(String(item["path"])):
			item["stream"] = load(String(item["path"])) as AudioStream
		if item.get("stream", null) != null:
			playlist.append(item)
	current_index = 0
	if not playlist.is_empty():
		_start_current_track(false)


func _load_user_playlist_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(USER_PLAYLIST_JSON):
		return out
	var f := FileAccess.open(USER_PLAYLIST_JSON, FileAccess.READ)
	if f == null:
		return out
	var txt := f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(txt) != OK or not (json.data is Array):
		return out
	for raw in json.data:
		if not (raw is Dictionary):
			continue
		var fname := String(raw.get("file", "")).strip_edges()
		if fname == "":
			continue
		var full_path := "%s/%s" % [USER_PLAYLIST_DIR, fname]
		var stream := _load_external_audio(full_path)
		if stream == null:
			continue
		out.append({
			"title": String(raw.get("title", fname.get_basename())),
			"artist": String(raw.get("artist", "Własna playlista")),
			"path": full_path,
			"stream": stream,
			"is_user": true,
			"is_announcement": false,
		})
	return out


func _load_external_audio(path: String) -> AudioStream:
	if not FileAccess.file_exists(path):
		return null
	var ext := path.get_extension().to_lower()
	if ext == "ogg":
		return AudioStreamOggVorbis.load_from_file(path)
	if ext == "mp3":
		return AudioStreamMP3.load_from_file(path)
	if ext == "wav" and ClassDB.class_has_method(&"AudioStreamWAV", &"load_from_file"):
		return AudioStreamWAV.load_from_file(path)
	return null


func _start_current_track(play_tuning: bool) -> void:
	if playlist.is_empty():
		return
	current_index = posmod(current_index, playlist.size())
	var item: Dictionary = playlist[current_index]
	var s: AudioStream = item.get("stream", null)
	if s == null:
		return
	_radio_player.stream = s
	if play_tuning and not _is_headless and _tuning_stream != null and enabled:
		_tuning_player.stream = _tuning_stream
		_tuning_player.volume_db = -14.0
		_tuning_player.play()
	if not _is_headless and enabled:
		_radio_player.play()


func _on_track_finished() -> void:
	if not enabled or _is_headless or playlist.is_empty():
		return
	current_index = (current_index + 1) % playlist.size()
	_start_current_track(false)


func next_track() -> void:
	if playlist.is_empty():
		return
	current_index = (current_index + 1) % playlist.size()
	_start_current_track(true)


func toggle_enabled() -> bool:
	enabled = not enabled
	if not enabled:
		_radio_player.stop()
	elif not _is_headless and not playlist.is_empty():
		_start_current_track(true)
	return enabled


func update_listener_pos(world_pos: Vector2, is_interior_radio: bool = false) -> float:
	if is_interior_radio:
		nearest_source_name = "Piwnica Komitetu"
		nearest_distance = 0.0
		audibility = 0.85 if enabled else 0.0
	else:
		var best_dist := 99999.0
		var best_src: Dictionary = RADIO_SOURCES[0]
		for src in RADIO_SOURCES:
			var d := world_pos.distance_to(src["pos"])
			if d < best_dist:
				best_dist = d
				best_src = src
		nearest_distance = best_dist
		nearest_source_name = String(best_src["name"])
		var rad := float(best_src["radius"])
		audibility = clampf(1.0 - (best_dist / rad), 0.0, 1.0) if enabled else 0.0

	if not _is_headless:
		if enabled and audibility > 0.04:
			if not _radio_player.playing and _radio_player.stream != null:
				_radio_player.play()
			_radio_player.volume_db = lerpf(-38.0, -10.5, audibility)
		else:
			_radio_player.volume_db = -48.0
	return audibility


func get_user_track_count() -> int:
	var c := 0
	for item in playlist:
		if bool(item.get("is_user", false)):
			c += 1
	return c


func get_status() -> Dictionary:
	var title := "Brak sygnału"
	var artist := ""
	var is_user := false
	if not playlist.is_empty():
		var item: Dictionary = playlist[posmod(current_index, playlist.size())]
		title = String(item.get("title", "Audycja 1984"))
		artist = String(item.get("artist", ""))
		is_user = bool(item.get("is_user", false))
	return {
		"enabled": enabled,
		"audible": enabled and audibility > 0.08,
		"audibility": audibility,
		"source_name": nearest_source_name,
		"distance": nearest_distance,
		"track_title": title,
		"artist": artist,
		"is_user_track": is_user,
		"playlist_size": playlist.size(),
		"user_tracks": get_user_track_count(),
	}
