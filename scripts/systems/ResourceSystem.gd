class_name ResourceSystem
extends RefCounted
## Zarządzanie zasobami Komitetu bez abstrakcyjnej waluty (wymiana barterowa realiów PRL).
## Trzyma towary, części i materiały, a także definicje ofert wymiany.

const NAMES := {
	"meat": "Szynka",
	"flour": "Mąka i kawa",
	"parts": "Części",
	"materials": "Materiały",
	"thermoses": "Termosy",
	"queue_lists": "Listy",
	"stools": "Stołki",
}

var goods_meat: int = 2
var goods_flour: int = 2
var parts: int = 3
var materials: int = 3


func reset() -> void:
	goods_meat = 2
	goods_flour = 2
	parts = 3
	materials = 3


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


## Oferty wymiany barterowej (wieczorem w piwnicy / u znajomych na osiedlu).
## Jeśli Kuzyn ma wysokie zaufanie (≥65), wybrane oferty dają bonusową sztukę!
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
	]


func to_dict() -> Dictionary:
	return {
		"goods_meat": goods_meat,
		"goods_flour": goods_flour,
		"parts": parts,
		"materials": materials,
	}


func from_dict(d: Dictionary) -> void:
	goods_meat = maxi(0, int(d.get("goods_meat", 2)))
	goods_flour = maxi(0, int(d.get("goods_flour", 2)))
	parts = maxi(0, int(d.get("parts", 3)))
	materials = maxi(0, int(d.get("materials", 3)))
