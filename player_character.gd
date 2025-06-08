extends CharacterBody3D

@export var target: Marker3D
@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D

const frames_to_recalc: int = 15
var frames_since_recalc: int = 0
var next_target: Vector3

func _ready() -> void:
	navigation_agent.target_position = target.global_position


func _process(_delta: ) -> void:
	if frames_since_recalc >= frames_to_recalc:
		frames_since_recalc = 0
		next_target = navigation_agent.get_next_path_position()
	else:
		frames_since_recalc += 1
		
func _physics_process(delta: float) -> void:
	var direction := global_position.direction_to(next_target)
	if direction:
		velocity.x = direction.x * 2
		velocity.z = direction.z * 2
	
	move_and_slide()


func _on_player_world_click(position: Vector3, collider: Object) -> void:
	if NavigationManager.is_traversable_point(position):
		var target = NavigationManager.find_point_on_map(position)
		navigation_agent.target_position = target
