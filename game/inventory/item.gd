class_name Item extends RigidBody3D

const ITEMS = preload("res://game/inventory/items/item_registry.tres")

@export var data_string_id: StringName = &""
@export var guid: StringName = &""
var data: ItemData


func _enter_tree():
  if guid == &"":
    guid = StringName(name + "_" + str(get_instance_id()))
  EntityRegistry.register_item(self)


func _ready():
  data = ITEMS.load_entry(data_string_id)


func get_save_data() -> Dictionary:
  return {
    "id": data_string_id,
    "transform": global_transform,
  }


func load_save_data(save_data: Dictionary):
  if save_data.has("transform"):
    global_transform = save_data["transform"]
