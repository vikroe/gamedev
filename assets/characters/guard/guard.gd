class_name Guard extends CharacterBody3D

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var turn_agent: TurnAgent = $TurnAgent
@onready var navigator: Navigator = $Navigator
@onready var debug_point: DebugPoint = $DebugPoint

# This will be implemented for when the guard is out of combat
@export var patrol_path: Path3D = null
@export var target: Node3D

func _ready():
	tree_exiting.connect(_deinitialize)
	navigator.reset()
	navigator.navigation_agent = navigation_agent
	navigator.character_moved.connect(turn_agent._parent_moved)
	turn_agent.turn_started.connect(_combat_turn)
	turn_agent.obstacle = $NavigationObstacle3D


func _deinitialize():
	if turn_agent:
		turn_agent.deinitialize()


func _combat_turn():
	# TODO: First I would like to find the target, for now preselected is ok
	
	# Second find best position next to target (the closest to guard)
	var neighbors = await NavigationManager.find_neighbors(global_position, target.global_position, 0.8)
	if neighbors.is_empty():
		print("Did not find a suitable position")
		turn_agent.end_turn()
	debug_point.path = neighbors
	var target_point = NavigationManager.get_closest_point(global_position, neighbors)
	navigator.move_to_point(target_point, turn_agent.max_distance, false)
	
	# This is not guaranteed, we should check if agent is stuck
	await navigator.reached_target

	# TODO: If close to target, attack them
	
	turn_agent.end_turn()
