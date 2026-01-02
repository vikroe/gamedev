class_name DragPlaceholder extends Control


func _ready() -> void:
    size = Vector2(64, 64)
    offset_left = -32
    offset_right = -32


func fill(icon: Texture2D, item_name: String) -> void:
    if not icon:
        var label = Label.new()
        label.text = item_name
        label.position.x = -size.x / 2
        add_child(label)
    else:
        var texture_rect = TextureRect.new()
        texture_rect.texture = icon
        texture_rect.position = -size / 2
        add_child(texture_rect)