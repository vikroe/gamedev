@tool
class_name ResourceWithUUID extends Resource

@export var uuid: String = "": 
    set(new_uuid):
        uuid = new_uuid

        if Engine.is_editor_hint() and uuid.is_empty():
            uuid = _new_uuid_v4()
            notify_property_list_changed()


func _new_uuid_v4():
    var crypto := Crypto.new()
    var b := crypto.generate_random_bytes(16)
    b[6] = (b[6] & 0x0F) | 0x40
    b[8] = (b[8] & 0x3F) | 0x80
    var h := b.hex_encode()
    return "%s-%s-%s-%s-%s" % [h.substr(0,8), h.substr(8,4), h.substr(12,4), h.substr(16,4), h.substr(20,12)]