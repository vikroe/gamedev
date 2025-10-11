class_name PlayerController extends CharacterBody3D

signal world_click(position: Vector3, collider: Object)
signal changed_character(character: Character)

@onready var camera := $Camera3D

@export var move_speed = 10

var current_character: Character = null: set = _set_current_character
var selected_action : Action = null


func _set_current_character(new_character: Character):
	current_character = new_character
	if new_character != null:
		new_character.tree_exited.connect(_unset_current_character)
		changed_character.emit(new_character)


func _unset_current_character():
	current_character = null
	changed_character.emit(null)


func action_callback(action: Action) -> void:
	if not current_character:
		return
		
	var turn_agent = current_character.turn_agent
	
	if turn_agent.acting or not turn_agent.encounter:
		if selected_action != action:
			selected_action = action


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var ray_hit = _get_ray_hit()
		if ray_hit[0]:
			handle_guides(ray_hit[0], ray_hit[1])
			update_outline(ray_hit[1])
		if Input.is_action_pressed("MMB"):
			rotate_y(-event.relative.x * 0.005)
	if Input.is_action_just_pressed("LMB"):
		var result = _get_ray_hit()
		if result[0]: 
			emit_signal("world_click", result[0], result[1])

## Geological jokes? Limestone gets harder on contact with fire, weaker on water

func handle_guides(ray_position: Vector3, ray_collider: Node3D):
	if not current_character:
		return
	
	var turn_agent = current_character.turn_agent
	if selected_action:
		var target: GameObject = null if ray_collider is not GameObject else ray_collider
		if selected_action.can_cast(current_character, target, ray_position):
			print("Whoa how many times will this trigger?")
	
	if turn_agent.acting or not turn_agent.encounter:
		_update_navigation_guide(ray_position)

func _update_navigation_guide(ray_position):
	var origin = current_character.position
	var distance = current_character.turn_agent.get_distance()
	if ray_position and await NavigationManager.is_traversable_point(ray_position):
		var target = NavigationManager.find_point_on_map(ray_position)
		var path = NavigationManager.map_get_path(origin, target)
		if distance < 0.1:
			distance = 0
		var processed_path = Math.split_path_by_distance(path, distance)
		$PathGuide.points = processed_path[0]
		$InaccessiblePath.points = processed_path[1]
	else:
		$PathGuide.points = []
		$InaccessiblePath.points = []

func update_outline(ray_collider: Node3D) -> void:
	if ray_collider is GameObject:
		var mesh = ray_collider.mesh
		if Highlighter.outlined_object != ray_collider.mesh:
			Highlighter.outlined_object = ray_collider.mesh
	else:
		if Highlighter.outlined_object != null:
			Highlighter.outlined_object = null


func _physics_process(_delta: float) -> void:
	var input_x = Input.get_axis("Left", "Right")
	var input_z = Input.get_axis("Up", "Down")
	var direction = Vector3(input_x, 0, input_z).rotated(Vector3.UP, rotation.y)
	if direction != Vector3.ZERO:
		var ray_hit = _get_ray_hit()
		if ray_hit[0]:
			handle_guides(ray_hit[0], ray_hit[1])
	
	velocity = direction * move_speed
	move_and_slide()


func _get_ray_hit() -> Array:
	var mouse_position = camera.get_viewport().get_mouse_position()
	var from = camera.project_ray_origin(mouse_position)
	var to = from + camera.project_ray_normal(mouse_position) * 1000
	
	var ray_query = PhysicsRayQueryParameters3D.create(from, to)
	var result = get_world_3d().direct_space_state.intersect_ray(ray_query)
	if result and result.has("position"):
		return [result.position, result.collider]
	return [null, null]
