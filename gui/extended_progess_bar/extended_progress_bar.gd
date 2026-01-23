class_name ExtendedProgressBar extends ProgressBar

@export var precision := 0

@onready var label: Label = $ProgressLabel


func _ready():
  show_percentage = false
  label.precision = precision


func on_value_changed(new_value: float, ..._rest):
  var magnitude = 10 ** precision
  var precise_value: float = roundf(new_value * magnitude) / magnitude
  label.value = precise_value
  value = precise_value


func initialize(maximum: float, current_value: float, update_value: Signal):
  self.max_value = maximum
  label.max_value = maximum
  
  value = current_value
  label.value = current_value
  
  update_value.connect(on_value_changed)
