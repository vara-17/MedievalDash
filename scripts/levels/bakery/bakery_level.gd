class_name BakeryLevel
extends ServiceLevel

# Nivel de panadería: los clientes esperan en un mostrador. El panadero coge
# masa del estante, la mete en un horno libre, la saca cuando está hecha (antes
# de que se queme) y se la da a quien la haya pedido. Lo horneado no es de nadie
# en concreto, así que se puede adelantar trabajo. Precios en el escenario.

const BAKER_START := Vector2(340, 200)
const OVEN_X := 440.0
const OVEN_ROWS := {1: [185], 2: [125, 255], 3: [95, 190, 285]}

var ovens: Array[Oven] = []


func _create_staff() -> Staff:
	return Baker.new()


func _staff_start() -> Vector2:
	return BAKER_START


func _create_spots() -> Array[Spot]:
	return Counter.create_column(int(config["counters"]))


# Masas del nivel: las de los productos que pide algún cliente, en orden.
func _rack_items() -> Array:
	var items: Array = []
	for data in config["customers"]:
		var raw := Oven.sprite_for(str(data["item"]), true)
		if not items.has(raw):
			items.append(raw)
	return items


func _rack_label(item: String) -> String:
	return super(item.trim_suffix(Oven.RAW_SUFFIX))


func _setup_stations() -> void:
	for y in OVEN_ROWS[clampi(int(config["ovens"]), 1, OVEN_ROWS.size())]:
		var o := Oven.new()
		o.position = Vector2(OVEN_X, y)
		o.bake_time = float(config["bake_time"])
		o.burn_time = float(config["burn_time"])
		o.baked.connect(sound.emit.bind("ready"))
		o.burned.connect(sound.emit.bind("burnt"))
		add_child(o)
		ovens.append(o)


func _teardown_stations() -> void:
	for o in ovens:
		o.queue_free()
	ovens.clear()


func _create_customer(data: Dictionary) -> ServiceCustomer:
	var c := Shopper.new()
	c.item = str(data["item"])
	c.item_tex = SpriteFactory.make(c.item)
	c.spot_patience = float(config["counter_patience"])
	return c


func _tap_station(p: Vector2) -> bool:
	for o in ovens:
		if o.contains_point(p):
			staff.add_action(o.staff_position(), _use_oven.bind(o))
			return true
	return false


# Coge masa; si llevaba otra cosa, la tira.
func _take_from_rack(r: Rack) -> bool:
	(staff as Baker).carry(r.item.trim_suffix(Oven.RAW_SUFFIX), true)
	return true


# Vacío: mete la masa. Listo: saca el producto y, si traía masa, la deja dentro.
# Quemado: lo limpia, que lleva un rato.
func _use_oven(o: Oven) -> void:
	var baker := staff as Baker
	match o.state:
		Oven.State.EMPTY:
			if baker.carry_raw:
				o.put(baker.carry_item)
				baker.carry("", false)
				sound.emit("serve")
		Oven.State.READY:
			if baker.carry_raw:
				var dough := baker.carry_item
				baker.carry(o.take(), false)
				o.put(dough)
				sound.emit("pickup")
			elif baker.is_empty_handed():
				baker.carry(o.take(), false)
				sound.emit("pickup")
		Oven.State.BURNT:
			staff.work(float(venue["clean_time"]), o.take)
			sound.emit("work")


func _serve(c: ServiceCustomer) -> void:
	var shopper := c as Shopper
	var baker := staff as Baker
	if not baker.carry_raw and baker.carry_item == shopper.item:
		baker.carry("", false)
		score += int(venue["items"][shopper.item]["price"])
		shopper.receive()
