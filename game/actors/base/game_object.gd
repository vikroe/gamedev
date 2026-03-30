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


func _on_player_world_click(pos: Vector3, col: Node3D, action: AbilityEntry) -> void:
  # Ability handling
  if action and ability_caster.cached_abilities.has(action.id):
    var target = col if col is GameObject else null
    var target_pos := pos
    if action.action.target_type == Globals.AbilityTargetType.SELF:
      target = self
      target_pos = origin
    if ability_caster.can_cast(action.id, target, target_pos):
      ability_caster.cast_ability(action.id, target, target_pos)
    return

  # Wait until casting is done before handling other items
  if animator:
    await animator.wait_for_one_shot()

  # Inventory handling
  if col is Item and inventory:
    if origin.distance_to(pos) > pickup_distance:
      navigator.move_to_distance(pos, 0.0, pickup_distance)
      await navigator.target_reached
    if origin.distance_to(pos) <= pickup_distance:
      navigator.look_at_point(pos)
      await navigator.target_reached
      inventory.insert_item_node(col)
    return

  if col is Bin:
    var bin_radius := col.obstacle.radius if col.obstacle else 0.0 as float
    var player_radius := navigation_agent.radius if navigation_agent else 0.0
    var min_distance := bin_radius + player_radius
    var interact_distance := min_distance + pickup_distance
    if origin.distance_to(pos) > interact_distance:
      navigator.move_to_distance(pos, min_distance, interact_distance)
      await navigator.target_reached
    if origin.distance_to(pos) <= interact_distance:
      navigator.look_at_point(pos)
      await navigator.target_reached
      col.open()
    return

  # Movement handling
  if turn_agent.encounter:
    var distance_offset = turn_agent.get_distance()
    if distance_offset <= 0.10 or not turn_agent.acting:
      return
    navigator.move_to_point(pos)
  else:
    navigator.move_to_point(pos)


func get_interaction_point(pos: Vector3, target: Node3D) -> Vector3:
  var to := pos
  if target is Item and inventory:
    if origin.distance_to(target.global_position) > pickup_distance:
      to = await navigator.move_to_distance(target.global_position, 0.0, pickup_distance, true)
  if target is Bin:
    var bin_radius := target.obstacle.radius if target.obstacle else 0.0 as float
    var player_radius := navigation_agent.radius if navigation_agent else 0.0
    var min_distance := bin_radius + player_radius
    var interact_distance := min_distance + pickup_distance
    if origin.distance_to(pos) > interact_distance:
      to = await navigator.move_to_distance(pos, min_distance, interact_distance, true)

  return to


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
