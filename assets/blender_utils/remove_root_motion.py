"""
Remove root motion from EVERY action in the current Blender file (5.x).
Cancels the root bone's positional travel AND net turning so characters
animate in place. Run from the Text Editor > Run Script.

Matches the root bone whether or not the "mixamorig:" prefix is still
present, so it works before or after prefix stripping.

  DETREND : remove only the first->last drift -- keeps the natural hip
            sway and pelvis rock, equalises endpoints so the clip loops.
  FLATTEN : pin location and rotation to the first frame -- dead still.

Note on rotation: it operates on the quaternion as a whole (swing-twist).
Do NOT detrend quaternion channels one-by-one -- that denormalises the
rotation and skews the rig.
"""

import bpy
from bpy_extras import anim_utils
from mathutils import Quaternion, Vector

# ----------------------------- CONFIG -----------------------------
MODE           = 'DETREND'   # 'DETREND' keeps sway/rock | 'FLATTEN' dead still
DO_TRANSLATION = True        # cancel positional travel (forward / lateral)
DO_ROTATION    = True        # cancel net turning (heading change)
ROOT_BONE      = "Hips"      # matches both "Hips" and "mixamorig:Hips"
UP_AXIS_INDEX  = 1           # bone-local up axis (1 = Y with automatic bone orientation)
KEEP_VERTICAL  = True        # keep up/down bob (translation only)
# Apply only to matching action names; [] = every action.
KEYWORDS       = []          # e.g. ["run", "walk", "jog", "sprint", "strafe"]
# ------------------------------------------------------------------


def iter_fcurves(action):
    """5.x-safe F-curve access (legacy action.fcurves was removed in 5.0)."""
    for slot in action.slots:
        cbag = anim_utils.action_get_channelbag_for_slot(action, slot)
        if cbag:
            for fc in cbag.fcurves:
                yield fc


def is_root(data_path, suffix):
    return data_path.endswith(suffix) and (ROOT_BONE + '"]') in data_path


def shift_key(kp, dy):
    kp.co[1] += dy
    kp.handle_left[1] += dy
    kp.handle_right[1] += dy


def twist(q, axis):
    """Twist component of quaternion q about `axis` (swing-twist split)."""
    v = Vector((q.x, q.y, q.z))
    proj = v.dot(axis) * axis
    tw = Quaternion((q.w, proj.x, proj.y, proj.z))
    if tw.dot(tw) < 1e-12:
        return Quaternion()
    tw.normalize()
    return tw


def process(action):
    loc, rot = {}, {}
    for fc in iter_fcurves(action):
        if DO_TRANSLATION and is_root(fc.data_path, ".location"):
            loc[fc.array_index] = fc
        elif DO_ROTATION and is_root(fc.data_path, ".rotation_quaternion"):
            rot[fc.array_index] = fc

    touched = False

    # translation: horizontal location channels
    for idx, fc in loc.items():
        if KEEP_VERTICAL and idx == UP_AXIS_INDEX:
            continue
        kps = fc.keyframe_points
        if len(kps) < 2:
            continue
        f0, v0 = kps[0].co[0], kps[0].co[1]
        slope = (kps[-1].co[1] - v0) / ((kps[-1].co[0] - f0) or 1.0)
        for kp in kps:
            dy = (v0 - kp.co[1]) if MODE == 'FLATTEN' else -slope * (kp.co[0] - f0)
            shift_key(kp, dy)
        fc.update()
        touched = True

    # rotation: net twist about the up axis (quaternion only)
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
            drift = twist(q_at(n - 1), axis) @ twist(q_at(0), axis).conjugated()
            for i in range(n):
                if MODE == 'FLATTEN':
                    qn = q_at(0)
                else:
                    t = (w.keyframe_points[i].co[0] - f0) / span
                    qn = q_at(i) @ Quaternion().slerp(drift, t).conjugated()
                for c, val in zip((w, x, y, z), (qn.w, qn.x, qn.y, qn.z)):
                    shift_key(c.keyframe_points[i], val - c.keyframe_points[i].co[1])
            for c in (w, x, y, z):
                c.update()
            touched = True

    return touched


total = 0
for act in bpy.data.actions:
    name = act.name.lower()
    if KEYWORDS and not any(k in name for k in KEYWORDS):
        continue
    if process(act):
        total += 1
        print("  root motion removed:", act.name)
print("Done. Processed %d action(s)." % total)