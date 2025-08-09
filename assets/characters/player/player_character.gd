class_name Character extends CharacterBody3D

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var turn_agent: TurnAgent = $TurnAgent
@onready var navigator: Navigator = $Navigator

func _ready() -> void:
	tree_exiting.connect(_deinitialize)
	navigator.reset()
	navigator.navigation_agent = navigation_agent
	navigator.character_moved.connect(turn_agent._parent_moved)
	
	turn_agent.obstacle = $NavigationObstacle3D
	turn_agent.obstacle.affect_navigation_mesh = true


func _on_player_world_click(input_position: Vector3, _collider: Object) -> void:
	var distance_offset = turn_agent.get_distance()
	if distance_offset <= 0.10 or not turn_agent.acting:
		return
	
	navigator.move_to_point(input_position, distance_offset)


func _deinitialize():
	if turn_agent:
		turn_agent.deinitialize()
