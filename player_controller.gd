extends Node3D

@onready var camera = $Camera3D

signal world_click(position: Vector3, collider: Object)

func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and 
			event.button_index == MOUSE_BUTTON_LEFT and 
			event.is_pressed()):
		var result = _get_click_result()
		if result[0]:
			emit_signal("world_click", result[0], result[1])


func _get_click_result() -> Array:
	var mouse_position = camera.get_viewport().get_mouse_position()
	var from = camera.project_ray_origin(mouse_position)
	var to = from + camera.project_ray_normal(mouse_position) * 1000
	
	var ray_query = PhysicsRayQueryParameters3D.create(from, to)
	var result = get_world_3d().direct_space_state.intersect_ray(ray_query)
	if result and result.has("position"):
		return [result.position, result.collider]
	return [null, null]
