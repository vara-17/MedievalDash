class_name GameAudio
extends Node

# Música y efectos. Los archivos están en assets/audio/ y se piden por su nombre
# (los crea tools/generate_audio.gd). Los volúmenes, en data/audio.json: el de la
# música, el de la música de fondo de un panel ("quiet") y el de los efectos,
# con un ajuste para los que se repiten mucho.

const CONFIG_PATH := "res://data/audio.json"
const MUSIC_PATH := "res://assets/audio/music/%s.wav"
const SFX_PATH := "res://assets/audio/sfx/%s.wav"
const DEFAULT_MUSIC := "reino"
# Efectos que pueden sonar a la vez.
const MAX_SOUNDS := 12
const FADE_TIME := 0.4
const SILENT_DB := -60.0
# Variación de tono, para que un efecto repetido no suene siempre igual.
const PITCH_SPREAD := 0.04

var music_on: bool = true:
	set(value):
		music_on = value
		_update_music()
var sfx_on: bool = true

var _config: Dictionary = {}
# Canción pedida y la que está cargada: mientras se apaga la anterior, son distintas.
var _track: String = ""
var _loaded: String = ""
var _quiet: bool = false
var _music: AudioStreamPlayer
var _sfx: AudioStreamPlayer
var _fade: Tween
var _sounds: Dictionary = {}


func _ready() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	if data is Dictionary:
		_config = data
	else:
		push_error("No se pudo leer %s" % CONFIG_PATH)
	_music = AudioStreamPlayer.new()
	# Las canciones se repiten solas; si alguna no está marcada para ello, vuelve a empezar.
	_music.finished.connect(_music.play)
	add_child(_music)
	_sfx = AudioStreamPlayer.new()
	var many := AudioStreamPolyphonic.new()
	many.polyphony = MAX_SOUNDS
	_sfx.stream = many
	add_child(_sfx)
	_sfx.play()


func _exit_tree() -> void:
	_music.stop()
	_sfx.stop()


# Pone una canción (nada si ya suena); si no existe, la del mapa. "quiet": bajita.
func play_music(track: String, quiet: bool = false) -> void:
	if not ResourceLoader.exists(MUSIC_PATH % track):
		track = DEFAULT_MUSIC
	if track == _track and quiet == _quiet:
		return
	_quiet = quiet
	if track == _track:
		_update_music()
		return
	_track = track
	if not music_on or not _music.playing:
		_start_track()
		return
	_fade_to(SILENT_DB)
	_fade.tween_callback(_start_track)


# Suena un efecto; "pitch" lo hace más agudo (1.5) o más grave (0.5).
func play(sound: String, pitch: float = 1.0) -> void:
	if not sfx_on:
		return
	if not _sounds.has(sound):
		_sounds[sound] = load(SFX_PATH % sound) if ResourceLoader.exists(SFX_PATH % sound) else null
		if _sounds[sound] == null:
			push_warning("No existe el efecto de sonido '%s'" % sound)
	var stream: AudioStream = _sounds[sound]
	if stream == null:
		return
	var playback := _sfx.get_stream_playback() as AudioStreamPlaybackPolyphonic
	if playback == null:
		return
	var extra: Dictionary = _config.get("sfx_extra_db", {})
	var volume := _volume("sfx_db") + float(extra.get(sound, 0.0))
	playback.play_stream(stream, 0.0, volume, pitch * randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD))


func _start_track() -> void:
	_loaded = _track
	_music.stream = load(MUSIC_PATH % _track)
	_update_music()


func _update_music() -> void:
	if _music == null or _track == "":
		return
	if not music_on:
		if _fade != null:
			_fade.kill()
		_music.stop()
		return
	if _loaded != _track:
		_start_track()
		return
	if not _music.playing:
		_music.volume_db = SILENT_DB
		_music.play()
	_fade_to(_volume("music_quiet_db" if _quiet else "music_db"))


func _fade_to(volume: float) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_music_level, db_to_linear(_music.volume_db), db_to_linear(volume), FADE_TIME)


func _set_music_level(level: float) -> void:
	_music.volume_db = linear_to_db(maxf(level, 0.0001))


func _volume(key: String) -> float:
	return float(_config.get(key, -10.0))
