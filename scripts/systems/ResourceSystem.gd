class_name ResourceSystem
extends RefCounted
## Zarządzanie zasobami Komitetu v0.6: barter PRL + gospodarka dewizowa (Pewex i Cinkciarze).
## Trzyma towary podstawowe, części, materiały ORAZ dolary ($), bony towarowe Pekao i towary z Pewexu.

const NAMES := {
	"meat": "Szynka",
	"flour": "Mąka i kawa",
	"parts": "Części",
	"materials": "Materiały",
	"dollars": "Dolary ($)",
	"pekao_bons": "Bony Pekao",
	"pewex_goods": "Towary z Pewexu",
	"thermoses": "Termosy",
	"queue_lists": "Listy",
	"stools": "Stołki",
}

const PEWEX_CATALOG := [
	{
		"id": &"pewex_coffee_sweets",
		"title": "Kawa ziarnista i czekolada z Pewexu",
		"cost": {"pekao_bons": 2},
		"receive": {"pewex_goods": 1, "flour": 2},
		"trust": 6,
		"rival": -2,
		"suspicion": 1.0,
		"desc": "Pachnąca kawa i słodycze w kolorowym opakowaniu otwierają każde drzwi w dzielnicy.",
	},
	{
		"id": &"pewex_cassettes_cosmetics",
		"title": "Kasety magnetofonowe i kosmetyki importowane",
		"cost": {"pekao_bons": 3},
		"receive": {"pewex_goods": 1},
		"trust": 9,
		"rival": -5,
		"suspicion": 2.0,
		"desc": "Podarunek z Pewexu robi furorę na klatce Bloku nr 14 i osłabia wpływy Bloku nr 16.",
	},
	{
		"id": &"pewex_jeans_rtv",
		"title": "Dżinsy i podzespoły RTV (płatność w dolarach)",
		"cost": {"dollars": 4},
		"receive": {"pewex_goods": 2, "parts": 2},
		"trust": 12,
		"rival": -6,
		"suspicion": 4.0,
		"desc": "Importowane dżinsy i elementy elektroniczne — Wujek z wąsem od razu robi z nich użytek!",
	},
]

const CINKCIARZ_EXCHANGE := [
	{
		"id": &"cink_meat_to_bons",
		"title": "Wymień 1× Szynkę na 3 Bony towarowe Pekao",
		"cost": {"meat": 1},
		"receive": {"pekao_bons": 3},
		"suspicion": 4.0,
	},
	{
		"id": &"cink_parts_to_dollars",
		"title": "Wymień 2× Części zamienne na 4 Dolary ($)",
		"cost": {"parts": 2},
		"receive": {"dollars": 4},
		"suspicion": 5.0,
	},
	{
		"id": &"cink_dollars_to_bons",
		"title": "Zamień 2 Dolary ($) na 3 Bony towarowe Pekao",
		"cost": {"dollars": 2},
		"receive": {"pekao_bons": 3},
		"suspicion": 2.0,
	},
	{
		"id": &"cink_pewex_to_materials",
		"title": "Oddaj 1× Towar z Pewexu za 3× Materiały budowlane i 2× Części",
		"cost": {"pewex_goods": 1},
		"receive": {"materials": 3, "parts": 2},
		"suspicion": 3.0,
	},
]

var goods_meat: int = 2
var goods_flour: int = 2
var parts: int = 3
var materials: int = 3
var dollars: int = 5
var pekao_bons: int = 4
var pewex_goods: int = 0


func reset() -> void:
	goods_meat = 2
	goods_flour = 2
	parts = 3
	materials = 3
	dollars = 5
	pekao_bons = 4
	pewex_goods = 0


func get_amount(key: String) -> int:
	match key:
		"meat":
			return goods_meat
		"flour":
			return goods_flour
		"parts":
			return parts
		"materials":
			return materials
		"dollars":
			return dollars
		"pekao_bons":
			return pekao_bons
		"pewex_goods":
			return pewex_goods
	return 0


func add(key: String, delta: int) -> void:
	match key:
		"meat":
			goods_meat = maxi(0, goods_meat + delta)
		"flour":
			goods_flour = maxi(0, goods_flour + delta)
		"parts":
			parts = maxi(0, parts + delta)
		"materials":
			materials = maxi(0, materials + delta)
		"dollars":
			dollars = maxi(0, dollars + delta)
		"pekao_bons":
			pekao_bons = maxi(0, pekao_bons + delta)
		"pewex_goods":
			pewex_goods = maxi(0, pewex_goods + delta)


func has_enough(costs: Dictionary) -> bool:
	for k in costs:
		if get_amount(k) < int(costs[k]):
			return false
	return true


func spend(costs: Dictionary) -> bool:
	if not has_enough(costs):
		return false
	for k in costs:
		add(k, -int(costs[k]))
	return true


func label_of(key: String) -> String:
	return NAMES.get(key, key)


func get_barter_offers(cousin_bonus: bool) -> Array[Dictionary]:
	return [
		{
			"id": &"meat_for_parts",
			"title": "Wymień szynkę na części u mechanika w garażach",
			"give": {"meat": 2},
			"receive": {"parts": 3 if cousin_bonus else 2},
			"suspicion": 3.0,
		},
		{
			"id": &"flour_for_materials",
			"title": "Wymień mąkę na materiały budowlane z magazynu",
			"give": {"flour": 2},
			"receive": {"materials": 3 if cousin_bonus else 2},
			"suspicion": 2.0,
		},
		{
			"id": &"parts_for_meat",
			"title": "Wymień części zamienne na szynkę spod lady",
			"give": {"parts": 2},
			"receive": {"meat": 2 if cousin_bonus else 1},
			"suspicion": 4.0,
		},
		{
			"id": &"materials_for_flour",
			"title": "Wymień materiały na mąkę i kawę u znajomej",
			"give": {"materials": 2},
			"receive": {"flour": 3 if cousin_bonus else 2},
			"suspicion": 2.0,
		},
		{
			"id": &"pewex_for_bons_bonus",
			"title": "Wymień 1× Towar z Pewexu na 2× Części i 2× Materiały",
			"give": {"pewex_goods": 1},
			"receive": {"parts": 3 if cousin_bonus else 2, "materials": 2},
			"suspicion": 2.0,
		},
	]


func to_dict() -> Dictionary:
	return {
		"goods_meat": goods_meat,
		"goods_flour": goods_flour,
		"parts": parts,
		"materials": materials,
		"dollars": dollars,
		"pekao_bons": pekao_bons,
		"pewex_goods": pewex_goods,
	}


func from_dict(d: Dictionary) -> void:
	goods_meat = maxi(0, int(d.get("goods_meat", 2)))
	goods_flour = maxi(0, int(d.get("goods_flour", 2)))
	parts = maxi(0, int(d.get("parts", 3)))
	materials = maxi(0, int(d.get("materials", 3)))
	dollars = maxi(0, int(d.get("dollars", 5)))
	pekao_bons = maxi(0, int(d.get("pekao_bons", 4)))
	pewex_goods = maxi(0, int(d.get("pewex_goods", 0)))
