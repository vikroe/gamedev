extends Node

@onready var outline_material: StandardMaterial3D = \
	preload("res://assets/materials/outline.tres")

var outlined_object: MeshInstance3D = null: set = _set_outlined_object

func _set_outlined_object(object: MeshInstance3D) -> void:
	if outlined_object and is_instance_valid(outlined_object):
		outlined_object.material_overlay = null
	outlined_object = object
	if object:
		object.material_overlay = outline_material
