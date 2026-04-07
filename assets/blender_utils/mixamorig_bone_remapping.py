import bpy

# Mixamo -> Godot SkeletonProfileHumanoid
BONE_MAP = {
    "mixamorig:Hips":             "Hips",
    "mixamorig:Spine":            "Spine",
    "mixamorig:Spine1":           "Chest",
    "mixamorig:Spine2":           "UpperChest",
    "mixamorig:Neck":             "Neck",
    "mixamorig:Head":             "Head",
    "mixamorig:LeftEye":          "LeftEye",
    "mixamorig:RightEye":         "RightEye",
    "mixamorig:Jaw":              "Jaw",
    # Arms
    "mixamorig:LeftShoulder":     "LeftShoulder",
    "mixamorig:LeftArm":          "LeftUpperArm",
    "mixamorig:LeftForeArm":      "LeftLowerArm",
    "mixamorig:LeftHand":         "LeftHand",
    "mixamorig:RightShoulder":    "RightShoulder",
    "mixamorig:RightArm":         "RightUpperArm",
    "mixamorig:RightForeArm":     "RightLowerArm",
    "mixamorig:RightHand":        "RightHand",
    # Legs
    "mixamorig:LeftUpLeg":        "LeftUpperLeg",
    "mixamorig:LeftLeg":          "LeftLowerLeg",
    "mixamorig:LeftFoot":         "LeftFoot",
    "mixamorig:LeftToeBase":      "LeftToes",
    "mixamorig:RightUpLeg":       "RightUpperLeg",
    "mixamorig:RightLeg":         "RightLowerLeg",
    "mixamorig:RightFoot":        "RightFoot",
    "mixamorig:RightToeBase":     "RightToes",
    # Left hand fingers
    "mixamorig:LeftHandThumb1":   "LeftThumbMetacarpal",
    "mixamorig:LeftHandThumb2":   "LeftThumbProximal",
    "mixamorig:LeftHandThumb3":   "LeftThumbDistal",
    "mixamorig:LeftHandIndex1":   "LeftIndexProximal",
    "mixamorig:LeftHandIndex2":   "LeftIndexIntermediate",
    "mixamorig:LeftHandIndex3":   "LeftIndexDistal",
    "mixamorig:LeftHandMiddle1":  "LeftMiddleProximal",
    "mixamorig:LeftHandMiddle2":  "LeftMiddleIntermediate",
    "mixamorig:LeftHandMiddle3":  "LeftMiddleDistal",
    "mixamorig:LeftHandRing1":    "LeftRingProximal",
    "mixamorig:LeftHandRing2":    "LeftRingIntermediate",
    "mixamorig:LeftHandRing3":    "LeftRingDistal",
    "mixamorig:LeftHandPinky1":   "LeftLittleProximal",
    "mixamorig:LeftHandPinky2":   "LeftLittleIntermediate",
    "mixamorig:LeftHandPinky3":   "LeftLittleDistal",
    # Right hand fingers
    "mixamorig:RightHandThumb1":  "RightThumbMetacarpal",
    "mixamorig:RightHandThumb2":  "RightThumbProximal",
    "mixamorig:RightHandThumb3":  "RightThumbDistal",
    "mixamorig:RightHandIndex1":  "RightIndexProximal",
    "mixamorig:RightHandIndex2":  "RightIndexIntermediate",
    "mixamorig:RightHandIndex3":  "RightIndexDistal",
    "mixamorig:RightHandMiddle1": "RightMiddleProximal",
    "mixamorig:RightHandMiddle2": "RightMiddleIntermediate",
    "mixamorig:RightHandMiddle3": "RightMiddleDistal",
    "mixamorig:RightHandRing1":   "RightRingProximal",
    "mixamorig:RightHandRing2":   "RightRingIntermediate",
    "mixamorig:RightHandRing3":   "RightRingDistal",
    "mixamorig:RightHandPinky1":  "RightLittleProximal",
    "mixamorig:RightHandPinky2":  "RightLittleIntermediate",
    "mixamorig:RightHandPinky3":  "RightLittleDistal",
}

armature = bpy.context.active_object
if not armature or armature.type != 'ARMATURE':
    raise RuntimeError("Select an armature first")

# 1. Rename bones (edit bone names propagate to pose bones automatically)
bpy.ops.object.mode_set(mode='EDIT')
for ebone in armature.data.edit_bones:
    if ebone.name in BONE_MAP:
        ebone.name = BONE_MAP[ebone.name]
bpy.ops.object.mode_set(mode='OBJECT')

# 2. Fix animation data_paths to match new names
for action in bpy.data.actions:
    for layer in action.layers:
        for strip in layer.strips:
            for channelbag in strip.channelbags:
                for fc in channelbag.fcurves:
                    for old_name, new_name in BONE_MAP.items():
                        old_path = f'pose.bones["{old_name}"]'
                        if old_path in fc.data_path:
                            fc.data_path = fc.data_path.replace(old_path, f'pose.bones["{new_name}"]')

print("Done. Bones renamed to Godot Humanoid profile names.")