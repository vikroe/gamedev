extends Control

signal cast_requested(name: String)

@onready var button = $VBoxContainer/Cast
@onready var select: OptionButton = $VBoxContainer/AbilitySelect


func _ready() -> void:
  Signals.safe_connect(button.button_up, _on_button_pressed)


func _on_button_pressed():
  var option = select.selected
  if option >= 0 and option < select.item_count:
    print(select.get_item_text(option))
    cast_requested.emit(select.get_item_text(option))
