class_name AbilityModifier extends Resource

@export var target_type: Globals.ModifierTargetType ## How targeted effects are determined
@export var target: Variant                         ## Target value used for filtering, not used for type ALL
@export var ability_type: Globals.AbilityRole       ## Filter for ability roles - eg. weapon attacks
@export var ability_id: StringName                  ## ID of targeted ability 
@export var type: Globals.ModifiedStat              ## How the effect is affected
@export var value: int                              ## Value of the modifier