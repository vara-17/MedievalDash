class_name Groom
extends Staff

# Mozo de cuadra: lleva una cosa cada vez (agua, heno, cepillo), cogida de un
# estante. Al coger otra, deja la que llevaba.

var carrying: String = ""


func _init() -> void:
	sprite_name = "groom"


func _drop_all() -> void:
	carrying = ""


func _draw_carried() -> void:
	if carrying != "":
		UiDraw.sprite(self, SpriteFactory.make(carrying), Vector2(0, -28))
