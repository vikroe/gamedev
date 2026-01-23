class_name Draggable extends Control

signal dropped(mouse_position: Vector2)

@export var snap_to_origin := false
@export var locked := false

var _dragging := false
var _dragging_offset := Vector2.ZERO
var _original_position := Vector2.ZERO

func _gui_input(event: InputEvent) -> void:
  if not locked and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
    if event.is_pressed():
      _dragging = true
      _dragging_offset = get_global_mouse_position()
      _original_position = global_position
    else:
      if snap_to_origin:
        global_position = _original_position
      dropped.emit(get_global_mouse_position())
      _dragging = false
    accept_event()
  
  elif not locked and _dragging and event is InputEventMouseMotion:
    global_position += get_global_mouse_position() - _dragging_offset
    _dragging_offset = get_global_mouse_position()
    accept_event()
