class_name Cauldron
extends Node2D

# Caldero: con 2 ingredientes dentro empieza a hervir y sale una poción, según
# las recetas del escenario. Si la mezcla no es ninguna receta sale un potingue
# que hay que tirar.

signal brewed
signal spoiled

enum State { FILLING, BREWING, READY, SPOILED }

const CAPACITY := 2
const RECT := Rect2(-32, -28, 64, 56)
const ITEM_POS := Vector2(0, -44)
const BAR := Rect2(-28, 32, 56, 8)
const INGREDIENT_GAP := 28.0
# Color del líquido: agua sola, hirviendo y potingue.
const WATER := "U"
const SPOILED := "A"

# Recetas del escenario: {"id": {"mix": [a, b], "color": letra, ...}}.
var recipes: Dictionary = {}
var brew_time: float = 4.0
var state: int = State.FILLING
var ingredients: Array = []
var potion: String = ""
var timer: float = 0.0


# Receta que sale de mezclar "mix" ("" si no sale ninguna); el orden da igual.
static func find_recipe(all: Dictionary, mix: Array) -> String:
	var wanted := mix.duplicate()
	wanted.sort()
	for id in all:
		var recipe: Array = all[id]["mix"].duplicate()
		recipe.sort()
		if recipe == wanted:
			return id
	return ""


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if state == State.BREWING:
		timer += delta
		if timer >= brew_time:
			if potion == "":
				state = State.SPOILED
				spoiled.emit()
			else:
				state = State.READY
				brewed.emit()
	queue_redraw()


# Echa ingredientes hasta llenarlo; los que echa los quita de "items".
func add(items: Array) -> void:
	while state == State.FILLING and not items.is_empty():
		ingredients.append(items.pop_front())
		if ingredients.size() == CAPACITY:
			potion = find_recipe(recipes, ingredients)
			state = State.BREWING
			timer = 0.0


# Vacía el caldero y devuelve la poción que había.
func take() -> String:
	var result := potion
	ingredients.clear()
	potion = ""
	state = State.FILLING
	return result


func contains_point(p: Vector2) -> bool:
	return RECT.grow(6).has_point(p - position)


func staff_position() -> Vector2:
	return position + Vector2(-52, 0)


func _liquid() -> String:
	if state == State.SPOILED or (state == State.BREWING and potion == ""):
		return SPOILED
	return WATER if state == State.FILLING else str(recipes[potion]["color"])


func _draw() -> void:
	UiDraw.sprite(self, UiDraw.tinted("cauldron", _liquid()), Vector2.ZERO)
	match state:
		State.FILLING, State.BREWING:
			for i in ingredients.size():
				var x := (i - (ingredients.size() - 1) / 2.0) * INGREDIENT_GAP
				UiDraw.sprite(self, SpriteFactory.make(str(ingredients[i])), ITEM_POS + Vector2(x, 0))
			if state == State.BREWING:
				UiDraw.progress_bar(self, BAR, timer / brew_time, SpriteFactory.PALETTE[_liquid()])
		State.READY:
			UiDraw.sprite(self, UiDraw.tinted("flask", _liquid()), ITEM_POS)
		State.SPOILED:
			UiDraw.text(self, Vector2(-50, ITEM_POS.y + 6), "¡Puaj!", UiDraw.SMALL, SpriteFactory.PALETTE["O"], HORIZONTAL_ALIGNMENT_CENTER, 100)
