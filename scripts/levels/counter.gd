class_name Counter
extends Spot

# Mostrador (armería, panadería, alquimista): el cliente espera a la izquierda y
# quien atiende, a la derecha. Van en columna; en cada nivel hay de 2 a 4.

const COLUMN_X := 252.0
const ROWS := {2: [140, 260], 3: [110, 200, 290], 4: [75, 155, 235, 315]}


static func create_column(count: int) -> Array[Spot]:
	var result: Array[Spot] = []
	for y in ROWS.get(count, ROWS[3]):
		var c := Counter.new()
		c.position = Vector2(COLUMN_X, y)
		result.append(c)
	return result


func _init() -> void:
	size = Vector2(28, 56)


func customer_position() -> Vector2:
	return position + Vector2(-42, 0)


func staff_position() -> Vector2:
	return position + Vector2(40, 0)


func _draw() -> void:
	var palette := SpriteFactory.PALETTE
	var r := Rect2(-size / 2.0, size)
	draw_rect(r, palette["K"])
	draw_rect(r.grow(-2), palette["B"])
	draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(size.x - 4, 6)), palette["L"])
	draw_rect(Rect2(r.position + Vector2(2, size.y - 6), Vector2(size.x - 4, 4)), palette["D"])
