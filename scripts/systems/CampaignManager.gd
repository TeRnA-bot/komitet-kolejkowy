class_name CampaignManager
extends RefCounted
## Struktura kampanii fabularnej (Rozdziały I–IV) oraz postęp dni na osiedlu.

const CHAPTERS := [
	{
		"number": 1,
		"roman": "I",
		"title": "Tu się mieszka, tu się kombinuje",
		"description": "Poznajemy osiedle, zakładamy nieformalny Komitet i gasimy pierwsze pożary w Bloku 14.",
		"goal": "Zdobądź co najmniej 65 Zaufania mieszkańców lub ukończ 3 misje w 2 dni.",
	},
	{
		"number": 2,
		"roman": "II",
		"title": "Każdy zna każdego",
		"description": "Rozwijamy relacje, ulepszamy piwnicę oraz warsztat i mierzymy się z Komitetem z Bloku 16.",
		"goal": "Wykup co najmniej 1 ulepszenie osiedla i utrzymaj wpływy Rywala poniżej 60%.",
	},
	{
		"number": 3,
		"roman": "III",
		"title": "Wielka kombinacja",
		"description": "Organizujemy większe dostawy i logistykę dla całej dzielnicy (w przygotowaniu do pełnej wersji).",
		"goal": "Utrzymaj Zaufanie powyżej 75% i Podejrzenia pod kontrolą.",
	},
	{
		"number": 4,
		"roman": "IV",
		"title": "Święta idą!",
		"description": "Wielki finał przed świętami – szynka, pralka Frania i spokojna wigilia w całym bloku.",
		"goal": "Zostań najlepszym Komitetem w dzielnicy.",
	},
]

var day_number: int = 1
var current_chapter: int = 1
var completed_missions_total: int = 0
var chapter_unlocked_max: int = 2


func reset() -> void:
	day_number = 1
	current_chapter = 1
	completed_missions_total = 0


func advance_day(resident_trust: int, upgrades_count: int) -> String:
	day_number += 1
	var note := ""
	if current_chapter == 1 and (resident_trust >= 65 or completed_missions_total >= 3 or day_number >= 3):
		current_chapter = 2
		note = "Awans do Rozdziału II: „Każdy zna każdego”!"
	elif current_chapter == 2 and (upgrades_count >= 2 and resident_trust >= 80):
		current_chapter = 3
		note = "Awans do Rozdziału III: „Wielka kombinacja”!"
	return note


func get_chapter_info(chapter_num: int = -1) -> Dictionary:
	var num := current_chapter if chapter_num < 0 else chapter_num
	var idx := clampi(num - 1, 0, CHAPTERS.size() - 1)
	return CHAPTERS[idx]
