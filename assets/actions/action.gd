@tool
class_name Action extends ResourceWithUUID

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
@export var projectile : ProjectileData = null

var cached_curve: Curve3D = null

func cast(origin: GameObject, target: GameObject, target_position: Vector3):
	if not cached_curve: get_guide(origin.origin, target_position)
	if projectile:
		var instance = projectile.instantiate(
				cached_curve, 
				apply.bind(origin, target, target_position)
			)
		origin.add_child(instance)
	else:
		apply(origin, target, target_position)

func apply(origin: GameObject, target: GameObject, target_position: Vector3):
	for effect in effects:
		effect.apply(origin, target, target_position)
	cached_curve = null


func can_cast_from_position(origin: GameObject, position: Vector3, target: GameObject, ray_position: Vector3):
	if target_type == TargetType.ENTITY and not target:
		return false
	if position.distance_to(ray_position) > max_distance:
		return false
	
	var query = PhysicsRayQueryParameters3D.create(position, ray_position)
	var result := origin.get_world_3d().direct_space_state.intersect_ray(query)
	
	if not result:
		return true
	
	var hit_collider = result.get('collider')
	var hit_position = result.get('position')
	if target and hit_collider != target:
		return false
	elif not target and hit_collider and hit_position.distance_to(ray_position) > 0.05:
		return false
	
	return true


func can_cast(origin: GameObject, target: GameObject, ray_position: Vector3) -> bool:
	return can_cast_from_position(origin, origin.origin, target, ray_position)


func get_guide(start: Vector3, end: Vector3) -> Curve3D:
	if not cached_curve:
		cached_curve = Curve3D.new()
		cached_curve.bake_interval = 0.05
	cached_curve.clear_points()
	
	var mid := start.lerp(end, 0.5) + Vector3.UP * 0.3
	var dir := (end - start).normalized()
	var distance := start.distance_to(end)
	
	cached_curve.add_point(start)
	
	cached_curve.add_point(mid)
	cached_curve.set_point_in(1, -dir * (distance * 0.25))
	cached_curve.set_point_out(1, dir * (distance * 0.25))
	
	cached_curve.add_point(end)
	return cached_curve


func _validate_curve(start: Vector3, end: Vector3) -> bool:
	if not cached_curve or cached_curve.point_count == 0:
		return false
	var curve_start = cached_curve.get_point_position(0)
	var curve_end = cached_curve.get_point_position(cached_curve.point_count - 1)
	if curve_start != start or curve_end != end:
		return false
	
	return true
