@tool
class_name AdsConfig
extends RefCounted

# Identificadores de AdMob (data/ads.json). No son secretos: van dentro del APK.
# "test" son los de prueba de Google. Las versiones de depuración usan siempre
# los de prueba, porque AdMob puede cerrar la cuenta si uno toca sus propios
# anuncios. La versión final usa los de "android"; si faltan, no hay anuncios.

const PATH := "res://data/ads.json"


# Para el manifiesto de Android, que no admite que esté vacío.
static func app_id(debug: bool) -> String:
	var id := "" if debug else _value("android", "app_id")
	return id if id != "" else _value("test", "app_id")


static func rewarded_unit_id(debug: bool) -> String:
	return _value("test" if debug else "android", "rewarded_unit_id")


static func _value(section: String, key: String) -> String:
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if data is Dictionary and data.get(section) is Dictionary:
		return str(data[section].get(key, ""))
	push_error("No se pudo leer %s" % PATH)
	return ""
