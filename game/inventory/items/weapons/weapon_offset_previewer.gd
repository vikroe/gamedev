@tool
class_name WeaponOffsetPreviewer extends Node3D

@export var data: EquipableData:
  set(value):
    data = value
@export var sheathed := true
@export_tool_button("Load Offset", "Reload") var load_action = load_offset
@export_tool_button("Save Offset", "Save") var save_action = save_offset

var _model: Node3D

func _ready() -> void:
  if not Engine.is_editor_hint():
    queue_free()
    return
  _rebuild()


func load_offset() -> void:
  transform = data.sheathe_offset if sheathed else data.equip_offset


func save_offset() -> void:
  if sheathed:
    data.sheathe_offset = transform
  else:
    data.equip_offset = transform
  ResourceSaver.save(data)


func _rebuild() -> void:
  if _model:
    _model.queue_free()
    _model = null
  if data and data.scene and is_inside_tree():
    _model = data.scene.instantiate()
    add_child(_model)