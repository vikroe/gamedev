class_name GameObjectData extends Resource

# Identity / faction
@export var display_name: String
@export var faction: Globals.Faction
@export var attack_string_id: StringName = &"attack"

# Health
@export var max_health: int = 1

# Turn / combat
@export var base_initiative: int = 0
@export var max_distance: float = 6.0
@export var max_action_points: int = 2

# Movement
@export var speed: float = 2.0
@export var angular_speed: float = 8.0

# Inventory
@export var carry_capacity: int = 50
@export var initial_items: Array[ItemStack]

# A scene that allows easy spawning through script
@export var scene: PackedScene = null

# Animator
@export var default_stance: StringName = &""
