class_name DragPreviewLayer extends CanvasLayer

var _preview: Control


func _ready() -> void:
  set_process(false)


func _process(_delta: float) -> void:
  if _preview:
    _preview.position = get_viewport().get_mouse_position() - _preview.size / 2


func register(slot: DragSlot) -> void:
  slot.preview_requested.connect(_show_preview)
  slot.preview_cleared.connect(_hide_preview)


func _show_preview(preview: Control) -> void:
  _hide_preview()
  _preview = preview
  add_child(_preview)
  _set_mouse_ignore(_preview)
  set_process(true)


func _hide_preview() -> void:
  if _preview and is_instance_valid(_preview):
    _preview.queue_free()
  _preview = null
  set_process(false)


func _set_mouse_ignore(control: Control) -> void:
  control.mouse_filter = Control.MOUSE_FILTER_IGNORE
  for child in control.get_children():
    if child is Control:
      _set_mouse_ignore(child)
