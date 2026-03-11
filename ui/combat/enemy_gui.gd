extends VBoxContainer

var object: GameObject = null

@onready var label: Label = $Name
@onready var health_bar: ExtendedProgressBar = $EnemyHealthBar


func _ready() -> void:
  hide()


func set_hovered_object(new_object: Node3D):
  if object and object.health:
    Signals.safe_disconnect(object.health.health_changed, health_bar.on_value_changed)
  if not new_object is GameObject:
    hide()
    return
  var hovered_game_object := new_object as GameObject
  if hovered_game_object == null:
    hide()
  else:
    show()
    label.text = hovered_game_object.name
    var health = hovered_game_object.health
    health_bar.initialize(health.max_health, health.current_health, health.health_changed)
  object = hovered_game_object
