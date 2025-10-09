class_name Action extends Resource

enum TargetType { ENTITY, POSITION }

@export var icon: Texture2D = null
@export var name: String = ""
@export var effects: Array[ActionEffect] = []
@export var animation: Array[Variant] = []
@export var max_distance: float = 10.0
@export var target_type := TargetType.ENTITY


func apply(origin: GameObject, target: GameObject, target_position: Vector3):
	print("Attacking target")
	for effect in effects:
		print("causing damage")
		effect.apply(origin, target, target_position)


@warning_ignore("unused_parameter")
func can_cast(origin: GameObject, target: GameObject, target_position: Vector3):
	printerr("Can cast needs to be implemented for this ability")
	
