class_name GameObject extends CharacterBody3D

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

@export var attack_string_id: StringName = &"attack"
@export var faction: Globals.Faction

@export var guid: StringName = &""
@export var origin_offset: Vector3 = Vector3.UP * 0.5

var origin: Vector3:
  get = _get_global_position
var angular_speed: float = 0.0
var pickup_distance := 2.0
var _context: GameObjectContext


func _enter_tree():
  add_to_group("game_objects")
  if not len(guid):
    guid = name + "_" + str(get_instance_id())
  SaveManager.register_object(self)


func _get_global_position():
  return global_position + origin_offset


func _ready():
  tree_exiting.connect(_deinitialize)
  _context = _build_context()

  if navigator and is_instance_valid(navigator):
    navigator.setup(_context)

  if turn_agent and is_instance_valid(turn_agent):
    turn_agent.setup(_context)

  if behavior and is_instance_valid(behavior):
    behavior.setup(_context)

  if health and is_instance_valid(health):
    health.setup(_context)

  if equipment_manager and is_instance_valid(equipment_manager):
    equipment_manager.setup(_context)

  if ability_caster and is_instance_valid(ability_caster):
    ability_caster.setup(_context)

  if animator and is_instance_valid(animator):
    animator.setup(_context)

  if inventory and is_instance_valid(inventory):
    inventory.setup(_context)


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
    result.type = InteractionResult.Type.ABILITY
    result.ability_id = ability.id
    result.ability_target = col if col is GameObject else null
    if ability.action.target_type == Globals.AbilityTargetType.SELF:
      result.ability_target = self
      result.target_position = origin

  elif col is Item and inventory:
    result.type = InteractionResult.Type.ITEM_PICKUP
    result.target_position = col.global_position
    result.max_distance = pickup_distance
    result.needs_nav_query = origin.distance_to(col.global_position) > pickup_distance

  elif col is Bin:
    var bin_radius := col.obstacle.radius if col.obstacle else 0.0 as float
    var player_radius := navigation_agent.radius if navigation_agent else 0.0
    result.type = InteractionResult.Type.BIN_OPEN
    result.target_position = col.global_position
    result.min_distance = bin_radius + player_radius
    result.max_distance = result.min_distance + pickup_distance
    result.needs_nav_query = (origin.distance_to(col.global_position) > result.max_distance)

  else:
    result.type = InteractionResult.Type.MOVE
    result.nav_target = hit_position

  return result


func resolve_nav_target(result: InteractionResult) -> Vector3:
  if not result.needs_nav_query:
    return result.nav_target
  return await navigator.move_to_distance(
    result.target_position, result.min_distance, result.max_distance, true
  )


func execute_interaction(result: InteractionResult) -> void:
  if animator:
    await animator.wait_for_one_shot()

  match result.type:
    InteractionResult.Type.ITEM_PICKUP, InteractionResult.Type.BIN_OPEN:
      if origin.distance_to(result.target_position) > result.max_distance:
        navigator.move_to_distance(result.target_position, result.min_distance, result.max_distance)
        await navigator.target_reached
      if origin.distance_to(result.target_position) <= result.max_distance:
        navigator.look_at_point(result.target_position)
        await navigator.target_reached
        _perform_interaction(result)

    InteractionResult.Type.ABILITY:
      if ability_caster.can_cast(result.ability_id, result.ability_target, result.target_position):
        ability_caster.cast_ability(
          result.ability_id, result.ability_target, result.target_position
        )

    InteractionResult.Type.MOVE:
      if turn_agent.encounter:
        var distance_offset = turn_agent.get_distance()
        if distance_offset <= 0.10 or not turn_agent.acting:
          return
      navigator.move_to_point(result.nav_target)


func can_cast_ability(id: String, target: GameObject, target_position: Vector3) -> bool:
  if not ability_caster:
    return false
  return ability_caster.can_cast(id, target, target_position)


func get_ability_guide(start: Vector3, end: Vector3) -> Curve3D:
  return ability_caster.get_guide(start, end)


func _perform_interaction(result: InteractionResult) -> void:
  if not result.collider or not is_instance_valid(result.collider):
    return
  match result.type:
    InteractionResult.Type.ITEM_PICKUP:
      if inventory:
        inventory.insert_item_node(result.collider)
    InteractionResult.Type.BIN_OPEN:
      result.collider.open()


#region save_utils
func get_save_data():
  var save_data = {
    "lifecycle": SaveManager.LifeCycle.PRESENT,
    "transform": self.transform,
  }
  if turn_agent:
    save_data.set("turn_agent", turn_agent.get_save_data())
  if health:
    save_data.set("health", health.get_save_data())
  return save_data


func load_save_data(data: Dictionary):
  transform = data.get("transform", transform)
  if turn_agent and data.has("turn_agent"):
    turn_agent.load_save_data(data["turn_agent"])
  if health and data.has("health"):
    health.load_save_data(data["health"])
#endregion
