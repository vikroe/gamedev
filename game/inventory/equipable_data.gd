class_name EquipableData extends ItemData

@export var attack_ability_string_id: StringName = &""
@export var weapon_type: Globals.WeaponType = Globals.WeaponType.ONE_HANDED_MELEE
@export var accepted_slots: Array[Globals.EquipmentSlotType] = []
@export var equip_offset: Transform3D = Transform3D.IDENTITY
