class_name DayEvents
extends Node
## System 16 niepowtarzających się wydarzeń kolejkowych v0.8 (Kolejka 2.0 · Etap 5).
## Każde wydarzenie posiada: wizualną zapowiedź (baner + opis), realny wpływ na kolejkę,
## możliwość aktywnej reakcji gracza (reaction_label) oraz konkretne konsekwencje!
## System pamięta ostatnią dostawę (_last_run_ids), aby nie powtarzać identycznego zestawu.

signal event_started(title: String, description: String)
signal event_ended(title: String)
signal queue_twist_triggered(event_data: Dictionary)

const BREAK_TITLE := "Przerwa techniczna"
const DRIZZLE_TITLE := "Mżawka"

const EVENT_POOL := [
	{
		"id": &"smaller_delivery",
		"title": "Niezgodność dostawy z zamówieniem",
		"desc": "Kierowniczka: „Z centrali przywieźli o 3 porcje mniej! Nie pchać się!”",
		"kind": &"stock_delta",
		"amount": -3,
		"reaction_label": "Sprawdź list przewozowy (+2 szt., +3 Podejrz.)",
		"reaction_kind": &"recover_stock",
	},
	{
		"id": &"sudden_shortage",
		"title": "Nagły brak części towaru",
		"desc": "Jedna skrzynka okazała się pusta (-2 porcje)! Kolejka szumi ze złości.",
		"kind": &"stock_delta",
		"amount": -2,
		"reaction_label": "Wyproś rezerwę spod lady (+2 szt., +4 Podejrz.)",
		"reaction_kind": &"recover_stock",
	},
	{
		"id": &"wrong_product",
		"title": "Niewłaściwy produkt w skrzynce",
		"desc": "Zamiast części mięsa przywieźli herbatę gruzińską (+1 Termos gratis, -2 szt. towaru).",
		"kind": &"wrong_product",
		"reaction_label": "Wymień herbatę z kierowniczką (+2 szt., -1 Termos)",
		"reaction_kind": &"trade_thermos_for_stock",
	},
	{
		"id": &"goods_swap",
		"title": "Zmiana rodzaju sprzedawanego towaru",
		"desc": "Zamiast szynki zaczęto wydawać salceson — tempo kasy spada i rośnie nerwowość!",
		"kind": &"goods_swap",
		"duration": 10.0,
		"reaction_label": "Uspokój kolejkę (Babcia/żart: +12 Cierpl., koniec nerwów)",
		"reaction_kind": &"calm_queue",
	},
	{
		"id": &"no_ration_card",
		"title": "Klient bez kartki / dokumentu przy kasie",
		"desc": "Kłótnia przy ladzie! Kasa zatrzymuje się na 9 s, aż obywatel znajdzie kartki.",
		"kind": &"no_ration_card",
		"duration": 9.0,
		"reaction_label": "Pomóż mu w papierach (odblokuj kasę, +2 Podejrz.)",
		"reaction_kind": &"clear_break",
	},
	{
		"id": &"competing_queue",
		"title": "Konkurencyjna kolejka przy bocznym wejściu!",
		"desc": "Obok drzwi tworzy się druga kolejka — grozi wepchnięcie 2 osób przed naszych!",
		"kind": &"competing_queue",
		"reaction_label": "Zwołaj jeden szyk (+4 Podejrz. → usuń 1 intruza)",
		"reaction_kind": &"push_out_rival",
	},
	{
		"id": &"unexpected_delay",
		"title": "Nieoczekiwane opóźnienie dostawy",
		"desc": "Rozładunek blokuje korytarz — kasa zatrzymana na 10 s, a czas do zamknięcia leci.",
		"kind": &"unexpected_delay",
		"duration": 10.0,
		"reaction_label": "Pomóż wnieść skrzynki (koniec opóźnienia, -8 Cierpl.)",
		"reaction_kind": &"help_unload",
	},
	{
		"id": &"stood_since_morning",
		"title": "Kłótnia o miejsce: „Stałem od piątej rano!”",
		"desc": "Krzykliwy obywatel wciska się do przodu i wywołuje kłótnię w szyku!",
		"kind": &"cut_in_front",
		"reaction_label": "Odesłać na koniec (Babcia/Lista: usuń intruza)",
		"reaction_kind": &"push_out_rival",
	},
	{
		"id": &"technical_break",
		"title": "Przerwa techniczna",
		"desc": "Kierowniczka liczy kartki na zapleczu — kasa stoi przez 11 s!",
		"kind": &"break",
		"duration": 11.0,
		"reaction_label": "Poproś o otwarcie (+3 Podejrz. → koniec przerwy)",
		"reaction_kind": &"clear_break",
	},
	{
		"id": &"impatient_client",
		"title": "Niecierpliwy klient w szyku",
		"desc": "Ktoś głośno narzeka i zaraża kolejkę nerwowością (Cierpliwość spada szybciej przez 11 s).",
		"kind": &"nerves",
		"duration": 11.0,
		"reaction_label": "Zagadaj żartem (+10 Cierpl. i ucisza nerwy)",
		"reaction_kind": &"calm_queue",
	},
	{
		"id": &"rival_committee",
		"title": "Konkurencyjny Komitet z Bloku nr 16!",
		"desc": "Delegacja z szesnastki próbuje przejąć miejsce przed nami!",
		"kind": &"rival_push",
		"reaction_label": "Zablokuj delegację (+4 Podejrz. → usuń 1 z przodu)",
		"reaction_kind": &"push_out_rival",
	},
	{
		"id": &"substitute_arrived",
		"title": "Kolejny zmiennik w kolejce",
		"desc": "„Ja tylko na chwilę wyszedłem, tu żona stała!” — przybywa 1 dodatkowa osoba.",
		"kind": &"extra_citizen",
		"reaction_label": "Sprawdź listę społeczną (-1 Lista → cofnij zmiennika)",
		"reaction_kind": &"verify_list",
	},
	{
		"id": &"rumor_other_shop",
		"title": "Rozmowa i plotki: rzucili cukier w PSS Społem!",
		"desc": "Dwóch klientów biegnie do Społem — kolejka wyraźnie skraca się!",
		"kind": &"citizens_leave",
		"amount": 2,
		"reaction_label": "Podtrzymaj plotkę (+6 Cierpl. dla naszych)",
		"reaction_kind": &"calm_queue",
	},
	{
		"id": &"priority_argument",
		"title": "Rozmowa i śmiech mieszkańców w szyku",
		"desc": "„A co rzucili?” „Nie wiem, ale kolejka już jest!” — wszyscy się śmieją (+10 Cierpliwości).",
		"kind": &"humor_boost",
		"reaction_label": "Dorzuć dowcip (+8 Cierpl., -2 Podejrzeń)",
		"reaction_kind": &"share_joke",
	},
	{
		"id": &"milicja_passby",
		"title": "Przejazd Nysy MO obok sklepu",
		"desc": "Cwaniak chowa się za przystankiem (spokój 8 s), ale Podejrzenia +4.",
		"kind": &"milicja_pass",
		"reaction_label": "Stań przykładnie w rzędzie (-5 Podejrzeń)",
		"reaction_kind": &"stand_orderly",
	},
	{
		"id": &"drizzle",
		"title": "Jesienna mżawka przed sklepem",
		"desc": "Zaczyna kropić — bez ciepłej herbaty Cierpliwość spada szybciej przez 14 s.",
		"kind": &"drizzle",
		"duration": 14.0,
		"reaction_label": "Rozdaj parasole i ciepłe słowo (+10 Cierpl.)",
		"reaction_kind": &"calm_queue",
	},
	{
		"id": &"manager_backroom",
		"title": "Nietypowe zachowanie kierowniczki",
		"desc": "Kierowniczka mruga okiem: „Towar jest, ale nie wiadomo dla kogo...”",
		"kind": &"backroom_opportunity",
		"reaction_label": "Uśmiechnij się i zagadaj (+3 szt. towaru, +2 Podejrz.)",
		"reaction_kind": &"recover_stock",
	},
]

static var _last_run_ids: Array[StringName] = []

var break_left := 0.0
var drizzle_left := 0.0
var nerves_left := 0.0
var active_twist_banner := ""
var active_twist_timer := 0.0
var active_event_data: Dictionary = {}
var reaction_available := false
var triggered_history: Array[StringName] = []

var _level: LevelData
var _rng: RandomNumberGenerator
var _running := false
var _elapsed := 0.0
var _next_twist_at := 14.0
var _twist_interval := 22.0
var _break_at := -1.0
var _drizzle_at := -1.0
var _used_ids: Dictionary = {}


func setup(level: LevelData, rng: RandomNumberGenerator, difficulty_tier: int = 0) -> void:
	_level = level
	_rng = rng
	_elapsed = 0.0
	break_left = 0.0
	drizzle_left = 0.0
	nerves_left = 0.0
	active_twist_banner = ""
	active_twist_timer = 0.0
	active_event_data = {}
	reaction_available = false
	_used_ids.clear()
	triggered_history.clear()
	_break_at = -1.0
	_drizzle_at = -1.0
	if level.technical_break_duration > 0.0:
		_break_at = rng.randf_range(level.technical_break_window.x, level.technical_break_window.y)
	if level.drizzle_duration > 0.0:
		_drizzle_at = rng.randf_range(level.drizzle_window.x, level.drizzle_window.y)
	_twist_interval = 26.0 if difficulty_tier == 0 else (20.0 if difficulty_tier == 1 else 15.0)
	_next_twist_at = rng.randf_range(10.0, 16.0)


func start() -> void:
	_running = true


func stop() -> void:
	_running = false
	break_left = 0.0
	drizzle_left = 0.0
	nerves_left = 0.0
	active_twist_timer = 0.0
	reaction_available = false
	if not triggered_history.is_empty():
		_last_run_ids = triggered_history.duplicate()


func end_break_early() -> bool:
	if break_left > 0.0:
		break_left = 0.0
		event_ended.emit(BREAK_TITLE)
		return true
	return false


func clear_nerves_early() -> bool:
	if nerves_left > 0.0:
		nerves_left = 0.0
		return true
	return false


func consume_active_reaction() -> Dictionary:
	if not reaction_available or active_event_data.is_empty():
		return {}
	reaction_available = false
	return active_event_data


func pick_next_unique_twist() -> Dictionary:
	# Najpierw unikamy powtórek z bieżącej ORAZ poprzedniej dostawy (5.4 Zmienność rozgrywki)!
	var fresh_candidates: Array[Dictionary] = []
	var fallback_candidates: Array[Dictionary] = []
	for ev in EVENT_POOL:
		var eid: StringName = ev["id"]
		if not _used_ids.has(eid):
			fallback_candidates.append(ev)
			if not _last_run_ids.has(eid):
				fresh_candidates.append(ev)
	var pool := fresh_candidates if not fresh_candidates.is_empty() else fallback_candidates
	if pool.is_empty():
		_used_ids.clear()
		for ev in EVENT_POOL:
			pool.append(ev)
	var chosen: Dictionary = pool[_rng.randi() % pool.size()] if _rng != null else pool[0]
	_used_ids[chosen["id"]] = true
	triggered_history.append(chosen["id"])
	return chosen


func trigger_specific_twist(ev: Dictionary) -> void:
	var kind: StringName = ev.get("kind", &"")
	var title := String(ev.get("title", "Wydarzenie"))
	var desc := String(ev.get("desc", ""))
	if kind in [&"break", &"no_ration_card", &"unexpected_delay"]:
		break_left = maxf(break_left, float(ev.get("duration", 10.0)))
	elif kind == &"drizzle":
		drizzle_left = maxf(drizzle_left, float(ev.get("duration", 14.0)))
	elif kind in [&"nerves", &"goods_swap"]:
		nerves_left = maxf(nerves_left, float(ev.get("duration", 10.0)))
	active_event_data = ev.duplicate(true)
	reaction_available = String(ev.get("reaction_label", "")) != ""
	active_twist_banner = title
	active_twist_timer = 11.0
	event_started.emit(title, desc)
	queue_twist_triggered.emit(ev)


func _process(delta: float) -> void:
	if not _running or _level == null:
		return
	_elapsed += delta

	if _break_at >= 0.0 and _elapsed >= _break_at:
		_break_at = -1.0
		_used_ids[&"technical_break"] = true
		for ev in EVENT_POOL:
			if ev["id"] == &"technical_break":
				trigger_specific_twist(ev)
				break
	if _drizzle_at >= 0.0 and _elapsed >= _drizzle_at:
		_drizzle_at = -1.0
		_used_ids[&"drizzle"] = true
		for ev in EVENT_POOL:
			if ev["id"] == &"drizzle":
				trigger_specific_twist(ev)
				break

	if _elapsed >= _next_twist_at:
		_next_twist_at = _elapsed + _twist_interval
		var ev := pick_next_unique_twist()
		trigger_specific_twist(ev)

	if break_left > 0.0:
		break_left -= delta
		if break_left <= 0.0:
			break_left = 0.0
			event_ended.emit(BREAK_TITLE)
	if drizzle_left > 0.0:
		drizzle_left -= delta
		if drizzle_left <= 0.0:
			drizzle_left = 0.0
			event_ended.emit(DRIZZLE_TITLE)
	if nerves_left > 0.0:
		nerves_left = maxf(0.0, nerves_left - delta)
	if active_twist_timer > 0.0:
		active_twist_timer = maxf(0.0, active_twist_timer - delta)
		if active_twist_timer <= 0.0:
			active_twist_banner = ""
			reaction_available = false
			active_event_data = {}


func is_serving_paused() -> bool:
	return break_left > 0.0


func is_raining() -> bool:
	return drizzle_left > 0.0


func get_drain_multiplier() -> float:
	var multiplier := 1.0
	if _level == null:
		return multiplier
	if break_left > 0.0:
		multiplier *= _level.technical_break_drain_multiplier
	if drizzle_left > 0.0:
		multiplier *= _level.drizzle_drain_multiplier
	if nerves_left > 0.0:
		multiplier *= 1.25
	return multiplier


func get_status_text() -> String:
	var parts: PackedStringArray = []
	if break_left > 0.0:
		parts.append("%s %ds" % [BREAK_TITLE.to_upper(), ceili(break_left)])
	if drizzle_left > 0.0:
		parts.append("%s %ds" % [DRIZZLE_TITLE, ceili(drizzle_left)])
	if nerves_left > 0.0:
		parts.append("Nerwy %ds" % ceili(nerves_left))
	if active_twist_banner != "":
		parts.append(active_twist_banner)
	return "  ·  ".join(parts)
