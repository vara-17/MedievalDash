class_name AlchemyLevel
extends ServiceLevel

# Nivel del alquimista: los clientes piden pociones en un mostrador. Cada poción
# sale de mezclar 2 ingredientes en un caldero ("recipes" en el escenario). El
# alquimista coge los ingredientes de los estantes (hasta 2 a la vez), los echa
# al caldero, espera a que hierva y entrega la poción a quien la haya pedido.

const ALCHEMIST_START := Vector2(340, 200)
const CAULDRON_X := 440.0
const CAULDRON_ROWS := {1: [185], 2: [125, 255], 3: [95, 190, 285]}

var cauldrons: Array[Cauldron] = []


func _create_staff() -> Staff:
	return Alchemist.new()


func _staff_start() -> Vector2:
	return ALCHEMIST_START


func _create_spots() -> Array[Spot]:
	return Counter.create_column(int(config["counters"]))


# Ingredientes de las pociones que se piden en este nivel.
func _rack_items() -> Array:
	var items: Array = []
	for data in config["customers"]:
		for ingredient in venue["recipes"][data["item"]]["mix"]:
			if not items.has(ingredient):
				items.append(ingredient)
	return items


func _setup_stations() -> void:
	for y in CAULDRON_ROWS[clampi(int(config["cauldrons"]), 1, CAULDRON_ROWS.size())]:
		var c := Cauldron.new()
		c.position = Vector2(CAULDRON_X, y)
		c.recipes = venue["recipes"]
		c.brew_time = float(config["brew_time"])
		c.brewed.connect(sound.emit.bind("ready"))
		c.spoiled.connect(sound.emit.bind("burnt"))
		add_child(c)
		cauldrons.append(c)


func _teardown_stations() -> void:
	for c in cauldrons:
		c.queue_free()
	cauldrons.clear()


func _create_customer(data: Dictionary) -> ServiceCustomer:
	var c := Shopper.new()
	c.item = str(data["item"])
	c.item_tex = _potion_tex(c.item)
	for ingredient in venue["recipes"][c.item]["mix"]:
		c.part_texs.append(SpriteFactory.make(str(ingredient)))
	c.spot_patience = float(config["counter_patience"])
	return c


func _potion_tex(recipe: String) -> Texture2D:
	return UiDraw.tinted("flask", str(venue["recipes"][recipe]["color"]))


func _tap_station(p: Vector2) -> bool:
	for c in cauldrons:
		if c.contains_point(p):
			staff.add_action(c.staff_position(), _use_cauldron.bind(c))
			return true
	return false


func _take_from_rack(r: Rack) -> bool:
	(staff as Alchemist).add_ingredient(r.item)
	return true


# Sin llenar: echa los ingredientes que lleva. Lista: coge la poción y, si traía
# ingredientes, los echa. Mezcla mala: lo vacía, que lleva un rato.
func _use_cauldron(c: Cauldron) -> void:
	var alchemist := staff as Alchemist
	match c.state:
		Cauldron.State.FILLING:
			if not alchemist.ingredients.is_empty():
				c.add(alchemist.ingredients)
				sound.emit("splash")
		Cauldron.State.READY:
			if alchemist.potion != "":
				return
			var recipe := c.take()
			c.add(alchemist.ingredients)
			alchemist.carry_potion(recipe, _potion_tex(recipe))
			sound.emit("pickup")
		Cauldron.State.SPOILED:
			staff.work(float(venue["clean_time"]), c.take)
			sound.emit("work")


func _serve(c: ServiceCustomer) -> void:
	var shopper := c as Shopper
	var alchemist := staff as Alchemist
	if alchemist.potion == shopper.item:
		alchemist.carry_potion("", null)
		score += int(venue["recipes"][shopper.item]["price"])
		shopper.receive()
