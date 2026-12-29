class_name StableLevel
extends ServiceLevel

# Nivel de establo: cada viajero deja su caballo en una cuadra. El mozo lleva
# al caballo, en orden, lo que va pidiendo (agua, heno, cepillo) y al final
# cobra la suma de los cuidados. Comer y beber lo hace solo el caballo; para
# cepillarlo ("work" en el objeto), el mozo se queda con él.

const GROOM_START := Vector2(400, 200)
# Posición de las cuadras según cuántas hay.
const STALL_LAYOUTS := {
	2: [Vector2(280, 130), Vector2(280, 270)],
	3: [Vector2(240, 130), Vector2(240, 270), Vector2(430, 200)],
	4: [Vector2(240, 130), Vector2(240, 270), Vector2(430, 130), Vector2(430, 270)],
}


func _create_staff() -> Staff:
	return Groom.new()


func _staff_start() -> Vector2:
	return GROOM_START


func _create_spots() -> Array[Spot]:
	var result: Array[Spot] = []
	for pos in STALL_LAYOUTS.get(int(config["stalls"]), STALL_LAYOUTS[3]):
		var s := Stall.new()
		s.position = pos
		result.append(s)
	return result


# Cuidados que necesita algún caballo del nivel, en orden de aparición.
func _rack_items() -> Array:
	var items: Array = []
	for data in config["customers"]:
		for need in data["needs"]:
			if not items.has(need):
				items.append(need)
	return items


func _create_customer(data: Dictionary) -> ServiceCustomer:
	var c := Rider.new()
	c.needs = data["needs"].duplicate()
	c.price = _price_of(c.needs)
	c.spot_patience = float(config["stall_patience"])
	return c


func _price_of(needs: Array) -> int:
	var total := 0
	for need in needs:
		total += int(venue["items"][need]["price"])
	return total


func _take_from_rack(r: Rack) -> bool:
	(staff as Groom).carrying = r.item
	return true


# En la cuadra: darle al caballo lo que pide o cobrar al dueño.
func _serve(c: ServiceCustomer) -> void:
	var rider := c as Rider
	var groom := staff as Groom
	if rider.is_paying():
		rider.pay()
		return
	var need := rider.current_need()
	if need == "" or groom.carrying != need:
		return
	groom.carrying = ""
	var item: Dictionary = venue["items"][need]
	var seconds := float(item["time"])
	rider.give(seconds)
	if item.get("work", false):
		staff.work(seconds, Callable())
		sound.emit("work")
	else:
		sound.emit("serve")


func _on_customer_gone(c: ServiceCustomer, paid: bool) -> void:
	if paid:
		score += (c as Rider).price
