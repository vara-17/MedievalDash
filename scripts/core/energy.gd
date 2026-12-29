class_name Energy
extends RefCounted

# Energía para jugar niveles: cada nivel gasta, se recarga sola con el tiempo
# (también con el juego cerrado) y viendo anuncios, con un tope por día.
# Las cantidades están en data/energy.json. Se guarda en este dispositivo, no en
# la cuenta: así no se recarga al cambiar de cuenta.
# Usa el reloj del dispositivo; adelantarlo recarga energía (sin servidor no se
# puede evitar), y si va hacia atrás la cuenta empieza de nuevo desde ese momento.

# Han cambiado los puntos o los segundos que faltan para el siguiente.
signal changed

const CONFIG_PATH := "res://data/energy.json"
const SAVE_PATH := "user://energy.json"

var path: String = SAVE_PATH
# Hora actual en segundos (Unix); se puede cambiar en las pruebas.
var clock: Callable = Time.get_unix_time_from_system

var max_points: int = 10
var recharge_seconds: int = 300
var level_cost: int = 1
var ad_points: int = 2
var ads_per_day: int = 5

var points: int = 0
# Momento desde el que cuenta la recarga del siguiente punto.
var recharge_from: float = 0.0
# Anuncios vistos en el día "ads_day" (fecha local).
var ads_seen: int = 0
var ads_day: String = ""

var _shown_seconds: int = -1


func _init() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	if not data is Dictionary:
		push_error("No se pudo leer %s, usando valores por defecto" % CONFIG_PATH)
		data = {}
	max_points = int(data.get("max", max_points))
	recharge_seconds = int(data.get("recharge_seconds", recharge_seconds))
	level_cost = int(data.get("level_cost", level_cost))
	ad_points = int(data.get("ad_points", ad_points))
	ads_per_day = int(data.get("ads_per_day", ads_per_day))
	points = max_points


# La primera vez que se juega no hay archivo y se empieza con la energía llena.
func load_from_disk() -> void:
	if not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return
	points = clampi(int(data.get("points", max_points)), 0, max_points)
	recharge_from = float(data.get("recharge_from", 0.0))
	ads_seen = int(data.get("ads_seen", 0))
	ads_day = str(data.get("ads_day", ""))
	update()


func save_to_disk() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo guardar la energía")
		return
	file.store_string(JSON.stringify({
		"points": points, "recharge_from": recharge_from, "ads_seen": ads_seen, "ads_day": ads_day,
	}))


# Suma los puntos recargados desde la última vez. Se llama en cada fotograma. No
# hace falta guardar: al cargar se vuelve a calcular con la misma hora.
func update() -> void:
	var now: float = clock.call()
	if points < max_points:
		if now < recharge_from:
			recharge_from = now
			save_to_disk()
		var gained := floori((now - recharge_from) / recharge_seconds)
		points = mini(points + gained, max_points)
		recharge_from += float(gained) * recharge_seconds
	var seconds := seconds_to_next()
	if seconds != _shown_seconds:
		_shown_seconds = seconds
		changed.emit()


func is_full() -> bool:
	return points >= max_points


# Segundos hasta el siguiente punto; 0 si está llena.
func seconds_to_next() -> int:
	if is_full():
		return 0
	var now: float = clock.call()
	return clampi(ceili(recharge_from + recharge_seconds - now), 0, recharge_seconds)


func can_play() -> bool:
	return points >= level_cost


# Gasta la energía de un nivel. Devuelve false, sin gastar nada, si no hay.
func spend_level() -> bool:
	update()
	if not can_play():
		return false
	if is_full():
		recharge_from = clock.call()
	points -= level_cost
	_store()
	return true


# Anuncios que aún se pueden ver hoy.
func ads_left() -> int:
	if ads_day != _today():
		return ads_per_day
	return maxi(ads_per_day - ads_seen, 0)


# Puntos que daría ahora un anuncio, sin pasar del tope.
func points_from_ad() -> int:
	return mini(ad_points, max_points - points)


# Apunta un anuncio visto entero y da su energía. Si mientras tanto se ha llenado
# sola, el anuncio no cuenta para el tope del día.
func reward_ad() -> void:
	update()
	if ads_left() == 0 or is_full():
		return
	var today := _today()
	if ads_day != today:
		ads_day = today
		ads_seen = 0
	ads_seen += 1
	points += points_from_ad()
	_store()


func _store() -> void:
	save_to_disk()
	_shown_seconds = seconds_to_next()
	changed.emit()


# Fecha local, según el mismo reloj que la recarga.
func _today() -> String:
	var bias_minutes := int(Time.get_time_zone_from_system()["bias"])
	return Time.get_date_string_from_unix_time(int(clock.call()) + bias_minutes * 60)
