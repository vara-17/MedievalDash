class_name SoundButtons
extends Node2D

# Botones para quitar y poner la música y los efectos. Se ven en el mapa y en la
# pausa; apagados salen grises y tachados.

signal music_pressed
signal sfx_pressed

const BTN_MUSIC := Rect2(0, 0, 34, 28)
const BTN_SFX := Rect2(40, 0, 34, 28)

var music_on: bool = true:
	set(value):
		music_on = value
		queue_redraw()
var sfx_on: bool = true:
	set(value):
		sfx_on = value
		queue_redraw()


func _ready() -> void:
	z_index = 1


func handle_tap(p: Vector2) -> bool:
	if not visible:
		return false
	if BTN_MUSIC.has_point(p - position):
		music_pressed.emit()
	elif BTN_SFX.has_point(p - position):
		sfx_pressed.emit()
	else:
		return false
	return true


func _draw() -> void:
	_draw_button(BTN_MUSIC, "icon_music", music_on)
	_draw_button(BTN_SFX, "icon_sound", sfx_on)


func _draw_button(r: Rect2, icon: String, enabled: bool) -> void:
	UiDraw.wood_button(self, r, "", UiDraw.MEDIUM, enabled)
	var center := r.get_center() + Vector2(0, -2)
	UiDraw.sprite(self, UiDraw.tinted(icon, "K"), center)
	if not enabled:
		draw_line(center + Vector2(-10, 9), center + Vector2(10, -9), SpriteFactory.PALETTE["R"], 3.0)
