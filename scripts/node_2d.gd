extends Node2D

# Escena principal. Crea las pantallas y el nivel, decide cuál se ve y las
# comunica por señales. También lleva la cuenta (Auth), el progreso (SaveData)
# y su sincronización con la nube (CloudSave).
# Flujo: inicio > mapa > niveles del escenario > nivel (> pausa) > resultado.
# Jugar un nivel gasta energía (Energy); si no queda, se abre el panel de energía,
# que puede salir encima de cualquier pantalla y ofrece ver un anuncio (Ads).
# El botón atrás de Android (o Escape) vuelve a la pantalla anterior; en el
# nivel abre la pausa. Si la app pasa a segundo plano, el nivel se pausa.

enum Phase { LOGIN, MAP, LEVELS, PLAYING, PAUSED, RESULT }

const LOGIN_WALL_ROWS := 6
const LEVELS_WALL_ROWS := 4
# Fuente pixel art de todo el juego (licencia OFL en assets/fonts/OFL.txt).
const FONT_PATH := "res://assets/fonts/PixelifySans.ttf"

# Subclase de Level que se juega según el "gameplay" de cada escenario.
var gameplays: Dictionary = {
	"tavern": TavernLevel, "armory": ArmoryLevel, "inn": InnLevel, "infirmary": InfirmaryLevel,
	"bakery": BakeryLevel, "stable": StableLevel, "alchemy": AlchemyLevel,
}

var save := SaveData.new()
var energy := Energy.new()
var venues: Array = []
var venue: Dictionary = {}
var venue_index: int = 0
var level_index: int = 0
var phase: int = Phase.LOGIN
var loading_account: bool = false

var auth: Auth
var cloud: CloudSave
var background: Background
var login_screen: LoginScreen
var map_screen: MapScreen
var level_select: LevelSelectScreen
var level: Level = null
var result_screen: ResultScreen
var pause_screen: PauseScreen
var energy_badge: EnergyBadge
var energy_screen: EnergyScreen
var ads: Ads
# Nivel que se quería jugar al quedarse sin energía.
var wanted_level: int = 0
# Fotograma en el que se atendió el último botón atrás.
var last_back_frame: int = -1


func _ready() -> void:
	# Todas las pantallas dibujan con ThemeDB.fallback_font.
	ThemeDB.fallback_font = load(FONT_PATH)
	venues = VenueCatalog.load_all()
	venue = venues[0]
	save.load_from_disk()
	cloud = CloudSave.new()
	cloud.synced.connect(_on_synced)
	cloud.sync_failed.connect(_on_sync_failed)
	add_child(cloud)
	background = Background.new()
	add_child(background)
	login_screen = LoginScreen.new()
	login_screen.google_pressed.connect(_on_google_pressed)
	login_screen.guest_pressed.connect(_set_phase.bind(Phase.MAP))
	add_child(login_screen)
	map_screen = MapScreen.new()
	map_screen.venue_pressed.connect(_open_venue)
	map_screen.account_pressed.connect(_on_account_pressed)
	add_child(map_screen)
	level_select = LevelSelectScreen.new()
	level_select.back_pressed.connect(_set_phase.bind(Phase.MAP))
	level_select.level_pressed.connect(_request_level)
	add_child(level_select)
	result_screen = ResultScreen.new()
	result_screen.menu_pressed.connect(_set_phase.bind(Phase.LEVELS))
	result_screen.retry_pressed.connect(func() -> void: _request_level(level_index))
	result_screen.next_pressed.connect(func() -> void: _request_level(level_index + 1))
	add_child(result_screen)
	pause_screen = PauseScreen.new()
	pause_screen.resume_pressed.connect(_resume)
	pause_screen.retry_pressed.connect(func() -> void: _request_level(level_index))
	pause_screen.quit_pressed.connect(_set_phase.bind(Phase.LEVELS))
	add_child(pause_screen)
	_create_energy()
	_set_phase(Phase.LOGIN)
	# Al final: si hay una sesión guardada, Auth emite signed_in al entrar en el árbol.
	auth = Auth.new()
	auth.signed_in.connect(_on_signed_in)
	auth.signed_out.connect(_on_signed_out)
	auth.sign_in_failed.connect(_on_sign_in_failed)
	add_child(auth)


func _create_energy() -> void:
	energy.load_from_disk()
	energy.changed.connect(_on_energy_changed)
	energy_badge = EnergyBadge.new()
	energy_badge.setup(energy)
	energy_badge.pressed.connect(_open_energy.bind(false))
	add_child(energy_badge)
	energy_screen = EnergyScreen.new()
	energy_screen.setup(energy)
	energy_screen.visible = false
	add_child(energy_screen)
	ads = Ads.new()
	ads.state_changed.connect(_on_ad_state_changed)
	ads.rewarded.connect(energy.reward_ad)
	add_child(ads)
	energy_screen.ad_pressed.connect(_on_ad_pressed)
	energy_screen.play_pressed.connect(_on_energy_play_pressed)
	energy_screen.close_pressed.connect(_close_energy)


# Cambia de pantalla y muestra solo los nodos que le tocan.
func _set_phase(new_phase: int) -> void:
	phase = new_phase
	if phase != Phase.PLAYING and phase != Phase.PAUSED and phase != Phase.RESULT:
		_free_level()
	background.visible = phase != Phase.MAP
	match phase:
		Phase.LOGIN:
			background.wall_rows = LOGIN_WALL_ROWS
		Phase.LEVELS:
			background.wall_rows = LEVELS_WALL_ROWS
		_:
			background.wall_rows = 1
	background.floor_sprite = Background.DEFAULT_FLOOR if phase == Phase.LOGIN else str(venue.get("floor", Background.DEFAULT_FLOOR))
	login_screen.visible = phase == Phase.LOGIN
	map_screen.visible = phase == Phase.MAP
	level_select.visible = phase == Phase.LEVELS
	result_screen.visible = phase == Phase.RESULT
	pause_screen.visible = phase == Phase.PAUSED
	energy_screen.visible = false
	energy_badge.visible = phase == Phase.MAP or phase == Phase.LEVELS
	energy_badge.position = MapScreen.ENERGY_POS if phase == Phase.MAP else LevelSelectScreen.ENERGY_POS
	if phase == Phase.MAP:
		map_screen.refresh(venues, save)
	elif phase == Phase.LEVELS:
		level_select.refresh(venues, venue_index, save)


func _open_venue(index: int) -> void:
	venue_index = index
	venue = venues[index]
	_set_phase(Phase.LEVELS)


# El jugador quiere jugar un nivel: gasta energía o, si no queda, lo avisa.
func _request_level(index: int) -> void:
	if energy.spend_level():
		_start_level(index)
	else:
		wanted_level = index
		_open_energy(true)


func _open_energy(wants_to_play: bool) -> void:
	energy_screen.open(wants_to_play)
	_prepare_ad()


func _close_energy() -> void:
	energy_screen.visible = false


func _on_energy_play_pressed() -> void:
	_close_energy()
	_request_level(wanted_level)


func _on_ad_pressed() -> void:
	if ads.state == Ads.State.READY:
		ads.show_ad()
	else:
		ads.prepare()


# Deja listo el siguiente anuncio mientras el panel esté abierto y se pueda ver.
func _prepare_ad() -> void:
	if energy_screen.visible and energy.ads_left() > 0 and not energy.is_full():
		ads.prepare()


# Con el panel abierto se puede pasar a poder ver anuncios (al cambiar el día).
func _on_energy_changed() -> void:
	if ads != null and ads.state == Ads.State.IDLE:
		_prepare_ad()


func _on_ad_state_changed(state: int) -> void:
	energy_screen.ad_state = state
	if state == Ads.State.IDLE:
		_prepare_ad()


# Empieza un nivel sin mirar la energía.
func _start_level(index: int) -> void:
	var gameplay := str(venue.get("gameplay", ""))
	if not gameplays.has(gameplay):
		push_error("Escenario '%s' sin jugabilidad: '%s'" % [venue["id"], gameplay])
		return
	_free_level()
	level_index = index
	level = gameplays[gameplay].new()
	level.finished.connect(_on_level_finished)
	level.pause_pressed.connect(_pause)
	add_child(level)
	level.start(venue, venue["levels"][index], index + 1)
	_set_phase(Phase.PLAYING)


func _pause() -> void:
	if phase != Phase.PLAYING:
		return
	level.set_paused(true)
	pause_screen.show_for(str(venue["levels"][level_index]["name"]))
	_set_phase(Phase.PAUSED)


func _resume() -> void:
	level.set_paused(false)
	_set_phase(Phase.PLAYING)


# Botón atrás: cierra el panel de energía si está abierto; si no, pantalla anterior; en el nivel, pausa; en el inicio y el mapa, salir.
func _go_back() -> void:
	if energy_screen.visible:
		_close_energy()
		return
	match phase:
		Phase.LOGIN, Phase.MAP:
			get_tree().quit()
		Phase.LEVELS:
			_set_phase(Phase.MAP)
		Phase.PLAYING:
			_pause()
		Phase.PAUSED:
			_resume()
		Phase.RESULT:
			_set_phase(Phase.LEVELS)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			# Godot 4.7 lo manda dos veces en el mismo fotograma por cada pulsación.
			if Engine.get_process_frames() != last_back_frame:
				last_back_frame = Engine.get_process_frames()
				_go_back()
		NOTIFICATION_APPLICATION_PAUSED:
			_pause()


func _free_level() -> void:
	if level != null:
		level.queue_free()
		level = null


func _on_level_finished(score: int) -> void:
	var levels: Array = venue["levels"]
	var config: Dictionary = levels[level_index]
	var stars := Level.count_stars(config, score)
	save.record(str(venue["id"]), level_index, stars)
	_sync()
	# Si el siguiente sigue cerrado aunque se haya superado este, le faltan estrellas.
	var next := level_index + 1
	var has_next := stars > 0 and next < levels.size()
	var missing := 0
	if has_next and not VenueCatalog.is_level_unlocked(venues, venue_index, next, save):
		has_next = false
		missing = VenueCatalog.stars_needed(venues, venue_index, next) - VenueCatalog.earned_stars(venues, save)
	result_screen.show_result(str(config["name"]), score, stars, has_next, missing)
	_set_phase(Phase.RESULT)


func _process(_delta: float) -> void:
	energy.update()
	if auth != null and login_screen.busy != auth.busy:
		login_screen.busy = auth.busy


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_go_back()
		return
	if not (event is InputEventMouseButton and event.pressed):
		return
	var p: Vector2 = event.position
	if energy_screen.visible:
		energy_screen.handle_tap(p)
		return
	if energy_badge.handle_tap(p):
		return
	match phase:
		Phase.LOGIN:
			login_screen.handle_tap(p)
		Phase.MAP:
			map_screen.handle_tap(p)
		Phase.LEVELS:
			level_select.handle_tap(p)
		Phase.PLAYING:
			level.handle_tap(p)
		Phase.PAUSED:
			pause_screen.handle_tap(p)
		Phase.RESULT:
			result_screen.handle_tap(p)


func _on_google_pressed() -> void:
	auth.sign_in()


func _on_account_pressed() -> void:
	if auth.is_signed_in():
		auth.sign_out()
	_set_phase(Phase.LOGIN)


# Al iniciar sesión se espera a la primera sincronización (o a que falle, p. ej.
# sin conexión) antes de pasar al mapa, para mostrar ya el progreso de la cuenta.
func _on_signed_in(display_name: String) -> void:
	login_screen.status = ""
	map_screen.player_name = display_name
	_use_account_save(auth.uid)
	if phase == Phase.LOGIN:
		_set_loading_account(true)
	_sync()


func _on_signed_out() -> void:
	login_screen.status = ""
	map_screen.player_name = ""
	map_screen.sync_status = ""
	_set_loading_account(false)
	save = SaveData.new()
	save.load_from_disk()
	if phase == Phase.MAP or phase == Phase.LEVELS:
		_set_phase(Phase.LOGIN)


# Pasa al progreso de la cuenta. Si hay progreso de invitado, se suma a esta
# cuenta y se borra, para que no acabe también en otra cuenta.
func _use_account_save(uid: String) -> void:
	var account := SaveData.for_account(uid)
	account.load_from_disk()
	var guest := SaveData.new()
	guest.load_from_disk()
	if guest.has_progress():
		account.merge(guest.progress)
		guest.delete_from_disk()
	save = account


func _sync() -> void:
	if not auth.is_signed_in():
		return
	var uid := auth.uid
	var token: String = await auth.get_valid_id_token()
	if uid != auth.uid:
		return
	if token == "":
		_on_sync_failed("Sin conexión")
		return
	cloud.sync(uid, token, save.progress.duplicate(true))


func _on_synced(uid: String, progress: Dictionary) -> void:
	if uid == auth.uid:
		save.merge(progress)
		map_screen.sync_status = ""
		if phase == Phase.MAP:
			map_screen.refresh(venues, save)
		_finish_loading_account()


func _on_sync_failed(message: String) -> void:
	map_screen.sync_status = "Sin sincronizar: %s" % message
	_finish_loading_account()


func _set_loading_account(value: bool) -> void:
	loading_account = value
	login_screen.loading = value


func _finish_loading_account() -> void:
	if loading_account:
		_set_loading_account(false)
		if phase == Phase.LOGIN:
			_set_phase(Phase.MAP)


func _on_sign_in_failed(message: String) -> void:
	login_screen.status = message
