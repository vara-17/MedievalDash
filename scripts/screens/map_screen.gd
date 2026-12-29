class_name MapScreen
extends Node2D

# Mapa del reino: un edificio por escenario (taberna, armería...), unidos por un
# camino. Cada escenario se abre con las estrellas que pide su primer nivel
# (VenueCatalog). Arriba, las estrellas conseguidas en total.
# Al tocar un escenario disponible emite venue_pressed con su índice.
# Arriba a la derecha muestra quién juega y el botón de sesión (account_pressed).

signal venue_pressed(index: int)
signal account_pressed

const TOP_BAR_HEIGHT := 40.0
const TOTAL_STAR_POS := Vector2(80, 20)
# Dónde van el marcador de energía y los botones de sonido, que pone node_2d.gd.
const ENERGY_POS := Vector2(184, 1)
const SOUND_POS := Vector2(556, 322)
const NAME_WIDTH := 172.0
const BTN_ACCOUNT := Rect2(470, 6, 160, 28)
const CARD_SIZE := Vector2(130, 46)
const CARD_OFFSET := Vector2(-65, 30)
const PLAQUE_SIZE := Vector2(36, 36)
const PLAQUE_OFFSET := Vector2(26, -46)
const HIT_RECT := Rect2(-65, -48, 130, 124)
const LOCKED_TINT := Color(0.45, 0.45, 0.5)
const ROAD_STEP := 12.0
const ROAD_BEND := 24.0
const TREES := [
	Vector2(158, 72), Vector2(322, 70), Vector2(484, 74), Vector2(30, 222),
	Vector2(52, 300), Vector2(612, 226), Vector2(574, 276), Vector2(240, 342),
	Vector2(400, 342), Vector2(22, 344),
	# Fuera del área de juego: solo se ven en pantallas alargadas.
	Vector2(-44, 120), Vector2(-70, 262), Vector2(686, 140), Vector2(706, 286),
]
# Matas de hierba, repartidas también por lo que se ve en pantallas alargadas.
const TUFT_AREA := Rect2(-200, 46, 1040, 400)
const TUFT_COUNT := 150
const TUFT_SEED := 7

var venues: Array = []
var save: SaveData
# Texturas creadas una vez; si se crean dentro de _draw se liberan antes de pintarse.
var house_texs: Dictionary = {}
var tree_tex: Texture2D
var icon_texs: Dictionary = {}
var tufts: Array[Vector2] = []
# Nombre de quien juega ("" si es invitado) y error de sincronización, si lo hay.
var player_name: String = "":
	set(value):
		player_name = value
		queue_redraw()
var sync_status: String = "":
	set(value):
		sync_status = value
		queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tree_tex = SpriteFactory.make("tree")
	var rng := RandomNumberGenerator.new()
	rng.seed = TUFT_SEED
	for i in TUFT_COUNT:
		tufts.append(TUFT_AREA.position + TUFT_AREA.size * Vector2(rng.randf(), rng.randf()))


# Se llama al entrar en el mapa, para reflejar el progreso actual.
func refresh(new_venues: Array, new_save: SaveData) -> void:
	venues = new_venues
	save = new_save
	queue_redraw()


func is_unlocked(index: int) -> bool:
	return VenueCatalog.is_unlocked(venues, index, save)


func handle_tap(p: Vector2) -> void:
	if BTN_ACCOUNT.has_point(p):
		account_pressed.emit()
		return
	for i in venues.size():
		var rect := Rect2(HIT_RECT.position + _venue_pos(i), HIT_RECT.size)
		if rect.has_point(p) and is_unlocked(i) and not venues[i]["levels"].is_empty():
			venue_pressed.emit(i)
			return


func _venue_pos(index: int) -> Vector2:
	var pos: Array = venues[index]["map_pos"]
	return Vector2(pos[0], pos[1])


func _draw() -> void:
	if save == null:
		return
	var palette := SpriteFactory.PALETTE
	draw_rect(UiDraw.screen_rect(self), palette["G"])
	for t in tufts:
		draw_rect(Rect2(t, Vector2(2, 2)), palette["N"])
		draw_rect(Rect2(t + Vector2(3, -2), Vector2(2, 4)), palette["N"])
	for i in range(1, venues.size()):
		_draw_road(_venue_pos(i - 1), _venue_pos(i))
	for pos in TREES:
		draw_texture_rect(tree_tex, SpriteFactory.rect_centered(tree_tex, pos), false)
	for i in venues.size():
		_draw_venue(i)
	_draw_top_bar()


func _draw_top_bar() -> void:
	var palette := SpriteFactory.PALETTE
	var font := ThemeDB.fallback_font
	var bar := UiDraw.screen_rect(self)
	bar.end.y = TOP_BAR_HEIGHT
	draw_rect(bar, palette["D"])
	draw_rect(Rect2(bar.position.x, TOP_BAR_HEIGHT - 3, bar.size.x, 3), palette["K"])
	draw_string(font, Vector2(14, 27), "Mapa", HORIZONTAL_ALIGNMENT_LEFT, -1, UiDraw.MEDIUM, palette["Y"])
	UiDraw.small_star(self, TOTAL_STAR_POS, true)
	var total := "%d/%d" % [VenueCatalog.earned_stars(venues, save), VenueCatalog.max_stars(venues)]
	UiDraw.text(self, TOTAL_STAR_POS + Vector2(12, 7), total, UiDraw.MEDIUM, palette["W"])
	_draw_account(font)


func _draw_account(font: Font) -> void:
	var who := player_name if player_name != "" else "Invitado"
	var label := "Cerrar sesión" if player_name != "" else "Iniciar sesión"
	UiDraw.text(self, Vector2(BTN_ACCOUNT.position.x - NAME_WIDTH - 8, BTN_ACCOUNT.position.y + 19), who, UiDraw.SMALL, SpriteFactory.PALETTE["W"], HORIZONTAL_ALIGNMENT_RIGHT, NAME_WIDTH)
	UiDraw.wood_button(self, BTN_ACCOUNT, label)
	if sync_status != "":
		UiDraw.text(self, BTN_ACCOUNT.end + Vector2(-300, 16), sync_status, UiDraw.SMALL, SpriteFactory.PALETTE["O"], HORIZONTAL_ALIGNMENT_RIGHT, 300)


# Camino de tierra con una curva suave entre dos escenarios.
func _draw_road(from: Vector2, to: Vector2) -> void:
	var palette := SpriteFactory.PALETTE
	var mid := (from + to) / 2.0 + (to - from).orthogonal().normalized() * ROAD_BEND
	var steps := ceili(from.distance_to(to) / ROAD_STEP)
	for s in steps + 1:
		var t := s / float(steps)
		var p := from.lerp(mid, t).lerp(mid.lerp(to, t), t)
		draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), palette["B"])
		draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), palette["L"])


func _draw_venue(index: int) -> void:
	var palette := SpriteFactory.PALETTE
	var font := ThemeDB.fallback_font
	var venue: Dictionary = venues[index]
	var pos := _venue_pos(index)
	var unlocked := is_unlocked(index)
	var tint := Color.WHITE if unlocked else LOCKED_TINT
	var text_color: Color = palette["K"] if unlocked else palette["Z"]
	var roof := str(venue["roof"])
	if not house_texs.has(roof):
		house_texs[roof] = SpriteFactory.make("house", {"X": palette[roof]})
	var house: Texture2D = house_texs[roof]
	draw_texture_rect(house, SpriteFactory.rect_centered(house, pos), false, tint)
	var plaque := Rect2(pos + PLAQUE_OFFSET, PLAQUE_SIZE)
	draw_rect(plaque, palette["K"])
	draw_rect(plaque.grow(-2), palette["W"] * tint)
	var icon := _icon(str(venue["icon"]))
	if icon != null:
		draw_texture_rect(icon, SpriteFactory.rect_centered(icon, plaque.get_center()), false, tint)
	var card := Rect2(pos + CARD_OFFSET, CARD_SIZE)
	draw_rect(card, palette["K"])
	draw_rect(card.grow(-2), palette["L"] * tint)
	draw_string(font, card.position + Vector2(0, 21), str(venue["name"]), HORIZONTAL_ALIGNMENT_CENTER, card.size.x, UiDraw.MEDIUM, text_color)
	var level_count: int = venue["levels"].size()
	if unlocked and level_count == 0:
		draw_string(font, card.position + Vector2(0, 37), "Próximamente", HORIZONTAL_ALIGNMENT_CENTER, card.size.x, UiDraw.SMALL, palette["D"])
		return
	# Abierto: estrellas del escenario. Cerrado: estrellas que hacen falta en total.
	var stars := "%d/%d" % [save.total_stars(str(venue["id"])), level_count * VenueCatalog.STARS_PER_LEVEL]
	if not unlocked:
		stars = "Necesitas %d" % VenueCatalog.stars_needed(venues, index, 0)
	var text_w := font.get_string_size(stars, HORIZONTAL_ALIGNMENT_LEFT, -1, UiDraw.SMALL).x
	var center := card.position + Vector2((card.size.x - text_w - 14) / 2.0 + 6, 33)
	UiDraw.small_star(self, center, unlocked)
	draw_string(font, center + Vector2(12, 4), stars, HORIZONTAL_ALIGNMENT_LEFT, -1, UiDraw.SMALL, text_color)


func _icon(sprite_name: String) -> Texture2D:
	if not icon_texs.has(sprite_name):
		icon_texs[sprite_name] = SpriteFactory.make(sprite_name, {"X": SpriteFactory.PALETTE["Y"]})
	return icon_texs[sprite_name]
