class_name GameObject extends CharacterBody3D

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var turn_agent: TurnAgent = $TurnAgent
@onready var navigator: Navigator = $Navigator
@onready var obstacle: NavigationObstacle3D  = $NavigationObstacle3D
@onready var collider: CollisionShape3D = $CollisionShape3D
@onready var health: Health = $Health
@onready var ability_caster: AbilityCaster = $AbilityCaster
@onready var mesh: MeshInstance3D = $Mesh

@export var guid: StringName = &""
@export var origin_offset: Vector3 = Vector3.UP * 0.5

var origin: Vector3: get = _get_global_position
var angular_speed: float = 0.0


func _enter_tree():
	if not len(guid):
		guid = name + "_" + str(get_instance_id())
	SaveManager.register_object(self)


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


func get_save_data():
	var save_data = {
		'lifecycle': SaveManager.LifeCycle.PRESENT,
		'transform': self.transform,
	}
	if turn_agent:
		save_data.set('turn_agent', turn_agent.get_save_data())
	if health:
		save_data.set('health', health.get_save_data())
	
	return save_data


func load_save_data(data: Dictionary):
	transform = data.get('transform', transform)
	if turn_agent and data.has('turn_agent'):
		turn_agent.load_save_data(data['turn_agent'])
	if health and data.has('health'):
		health.load_save_data(data['health'])
