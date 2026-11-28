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
@export var attack_string_id: StringName = &"attack"

var origin: Vector3:
  get:
    return global_position + origin_offset
var faction: Globals.Faction
var pickup_distance := 2.0

var _context: GameObjectContext


func _enter_tree():
  add_to_group("game_objects")
  if not len(guid):
    printerr("[GAME OBJECT]: New object entered without GUID, generating a new one.")
    guid = name + "_" + str(get_instance_id())
  EntityRegistry.register(self)


func _ready():
  tree_exiting.connect(_deinitialize)
  var data := _get_resource_data()
  if data:
    faction = data.faction
    attack_string_id = data.attack_string_id

  _context = _build_context()
  if Utils.node_exists(navigator):
    navigator.setup(_context, data)

  if Utils.node_exists(turn_agent):
    turn_agent.setup(_context, data)
    Signals.safe_connect(turn_agent.encounter_joined, _on_combat_stance_update)
    Signals.safe_connect(turn_agent.encounter_left, _on_encounter_left)

  if Utils.node_exists(behavior):
    behavior.setup(_context, data)

  if Utils.node_exists(health):
    health.setup(_context, data)

  if Utils.node_exists(equipment_manager):
    equipment_manager.setup(_context, data)
    Signals.safe_connect(equipment_manager.equipment_updated, _on_combat_stance_update)

  if Utils.node_exists(ability_caster):
    ability_caster.setup(_context, data)

  if Utils.node_exists(animator):
    animator.setup(_context, data)

  if Utils.node_exists(inventory):
    inventory.setup(_context, data)


func _deinitialize():
  if turn_agent:
    turn_agent.deinitialize()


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
  if Utils.node_exists(world) and Utils.node_exists(behavior):
    behavior.bind_turn_manager(world.turn_manager)


func resolve_nav_target(interaction: InteractionResult) -> Vector3:
  if not interaction.needs_nav_query:
    return interaction.nav_target
  return await navigator.move_to_distance(
    interaction.target_position, interaction.min_distance, interaction.max_distance, true
  )


func execute_interaction(interaction: InteractionResult) -> void:
  if ability_caster and ability_caster.casting:
    return
  
  # if animator:
    # await animator.wait_for_one_shot()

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
      print("Picking up")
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


func track(target: Vector3, delta: float):
  navigator.face_toward(target, delta)


func can_cast_ability(
  id: String, target: GameObject, target_position: Vector3, use_arc: bool = false
) -> bool:
  if not ability_caster:
    return false
  return ability_caster.can_cast(id, target, target_position, use_arc)


func get_ability_guide(start: Vector3, end: Vector3, ability_id: String = "") -> Curve3D:
  var arc_height_ratio := 0.0
  var ability := AbilityUtils.find_ability_by_id(ability_id)
  if ability and ability.projectile:
    arc_height_ratio = ability.projectile.arc_height_ratio
  return AbilityUtils.get_projectile_curve(start, end, arc_height_ratio)


func _perform_interaction(interaction: InteractionResult) -> void:
  if not Utils.node_exists(interaction.collider):
    return
  match interaction.type:
    InteractionResult.Type.ITEM_PICKUP:
      if inventory:
        inventory.insert_item_node(interaction.collider)
    InteractionResult.Type.BIN_OPEN:
      interaction.collider.interact()


func _on_combat_stance_update():
  if Utils.node_exists(animator) and Utils.node_exists(turn_agent):
    if turn_agent.encounter:

      var weapon_type := Globals.WeaponType.UNARMED
      if Utils.node_exists(equipment_manager):
        weapon_type = equipment_manager.get_weapon_type()

      animator.assume_combat_stance(weapon_type)


func _on_encounter_left():
  if Utils.node_exists(animator):
    animator.return_to_default_stance()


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
