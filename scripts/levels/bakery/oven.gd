class_name Oven
extends Node2D

# Horno: hornea una masa cada vez. Al estar lista aguanta un rato
# ("burn_time"); si no se saca a tiempo se quema y hay que limpiarlo.

signal baked
signal burned

enum State { EMPTY, BAKING, READY, BURNT }

const RECT := Rect2(-32, -32, 64, 64)
const ITEM_POS := Vector2(0, -44)
const BAR := Rect2(-28, 34, 56, 8)
const RAW_SUFFIX := "_raw"

var bake_time: float = 5.0
var burn_time: float = 10.0
var state: int = State.EMPTY
var item: String = ""
var timer: float = 0.0


# Dibujo de un producto, en masa o ya horneado.
static func sprite_for(product: String, raw: bool) -> String:
	return product + RAW_SUFFIX if raw else product


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	match state:
		State.BAKING:
			timer += delta
			if timer >= bake_time:
				state = State.READY
				timer = 0.0
				baked.emit()
		State.READY:
			timer += delta
			if timer >= burn_time:
				state = State.BURNT
				burned.emit()
	queue_redraw()


func put(product: String) -> void:
	item = product
	state = State.BAKING
	timer = 0.0


# Vacía el horno y devuelve lo que había dentro.
func take() -> String:
	var product := item
	item = ""
	state = State.EMPTY
	return product


func contains_point(p: Vector2) -> bool:
	return RECT.grow(6).has_point(p - position)


func staff_position() -> Vector2:
	return position + Vector2(-52, 0)


func _draw() -> void:
	var palette := SpriteFactory.PALETTE
	UiDraw.sprite(self, SpriteFactory.make("oven_lit" if state == State.BAKING else "oven"), Vector2.ZERO)
	match state:
		State.BAKING:
			UiDraw.sprite(self, SpriteFactory.make(sprite_for(item, true)), ITEM_POS)
			UiDraw.progress_bar(self, BAR, timer / bake_time, palette["O"])
		State.READY:
			# La barra se vacía: lo que queda hasta que se queme.
			var left := 1.0 - timer / burn_time
			UiDraw.sprite(self, SpriteFactory.make(item), ITEM_POS)
			UiDraw.progress_bar(self, BAR, left, palette["N"] if left > 0.4 else palette["R"])
		State.BURNT:
			UiDraw.sprite(self, SpriteFactory.make("burnt"), ITEM_POS)
