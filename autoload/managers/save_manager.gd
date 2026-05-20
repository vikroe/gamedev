extends Node

const SAVE_PATH := "user://autosave.save"
const TMP_PATH := "user://autosave.save.tmp"
const BAK_PATH := "user://autosave.save.bak"

var player: PlayerController = null
var turn_manager: TurnManager = null


func save_world() -> bool:
  if not player or not turn_manager:
    printerr("[SAVE_MANAGER]: Cannot save, player or turn_manager not registered.")
    return false

  var save_data := {
    "player": player.get_save_data(),
    "game_objects": EntityRegistry.gather_object_data(),
    "items": EntityRegistry.gather_item_data(),
    "turn_manager": turn_manager.get_save_data(),
  }

  var tmp_file := FileAccess.open(TMP_PATH, FileAccess.WRITE)
  if tmp_file == null:
    var err := FileAccess.get_open_error()
    printerr("[SAVE_MANAGER]: Failed to open temp save file (error %d)." % err)
    return false

  tmp_file.store_var(save_data)
  tmp_file.flush()
  tmp_file.close()

  if FileAccess.get_open_error() != OK:
    printerr("[SAVE_MANAGER]: Write to temp save file failed; aborting swap.")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH))
    return false

  var dir := DirAccess.open("user://")
  if dir == null:
    printerr("[SAVE_MANAGER]: Could not open user:// to finalize save.")
    return false

  if dir.file_exists(SAVE_PATH.get_file()):
    if dir.file_exists(BAK_PATH.get_file()):
      dir.remove(BAK_PATH.get_file())
    var bak_err := dir.rename(SAVE_PATH.get_file(), BAK_PATH.get_file())
    if bak_err != OK:
      printerr("[SAVE_MANAGER]: Failed to rotate previous save to .bak (error %d)." % bak_err)
      return false

  var swap_err := dir.rename(TMP_PATH.get_file(), SAVE_PATH.get_file())
  if swap_err != OK:
    printerr("[SAVE_MANAGER]: Failed to promote temp save to autosave (error %d)." % swap_err)
    return false

  return true


func load_world() -> bool:
  if not player or not turn_manager:
    printerr("[SAVE_MANAGER]: Cannot load, player or turn_manager not registered.")
    return false

  var path := _resolve_load_path()
  if path.is_empty():
    printerr("[SAVE_MANAGER]: No save file found at %s or %s." % [SAVE_PATH, BAK_PATH])
    return false

  var save_file := FileAccess.open(path, FileAccess.READ)
  if save_file == null:
    var err := FileAccess.get_open_error()
    printerr("[SAVE_MANAGER]: Failed to open save file %s (error %d)." % [path, err])
    return false

  var raw: Variant = save_file.get_var()
  save_file.close()

  if not raw is Dictionary:
    printerr("[SAVE_MANAGER]: Save file %s is corrupted (not a Dictionary)." % path)
    return false

  var save_data: Dictionary = raw
  EntityRegistry.apply_load_data(save_data.get("game_objects", {}))
  EntityRegistry.apply_item_load_data(save_data.get("items", {}))
  player.load_save_data(save_data.get("player", {}))
  turn_manager.load_save_data(save_data.get("turn_manager", {}))
  return true


func _resolve_load_path() -> String:
  if FileAccess.file_exists(SAVE_PATH):
    return SAVE_PATH
  if FileAccess.file_exists(BAK_PATH):
    printerr("[SAVE_MANAGER]: Main save missing, falling back to %s." % BAK_PATH)
    return BAK_PATH
  return ""
