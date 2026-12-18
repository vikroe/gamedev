class_name EquipableData extends ItemData

@export var attack_ability_string_id: StringName = &""
@export var weapon_type: Globals.WeaponType = Globals.WeaponType.ONE_HANDED_MELEE
@export var slot: Globals.EquipmentSlotType

@export var equip_offset: Transform3D = Transform3D.IDENTITY
@export var sheathe_offset: Transform3D = Transform3D.IDENTITY