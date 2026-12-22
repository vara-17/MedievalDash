class_name Baker
extends Staff

# Panadero: lleva una cosa cada vez, masa cruda o ya horneada.

var carry_item: String = ""
var carry_raw: bool = false


func _init() -> void:
	sprite_name = "baker"


func is_empty_handed() -> bool:
	return carry_item == ""


func carry(item: String, raw: bool) -> void:
	carry_item = item
	carry_raw = raw


func _drop_all() -> void:
	carry("", false)


func _draw_carried() -> void:
	if carry_item != "":
		UiDraw.sprite(self, SpriteFactory.make(Oven.sprite_for(carry_item, carry_raw)), Vector2(0, -28))
