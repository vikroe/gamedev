class_name DragSlot extends Control

signal preview_requested(preview: Control)
signal preview_cleared

#region OVERRIDABLE


func _build_payload() -> DragData:
  return null


func _build_preview(_drag_data: Variant) -> Control:
  var preview = DragPlaceholder.new()
  preview.fill(_drag_data.icon, _drag_data.name)
  return preview


func clear(_payload: DragData) -> void:
  pass


func _can_accept(_data: DragData) -> bool:
  return false


func _accept(_data: DragData) -> void:
  pass


#endregion
#region BUILT-IN


func _get_drag_data(_pos):
  var payload := _build_payload()
  if not payload:
    return null
  var preview := _build_preview(payload.data)
  if preview:
    preview_requested.emit(preview)
  return payload


func _can_drop_data(_pos, data: Variant) -> bool:
  return data is DragData and is_instance_valid(data.source) and _can_accept(data)


func _drop_data(_pos, data: Variant):
  var payload := data as DragData
  if payload.source != self and is_instance_valid(payload.source):
    payload.source.clear(payload)
    _accept(payload)


func _notification(what: int) -> void:
  if what == NOTIFICATION_DRAG_END:
    preview_cleared.emit()

#endregion
