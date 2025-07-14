class_name Character extends CharacterBody3D

signal finished_action
signal travelled_distance(new_distance)

@export var angular_speed := 8.0
@export var turn_max_distance := 3.0

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D

const y_offset := Vector3(0,0.5,0)
var navigation_target: Vector3
var next_target: Vector3
var encounter: TurnManager = null
var current_distance := 0.0: set = _set_current_distance


func _set_current_distance(new_distance):
	travelled_distance.emit(new_distance)
	current_distance = new_distance


func calculate_initiative(offset: int):
	return randf_range(1, 21) + offset


func _ready() -> void:
	tree_exiting.connect(_deinitialize)
	next_target = position
	navigation_target = position + y_offset
	finished_action.connect(_turn_ended)

		
func _physics_process(delta: float) -> void:
	if NavigationManager.horizontal_distance(position, navigation_target) < 0.1:
		return
	
	var distance_to_target = NavigationManager.horizontal_distance(position, next_target)
	if distance_to_target < 0.1:
		next_target = navigation_agent.get_next_path_position()
		
	var projected_target = Vector3(next_target.x, position.y, next_target.z)
	var to_target = -(projected_target - position).normalized()
	var target_angle = atan2(to_target.x, to_target.z)
	var angle_diff = wrapf(target_angle - rotation.y, -PI, PI)
	if abs(angle_diff) > 0.01:
		var max_step = angular_speed * delta
		var step = clamp(angle_diff, -max_step, max_step)
		rotation.y += step
	
	var direction := Vector3.FORWARD.rotated(Vector3.UP, rotation.y)
	var target_velocity = Vector3.ZERO
	
	var speed = 2
	
	if abs(angle_diff) < 0.5 and direction:
		target_velocity = direction * speed
	
	if not is_on_floor():
		target_velocity.y -= (10 * delta)
	
	velocity = target_velocity
	move_and_slide()
	current_distance += get_position_delta().length()


func act():
	print("player is currently acting")


func join_encounter(turn_manager: TurnManager):
	encounter = turn_manager
	finished_action.connect(encounter.current_actor_did_action)


func _on_player_world_click(input_position: Vector3, collider: Object) -> void:
	var distance_offset = turn_max_distance - current_distance
	
	if NavigationManager.is_traversable_point(input_position) and distance_offset > 0.1:
		var target = NavigationManager.find_point_on_map(input_position)
		# Is it possible to simplify this?
		navigation_agent.target_position = target
		next_target = navigation_agent.get_next_path_position()
		# It should be possible to not have to do two calculations at once.
		var path = navigation_agent.get_current_navigation_path()
		target = NavigationManager.trim_path(path, distance_offset)
		navigation_agent.target_position = target[-1]
		next_target = navigation_agent.get_next_path_position()

		navigation_target = target[-1]


func _turn_ended():
	current_distance = 0
	next_target = position


func _deinitialize():
	if encounter:
		encounter.remove_actor(self)
