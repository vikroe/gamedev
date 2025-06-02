extends Node3D

@onready var camera = $Camera3D

signal world_click(position: Vector3)

func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and 
			event.button_index == MOUSE_BUTTON_LEFT and 
			event.is_pressed()):
		var target = _get_click_position()
		
func _get_click_position():
	var mouse_position = camera.get_viewport().get_mouse_position()
	var from = camera.project_ray_origin(mouse_position)
	var to = from + camera.project_ray_normal(mouse_position) * 1000
	var result = get_world_3d()
