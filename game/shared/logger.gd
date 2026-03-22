class_name GameLogger extends RefCounted

var enabled: bool = true

var _owner_name: String
var _component: String
var _parent: GameLogger


func _init(owner_name: String, component: String = "", parent: GameLogger = null):
  _owner_name = owner_name
  _component = component
  _parent = parent


func is_enabled() -> bool:
  if _parent:
    return _parent.is_enabled()
  return enabled


func for_component(component_name: String) -> GameLogger:
  return GameLogger.new(_owner_name, component_name, self)


func _get_timestamp() -> String:
  var t := Time.get_time_dict_from_system()
  return "[%02d:%02d:%02d]" % [t.hour, t.minute, t.second]


func _format(message: String) -> String:
  if _component != "":
    return "%s [%s] [%s]: %s" % [_get_timestamp(), _owner_name, _component, message]
  return "%s [%s]: %s" % [_get_timestamp(), _owner_name, message]


func debug(message: String) -> void:
  if not is_enabled():
    return
  print(_format(message))


func info(message: String) -> void:
  if not is_enabled():
    return
  print(_format(message))


func warn(message: String) -> void:
  if not is_enabled():
    return
  push_warning(_format(message))


func err(message: String) -> void:
  if not is_enabled():
    return
  push_error(_format(message))
