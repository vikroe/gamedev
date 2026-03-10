class_name ItemData extends Resource

# Static data - will not change
@export var type: Globals.ItemType
@export var name: StringName
@export var base_value := 1
@export var weight := 0.1
@export var scene: PackedScene = null
@export var max_stack_size := 1
@export var icon: Texture2D = null

@export var consume_ability: StringName = &""
@export var modifiers: Array[AbilityModifier] = []

@export var ability_string_ids: Array[StringName] = []
