class_name Shopper
extends ServiceCustomer

# Cliente que espera en un mostrador a que le den lo que quiere, paga y se va.
# Lo usan la panadería y el alquimista. Un bocadillo muestra lo que quiere y,
# si se prepara mezclando cosas, con qué se hace.

# A la izquierda del cliente, para no tapar al del mostrador de arriba.
const BUBBLE := Rect2(-64, -26, 38, 36)
# Alto de más del bocadillo cuando enseña los ingredientes.
const PARTS_HEIGHT := 18.0

# Lo que quiere, y su dibujo.
var item: String = ""
var item_tex: Texture2D
# Dibujos pequeños de los ingredientes (vacío si no hay que mezclar nada).
var part_texs: Array[Texture2D] = []


# Recibe lo que pidió: paga y se va.
func receive() -> void:
	leave(true)


func _hint_text() -> String:
	if state == State.QUEUED:
		return "Elige mostrador" if selected else "Toca: atender"
	return ""


func _draw_extra() -> void:
	if state != State.AT_SPOT or item_tex == null:
		return
	var palette := SpriteFactory.PALETTE
	var r := BUBBLE
	if not part_texs.is_empty():
		r.size.y += PARTS_HEIGHT
	draw_rect(r, palette["K"])
	draw_rect(r.grow(-2), palette["W"])
	UiDraw.sprite(self, item_tex, BUBBLE.get_center())
	# Ingredientes a tamaño x1, uno al lado de otro.
	for i in part_texs.size():
		var part := part_texs[i]
		var size := part.get_size()
		draw_texture_rect(part, Rect2(Vector2(r.position.x + 3 + i * size.x, BUBBLE.end.y - 1), size), false)
