class_name AbilityCaster extends Node

signal cache_updated

@onready var cached_abilities: Dictionary[String, AbilityEntry] = {}
@export var turn_agent: TurnAgent

var sources: Array[Callable] = []

var _cached_curve: Curve3D = null

func cast_ability(ability_id: String, target: GameObject, target_position: Vector3):
  var ability := get_ability_by_id(ability_id)
  if not ability: return

  # Preparation before casting
  if owner.navigator.look_at_point(target_position):
    var result = await owner.navigator.target_reached
    if Signals.was_interrupted(result):
      return
  
  # Play the casting animation
  if owner.animator:
    await owner.animator.one_shot_await("ThrowOneShot")
  
  _apply_effects(ability, owner, target, target_position)
  if not _cached_curve: get_guide(owner.origin, target_position)
  if ability.projectile:
    var instance = ability.projectile.instantiate(
        _cached_curve, 
        _apply_effects.bind(ability, owner, target, target_position)
      )
    owner.add_child(instance)
  else:
    _apply_effects(ability, owner, target, target_position)


func register_equipment_manager(manager: EquipmentManager):
  sources = [
    manager.get_attack_ability,
    manager.get_equipment_abilities,
  ]
  manager.equipment_updated.connect(update_cache)


# Triggered by signal when any sources is updated
func update_cache():
  var next: Dictionary[String, AbilityEntry] = {}

  for source in sources:
    var s = source.call()
    if s is Array:
      for a in s:
        if a: next[a.id] = a
    else:
      if s: next[s.id] = s

  cached_abilities = next
  cache_updated.emit()


## Collects abilities from different sources on the player character:
##  - equipments
##  - base actions
##  - learned actions
func get_abilities() -> Array[AbilityEntry]:
  return cached_abilities.values()


func get_ability_by_id(id: String) -> Ability:
  if not cached_abilities.has(id):
    push_warning(owner.name, " does not have ability ", id)
    return null
  
  return cached_abilities[id].action


func _default_filter(x: AbilityEntry):
  if x:
    return true
  return false


func find_abilities(filter: Callable = _default_filter) -> Array[AbilityEntry]:
  var out: Array[AbilityEntry] = []
  var entries = get_abilities()
  print(entries)
  for entry in entries:
    if filter.call(entry):
      out.push_back(entry)
  return out


func get_guide(start: Vector3, end: Vector3) -> Curve3D:
  if not _cached_curve:
    _cached_curve = Curve3D.new()
    _cached_curve.bake_interval = 0.05
  _cached_curve.clear_points()
  
  var mid := start.lerp(end, 0.5) + Vector3.UP * 0.3
  var dir := (end - start).normalized()
  var distance := start.distance_to(end)
  
  _cached_curve.add_point(start)
  
  _cached_curve.add_point(mid)
  _cached_curve.set_point_in(1, -dir * (distance * 0.25))
  _cached_curve.set_point_out(1, dir * (distance * 0.25))
  
  _cached_curve.add_point(end)
  return _cached_curve


func can_cast(ability_id: String, target: GameObject, target_position: Vector3) -> bool:
  var ability := get_ability_by_id(ability_id)
  if not ability: return false

  return can_cast_from_position(ability, owner.origin, target, target_position)


func can_cast_from_position(ability: Ability, position: Vector3, target: GameObject, ray_position: Vector3):
  if ability.target_type == Globals.AbilityTargetType.ENTITY and not target:
    return false
  if position.distance_to(ray_position) > ability.max_distance:
    return false
  
  var query = PhysicsRayQueryParameters3D.create(position, ray_position)
  var result := (owner as Node3D).get_world_3d().direct_space_state.intersect_ray(query)
  
  if not result:
    return true
  
  var hit_collider = result.get('collider')
  var hit_position = result.get('position')
  if target and hit_collider != target:
    return false
  elif not target and hit_collider and hit_position.distance_to(ray_position) > 0.05:
    return false
  
  return true


func _apply_effects(ability: Ability, origin: GameObject, target: GameObject, target_position: Vector3):
  for effect in ability.effects:
    effect.apply(origin, target, target_position)
  _cached_curve = null


func find_casting_position(ability_id: StringName, target: Character, filter: Callable):
  var position = owner.position

  var max_distance := 10.0
  if turn_agent: max_distance = turn_agent.max_distance

  var ability := get_ability_by_id(ability_id)
  if not ability: return 

  var check_firing_pos_score = func (posi: Vector3, dist: float, max_dist: float) -> float:
    if not can_cast_from_position(ability, posi, target, target.origin):
      return -INF
    return filter.call(posi, dist, max_dist)

  var sampler = NavigationManager.sampler
  var region := await NavigationManager.get_navigation_region(position)
  var node = sampler.closest_node_in_region(region, position)
  return sampler.bfs(node, max_distance, check_firing_pos_score)
