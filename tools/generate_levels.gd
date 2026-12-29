extends SceneTree

# Crea los niveles de data/venues.json a partir de tools/level_specs.json: elige
# los clientes, los juega con el jugador automático (level_bot.gd) y ajusta
# cuántos son y cada cuánto llegan hasta que el nivel dura lo que toca. Con eso
# calcula "time" y "stars". Siempre salen igual mientras no cambien los datos.
#
# En level_specs.json, cada lista tiene un valor por nivel (1 a 15):
#   difficulty, seconds (tiempo del nivel), queue_patience
#   gap: cada cuánto llegan, respecto a lo que tarda el perfecto en atender a uno
#        (1.5 = holgado, 0.9 = llegan más rápido de lo que se les atiende)
#   venues.<id>.seconds y .gap: si están, sustituyen a los generales en esa zona
#   venues.<id>.keep: cuántos niveles del principio están hechos a mano y no se tocan
#   venues.<id>.level: datos propios de la zona (mesas, paciencia...)
#   venues.<id>.customer: datos de cada cliente. "choices" elige al azar entre
#     las opciones [from, to) de la lista; "chance" es la probabilidad de que
#     lleve ese dato, con el valor "value" (true si no se dice).
#
# Uso (desde la carpeta del proyecto). Primero cada zona, que se pueden lanzar a
# la vez, y al final se juntan:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --fixed-fps 60 --path . -s tools/generate_levels.gd -- --venue=taberna
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s tools/generate_levels.gd -- --merge
# Opciones: --levels=6-8 (los demás se dejan como están)
# Si algún nivel no cumple, la zona no se guarda y el proceso acaba con código 1.
const LevelBot := preload("res://tools/level_bot.gd")
const SPECS := "res://tools/level_specs.json"
# Resultado de cada zona hasta que se juntan (no va a git).
const PARTS := "res://.godot/generated_levels"
# Tiempo que le debe sobrar al jugador perfecto y estrellas, en % de las monedas.
const SLACK := {"easy": 25, "medium": 15, "hard": 10, "extreme": 5}
const STARS := {"easy": [40, 65, 85], "medium": [40, 65, 88], "hard": [40, 65, 92], "extreme": [40, 65, 95]}
const FIRST_ARRIVAL := 1
# Variación al azar del hueco entre clientes.
const JITTER := 0.45
const MAX_CUSTOMERS := 150
const MAX_TRIES := 14

var specs: Dictionary
var bot: LevelBot


func _initialize() -> void:
	specs = JSON.parse_string(FileAccess.get_file_as_string(SPECS))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PARTS))
	_run()


func _run() -> void:
	var only_venue := ""
	var from := 1
	var to: int = specs["difficulty"].size()
	var merge := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--venue="):
			only_venue = arg.get_slice("=", 1)
		elif arg.begins_with("--levels="):
			from = int(arg.get_slice("=", 1).get_slice("-", 0))
			to = int(arg.get_slice("=", 1).get_slice("-", 1))
		elif arg == "--merge":
			merge = true
	if merge:
		quit(0 if _merge() else 1)
		return
	var failed := false
	bot = LevelBot.new()
	await bot.start(self)
	for venue in bot.main.venues:
		if only_venue != "" and venue["id"] != only_venue:
			continue
		var ok := true
		for i in range(maxi(from - 1, int(specs["venues"][venue["id"]].get("keep", 0))), to):
			ok = await _generate(venue, i) and ok
		if not ok:
			push_error("%s: hay niveles que no cumplen; no se guarda" % venue["id"])
			failed = true
			continue
		var file := FileAccess.open(_part_path(venue), FileAccess.WRITE)
		file.store_string(JSON.stringify(venue["levels"]))
	bot.finish()
	quit(1 if failed else 0)


func _part_path(venue: Dictionary) -> String:
	return PARTS.path_join(str(venue["id"]) + ".json")


# Crea un nivel. Devuelve si cumple los objetivos.
func _generate(venue: Dictionary, i: int) -> bool:
	var spec: Dictionary = specs["venues"][venue["id"]]
	var difficulty := str(specs["difficulty"][i])
	var slack := float(SLACK[difficulty]) / 100.0
	var target := float(spec.get("seconds", specs["seconds"])[i]) * (1.0 - slack)
	var spacing := float(spec.get("gap", specs["gap"])[i])
	var level := {"name": spec["names"][i], "difficulty": difficulty, "time": 0, "queue_patience": specs["queue_patience"][i]}
	for key in spec["level"]:
		level[key] = spec["level"][key][i]
	level["stars"] = [0, 0, 0]
	while venue["levels"].size() <= i:
		venue["levels"].append({})
	venue["levels"][i] = level

	# Los clientes y sus huecos se eligen una vez; luego solo cambian cuántos
	# entran y la separación media.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d" % [venue["id"], i + 1])
	var crowd := _pick_customers(rng, spec.get("customer", {}), i)
	var factors: Array[float] = []
	for c in crowd:
		factors.append(rng.randf_range(1.0 - JITTER, 1.0 + JITTER))

	# Cuánto tarda el perfecto en atender a cada cliente si nunca falta gente.
	level["customers"] = _arrivals(crowd, factors, 24, 0.5)
	var res: Dictionary = await bot.play(venue, i, LevelBot.OPEN_TIME, LevelBot.PERFECT)
	var pace: float = res["used"] / 24.0
	var gap := pace * spacing
	var count := clampi(roundi(target / maxf(gap, pace)), 3, MAX_CUSTOMERS)
	var ok := false
	for attempt in MAX_TRIES:
		level["customers"] = _arrivals(crowd, factors, count, gap)
		res = await bot.play(venue, i, LevelBot.OPEN_TIME, LevelBot.PERFECT)
		if res["score"] < res["possible"]:
			gap *= 1.06
			continue
		var step := maxf(gap, res["used"] / count)
		var off := roundi((target - float(res["used"])) / step)
		if off != 0 and attempt < MAX_TRIES - 4:
			count = clampi(count + off, 3, MAX_CUSTOMERS)
			continue
		level["time"] = ceili(res["used"] / (1.0 - slack))
		level["stars"] = STARS[difficulty].map(func(pct: int) -> int: return floori(int(res["possible"]) * pct / 100.0))
		ok = true
		# Los fáciles también deben dar 3 estrellas al jugador lento.
		if difficulty == "easy":
			var slow: Dictionary = await bot.play(venue, i, level["time"], LevelBot.SLOW)
			if slow["stars"] < 3:
				ok = false
				gap *= 1.06
				continue
		break
	print("%s %d '%s': %s  clientes %d, uno cada %.1fs (ritmo %.1fs), tiempo %ds" % [
		venue["id"], i + 1, level["name"], "bien" if ok else "NO CUMPLE", count, gap, pace, level["time"]])
	return ok


func _pick_customers(rng: RandomNumberGenerator, fields: Dictionary, i: int) -> Array:
	var result := []
	for n in MAX_CUSTOMERS:
		var c := {"at": 0}
		for field in fields:
			var rule: Dictionary = fields[field]
			if rule.has("chance"):
				if rng.randf() < float(rule["chance"][i]):
					c[field] = rule.get("value", true)
			else:
				var from: int = int(rule["from"][i]) if rule.has("from") else 0
				c[field] = rule["choices"][rng.randi_range(from, int(rule["to"][i]) - 1)]
		result.append(c)
	return result


func _arrivals(crowd: Array, factors: Array[float], count: int, gap: float) -> Array:
	var result := []
	var at := float(FIRST_ARRIVAL)
	for n in count:
		var c: Dictionary = crowd[n].duplicate()
		c["at"] = roundi(at)
		result.append(c)
		at += gap * factors[n]
	return result


# Pone en venues.json los niveles generados de cada zona y borra esos resultados,
# para que no pisen cambios posteriores. Si algo no se lee bien, no escribe nada.
func _merge() -> bool:
	var venues = JSON.parse_string(FileAccess.get_file_as_string(VenueCatalog.PATH))
	if not venues is Array:
		push_error("No se pudo leer %s; no se cambia nada" % VenueCatalog.PATH)
		return false
	var merged: PackedStringArray = []
	for venue in venues:
		var path := _part_path(venue)
		if not FileAccess.file_exists(path):
			continue
		var levels = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not levels is Array or levels.is_empty():
			push_error("Resultado incompleto en %s; no se cambia nada" % path)
			return false
		venue["levels"] = levels
		merged.append(path)
	var file := FileAccess.open(VenueCatalog.PATH, FileAccess.WRITE)
	file.store_string(_format_venues(venues))
	file.close()
	for path in merged:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("%s actualizado con %d zonas" % [VenueCatalog.PATH, merged.size()])
	return true


# --- Formato de venues.json: un dato por línea y un cliente por línea ---

func _format_venues(venues: Array) -> String:
	return "[\n%s\n]\n" % ",\n".join(venues.map(func(v: Dictionary) -> String: return "  " + _format_block(v, "  ")))


func _format_block(block: Dictionary, indent: String) -> String:
	var inner := indent + "  "
	var lines := []
	for key in block:
		var value = block[key]
		var text := _inline(value)
		if value is Array and value.is_empty():
			pass
		elif key == "levels":
			text = "[\n%s\n%s]" % [",\n".join(value.map(func(l: Dictionary) -> String: return inner + "  " + _format_block(l, inner + "  "))), inner]
		elif key == "customers":
			text = "[\n%s\n%s]" % [",\n".join(value.map(func(c: Dictionary) -> String: return inner + "  " + _inline(c))), inner]
		elif value is Dictionary:
			text = "{\n%s\n%s}" % [",\n".join(value.keys().map(func(k: String) -> String: return "%s  \"%s\": %s" % [inner, k, _inline(value[k])])), inner]
		lines.append("%s\"%s\": %s" % [inner, key, text])
	return "{\n%s\n%s}" % [",\n".join(lines), indent]


func _inline(value: Variant) -> String:
	if value is Dictionary:
		return "{%s}" % ", ".join(value.keys().map(func(k: String) -> String: return "\"%s\": %s" % [k, _inline(value[k])]))
	if value is Array:
		return "[%s]" % ", ".join(value.map(_inline))
	if value is float and value == floorf(value):
		return str(int(value))
	return JSON.stringify(value)
