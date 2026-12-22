class_name Stall
extends Spot

# Cuadra del establo: el caballo dentro, con la manta del color de su dueño, que
# espera a la izquierda. El mozo atiende desde la derecha.

const SIDE_GAP := 20.0

# Caballo del cliente actual, creado al llegar.
var horse_tex: Texture2D
var horse_for: ServiceCustomer = null


func _init() -> void:
	size = Vector2(68, 56)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func customer_position() -> Vector2:
	return position + Vector2(-size.x / 2.0 - SIDE_GAP, 0)


func staff_position() -> Vector2:
	return position + Vector2(size.x / 2.0 + SIDE_GAP, 0)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var palette := SpriteFactory.PALETTE
	var r := Rect2(-size / 2.0, size)
	draw_rect(r, palette["K"])
	draw_rect(r.grow(-2), palette["B"])
	draw_rect(r.grow(-6), palette["D"])
	# Paja en el suelo de la cuadra.
	draw_rect(Rect2(r.position + Vector2(6, size.y - 14), Vector2(size.x - 12, 8)), palette["L"])
	var owner_here := customer != null and customer.state == ServiceCustomer.State.AT_SPOT
	if owner_here:
		if horse_for != customer:
			horse_for = customer
			horse_tex = SpriteFactory.make("horse", {"X": customer.color})
		UiDraw.sprite(self, horse_tex, Vector2(0, -2))
	# Travesaño de delante.
	draw_rect(Rect2(r.position + Vector2(0, size.y - 8), Vector2(size.x, 6)), palette["K"])
	draw_rect(Rect2(r.position + Vector2(2, size.y - 7), Vector2(size.x - 4, 4)), palette["L"])
