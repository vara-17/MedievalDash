extends RefCounted

# Jugador automático que comparten balance_levels.gd (mide los niveles) y
# generate_levels.gd (los crea). Es sencillo: sienta en cuanto hay sitio y da
# una orden cada vez, solo cuando el personaje está quieto (no encadena acciones
# ni se adelanta como una persona). "reaction" son los segundos que tarda en
# reaccionar tras quedarse quieto: 0 es el jugador perfecto; 0,9 s, el lento.
# Un escenario nuevo necesita aquí su función en _bot_step y su caso en possible.

const PERFECT := 0.0
const SLOW := 0.9
const OPEN_TIME := 9999

var main: Node
var reaction := PERFECT
var idle_since := -1.0


# Prepara la escena principal para jugar sin ventana. No guarda progreso: usa un
# archivo propio de este proceso, que hay que borrar con finish().
func start(tree: SceneTree) -> void:
	main = load("res://scenes/node_2d.tscn").instantiate()
	tree.root.add_child(main)
	if not main.is_node_ready():
		await main.ready
	# Sin cuenta: lo que gane el jugador automático no debe llegar a la nube.
	main.auth.uid = ""
	var save := SaveData.new()
	save.path = "user://balance_save_%d.json" % OS.get_process_id()
	main.save = save
	main.audio.music_on = false
	main.audio.sfx_on = false
	# Sin dibujar va mucho más rápido.
	main.visible = false
	await tree.process_frame


func finish() -> void:
	main.save.delete_from_disk()


# Juega un nivel entero. "limit" es el tiempo del nivel (OPEN_TIME = sin límite).
# Devuelve monedas ("score"), las posibles, estrellas y segundos usados.
func play(venue: Dictionary, level_index: int, limit: int, new_reaction: float) -> Dictionary:
	var cfg: Dictionary = venue["levels"][level_index]
	var original = cfg.get("time")
	cfg["time"] = limit
	reaction = new_reaction
	idle_since = -1.0
	main.venue = venue
	main.venue_index = main.venues.find(venue)
	main._start_level(level_index)
	while main.phase == main.Phase.PLAYING:
		_bot_step(main.level)
		await main.get_tree().process_frame
	cfg["time"] = original
	return {
		"score": main.level.score, "possible": possible(venue, cfg),
		"stars": Level.count_stars(cfg, main.level.score), "used": limit - main.level.time_left,
	}


# Monedas que se ganan atendiendo a todos los clientes del nivel.
static func possible(venue: Dictionary, cfg: Dictionary) -> int:
	var total := 0
	for d in cfg["customers"]:
		match str(venue["gameplay"]):
			"tavern":
				total += TavernLevel.PAYMENT
			"armory":
				total += int(venue["items"][d["item"]]["repair" if d.get("repair", false) else "buy"])
			"inn":
				total += int(venue["price"]) * int(d.get("party", 1))
			"infirmary":
				total += int(venue["items"][d["item"]]["treat" if d.get("treat", false) else "buy"])
			"bakery":
				total += int(venue["items"][d["item"]]["price"])
			"stable":
				for need in d["needs"]:
					total += int(venue["items"][need]["price"])
			"alchemy":
				total += int(venue["recipes"][d["item"]]["price"])
	return total


func _tap(p: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.pressed = true
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = main.to_global(p)
	main._input(ev)


func _bot_step(lv) -> void:
	# Sentar: en cuanto hay sitio libre (en la enfermería, solo el del mostrador
	# que viene a curarse)
	if lv is InfirmaryLevel:
		var front = lv._at_desk()
		if front != null and front.treat:
			for sp in lv.spots:
				if sp.accepts(front):
					_tap(front.position)
					_tap(sp.position)
					break
	else:
		_seat(lv)
	if not lv.staff.actions.is_empty() or lv.staff.work_left > 0.0:
		idle_since = -1.0
		return
	if idle_since < 0.0:
		idle_since = lv.elapsed
	if lv.elapsed - idle_since < reaction:
		return
	idle_since = -1.0
	if lv is TavernLevel:
		_tavern(lv)
	elif lv is InnLevel:
		_inn(lv)
	elif lv is InfirmaryLevel:
		_infirmary(lv)
	elif lv is BakeryLevel:
		_bakery(lv)
	elif lv is StableLevel:
		_stable(lv)
	elif lv is AlchemyLevel:
		_alchemy(lv)
	else:
		_armory(lv)

# Sienta al primero de la cola que quepa en algún sitio libre, en el más
# pequeño que le valga (una cama doble se guarda para los grupos si se puede).
func _seat(lv) -> void:
	for c in lv.queue:
		var best: Spot = null
		for sp in lv.spots:
			if sp.accepts(c) and (best == null or sp.capacity < best.capacity):
				best = sp
		if best != null:
			_tap(c.position)
			_tap(best.position)
			return


func _at_spot(lv) -> Array:
	return lv.customers.filter(func(c): return c.state == ServiceCustomer.State.AT_SPOT)

func _tavern(lv) -> void:
	var w = lv.staff
	if w.carrying != null and is_instance_valid(w.carrying):
		_tap(w.carrying.spot.position); return
	for c in _at_spot(lv):
		if c.step == TavernCustomer.Step.PAYING:
			_tap(c.spot.position); return
	for c in _at_spot(lv):
		if c.step == TavernCustomer.Step.SEATED:
			_tap(c.spot.position); return
	if not lv.kitchen.ready_dishes.is_empty():
		_tap(lv.kitchen.position)

func _armory(lv) -> void:
	var sm = lv.staff
	if sm.carry_owner != null and is_instance_valid(sm.carry_owner):
		_tap(sm.carry_owner.spot.position if not sm.carry_broken else lv.anvil.position); return
	var waiting := _at_spot(lv).filter(func(c): return c.step == ArmoryCustomer.Step.WAITING)
	if sm.carry_item != "":
		for c in waiting:
			if not c.repair and c.item == sm.carry_item:
				_tap(c.spot.position); return
		_tap(lv.anvil.position); return
	if not lv.anvil.ready_items.is_empty():
		_tap(lv.anvil.position); return
	for c in waiting:
		if c.repair:
			_tap(c.spot.position); return
	for c in waiting:
		for r in lv.racks:
			if r.item == c.item:
				_tap(r.position); return

func _inn(lv) -> void:
	for c in _at_spot(lv):
		if c.is_paying():
			_tap(c.spot.position); return
	for sp in lv.spots:
		if sp.customer == null and not sp.made:
			_tap(sp.position); return

func _infirmary(lv) -> void:
	var h = lv.staff
	var patients := _at_spot(lv)
	for c in patients:
		if c.is_paying():
			_tap(c.spot.position); return
	var front = lv._at_desk()
	var buyer = front if front != null and not front.treat else null
	if h.carrying != "":
		for c in patients:
			if c.is_waiting_medicine() and c.item == h.carrying:
				_tap(c.spot.position); return
		if buyer != null and buyer.item == h.carrying:
			_tap(lv.desk.position); return
	var wanted := []
	for c in patients:
		if c.is_waiting_medicine():
			wanted.append(c.item)
	if buyer != null:
		wanted.append(buyer.item)
	for item in wanted:
		for r in lv.racks:
			if r.item == item:
				_tap(r.position); return

func _tap_rack(lv, item: String) -> void:
	for r in lv.racks:
		if r.item == item:
			_tap(r.position)
			return

# Lo que piden los clientes de los mostradores y nadie está preparando todavía.
# "supply" es lo que ya hay hecho o en marcha.
func _unmet(waiting: Array, supply: Array) -> Array:
	var result := []
	for c in waiting:
		if supply.has(c.item):
			supply.erase(c.item)
		else:
			result.append(c.item)
	return result

func _bakery(lv) -> void:
	var b = lv.staff
	var waiting := _at_spot(lv)
	if b.carry_raw:
		for state in [Oven.State.EMPTY, Oven.State.READY, Oven.State.BURNT]:
			for o in lv.ovens:
				if o.state == state:
					_tap(o.position); return
		return
	for c in waiting:
		if c.item == b.carry_item:
			_tap(c.spot.position); return
	var demanded := waiting.map(func(c): return c.item)
	if b.is_empty_handed():
		for o in lv.ovens:
			if o.state == Oven.State.READY and demanded.has(o.item):
				_tap(o.position); return
		for o in lv.ovens:
			if o.state == Oven.State.BURNT:
				_tap(o.position); return
	var supply: Array = lv.ovens.filter(func(o): return o.state == Oven.State.BAKING or o.state == Oven.State.READY).map(func(o): return o.item)
	var unmet := _unmet(waiting, supply)
	if not unmet.is_empty():
		_tap_rack(lv, Oven.sprite_for(unmet[0], true))

func _stable(lv) -> void:
	var g = lv.staff
	var riders := _at_spot(lv)
	for c in riders:
		if c.is_paying():
			_tap(c.spot.position); return
	riders.sort_custom(func(a, b): return a.patience < b.patience)
	if g.carrying != "":
		for c in riders:
			if c.current_need() == g.carrying:
				_tap(c.spot.position); return
	for c in riders:
		if c.current_need() != "":
			_tap_rack(lv, c.current_need()); return

func _alchemy(lv) -> void:
	var a = lv.staff
	var waiting := _at_spot(lv)
	if a.ingredients.size() == Alchemist.MAX_INGREDIENTS:
		for state in [Cauldron.State.FILLING, Cauldron.State.READY, Cauldron.State.SPOILED]:
			for c in lv.cauldrons:
				if c.state == state:
					_tap(c.position); return
		return
	for c in waiting:
		if c.item == a.potion:
			_tap(c.spot.position); return
	var demanded := waiting.map(func(c): return c.item)
	if a.potion == "" and a.ingredients.is_empty():
		for c in lv.cauldrons:
			if c.state == Cauldron.State.READY and demanded.has(c.potion):
				_tap(c.position); return
	var unmet := _unmet(waiting, lv.cauldrons.filter(func(c): return c.potion != "").map(func(c): return c.potion))
	for item in unmet:
		var mix: Array = lv.venue["recipes"][item]["mix"].duplicate()
		if a.ingredients.is_empty():
			_tap_rack(lv, mix[0]); return
		if mix.has(a.ingredients[0]):
			mix.erase(a.ingredients[0])
			_tap_rack(lv, mix[0]); return
	if not unmet.is_empty():
		_tap_rack(lv, lv.venue["recipes"][unmet[0]]["mix"][0])
