class_name RelationshipSystem
extends RefCounted
## System relacji v0.4: Zaufanie mieszkańców, wpływy Bloku 16, zaufanie członków Komitetu
## ORAZ indywidualna kartoteka 8 ważnych mieszkańców osiedla (historie, harmonogramy,
## sieci powiązań i realny wpływ relacji na koszty, dialogi i zakończenie kampanii).

const MIN_VAL := 0
const MAX_VAL := 100

const RESIDENTS_CATALOG := {
	&"halinka": {
		"id": &"halinka",
		"name": "Pani Halinka",
		"age": "54 lata",
		"location_id": &"block_flats",
		"home_label": "Blok mieszkalny nr 14, m. 12",
		"portrait": "res://assets/portraits/resident_halinka.png",
		"character": "Serdeczna, zaradna sąsiadka, ale bardzo pamiętliwa wobec kombinatorów.",
		"schedule": "Rano zakupy w Sklepie spożywczym, po południu Suszarnia i Podwórko.",
		"problem": "Martwi się o zaginiony rower Wigry 3 swojego syna oraz wilgoć w piwnicy.",
		"ties": "Przyjaźni się z Babcią z siatką; nie ufa Kuzynowi-kombinatorowi.",
		"effect_hint": "Relacja ≥ 65: broni Komitetu podczas Kontroli Administracji i Wielkiego Zebrania.",
		"base_affinity": 58,
	},
	&"mietek": {
		"id": &"mietek",
		"name": "Pan Mietek",
		"age": "58 lat",
		"location_id": &"repair_point",
		"home_label": "Warsztat naprawczy / Blok nr 14, m. 14",
		"portrait": "res://assets/portraits/resident_mietek.png",
		"character": "Złota rączka, fan głośnego radia Kasprzak i starych Fiatów.",
		"schedule": "Cały dzień w Warsztacie naprawczym, wieczorem w mieszkaniu przy radiu.",
		"problem": "Brakuje mu uszczelek i bezpieczników; spiera się z Zdzisławem o hałas.",
		"ties": "Dobry kolega Wujka z wąsem; szorstka rywalizacja ze Zdzisławem.",
		"effect_hint": "Relacja ≥ 65: daje zniżkę na części zamienne i dodatkowe wsparcie przy naprawach.",
		"base_affinity": 55,
	},
	&"zdzislaw": {
		"id": &"zdzislaw",
		"name": "Pan Zdzisław",
		"age": "49 lat",
		"location_id": &"garages",
		"home_label": "Garaże osiedlowe (boks nr 3)",
		"portrait": "res://assets/portraits/resident_zdzislaw.png",
		"character": "Sceptyczny, pedantyczny właściciel Malucha, ceni konkret i porządek.",
		"schedule": "Po południu naprawia auto w Garażach osiedlowych, rano zagląda do Kiosku.",
		"problem": "Irytuje go zastawianie wjazdu i głośne radio Mietka zza ściany.",
		"ties": "Ceni Sąsiada ze stołkiem; spiera się z Panem Mietkiem.",
		"effect_hint": "Relacja ≥ 65: udostępnia rzadkie części z boksu bez wzrostu Podejrzeń.",
		"base_affinity": 45,
	},
	&"jadwiga": {
		"id": &"jadwiga",
		"name": "Kierowniczka Pani Jadwiga",
		"age": "46 lat",
		"location_id": &"butcher_shop",
		"home_label": "Sklep mięsny i Sklep spożywczy",
		"portrait": "res://assets/portraits/manager.png",
		"character": "Stanowcza kierowniczka pawilonu, nie znosi awantur pod drzwiami.",
		"schedule": "Od świtu w Sklepie spożywczym i Mięsnym, wieczorem wraca do Bloku 20.",
		"problem": "Nieregularne dostawy przed zimą i naciski ze strony Bloku nr 16.",
		"ties": "Szanuje Babcię z siatką; pilnuje porządku w kolejce.",
		"effect_hint": "Relacja ≥ 65: lepsze warunki dostaw i wolniejszy wzrost Podejrzeń przy sklepie.",
		"base_affinity": 50,
	},
	&"kazimierz": {
		"id": &"kazimierz",
		"name": "Dozorca Pan Kazimierz",
		"age": "63 lata",
		"location_id": &"cellar_hq",
		"home_label": "Blok mieszkalny nr 14 (klatka i piwnica)",
		"portrait": "res://assets/portraits/resident_kazimierz.png",
		"character": "Stary wyga osiedlowy z kluczami do każdego zamka i kotłowni.",
		"schedule": "Rano zamiata chodniki i sprawdza kotłownię, w dzień obchodzi piwnice.",
		"problem": "Cieknące rury w piwnicy i nadchodząca kontrola ze spółdzielni.",
		"ties": "Współpracuje z Wujkiem; patrzy podejrzliwie na nielegalne druki.",
		"effect_hint": "Relacja ≥ 60: ostrzega przed inspektorem i poprawia ocenę Kontroli Administracji.",
		"base_affinity": 52,
	},
	&"stefan": {
		"id": &"stefan",
		"name": "Pan Stefan",
		"age": "71 lat",
		"location_id": &"kiosk",
		"home_label": "Kiosk Ruchu / Ławka na podwórku",
		"portrait": "res://assets/portraits/resident_stefan.png",
		"character": "Emerytowany kolejarz, żywa encyklopedia plotek całego osiedla.",
		"schedule": "Rano kolejka przy Kiosku Ruchu, w dzień ławka, po południu Bar mleczny.",
		"problem": "Martwi się chłodnymi kaloryferami przed zimą.",
		"ties": "Zna wszystkich w 4 blokach; lubi Dzieciaka z trzepaka.",
		"effect_hint": "Relacja ≥ 60: zdradza pewne tropy podczas śledztw i zmniejsza plotki.",
		"base_affinity": 58,
	},
	&"marek": {
		"id": &"marek",
		"name": "Listonosz Marek",
		"age": "34 lata",
		"location_id": &"post_office",
		"home_label": "Poczta osiedlowa",
		"portrait": "res://assets/portraits/resident_marek.png",
		"character": "Szybki, spostrzegawczy listonosz, zawsze pierwszy zna wieści ze spółdzielni.",
		"schedule": "Rano sortuje listy na Poczcie osiedlowej, potem obchodzi Bloki 14, 16, 18 i 20.",
		"problem": "Zepsuty domofon w Bloku 14 i rywalizacja komitetów utrudniają mu obchód.",
		"ties": "Dobrze żyje z Dzieciakiem i Sąsiadem ze stołkiem.",
		"effect_hint": "Relacja ≥ 60: przekazuje wyprzedzające informacje o ruchach Bloku nr 16.",
		"base_affinity": 54,
	},
	&"krawczyk": {
		"id": &"krawczyk",
		"name": "Inspektor Krawczyk",
		"age": "51 lat",
		"location_id": &"housing_admin",
		"home_label": "Administracja spółdzielni mieszkaniowej",
		"portrait": "res://assets/portraits/resident_krawczyk.png",
		"character": "Służbista z teczką i regulaminem, ale docenia rzeczywisty stan techniczny bloku.",
		"schedule": "Urzęduje w Administracji spółdzielni, w Dniu 6 przeprowadza wielką kontrolę.",
		"problem": "Musi złożyć raport o gotowości osiedla do zimy 1984.",
		"ties": "Słucha Dozorcy Kazimierza; nie toleruje bałaganu w piwnicach.",
		"effect_hint": "Wysoki Stan Techniczny Budynku i relacja ≥ 55 gwarantują wzorowy protokół kontroli!",
		"base_affinity": 40,
	},
	&"waldek_cinkciarz": {
		"id": &"waldek_cinkciarz",
		"name": "Waldek spod Pewexu (Cinkciarz)",
		"age": "39 lat",
		"location_id": &"pewex",
		"home_label": "Sklep Pewex / Targowisko osiedlowe",
		"portrait": "res://assets/portraits/resident_cinkciarz.png",
		"character": "Dyskretny elegant w ciemnym płaszczu ze skórzaną teczką. Zna kurs każdego bonu Pekao.",
		"schedule": "Rano i w dzień przed Pewexem, po południu przy stoiskach Targowiska osiedlowego.",
		"problem": "Unika patroli i szuka solidnych kontrahentów na barter przed zimą.",
		"ties": "Dobre układy z Kuzynem-kombinatorem; ostrożny wobec Inspektora i Dozorcy.",
		"effect_hint": "Relacja ≥ 60: korzystniejsza wymiana dolarów i bonów Pekao przy mniejszym wzroście Podejrzeń!",
		"base_affinity": 48,
	},
}

var resident_trust: int = 50
var rival_influence: int = 25
var member_trust: Dictionary = {}   # StringName -> int
var npc_affinity: Dictionary = {}   # StringName -> int (8 ważnych mieszkańców!)
var resident_notes: Array[String] = [] # Pamięć relacji z wydarzeń i misji


func reset(members: Array[MemberData]) -> void:
	resident_trust = 50
	rival_influence = 25
	member_trust.clear()
	for m in members:
		member_trust[m.id] = m.base_trust
	npc_affinity.clear()
	for rid in RESIDENTS_CATALOG:
		npc_affinity[rid] = int(RESIDENTS_CATALOG[rid]["base_affinity"])
	resident_notes.clear()


func change_resident_trust(delta: int) -> int:
	var before := resident_trust
	resident_trust = clampi(resident_trust + delta, MIN_VAL, MAX_VAL)
	return resident_trust - before


func change_rival_influence(delta: int) -> int:
	var before := rival_influence
	rival_influence = clampi(rival_influence + delta, MIN_VAL, MAX_VAL)
	return rival_influence - before


func get_member_trust(member_id: StringName) -> int:
	return int(member_trust.get(member_id, 50))


func change_member_trust(member_id: StringName, delta: int) -> int:
	var before := get_member_trust(member_id)
	var after := clampi(before + delta, MIN_VAL, MAX_VAL)
	member_trust[member_id] = after
	return after - before


func get_npc_affinity(rid: StringName) -> int:
	if npc_affinity.has(rid):
		return int(npc_affinity[rid])
	if RESIDENTS_CATALOG.has(rid):
		return int(RESIDENTS_CATALOG[rid]["base_affinity"])
	return 50


func change_npc_affinity(rid: StringName, delta: int, note: String = "") -> int:
	if not RESIDENTS_CATALOG.has(rid):
		return 0
	var before := get_npc_affinity(rid)
	var after := clampi(before + delta, MIN_VAL, MAX_VAL)
	npc_affinity[rid] = after
	if note != "":
		resident_notes.append("%s: %s (%+d)" % [RESIDENTS_CATALOG[rid]["name"], note, after - before])
		if resident_notes.size() > 16:
			resident_notes.pop_front()
	return after - before


func get_npc_profile(rid: StringName) -> Dictionary:
	return RESIDENTS_CATALOG.get(rid, {})


func get_residents_at_location(loc_id: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rid in RESIDENTS_CATALOG:
		var prof: Dictionary = RESIDENTS_CATALOG[rid]
		if prof["location_id"] == loc_id:
			out.append(prof)
	return out


func get_npc_relation_label(rid: StringName) -> String:
	var val := get_npc_affinity(rid)
	if val >= 75:
		return "Bliski sojusznik"
	if val >= 60:
		return "Życzliwy"
	if val >= 42:
		return "Neutralny"
	if val >= 25:
		return "Nieufny"
	return "Zrażony"


func get_trust_tier_name() -> String:
	if resident_trust >= 80:
		return "Wzór dzielnicy"
	if resident_trust >= 60:
		return "Zaufany Komitet"
	if resident_trust >= 40:
		return "Ostrożna sympatia"
	if resident_trust >= 20:
		return "Narzekania na klatce"
	return "Kryzys zaufania"


func get_rival_status_text() -> String:
	if rival_influence >= 70:
		return "Blok nr 16 przejmuje osiedle!"
	if rival_influence >= 45:
		return "Blok nr 16 depcze po piętach"
	return "Blok nr 16 trzyma dystans"


func to_dict() -> Dictionary:
	var mt := {}
	for k in member_trust:
		mt[String(k)] = int(member_trust[k])
	var na := {}
	for k in npc_affinity:
		na[String(k)] = int(npc_affinity[k])
	return {
		"resident_trust": resident_trust,
		"rival_influence": rival_influence,
		"member_trust": mt,
		"npc_affinity": na,
		"resident_notes": resident_notes.duplicate(),
	}


func from_dict(d: Dictionary) -> void:
	resident_trust = clampi(int(d.get("resident_trust", 50)), MIN_VAL, MAX_VAL)
	rival_influence = clampi(int(d.get("rival_influence", 25)), MIN_VAL, MAX_VAL)
	member_trust.clear()
	var mt: Dictionary = d.get("member_trust", {})
	for k in mt:
		member_trust[StringName(k)] = clampi(int(mt[k]), MIN_VAL, MAX_VAL)
	npc_affinity.clear()
	for rid in RESIDENTS_CATALOG:
		npc_affinity[rid] = int(RESIDENTS_CATALOG[rid]["base_affinity"])
	var na: Dictionary = d.get("npc_affinity", {})
	for k in na:
		npc_affinity[StringName(k)] = clampi(int(na[k]), MIN_VAL, MAX_VAL)
	resident_notes.clear()
	for rn in d.get("resident_notes", []):
		resident_notes.append(String(rn))
