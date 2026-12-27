extends Control

## A filled circle, used for the joystick. Cheaper and cleaner than a texture.

@export var radius := 100.0
@export var color := Color(1, 1, 1, 0.1)


func _ready() -> void:
	custom_minimum_size = Vector2(radius * 2.0, radius * 2.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_circle(Vector2(radius, radius), radius, color)
