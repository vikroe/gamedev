class_name GameObject extends CharacterBody3D

signal speach_started(target: GameObject)

const GAME_OBJECTS: Registry = preload("res://game/actors/data/game_object_registry.tres")

@export var navigation_agent: NavigationAgent3D
@export var turn_agent: TurnAgent
@export var navigator: Navigator
@export var obstacle: NavigationObstacle3D
@export var collider: CollisionShape3D
@export var health: Health
@export var animator: Animator
@export var character_rig: CharacterRig
@export var equipment_manager: EquipmentManager
@export var inventory: Inventory
@export var ability_caster: AbilityCaster
@export var behavior: Behavior
@export var resource_id: StringName = &""
@export var guid: StringName = &""

@export var origin_offset: Vector3 = Vector3.UP * 0.5
var origin: Vector3:
  get = _get_global_position

var attack_string_id: StringName = &"attack"
var faction: Globals.Faction
var angular_speed: float = 0.0
var pickup_distance := 2.0
var _context: GameObjectContext


func _enter_tree():
  add_to_group("game_objects")
  if not len(guid):
    printerr("[GAME OBJECT]: New object entered without GUID, generating a new one.")
    guid = name + "_" + str(get_instance_id())
  EntityRegistry.register(self)


func _get_global_position():
  return global_position + origin_offset


func _ready():
  tree_exiting.connect(_deinitialize)
  var data := _get_resource_data()
  if data:
    faction = data.faction
    attack_string_id = data.attack_string_id

  _context = _build_context()
  if navigator and is_instance_valid(navigator):
    navigator.setup(_context, data)

  if turn_agent and is_instance_valid(turn_agent):
    turn_agent.setup(_context, data)

  if behavior and is_instance_valid(behavior):
    behavior.setup(_context, data)

  if health and is_instance_valid(health):
    health.setup(_context, data)

  if equipment_manager and is_instance_valid(equipment_manager):
    equipment_manager.setup(_context, data)

  if ability_caster and is_instance_valid(ability_caster):
    ability_caster.setup(_context, data)

  if animator and is_instance_valid(animator):
    animator.setup(_context, data)

  if inventory and is_instance_valid(inventory):
    inventory.setup(_context, data)


func _build_context() -> GameObjectContext:
  var context := GameObjectContext.new()
  _populate_context(context)
  return context


func _populate_context(context: GameObjectContext):
  context.host = self
  context.navigation_agent = navigation_agent
  context.turn_agent = turn_agent
  context.navigator = navigator
  context.obstacle = obstacle
  context.collider = collider
  context.health = health
  context.animator = animator
  context.faction = faction
  context.inventory = inventory
  context.equipment_manager = equipment_manager
  context.ability_caster = ability_caster
  context.behavior = behavior
  context.rig = character_rig
  context.attack_string_id = attack_string_id


func _get_resource_data() -> GameObjectData:
  if resource_id == &"":
    return null
  return GAME_OBJECTS.load_entry(resource_id)


func check_in(world: World):
  if not world or not is_instance_valid(world):
    return
  if behavior and is_instance_valid(behavior):
    behavior.bind_turn_manager(world.turn_manager)


func _deinitialize():
  if turn_agent:
    turn_agent.deinitialize()


func resolve_interaction(
  col: Node3D, hit_position: Vector3, ability: AbilityEntry = null
) -> InteractionResult:
  var result := InteractionResult.new()
  result.collider = col
  result.target_position = hit_position

  if ability:
    _resolve_ability_interaction(col, ability, result)

  elif col is Item and inventory:
    _set_proximity_target(result, col, InteractionResult.Type.ITEM_PICKUP)

  elif col is Bin:
    _set_proximity_target(result, col, InteractionResult.Type.BIN_OPEN, col.obstacle)

  elif col is GameObject and not col == self:
    var object = col as GameObject
    var relationship = Game.relationship_with(object.faction)
    if relationship == Globals.FactionRelationship.ENEMY:
      _resolve_ability_interaction(col, ability_caster.get_attack(), result)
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
  var target_radius := NavigationManager.get_obstacle_radius(target_obstacle)
  var player_radius := navigation_agent.radius if navigation_agent else 0.0
  result.type = type
  result.target_position = target.global_position
  result.min_distance = target_radius + player_radius
  result.max_distance = result.min_distance + pickup_distance
  result.needs_nav_query = origin.distance_to(target.global_position) > result.max_distance


func _resolve_ability_interaction(
  target: Node3D, ability: AbilityEntry, interaction: InteractionResult
):
  interaction.type = InteractionResult.Type.ABILITY
  interaction.ability_id = ability.id
  interaction.ability_target = target if target is GameObject else null
  if ability.action.target_type == Globals.AbilityTargetType.SELF:
    interaction.ability_target = self
    interaction.target_position = origin


func resolve_nav_target(interaction: InteractionResult) -> Vector3:
  if not interaction.needs_nav_query:
    return interaction.nav_target
  return await navigator.move_to_distance(
    interaction.target_position, interaction.min_distance, interaction.max_distance, true
  )


func execute_interaction(interaction: InteractionResult) -> void:
  if ability_caster and ability_caster.casting:
    return
  if animator:
    await animator.wait_for_one_shot()

  if interaction.max_distance != 0.0:
    if origin.distance_to(interaction.target_position) > interaction.max_distance:
      navigator.move_to_distance(
        interaction.target_position, interaction.min_distance, interaction.max_distance
      )
      await navigator.target_reached
    if origin.distance_to(interaction.target_position) <= interaction.max_distance:
      if navigator.look_at_point(interaction.target_position):
        await navigator.target_reached
    if origin.distance_to(interaction.target_position) > interaction.max_distance:
      return

  match interaction.type:
    InteractionResult.Type.ITEM_PICKUP, InteractionResult.Type.BIN_OPEN:
      _perform_interaction(interaction)

    InteractionResult.Type.SPEAK:
      speach_started.emit(interaction.collider)

    InteractionResult.Type.ABILITY:
      if can_cast_ability(
        interaction.ability_id, interaction.ability_target, interaction.target_position, true
      ):
        ability_caster.cast_ability(
          interaction.ability_id, interaction.ability_target, interaction.target_position
        )

    InteractionResult.Type.MOVE:
      if turn_agent.encounter:
        var distance_offset = turn_agent.get_distance()
        if distance_offset <= 0.10 or not turn_agent.acting:
          return
      navigator.move_to_point(interaction.nav_target)


func track(target: Vector3):
  # TODO: Figure out how to do this with better animations
  navigator.look_at_point(target)
  pass


func can_cast_ability(
  id: String, target: GameObject, target_position: Vector3, use_arc: bool = false
) -> bool:
  if not ability_caster:
    return false
  return ability_caster.can_cast(id, target, target_position, use_arc)


func get_ability_guide(start: Vector3, end: Vector3, ability_id: String = "") -> Curve3D:
  var arc_height_ratio := 0.0
  if ability_id != "":
    var ability := ability_caster.get_ability_by_id(ability_id)
    if ability and ability.projectile:
      arc_height_ratio = ability.projectile.arc_height_ratio
  return ability_caster.get_guide(start, end, arc_height_ratio)


func _perform_interaction(interaction: InteractionResult) -> void:
  if not interaction.collider or not is_instance_valid(interaction.collider):
    return
  match interaction.type:
    InteractionResult.Type.ITEM_PICKUP:
      if inventory:
        inventory.insert_item_node(interaction.collider)
    InteractionResult.Type.BIN_OPEN:
      interaction.collider.interact()


#region save_utils
func get_save_data():
  var save_data = {
    "resource_id": resource_id,
    "transform": self.transform,
  }
  if turn_agent:
    save_data.set("turn_agent", turn_agent.get_save_data())
  if health:
    save_data.set("health", health.get_save_data())
  if inventory:
    save_data.set("inventory", inventory.get_save_data())
  if equipment_manager:
    save_data.set("equipment_manager", equipment_manager.get_save_data())
  if behavior:
    save_data.set("behavior", behavior.get_save_data())
  return save_data


func load_save_data(data: Dictionary):
  transform = data.get("transform", transform)
  if turn_agent and data.has("turn_agent"):
    turn_agent.load_save_data(data["turn_agent"])
  if health and data.has("health"):
    health.load_save_data(data["health"])
  if inventory and data.has("inventory"):
    inventory.load_save_data(data["inventory"])
  if equipment_manager and data.has("equipment_manager"):
    equipment_manager.load_save_data(data["equipment_manager"])
  if behavior and data.has("behavior"):
    behavior.load_save_data(data["behavior"])
#endregion
