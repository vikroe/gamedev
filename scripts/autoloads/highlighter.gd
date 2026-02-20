extends Node

@onready var outline_material: StandardMaterial3D = \
  preload("res://assets/materials/outline.tres")

var outlined_object: GameObject = null: set = _set_outlined_object

func _set_outlined_object(_object: GameObject) -> void:
  pass
  #if outlined_object and outlined_object.mesh and is_instance_valid(outlined_object):
    #outlined_object.mesh.material_overlay = null
  #outlined_object = object
  #if object and object.mesh:
    #object.mesh.material_overlay = outline_material
