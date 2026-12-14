class_name AbilityUtils extends Object

const ABILITIES: Registry = preload("res://game/combat/abilities/ability_registry.tres")


static func get_projectile_curve(
  start: Vector3, end: Vector3, arc_height_ratio: float = 0.15
) -> Curve3D:
  var curve := Curve3D.new()
  curve.bake_interval = 0.05

  var delta := end - start
  var horizontal := Vector3(delta.x, 0, delta.z)
  var horizontal_distance := horizontal.length()
  if horizontal_distance < 0.1:
    curve.add_point(start)
    curve.add_point(end)
    return curve

  var horizontal_dir := horizontal / horizontal_distance
  var arc_height := horizontal_distance * arc_height_ratio
  # Cubic Bezier peak sits at 3/4 the control-point height; compensate so the
  # rendered apex actually reaches arc_height.
  var control_height := arc_height * 4.0 / 3.0
  var tangent_horizontal := horizontal_dir * (horizontal_distance / 3.0)

  curve.add_point(start, Vector3.ZERO, tangent_horizontal + Vector3.UP * control_height)
  curve.add_point(end, -tangent_horizontal + Vector3.UP * control_height, Vector3.ZERO)
  return curve


static func sample_projectile_curve(
  arc_height_ratio: float,
  position: Vector3,
  target: GameObject,
  ray_position: Vector3,
  space_state: PhysicsDirectSpaceState3D
) -> bool:
  var curve := get_projectile_curve(position, ray_position, arc_height_ratio)
  var length := curve.get_baked_length()
  var samples := 20
  var prev := position
  for i in range(1, samples + 1):
    var t := length * float(i) / samples
    var p := curve.sample_baked(t)
    var arc_query := PhysicsRayQueryParameters3D.create(prev, p)
    var arc_result := space_state.intersect_ray(arc_query)
    if arc_result:
      var arc_hit_collider = arc_result.get("collider")
      var arc_hit_position = arc_result.get("position")
      if target:
        return arc_hit_collider == target
      if arc_hit_position.distance_to(ray_position) > 0.05:
        return false
    prev = p
  return true


static func check_line_of_sight(
  position: Vector3,
  target: GameObject,
  ray_position: Vector3,
  space_state: PhysicsDirectSpaceState3D
) -> bool:
  var query = PhysicsRayQueryParameters3D.create(position, ray_position)
  var result := space_state.intersect_ray(query)

  if not result:
    return true
  var hit_collider = result.get("collider")
  var hit_position = result.get("position")
  if target and hit_collider != target:
    return false
  elif not target and hit_collider and hit_position.distance_to(ray_position) > 0.05:
    return false
  return true


static func make_ability_entry(
  id: StringName, type: Globals.AbilitySourceType, source: Variant, slot: int = -1
) -> AbilityEntry:
  if not ABILITIES.has(id):
    return null

  var entry := AbilityEntry.new()
  entry.id = id
  entry.action = ABILITIES.load_entry(id)
  entry.source_type = type
  entry.source = source
  entry.source_slot = slot

  return entry


static func find_ability_by_id(id: StringName) -> Ability:
  if ABILITIES.has(id):
    return ABILITIES.load_entry(id)
  return null
