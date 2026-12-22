class_name VenueCatalog
extends RefCounted

# Escenarios del juego (taberna, armería...) leídos de data/venues.json.
# Cada uno tiene su "gameplay" (qué subclase de Level se juega) y sus niveles.
# Los niveles se abren con estrellas, según las reglas de data/unlocks.json: los
# normales (1-10) piden un porcentaje de las estrellas anteriores; los expertos
# (11-15), un total de estrellas entre todos los escenarios.

const PATH := "res://data/venues.json"
const UNLOCKS_PATH := "res://data/unlocks.json"
const STARS_PER_LEVEL := 3
const DEFAULT_VENUE := {
	"id": "taberna", "name": "Taberna", "goal": "", "gameplay": "tavern",
	"icon": "mug", "roof": "R", "map_pos": [320, 200],
	"levels": [{
		"name": "Nivel de prueba", "time": 60, "tables": 3,
		"queue_patience": 25, "table_patience": 20,
		"customers": [{"at": 1}, {"at": 8}, {"at": 15}, {"at": 22}],
		"stars": [20, 40, 60],
	}],
}
const DEFAULT_RULES := {
	"regular": [{"up_to": 10, "percent": 70}],
	"expert": {"base": 200, "per_venue": 10, "per_level": 2},
}

static var _rules: Dictionary = {}


static func load_all() -> Array:
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file != null:
		var data = JSON.parse_string(file.get_as_text())
		if data is Array and not data.is_empty():
			return data
	push_error("No se pudo leer %s, usando escenario por defecto" % PATH)
	return [DEFAULT_VENUE]


# Reglas de desbloqueo, leídas una vez de data/unlocks.json.
static func unlock_rules() -> Dictionary:
	if _rules.is_empty():
		var file := FileAccess.open(UNLOCKS_PATH, FileAccess.READ)
		var data = JSON.parse_string(file.get_as_text()) if file != null else null
		if data is Dictionary and data.has("regular") and data.has("expert"):
			_rules = data
		else:
			push_error("No se pudo leer %s, usando reglas por defecto" % UNLOCKS_PATH)
			_rules = DEFAULT_RULES
	return _rules


# Cuántos niveles normales tiene cada escenario; los siguientes son expertos.
static func regular_levels() -> int:
	return int(unlock_rules()["regular"].back()["up_to"])


# Estrellas máximas de todos los escenarios.
static func max_stars(venues: Array) -> int:
	var total := 0
	for venue in venues:
		total += venue["levels"].size() * STARS_PER_LEVEL
	return total


# Estrellas conseguidas en todos los escenarios.
static func earned_stars(venues: Array, save: SaveData) -> int:
	var total := 0
	for venue in venues:
		total += save.total_stars(str(venue["id"]))
	return total


# Estrellas totales necesarias para abrir un nivel. En los normales, un
# porcentaje de las que dan los niveles normales anteriores (los de los
# escenarios anteriores y los de este). En los expertos, una cantidad fija que
# sube con el escenario y con el nivel.
static func stars_needed(venues: Array, venue_index: int, level_index: int) -> int:
	var rules := unlock_rules()
	var regular := regular_levels()
	if level_index >= regular:
		var expert: Dictionary = rules["expert"]
		return int(expert["base"]) + int(expert["per_venue"]) * venue_index + int(expert["per_level"]) * (level_index - regular)
	var levels_before := level_index
	for i in venue_index:
		levels_before += mini(venues[i]["levels"].size(), regular)
	for rule in rules["regular"]:
		if level_index < int(rule["up_to"]):
			return floori(levels_before * STARS_PER_LEVEL * int(rule["percent"]) / 100.0)
	return 0


# Un nivel se abre con las estrellas totales que pide y al menos una estrella
# en el nivel anterior del mismo escenario. Si ya se ha superado sigue abierto,
# aunque cambien las reglas.
static func is_level_unlocked(venues: Array, venue_index: int, level_index: int, save: SaveData) -> bool:
	var id := str(venues[venue_index]["id"])
	if save.get_stars(id, level_index) > 0:
		return true
	if level_index > 0 and save.get_stars(id, level_index - 1) == 0:
		return false
	return earned_stars(venues, save) >= stars_needed(venues, venue_index, level_index)


# Un escenario se abre a la vez que su primer nivel.
static func is_unlocked(venues: Array, venue_index: int, save: SaveData) -> bool:
	return is_level_unlocked(venues, venue_index, 0, save)
