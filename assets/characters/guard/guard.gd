class_name Guard extends GameObject

@onready var debug_point: DebugPoint = $DebugPoint

# This will be implemented for when the guard is out of combat
@export var patrol_path: Path3D = null
@export var target: GameObject

func _ready():
	super._ready()
	turn_agent.turn_started.connect(_combat_turn)


func _combat_turn():
	# TODO: First I would like to find the target, for now preselected is ok
	
	# Second find best position next to target (the closest to guard)
	print(target.global_position)
	var neighbors = await NavigationManager.find_neighbors(position, target.global_position, target.navigation_agent.radius + navigation_agent.radius)
	if neighbors.is_empty():
		print("Did not find a suitable position")
		turn_agent.end_turn()
	debug_point.path = neighbors
	var target_point = NavigationManager.get_closest_point(position, neighbors)
	navigator.move_to_point(target_point, turn_agent.max_distance, false)
	
	# This is not guaranteed, we should check if agent is stuck
	await navigator.reached_target

	# TODO: If close to target, attack them
	
	turn_agent.end_turn()
