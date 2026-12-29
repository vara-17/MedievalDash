class_name Settings
extends RefCounted

# Ajustes de este dispositivo: música, efectos y las guías ya vistas (una por
# escenario, por su id). No van a la nube.

const SAVE_PATH := "user://settings.json"

var path: String = SAVE_PATH
var music_on: bool = true
var sfx_on: bool = true
var seen_guides: Array[String] = []


func load_from_disk() -> void:
	if not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return
	music_on = bool(data.get("music", true))
	sfx_on = bool(data.get("sfx", true))
	seen_guides.clear()
	if data.get("seen_guides") is Array:
		for id in data["seen_guides"]:
			seen_guides.append(str(id))


func save_to_disk() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("No se pudieron guardar los ajustes")
		return
	file.store_string(JSON.stringify({"music": music_on, "sfx": sfx_on, "seen_guides": seen_guides}))


func mark_guide_seen(venue_id: String) -> void:
	if not seen_guides.has(venue_id):
		seen_guides.append(venue_id)
		save_to_disk()
