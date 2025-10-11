class_name Action extends Resource


enum TargetType {	## Selects the target type
	SINGLE, 		## can target any position or single entity
	ENTITY, 		## targets single entity
	AREA,			## targets a position and causes effects in an area
}

@export var icon: Texture2D = null
@export var name: String = ""
@export var effects: Array[ActionEffect] = []
@export var animation: Array[Variant] = []
@export var max_distance: float = 10.0
@export var target_type := TargetType.SINGLE


func apply(origin: GameObject, target: GameObject, target_position: Vector3):
	print("Attacking target")
	for effect in effects:
		print("causing damage")
		effect.apply(origin, target, target_position)


func can_cast_from_position(origin: GameObject, position: Vector3, target: GameObject, ray_position: Vector3):
	var target_position = ray_position
	match target_type:
		TargetType.SINGLE:
			if target:
				target_position = target.origin
		TargetType.ENTITY:
			if not target:
				return false
			else:
				target_position = target.origin
	if position.distance_to(target_position) > max_distance:
		return false
	
	var query = PhysicsRayQueryParameters3D.create(position, target_position)
	var result := origin.get_world_3d().direct_space_state.intersect_ray(query)

	var hit_collider = result.get('collider')
	if target and hit_collider != target:
		return false
	elif not target && hit_collider:
		print(hit_collider.name)
		return false
	
	return true


func can_cast(origin: GameObject, target: GameObject, ray_position: Vector3) -> bool:
	return can_cast_from_position(origin, origin.origin, target, ray_position)
