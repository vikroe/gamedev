extends CharacterBody3D

signal world_click(position: Vector3, collider: Object)

@onready var camera := $Camera3D

@export var move_speed = 10


func _unhandled_input(event: InputEvent) -> void:
	if Input.is_action_pressed("MMB") and event is InputEventMouseMotion:
		rotate_y(-event.relative.x * 0.005)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("LMB"):
		var result = _get_click_result()
		if result[0]: 
			emit_signal("world_click", result[0], result[1])


func _physics_process(delta: float) -> void:
	var input_x = Input.get_axis("Left", "Right")
	var input_z = Input.get_axis("Up", "Down")
	var direction = Vector3(input_x, 0, input_z).rotated(Vector3.UP, rotation.y)
	
	velocity = direction * move_speed
	move_and_slide()


func _get_click_result() -> Array:
	var mouse_position = camera.get_viewport().get_mouse_position()
	var from = camera.project_ray_origin(mouse_position)
	var to = from + camera.project_ray_normal(mouse_position) * 1000
	
	var ray_query = PhysicsRayQueryParameters3D.create(from, to)
	var result = get_world_3d().direct_space_state.intersect_ray(ray_query)
	if result and result.has("position"):
		return [result.position, result.collider]
	return [null, null]
