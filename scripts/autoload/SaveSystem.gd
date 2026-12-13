extends Node
## Autoload: kompletny system zapisu i wczytywania gry w ścieżce user://saves/.
## Obsługuje 3 sloty ręczne + automatyczny zapis po zakończeniu dnia, wersjonowanie
## formatu, walidację spójności oraz bezpieczną obsługę brakujących/uszkodzonych plików.

const SAVE_VERSION := 4
const MIN_COMPAT_VERSION := 2
const SAVE_DIR := "user://saves"
const AUTOSAVE_SLOT := "autosave"
const MANUAL_SLOTS := ["slot_1", "slot_2", "slot_3"]


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func get_slot_path(slot_id: String) -> String:
	return "%s/%s.json" % [SAVE_DIR, slot_id]


func slot_exists(slot_id: String) -> bool:
	return FileAccess.file_exists(get_slot_path(slot_id))


func has_any_save() -> bool:
	if slot_exists(AUTOSAVE_SLOT):
		return true
	for s in MANUAL_SLOTS:
		if slot_exists(s):
			return true
	return false


func save_to_slot(slot_id: String) -> Dictionary:
	if not GameState.campaign_mode:
		return {"ok": false, "message": "Zapis jest dostępny tylko podczas kampanii osiedlowej."}
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)

	var payload := GameState.serialize_campaign()
	payload["save_version"] = SAVE_VERSION
	payload["slot_id"] = slot_id
	payload["saved_at"] = Time.get_datetime_string_from_system(false, true)
	payload["meta"] = {
		"day": GameState.campaign.day_number,
		"day_title": GameState.campaign.get_day_script().get("title", "Dzień %d" % GameState.campaign.day_number),
		"chapter": GameState.campaign.current_chapter,
		"chapter_roman": GameState.campaign.get_chapter_info().get("roman", "I"),
		"phase": String(GameState.current_phase),
		"trust": GameState.relationships.resident_trust,
		"building": GameState.building_condition,
		"suspicion": roundi(GameState.suspicion),
		"weather": GameState.weather.get_name_pl(),
	}

	var json_text := JSON.stringify(payload, "  ")
	var tmp_path := get_slot_path(slot_id) + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "message": "Nie udało się otworzyć pliku zapisu (%s)." % slot_id}
	f.store_string(json_text)
	f.close()

	# Bezpieczna podmiana pliku docelowego
	var final_path := get_slot_path(slot_id)
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp_path), ProjectSettings.globalize_path(final_path))
	if err != OK:
		# Fallback bezpośredni zapis, jeśli rename nie jest wspierany na danym systemie
		var f2 := FileAccess.open(final_path, FileAccess.WRITE)
		if f2 == null:
			return {"ok": false, "message": "Błąd zapisu pliku %s (kod %d)." % [slot_id, err]}
		f2.store_string(json_text)
		f2.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))

	return {"ok": true, "message": "Zapisano stan Komitetu (%s)." % _slot_label(slot_id)}


func autosave() -> Dictionary:
	return save_to_slot(AUTOSAVE_SLOT)


func read_slot_summary(slot_id: String) -> Dictionary:
	var path := get_slot_path(slot_id)
	if not FileAccess.file_exists(path):
		return {"exists": false, "valid": false, "slot_id": slot_id, "label": _slot_label(slot_id)}

	var parsed := _read_and_validate(path)
	if not parsed.get("ok", false):
		return {
			"exists": true,
			"valid": false,
			"slot_id": slot_id,
			"label": _slot_label(slot_id),
			"error": parsed.get("message", "Plik uszkodzony."),
		}

	var data: Dictionary = parsed["data"]
	return {
		"exists": true,
		"valid": true,
		"slot_id": slot_id,
		"label": _slot_label(slot_id),
		"saved_at": String(data.get("saved_at", "")),
		"meta": data.get("meta", {}),
	}


func load_from_slot(slot_id: String) -> Dictionary:
	var path := get_slot_path(slot_id)
	if not FileAccess.file_exists(path):
		return {"ok": false, "message": "Brak pliku zapisu dla: %s." % _slot_label(slot_id)}
	var parsed := _read_and_validate(path)
	if not parsed.get("ok", false):
		return parsed
	var data: Dictionary = parsed["data"]
	var restored := GameState.deserialize_campaign(data)
	if not restored:
		return {"ok": false, "message": "Nie udało się odtworzyć stanu gry z zapisu."}
	return {"ok": true, "message": "Wczytano zapis (%s)." % _slot_label(slot_id), "phase": GameState.current_phase}


func delete_slot(slot_id: String) -> bool:
	var path := get_slot_path(slot_id)
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK


func _read_and_validate(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "message": "Nie można odczytać pliku zapisu."}
	var text := f.get_as_text()
	f.close()
	if text.strip_edges() == "":
		return {"ok": false, "message": "Plik zapisu jest pusty (uszkodzony)."}
	var json := JSON.new()
	if json.parse(text) != OK:
		return {"ok": false, "message": "Uszkodzony format JSON zapisu (linia %d)." % json.get_error_line()}
	if not (json.data is Dictionary):
		return {"ok": false, "message": "Nieprawidłowa struktura główna zapisu."}
	var d: Dictionary = json.data
	var ver := int(d.get("save_version", 0))
	if ver <= 0 or ver > SAVE_VERSION:
		return {"ok": false, "message": "Nieobsługiwana wersja zapisu: v%d." % ver}
	for req_key in ["campaign", "resources", "relationships", "progression", "missions"]:
		if not d.has(req_key) or not (d[req_key] is Dictionary):
			return {"ok": false, "message": "Brak wymaganej sekcji „%s” w zapisie." % req_key}
	return {"ok": true, "data": d}


func _slot_label(slot_id: String) -> String:
	match slot_id:
		AUTOSAVE_SLOT:
			return "Automatyczny zapis"
		"slot_1":
			return "Teczka 1"
		"slot_2":
			return "Teczka 2"
		"slot_3":
			return "Teczka 3"
	return slot_id
