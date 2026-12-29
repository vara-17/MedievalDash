class_name Background
extends Node2D

# Fondo del local: pared de piedra arriba, zócalo y suelo (madera por defecto).
# Llena toda la pantalla. En los niveles, lo que sobra a los lados del área de
# juego en pantallas alargadas son las paredes laterales del local. Se dibuja
# una sola vez (y al cambiar el tamaño de la ventana), detrás del resto.

const DEFAULT_FLOOR := "floor_wood"
const PLAY_SIZE := Vector2(640, 360)
const SIDE_TINT := Color(0.5, 0.5, 0.58)
const SIDE_EDGE := 4.0

# Filas de pared de piedra (32 px cada una): 1 en los niveles, más en la portada.
var wall_rows: int = 1:
	set(value):
		wall_rows = value
		queue_redraw()

# Paredes a los lados del área de juego.
var side_walls: bool = false:
	set(value):
		side_walls = value
		queue_redraw()

# Sprite del suelo; cada escenario puede tener el suyo ("floor" en venues.json).
var floor_sprite: String = DEFAULT_FLOOR:
	set(value):
		floor_sprite = value
		floor_tex = SpriteFactory.make(value)
		queue_redraw()

var floor_tex: Texture2D
var wall_tex: Texture2D
var base_tex: Texture2D


func _ready() -> void:
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	floor_tex = SpriteFactory.make(floor_sprite)
	wall_tex = SpriteFactory.make("wall_stone")
	base_tex = SpriteFactory.make("wall_base")


func _draw() -> void:
	var screen := UiDraw.screen_rect(self)
	var wall_height := wall_tex.get_height() * SpriteFactory.SCALE * wall_rows
	var base_height := base_tex.get_height() * SpriteFactory.SCALE
	_tile(wall_tex, Rect2(screen.position, Vector2(screen.size.x, wall_height - screen.position.y)))
	_tile(floor_tex, Rect2(screen.position.x, wall_height + base_height, screen.size.x, screen.end.y - wall_height - base_height), wall_height + base_height)
	_tile(base_tex, Rect2(screen.position.x, wall_height, screen.size.x, base_height), wall_height)
	if side_walls and screen.position.x < 0.0:
		_draw_side(Rect2(screen.position, Vector2(-screen.position.x, screen.size.y)), -SIDE_EDGE)
		_draw_side(Rect2(PLAY_SIZE.x, screen.position.y, screen.end.x - PLAY_SIZE.x, screen.size.y), PLAY_SIZE.x)


# Pared lateral, más oscura, con el canto del lado del local en "edge_x".
func _draw_side(r: Rect2, edge_x: float) -> void:
	_tile(wall_tex, r, 0.0, SIDE_TINT)
	draw_rect(Rect2(edge_x, r.position.y, SIDE_EDGE, r.size.y), SpriteFactory.PALETTE["K"])


# Llena "area" repitiendo la textura, alineada con x = 0 e y = "from_y" para que
# el dibujo no cambie según el tamaño de la pantalla. Lo que sobresale por los
# lados queda fuera de la pantalla o lo tapa lo siguiente.
func _tile(tex: Texture2D, area: Rect2, from_y: float = 0.0, tint: Color = Color.WHITE) -> void:
	var size := tex.get_size() * SpriteFactory.SCALE
	var y := from_y + floorf((area.position.y - from_y) / size.y) * size.y
	while y < area.end.y:
		var x := floorf(area.position.x / size.x) * size.x
		while x < area.end.x:
			var tile := Rect2(Vector2(x, y), size)
			var part := tile.intersection(area)
			draw_texture_rect_region(tex, part, Rect2((part.position - tile.position) / SpriteFactory.SCALE, part.size / SpriteFactory.SCALE), tint)
			x += size.x
		y += size.y
