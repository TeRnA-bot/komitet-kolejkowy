extends Node
## Autoload: architektura dźwięków otoczenia i efektów UI/osiedla.
## Korzysta z lekkich syntetyzowanych sampli tymczasowych (.wav) w res://assets/audio/,
## gotowych do podmiany na nagrania terenowe bez zmiany kodu.
## Zapewnia oddzielną regulację głośności muzyki/otoczenia oraz efektów SFX.

var ambient_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer

var music_volume: float = 0.65
var sfx_volume: float = 0.80

var _streams: Dictionary = {}
var _current_ambient: StringName = &""
var _is_headless := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_is_headless = DisplayServer.get_name() == "headless"

	ambient_player = AudioStreamPlayer.new()
	ambient_player.name = "AmbientPlayer"
	add_child(ambient_player)
	ambient_player.finished.connect(_on_ambient_finished)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SfxPlayer"
	add_child(sfx_player)

	_preload_stream(&"ambient_estate", "res://assets/audio/ambient_estate.wav")
	_preload_stream(&"ambient_rain", "res://assets/audio/ambient_rain.wav")
	_preload_stream(&"click", "res://assets/audio/sfx_click.wav")
	_preload_stream(&"stamp", "res://assets/audio/sfx_stamp.wav")
	_preload_stream(&"bus_stop", "res://assets/audio/sfx_bus_stop.wav")
	_preload_stream(&"door_creak", "res://assets/audio/sfx_door_creak.wav")
	apply_volumes()


func _preload_stream(id: StringName, path: String) -> void:
	if ResourceLoader.exists(path):
		var s := load(path) as AudioStream
		if s != null:
			_streams[id] = s


func set_volumes(music_vol: float, sfx_vol: float) -> void:
	music_volume = clampf(music_vol, 0.0, 1.0)
	sfx_volume = clampf(sfx_vol, 0.0, 1.0)
	apply_volumes()


func apply_volumes() -> void:
	if ambient_player != null:
		ambient_player.volume_db = linear_to_db(maxf(music_volume * 0.45, 0.0001))
	if sfx_player != null:
		sfx_player.volume_db = linear_to_db(maxf(sfx_volume * 0.65, 0.0001))


func set_ambient_for_weather(is_rainy: bool) -> void:
	var target: StringName = &"ambient_rain" if is_rainy else &"ambient_estate"
	if _current_ambient == target and ambient_player.playing:
		return
	_current_ambient = target
	if _is_headless or music_volume <= 0.01:
		return
	var stream: AudioStream = _streams.get(target)
	if stream != null:
		ambient_player.stream = stream
		ambient_player.play()


func stop_ambient() -> void:
	_current_ambient = &""
	if ambient_player != null:
		ambient_player.stop()


func play_sfx(id: StringName) -> void:
	if _is_headless or sfx_volume <= 0.01 or sfx_player == null:
		return
	var stream: AudioStream = _streams.get(id)
	if stream != null:
		sfx_player.stream = stream
		sfx_player.play()


func play_click() -> void:
	play_sfx(&"click")


func play_stamp() -> void:
	play_sfx(&"stamp")


func play_bus_stop() -> void:
	play_sfx(&"bus_stop")


func play_door_creak() -> void:
	play_sfx(&"door_creak")


func _on_ambient_finished() -> void:
	if _current_ambient != &"" and not _is_headless and music_volume > 0.01:
		ambient_player.play()
