class_name GameObject extends CharacterBody3D

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var turn_agent: TurnAgent = $TurnAgent
@onready var navigator: Navigator = $Navigator
@onready var obstacle: NavigationObstacle3D  = $NavigationObstacle3D
@onready var collider: CollisionShape3D = $CollisionShape3D
@onready var health: Health = $Health
@onready var ability_caster: AbilityCaster = $AbilityCaster
@onready var mesh: MeshInstance3D = $Mesh

@export var origin_offset: Vector3 = Vector3.UP * 0.5

var origin: Vector3: get = _get_global_position
var angular_speed: float = 0.0

func _get_global_position():
	return global_position + origin_offset

func _ready():
	tree_exiting.connect(_deinitialize)
	navigator.reset()
	navigator.navigation_agent = navigation_agent
	navigator.character_moved.connect(turn_agent._parent_moved)
	
	turn_agent.obstacle = obstacle
	turn_agent.finished_action.connect(navigator.reset)
	
func _deinitialize():
	if turn_agent:
		turn_agent.deinitialize()
