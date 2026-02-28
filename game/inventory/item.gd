class_name Item extends RigidBody3D

@export var _data_path: StringName = ""
var data: ItemData


func _ready():
  data = load(_data_path)
