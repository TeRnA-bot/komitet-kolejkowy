class_name RadioTuningMinigame
extends MinigameBase
## UZUPEŁNIENIE v0.9 – PRZEBUDOWA MINIGRY „RADIO UNITRA” (5-warstwowe analogowe audio + audycje 1984).
## • 5 niezależnych warstw audio mieszanych płynnie w czasie rzeczywistym bez trzasków i skoków:
##   1. RadioStatic  — długi bezszwowy analogowy szum radiowy (14 s, 22 kHz mono)
##   2. RadioCrackle — nieregularne trzaski i wyładowania atmosferyczne
##   3. RadioVoice   — oryginalna polska audycja z 1984 r. przez filtr starego głośnika Unitra
##   4. RadioSignal  — heterodynowe falowanie nośnej i delikatny gwizd przy kręceniu pokrętłem
##   5. RadioHum     — ciepły przydźwięk sieciowy 50 Hz / transformatora Unitra Diora
## • Nawet przy 100% strojenia zachowany jest delikatny szum analogowy i przydźwięk głośnika.
## • Przebieg: Faza 0 (Strojenie z żywym miksem 5 warstw) -> Zatwierdzenie -> Faza 1 (Odsłuch audycji
##   zgodnie z jakością strojenia: PERFECT / SUCCESS / PARTIAL / FAIL) -> Zapis wpisu w Kronice Komitetu!

enum Phase { TUNING, PLAYBACK }

const AUDIO_DIR := "res://assets/audio/radio/"
const LAYER_PATHS := {
	"static": AUDIO_DIR + "radio_static.wav",
	"crackle": AUDIO_DIR + "radio_crackle.wav",
	"signal": AUDIO_DIR + "radio_signal.wav",
	"hum": AUDIO_DIR + "radio_hum.wav",
}

const BROADCAST_CATALOG := [
	{
		"id": "bc_water_1984",
		"day_hint": 1,
		"station_name": "Rozgłośnia Miejska · Program II UKF",
		"title": "Komunikat wodociągowy dla Bloku nr 14",
		"freq": 91.60,
		"audio_path": AUDIO_DIR + "broadcast_01_water.wav",
		"text": "„Uwaga mieszkańcy dzielnicy. W związku z pracami przy magistrali wodociągowej w rejonie Bloku 14, jutro od godz. 8:00 możliwe są czasowe przerwy w dostawie wody.”",
		"partial_text": "„Uwaga... [trzask] ...magistrali wodociągowej w rejonie Bloku 14... [szum] ...przerwy w dostawie wody.”",
		"chronicle_full": "Komunikat Radia Unitra: zapowiedziano prace przy magistrali wodociągowej koło Bloku nr 14 — warto przygotować zapas wody i sprawdzić zawory w piwnicy.",
		"chronicle_partial": "…prace przy magistrali wodociągowej… przerwy w dostawie wody koło Bloku 14…",
		"hint_label": "Wskazówka: sprawdź zawory i rury w Piwnicy Bloku nr 14!",
		"location_id": "cellar_hq",
		"unlock_flag": "radio_water_warning",
		"humorous": false,
	},
	{
		"id": "bc_meat_1984",
		"day_hint": 2,
		"station_name": "Rozgłośnia Wojewódzka · Blok Handlowy",
		"title": "Zapowiedź porannej dostawy do PSS Społem",
		"freq": 94.80,
		"audio_path": AUDIO_DIR + "broadcast_02_meat.wav",
		"text": "„Komunikat handlowy. Sklep PSS Społem informuje, że jutro w godzinach porannych planowana jest dostawa wędlin oraz podstawowych artykułów spożywczych. Prosimy o porządek w kolejce.”",
		"partial_text": "„Komunikat... [szum] ...sklep PSS Społem... jutro rano dostawa... [trzask] ...w kolejce.”",
		"chronicle_full": "Komunikat Radia Unitra: potwierdzono poranną dostawę wędlin i artykułów spożywczych do PSS Społem! Ekipa Komitetu może zawczasu zająć miejsca.",
		"chronicle_partial": "…sklep PSS Społem… jutro rano dostawa wędlin…",
		"hint_label": "Wskazówka: jutro o świcie ruszaj pod Sklep PSS Społem!",
		"location_id": "grocery_shop",
		"unlock_flag": "radio_delivery_tip",
		"humorous": false,
	},
	{
		"id": "bc_elevator_1984",
		"day_hint": 3,
		"station_name": "Studio Spółdzielni Mieszkaniowej",
		"title": "Komunikat o przeglądzie wind i piwnic",
		"freq": 97.40,
		"audio_path": AUDIO_DIR + "broadcast_03_elevator.wav",
		"text": "„Wiadomości ze spółdzielni mieszkaniowej. Konserwator przypomina, że usterki wind osobowych i instalacji piwnicznych należy niezwłocznie zgłaszać przed nadchodzącą kontrolą.”",
		"partial_text": "„Wiadomości ze spółdzielni... [trzask] ...usterki wind i instalacji... [szum] ...przed kontrolą.”",
		"chronicle_full": "Komunikat Radia Unitra: spółdzielnia przypomina o obowiązkowym zgłoszeniu stanu wind i instalacji piwnicznych przed inspekcją techniczną.",
		"chronicle_partial": "…usterki wind i instalacji piwnicznych… przed kontrolą…",
		"hint_label": "Wskazówka: dopilnuj sprawności windy w Bloku nr 14!",
		"location_id": "block_flats",
		"unlock_flag": "radio_elevator_tip",
		"humorous": false,
	},
	{
		"id": "bc_weather_1984",
		"day_hint": 4,
		"station_name": "IMGW · Prognoza Jesienna 1984",
		"title": "Ostrzeżenie przed przymrozkami i mrozem",
		"freq": 100.20,
		"audio_path": AUDIO_DIR + "broadcast_04_weather.wav",
		"text": "„Prognoza pogody na październik 1984 r. Nadchodzi silne ochłodzenie i przymrozki. Prosimy o wcześniejsze zabezpieczenie kotłowni oraz zgromadzenie zapasu węgla.”",
		"partial_text": "„Prognoza na październik... [szum] ...silne ochłodzenie... [trzask] ...kotłownię oraz węgiel.”",
		"chronicle_full": "Prognoza z Radia Unitra: nadciągają październikowe przymrozki! Zapas opału i sprawne zawory w Kotłowni będą kluczowe dla Bloku nr 14.",
		"chronicle_partial": "…nadchodzi ochłodzenie i przymrozki… sprawdzić kotłownię…",
		"hint_label": "Wskazówka: sprawdź ciśnienie w Kotłowni i zapas węgla!",
		"location_id": "boiler_house",
		"unlock_flag": "radio_frost_warning",
		"humorous": false,
	},
	{
		"id": "bc_pewex_1984",
		"day_hint": 5,
		"station_name": "Kurier Miejski · Wiadomości Dnia",
		"title": "Ruch w Pewexie i części na Targowisku",
		"freq": 102.60,
		"audio_path": AUDIO_DIR + "broadcast_05_pewex.wav",
		"text": "„Informacje z miasta. W pawilonach Pewex zwiększono godziny otwarcia przed końcem miesiąca, a na osiedlowym targowisku pojawiły się nowe stoiska z częściami zamiennymi.”",
		"partial_text": "„W pawilonach Pewex... [trzask] ...koniec miesiąca... na targowisku części... [szum]”",
		"chronicle_full": "Wiadomości z Radia Unitra: Pewex wydłużył godziny otwarcia, a na osiedlowym Targowisku rzucono drobne części zamienne i akcesoria.",
		"chronicle_partial": "…Pewex dłużej otwarty… części zamienne na targowisku…",
		"hint_label": "Wskazówka: sprawdź oferty w Pewexie oraz na Targowisku!",
		"location_id": "pewex",
		"unlock_flag": "radio_pewex_tip",
		"humorous": false,
	},
	{
		"id": "bc_admin_1984",
		"day_hint": 6,
		"station_name": "Komunikaty Dzielnicowe · UKF",
		"title": "Zapowiedź komisji technicznej spółdzielni",
		"freq": 104.80,
		"audio_path": AUDIO_DIR + "broadcast_06_admin.wav",
		"text": "„Komunikat administracji osiedla. W bieżącym tygodniu komisja techniczna przeprowadzi zapowiedzianą kontrolę stanu piwnic, klatek schodowych oraz sprawności ogrzewania.”",
		"partial_text": "„Komisja techniczna... [trzask] ...kontrolę stanu piwnic i klatek... [szum] ...ogrzewania.”",
		"chronicle_full": "Komunikat Radia Unitra: komisja techniczna spółdzielni rusza na osiedle! Inspektor Krawczyk sprawdzi piwnice, klatki schodowe i ogrzewanie.",
		"chronicle_partial": "…komisja techniczna sprawdzi piwnice i ogrzewanie…",
		"hint_label": "Wskazówka: przygotuj protokół przed Administracją osiedla!",
		"location_id": "housing_admin",
		"unlock_flag": "radio_inspection_warning",
		"humorous": false,
	},
	{
		"id": "bc_bus_1984",
		"day_hint": 7,
		"station_name": "Informator Komunikacji Miejskiej",
		"title": "Opóźnienia autobusu linii 127",
		"freq": 96.10,
		"audio_path": AUDIO_DIR + "broadcast_07_bus.wav",
		"text": "„Komunikacja miejska podaje. Autobus linii 127 kursuje dziś z kilkuminutowym opóźnieniem z powodu robót drogowych przy zajezdni na ul. Przemysłowej.”",
		"partial_text": "„Autobus linii 127... [trzask] ...opóźnienie... roboty drogowe... [szum]”",
		"chronicle_full": "Komunikat z Radia Unitra: linia 127 ma dziś opóźnienie przez roboty na ul. Przemysłowej — mieszkańcy na przystanku narzekają, ale kierowca robi co może.",
		"chronicle_partial": "…linia 127 ma opóźnienie… roboty drogowe…",
		"hint_label": "Wskazówka: zaplanuj czas dojścia pod Przystanek autobusowy!",
		"location_id": "bus_stop",
		"unlock_flag": "radio_bus_delay",
		"humorous": true,
	},
	{
		"id": "bc_humor_bell_1984",
		"day_hint": 0,
		"station_name": "Kronika Osiedlowa · Ogłoszenia Drobne",
		"title": "Zgubiony dzwonek od roweru składanego",
		"freq": 99.30,
		"audio_path": AUDIO_DIR + "broadcast_08_humor.wav",
		"text": "„Z kroniki osiedlowej. W rejonie podwórka i garaży znaleziono urwany dzwonek od roweru składanego. Właściciela prosimy o kontakt z kioskiem Ruchu.”",
		"partial_text": "„...podwórka i garaży... [trzask] ...dzwonek od roweru... z kioskiem Ruchu... [szum]”",
		"chronicle_full": "Ogłoszenie w Radiu Unitra: ktoś znalazł między podwórkiem a garażami urwany dzwonek od składaka i zostawił wiadomość w Kiosku Ruchu!",
		"chronicle_partial": "…dzwonek od roweru koło garaży… kontakt w Kiosku Ruchu…",
		"hint_label": "Wskazówka: zajrzyj pod Kiosk Ruchu i Garaże osiedlowe!",
		"location_id": "kiosk",
		"unlock_flag": "radio_wigry_hint",
		"humorous": true,
	},
	{
		"id": "bc_humor_elevator_maint_1984",
		"day_hint": 0,
		"station_name": "Komunikaty Spółdzielcze · UKF",
		"title": "Prace konserwacyjne windy w Bloku nr 14",
		"freq": 106.20,
		"audio_path": AUDIO_DIR + "broadcast_03_elevator.wav",
		"text": "„Informujemy, że zakończenie prac konserwacyjnych windy w Bloku 14 zostało przesunięte z powodu trwających prac konserwacyjnych. Winda pozostaje wyłączona do czasu kontroli.”",
		"partial_text": "„...zakończenie prac konserwacyjnych windy... [trzask] ...przesunięte z powodu... prac konserwacyjnych.”",
		"chronicle_full": "Humorystyczny komunikat Radia Unitra: zakończenie prac konserwacyjnych windy zostało przesunięte z powodu trwających prac konserwacyjnych!",
		"chronicle_partial": "…prace konserwacyjne windy zostały przesunięte…",
		"hint_label": "Wskazówka: zajrzyj do maszynowni Bloku mieszkalnego nr 14!",
		"location_id": "block_flats",
		"unlock_flag": "radio_elevator_humor",
		"humorous": true,
	},
]

var phase: int = Phase.TUNING
var current_broadcast: Dictionary = {}
var current_freq: float = 89.20 # 87.5 .. 108.0 MHz
var target_freq: float = 91.60
var signal_quality: float = 0.0 # 0.0 .. 1.0
var locked_quality: float = 0.0
var lock_progress: float = 0.0  # bonus za stabilne przytrzymanie >80% (1.8 s)
var station_locked: bool = false
var time_left: float = 48.0
var _t: float = 0.0
var _prev_freq: float = 89.20
var _turning_speed: float = 0.0
var _playback_elapsed: float = 0.0
var _playback_duration: float = 5.5
var _pending_tier: int = OutcomeTier.FAIL
var _last_mix: Dictionary = {}

# 5 dedykowanych warstw audio Radia Unitra
var _p_static: AudioStreamPlayer
var _p_crackle: AudioStreamPlayer
var _p_voice: AudioStreamPlayer
var _p_signal: AudioStreamPlayer
var _p_hum: AudioStreamPlayer
var _audio_ready: bool = false
var _voice_stream: AudioStreamWAV = null

# Elementy UI
var _canvas: Control
var _tuning_controls: Control
var _slider: HSlider
var _confirm_btn: Button
var _playback_controls: Control
var _replay_btn: Button
var _save_close_btn: Button


func _ready() -> void:
	init_minigame(&"radio_unitra", "Nasłuch i strojenie Radia Unitra")
	time_left = 50.0 - float(difficulty) * 3.0
	_select_campaign_broadcast()
	_setup_audio_layers()
	_build_ui()
	_recompute_signal(0.016, true)
	build_tutorial_banner(self, "Kręć pokrętłem (suwak lub A/D), słuchając jak szum ustępuje głosowi spikera. Gdy sygnał i magiczne oko są najczystsze, zatwierdź strojenie i odsłuchaj audycję!", 6.5)


func _exit_tree() -> void:
	_stop_all_audio()
	super._exit_tree()


func _select_campaign_broadcast() -> void:
	var day_num := 1
	var wigry_open := false
	if GameState != null and GameState.campaign != null:
		day_num = GameState.campaign.day_number
		wigry_open = (day_num == 3 and not GameState.campaign.has_flag(&"wigry_found"))
	if wigry_open:
		select_broadcast_by_id("bc_humor_bell_1984")
		return
	for bc in BROADCAST_CATALOG:
		if int(bc["day_hint"]) == day_num:
			_apply_broadcast(bc)
			return
	_apply_broadcast(BROADCAST_CATALOG[(day_num - 1) % BROADCAST_CATALOG.size()])


func select_broadcast_by_id(bc_id: String) -> bool:
	for bc in BROADCAST_CATALOG:
		if String(bc["id"]) == bc_id:
			_apply_broadcast(bc)
			return true
	return false


func _apply_broadcast(bc: Dictionary) -> void:
	current_broadcast = bc.duplicate(true)
	target_freq = float(bc["freq"])
	# Startuj wyraźnie poza pasmem, żeby gracz słyszał zakłócenia na starcie!
	current_freq = 88.60 if target_freq > 95.0 else 104.20
	_prev_freq = current_freq
	lock_progress = 0.0
	station_locked = false
	_load_voice_stream()
	if _slider != null:
		_slider.set_value_no_signal(current_freq)


func _make_looping_wav(path: String, should_loop: bool) -> AudioStreamWAV:
	if not ResourceLoader.exists(path):
		return null
	var orig := load(path)
	if orig is AudioStreamWAV:
		var copy := (orig as AudioStreamWAV).duplicate() as AudioStreamWAV
		if should_loop:
			copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
			copy.loop_begin = 0
			# 16-bit mono -> 2 bajty na próbkę
			var bps := 2 if copy.format == AudioStreamWAV.FORMAT_16_BITS else 1
			var ch := 2 if copy.stereo else 1
			copy.loop_end = maxi(1, int(copy.data.size() / maxi(1, bps * ch)))
		else:
			copy.loop_mode = AudioStreamWAV.LOOP_DISABLED
		return copy
	return null


func _load_voice_stream() -> void:
	var vpath := String(current_broadcast.get("audio_path", ""))
	_voice_stream = _make_looping_wav(vpath, true)
	if _voice_stream != null:
		_playback_duration = maxf(2.5, _voice_stream.get_length())
	else:
		_playback_duration = 5.0
	if _p_voice != null and _voice_stream != null:
		_p_voice.stream = _voice_stream
		if phase == Phase.TUNING and not _p_voice.playing:
			_p_voice.play()


func _setup_audio_layers() -> void:
	var bus_name := &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	_p_static = _create_layer_player("RadioStatic", String(LAYER_PATHS["static"]), true, bus_name)
	_p_crackle = _create_layer_player("RadioCrackle", String(LAYER_PATHS["crackle"]), true, bus_name)
	_p_signal = _create_layer_player("RadioSignal", String(LAYER_PATHS["signal"]), true, bus_name)
	_p_hum = _create_layer_player("RadioHum", String(LAYER_PATHS["hum"]), true, bus_name)

	_p_voice = AudioStreamPlayer.new()
	_p_voice.name = "RadioVoice"
	_p_voice.bus = bus_name
	_p_voice.volume_db = -60.0
	add_child(_p_voice)
	_load_voice_stream()

	for p in [_p_static, _p_crackle, _p_signal, _p_hum, _p_voice]:
		if p != null and p.stream != null:
			p.play()
	_audio_ready = true


func _create_layer_player(node_name: String, path: String, loop: bool, bus_name: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = node_name
	p.bus = bus_name
	p.volume_db = -60.0
	var st := _make_looping_wav(path, loop)
	if st != null:
		p.stream = st
	add_child(p)
	return p


func _stop_all_audio() -> void:
	for p in [_p_static, _p_crackle, _p_voice, _p_signal, _p_hum]:
		if is_instance_valid(p) and p.playing:
			p.stop()


## Czysta, ciągła funkcja miksu 5 warstw audio wg jakości sygnału (0..1) i ruchu pokrętła (0..1).
## Gwarantuje płynne krzywe bez skoków ORAZ zachowuje subtelny charakter analogowy nawet przy 100%!
static func compute_audio_mix(quality: float, turning_speed: float = 0.0) -> Dictionary:
	var q := clampf(quality, 0.0, 1.0)
	var turn := clampf(turning_speed, 0.0, 1.0)

	# 1. RadioStatic: silny szum na złym paśmie (0.76), maleje płynnie, przy 100% nadal zostaje 0.06!
	var static_lin := lerpf(0.06, 0.76, pow(1.0 - q, 1.35))
	# 2. RadioCrackle: wyładowania i trzaski — wysokie przy zakłóceniach, lekkie przy średnim, 0.03 przy 100%
	var crackle_lin := clampf(lerpf(0.03, 0.60, pow(1.0 - q, 1.15)) + 0.14 * sin(q * PI) * (1.0 - q), 0.03, 0.72)
	# 3. RadioVoice: 0 w pełnym szumie (<0.16), przebija się fragmentarycznie w środku, 0.94 przy idealnym!
	var voice_lin := 0.0
	if q >= 0.16:
		voice_lin = 0.94 * pow(clampf((q - 0.16) / 0.84, 0.0, 1.0), 1.25)
	# 4. RadioSignal: falowanie fali nośnej / heterodyna przy zbliżaniu i kręceniu, cichnie dokładnie na szczycie!
	var side_band := sin(clampf((q - 0.10) / 0.84, 0.0, 1.0) * PI) if (q > 0.10 and q < 0.96) else 0.0
	var peak_notch := 1.0 - smoothstep(0.84, 0.98, q)
	var signal_lin := clampf(0.42 * side_band * peak_notch + turn * 0.14, 0.02, 0.56)
	# 5. RadioHum: stały, delikatny przydźwięk 50 Hz transformatora Unitra (0.10..0.14)
	var hum_lin := lerpf(0.10, 0.14, q)

	return {
		"quality": q,
		"static_lin": static_lin,
		"crackle_lin": crackle_lin,
		"voice_lin": voice_lin,
		"signal_lin": signal_lin,
		"hum_lin": hum_lin,
		"static_db": _safe_lin_to_db(static_lin),
		"crackle_db": _safe_lin_to_db(crackle_lin),
		"voice_db": _safe_lin_to_db(voice_lin),
		"signal_db": _safe_lin_to_db(signal_lin),
		"hum_db": _safe_lin_to_db(hum_lin),
	}


static func _safe_lin_to_db(lin: float) -> float:
	if lin <= 0.001:
		return -60.0
	return clampf(linear_to_db(lin), -60.0, 0.0)


func _build_ui() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_radio)
	add_child(_canvas)

	# Kontrolki fazy 0: STROJENIE
	_tuning_controls = Control.new()
	_tuning_controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tuning_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tuning_controls)

	_slider = HSlider.new()
	_slider.position = Vector2(56, 232)
	_slider.size = Vector2(528, 22)
	_slider.min_value = 87.5
	_slider.max_value = 108.0
	_slider.step = 0.05
	_slider.value = current_freq
	_slider.value_changed.connect(func(v: float) -> void:
		current_freq = v
		_recompute_signal(0.05, false)
	)
	_tuning_controls.add_child(_slider)

	var hbox := HBoxContainer.new()
	hbox.position = Vector2(56, 260)
	hbox.size = Vector2(528, 26)
	hbox.add_theme_constant_override("separation", 6)
	_tuning_controls.add_child(hbox)

	for pair in [["◄◄ -1.0 MHz", -1.0], ["◄ -0.15 MHz [A]", -0.15], ["+0.15 MHz [D] ►", 0.15], ["+1.0 MHz ►►", 1.0]]:
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 7)
		b.text = pair[0]
		var step_v: float = pair[1]
		b.pressed.connect(func() -> void: tune_by(step_v))
		hbox.add_child(b)

	_confirm_btn = Button.new()
	_confirm_btn.position = Vector2(150, 296)
	_confirm_btn.size = Vector2(340, 32)
	_confirm_btn.add_theme_font_size_override("font_size", 8)
	_confirm_btn.text = "ZATWIERDŹ STROJENIE I ODSŁUCHAJ AUDYCJĘ ►"
	_confirm_btn.pressed.connect(confirm_tuning_and_listen)
	_tuning_controls.add_child(_confirm_btn)

	# Kontrolki fazy 1: ODSŁUCH AUDYCJI
	_playback_controls = Control.new()
	_playback_controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	_playback_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_playback_controls.visible = false
	add_child(_playback_controls)

	_replay_btn = Button.new()
	_replay_btn.position = Vector2(86, 306)
	_replay_btn.size = Vector2(180, 30)
	_replay_btn.add_theme_font_size_override("font_size", 8)
	_replay_btn.text = "↻ Odsłuchaj ponownie"
	_replay_btn.pressed.connect(_replay_broadcast)
	_playback_controls.add_child(_replay_btn)

	_save_close_btn = Button.new()
	_save_close_btn.position = Vector2(282, 306)
	_save_close_btn.size = Vector2(272, 30)
	_save_close_btn.add_theme_font_size_override("font_size", 8)
	_save_close_btn.text = "ZAPISZ W KRONICE I ZAKOŃCZ →"
	_save_close_btn.pressed.connect(_conclude)
	_playback_controls.add_child(_save_close_btn)


func tune_by(delta_mhz: float) -> void:
	if finished or phase != Phase.TUNING:
		return
	current_freq = clampf(current_freq + delta_mhz, 87.5, 108.0)
	if _slider != null:
		_slider.set_value_no_signal(current_freq)
	_recompute_signal(0.05, false)


func set_frequency(freq: float) -> void:
	current_freq = clampf(freq, 87.5, 108.0)
	if _slider != null:
		_slider.set_value_no_signal(current_freq)
	_recompute_signal(0.05, true)


func _recompute_signal(delta: float, snap_audio: bool = false) -> void:
	# Subtelny dryf analogowej cewki (mniejszy z Wujkiem / Dzieciakiem!)
	var drift_amp := 0.14 if (has_member(&"uncle") or has_member(&"kid")) else 0.24
	var base_f := float(current_broadcast.get("freq", 94.8))
	target_freq = base_f + sin(_t * 0.95) * drift_amp

	var dist := absf(current_freq - target_freq)
	if phase == Phase.TUNING:
		signal_quality = clampf(1.0 - (dist / 2.25), 0.0, 1.0)
		var df := absf(current_freq - _prev_freq) / maxf(delta, 0.016)
		_turning_speed = lerpf(_turning_speed, clampf(df / 4.5, 0.0, 1.0), clampf(delta * 10.0, 0.0, 1.0))
		_prev_freq = current_freq
	else:
		signal_quality = locked_quality
		_turning_speed = 0.0

	_last_mix = compute_audio_mix(signal_quality, _turning_speed)
	_apply_audio_mix(_last_mix, delta, snap_audio)


func _apply_audio_mix(mix: Dictionary, delta: float, snap: bool) -> void:
	if not _audio_ready:
		return
	var rate := 1.0 if snap else clampf(delta * 8.5, 0.0, 1.0)
	if is_instance_valid(_p_static):
		_p_static.volume_db = lerpf(_p_static.volume_db, float(mix["static_db"]), rate)
	if is_instance_valid(_p_crackle):
		_p_crackle.volume_db = lerpf(_p_crackle.volume_db, float(mix["crackle_db"]), rate)
	if is_instance_valid(_p_voice):
		_p_voice.volume_db = lerpf(_p_voice.volume_db, float(mix["voice_db"]), rate)
	if is_instance_valid(_p_signal):
		_p_signal.volume_db = lerpf(_p_signal.volume_db, float(mix["signal_db"]), rate)
		# Delikatna zmiana wysokości tonu heterodyny przy kręceniu pokrętłem!
		_p_signal.pitch_scale = clampf(0.82 + absf(current_freq - target_freq) * 0.14, 0.78, 1.38)
	if is_instance_valid(_p_hum):
		_p_hum.volume_db = lerpf(_p_hum.volume_db, float(mix["hum_db"]), rate)


func _process(delta: float) -> void:
	if finished:
		return
	elapsed_time += delta
	_t += delta

	if phase == Phase.TUNING:
		time_left = maxf(0.0, time_left - delta)
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			tune_by(-2.8 * delta)
		elif Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			tune_by(2.8 * delta)

		_recompute_signal(delta, false)
		if signal_quality >= 0.80:
			lock_progress = minf(1.8, lock_progress + delta)
			if lock_progress >= 1.8 and not station_locked:
				station_locked = true
				if AudioManager != null:
					AudioManager.play_stamp()
		else:
			lock_progress = maxf(0.0, lock_progress - delta * 0.40)

		if time_left <= 0.0:
			confirm_tuning_and_listen()
	else:
		_playback_elapsed = minf(_playback_duration, _playback_elapsed + delta)
		_recompute_signal(delta, false)

	_canvas.queue_redraw()


## Przejście z Fazy 0 (Strojenie) do Fazy 1 (Odsłuch wiadomości radiowej z 1984 r.).
func confirm_tuning_and_listen() -> void:
	if finished or phase == Phase.PLAYBACK:
		return
	phase = Phase.PLAYBACK
	if is_instance_valid(_tutorial_box):
		_tutorial_box.visible = false
	locked_quality = maxf(signal_quality, 0.92 if station_locked else signal_quality)
	if locked_quality >= 0.86 or station_locked:
		_pending_tier = OutcomeTier.PERFECT
	elif locked_quality >= 0.68:
		_pending_tier = OutcomeTier.SUCCESS
	elif locked_quality >= 0.40:
		_pending_tier = OutcomeTier.PARTIAL
	else:
		_pending_tier = OutcomeTier.FAIL

	_tuning_controls.visible = false
	_playback_controls.visible = true
	_playback_elapsed = 0.0
	_recompute_signal(0.05, true)
	_replay_broadcast()
	_canvas.queue_redraw()


func _replay_broadcast() -> void:
	_playback_elapsed = 0.0
	if is_instance_valid(_p_voice):
		var single := _make_looping_wav(String(current_broadcast.get("audio_path", "")), false)
		if single != null:
			_p_voice.stream = single
			_playback_duration = maxf(2.5, single.get_length())
			_p_voice.play(0.0)


func get_current_mix() -> Dictionary:
	return _last_mix.duplicate(true)


func get_active_broadcast() -> Dictionary:
	return current_broadcast.duplicate(true)


func _conclude() -> void:
	if finished:
		return
	if phase == Phase.TUNING:
		confirm_tuning_and_listen()
	_stop_all_audio()

	var tier := _pending_tier
	var score := roundi(locked_quality * 100.0) + (15 if station_locked else 0)
	var bc_title := String(current_broadcast.get("title", "Audycja lokalna"))
	var flag_name := StringName(String(current_broadcast.get("unlock_flag", "radio_tuned")))
	var eff: Dictionary = {}
	var msg := ""
	match tier:
		OutcomeTier.PERFECT:
			eff = {"trust_delta": 7, "suspicion_delta": -4.0, "set_flag": flag_name}
			msg = "Krystaliczny odbiór (%d%%)! Pełna audycja „%s” zapisana w Kronice Komitetu (+7 Zaufania, -4 Podejrzeń)." % [roundi(locked_quality * 100.0), bc_title]
		OutcomeTier.SUCCESS:
			eff = {"trust_delta": 5, "suspicion_delta": -2.0, "set_flag": flag_name}
			msg = "Wyraźny odbiór (%d%%)! Komunikat „%s” zanotowano w Kronice Komitetu (+5 Zaufania)." % [roundi(locked_quality * 100.0), bc_title]
		OutcomeTier.PARTIAL:
			eff = {"trust_delta": 2}
			msg = "Odbiór w trzaskach (%d%%) — zapisano jedynie fragment komunikatu w Kronice (+2 Zaufania)." % roundi(locked_quality * 100.0)
		_:
			eff = {"trust_delta": -1}
			msg = "Sygnał zagłuszony szumem (%d%%) — nie udało się odczytać dzisiejszego komunikatu." % roundi(locked_quality * 100.0)

	# Bezpośredni wpis do Kroniki Komitetu z powiązaniem z lokacją na mapie!
	if GameState != null and GameState.chronicle != null:
		var m_ids: Array[String] = []
		for m in assigned_members:
			m_ids.append(String(m))
		GameState.chronicle.record_radio_broadcast(
			current_broadcast,
			tier,
			GameState.campaign.day_number,
			GameState.campaign.current_chapter,
			m_ids
		)

	complete_minigame(tier, score, msg, eff, {}, ["Nasłuch UKF Unitra Diora"])


func _draw_radio() -> void:
	_canvas.draw_rect(Rect2(0, 0, 640, 360), Color("1b1815"))
	# Drewniana fornirowana obudowa Unitra Diora 1984
	_canvas.draw_rect(Rect2(24, 34, 592, 192), Color("533622"))
	_canvas.draw_rect(Rect2(24, 34, 592, 192), Color("2b190f"), false, 2.0)
	_canvas.draw_rect(Rect2(32, 42, 576, 176), Color("191b1a"))
	_canvas.draw_rect(Rect2(32, 42, 576, 176), Palette.AMBER_LAMP, false, 1.5)

	# Głośnik maskownicowy po lewej stronie odbiornika
	var grill := Rect2(42, 52, 74, 156)
	_canvas.draw_rect(grill, Color("242019"))
	_canvas.draw_rect(grill, Color("6c583a"), false, 1.0)
	for gy in range(58, 204, 5):
		_canvas.draw_line(Vector2(46, gy), Vector2(112, gy), Color("3c3224"), 1.5)
	# Plakietka UNITRA na maskownicy (wysoki kontrast bez podwójnego cienia!)
	_canvas.draw_rect(Rect2(49, 176, 60, 16), Color("2b2016"))
	_canvas.draw_rect(Rect2(49, 176, 60, 16), Color("c49b42"), false, 1.2)
	PixelArt.draw_text_centered(_canvas, 79.0, 187.0, "UNITRA", 7, Color("f0d284"))

	if phase == Phase.TUNING:
		_draw_tuning_face()
	else:
		_draw_playback_face()


func _draw_tuning_face() -> void:
	PixelArt.draw_text(_canvas, 128.0, 58.0, "UNITRA DIORA · SKALA UKF (87.5 – 108.0 MHz)", 8, Palette.AMBER_LAMP)
	PixelArt.draw_text(_canvas, 456.0, 58.0, "Czas: %ds · %.2f MHz" % [ceili(time_left), current_freq], 7, Palette.CREAM)
	var st_name := String(current_broadcast.get("station_name", "Rozgłośnia lokalna"))
	PixelArt.draw_text(_canvas, 128.0, 72.0, "Nasłuch: %s" % st_name, 7, Color("d4c9aa"))

	# Podświetlana szyba skali analogowej
	var dial := Rect2(128, 80, 382, 52)
	_canvas.draw_rect(dial, Color("292314"))
	_canvas.draw_rect(dial, Color("c89d42"), false, 1.5)
	for f in range(88, 109, 2):
		var tx := dial.position.x + ((float(f) - 87.5) / 20.5) * dial.size.x
		_canvas.draw_line(Vector2(tx, dial.position.y + 6), Vector2(tx, dial.position.y + 30), Color("c89d42", 0.65), 1.0)
		PixelArt.draw_text_centered(_canvas, tx, dial.position.y + 44, str(f), 6, Color("e8ca74"))

	# Żywy oscyloskop fali nośnej i zakłóceń
	var noise_amp := (1.0 - signal_quality) * 11.0 + 1.2
	var wave := PackedVector2Array()
	for i in range(48):
		var wx := dial.position.x + 4.0 + float(i) * (dial.size.x - 8.0) / 47.0
		var harmonic := sin(_t * 14.0 + float(i) * 0.45) * (3.5 * signal_quality)
		var static_j := sin(_t * 47.0 + float(i) * 2.1) * noise_amp * 0.55 + cos(_t * 29.0 + float(i) * 3.7) * noise_amp * 0.45
		wave.append(Vector2(wx, dial.position.y + 20.0 + harmonic + static_j))
	var wave_col := Color("6fe67c") if signal_quality >= 0.78 else (Color("e8b24c") if signal_quality >= 0.42 else Color("d95a4a", 0.80))
	_canvas.draw_polyline(wave, wave_col, 1.6)

	# Czerwona igła strojenia
	var needle_x := dial.position.x + ((current_freq - 87.5) / 20.5) * dial.size.x
	_canvas.draw_line(Vector2(needle_x, dial.position.y + 2), Vector2(needle_x, dial.position.y + dial.size.y - 2), Palette.PRL_RED, 2.2)

	# Magiczne oko lampowe EM84 po prawej (dwie zielone wstęgi zbiegające się w centrum!)
	var eye_box := Rect2(522, 80, 74, 52)
	_canvas.draw_rect(eye_box, Color("0d140f"))
	_canvas.draw_rect(eye_box, Color("8a7448"), false, 1.2)
	var bar_w := 34.0 * clampf(signal_quality, 0.08, 1.0)
	var glow_col := Color(0.22, 0.94, 0.38, 0.35 + 0.65 * signal_quality)
	_canvas.draw_rect(Rect2(eye_box.position.x + 3.0, eye_box.position.y + 12.0, bar_w, 16.0), glow_col)
	_canvas.draw_rect(Rect2(eye_box.end.x - 3.0 - bar_w, eye_box.position.y + 12.0, bar_w, 16.0), glow_col)
	PixelArt.draw_text_centered(_canvas, eye_box.get_center().x, eye_box.end.y - 6.0, "OKO %d%%" % roundi(signal_quality * 100.0), 7, Color("b9f5c2") if signal_quality >= 0.75 else Color("d4c9aa"))

	# Mikser 5 warstw audio na żywo (VU-metry: SZUM / TRZASK / NOŚNA / GŁOS / LAMPY)
	var vu_y := 140.0
	var meters := [
		["SZUM", float(_last_mix.get("static_lin", 0.0)), Color("d6604d")],
		["TRZASK", float(_last_mix.get("crackle_lin", 0.0)), Color("e09644")],
		["NOŚNA", float(_last_mix.get("signal_lin", 0.0)), Color("e6c858")],
		["GŁOS", float(_last_mix.get("voice_lin", 0.0)), Color("64de74")],
		["LAMPY", float(_last_mix.get("hum_lin", 0.0)) * 3.0, Color("6ca8d4")],
	]
	for i in range(meters.size()):
		var mx := 128.0 + float(i) * 94.0
		PixelArt.draw_text(_canvas, mx, vu_y + 7.0, String(meters[i][0]), 6, Color("b9b19c"))
		var mr := Rect2(mx + 34.0, vu_y, 54.0, 9.0)
		_canvas.draw_rect(mr, Color("101314"))
		_canvas.draw_rect(Rect2(mr.position, Vector2(mr.size.x * clampf(float(meters[i][1]), 0.0, 1.0), mr.size.y)), meters[i][2])
		_canvas.draw_rect(mr, Color("565b5c"), false, 1.0)

	# Podgląd eteru na żywo (pokazuje szum albo przebijające się słowa spikera!)
	var preview_r := Rect2(128, 156, 468, 36)
	_canvas.draw_rect(preview_r, Color("141716"))
	_canvas.draw_rect(preview_r, Color("566e56") if signal_quality >= 0.75 else Color("544a3a"), false, 1.0)
	var live_txt := ""
	var live_col := Color("a89f8d")
	if signal_quality >= 0.80:
		live_txt = "SYGNAŁ CZYSTY (%.0f%%): %s" % [signal_quality * 100.0, String(current_broadcast.get("text", "")).left(74) + "…"]
		live_col = Color("8ef096")
	elif signal_quality >= 0.44:
		live_txt = "PRZEBICIA GŁOSU: %s" % String(current_broadcast.get("partial_text", "")).left(76)
		live_col = Color("e8ca74")
	elif signal_quality >= 0.22:
		live_txt = "[gwizd fali nośnej · słabe przebicia głosu] Kręć dalej pokrętłem..."
		live_col = Color("d8a35a")
	else:
		live_txt = "[SILNE ZAKŁÓCENIA I SZUM W ETERZE] Szukaj czystej częstotliwości..."
		live_col = Color("d47264")
	PixelArt.draw_text(_canvas, preview_r.position.x + 6.0, preview_r.position.y + 13.0, live_txt, 6, live_col)

	# Pasek stabilizacji stacji
	var lock_r := Rect2(128, 198, 468, 13)
	_canvas.draw_rect(lock_r, Color("101213"))
	var frac := 1.0 if station_locked else clampf(lock_progress / 1.8, 0.0, 1.0)
	_canvas.draw_rect(Rect2(lock_r.position, Vector2(lock_r.size.x * frac, lock_r.size.y)), Color("205929") if station_locked else Color("7d5b1f"))
	_canvas.draw_rect(lock_r, Color("6fe67c") if station_locked else Color("6c7072"), false, 1.0)
	var lock_lbl := "★ STACJA ZABLOKOWANA — KLIKNIJ ZATWIERDŹ I ODSŁUCHAJ AUDYCJĘ!" if station_locked else ("Stabilizacja sygnału: %d%% (trzymaj >80%% dla bonusu)" % roundi(frac * 100.0))
	PixelArt.draw_text_centered(_canvas, lock_r.get_center().x, lock_r.position.y + 9.5, lock_lbl, 6, Color("c4ffca") if station_locked else Color("f6f2e4"))


func _draw_playback_face() -> void:
	var quality_pct := roundi(locked_quality * 100.0)
	var status_txt := "KRYSTALICZNY ODBIÓR (%d%%)" % quality_pct
	var status_col := Color("6fe67c")
	var shown_text := String(current_broadcast.get("text", ""))
	if _pending_tier == OutcomeTier.SUCCESS:
		status_txt = "WYRAŹNY ODBIÓR (%d%%)" % quality_pct
		status_col = Color("9ee67e")
	elif _pending_tier == OutcomeTier.PARTIAL:
		status_txt = "ODBIÓR W TRZASKACH (%d%%)" % quality_pct
		status_col = Color("e8b954")
		shown_text = String(current_broadcast.get("partial_text", ""))
	elif _pending_tier == OutcomeTier.FAIL:
		status_txt = "TYLKO SZUM I ZAKŁÓCENIA (%d%%)" % quality_pct
		status_col = Color("e06658")
		shown_text = "„[szum]... [trzaski na skali UKF]... Nie udało się zrozumieć komunikatu rozgłośni.”"

	PixelArt.draw_text(_canvas, 128.0, 58.0, "ODSŁUCH KOMUNIKATU RADIOWEGO · 1984", 8, Palette.AMBER_LAMP)
	PixelArt.draw_text(_canvas, 420.0, 58.0, status_txt, 7, status_col)
	PixelArt.draw_text(_canvas, 128.0, 74.0, "%s (%.2f MHz)" % [
		String(current_broadcast.get("title", "")), current_freq
	], 8, Palette.CREAM)

	# Karta transkrypcji audycji
	var box := Rect2(128, 84, 468, 84)
	_canvas.draw_rect(box, Color("222422"))
	_canvas.draw_rect(box, status_col, false, 1.4)
	_draw_wrapped_text(shown_text, Rect2(box.position + Vector2(10, 14), box.size - Vector2(20, 18)), 7, Color("efe7d2"))

	# Pasek postępu odtwarzania głosu spikera + animowany wskaźnik fali dźwiękowej
	var prog := clampf(_playback_elapsed / maxf(0.5, _playback_duration), 0.0, 1.0)
	var bar := Rect2(128, 176, 468, 14)
	_canvas.draw_rect(bar, Color("101314"))
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * prog, bar.size.y)), status_col)
	_canvas.draw_rect(bar, Color("7c8285"), false, 1.0)
	PixelArt.draw_text_centered(_canvas, bar.get_center().x, bar.position.y + 10.0,
		"Odtwarzanie audycji: %.1fs / %.1fs (analogowy głośnik Unitra)" % [_playback_elapsed, _playback_duration], 6, Color("151716") if prog > 0.45 else Palette.CREAM)

	# Wskazówka kampanii (tylko przy PARTIAL / SUCCESS / PERFECT)
	var hint_r := Rect2(56, 238, 528, 54)
	_canvas.draw_rect(hint_r, Color("25221c"))
	_canvas.draw_rect(hint_r, Palette.AMBER_LAMP if _pending_tier <= OutcomeTier.SUCCESS else Color("786c58"), false, 1.2)
	if _pending_tier <= OutcomeTier.SUCCESS:
		PixelArt.draw_text(_canvas, hint_r.position.x + 12.0, hint_r.position.y + 16.0,
			"WPIS DO KRONIKI KOMITETU: " + String(current_broadcast.get("hint_label", "")), 8, Palette.AMBER_LAMP)
		_draw_wrapped_text(String(current_broadcast.get("chronicle_full", "")),
			Rect2(hint_r.position + Vector2(12, 30), Vector2(hint_r.size.x - 24, 24)), 6, Palette.CREAM)
	elif _pending_tier == OutcomeTier.PARTIAL:
		PixelArt.draw_text(_canvas, hint_r.position.x + 12.0, hint_r.position.y + 20.0,
			"ZAPISANO FRAGMENT W KRONICE: " + String(current_broadcast.get("chronicle_partial", "")), 7, Color("e8ca74"))
		PixelArt.draw_text(_canvas, hint_r.position.x + 12.0, hint_r.position.y + 38.0,
			"Jutro spróbuj dostroić odbiornik dokładniej (>80%), aby usłyszeć pełny komunikat.", 6, Color("b8b09e"))
	else:
		PixelArt.draw_text(_canvas, hint_r.position.x + 12.0, hint_r.position.y + 28.0,
			"W eterze panował sam szum — w Kronice zanotowano jedynie nieudaną próbę nasłuchu.", 7, Color("d88072"))


func _draw_wrapped_text(txt: String, rect: Rect2, fsize: int, col: Color) -> void:
	var words := txt.split(" ")
	var line := ""
	var y := rect.position.y
	var max_chars := int(rect.size.x / 5.4)
	for w in words:
		var cand := w if line == "" else (line + " " + w)
		if cand.length() > max_chars and line != "":
			PixelArt.draw_text(_canvas, rect.position.x, y, line, fsize, col)
			y += float(fsize) + 6.0
			line = w
			if y > rect.end.y:
				return
		else:
			line = cand
	if line != "":
		PixelArt.draw_text(_canvas, rect.position.x, y, line, fsize, col)
