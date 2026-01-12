@tool
class_name ItemData extends ResourceWithUUID

# Static data - will not change
@export var name : StringName
@export var base_value := 1
@export var weight := 0.1
@export var scene: PackedScene = null
@export var max_stack_size := 1
@export var icon: Texture2D = null
