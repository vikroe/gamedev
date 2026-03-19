class_name CursorLabel extends PanelContainer

@export var offset := Vector2(30, 20)
@onready var _label := $MarginContainer/Label as Label


func _ready() -> void:
  visible = false


func _physics_process(_d: float) -> void:
  var mouse_position = get_global_mouse_position()
  position = mouse_position + offset


func on_new_hover(object: Node3D):
  if not object:
    visible = false
    return

  if object is Item:
    _show_label(object.data.name)
  if object is Bin:
    _show_label("Chest")


func _show_label(text: String):
  _label.text = text
  visible = true
  size = Vector2.ZERO
