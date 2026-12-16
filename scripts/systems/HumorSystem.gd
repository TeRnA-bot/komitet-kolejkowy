class_name HumorSystem
extends RefCounted
## System autentycznego humoru i satyry codzienności PRL 1984 (v0.7).
## • 10 kategorii (kolejka, zakupy, naprawy, konflikty, administracja, podworko,
##   komunikacja, pewex, kiosk, pogoda) + 46 unikalnych żartów z epoki (zero memów!).
## • Pamięć historii i cooldown (żaden żart nie powtarza się w kolejnych wystąpieniach).
## • Reaktywność na story_flags (np. mieszkańcy żartują z Wujka po nieudanej naprawie windy!).

const JOKES_BY_CATEGORY := {
	&"kolejka": [
		{"id": &"k1", "text": "„A co rzucili?” — „Nie wiem, ale kolejka już jest.”"},
		{"id": &"k2", "text": "„Pan tu nie stał!” — „Stałem, tylko po termos poszedłem!”"},
		{"id": &"k3", "text": "„Kierowniczka powiedziała, że towar jest. Ale nie wiadomo, czy do sprzedaży.”"},
		{"id": &"k4", "text": "„Kto ostatni?” — „Ten w szarym płaszczu. Czyli w sumie wszyscy.”"},
		{"id": &"k5", "text": "„Jak się stoi od szóstej rano, to i bez szynki człowiek zna całe osiedle.”"},
	],
	&"zakupy": [
		{"id": &"z1", "text": "„Towar jest. Ale nie wiadomo, czy będzie do sprzedaży.”"},
		{"id": &"z2", "text": "„Ocet na półkach stoi równiutko jak wojsko na defiladzie.”"},
		{"id": &"z3", "text": "„Pani kierowniczko, a masło będzie?” — „Będzie. Jak przywiozą.”"},
		{"id": &"z4", "text": "„W PSS Społem zrobili remanent: została musztarda i pół skrzynki cytryn.”"},
		{"id": &"z5", "text": "„Z tą siatką to pani wygląda, jakby naprawdę szynkę rzucili!”"},
	],
	&"naprawy": [
		{"id": &"n1", "text": "Wujek: „Technicznie rzecz biorąc, winda działa.” — Babcia: „To czemu stoi?” — „Bo działa na poziomie parteru.”"},
		{"id": &"n2", "text": "„Jak w bloku coś stuka, to dobrze — znaczy jeszcze nie odpadło.”"},
		{"id": &"n3", "text": "„Uszczelka z dętki od Wigry trzyma lepiej niż fabryczna!”"},
		{"id": &"n4", "text": "„Klucz trzynastka, młotek i kawałek drutu — pełne wyposażenie spółdzielni.”"},
		{"id": &"n5", "text": "„Pan Mietek mówi, że w Maluchu najważniejsze to nie gasić, jak już zapalił.”"},
		{"id": &"n6", "text": "„Wujek twierdzi, że na pace Żuka wszystko się zmieści. Kierowca postanowił tego nie komentować.”"},
	],
	&"konflikty": [
		{"id": &"c1", "text": "Sąsiadka: „Ja tu mieszkam od siedemdziesiątego drugiego!” — Sąsiad: „No właśnie widać. Od siedemdziesiątego drugiego nie działa winda!”"},
		{"id": &"c2", "text": "„W wielkiej płycie jak sąsiad kichnie na drugim, na czwartym mówią na zdrowie.”"},
		{"id": &"c3", "text": "„Z Bloku 16 znowu mówią, że mają lepszy trzepak. Akurat!”"},
		{"id": &"c4", "text": "„Kłótnia o suszarnię trwa od listopada, a klucz i tak ma dozorca.”"},
		{"id": &"c5", "text": "ZEBRANIE: „Wszystkie głosy za. Jeden przeciw. Jeden nie wie, po co przyszedł.”"},
	],
	&"administracja": [
		{"id": &"a1", "text": "PLAKAT: „ZEBRANIE MIESZKAŃCÓW W SPRAWIE USTALENIA TERMINU NASTĘPNEGO ZEBRANIA.”"},
		{"id": &"a2", "text": "OGŁOSZENIE: „Uprzejmie prosi się mieszkańców o niezgłaszanie awarii windy w windzie.”"},
		{"id": &"a3", "text": "„Wniosek rozpatrzono pozytywnie z realizacją w przyszłej pięciolatce.”"},
		{"id": &"a4", "text": "„Bez dwóch pieczątek nawet miotła w piwnicy nie ma mocy urzędowej.”"},
		{"id": &"a5", "text": "„Inspektor Krawczyk sprawdził protokół z kontroli poprzedniej kontroli.”"},
		{"id": &"a6", "text": "RADIO: „Informujemy, że zakończenie prac konserwacyjnych windy zostało przesunięte z powodu trwających prac konserwacyjnych.”"},
	],
	&"podworko": [
		{"id": &"p1", "text": "„Dywan wytrzepany z taką siłą, że gołębie przeniosły się na Blok 16.”"},
		{"id": &"p2", "text": "„Kto wygrał w kapsle pod trzepakiem, ten pilnuje kolejki po mleko!”"},
		{"id": &"p3", "text": "„Na naszej ławce wiadomości rozchodzą się szybciej niż w Dzienniku.”"},
		{"id": &"p4", "text": "„Kot na masce Malucha ma dziś cieplej niż połowa klatki.”"},
	],
	&"komunikacja": [
		{"id": &"m1", "text": "„Linia 127 jeździ zgodnie z rozkładem — tylko rozkład wisi z zeszłego roku.”"},
		{"id": &"m2", "text": "„Jak się w Ikarusie drzwi zamkną za pierwszym razem, to znak, że zima będzie łagodna.”"},
		{"id": &"m3", "text": "„Furmanka na obrzeżu wyprzedziła dziś Jelcza na światłach!”"},
		{"id": &"m4", "text": "„Proszę się posunąć do środka, jeszcze dwa termosy i siatka wejdą!”"},
	],
	&"pewex": [
		{"id": &"x1", "text": "„W Pewexie pachnie kawą nawet przez zamknięte drzwi — chodź, powąchamy za darmo!”"},
		{"id": &"x2", "text": "„Waldek spod Pewexu zna kurs dolara dokładniej niż własny numer mieszkania.”"},
		{"id": &"x3", "text": "„Puszka kawy z Pewexu załatwia u administracji więcej niż trzy podania.”"},
		{"id": &"x4", "text": "„Kupił w Pewexie kasetę i pół bloku przyszło posłuchać, jak się kręci.”"},
	],
	&"kiosk": [
		{"id": &"r1", "text": "Mieszkaniec: „Jest dzisiejsza gazeta?” — Kioskarka: „Jest. Wczorajsza.”"},
		{"id": &"r2", "text": "„W Kiosku Ruchu zostały bilety, żyletki i numer sprzed tygodnia.”"},
		{"id": &"r3", "text": "„Pan Stefan czyta Express pod kioskiem i zawsze wie pierwszy, co przywiozą.”"},
		{"id": &"r4", "text": "„Zapałki są, tylko trzeba drapać o pudło dwa razy mocniej.”"},
	],
	&"pogoda": [
		{"id": &"w1", "text": "„Mżawka, błoto i szare niebo — czyli idealna pogoda na trzy godziny przed mięsnym.”"},
		{"id": &"w2", "text": "„Zima idzie! Dozorca już od miesiąca szuka łopaty, którą sam schował w kwietniu.”"},
		{"id": &"w3", "text": "„We mgle Blok 14 i Blok 16 wyglądają identycznie — sąsiad wszedł nie do swojej klatki.”"},
		{"id": &"w4", "text": "„Jak na dworze zimno, to przynajmniej masło w siatce się nie roztopi.”"},
	],
}

## Reaktywne żarty powiązane z wcześniejszymi wydarzeniami kampanii (story_flags)!
const REACTIVE_JOKES := {
	&"elevator_failed": "„Słyszała pani? Wujek znowu naprawił windę — stoi jeszcze pewniej niż wcześniej!”",
	&"elevator_limited": "„Nasza winda jeździ na parter i drugie piętro — trzecie ma darmową gimnastykę!”",
	&"leak_worsened": "„W piwnicy Bloku 14 otworzyli kryty basen spółdzielczy — wstęp tylko w kaloszach!”",
	&"pipe_provisional": "„Opaska na rurze trzyma się na słowo honoru Wujka i pół metra pakuł.”",
	&"wigry_found": "„Dzieciak z trzepaka odnalazł Wigry szybciej niż administracja znajduje podania!”",
	&"heating_cold": "„Kaloryfery w Bloku 14 są tak chłodne, że można na nich trzymać szynkę z dostawy.”",
	&"meeting_success": "„Na wczorajszym zebraniu nikt nie krzyknął — zapiszą to w kronice osiedla!”",
}

const POSTER_SLOGANS := [
	"ZEBRANIE MIESZKAŃCÓW W SPRAWIE USTALENIA TERMINU NASTĘPNEGO ZEBRANIA.",
	"UPRZEJMIE PROSI SIĘ MIESZKAŃCÓW O NIEZGŁASZANIE AWARII WINDY W WINDZIE.",
	"TOWAR JEST. ALE NIE WIADOMO, CZY BĘDZIE DO SPRZEDAŻY.",
	"KOMITET BLOKU 14 PRZYPOMINA: STOŁEK BEZ WŁAŚCICIELA PRZECHODZI NA WŁASNOŚĆ KOLEJKI.",
]

## 11.3 / 15 – Kontekstowe sytuacje humorystyczne PRL 1984 z lokacją, rolami, warunkiem i cooldownem!
const CONTEXTUAL_EVENTS := [
	{"id": &"ctx_elevator_72", "location": &"block_flats", "roles": [&"retiree", &"halinka"], "condition": &"", "cooldown_sec": 45.0,
	 "text": "„Ja tu mieszkam od siedemdziesiątego drugiego!” — „No właśnie widać. Od siedemdziesiątego drugiego nie działa winda!”"},
	{"id": &"ctx_queue_what", "location": &"grocery_shop", "roles": [&"shopkeeper", &"elder_kiosk", &"worker"], "condition": &"", "cooldown_sec": 40.0,
	 "text": "„A co rzucili?” — „Nie wiem, ale kolejka już jest.”"},
	{"id": &"ctx_poster_meeting", "location": &"cellar_hq", "roles": [&"janitor", &"inspector"], "condition": &"", "cooldown_sec": 50.0,
	 "text": "PLAKAT NA KLATCE: „ZEBRANIE MIESZKAŃCÓW W SPRAWIE USTALENIA TERMINU NASTĘPNEGO ZEBRANIA.”"},
	{"id": &"ctx_shop_stock", "location": &"grocery_shop", "roles": [&"shopkeeper"], "condition": &"", "cooldown_sec": 45.0,
	 "text": "„Towar jest. Ale nie wiadomo, czy będzie do sprzedaży.”"},
	{"id": &"ctx_radio_elevator", "location": &"kiosk", "roles": [&"elder_kiosk", &"retiree"], "condition": &"", "cooldown_sec": 55.0,
	 "text": "RADIO: „Zakończenie prac konserwacyjnych windy zostało przesunięte z powodu trwających prac konserwacyjnych.”"},
	{"id": &"ctx_zuk_uncle", "location": &"garages", "roles": [&"mechanic", &"zdzislaw"], "condition": &"", "cooldown_sec": 50.0,
	 "text": "„Wujek twierdzi, że wszystko się zmieści na pace Żuka. Kierowca postanowił tego nie komentować.”"},
	{"id": &"ctx_meeting_vote", "location": &"cellar_hq", "roles": [&"halinka", &"retiree"], "condition": &"meeting_success", "cooldown_sec": 60.0,
	 "text": "„Wszystkie głosy za. Jeden przeciw. Jeden nie wie, po co przyszedł.”"},
]

var _recent_ids: Array[StringName] = []
var _cooldown_until: Dictionary = {} # StringName -> float
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


func reset() -> void:
	_recent_ids.clear()
	_cooldown_until.clear()


func pick_structured_joke(location_id: StringName, role: StringName, story_flags: Dictionary = {}, now_sec: float = 0.0) -> Dictionary:
	var cands: Array[Dictionary] = []
	for item in CONTEXTUAL_EVENTS:
		var jid: StringName = item["id"]
		if _recent_ids.has(jid):
			continue
		if float(_cooldown_until.get(jid, -1.0)) > now_sec:
			continue
		var cond: StringName = item["condition"]
		if cond != &"" and not bool(story_flags.get(cond, false)):
			continue
		var loc_match: bool = (location_id == &"" or StringName(item["location"]) == location_id)
		var role_arr: Array = item["roles"]
		var role_match: bool = (role == &"" or role_arr.has(role))
		if loc_match or role_match:
			cands.append(item)
	if cands.is_empty():
		return {}
	var chosen: Dictionary = cands[_rng.randi() % cands.size()]
	var cid: StringName = chosen["id"]
	_remember(cid)
	_cooldown_until[cid] = now_sec + float(chosen["cooldown_sec"])
	return chosen.duplicate(true)


func get_total_joke_count() -> int:
	var c := 0
	for k in JOKES_BY_CATEGORY:
		c += (JOKES_BY_CATEGORY[k] as Array).size()
	return c


func pick_joke(category: StringName, story_flags: Dictionary = {}) -> String:
	# 25% szans na żart reaktywny powiązany z konkretnym wcześniejszym wydarzeniem kampanii!
	if not story_flags.is_empty() and _rng.randf() < 0.25:
		var reactive_pool: Array[StringName] = []
		for fkey in REACTIVE_JOKES:
			if bool(story_flags.get(fkey, false)) and not _recent_ids.has(fkey):
				reactive_pool.append(fkey)
		if not reactive_pool.is_empty():
			var chosen_f: StringName = reactive_pool[_rng.randi() % reactive_pool.size()]
			_remember(chosen_f)
			return String(REACTIVE_JOKES[chosen_f])

	var cat := category if JOKES_BY_CATEGORY.has(category) else &"kolejka"
	var arr: Array = JOKES_BY_CATEGORY[cat]
	var fresh: Array[Dictionary] = []
	for item in arr:
		if not _recent_ids.has(item["id"]):
			fresh.append(item)
	if fresh.is_empty():
		fresh = []
		for item in arr:
			fresh.append(item)
	var pick: Dictionary = fresh[_rng.randi() % fresh.size()]
	_remember(pick["id"])
	return String(pick["text"])


func get_poster_for_day(day_number: int) -> String:
	return POSTER_SLOGANS[(maxi(1, day_number) - 1) % POSTER_SLOGANS.size()]


func _remember(jid: StringName) -> void:
	_recent_ids.append(jid)
	if _recent_ids.size() > 14:
		_recent_ids.pop_front()
