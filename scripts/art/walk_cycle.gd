class_name WalkCycle
extends RefCounted

# Dibujo de un personaje: quieto, o dando pasos con un saltito mientras cambia
# de sitio. Quien lo usa llama a update() cada fotograma y a draw() al dibujarse.

const STEP_TIME := 0.09
const HOP := Vector2(0, -2)
# Orden de los dibujos al andar: un pie, quieto, el otro pie, quieto.
const ORDER := [1, 0, 2, 0]

var frames: Array[Texture2D] = []
var walking: bool = false
var time: float = 0.0
var _last_position: Vector2 = Vector2.INF


# "phase" (en pasos) hace que dos personas juntas no vayan al compás.
func _init(sprite_name: String, tints: Dictionary = {}, phase: int = 0) -> void:
	for suffix in ["", "_step1", "_step2"]:
		frames.append(SpriteFactory.make(sprite_name + suffix, tints))
	time = phase * STEP_TIME


func update(at: Vector2, delta: float) -> void:
	walking = _last_position != Vector2.INF and at != _last_position
	_last_position = at
	if walking:
		time += delta


func draw(canvas: CanvasItem, center: Vector2 = Vector2.ZERO) -> void:
	var frame: int = ORDER[int(time / STEP_TIME) % ORDER.size()] if walking else 0
	UiDraw.sprite(canvas, frames[frame], center + (HOP if frame > 0 else Vector2.ZERO))
