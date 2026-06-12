"""
Mixamo -> Godot animation-library prep  (Blender 5.1)
=====================================================

What it does, in order:
  1. Imports every .fbx in a folder. Mixamo rigs arrive at ~0.01
     object scale. The script does NOT apply scale -- that is what
     corrupts the Hips location keyframes. Leave it at 0.01 and set
     the final scale in Godot's import dock instead (see notes at
     the bottom of this file).
  2. Strips the "mixamorig:" prefix from:
        - bones on the target armature
        - vertex groups on every mesh
        - the F-curve DATA PATHS inside every action
     (that third item is the one people forget; without it the
      renamed bones have no animation pointing at them)
  3. Removes root motion from locomotion clips: cancels positional
     travel AND net turning on the Hips, so characters animate in
     place. DETREND keeps the natural sway/rock; FLATTEN pins them.
  4. Consolidates: deletes every armature except one target, plus
     their meshes. Actions survive as datablocks (fake user set)
     and stay usable because all Mixamo skeletons are identical.
  5. Optionally exports a single .glb with one glTF animation per
     action -- ready to drop into a Godot AnimationLibrary.

Run from the Scripting workspace (Text Editor > Run Script) or
  blender --background --python mixamo_to_godot.py
Edit the CONFIG block first.
"""

import bpy
import os
from bpy_extras import anim_utils
from mathutils import Quaternion, Vector

# ------------------------------- CONFIG -------------------------------
DO_IMPORT   = True
FBX_FOLDER  = r"C:\path\to\your\mixamo\fbx"     # folder containing the .fbx files
PREFIX      = "mixamorig:"
TARGET_NAME = ""            # leave "" to auto-pick the first armature found
DO_EXPORT   = True
EXPORT_PATH = r"C:\path\to\output\animations.glb"

# -- root motion --------------------------------------------------------
REMOVE_ROOT_MOTION  = True
ROOT_MOTION_MODE    = 'DETREND'  # 'DETREND' keeps sway/rock & removes drift | 'FLATTEN' pins to frame 1
DO_TRANSLATION      = True       # cancel positional travel (forward / lateral)
DO_ROTATION         = True       # cancel net turning (heading change)
ROOT_BONE           = "Hips"     # matches "Hips" and "mixamorig:Hips"
UP_AXIS_INDEX       = 1          # bone-local up axis; 1 (=Y) with automatic_bone_orientation
KEEP_VERTICAL       = True       # keep up/down bob (translation only); False = pin all 3 axes
LOCOMOTION_KEYWORDS = ["run", "walk", "jog", "sprint", "strafe"]  # [] = apply to every action
# ----------------------------------------------------------------------


def import_all_fbx(folder):
    """Import each FBX with correct bone roll. Mixamo comes in at
    ~0.01 object scale; we leave that alone and rescale in Godot."""
    for fname in sorted(os.listdir(folder)):
        if not fname.lower().endswith(".fbx"):
            continue
        path = os.path.join(folder, fname)
        bpy.ops.import_scene.fbx(
            filepath=path,
            automatic_bone_orientation=True,   # Armature > Automatic Bone Orientation
            use_anim=True,
        )
        # name the just-imported action after the source file
        clip = os.path.splitext(fname)[0]
        for obj in bpy.context.selected_objects:
            ad = getattr(obj, "animation_data", None)
            if obj.type == 'ARMATURE' and ad and ad.action:
                ad.action.name = clip


def iter_fcurves(action):
    """5.x-safe F-curve iteration. The legacy `action.fcurves`
    property was removed in Blender 5.0; curves now live in the
    channelbag of each slot."""
    for slot in action.slots:
        cbag = anim_utils.action_get_channelbag_for_slot(action, slot)
        if cbag:
            for fc in cbag.fcurves:
                yield fc


def strip_prefix_everywhere(target):
    # 1. bones on the target armature
    for pbone in target.pose.bones:
        if pbone.name.startswith(PREFIX):
            pbone.name = pbone.name[len(PREFIX):]

    # 2. vertex groups on all meshes (extras get deleted later; harmless)
    for obj in bpy.data.objects:
        if obj.type == 'MESH':
            for vg in obj.vertex_groups:
                if vg.name.startswith(PREFIX):
                    vg.name = vg.name[len(PREFIX):]

    # 3. data paths inside every action, so they hit the renamed bones
    for action in bpy.data.actions:
        for fc in iter_fcurves(action):
            if PREFIX in fc.data_path:
                fc.data_path = fc.data_path.replace(PREFIX, "")
        action.use_fake_user = True   # protect actions from being purged


def _shift_key(kp, dy):
    """Move a keyframe and its handles together, preserving tangents."""
    kp.co[1] += dy
    kp.handle_left[1] += dy
    kp.handle_right[1] += dy


def _twist(q, axis):
    """Twist component of quaternion q about `axis` (swing-twist split)."""
    v = Vector((q.x, q.y, q.z))
    proj = v.dot(axis) * axis
    tw = Quaternion((q.w, proj.x, proj.y, proj.z))
    if tw.dot(tw) < 1e-12:          # singularity (no twist) -> identity
        return Quaternion()
    tw.normalize()
    return tw


def _is_root(data_path, suffix):
    return data_path.endswith(suffix) and (ROOT_BONE + '"]') in data_path


def remove_root_motion(action):
    """Cancel positional travel and/or net turning on the root bone so
    the character animates in place.

    DETREND : remove only the first->last drift -- keeps the natural hip
              sway and pelvis rock, and equalises endpoints so the clip
              loops. Closest to Mixamo In-Place.
    FLATTEN : pin location and rotation to the first frame -- dead still,
              bulletproof, but loses sway and rock.

    Rotation works on quaternions as a whole (swing-twist); never detrend
    quaternion channels one-by-one -- that denormalises and skews the rig."""
    loc, rot = {}, {}
    for fc in iter_fcurves(action):
        if DO_TRANSLATION and _is_root(fc.data_path, ".location"):
            loc[fc.array_index] = fc
        elif DO_ROTATION and _is_root(fc.data_path, ".rotation_quaternion"):
            rot[fc.array_index] = fc

    # --- translation: horizontal location channels ---
    for idx, fc in loc.items():
        if KEEP_VERTICAL and idx == UP_AXIS_INDEX:
            continue
        kps = fc.keyframe_points
        if len(kps) < 2:
            continue
        f0, v0 = kps[0].co[0], kps[0].co[1]
        slope = (kps[-1].co[1] - v0) / ((kps[-1].co[0] - f0) or 1.0)
        for kp in kps:
            dy = (v0 - kp.co[1]) if ROOT_MOTION_MODE == 'FLATTEN' else -slope * (kp.co[0] - f0)
            _shift_key(kp, dy)
        fc.update()

    # --- rotation: net twist about the up axis (quaternion only) ---
    if len(rot) == 4:
        w, x, y, z = rot[0], rot[1], rot[2], rot[3]
        n = len(w.keyframe_points)
        if n >= 2 and all(len(c.keyframe_points) == n for c in (x, y, z)):
            axis = Vector((0.0, 0.0, 0.0))
            axis[UP_AXIS_INDEX] = 1.0

            def q_at(i):
                return Quaternion((w.keyframe_points[i].co[1], x.keyframe_points[i].co[1],
                                   y.keyframe_points[i].co[1], z.keyframe_points[i].co[1]))

            f0 = w.keyframe_points[0].co[0]
            span = (w.keyframe_points[-1].co[0] - f0) or 1.0
            drift = _twist(q_at(n - 1), axis) @ _twist(q_at(0), axis).conjugated()
            for i in range(n):
                if ROOT_MOTION_MODE == 'FLATTEN':
                    qn = q_at(0)
                else:
                    t = (w.keyframe_points[i].co[0] - f0) / span
                    qn = q_at(i) @ Quaternion().slerp(drift, t).conjugated()
                for c, val in zip((w, x, y, z), (qn.w, qn.x, qn.y, qn.z)):
                    _shift_key(c.keyframe_points[i], val - c.keyframe_points[i].co[1])
            for c in (w, x, y, z):
                c.update()


def consolidate(target):
    """Keep only the target armature; remove other armatures + their meshes.
    Actions remain as datablocks and stay assignable (identical skeletons)."""
    for obj in list(bpy.data.objects):
        if obj.type == 'ARMATURE' and obj is not target:
            for child in list(obj.children):
                bpy.data.objects.remove(child, do_unlink=True)
            bpy.data.objects.remove(obj, do_unlink=True)


def export_glb(target):
    bpy.ops.object.select_all(action='DESELECT')
    target.select_set(True)
    bpy.context.view_layer.objects.active = target
    bpy.ops.export_scene.gltf(
        filepath=EXPORT_PATH,
        export_format='GLB',
        use_selection=True,
        export_animation_mode='ACTIONS',   # one glTF animation per action
    )
    print("Exported:", EXPORT_PATH)


def main():
    if DO_IMPORT:
        import_all_fbx(FBX_FOLDER)

    armatures = [o for o in bpy.data.objects if o.type == 'ARMATURE']
    if not armatures:
        raise RuntimeError("No armature found in the scene.")
    target = bpy.data.objects.get(TARGET_NAME) if TARGET_NAME else armatures[0]
    if target is None:
        raise RuntimeError("Target armature '%s' not found." % TARGET_NAME)

    strip_prefix_everywhere(target)

    if REMOVE_ROOT_MOTION:
        for action in bpy.data.actions:
            name = action.name.lower()
            if (not LOCOMOTION_KEYWORDS) or any(k in name for k in LOCOMOTION_KEYWORDS):
                remove_root_motion(action)

    consolidate(target)

    print("Done. %d actions ready on '%s':" % (len(bpy.data.actions), target.name))
    for a in bpy.data.actions:
        print("   -", a.name)

    if DO_EXPORT:
        export_glb(target)


if __name__ == "__main__":
    main()


# ----------------------------------------------------------------------
# SCALE NOTES (Godot side)
# ----------------------------------------------------------------------
# The armature stays at ~0.01 object scale on purpose. Do NOT apply
# scale here -- the Hips location F-curves are authored in that space,
# and baking it in (Ctrl+A) makes them play back 100x too large.
#
# Fix the size where it does not break anything: in Godot, select the
# imported .glb in the FileSystem, open the Import dock, and set the
# root Scale (e.g. 100) or scale the Skeleton's parent node in the
# scene. The animations remain correct because only the visual size
# changes, not the keyframe values.
#
# If you ever need the rig at 1.0 INSIDE Blender (e.g. mixing with
# other assets), parent the armature to an Empty and scale the Empty
# 100x -- non-destructive, leaves the curves untouched.
# ----------------------------------------------------------------------