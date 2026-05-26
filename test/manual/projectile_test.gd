extends Node3D

const ABILITIES = preload("res://game/combat/abilities/ability_registry.tres")

var abilities: Dictionary[StringName, Resource]

@onready var caster: GameObject = $Caster
@onready var receiver: GameObject = $Receiver
@onready var ui: Control = $Control


func _ready() -> void:
  Signals.safe_connect(ui.cast_requested, _on_cast_requested)
  abilities = ABILITIES.load_all_blocking() as Dictionary[StringName, Resource]
  caster.ability_caster.register_source(get_abilities)


func _unhandled_input(event: InputEvent) -> void:
  if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
    get_tree().quit()


func _on_cast_requested(ability_name: String):
  caster.ability_caster.debug_cast(ability_name, receiver, receiver.origin)


func get_abilities() -> Array[AbilityEntry]:
  var list: Array[AbilityEntry] = []
  for ability in abilities.keys():
    print(ability)
    var entry := AbilityEntry.new()
    entry.id = ability
    entry.action = abilities[ability]
    entry.source_type = Globals.AbilitySourceType.CHARACTER
    entry.source = caster

    list.push_back(entry)
  return list
