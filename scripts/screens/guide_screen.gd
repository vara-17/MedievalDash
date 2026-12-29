class_name GuideScreen
extends Node2D

# Cartel que explica cómo se juega en un escenario: un dibujo y una frase por
# paso (data/guides.json). Sale solo la primera vez que se juega en cada
# escenario, con el nivel parado, y con el botón "Ayuda" de la pantalla de niveles.

signal closed

const GUIDES_PATH := "res://data/guides.json"
const PANEL := Rect2(50, 14, 540, 332)
const TITLE_Y := 56.0
const ROWS_TOP := 70.0
const ROWS_BOTTOM := 290.0
const ICON_X := 92.0
const TEXT_X := 128.0
const TEXT_WIDTH := 436.0
const BTN_CLOSE := Rect2(250, 296, 140, 34)

var title: String = ""
var steps: Array = []
# Texto del botón: cambia si al cerrar empieza el nivel.
var button_label: String = ""
# Dibujos de los pasos, creados al abrir.
var icons: Array[Texture2D] = []

var _guides: Dictionary = {}


func _ready() -> void:
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var data = JSON.parse_string(FileAccess.get_file_as_string(GUIDES_PATH))
	if data is Dictionary:
		_guides = data
	else:
		push_error("No se pudo leer %s" % GUIDES_PATH)


func has_guide(venue_id: String) -> bool:
	return _guides.has(venue_id)


func open(venue_id: String, venue_name: String, starts_level: bool) -> void:
	title = "%s: cómo se juega" % venue_name
	button_label = "¡A jugar!" if starts_level else "Entendido"
	steps = _guides.get(venue_id, [])
	icons.clear()
	for step in steps:
		var tints := {}
		if step.has("color"):
			tints["X"] = SpriteFactory.PALETTE[str(step["color"])]
		icons.append(SpriteFactory.make(str(step["icon"]), tints))
	visible = true
	queue_redraw()


func handle_tap(p: Vector2) -> void:
	if BTN_CLOSE.has_point(p):
		closed.emit()


func _draw() -> void:
	var palette := SpriteFactory.PALETTE
	var font := ThemeDB.fallback_font
	UiDraw.dim_screen(self)
	UiDraw.parchment(self, PANEL)
	draw_string(font, Vector2(PANEL.position.x, TITLE_Y), title, HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x, UiDraw.LARGE, palette["B"])
	var row_height := (ROWS_BOTTOM - ROWS_TOP) / maxi(steps.size(), 1)
	for i in steps.size():
		var y := ROWS_TOP + row_height * (i + 0.5)
		var icon_rect := SpriteFactory.rect_centered(icons[i], Vector2(ICON_X, y))
		draw_texture_rect(icons[i], icon_rect, false)
		if steps[i].get("broken", false):
			ArmoryCustomer.draw_crack(self, icon_rect)
		var text := str(steps[i]["text"])
		var height := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, TEXT_WIDTH, UiDraw.SMALL).y
		var baseline := y - height / 2.0 + font.get_ascent(UiDraw.SMALL)
		draw_multiline_string(font, Vector2(TEXT_X, roundf(baseline)), text, HORIZONTAL_ALIGNMENT_LEFT, TEXT_WIDTH, UiDraw.SMALL, -1, palette["K"])
	UiDraw.wood_button(self, BTN_CLOSE, button_label)
