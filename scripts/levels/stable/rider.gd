class_name Rider
extends ServiceCustomer

# Viajero que deja su caballo en una cuadra. El caballo necesita varios cuidados
# en orden ("needs": agua, heno, cepillo). Cada uno le dura un rato, en el que no
# se pierde paciencia; después pide el siguiente. Al acabar, el dueño paga.

enum Step { WAITING, CARED, PAYING }

# Encima del caballo, que está a la derecha del dueño.
const BUBBLE := Rect2(8, -70, 38, 38)
const NEXT_SIZE := 16.0
const CARE_BAR := Rect2(20, -40, 68, 8)

var step: int = Step.WAITING
# Cuidados que faltan; el primero es el que pide ahora.
var needs: Array = []
# Lo que paga al final.
var price: int = 0
var care_time: float = 1.0
var care_timer: float = 0.0


func _tick_at_spot(delta: float) -> void:
	if step != Step.CARED:
		lose_patience(delta)
		return
	care_timer -= delta
	if care_timer <= 0.0:
		step = Step.PAYING if needs.is_empty() else Step.WAITING
		reset_patience()
		called.emit()


# Lo que pide ahora ("" si nada).
func current_need() -> String:
	if state == State.AT_SPOT and step == Step.WAITING:
		return str(needs[0])
	return ""


# Recibe el cuidado que pedía, que le dura "seconds" segundos.
func give(seconds: float) -> void:
	needs.pop_front()
	step = Step.CARED
	care_time = seconds
	care_timer = seconds


func is_paying() -> bool:
	return state == State.AT_SPOT and step == Step.PAYING


func pay() -> void:
	leave(true)


func _shows_patience() -> bool:
	return not (state == State.AT_SPOT and step == Step.CARED)


func _hint_text() -> String:
	if state == State.QUEUED:
		return "Elige cuadra" if selected else "Toca: atender"
	return "Toca: cobrar" if step == Step.PAYING else ""


# Bocadillo con lo que pide el caballo y, en pequeño, lo que pedirá después.
func _draw_extra() -> void:
	if state != State.AT_SPOT or step == Step.PAYING:
		return
	var palette := SpriteFactory.PALETTE
	if step == Step.CARED:
		UiDraw.progress_bar(self, CARE_BAR, 1.0 - care_timer / care_time, palette["C"])
		return
	var r := BUBBLE
	r.size.x += NEXT_SIZE * (needs.size() - 1)
	draw_rect(r, palette["K"])
	draw_rect(r.grow(-2), palette["W"])
	UiDraw.sprite(self, SpriteFactory.make(str(needs[0])), BUBBLE.get_center())
	for i in range(1, needs.size()):
		var at := Vector2(BUBBLE.end.x - 3 + (i - 1) * NEXT_SIZE, BUBBLE.end.y - NEXT_SIZE - 3)
		draw_texture_rect(SpriteFactory.make(str(needs[i])), Rect2(at, Vector2(NEXT_SIZE, NEXT_SIZE)), false)
