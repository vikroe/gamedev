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
var logger: GameLogger
