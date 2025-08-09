class_name Guard extends CharacterBody3D

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var turn_agent: TurnAgent = $TurnAgent
@onready var navigator: Navigator = $Navigator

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
	# First I would like to find the target, for now preselected is ok
	
	# Second find best position next to target (the closest to guard)
	
	# If close to target, attack them 
	
	navigator.move_to_point(target.global_position, turn_agent.max_distance, false)
	await navigator.reached_target
	turn_agent.end_turn()
