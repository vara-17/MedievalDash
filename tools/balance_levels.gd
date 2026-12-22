extends SceneTree

# Mide la dificultad de los niveles de data/venues.json con el jugador automático
# de level_bot.gd. Juega cada nivel dos veces: como jugador perfecto (reacciona
# al instante) y como jugador lento (0,9 s de reacción).
#
# Objetivo por dificultad ("difficulty" del nivel): tiempo que debe sobrar al
# jugador perfecto y duración del nivel.
#   easy 25% (1-2 min), medium 15% (1-3 min), hard 10% (2-4 min), extreme 5% (3-5 min)
#
# Uso (desde la carpeta del proyecto, sin ventana; --fixed-fps hace que cada
# fotograma cuente 1/60 s aunque se calcule más rápido):
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --fixed-fps 60 --path . -s tools/balance_levels.gd
# Opciones (después de "--"):
#   --venue=taberna   solo ese escenario (varios a la vez: lanzar un proceso por zona)
#   --level=4         solo ese nivel (1, 2...)
#   --fast            solo el jugador perfecto
#   --open            sin límite de tiempo, para medir cuánto tarda el perfecto
const LevelBot := preload("res://tools/level_bot.gd")
const SLACK := {"easy": 25, "medium": 15, "hard": 10, "extreme": 5}

var only_venue := ""
var only_level := 0
var open_time := false


func _initialize() -> void:
	_run()


func _run() -> void:
	var reactions := [LevelBot.PERFECT, LevelBot.SLOW]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--venue="):
			only_venue = arg.get_slice("=", 1)
		elif arg.begins_with("--level="):
			only_level = int(arg.get_slice("=", 1))
		elif arg == "--fast":
			reactions = [LevelBot.PERFECT]
		elif arg == "--open":
			open_time = true
	var bot := LevelBot.new()
	await bot.start(self)
	for r in reactions:
		print("--- reacción %.1fs ---" % r)
		for venue in bot.main.venues:
			if only_venue == "" or venue["id"] == only_venue:
				await _measure(bot, venue, r)
	bot.finish()
	quit()


func _measure(bot: LevelBot, venue: Dictionary, reaction: float) -> void:
	for i in venue["levels"].size():
		if only_level > 0 and i + 1 != only_level:
			continue
		var cfg: Dictionary = venue["levels"][i]
		var time := int(cfg["time"])
		var res: Dictionary = await bot.play(venue, i, LevelBot.OPEN_TIME if open_time else time, reaction)
		var difficulty := str(cfg.get("difficulty", "easy"))
		print("%s %d '%s' [%s]: monedas %d/%d  estrellas %d %s  dura %.1fs de %ds  sobra %.0f%% (objetivo %d%%)" % [
			venue["id"], i + 1, cfg["name"], difficulty, res["score"], res["possible"], res["stars"], str(cfg["stars"]),
			res["used"], time, 100.0 * (time - float(res["used"])) / time, SLACK[difficulty]])
