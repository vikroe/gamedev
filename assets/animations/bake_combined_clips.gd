@tool
extends EditorScript
## Bakes draw and stow clips: an unsheathe followed by a combat enter, and a combat exit followed by a
## sheathe. The body poses match at the seam, the hands don't: the combat clips open both hands at
## idle, while the sheathe clips keep the drawing hand closed. A hand whose fingers differ at the seam
## is held at the combat grip through the combat part (that grip equals the sheathe clips' grip).
##
## Rifles have no authored raise or lower clips, so their draw and stow clips blend between the
## sheathe clip and the aim pose instead: a long crossfade, baked in so it only affects that stance.
##
## Method keys are copied from the source clips, shifted to their place in the baked clip. Add them
## to the sources: Keep Custom Tracks protects those on reimport, while a re-bake overwrites the
## output. Re-run after changing a source: open this script and use File > Run (Ctrl+Shift+X).

const HUMANOID := "res://assets/animations/humanoid/"
const OUT_DIR := HUMANOID + "combined/"
## Output name: [first clip, second clip]. The combat clip is the one not under sheathe/.
const RECIPES := {
  "draw_1h": ["sheathe/unsheathe_hips_right", "melee/combat_enter_1h"],
  "stow_1h": ["melee/combat_exit_1h", "sheathe/sheathe_hips_right"],
  "draw_2h": ["sheathe/unsheathe_back_right", "melee/combat_enter_2h"],
  "stow_2h": ["melee/combat_exit_2h", "sheathe/sheathe_back_right"],
  "draw_polearm": ["sheathe/unsheathe_back_right", "melee/combat_enter_polearm"],
  "stow_polearm": ["melee/combat_exit_polearm", "sheathe/sheathe_back_right"],
}
## Output name: [first, second]. The one not under sheathe/ is a pose, not played: the sheathe clip
## blends into its first frame (draw) or out of it (stow) over [constant BLEND_TIME].
const POSE_BLENDS := {
  "draw_rifle": ["sheathe/unsheathe_back_right", "firearms/aim_rifle"],
  "stow_rifle": ["firearms/aim_rifle", "sheathe/sheathe_back_right"],
}
## Length of a pose blend (seconds).
const BLEND_TIME := 0.4
const TRANSFORM_TYPES := [
  Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D
]
const FINGERS := ["Thumb", "Index", "Middle", "Ring", "Little"]
## A hand is held when one of its fingers differs by more than this at the seam (degrees).
const GRIP_MISMATCH_DEG := 10.0


func _run() -> void:
  bake()


static func bake() -> void:
  DirAccess.make_dir_recursive_absolute(OUT_DIR)
  var recipes := RECIPES.merged(POSE_BLENDS)
  for out_name: String in recipes:
    var sources: Array = recipes[out_name]
    var parts: Array[Animation] = []
    for source: String in sources:
      parts.append(load(HUMANOID + source + ".res"))
    var combat := 1 if (sources[0] as String).begins_with("sheathe/") else 0
    if out_name in POSE_BLENDS:
      parts[combat] = _pose_blend(parts, combat)
    var path := OUT_DIR + out_name + ".res"
    # Keep the UID the project knows the clip by, so references to it (e.g. stances) stay valid.
    var uid := ResourceLoader.get_resource_uid(path)
    # Refill the existing resource, so anything already holding it (e.g. in the editor) updates.
    var out := Animation.new()
    if ResourceLoader.exists(path):
      out = load(path)
    var held := _bake(out, parts, combat)
    var err := ResourceSaver.save(out, path)
    if err == OK:
      # Saving outside the editor writes no UID. A new clip gets one derived from its path and
      # contents, which stays the same on every bake until the editor registers it.
      if uid == ResourceUID.INVALID_ID:
        uid = ResourceUID.create_id_for_path(path)
      err = ResourceSaver.set_uid(path, uid)
    print(
      (
        "%s: %s + %s, %.2fs, held hands %s, save %s"
        % [path, sources[0], sources[1], out.length, held, error_string(err)]
      )
    )
  if Engine.is_editor_hint():
    EditorInterface.get_resource_filesystem().scan()


## Fills [param out] with the two [param parts] back to back. [param combat] is the index of the
## combat clip, or of the pose blend (whose hands always match at the seam). Returns the hands held at
## the combat grip.
static func _bake(out: Animation, parts: Array[Animation], combat: int) -> Array[String]:
  var offsets := [0.0, parts[0].length]
  out.clear()
  out.length = parts[0].length + parts[1].length
  out.step = parts[0].step
  var held := _mismatched_hands(parts, combat)
  for track: Array in _transform_tracks(parts):
    var path: NodePath = track[0]
    var type: int = track[1]
    var dst := out.add_track(type)
    out.track_set_path(dst, path)
    var hold := _hand(path) in held
    # The second part goes in last, so its key at the seam replaces the first part's.
    for i in 2:
      var anim := parts[i]
      var src := anim.find_track(path, type)
      var start: float = offsets[i]
      if i == combat and hold:
        var grip: Variant = _value(anim, path, type, _far_end(parts, combat))
        if grip == null:
          grip = _seam_value(parts, 1 - i, path, type)
        out.track_insert_key(dst, start, grip)
        out.track_insert_key(dst, start + anim.length, grip)
      elif src >= 0:
        out.track_set_interpolation_type(dst, anim.track_get_interpolation_type(src))
        for k in anim.track_get_key_count(src):
          out.track_insert_key(
            dst,
            start + anim.track_get_key_time(src, k),
            anim.track_get_key_value(src, k),
            anim.track_get_key_transition(src, k)
          )
      else:
        # Tracks the importer dropped as constant: hold the other part's value at the seam.
        var value: Variant = _seam_value(parts, 1 - i, path, type)
        out.track_insert_key(dst, start, value)
        out.track_insert_key(dst, start + anim.length, value)
  _copy_method_keys(out, parts, offsets)
  return held


## A [constant BLEND_TIME] clip that blends, eased in and out, between the sheathe clip's pose at the
## seam and the first frame of the pose at [param parts][[param pose]]. Each bone is interpolated
## separately, like a crossfade.
static func _pose_blend(parts: Array[Animation], pose: int) -> Animation:
  var clip := parts[1 - pose]
  var blend := Animation.new()
  blend.length = BLEND_TIME
  blend.step = clip.step
  var frames := maxi(roundi(BLEND_TIME / clip.step), 1)
  for track: Array in _transform_tracks(parts):
    var path: NodePath = track[0]
    var type: int = track[1]
    var seam: Variant = _seam_value(parts, 1 - pose, path, type)
    var target: Variant = _value(parts[pose], path, type, 0.0)
    # A track missing on one side holds the other side's value, as in _bake.
    var ends := [seam if seam != null else target, target if target != null else seam]
    if pose == 0:
      ends.reverse()
    var dst := blend.add_track(type)
    blend.track_set_path(dst, path)
    for f in frames + 1:
      var weight := smoothstep(0.0, 1.0, float(f) / frames)
      blend.track_insert_key(dst, BLEND_TIME * f / frames, _mix(ends[0], ends[1], weight, type))
  return blend


static func _mix(from: Variant, to: Variant, weight: float, type: int) -> Variant:
  if type == Animation.TYPE_ROTATION_3D:
    return (from as Quaternion).slerp(to, weight)
  return (from as Vector3).lerp(to, weight)


## Union of the parts' transform tracks as [path, type], in order of first appearance.
static func _transform_tracks(parts: Array[Animation]) -> Array[Array]:
  var tracks: Array[Array] = []
  var seen := {}
  for anim in parts:
    for t in anim.get_track_count():
      var type := anim.track_get_type(t)
      if type == Animation.TYPE_METHOD:
        continue
      if type not in TRANSFORM_TYPES:
        push_error("%s: track %d has unsupported type %d" % [anim.resource_path, t, type])
        continue
      var key := "%s|%d" % [anim.track_get_path(t), type]
      if not seen.has(key):
        seen[key] = true
        tracks.append([anim.track_get_path(t), type])
  return tracks


## Hands with a finger that differs by more than [constant GRIP_MISMATCH_DEG] at the seam. Warns when
## holding would not fix it, i.e. the sheathe clip's grip differs from the combat clip's far end.
static func _mismatched_hands(parts: Array[Animation], combat: int) -> Array[String]:
  var held: Array[String] = []
  var check := {}
  for track: Array in _transform_tracks(parts):
    var path: NodePath = track[0]
    if track[1] != Animation.TYPE_ROTATION_3D or _hand(path) == "":
      continue
    var a: Variant = _seam_value(parts, 0, path, Animation.TYPE_ROTATION_3D)
    var b: Variant = _seam_value(parts, 1, path, Animation.TYPE_ROTATION_3D)
    if a == null or b == null:
      continue
    if rad_to_deg((a as Quaternion).angle_to(b)) > GRIP_MISMATCH_DEG and _hand(path) not in held:
      held.append(_hand(path))
    check[path] = [a, b]
  for path: NodePath in check:
    if _hand(path) not in held:
      continue
    var grip: Variant = _value(
      parts[combat], path, Animation.TYPE_ROTATION_3D, _far_end(parts, combat)
    )
    var sheathe_seam: Quaternion = check[path][1 - combat]
    if grip != null and rad_to_deg(sheathe_seam.angle_to(grip)) > GRIP_MISMATCH_DEG:
      push_warning("%s: held grip still differs at the seam" % path)
  return held


static func _copy_method_keys(out: Animation, parts: Array[Animation], offsets: Array) -> void:
  for i in parts.size():
    var anim := parts[i]
    for t in anim.get_track_count():
      if anim.track_get_type(t) != Animation.TYPE_METHOD:
        continue
      var dst := out.find_track(anim.track_get_path(t), Animation.TYPE_METHOD)
      if dst < 0:
        dst = out.add_track(Animation.TYPE_METHOD)
        out.track_set_path(dst, anim.track_get_path(t))
      for k in anim.track_get_key_count(t):
        var key := {
          "method": anim.method_track_get_name(t, k), "args": anim.method_track_get_params(t, k)
        }
        out.track_insert_key(dst, offsets[i] + anim.track_get_key_time(t, k), key)


## "Left" or "Right" for a finger bone track, "" otherwise.
static func _hand(path: NodePath) -> String:
  var bone := String(path.get_concatenated_subnames())
  if not FINGERS.any(func(finger: String) -> bool: return bone.contains(finger)):
    return ""
  return "Left" if bone.begins_with("Left") else "Right"


## Time in the combat clip at its end away from the seam (the combat idle pose).
static func _far_end(parts: Array[Animation], combat: int) -> float:
  return parts[combat].length if combat == 1 else 0.0


## Value of [param parts][[param index]] at the seam, or null when it has no such track.
static func _seam_value(parts: Array[Animation], index: int, path: NodePath, type: int) -> Variant:
  return _value(parts[index], path, type, parts[0].length if index == 0 else 0.0)


static func _value(anim: Animation, path: NodePath, type: int, time: float) -> Variant:
  var t := anim.find_track(path, type)
  if t < 0:
    return null
  match type:
    Animation.TYPE_POSITION_3D:
      return anim.position_track_interpolate(t, time)
    Animation.TYPE_ROTATION_3D:
      return anim.rotation_track_interpolate(t, time)
    Animation.TYPE_SCALE_3D:
      return anim.scale_track_interpolate(t, time)
  return null
