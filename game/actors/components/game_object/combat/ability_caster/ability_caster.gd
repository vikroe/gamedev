class_name AbilityCaster extends Node

signal cache_updated
signal ability_cast(entry: AbilityEntry)

const ABILITIES: Registry = preload("res://game/combat/abilities/ability_registry.tres")

var sources: Array[Callable] = []
var casting: bool = false

var _context: GameObjectContext

@onready var cached_abilities: Dictionary[String, AbilityEntry] = {}


func setup(context: GameObjectContext, _data: GameObjectData):
  sources = []
  if _context:
    if _context.equipment_manager:
      Signals.safe_disconnect(_context.equipment_manager.equipment_updated, update_cache)
    if _context.inventory:
      Signals.safe_disconnect(_context.inventory.inventory_updated, update_cache)

  _context = context
  if _context.equipment_manager:
    (
      sources
      . append_array(
        [
          _context.equipment_manager.get_attack_ability,
          _context.equipment_manager.get_equipment_abilities,
        ]
      )
    )
    Signals.safe_connect(_context.equipment_manager.equipment_updated, update_cache)
  if _context.inventory:
    sources.append_array([_context.inventory.get_consumable_abilities])
    Signals.safe_connect(_context.inventory.inventory_updated, update_cache)
  else:
    var unarmed_action = func unarmed_action():
      var entry = AbilityEntry.new()
      entry.id = ABILITIES.get_uid(_context.attack_string_id)
      entry.action = ABILITIES.load_entry(_context.attack_string_id)
      entry.source = _context.host
      entry.source_type = Globals.AbilitySourceType.CHARACTER
      return entry

    sources = [unarmed_action]
  update_cache()


func register_source(source: Callable) -> void:
  sources.append(source)
  update_cache()


func cast_ability(ability_id: String, target: GameObject, target_position: Vector3):
  var entry := cached_abilities.get(ability_id) as AbilityEntry
  if not entry or not _context or not _context.host or not _context.navigator:
    return
  var host := _context.host

  # Preparation before casting
  _context.navigator.interrupt()

  casting = true

  var ability := entry.action
  # Play the casting animation
  if ability.target_type != Globals.AbilityTargetType.SELF:
    var rotating = _context.navigator.look_at_point(target_position)
    if rotating:
      var result = await _context.navigator.target_reached
      if Signals.was_interrupted(result):
        casting = false
        return

  var modifiers := collect_modifiers(entry)

  # Play the casting animation
  if _context.animator:
    if ability.animation != &"":
      await _context.animator.one_shot_await(ability.animation)
    else:
      await _context.animator.one_shot_await("throw")

  if ability.projectile:
    var projectile_origin := host.origin as Vector3
    if _context.rig and is_instance_valid(_context.rig) and _context.rig.projectile_origin:
      projectile_origin = _context.rig.projectile_origin.global_position
    var curve := get_guide(projectile_origin, target_position, ability.projectile.arc_height_ratio)
    var instance = ability.projectile.instantiate(
      curve, _apply_effects.bind(ability, host, target, target_position, modifiers)
    )
    host.add_child(instance)
    await instance.hit
  else:
    _apply_effects(ability, host, target, target_position, modifiers)
  ability_cast.emit(entry)
  casting = false


static func collect_modifiers(entry: AbilityEntry) -> Array[AbilityModifier]:
  # Collect from source
  var source_modifiers: Array[AbilityModifier] = []
  match entry.source_type:
    Globals.AbilitySourceType.CONSUMABLE:
      if is_instance_valid(entry.source) and entry.source is ItemData:
        source_modifiers.append_array(entry.source.modifiers)

  return source_modifiers


# Triggered by signal when any sources is updated
func update_cache():
  var next: Dictionary[String, AbilityEntry] = {}

  for source in sources:
    var s = source.call()
    if s is Array:
      for a in s:
        if a:
          next[a.id] = a
    else:
      if s:
        next[s.id] = s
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
    push_warning(_context.host.name, " does not have ability ", id)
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


func get_guide(start: Vector3, end: Vector3, arc_height_ratio: float = 0.15) -> Curve3D:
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


func can_cast(
  ability_id: String, target: GameObject, target_position: Vector3, use_arc: bool = false
) -> bool:
  var ability := get_ability_by_id(ability_id)
  if not ability:
    return false

  if _context.turn_agent:
    if not _context.turn_agent.can_spend_action_points(ability.action_point_cost):
      return false
  return can_cast_from_position(ability, _context.host.origin, target, target_position, use_arc)


func can_cast_from_position(
  ability: Ability,
  position: Vector3,
  target: GameObject,
  ray_position: Vector3,
  use_arc: bool = false
):
  if ability.target_type == Globals.AbilityTargetType.SELF:
    return true
  if ability.target_type == Globals.AbilityTargetType.ENTITY and not target:
    return false
  if position.distance_to(ray_position) > ability.max_distance:
    return false

  var space_state := _context.host.get_world_3d().direct_space_state

  if use_arc and ability.projectile:
    var curve := get_guide(position, ray_position, ability.projectile.arc_height_ratio)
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


func _apply_effects(
  ability: Ability,
  origin: GameObject,
  target: GameObject,
  target_position: Vector3,
  modifiers: Array[AbilityModifier] = []
):
  for effect in ability.effects:
    var filtered := filter_modifiers(effect, modifiers)
    effect.apply(origin, target, target_position, filtered)


static func filter_modifiers(
  effect: ActionEffect, modifiers: Array[AbilityModifier]
) -> Array[AbilityModifier]:
  var result: Array[AbilityModifier] = []
  for mod in modifiers:
    match mod.target_type:
      Globals.ModifierTargetType.ALL:
        result.append(mod)
      Globals.ModifierTargetType.ID:
        if mod.target == effect.id:
          result.append(mod)
  return result


func find_casting_position(ability_id: StringName, target: GameObject, filter: Callable):
  var position = _context.host.position

  var max_distance := 10.0
  if _context.turn_agent:
    max_distance = _context.turn_agent.max_distance
  var ability := get_ability_by_id(ability_id)
  if not ability:
    return
  var check_firing_pos_score = func(posi: Vector3, dist: float, max_dist: float) -> float:
    if not can_cast_from_position(ability, posi, target, target.origin):
      return -INF
    return filter.call(posi, dist, max_dist)

  var sampler = NavigationManager.sampler
  var region := await NavigationManager.get_navigation_region(position)
  var node = sampler.closest_node_in_region(region, position)
  return sampler.bfs(node, max_distance, check_firing_pos_score)


func get_attack() -> AbilityEntry:
  if _context:
    if _context.equipment_manager and is_instance_valid(_context.equipment_manager):
      return _context.equipment_manager.get_attack_ability()
    elif _context.host is GameObject:
      return cached_abilities.get(_context.host.attack_string_id)
  return null


func debug_cast(ability_id: StringName, target: GameObject, target_position: Vector3):
  var entry := cached_abilities.get(ability_id) as AbilityEntry
  if not entry or not _context or not _context.host:
    return
  var host := _context.host

  casting = true

  var ability := entry.action
  var modifiers := collect_modifiers(entry)

  if ability.projectile:
    var projectile_origin := host.origin as Vector3
    var curve := get_guide(projectile_origin, target_position, ability.projectile.arc_height_ratio)
    var instance = ability.projectile.instantiate(
      curve, _apply_effects.bind(ability, host, target, target_position, modifiers)
    )
    host.add_child(instance)
    await instance.hit
  else:
    _apply_effects(ability, host, target, target_position, modifiers)
  ability_cast.emit(entry)
  casting = false
