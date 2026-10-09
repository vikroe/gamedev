class_name InteractionResolver extends Node3D

signal interaction_triggered(interaction: InteractionResult)

var current_interaction: InteractionResult
var cached_nav_point: Vector3 = Vector3.INF

var _selected_character: GameObject
var _cached_char_origin: Vector3 = Vector3.INF
var _nav_query_id: int = 0


func update(col: Node3D, hit_position: Vector3, ability: AbilityEntry = null) -> bool:
  if not Utils.node_exists(_selected_character):
    return false
  if not Utils.node_exists(col):
    return false

  var new_interaction := _resolve_interaction(col, hit_position, ability)

  var changed := (
    not current_interaction
    or current_interaction.collider != new_interaction.collider
    or current_interaction.type != new_interaction.type
    or new_interaction.type == InteractionResult.Type.ABILITY
    or new_interaction.type == InteractionResult.Type.MOVE
    or _selected_character.origin.distance_to(_cached_char_origin) > 0.1
  )
  if not changed:
    return false
  current_interaction = new_interaction
  _cached_char_origin = _selected_character.origin
  _request_nav_point()
  return true


func trigger() -> void:
  if not Utils.node_exists(_selected_character):
    return

  interaction_triggered.emit(current_interaction)
  _selected_character.execute_interaction(current_interaction)


func clear() -> void:
  current_interaction = null
  cached_nav_point = Vector3.INF
  _cached_char_origin = Vector3.INF


# Used strictly for guides - does not result in character movement
func _request_nav_point() -> void:
  if not Utils.node_exists(_selected_character):
    return

  if current_interaction.type == InteractionResult.Type.ABILITY:
    cached_nav_point = Vector3.INF
    return
  if not current_interaction.needs_nav_query:
    cached_nav_point = current_interaction.nav_target
    return
  _nav_query_id += 1
  var query_id := _nav_query_id
  var result = await _selected_character.resolve_nav_target(current_interaction)
  if query_id != _nav_query_id or not Utils.node_exists(_selected_character):
    return
  cached_nav_point = result


func _resolve_interaction(
  col: Node3D, hit_position: Vector3, ability: AbilityEntry = null
) -> InteractionResult:
  if not Utils.node_exists(_selected_character):
    return

  var result := InteractionResult.new()
  result.collider = col
  result.target_position = hit_position

  if ability:
    _resolve_ability_interaction(col, ability, result)

  elif col is Item and _selected_character.inventory:
    _set_proximity_target(result, col, InteractionResult.Type.ITEM_PICKUP)

  elif col is Bin:
    _set_proximity_target(result, col, InteractionResult.Type.BIN_OPEN, col.obstacle)

  elif col is GameObject and not col == self:
    var object = col as GameObject
    var relationship = Game.relationship_with(object.faction)
    if relationship == Globals.FactionRelationship.ENEMY:
      _resolve_ability_interaction(col, _selected_character.ability_caster.get_attack(), result)
    else:
      _set_proximity_target(result, col, InteractionResult.Type.SPEAK, object.obstacle)

  else:
    result.type = InteractionResult.Type.MOVE
    result.nav_target = hit_position

  return result


func _set_proximity_target(
  result: InteractionResult,
  target: Node3D,
  type: InteractionResult.Type,
  target_obstacle: NavigationObstacle3D = null
) -> void:
  if not Utils.node_exists(_selected_character):
    return

  var target_radius := NavigationManager.get_obstacle_radius(target_obstacle)
  var player_radius := (
    _selected_character.navigation_agent.radius if _selected_character.navigation_agent else 0.0
  )
  result.type = type
  result.target_position = target.global_position
  result.min_distance = target_radius + player_radius
  result.max_distance = result.min_distance + _selected_character.pickup_distance
  result.needs_nav_query = (
    _selected_character.origin.distance_to(target.global_position) > result.max_distance
  )


func _resolve_ability_interaction(
  target: Node3D, ability: AbilityEntry, interaction: InteractionResult
) -> void:
  if not Utils.node_exists(_selected_character):
    return

  interaction.type = InteractionResult.Type.ABILITY
  interaction.ability_id = ability.id
  interaction.ability_target = target if target is GameObject else null
  if ability.action.target_type == Globals.AbilityTargetType.SELF:
    interaction.ability_target = _selected_character
    interaction.target_position = _selected_character.origin
