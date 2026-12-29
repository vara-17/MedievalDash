class_name Folk
extends RefCounted

# Qué aspecto tiene cada cliente (humano, elfo o enano, y su color de pelo),
# según data/folk.json. Es solo el dibujo: todos se atienden igual. Cada
# escenario tiene su mezcla, que se repite en orden, así que un nivel siempre
# trae a la misma gente.

const PATH := "res://data/folk.json"
const DEFAULT_KIND := {"sprite": "customer", "hair": ["Y"]}

static var _data: Dictionary = {}


# Aspecto de la persona número "n" de un escenario: {"sprite": String, "hair": Color}.
static func pick(venue_id: String, n: int) -> Dictionary:
	if _data.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if data is Dictionary:
			_data = data
		else:
			push_error("No se pudo leer %s" % PATH)
			_data = {"kinds": {}, "venues": {}}
	var mix: Array = _data["venues"].get(venue_id, [])
	var kind: Dictionary = DEFAULT_KIND
	if not mix.is_empty():
		kind = _data["kinds"].get(mix[n % mix.size()], DEFAULT_KIND)
	var hair: Array = kind["hair"]
	return {"sprite": str(kind["sprite"]), "hair": SpriteFactory.PALETTE[str(hair[n % hair.size()])]}
