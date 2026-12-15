extends Node
## Autoload v0.4: wielokanałowy system audio z 7 magistralami (Master, Ambience,
## Vehicles, NPC, SFX, UI, Music), melancholijną ścieżką dźwiękową PRL 1984,
## przestrzennym systemem Radia Unitra (mieszkanie Babci, piwnica, warsztat, bar, sklep +
## legalna playlista gracza), dynamiczną pozycją słuchacza z kamery 1280×720 oraz pulą 10 SFX.

const BUS_NAMES := {
	"bus_master": &"Master",
	"bus_ambience": &"Ambience",
	"bus_vehicles": &"Vehicles",
	"bus_npc": &"NPC",
	"bus_sfx": &"SFX",
	"bus_ui": &"UI",
	"bus_music": &"Music",
}

const SFX_POOL_SIZE := 10
const MIN_REPEAT_MS := 140

var listener_position := Vector2(680.0, 620.0)
var music_volume: float = 0.65
var sfx_volume: float = 0.80
var radio_unitra: RadioUnitraSystem

var _streams: Dictionary = {}
var _amb_players: Array[AudioStreamPlayer] = []
var _amb_active_idx := 0
var _current_base_amb: StringName = &""

var _weather_players: Array[AudioStreamPlayer] = []
var _weather_active_idx := 0
var _current_weather_amb: StringName = &""

var _music_player: AudioStreamPlayer
var _music_playlist: Array[StringName] = [&"music_melancholia_jesieni", &"music_szare_bloki_1984", &"music_prl"]
var _music_idx := 0
var _current_phase: StringName = &""

var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_cursor := 0
var _last_play_ms: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _is_headless := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_is_headless = DisplayServer.get_name() == "headless"
	_ensure_buses()
	_create_players()
	_preload_all_streams()
	radio_unitra = RadioUnitraSystem.new()
	radio_unitra.name = "RadioUnitraSystem"
	add_child(radio_unitra)


func _ensure_buses() -> void:
	for bus_name in [&"Ambience", &"Vehicles", &"NPC", &"SFX", &"UI", &"Music"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")


func _create_players() -> void:
	for i in range(2):
		var ap := AudioStreamPlayer.new()
		ap.name = "BaseAmbient_%d" % i
		ap.bus = &"Ambience"
		ap.finished.connect(_on_loop_player_finished.bind(ap, "base", i))
		add_child(ap)
		_amb_players.append(ap)

		var wp := AudioStreamPlayer.new()
		wp.name = "WeatherAmbient_%d" % i
		wp.bus = &"Ambience"
		wp.finished.connect(_on_loop_player_finished.bind(wp, "weather", i))
		add_child(wp)
		_weather_players.append(wp)

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = &"Music"
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	for i in range(SFX_POOL_SIZE):
		var sp := AudioStreamPlayer.new()
		sp.name = "SfxPool_%d" % i
		sp.bus = &"SFX"
		add_child(sp)
		_sfx_pool.append(sp)


func _preload_all_streams() -> void:
	# Długie ambienty (45–60 s, bezszwowe)
	_preload(&"amb_estate_day", "res://assets/audio/ambient/amb_estate_day.wav")
	_preload(&"amb_estate_evening", "res://assets/audio/ambient/amb_estate_evening.wav")
	_preload(&"amb_cellar", "res://assets/audio/ambient/amb_cellar.wav")
	_preload(&"amb_weather_rain", "res://assets/audio/ambient/amb_weather_rain.wav")
	_preload(&"amb_weather_storm", "res://assets/audio/ambient/amb_weather_storm.wav")
	_preload(&"amb_weather_snow", "res://assets/audio/ambient/amb_weather_snow.wav")
	# Nowe melancholijne kompozycje PRL 1984 (60+ s) + oryginalny temat
	_preload(&"music_melancholia_jesieni", "res://assets/audio/music/music_melancholia_jesieni.wav")
	_preload(&"music_szare_bloki_1984", "res://assets/audio/music/music_szare_bloki_1984.wav")
	_preload(&"music_prl", "res://assets/audio/music/music_prl_nostalgia.wav")
	# Pojazdy 1984
	for v_id in [
		&"veh_maluch", &"veh_fiat125p", &"veh_polonez", &"veh_syrena",
		&"veh_zuk", &"veh_nysa", &"veh_star", &"veh_jelcz", &"veh_ikarus",
		&"veh_bus_stop", &"veh_horn", &"veh_siren_mo", &"veh_horse_cart",
	]:
		_preload(v_id, "res://assets/audio/vehicles/%s.wav" % String(v_id))
	# Dźwięki osiedla, klatki, piwnicy i NPC
	for e_id in [
		&"env_carpet", &"env_ball", &"env_dog_bark", &"env_pigeons",
		&"env_tools", &"env_radio", &"env_phone", &"env_water_drip", &"env_tv_mumble",
		&"npc_whistle", &"npc_newspaper", &"npc_chatter",
	]:
		_preload(e_id, "res://assets/audio/sfx/%s.wav" % String(e_id))
	# UI / kompatybilność wsteczna
	_preload(&"click", "res://assets/audio/sfx_click.wav")
	_preload(&"stamp", "res://assets/audio/sfx_stamp.wav")
	_preload(&"bus_stop", "res://assets/audio/vehicles/veh_bus_stop.wav")
	_preload(&"door_creak", "res://assets/audio/sfx_door_creak.wav")


func _preload(id: StringName, path: String) -> void:
	if ResourceLoader.exists(path):
		var s := load(path) as AudioStream
		if s != null:
			_streams[id] = s


func get_pool_size() -> int:
	return _sfx_pool.size()


func get_registered_bus_names() -> Array[StringName]:
	var out: Array[StringName] = []
	for i in range(AudioServer.bus_count):
		out.append(StringName(AudioServer.get_bus_name(i)))
	return out


func get_loaded_stream_count() -> int:
	return _streams.size()


func has_stream(id: StringName) -> bool:
	return _streams.has(id)


func set_listener_position(world_pos: Vector2) -> void:
	listener_position = world_pos
	if radio_unitra != null:
		var radio_aud := radio_unitra.update_listener_pos(world_pos, _current_phase in [&"morning", &"evening"])
		# Kiedy kamera jest blisko grającego Radia Unitra (np. u Babci), delikatnie ścisz główny podkład
		if not _is_headless and _music_player != null:
			_music_player.volume_db = lerpf(-13.5, -26.0, radio_aud)


func get_radio_status() -> Dictionary:
	if radio_unitra == null:
		return {"enabled": false, "audible": false, "source_name": "", "track_title": "", "artist": ""}
	return radio_unitra.get_status()


func radio_next_track() -> void:
	if radio_unitra != null:
		radio_unitra.next_track()


func radio_toggle_enabled() -> bool:
	if radio_unitra == null:
		return false
	return radio_unitra.toggle_enabled()


func apply_bus_settings(cfg: Dictionary) -> void:
	music_volume = float(cfg.get("bus_music", cfg.get("music_volume", 0.55)))
	sfx_volume = float(cfg.get("bus_sfx", cfg.get("sfx_volume", 0.80)))
	for key in BUS_NAMES:
		var bus_name: StringName = BUS_NAMES[key]
		var idx := AudioServer.get_bus_index(bus_name)
		if idx == -1:
			continue
		var lin := clampf(float(cfg.get(key, 0.80)), 0.0, 1.0)
		AudioServer.set_bus_mute(idx, lin <= 0.005)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(lin, 0.0001)))


func set_volumes(music_vol: float, sfx_vol: float) -> void:
	music_volume = clampf(music_vol, 0.0, 1.0)
	sfx_volume = clampf(sfx_vol, 0.0, 1.0)
	apply_bus_settings({
		"bus_master": 0.90,
		"bus_ambience": music_volume,
		"bus_vehicles": sfx_volume,
		"bus_npc": sfx_volume,
		"bus_sfx": sfx_volume,
		"bus_ui": sfx_volume,
		"bus_music": music_volume * 0.85,
	})


func set_environment_audio(weather: int, period: int, phase: StringName) -> void:
	_current_phase = phase
	var target_base: StringName = &"amb_estate_day"
	if phase in [&"morning", &"evening"]:
		target_base = &"amb_cellar"
	elif phase == &"water_leak":
		target_base = &"env_water_drip" if _streams.has(&"env_water_drip") else &"amb_cellar"
	elif period == TimeOfDaySystem.Period.EVENING:
		target_base = &"amb_estate_evening"

	var target_weather: StringName = &""
	if phase not in [&"morning", &"evening", &"water_leak"]:
		match weather:
			WeatherSystem.Weather.LIGHT_RAIN:
				target_weather = &"amb_weather_rain"
			WeatherSystem.Weather.HEAVY_RAIN:
				target_weather = &"amb_weather_storm"
			WeatherSystem.Weather.SNOW:
				target_weather = &"amb_weather_snow"

	_crossfade_layer(_amb_players, true, target_base, -8.0)
	_crossfade_layer(_weather_players, false, target_weather, -6.5)

	# Melancholijna muzyka tła PRL 1984 (rotacja między nowymi utworami!)
	if not _is_headless and not _music_player.playing:
		_play_next_melancholic_music()
	if radio_unitra != null:
		radio_unitra.update_listener_pos(listener_position, phase in [&"morning", &"evening"])


func _play_next_melancholic_music() -> void:
	for i in range(_music_playlist.size()):
		var mid: StringName = _music_playlist[(_music_idx + i) % _music_playlist.size()]
		if _streams.has(mid):
			_music_idx = (_music_idx + i + 1) % _music_playlist.size()
			_music_player.stream = _streams[mid]
			_music_player.volume_db = -13.5
			_music_player.play()
			return


func _on_music_finished() -> void:
	if not _is_headless:
		_play_next_melancholic_music()


func set_ambient_for_weather(is_rainy: bool) -> void:
	var w := WeatherSystem.Weather.LIGHT_RAIN if is_rainy else WeatherSystem.Weather.CLOUDY
	set_environment_audio(w, TimeOfDaySystem.Period.DAY, &"hub")


func _crossfade_layer(players: Array[AudioStreamPlayer], is_base: bool, target_id: StringName, target_db: float) -> void:
	var cur_id := _current_base_amb if is_base else _current_weather_amb
	if cur_id == target_id:
		return
	if is_base:
		_current_base_amb = target_id
	else:
		_current_weather_amb = target_id

	var old_idx := _amb_active_idx if is_base else _weather_active_idx
	var new_idx := 1 - old_idx
	if is_base:
		_amb_active_idx = new_idx
	else:
		_weather_active_idx = new_idx

	var old_p: AudioStreamPlayer = players[old_idx]
	var new_p: AudioStreamPlayer = players[new_idx]

	if _is_headless:
		old_p.stop()
		new_p.stop()
		return

	if old_p.playing:
		var tw_out := create_tween()
		tw_out.tween_property(old_p, "volume_db", -42.0, 1.3)
		tw_out.tween_callback(old_p.stop)

	if target_id != &"" and _streams.has(target_id):
		new_p.stream = _streams[target_id]
		new_p.volume_db = -36.0
		new_p.play()
		var tw_in := create_tween()
		tw_in.tween_property(new_p, "volume_db", target_db, 1.4)
	else:
		new_p.stop()


func stop_ambient() -> void:
	_current_base_amb = &""
	_current_weather_amb = &""
	for p in _amb_players:
		p.stop()
	for p in _weather_players:
		p.stop()
	if _music_player != null:
		_music_player.stop()


func play_world_sfx(id: StringName, world_pos: Vector2 = Vector2(-1, -1), bus_name: StringName = &"SFX", base_db: float = -4.0) -> bool:
	if not _streams.has(id):
		return false
	var now_ms := Time.get_ticks_msec()
	var prev_ms := int(_last_play_ms.get(id, -99999))
	if now_ms - prev_ms < MIN_REPEAT_MS:
		return false
	_last_play_ms[id] = now_ms

	var pos := listener_position if world_pos.x < 0.0 else world_pos
	var p := _acquire_pool_player()
	p.bus = bus_name
	p.stream = _streams[id]
	var dist_db := _distance_attenuation_db(pos)
	var jitter_db := _rng.randf_range(-1.4, 0.8)
	p.volume_db = base_db + dist_db + jitter_db
	p.pitch_scale = _rng.randf_range(0.94, 1.06)
	if not _is_headless:
		p.play()
	return true


func play_vehicle_pass(sound_id: StringName, world_pos: Vector2) -> void:
	var id := sound_id if _streams.has(sound_id) else &"veh_maluch"
	play_world_sfx(id, world_pos, &"Vehicles", -5.5)


func play_service_arrival(kind: String, world_pos: Vector2) -> void:
	if kind in ["nysa_mo", "fiat125p_karetka", "star_straz"]:
		play_world_sfx(&"veh_siren_mo", world_pos, &"Vehicles", -9.0)
	else:
		play_world_sfx(&"veh_star", world_pos, &"Vehicles", -5.0)


func play_sfx(id: StringName, bus_name: StringName = &"SFX") -> void:
	play_world_sfx(id, listener_position, bus_name, -3.5)


func play_click() -> void:
	play_sfx(&"click", &"UI")


func play_stamp() -> void:
	play_sfx(&"stamp", &"UI")


func play_error() -> void:
	play_sfx(&"click", &"UI")


func play_bus_stop() -> void:
	play_world_sfx(&"veh_bus_stop", Vector2(812, 868), &"Vehicles", -4.0)


func play_door_creak() -> void:
	play_sfx(&"door_creak", &"SFX")


func _acquire_pool_player() -> AudioStreamPlayer:
	for i in range(_sfx_pool.size()):
		var idx := (_pool_cursor + i) % _sfx_pool.size()
		if not _sfx_pool[idx].playing:
			_pool_cursor = (idx + 1) % _sfx_pool.size()
			return _sfx_pool[idx]
	var fallback := _sfx_pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _sfx_pool.size()
	return fallback


func _distance_attenuation_db(world_pos: Vector2) -> float:
	var d := world_pos.distance_to(listener_position)
	var ratio := clampf(d / 460.0, 0.0, 1.0)
	return -ratio * 14.0


func _on_loop_player_finished(player: AudioStreamPlayer, kind: String, idx: int) -> void:
	if _is_headless:
		return
	var is_active := (idx == _amb_active_idx and _current_base_amb != &"") if kind == "base" else (idx == _weather_active_idx and _current_weather_amb != &"")
	if is_active and player.stream != null:
		player.play()
