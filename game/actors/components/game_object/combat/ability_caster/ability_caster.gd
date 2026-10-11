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
    printerr("[ABILITY CASTER]: setup can only be run once")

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
  else:
    var unarmed_action = func unarmed_action():
      return AbilityUtils.make_ability_entry(
        _context.attack_string_id,
        Globals.AbilitySourceType.CHARACTER,
        _context.host
      )

    sources = [unarmed_action]

  if _context.inventory:
    sources.append_array([_context.inventory.get_consumable_abilities])
    Signals.safe_connect(_context.inventory.inventory_updated, update_cache)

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
  # Rotate to target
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
    var curve := AbilityUtils.get_projectile_curve(
      projectile_origin,
      target_position,
      ability.projectile.arc_height_ratio
    )
    var instance = ability.projectile.instantiate(
      curve, _apply_effects.bind(ability, host, target, target_position, modifiers)
    )
    host.add_child(instance)
    await instance.hit
  else:
    _apply_effects(ability, host, target, target_position, modifiers)
  ability_cast.emit(entry)
  casting = false


func collect_modifiers(entry: AbilityEntry) -> Array[AbilityModifier]:
  # Collect from source
  var source_modifiers: Array[AbilityModifier] = []
  match entry.source_type:
    Globals.AbilitySourceType.CONSUMABLE:
      if is_instance_valid(entry.source) and entry.source is ItemData:
        source_modifiers.append_array(entry.source.modifiers)

  return source_modifiers


# Triggered by signal when any sources is updated
func update_cache():
  var new_cache: Dictionary[String, AbilityEntry] = {}

  for source in sources:
    var source_list = source.call()
    if source_list is Array:
      for ability in source_list:
        if ability:
          new_cache[ability.id] = ability
    else:
      if source_list:
        new_cache[source_list.id] = source_list
  cached_abilities = new_cache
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
  for entry in entries:
    if filter.call(entry):
      out.push_back(entry)
  return out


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
) -> bool:
  if ability.target_type == Globals.AbilityTargetType.SELF:
    return true
  if ability.target_type == Globals.AbilityTargetType.ENTITY and not target:
    return false
  if position.distance_to(ray_position) > ability.max_distance:
    return false

  var space_state := _context.host.get_world_3d().direct_space_state
  if use_arc and ability.projectile:
    return AbilityUtils.sample_projectile_curve(
      ability.projectile.arc_height_ratio,
      position,
      target,
      ray_position,
      space_state
    )

  return AbilityUtils.check_line_of_sight(
    position,
    target,
    ray_position,
    space_state
  )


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
