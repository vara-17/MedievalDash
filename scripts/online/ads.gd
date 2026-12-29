class_name Ads
extends Node

# Anuncios con recompensa. En Android usa el plugin RewardedAds (AdMob; código en
# plugins/rewarded_ads_android). En el ordenador, si es una versión de
# depuración, simula el anuncio con una espera, para poder probar el juego.

signal state_changed(state: int)
# Se ha visto un anuncio entero: toca dar la recompensa.
signal rewarded

enum State { IDLE, LOADING, READY, SHOWING, FAILED }

const PLUGIN_NAME := "RewardedAds"
# Un anuncio cargado caduca en 1 hora; se pide otro un poco antes.
const MAX_AGE := 3300.0
# Lo que se espera el aviso de cierre del anuncio al volver al juego.
const CLOSE_WAIT := 2.0
const FAKE_LOAD_TIME := 0.5
const FAKE_AD_TIME := 3.0

var state: int = State.IDLE

var _plugin: Object = null
var _loaded_at: float = 0.0


func _ready() -> void:
	if Engine.has_singleton(PLUGIN_NAME):
		_plugin = Engine.get_singleton(PLUGIN_NAME)
		_plugin.connect("ad_loaded", _on_loaded)
		_plugin.connect("ad_failed", _on_failed)
		_plugin.connect("ad_rewarded", _on_rewarded)
		_plugin.connect("ad_closed", _on_closed)


# Android puede cerrar el anuncio sin avisar si se sale del juego a medias. Si
# el juego vuelve a primer plano, el anuncio ya no está: no se le espera más.
func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_RESUMED or state != State.SHOWING:
		return
	await get_tree().create_timer(CLOSE_WAIT).timeout
	if state == State.SHOWING:
		_on_closed()


# Deja un anuncio cargado, si no lo está ya.
func prepare() -> void:
	if state == State.LOADING or state == State.SHOWING:
		return
	if state == State.READY and Time.get_unix_time_from_system() - _loaded_at < MAX_AGE:
		return
	var debug := OS.is_debug_build()
	var unit_id := AdsConfig.rewarded_unit_id(debug)
	if _plugin != null and unit_id != "":
		_set_state(State.LOADING)
		_plugin.call("loadAd", unit_id, debug)
	elif _plugin == null and debug:
		_set_state(State.LOADING)
		await get_tree().create_timer(FAKE_LOAD_TIME).timeout
		_on_loaded()
	else:
		_on_failed("Anuncios sin configurar")


func show_ad() -> void:
	if state != State.READY:
		return
	_set_state(State.SHOWING)
	if _plugin != null:
		_plugin.call("showAd")
		return
	await get_tree().create_timer(FAKE_AD_TIME).timeout
	_on_rewarded()
	_on_closed()


func _set_state(new_state: int) -> void:
	state = new_state
	state_changed.emit(state)


func _on_loaded() -> void:
	_loaded_at = Time.get_unix_time_from_system()
	_set_state(State.READY)


func _on_failed(message: String) -> void:
	push_warning("Anuncio: %s" % message)
	_set_state(State.FAILED)


func _on_rewarded() -> void:
	rewarded.emit()


func _on_closed() -> void:
	_set_state(State.IDLE)
