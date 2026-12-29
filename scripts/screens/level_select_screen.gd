class_name LevelSelectScreen
extends Node2D

# Niveles de un escenario, con las estrellas conseguidas, sobre el fondo del
# local, en filas de 5 centradas. Cada nivel muestra su dificultad
# ("difficulty" en venues.json). Los cerrados enseñan las estrellas totales que
# piden, o un candado solo si ya se tienen y falta superar el nivel anterior.

signal back_pressed
signal level_pressed(index: int)
signal guide_pressed

const BTN_BACK := Rect2(8, 8, 90, 30)
const BTN_GUIDE := Rect2(8, 46, 90, 36)
const SIGN := Rect2(110, 8, 420, 76)
const TOTAL_BOARD := Rect2(536, 8, 96, 30)
# Dónde va el marcador de energía, que pone node_2d.gd.
const ENERGY_POS := Vector2(536, 46)
const COLUMNS := 5
const BTN_SIZE := Vector2(122, 82)
const GAP := 5.0
const TOP := 92.0
const SCREEN_WIDTH := 640.0
const PADDING := 5.0
const STAR_GAP := 15.0
# Altura de la última línea de cada tarjeta (dificultad y estrellas).
const FOOT_Y := 70.0
# Nombre y color de cada dificultad.
const DIFFICULTIES := {
	"easy": ["Fácil", "N"],
	"medium": ["Normal", "Y"],
	"hard": ["Difícil", "O"],
	"extreme": ["Extremo", "R"],
}

var venues: Array = []
var venue_index: int = 0
var venue: Dictionary = {}
var save: SaveData


# Se llama al entrar en la pantalla, con el escenario elegido y el progreso actual.
func refresh(new_venues: Array, new_venue_index: int, new_save: SaveData) -> void:
	venues = new_venues
	venue_index = new_venue_index
	venue = venues[venue_index]
	save = new_save
	queue_redraw()


func handle_tap(p: Vector2) -> void:
	if BTN_BACK.has_point(p):
		back_pressed.emit()
		return
	if BTN_GUIDE.has_point(p):
		guide_pressed.emit()
		return
	for i in venue["levels"].size():
		if _button_rect(i).has_point(p) and VenueCatalog.is_level_unlocked(venues, venue_index, i, save):
			level_pressed.emit(i)
			return


func _button_rect(i: int) -> Rect2:
	var col := i % COLUMNS
	var row := floori(i / float(COLUMNS))
	var in_row := mini(COLUMNS, venue["levels"].size() - row * COLUMNS)
	var row_width := in_row * BTN_SIZE.x + (in_row - 1) * GAP
	var left := (SCREEN_WIDTH - row_width) / 2.0
	return Rect2(Vector2(left + col * (BTN_SIZE.x + GAP), TOP + row * (BTN_SIZE.y + GAP)), BTN_SIZE)


func _draw() -> void:
	if save == null:
		return
	var palette := SpriteFactory.PALETTE
	var levels: Array = venue["levels"]
	UiDraw.board(self, SIGN)
	UiDraw.text(self, Vector2(SIGN.position.x, 48), str(venue["name"]), UiDraw.HUGE, palette["Y"], HORIZONTAL_ALIGNMENT_CENTER, SIGN.size.x)
	UiDraw.text(self, Vector2(SIGN.position.x, 73), "%s · Elige un nivel" % venue["goal"], UiDraw.SMALL, palette["W"], HORIZONTAL_ALIGNMENT_CENTER, SIGN.size.x)
	UiDraw.wood_button(self, BTN_BACK, "‹ Mapa")
	UiDraw.wood_button(self, BTN_GUIDE, "Ayuda")
	UiDraw.board(self, TOTAL_BOARD)
	UiDraw.small_star(self, TOTAL_BOARD.position + Vector2(18, 15), true)
	UiDraw.text(self, TOTAL_BOARD.position + Vector2(32, 22), str(VenueCatalog.earned_stars(venues, save)), UiDraw.MEDIUM, palette["W"])
	for i in levels.size():
		_draw_level_card(i, levels[i])


func _draw_level_card(index: int, level: Dictionary) -> void:
	var palette := SpriteFactory.PALETTE
	var r := _button_rect(index)
	var unlocked := VenueCatalog.is_level_unlocked(venues, venue_index, index, save)
	UiDraw.board(self, r, not unlocked)
	var text_color: Color = palette["W"] if unlocked else palette["A"]
	UiDraw.text(self, r.position + Vector2(0, 25), "Nivel %d" % (index + 1), UiDraw.MEDIUM, text_color, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	UiDraw.text(self, r.position + Vector2(0, 45), str(level["name"]), UiDraw.SMALL, text_color, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var difficulty: Array = DIFFICULTIES.get(str(level.get("difficulty", "easy")), DIFFICULTIES["easy"])
	var foot := r.position + Vector2(PADDING, FOOT_Y)
	UiDraw.text(self, foot, str(difficulty[0]), UiDraw.SMALL, palette[difficulty[1]])
	var right := r.position + Vector2(r.size.x - PADDING, FOOT_Y)
	if unlocked:
		var earned := save.get_stars(str(venue["id"]), index)
		for s in 3:
			UiDraw.small_star(self, right + Vector2((s - 2) * STAR_GAP - 7, -5), s < earned)
		return
	var needed := VenueCatalog.stars_needed(venues, venue_index, index)
	if VenueCatalog.earned_stars(venues, save) >= needed:
		UiDraw.sprite(self, SpriteFactory.make("lock"), right + Vector2(-14, -8))
		return
	UiDraw.small_star(self, right + Vector2(-36, -5), true)
	UiDraw.text(self, right + Vector2(-28, 0), str(needed), UiDraw.SMALL, palette["W"], HORIZONTAL_ALIGNMENT_RIGHT, 28)
