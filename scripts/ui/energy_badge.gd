class_name EnergyBadge
extends Node2D

# Tablón con la energía y lo que falta para el siguiente punto. Se ve en el mapa
# y en los niveles; al tocarlo se abre el panel de energía.

signal pressed

const SIZE := Vector2(96, 36)

var energy: Energy


func setup(new_energy: Energy) -> void:
	energy = new_energy
	energy.changed.connect(queue_redraw)


func handle_tap(p: Vector2) -> bool:
	if not visible or not Rect2(position, SIZE).has_point(p):
		return false
	pressed.emit()
	return true


func _draw() -> void:
	var palette := SpriteFactory.PALETTE
	UiDraw.board(self, Rect2(Vector2.ZERO, SIZE))
	var full := energy.is_full()
	var y := 25.0 if full else 16.0
	UiDraw.sprite(self, UiDraw.tinted("energy_small", "Y"), Vector2(16, y - 7))
	var color: Color = palette["W"] if energy.can_play() else palette["O"]
	UiDraw.text(self, Vector2(28, y), "%d/%d" % [energy.points, energy.max_points], UiDraw.MEDIUM, color)
	if not full:
		UiDraw.text(self, Vector2(0, 28), "+1 en %s" % UiDraw.clock(energy.seconds_to_next()), UiDraw.SMALL, palette["Z"], HORIZONTAL_ALIGNMENT_CENTER, SIZE.x)
