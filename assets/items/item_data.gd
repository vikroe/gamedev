class_name ItemData extends Resource

# Static data - will not change
@export var base_value := 1
@export var weight := 0.1
@export var scene: PackedScene = null
@export var max_stack_size := 8

# Modifiable data
var stack_size = 0
