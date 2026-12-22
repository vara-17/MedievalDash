class_name Alchemist
extends Staff

# Alquimista: lleva hasta 2 ingredientes a la vez, o una poción terminada.

const MAX_INGREDIENTS := 2
const CARRY_Y := -28.0
const INGREDIENT_GAP := 28.0

var ingredients: Array = []
# Poción que lleva ("" si ninguna) y su dibujo.
var potion: String = ""
var potion_tex: Texture2D


func _init() -> void:
	sprite_name = "alchemist"


func carry_potion(recipe: String, tex_potion: Texture2D) -> void:
	potion = recipe
	potion_tex = tex_potion


# Coge un ingrediente. Suelta la poción si llevaba una; si ya llevaba 2
# ingredientes, suelta el que cogió antes.
func add_ingredient(item: String) -> void:
	carry_potion("", null)
	if ingredients.size() >= MAX_INGREDIENTS:
		ingredients.pop_front()
	ingredients.append(item)


func _drop_all() -> void:
	ingredients.clear()
	carry_potion("", null)


func _draw_carried() -> void:
	if potion_tex != null:
		UiDraw.sprite(self, potion_tex, Vector2(0, CARRY_Y))
	for i in ingredients.size():
		var x := (i - (ingredients.size() - 1) / 2.0) * INGREDIENT_GAP
		UiDraw.sprite(self, SpriteFactory.make(str(ingredients[i])), Vector2(x, CARRY_Y))
