class_name GameObjectContext extends RefCounted

var host: Node3D
var navigation_agent: NavigationAgent3D
var turn_agent: TurnAgent
var navigator: Navigator
var obstacle: NavigationObstacle3D
var collider: CollisionShape3D
var health: Health
var faction: Globals.Faction
var inventory: Inventory
var equipment_manager: EquipmentManager
var ability_caster: AbilityCaster
var attack_string_id: StringName
var rig: CharacterRig

# Optional fields
var behavior: Behavior
var world: World
var animator: Animator


## Fills the node fields from the direct children of [param owner_node], matched by type,
## and returns the children that need [code]setup()[/code].
func collect(owner_node: Node3D) -> Array[Node]:
  host = owner_node
  var components: Array[Node] = []
  for child in owner_node.get_children():
    if child is NavigationAgent3D:
      navigation_agent = _unique(navigation_agent, child)
    elif child is NavigationObstacle3D:
      obstacle = _unique(obstacle, child)
    elif child is CollisionShape3D:
      collider = _unique(collider, child)
    elif child is Navigator:
      navigator = _unique(navigator, child)
    elif child is TurnAgent:
      turn_agent = _unique(turn_agent, child)
    elif child is Health:
      health = _unique(health, child)
    elif child is Inventory:
      inventory = _unique(inventory, child)
    elif child is EquipmentManager:
      equipment_manager = _unique(equipment_manager, child)
    elif child is AbilityCaster:
      ability_caster = _unique(ability_caster, child)
    elif child is CharacterRig:
      rig = _unique(rig, child)
    elif child is Animator:
      animator = _unique(animator, child)
    elif child is Behavior:
      behavior = _unique(behavior, child)

    if child.has_method("setup"):
      components.append(child)
  return components


## Keeps the first node of a kind and reports any extra one, so a misplaced duplicate is visible.
func _unique(current: Node, candidate: Node) -> Node:
  if current:
    push_error(
      (
        "%s: %s has the same type as %s; keeping %s"
        % [host.name, candidate.name, current.name, current.name]
      )
    )
    return current
  return candidate
