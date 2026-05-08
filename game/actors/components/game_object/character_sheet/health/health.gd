class_name Health extends Node

signal dies
signal health_changed

var max_health := 1
var current_health: int
var _context: GameObjectContext


func setup(context: GameObjectContext, data: GameObjectData):
  if _context and _context.animator:
    var animation_handler = _context.animator.health_animation_handler
    Signals.safe_disconnect(health_changed, animation_handler)

  _context = context
  if _context.animator:
    Signals.safe_connect(health_changed, _context.animator.health_animation_handler)

  # Setting data from resource
  if data:
    max_health = data.max_health
  current_health = max_health


func update_health(change: int):
  var new_health := current_health + change
  current_health = mini(max_health, maxi(new_health, 0))

  # Emit signals and handle death
  health_changed.emit(current_health, change)
  if current_health == 0:
    _die()


func _die():
  dies.emit()
  if _context and _context.host:
    _context.host.queue_free()

    if _context.host is Bin:
      WorldEvents.bin_destroyed.emit(_context.host)
    elif _context.host is GameObject:
      WorldEvents.game_object_died.emit(_context.host)

  else:
    owner.queue_free()


func get_save_data():
  return {"current_health": current_health, "max_health": max_health}


func load_save_data(data: Dictionary):
  max_health = data.get("max_health", max_health)
  current_health = data.get("current_health", current_health)
