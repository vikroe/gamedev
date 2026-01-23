extends VBoxContainer

@onready var label: Label = $Name
@onready var health_bar: ExtendedProgressBar = $EnemyHealthBar

var object: GameObject = null


func _ready() -> void:
  hide()


func set_hovered_object(new_object: GameObject):
  if object and object.health:
    object.health.health_changed.disconnect(health_bar.on_value_changed)
    
  if new_object == null:
    hide()
  else:
    show()
    label.text = new_object.name
    var health = new_object.health
    health_bar.initialize(
      health.max_health,
      health.current_health,
      health.health_changed
    )
  object = new_object
