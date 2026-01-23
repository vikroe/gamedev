class_name DragData extends Resource

enum Type {
  ITEM,
  EQUIPABLE,
  ABILITY,
  UNKNOWN,
}


var source: Node
var stack: int
var data: Variant
var data_type: Type = Type.ITEM


func _init(i_stack: int, i_data: Variant, i_source: Node) -> void:
  stack = i_stack
  data = i_data
  data_type = Type.UNKNOWN
  source = i_source
  
  if is_instance_of(i_data, EquipableData):
    data_type = Type.EQUIPABLE
  elif is_instance_of(i_data, ItemData):
    data_type = Type.ITEM
  elif is_instance_of(i_data, Ability):
    data_type = Type.ABILITY
