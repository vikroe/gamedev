class_name ExtendedYarnOptionsPresenter extends YarnOptionsPresenter


func _create_option_buttons() -> void:
  for i in range(_current_options.size()):
    var option := _current_options[i]

    if hide_unavailable and not option.is_available:
      continue

    var item := _get_pooled_item()

    if item is Button:
      var button := item as Button
      button.text = "%d. %s" % [i + 1, option.text_without_character_name]
      button.disabled = not option.is_available
      var index := i
      var callback := func(): _select_option(index)
      _button_callbacks[button] = callback
      button.pressed.connect(callback)
    else:
      printerr("Not Implemented, use default yarn options presenter")

    if options_container != null:
      options_container.add_child(item)
    else:
      add_child(item)

    _option_buttons.append(item)
