class_name EnergyScreen
extends Node2D

# Pergamino de energía, encima de cualquier pantalla: cuánta queda, cuándo llega
# el siguiente punto y el botón de ver un anuncio para conseguir más. Se abre al
# tocar el marcador de energía o al querer jugar un nivel sin energía; en ese
# caso avisa, y cuando ya hay energía deja jugarlo.

signal ad_pressed
signal play_pressed
signal close_pressed

const PANEL := Rect2(150, 48, 340, 264)
const ICONS_Y := 122.0
const ICON_GAP := 22.0
const BTN_AD := Rect2(200, 184, 240, 36)
const AD_NOTE_Y := 238.0
const BTN_CLOSE := Rect2(260, 256, 120, 36)
# Con un nivel esperando, dos botones ("Jugar" apagado hasta que haya energía).
const BTN_CLOSE_LEFT := Rect2(190, 256, 120, 36)
const BTN_PLAY := Rect2(330, 256, 120, 36)

var energy: Energy
# Estado del anuncio (Ads.State).
var ad_state: int = Ads.State.IDLE:
	set(value):
		ad_state = value
		queue_redraw()
# Si se ha abierto al querer jugar un nivel sin energía.
var wants_to_play: bool = false


func _ready() -> void:
	z_index = 2


func setup(new_energy: Energy) -> void:
	energy = new_energy
	energy.changed.connect(queue_redraw)


func open(new_wants_to_play: bool) -> void:
	wants_to_play = new_wants_to_play
	visible = true
	queue_redraw()


func handle_tap(p: Vector2) -> void:
	if BTN_AD.has_point(p) and _can_watch():
		ad_pressed.emit()
	elif _can_play() and BTN_PLAY.has_point(p):
		play_pressed.emit()
	elif (BTN_CLOSE_LEFT if wants_to_play else BTN_CLOSE).has_point(p):
		close_pressed.emit()


func _can_play() -> bool:
	return wants_to_play and energy.can_play()


# Si falló, tocar el botón lo vuelve a intentar.
func _can_watch() -> bool:
	return _ad_allowed() and (ad_state == Ads.State.READY or ad_state == Ads.State.FAILED)


func _ad_allowed() -> bool:
	return energy.ads_left() > 0 and not energy.is_full()


func _draw() -> void:
	var palette := SpriteFactory.PALETTE
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0, 0, 0, 0.6))
	UiDraw.parchment(self, PANEL)
	var empty := not energy.can_play()
	_line(92, "¡Sin energía!" if empty else "Energía", UiDraw.LARGE, palette["R"] if empty else palette["B"])
	for i in energy.max_points:
		var x := PANEL.get_center().x + (i - (energy.max_points - 1) / 2.0) * ICON_GAP
		UiDraw.sprite(self, UiDraw.tinted("energy_small", "Y" if i < energy.points else "A"), Vector2(x, ICONS_Y))
	_line(152, _status_text(), UiDraw.SMALL, palette["D"])
	if not energy.is_full():
		_line(170, "Siguiente punto en %s" % UiDraw.clock(energy.seconds_to_next()), UiDraw.SMALL, palette["B"])
	UiDraw.wood_button(self, BTN_AD, _ad_text(), UiDraw.MEDIUM, _can_watch())
	_line(AD_NOTE_Y, _ad_note(), UiDraw.SMALL, palette["D"])
	if wants_to_play:
		UiDraw.wood_button(self, BTN_CLOSE_LEFT, "Cerrar")
		UiDraw.wood_button(self, BTN_PLAY, "Jugar", UiDraw.MEDIUM, _can_play())
	else:
		UiDraw.wood_button(self, BTN_CLOSE, "Cerrar")


func _line(y: float, value: String, size: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(PANEL.position.x, y), value, HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x, size, color)


func _status_text() -> String:
	if not energy.can_play():
		return "No te queda energía para jugar"
	if energy.is_full():
		return "La tienes llena. Cada nivel gasta %d" % energy.level_cost
	return "Tienes %d de %d. Cada nivel gasta %d" % [energy.points, energy.max_points, energy.level_cost]


func _ad_text() -> String:
	if _ad_allowed():
		match ad_state:
			Ads.State.IDLE, Ads.State.LOADING:
				return "Buscando anuncio..."
			Ads.State.SHOWING:
				return "Viendo anuncio..."
			Ads.State.FAILED:
				return "Reintentar anuncio"
	return "Ver anuncio: +%d" % (energy.points_from_ad() if _ad_allowed() else energy.ad_points)


func _ad_note() -> String:
	var left := energy.ads_left()
	if left == 0:
		return "Hoy ya has visto los %d anuncios" % energy.ads_per_day
	if energy.is_full():
		return "Gasta energía para poder ver anuncios"
	if ad_state == Ads.State.FAILED:
		return "Ahora no hay anuncios. Prueba en un rato"
	return "Te queda 1 anuncio hoy" if left == 1 else "Te quedan %d anuncios hoy" % left
